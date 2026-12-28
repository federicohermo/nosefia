"""Evaluador AST de GDScript con `tree-sitter-gdscript` sobre el diff de implementación.

Complementa a `.claude/scripts/evaluar_diff.py` con cinco controles estructurales:
- `hot_path_loop`: alocaciones (`[]`, `{}`, `.new()`, `Packed*Array()`, `.keys()`, `.values()`)
  dentro de loops en `_process` o `_physics_process`. Bloquea cuando son incondicionales en el
  loop y alerta cuando viven dentro de una rama `if` fría.
- `clon_tipo_2` (bloqueante): ratchet de clones estructurales de 6+ líneas y 50+ tokens
  normalizando identificadores y literales, comparado contra `src_base` para que editar un clon
  preexistente nunca falle.
- `complejidad` (alerta): funciones nuevas o cuya complejidad/anidamiento empeoró por encima del
  p99 medido en `src/` (`CC > 15` o anidamiento `> 4`).
- `parametro_especulativo` (alerta): parámetros nuevos con valor por defecto nunca sobreescritos
  en ningún llamador, contando también los argumentos pasados vía `call()`/`call_deferred()`.
- `wrapper_passthrough` (alerta): funciones privadas nuevas de una única sentencia de reenvío
  directo sin lógica adicional y con un único uso local (excluyendo referencias `Callable` y
  overrides en otros scripts o tests).

Uso desde la raíz del repo o worktree:

    python .github/scripts/evaluar_ast_gdscript.py [base] [--cabeza REF] [--estricto]
"""

import argparse
from dataclasses import dataclass
import hashlib
import re
import subprocess
import sys
from pathlib import Path

from tree_sitter import Language, Node, Parser
import tree_sitter_gdscript as tsgd

RAIZ = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(RAIZ / ".claude" / "scripts"))

from evaluar_diff import (  # noqa: E402
    _leer_arbol_git,
    _leer_src_base,
    _untracked_como_agregadas,
)
from lib.archivos import scripts_gd  # noqa: E402
from lib.consola import configurar  # noqa: E402
from lib.evaluacion_diff import _CALLBACKS_MOTOR, parsear_lineas_agregadas  # noqa: E402
from lib.repo import TESTS  # noqa: E402

configurar()

MAX_CC = 15
MAX_ANIDAMIENTO = 4
CLON_MIN_TOKENS = 50
CLON_MIN_LINEAS = 6

_RAMAS_CC = frozenset({
    "if_statement",
    "elif_clause",
    "for_statement",
    "while_statement",
    "pattern_section",
    "conditional_expression",
})
_BLOQUES_ANIDAMIENTO = frozenset({
    "if_statement",
    "for_statement",
    "while_statement",
    "match_statement",
})
_LOOPS = frozenset({"for_statement", "while_statement"})
_OPERADORES_LOGICOS = frozenset({"and", "or", "&&", "||"})
_PARAM_CON_DEFAULT = frozenset({"default_parameter", "typed_default_parameter"})
_CLON_IGNORAR = frozenset({"comment", "newline", "indent", "dedent"})


@dataclass(frozen=True)
class HallazgoAst:
    categoria: str
    archivo: str
    linea: int
    simbolo: str
    detalle: str
    bloqueante: bool


@dataclass(frozen=True)
class InformeAst:
    bloqueantes: tuple[HallazgoAst, ...]
    alertas: tuple[HallazgoAst, ...]


def _parser() -> Parser:
    return Parser(Language(tsgd.language()))


def _texto(nodo: Node) -> str:
    return nodo.text.decode("utf-8", errors="replace") if nodo.text else ""


def _es_array_no_alocado(nodo: Node) -> bool:
    padre = nodo.parent
    if padre is None:
        return False
    if padre.type in ("pattern_section", "for_statement"):
        return True
    if padre.type == "binary_operator" and any(h.type == "in" for h in padre.children):
        return True
    return False


def _alocaciones_en_loop_hot_path(
    fn_nodo: Node, ruta: str, fn_nombre: str, tocadas: set[int]
) -> tuple[list[HallazgoAst], list[HallazgoAst]]:
    bloqueantes: list[HallazgoAst] = []
    alertas: list[HallazgoAst] = []

    def reportar(linea: int, simbolo: str, condicional: bool) -> None:
        hallazgo = HallazgoAst(
            "hot_path_loop",
            ruta,
            linea,
            simbolo,
            f"alocación `{simbolo}` dentro de un loop en `{fn_nombre}`",
            not condicional,
        )
        (alertas if condicional else bloqueantes).append(hallazgo)

    def revisar_iterable(nodo: Node, condicional: bool) -> None:
        linea = nodo.start_point[0] + 1
        if (
            linea in tocadas
            and nodo.type == "attribute_call"
            and (_texto(nodo).startswith("keys(") or _texto(nodo).startswith("values("))
        ):
            reportar(linea, f".{_texto(nodo).split('(', 1)[0]}()", condicional)
        for hijo in nodo.children:
            revisar_iterable(hijo, condicional)

    def caminar(nodo: Node, en_loop: bool, en_if_en_loop: bool) -> None:
        if nodo.type in _LOOPS:
            cuerpo = nodo.child_by_field_name("body")
            for hijo in nodo.children:
                if hijo != cuerpo:
                    revisar_iterable(hijo, en_if_en_loop)
            if cuerpo is not None:
                caminar(cuerpo, True, en_if_en_loop)
            return
        siguiente_if = en_if_en_loop or (en_loop and nodo.type == "if_statement")
        linea = nodo.start_point[0] + 1
        if en_loop and linea in tocadas:
            simbolo = ""
            if nodo.type == "array" and not _es_array_no_alocado(nodo):
                simbolo = "[]"
            elif nodo.type == "dictionary":
                simbolo = "{}"
            elif nodo.type == "attribute_call":
                txt = _texto(nodo)
                if txt.startswith("new("):
                    simbolo = ".new()"
                elif txt.startswith("keys(") or txt.startswith("values("):
                    simbolo = f".{txt.split('(', 1)[0]}()"
            elif nodo.type == "call":
                txt = _texto(nodo)
                if txt.startswith("Packed") and "Array(" in txt:
                    simbolo = txt.split("(", 1)[0]
            if simbolo:
                reportar(linea, simbolo, en_if_en_loop)
        for hijo in nodo.children:
            caminar(hijo, en_loop, siguiente_if)

    caminar(fn_nodo, False, False)
    return bloqueantes, alertas


def _medir_complejidad(fn_nodo: Node) -> tuple[int, int]:
    cc = 1
    max_prof = 0

    def caminar(nodo: Node, prof: int) -> None:
        nonlocal cc, max_prof
        if nodo.type in _RAMAS_CC:
            cc += 1
        elif nodo.type == "binary_operator":
            for hijo in nodo.children:
                if hijo.type in _OPERADORES_LOGICOS:
                    cc += 1
        nueva = prof + (1 if nodo.type in _BLOQUES_ANIDAMIENTO else 0)
        if nueva > max_prof:
            max_prof = nueva
        for hijo in nodo.children:
            caminar(hijo, nueva)

    caminar(fn_nodo, 0)
    return cc, max_prof


def _metricas_base(parser: Parser, texto: str) -> dict[str, tuple[int, int]]:
    metricas: dict[str, tuple[int, int]] = {}
    raiz = parser.parse(texto.encode("utf-8")).root_node
    for nodo in raiz.children:
        if nodo.type != "function_definition":
            continue
        nombre_nodo = nodo.child_by_field_name("name")
        if nombre_nodo is not None:
            metricas[_texto(nombre_nodo)] = _medir_complejidad(nodo)
    return metricas


def _parametros_de_funcion(fn_nodo: Node) -> list[tuple[int, str, bool, int]]:
    params_nodo = fn_nodo.child_by_field_name("parameters")
    if params_nodo is None:
        return []
    salida: list[tuple[int, str, bool, int]] = []
    indice = 0
    for hijo in params_nodo.children:
        if hijo.type in ("(", ")", ","):
            continue
        con_default = hijo.type in _PARAM_CON_DEFAULT
        nombre = ""
        for sub in hijo.children:
            if sub.type == "identifier":
                nombre = _texto(sub)
                break
        if nombre:
            salida.append((indice, nombre, con_default, hijo.start_point[0] + 1))
            indice += 1
    return salida


def _max_args_por_llamada(
    parser: Parser, archivos: dict[str, str]
) -> tuple[dict[str, int], set[str]]:
    maximos: dict[str, int] = {}
    dinamicos: set[str] = set()
    patron_bind = re.compile(r"\b([A-Za-z_]\w*)\s*\.\s*bind\s*\(")

    def argumentos_reales(nodo_args: Node | None) -> list[Node]:
        if nodo_args is None:
            return []
        return [h for h in nodo_args.children if h.type not in ("(", ")", ",")]

    def registrar(nombre: str, cantidad: int) -> None:
        if cantidad > maximos.get(nombre, -1):
            maximos[nombre] = cantidad

    def caminar(nodo: Node) -> None:
        if nodo.type in ("call", "attribute_call"):
            nombre = ""
            args_nodo = None
            for hijo in nodo.children:
                if hijo.type == "identifier" and not nombre:
                    nombre = _texto(hijo)
                elif hijo.type == "arguments":
                    args_nodo = hijo
            args = argumentos_reales(args_nodo)
            if nombre in ("call", "call_deferred") and args:
                destino = _texto(args[0]).strip().strip("&\"'")
                if re.fullmatch(r"[A-Za-z_]\w*", destino):
                    registrar(destino, len(args) - 1)
            elif nombre:
                registrar(nombre, len(args))
        for hijo in nodo.children:
            caminar(hijo)

    for texto in archivos.values():
        for m in patron_bind.finditer(texto):
            dinamicos.add(m.group(1))
        caminar(parser.parse(texto.encode("utf-8")).root_node)
    return maximos, dinamicos


def _tokens_de_funciones(raiz: Node) -> list[list[tuple[int, str]]]:
    """Tokeniza únicamente cuerpos de `function_definition`, evitando colisiones en enums y tablas."""
    funciones: list[list[tuple[int, str]]] = []

    def caminar(nodo: Node, salida: list[tuple[int, str]]) -> None:
        if nodo.type in _CLON_IGNORAR:
            return
        if not nodo.children:
            linea = nodo.start_point[0] + 1
            if nodo.type in ("identifier", "name"):
                tok = "$ID"
            elif nodo.type in ("string", "string_name"):
                tok = "$STR"
            elif nodo.type in ("integer", "float"):
                tok = "$NUM"
            else:
                tok = _texto(nodo).strip()
            if tok:
                salida.append((linea, tok))
            return
        for hijo in nodo.children:
            caminar(hijo, salida)

    for nodo in raiz.children:
        if nodo.type == "function_definition":
            cuerpo = nodo.child_by_field_name("body")
            if cuerpo is not None:
                toks: list[tuple[int, str]] = []
                caminar(cuerpo, toks)
                if len(toks) >= CLON_MIN_TOKENS:
                    funciones.append(toks)
    return funciones


def _huellas_de_archivo(raiz: Node) -> list[tuple[str, int, int]]:
    ventanas: list[tuple[str, int, int]] = []
    for tokens in _tokens_de_funciones(raiz):
        limite = len(tokens) - CLON_MIN_TOKENS + 1
        for i in range(max(0, limite)):
            tramo = tokens[i : i + CLON_MIN_TOKENS]
            inicio = tramo[0][0]
            fin = tramo[-1][0]
            if fin - inicio + 1 < CLON_MIN_LINEAS:
                continue
            firma = hashlib.blake2b(
                " ".join(t[1] for t in tramo).encode("utf-8"), digest_size=12
            ).hexdigest()
            ventanas.append((firma, inicio, fin))
    return ventanas


def _evaluar_clones_tipo_2(
    parser: Parser,
    agregadas: dict[str, set[int]],
    src: dict[str, str],
    src_base: dict[str, str],
) -> list[HallazgoAst]:
    indice: dict[str, list[tuple[str, int, int]]] = {}
    ventanas_por_ruta: dict[str, list[tuple[str, int, int]]] = {}
    for ruta in sorted(src):
        ventanas = _huellas_de_archivo(parser.parse(src[ruta].encode("utf-8")).root_node)
        ventanas_por_ruta[ruta] = ventanas
        for firma, inicio, fin in ventanas:
            indice.setdefault(firma, []).append((ruta, inicio, fin))

    hallazgos: list[HallazgoAst] = []
    pares_vistos: set[tuple[str, int, str, int]] = set()
    for ruta in sorted(agregadas):
        if ruta not in ventanas_por_ruta:
            continue
        tocadas = agregadas[ruta]
        firmas_base: set[str] = set()
        if ruta in src_base:
            firmas_base = {
                f for f, _, _ in _huellas_de_archivo(parser.parse(src_base[ruta].encode("utf-8")).root_node)
            }
        ultimo_fin = 0
        for firma, inicio, fin in ventanas_por_ruta[ruta]:
            if inicio <= ultimo_fin or firma in firmas_base:
                continue
            if not any(inicio <= ln <= fin for ln in tocadas):
                continue
            otros = [
                (r, i, f)
                for r, i, f in indice.get(firma, [])
                if r != ruta or abs(i - inicio) >= CLON_MIN_LINEAS
            ]
            if not otros:
                continue
            dest_r, dest_i, dest_f = otros[0]
            par = tuple(sorted([(ruta, inicio), (dest_r, dest_i)]))
            clave = (par[0][0], par[0][1], par[1][0], par[1][1])
            if clave in pares_vistos:
                ultimo_fin = fin
                continue
            pares_vistos.add(clave)
            hallazgos.append(
                HallazgoAst(
                    "clon_tipo_2",
                    ruta,
                    inicio,
                    f"{fin - inicio + 1} líneas",
                    f"clon estructural nuevo ({CLON_MIN_TOKENS}+ tokens) con `{dest_r}:{dest_i}-{dest_f}`",
                    True,
                )
            )
            ultimo_fin = fin
    return hallazgos


def _es_wrapper_passthrough(fn_nodo: Node) -> bool:
    """Detecta una función de 1 sola sentencia que reenvía sus parámetros a otra llamada sin lógica."""
    cuerpo = fn_nodo.child_by_field_name("body")
    if cuerpo is None:
        return False
    sentencias = [h for h in cuerpo.children if h.type not in _CLON_IGNORAR]
    if len(sentencias) != 1:
        return False
    stmt = sentencias[0]
    if stmt.type == "return_statement":
        exprs = [h for h in stmt.children if h.type != "return" and h.type not in _CLON_IGNORAR]
    elif stmt.type == "expression_statement":
        exprs = [h for h in stmt.children if h.type not in _CLON_IGNORAR]
    else:
        return False
    if len(exprs) != 1:
        return False
    expr = exprs[0]
    if expr.type == "call":
        args_nodo = expr.child_by_field_name("arguments")
    elif expr.type == "attribute":
        hijos = expr.children
        if len(hijos) < 2 or hijos[-1].type != "attribute_call":
            return False
        if not all(h.type in ("identifier", ".") for h in hijos[:-1]):
            return False
        args_nodo = hijos[-1].child_by_field_name("arguments")
    else:
        return False

    param_nombres = {p_nombre for _, p_nombre, _, _ in _parametros_de_funcion(fn_nodo)}
    args = [h for h in args_nodo.children if h.type not in ("(", ")", ",")] if args_nodo else []
    return all(arg.type == "identifier" and _texto(arg) in param_nombres for arg in args)


def _usos_locales_passthrough(raiz: Node, fn_nodo: Node, nombre: str, texto_crudo: str) -> tuple[int, int]:
    """Devuelve `(llamadas_directas, referencias_como_valor)` de `nombre` en el mismo archivo."""
    llamadas = 0
    como_valor = 0

    def caminar(nodo: Node) -> None:
        nonlocal llamadas, como_valor
        if nodo == fn_nodo:
            return
        if nodo.type == "identifier" and _texto(nodo) == nombre:
            padre = nodo.parent
            if padre is not None and padre.type == "call" and padre.children and padre.children[0] == nodo:
                llamadas += 1
            elif (
                padre is not None
                and padre.type == "attribute_call"
                and padre.children
                and padre.children[0] == nodo
            ):
                abuelo = padre.parent
                if (
                    abuelo is not None
                    and abuelo.type == "attribute"
                    and len(abuelo.children) == 3
                    and _texto(abuelo.children[0]) == "self"
                ):
                    llamadas += 1
            else:
                como_valor += 1
            return
        for hijo in nodo.children:
            caminar(hijo)

    caminar(raiz)
    esc = re.escape(nombre)
    if re.search(rf"""(?:call|call_deferred|Callable)\s*\([^)\n]*["']{esc}["']""", texto_crudo):
        como_valor += 1
    return llamadas, como_valor


def _tiene_uso_u_override_externo(
    ruta_origen: str, nombre: str, src: dict[str, str], tests: dict[str, str]
) -> bool:
    esc = re.escape(nombre)
    patron_id = re.compile(rf"\b{esc}\b")
    for texto in tests.values():
        if patron_id.search(texto):
            return True
    patron_override = re.compile(rf"^[ \t]*(?:static\s+)?func\s+{esc}\b", re.MULTILINE)
    patron_externo = re.compile(rf"""(?:\.\s*{esc}\b|["']{esc}["'])""")
    for ruta, texto in src.items():
        if ruta == ruta_origen:
            continue
        if patron_override.search(texto) or patron_externo.search(texto):
            return True
    return False


def evaluar_ast(
    diff: str,
    src: dict[str, str],
    tests: dict[str, str],
    src_base: dict[str, str] | None = None,
    extra_agregadas: dict[str, set[int]] | None = None,
) -> InformeAst:
    """Evalúa reglas AST de GDScript únicamente sobre lo tocado en el diff."""
    agregadas = parsear_lineas_agregadas(diff)
    if extra_agregadas:
        for ruta, lineas in extra_agregadas.items():
            agregadas.setdefault(ruta, set()).update(lineas)
    rutas_src = [r for r in sorted(agregadas) if r in src]
    if not rutas_src:
        return InformeAst((), ())

    parser = _parser()
    base_map = src_base or {}
    bloqueantes: list[HallazgoAst] = []
    alertas: list[HallazgoAst] = []
    candidatos_default: list[tuple[str, str, int, int, str]] = []
    candidatos_passthrough: list[tuple[str, str, int]] = []

    for ruta in rutas_src:
        tocadas = agregadas[ruta]
        previas = _metricas_base(parser, base_map[ruta]) if ruta in base_map else None
        raiz = parser.parse(src[ruta].encode("utf-8")).root_node
        for nodo in raiz.children:
            if nodo.type != "function_definition":
                continue
            nombre_nodo = nodo.child_by_field_name("name")
            if nombre_nodo is None:
                continue
            nombre = _texto(nombre_nodo)
            inicio = nodo.start_point[0] + 1
            fin = nodo.end_point[0] + 1
            if not any(inicio <= ln <= fin for ln in tocadas):
                continue

            if nombre in ("_process", "_physics_process"):
                bloq, aler = _alocaciones_en_loop_hot_path(nodo, ruta, nombre, tocadas)
                bloqueantes.extend(bloq)
                alertas.extend(aler)

            cc, prof = _medir_complejidad(nodo)
            prev_cc, prev_prof = previas.get(nombre, (0, 0)) if previas is not None else (0, 0)
            empeoro = previas is None or nombre not in previas or cc > prev_cc or prof > prev_prof
            if empeoro and (cc > MAX_CC or prof > MAX_ANIDAMIENTO):
                alertas.append(
                    HallazgoAst(
                        "complejidad",
                        ruta,
                        inicio,
                        nombre,
                        f"`{nombre}` supera el p99 del repo (CC={cc}/{MAX_CC}, "
                        f"anidamiento={prof}/{MAX_ANIDAMIENTO})",
                        False,
                    )
                )

            if nombre not in _CALLBACKS_MOTOR:
                for pos, p_nombre, con_default, p_linea in _parametros_de_funcion(nodo):
                    if con_default and p_linea in tocadas:
                        candidatos_default.append((ruta, nombre, pos, p_linea, p_nombre))
                es_nueva = previas is None or nombre not in previas
                if (
                    es_nueva
                    and inicio in tocadas
                    and nombre.startswith("_")
                    and _es_wrapper_passthrough(nodo)
                ):
                    llamadas, como_valor = _usos_locales_passthrough(raiz, nodo, nombre, src[ruta])
                    if llamadas == 1 and como_valor == 0:
                        candidatos_passthrough.append((ruta, nombre, inicio))

    bloqueantes.extend(_evaluar_clones_tipo_2(parser, agregadas, src, base_map))

    for ruta, nombre, inicio in candidatos_passthrough:
        if not _tiene_uso_u_override_externo(ruta, nombre, src, tests):
            alertas.append(
                HallazgoAst(
                    "wrapper_passthrough",
                    ruta,
                    inicio,
                    nombre,
                    f"`{nombre}` reenvía directamente sin lógica adicional y tiene un único uso local: evaluar inline",
                    False,
                )
            )

    if candidatos_default:
        max_args, dinamicos = _max_args_por_llamada(parser, {**src, **tests})
        for ruta, fn_nombre, pos, p_linea, p_nombre in candidatos_default:
            if fn_nombre in dinamicos:
                continue
            if max_args.get(fn_nombre, 0) < pos + 1:
                alertas.append(
                    HallazgoAst(
                        "parametro_especulativo",
                        ruta,
                        p_linea,
                        f"{fn_nombre}({p_nombre})",
                        f"parámetro opcional `{p_nombre}` nunca se sobreescribe en ningún llamador",
                        False,
                    )
                )

    return InformeAst(
        tuple(sorted(bloqueantes, key=lambda h: (h.archivo, h.linea, h.simbolo))),
        tuple(sorted(alertas, key=lambda h: (h.categoria, h.archivo, h.linea, h.simbolo))),
    )


def formatear_informe_ast(informe: InformeAst) -> str:
    lineas: list[str] = []
    if informe.bloqueantes:
        lineas.append(f"AST bloqueantes ({len(informe.bloqueantes)}):")
        for h in informe.bloqueantes:
            lineas.append(f"  - [{h.categoria}] {h.archivo}:{h.linea} — {h.detalle}")
    else:
        lineas.append("AST bloqueantes: 0")

    if informe.alertas:
        lineas.append(f"\nAST alertas ({len(informe.alertas)}):")
        for h in informe.alertas:
            lineas.append(f"  - [{h.categoria}] {h.archivo}:{h.linea} — {h.detalle}")
    else:
        lineas.append("\nAST alertas: 0")
    return "\n".join(lineas)


def _git(*args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        ["git", *args],
        cwd=RAIZ,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )


def _resolver_base(base: str | None) -> str:
    candidatas = [base] if base else ["origin/staging", "staging"]
    for ref in candidatas:
        if _git("rev-parse", "--verify", "--quiet", ref).returncode == 0:
            return ref
    print(f"No se encontró ninguna referencia base válida: {', '.join(candidatas)}", file=sys.stderr)
    sys.exit(2)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("base", nargs="?", default=None)
    parser.add_argument("--cabeza", default=None)
    parser.add_argument("--estricto", action="store_true")
    args = parser.parse_args()

    ref_base = _resolver_base(args.base)
    objetivo = args.cabeza or "HEAD"
    mb = _git("merge-base", ref_base, objetivo)
    if mb.returncode != 0 or not mb.stdout.strip():
        print(f"No se pudo calcular merge-base entre {ref_base} y {objetivo}", file=sys.stderr)
        sys.exit(2)
    ancestro = mb.stdout.strip()

    rango = f"{ancestro}..{args.cabeza}" if args.cabeza else ancestro
    diff = _git("diff", "-U0", rango, "--", "src")
    nombres = _git("diff", "--name-only", rango, "--", "src")
    if diff.returncode != 0 or nombres.returncode != 0:
        print((diff.stderr + nombres.stderr).strip(), file=sys.stderr)
        sys.exit(2)

    rutas_tocadas = {r.replace("\\", "/") for r in nombres.stdout.splitlines() if r}
    if args.cabeza:
        src, tests, _ = _leer_arbol_git(args.cabeza)
        extra: dict[str, set[int]] = {}
    else:
        src = scripts_gd(RAIZ, "src")
        tests = scripts_gd(RAIZ, TESTS)
        extra = _untracked_como_agregadas(src, tests)

    src_base = _leer_src_base(ancestro, rutas_tocadas)
    informe = evaluar_ast(diff.stdout, src, tests, src_base=src_base, extra_agregadas=extra)
    print(formatear_informe_ast(informe))
    if informe.bloqueantes or (args.estricto and informe.alertas):
        sys.exit(1)


if __name__ == "__main__":
    main()
