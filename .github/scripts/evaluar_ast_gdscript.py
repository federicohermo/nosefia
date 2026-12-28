"""Evaluador AST de GDScript con `tree-sitter-gdscript` sobre el diff de implementación.

Complementa a `.claude/scripts/evaluar_diff.py` con chequeos estructurales imposibles por texto:
- Bloqueante: alocaciones (`[]`, `{}`, `.new()`, `Packed*Array()`) dentro de `for`/`while` en
  `_process` o `_physics_process` en líneas agregadas por el diff.
- Alerta: funciones nuevas o tocadas con complejidad ciclomática > 15 o anidamiento > 4
  (calibrado al p99 de las 3.194 funciones de `src/`).
- Alerta: parámetros nuevos con valor por defecto que ningún llamador en `src/` ni `test/`
  sobreescribe (parámetro especulativo).

Uso desde la raíz del repo o worktree:

    python .github/scripts/evaluar_ast_gdscript.py [base] [--cabeza REF] [--estricto]
"""

import argparse
from dataclasses import dataclass
import subprocess
import sys
from pathlib import Path

from tree_sitter import Language, Node, Parser
import tree_sitter_gdscript as tsgd

RAIZ = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(RAIZ / ".claude" / "scripts"))

from lib.archivos import scripts_gd  # noqa: E402
from lib.consola import configurar  # noqa: E402
from lib.evaluacion_diff import _CALLBACKS_MOTOR, parsear_lineas_agregadas  # noqa: E402
from lib.repo import TESTS  # noqa: E402

configurar()

MAX_CC = 15
MAX_ANIDAMIENTO = 4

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
    "elif_clause",
    "else_clause",
    "for_statement",
    "while_statement",
    "match_statement",
})
_LOOPS = frozenset({"for_statement", "while_statement"})
_OPERADORES_LOGICOS = frozenset({"and", "or", "&&", "||"})
_PARAM_CON_DEFAULT = frozenset({"default_parameter", "typed_default_parameter"})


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


def _alocaciones_en_loop_hot_path(
    fn_nodo: Node, ruta: str, fn_nombre: str, tocadas: set[int]
) -> list[HallazgoAst]:
    hallazgos: list[HallazgoAst] = []

    def caminar(nodo: Node, en_loop: bool) -> None:
        ahora_loop = en_loop or nodo.type in _LOOPS
        linea = nodo.start_point[0] + 1
        if en_loop and linea in tocadas:
            simbolo = ""
            if nodo.type == "array":
                simbolo = "[]"
            elif nodo.type == "dictionary":
                simbolo = "{}"
            elif nodo.type == "attribute_call" and _texto(nodo).startswith("new("):
                simbolo = ".new()"
            elif nodo.type == "call":
                txt = _texto(nodo)
                if txt.startswith("Packed") and "Array(" in txt:
                    simbolo = txt.split("(", 1)[0]
            if simbolo:
                hallazgos.append(
                    HallazgoAst(
                        "hot_path_loop",
                        ruta,
                        linea,
                        simbolo,
                        f"alocación `{simbolo}` dentro de un loop en `{fn_nombre}`",
                        True,
                    )
                )
        for hijo in nodo.children:
            caminar(hijo, ahora_loop)

    caminar(fn_nodo, False)
    return hallazgos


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


def _max_args_por_llamada(parser: Parser, archivos: dict[str, str]) -> dict[str, int]:
    maximos: dict[str, int] = {}

    def contar_args(nodo_args: Node | None) -> int:
        if nodo_args is None:
            return 0
        return sum(1 for h in nodo_args.children if h.type not in ("(", ")", ","))

    def caminar(nodo: Node) -> None:
        if nodo.type in ("call", "attribute_call"):
            nombre = ""
            args_nodo = None
            for hijo in nodo.children:
                if hijo.type == "identifier" and not nombre:
                    nombre = _texto(hijo)
                elif hijo.type == "arguments":
                    args_nodo = hijo
            if nombre:
                cantidad = contar_args(args_nodo)
                if cantidad > maximos.get(nombre, -1):
                    maximos[nombre] = cantidad
        for hijo in nodo.children:
            caminar(hijo)

    for texto in archivos.values():
        caminar(parser.parse(texto.encode("utf-8")).root_node)
    return maximos


def evaluar_ast(diff: str, src: dict[str, str], tests: dict[str, str]) -> InformeAst:
    """Evalúa reglas AST de GDScript únicamente sobre lo tocado en el diff."""
    agregadas = parsear_lineas_agregadas(diff)
    rutas_src = [r for r in sorted(agregadas) if r in src]
    if not rutas_src:
        return InformeAst((), ())

    parser = _parser()
    bloqueantes: list[HallazgoAst] = []
    alertas: list[HallazgoAst] = []
    candidatos_default: list[tuple[str, str, int, int, str]] = []

    for ruta in rutas_src:
        tocadas = agregadas[ruta]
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
                bloqueantes.extend(_alocaciones_en_loop_hot_path(nodo, ruta, nombre, tocadas))

            cc, prof = _medir_complejidad(nodo)
            if cc > MAX_CC or prof > MAX_ANIDAMIENTO:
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

    if candidatos_default:
        max_args = _max_args_por_llamada(parser, {**src, **tests})
        for ruta, fn_nombre, pos, p_linea, p_nombre in candidatos_default:
            max_pasados = max_args.get(fn_nombre, 0)
            if max_pasados < pos + 1:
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
    if diff.returncode != 0:
        print(diff.stderr.strip(), file=sys.stderr)
        sys.exit(2)

    informe = evaluar_ast(diff.stdout, scripts_gd(RAIZ, "src"), scripts_gd(RAIZ, TESTS))
    print(formatear_informe_ast(informe))
    if informe.bloqueantes or (args.estricto and informe.alertas):
        sys.exit(1)


if __name__ == "__main__":
    main()
