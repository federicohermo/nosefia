"""Evaluación determinista sobre el diff de implementación.

Separa hallazgos bloqueantes (regresiones medibles en hot paths de Godot) de alertas con
evidencia obligatoria (símbolos nuevos de un solo llamador, bloques duplicados y comentarios
narrativos o que parafrasean el código) y el mapa de blast radius de los símbolos tocados.

No lee disco ni ejecuta git: recibe el diff y los archivos como cadenas para que toda regla se
ejerza en memoria desde `unittest`.
"""

from dataclasses import dataclass
import re

from lib.capas import _sin_comentarios_ni_strings

VENTANA_DUPLICADO = 5

_HUNK = re.compile(r"^@@ -\d+(?:,\d+)? \+(\d+)(?:,\d+)? @@")
_FUNC_TOP = re.compile(r"^(?:static\s+)?func\s+([A-Za-z_]\w*)\b")
_DECL_SIMBOLO = re.compile(r"^(?:signal|const|enum)\s+([A-Za-z_]\w*)\b")
_CLASS_NAME = re.compile(r"^\s*class_name\s+([A-Za-z_]\w*)", re.MULTILINE)

_HOT_PATH_COMUN = (
    re.compile(
        r"\b(?P<uso>get_node|get_node_or_null|find_child|find_children|get_nodes_in_group)\s*\("
    ),
    re.compile(r"(?<!pre)\b(?P<uso>load)\s*\("),
    re.compile(r"\b(?P<uso>ShaderMaterial\s*\.\s*new)\s*\("),
    re.compile(
        r"\b(?P<uso>(?:PhysicsRayQueryParameters3D|PhysicsShapeQueryParameters3D)"
        r"\s*\.\s*(?:create|new))\s*\("
    ),
)
_SOLO_EN_PHYSICS = re.compile(
    r"\b(?P<uso>move_and_slide|move_and_collide|apply_impulse|"
    r"apply_central_impulse|apply_force|apply_central_force)\s*\("
)

_CALLBACKS_MOTOR = frozenset({
    "_init",
    "_enter_tree",
    "_ready",
    "_exit_tree",
    "_process",
    "_physics_process",
    "_input",
    "_unhandled_input",
    "_unhandled_key_input",
    "_shortcut_input",
    "_notification",
    "_draw",
    "_get_configuration_warnings",
})

_TRIVIALES = frozenset({"pass", "return", "else:", "continue", "break", "}", "]", ")"})

_COMENTARIO_NARRATIVO = re.compile(
    r"\b(?:antes|ahora|pr\s*#|se\s+(?:agreg[oó]|cambi[oó]|quit[oó]|elimin[oó]|arregl[oó]|movi[oó]))"
    r"\b",
    re.IGNORECASE,
)
_CITA_SPEC = re.compile(r"\b(?:AC|BR|OQ)-[A-Z]{2,5}-\d{3}\b")
_STOPWORDS = frozenset({
    "para",
    "con",
    "sin",
    "por",
    "que",
    "del",
    "las",
    "los",
    "una",
    "uno",
    "unos",
    "unas",
    "cuando",
    "como",
    "pero",
    "solo",
    "sólo",
    "este",
    "esta",
    "esto",
    "ese",
    "esa",
    "eso",
    "desde",
    "hasta",
    "sobre",
    "entre",
    "siempre",
    "nunca",
    "tambien",
    "también",
})


@dataclass(frozen=True)
class Hallazgo:
    categoria: str
    archivo: str
    linea: int
    simbolo: str
    detalle: str
    bloqueante: bool


@dataclass(frozen=True)
class Impacto:
    archivo: str
    simbolo: str
    lectores: tuple[str, ...]


@dataclass(frozen=True)
class Informe:
    bloqueantes: tuple[Hallazgo, ...]
    alertas: tuple[Hallazgo, ...]
    impactos: tuple[Impacto, ...]


def parsear_lineas_agregadas(diff: str) -> dict[str, set[int]]:
    """Devuelve `ruta -> líneas agregadas/modificadas (1-based)` del diff unificado."""
    return _parsear_diff(diff)[0]


def _parsear_diff(diff: str) -> tuple[dict[str, set[int]], dict[str, set[int]]]:
    agregadas: dict[str, set[int]] = {}
    tocadas: dict[str, set[int]] = {}
    ruta_actual: str | None = None
    linea_actual = 0

    for linea in diff.splitlines():
        if linea.startswith("+++ "):
            destino = linea[4:].strip()
            if destino == "/dev/null":
                ruta_actual = None
            else:
                ruta_actual = destino.removeprefix("b/").replace("\\", "/")
            continue
        if ruta_actual is None:
            continue
        if linea.startswith("@@ "):
            m = _HUNK.match(linea)
            linea_actual = int(m.group(1)) if m else 0
            continue
        if linea_actual < 0:
            continue
        if linea.startswith("+") and not linea.startswith("+++"):
            if linea_actual > 0:
                agregadas.setdefault(ruta_actual, set()).add(linea_actual)
                tocadas.setdefault(ruta_actual, set()).add(linea_actual)
                linea_actual += 1
        elif linea.startswith("-") and not linea.startswith("---"):
            tocadas.setdefault(ruta_actual, set()).add(max(1, linea_actual))
        elif linea.startswith(" ") and linea_actual > 0:
            linea_actual += 1
    return agregadas, tocadas


def _rangos_de_funciones(lineas_limpias: list[str]) -> list[tuple[str, int, int]]:
    inicios: list[tuple[str, int]] = []
    for indice, linea in enumerate(lineas_limpias, 1):
        m = _FUNC_TOP.match(linea)
        if m:
            inicios.append((m.group(1), indice))
    rangos: list[tuple[str, int, int]] = []
    total = len(lineas_limpias)
    for idx, (nombre, inicio) in enumerate(inicios):
        limite = inicios[idx + 1][1] - 1 if idx + 1 < len(inicios) else total
        fin = limite
        en_firma = not lineas_limpias[inicio - 1].rstrip().endswith(":")
        for numero in range(inicio + 1, limite + 1):
            texto = lineas_limpias[numero - 1]
            if en_firma:
                if texto.rstrip().endswith(":"):
                    en_firma = False
                continue
            if texto.strip() and not texto[0].isspace():
                fin = numero - 1
                break
        rangos.append((nombre, inicio, fin))
    return rangos


def _evaluar_hot_paths(
    ruta: str, lineas_limpias: list[str], tocadas: set[int]
) -> list[Hallazgo]:
    hallazgos: list[Hallazgo] = []
    for nombre, inicio, fin in _rangos_de_funciones(lineas_limpias):
        if nombre not in ("_process", "_physics_process"):
            continue
        for numero in range(inicio + 1, fin + 1):
            if numero not in tocadas:
                continue
            linea = lineas_limpias[numero - 1]
            for patron in _HOT_PATH_COMUN:
                for m in patron.finditer(linea):
                    simbolo = re.sub(r"\s+", "", m.group("uso"))
                    hallazgos.append(
                        Hallazgo(
                            "hot_path",
                            ruta,
                            numero,
                            simbolo,
                            f"`{simbolo}` dentro de `{nombre}`",
                            True,
                        )
                    )
            if nombre == "_process":
                for m in _SOLO_EN_PHYSICS.finditer(linea):
                    simbolo = m.group("uso")
                    hallazgos.append(
                        Hallazgo(
                            "hot_path",
                            ruta,
                            numero,
                            simbolo,
                            f"`{simbolo}` en `_process` en vez de `_physics_process`",
                            True,
                        )
                    )
    return hallazgos


def _referencias_a_simbolo(
    simbolo: str,
    archivo_origen: str,
    limpios_gd: dict[str, str],
    crudos_gd: dict[str, str],
    escenas: dict[str, str],
) -> tuple[int, list[str]]:
    patron_id = re.compile(rf"\b{re.escape(simbolo)}\b")
    patron_dinamico = re.compile(
        rf"""(?:call|call_deferred|Callable)\s*\([^)\n]*["']{re.escape(simbolo)}["']"""
    )
    patron_tscn = re.compile(rf"""method\s*=\s*["']{re.escape(simbolo)}["']""")

    total = 0
    lectores: list[str] = []
    for ruta, limpio in sorted(limpios_gd.items()):
        conteo = len(patron_id.findall(limpio)) + len(patron_dinamico.findall(crudos_gd[ruta]))
        if ruta == archivo_origen:
            conteo = max(0, conteo - 1)
        if conteo > 0:
            total += conteo
            if ruta != archivo_origen:
                lectores.append(ruta)
    for ruta, texto in sorted(escenas.items()):
        conteo = len(patron_tscn.findall(texto))
        if conteo > 0:
            total += conteo
            lectores.append(ruta)
    return total, lectores


def _evaluar_sobreingenieria(
    ruta: str,
    lineas_limpias: list[str],
    tocadas: set[int],
    limpios_gd: dict[str, str],
    crudos_gd: dict[str, str],
    escenas: dict[str, str],
) -> list[Hallazgo]:
    hallazgos: list[Hallazgo] = []
    for numero in sorted(tocadas):
        if numero > len(lineas_limpias):
            continue
        m = _FUNC_TOP.match(lineas_limpias[numero - 1])
        if not m:
            continue
        nombre = m.group(1)
        if nombre in _CALLBACKS_MOTOR:
            continue
        total, _ = _referencias_a_simbolo(nombre, ruta, limpios_gd, crudos_gd, escenas)
        if total == 0:
            hallazgos.append(
                Hallazgo(
                    "sobreingenieria",
                    ruta,
                    numero,
                    nombre,
                    f"`{nombre}` nueva sin usos en src/, test/ ni .tscn",
                    False,
                )
            )
        elif total == 1:
            hallazgos.append(
                Hallazgo(
                    "sobreingenieria",
                    ruta,
                    numero,
                    nombre,
                    f"`{nombre}` nueva con un único uso: evaluar si conviene inline",
                    False,
                )
            )
    return hallazgos


def _lineas_normalizadas(texto_limpio: str) -> list[tuple[int, str]]:
    resultado: list[tuple[int, str]] = []
    for numero, linea in enumerate(texto_limpio.splitlines(), 1):
        normal = re.sub(r"\s+", " ", linea.strip())
        if not normal or normal in _TRIVIALES:
            continue
        resultado.append((numero, normal))
    return resultado


def _evaluar_duplicacion(
    agregadas: dict[str, set[int]], limpios_src: dict[str, str]
) -> list[Hallazgo]:
    indice: dict[tuple[str, ...], list[tuple[str, int]]] = {}
    secuencias: dict[str, list[tuple[int, str]]] = {}
    for ruta in sorted(limpios_src):
        seq = _lineas_normalizadas(limpios_src[ruta])
        secuencias[ruta] = seq
        for i in range(len(seq) - VENTANA_DUPLICADO + 1):
            clave = tuple(item[1] for item in seq[i : i + VENTANA_DUPLICADO])
            indice.setdefault(clave, []).append((ruta, seq[i][0]))

    hallazgos: list[Hallazgo] = []
    for ruta in sorted(agregadas):
        if ruta not in secuencias:
            continue
        tocadas = agregadas[ruta]
        seq = secuencias[ruta]
        ultimo_reportado = -VENTANA_DUPLICADO
        for i in range(len(seq) - VENTANA_DUPLICADO + 1):
            if i < ultimo_reportado + VENTANA_DUPLICADO:
                continue
            lineas_ventana = {seq[j][0] for j in range(i, i + VENTANA_DUPLICADO)}
            if not (lineas_ventana & tocadas):
                continue
            clave = tuple(item[1] for item in seq[i : i + VENTANA_DUPLICADO])
            inicio = seq[i][0]
            otros = [
                (r, ln)
                for r, ln in indice.get(clave, [])
                if r != ruta or abs(ln - inicio) >= VENTANA_DUPLICADO
            ]
            if not otros:
                continue
            destino_ruta, destino_linea = otros[0]
            hallazgos.append(
                Hallazgo(
                    "duplicacion",
                    ruta,
                    inicio,
                    f"{VENTANA_DUPLICADO}+ líneas",
                    f"bloque repetido con `{destino_ruta}:{destino_linea}`",
                    False,
                )
            )
            ultimo_reportado = i
    return hallazgos


def _tokens_texto(texto: str) -> set[str]:
    crudos = re.findall(r"[A-Za-zÁÉÍÓÚÜÑáéíóúüñ0-9]+", texto)
    tokens: set[str] = set()
    for palabra in crudos:
        for parte in re.findall(r"[A-Z]?[a-z0-9áéíóúüñ]+|[A-Z]+(?=[A-Z]|$)", palabra):
            baja = parte.lower()
            if len(baja) >= 3 and baja not in _STOPWORDS:
                tokens.add(baja)
    return tokens


def _evaluar_comentarios(
    ruta: str, crudo: str, tocadas: set[int]
) -> list[Hallazgo]:
    lineas = crudo.splitlines()
    hallazgos: list[Hallazgo] = []
    for numero in sorted(tocadas):
        if numero > len(lineas):
            continue
        cruda = lineas[numero - 1].strip()
        if not cruda.startswith("#") or cruda.startswith("##"):
            continue
        if _CITA_SPEC.search(cruda):
            continue
        texto_com = cruda.lstrip("#").strip()
        if _COMENTARIO_NARRATIVO.search(texto_com):
            hallazgos.append(
                Hallazgo(
                    "comentario",
                    ruta,
                    numero,
                    "#",
                    "comentario narra historial o cambio del diff (corresponde al commit)",
                    False,
                )
            )
            continue
        tokens_com = _tokens_texto(texto_com)
        if len(tokens_com) < 2:
            continue
        siguiente = ""
        for k in range(numero, min(len(lineas), numero + 3)):
            candidata = lineas[k].strip()
            if candidata and not candidata.startswith("#"):
                siguiente = candidata
                break
        if not siguiente:
            continue
        tokens_cod = _tokens_texto(siguiente)
        if not tokens_cod:
            continue
        solape = len(tokens_com & tokens_cod) / len(tokens_com)
        if solape >= 0.65:
            hallazgos.append(
                Hallazgo(
                    "comentario",
                    ruta,
                    numero,
                    "#",
                    "comentario parafrasea los identificadores de la línea siguiente",
                    False,
                )
            )
    return hallazgos


def _mapear_blast_radius(
    agregadas: dict[str, set[int]],
    src: dict[str, str],
    limpios_gd: dict[str, str],
    crudos_gd: dict[str, str],
    escenas: dict[str, str],
) -> list[Impacto]:
    impactos: list[Impacto] = []
    for ruta in sorted(agregadas):
        tocadas = agregadas[ruta]
        if ruta.endswith(".tscn"):
            recurso = f"res://{ruta}"
            lectores = sorted(
                {r for r, txt in crudos_gd.items() if recurso in txt}
                | {r for r, txt in escenas.items() if r != ruta and recurso in txt}
            )
            impactos.append(Impacto(ruta, ruta, tuple(lectores)))
            continue
        if ruta not in src:
            continue
        limpio = limpios_gd[ruta]
        lineas_limpias = limpio.splitlines()
        simbolos: list[str] = []
        for nombre, inicio, fin in _rangos_de_funciones(lineas_limpias):
            if any(inicio <= ln <= fin for ln in tocadas):
                simbolos.append(nombre)
        for numero in sorted(tocadas):
            if numero <= len(lineas_limpias):
                m = _DECL_SIMBOLO.match(lineas_limpias[numero - 1])
                if m and m.group(1) not in simbolos:
                    simbolos.append(m.group(1))
        for m in _CLASS_NAME.finditer(src[ruta]):
            clase = m.group(1)
            recurso = f"res://{ruta}"
            _, lectores_clase = _referencias_a_simbolo(clase, ruta, limpios_gd, crudos_gd, escenas)
            lectores_ruta = [
                r for r, txt in escenas.items() if recurso in txt
            ] + [
                r for r, txt in crudos_gd.items() if r != ruta and recurso in txt
            ]
            impactos.append(
                Impacto(ruta, clase, tuple(sorted(set(lectores_clase) | set(lectores_ruta))))
            )
        for simbolo in simbolos:
            if simbolo in _CALLBACKS_MOTOR:
                continue
            _, lectores = _referencias_a_simbolo(simbolo, ruta, limpios_gd, crudos_gd, escenas)
            impactos.append(Impacto(ruta, simbolo, tuple(sorted(set(lectores)))))
    return impactos


def evaluar(
    diff: str,
    src: dict[str, str],
    tests: dict[str, str],
    escenas: dict[str, str],
) -> Informe:
    """Evalúa el diff contra `src/`, `test/` y `.tscn` y devuelve el informe estructurado."""
    agregadas, tocadas_mapa = _parsear_diff(diff)
    if not agregadas and not tocadas_mapa:
        return Informe((), (), ())

    crudos_gd = {**src, **tests}
    limpios_src = {r: _sin_comentarios_ni_strings(t) for r, t in src.items()}
    limpios_gd = {**limpios_src, **{r: _sin_comentarios_ni_strings(t) for r, t in tests.items()}}

    bloqueantes: list[Hallazgo] = []
    alertas: list[Hallazgo] = []

    for ruta in sorted(agregadas):
        tocadas = agregadas[ruta]
        if ruta in src:
            lineas_limpias = limpios_src[ruta].splitlines()
            bloqueantes.extend(_evaluar_hot_paths(ruta, lineas_limpias, tocadas))
            alertas.extend(
                _evaluar_sobreingenieria(ruta, lineas_limpias, tocadas, limpios_gd, crudos_gd, escenas)
            )
        if ruta in crudos_gd:
            alertas.extend(_evaluar_comentarios(ruta, crudos_gd[ruta], tocadas))

    alertas.extend(_evaluar_duplicacion(agregadas, limpios_src))
    impactos = _mapear_blast_radius(tocadas_mapa, src, limpios_gd, crudos_gd, escenas)

    return Informe(
        tuple(sorted(bloqueantes, key=lambda h: (h.archivo, h.linea, h.simbolo))),
        tuple(sorted(alertas, key=lambda h: (h.categoria, h.archivo, h.linea, h.simbolo))),
        tuple(impactos),
    )


def formatear_informe(informe: Informe) -> str:
    """Devuelve un reporte plano listo para leer en consola."""
    lineas: list[str] = []
    if informe.bloqueantes:
        lineas.append(f"Bloqueantes ({len(informe.bloqueantes)}):")
        for h in informe.bloqueantes:
            lineas.append(f"  - [{h.categoria}] {h.archivo}:{h.linea} — {h.detalle}")
    else:
        lineas.append("Bloqueantes: 0")

    if informe.alertas:
        lineas.append(f"\nAlertas para revisar ({len(informe.alertas)}):")
        for h in informe.alertas:
            lineas.append(f"  - [{h.categoria}] {h.archivo}:{h.linea} — {h.detalle}")
    else:
        lineas.append("\nAlertas para revisar: 0")

    if informe.impactos:
        lineas.append(f"\nBlast radius ({len(informe.impactos)} símbolos/escenas tocados):")
        for imp in informe.impactos:
            consumidores = ", ".join(imp.lectores) if imp.lectores else "(sin lectores externos)"
            lineas.append(f"  - {imp.archivo} :: {imp.simbolo} -> {consumidores}")

    return "\n".join(lineas)
