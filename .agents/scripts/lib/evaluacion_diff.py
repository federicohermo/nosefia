"""Evaluación determinista sobre el diff de implementación.

Separa bloqueantes de alta precisión (hot paths no protegidos en `_process`/`_physics_process` y
física dentro de `_process`) de alertas revisables (funciones nuevas muertas o wrappers triviales
de un solo llamador en el mismo archivo, bloques duplicados y comentarios narrativos o que
parafrasean el código), además del mapa calificado de blast radius incluyendo subclases y símbolos
borrados o renombrados respecto de la base.

No lee disco ni ejecuta git: recibe el diff y los archivos como cadenas para que toda regla se
ejerza en memoria desde `unittest`.
"""

from dataclasses import dataclass
import re

from lib.capas import _COMENTARIOS, _sin_comentarios_ni_strings

VENTANA_DUPLICADO = 5
MAX_LINEAS_WRAPPER = 4
MAX_LECTORES_MOSTRADOS = 8

_HUNK = re.compile(r"^@@ -\d+(?:,\d+)? \+(\d+)(?:,\d+)? @@")
_FUNC_TOP = re.compile(r"^(?:static\s+)?func\s+([A-Za-z_]\w*)\b", re.MULTILINE)
_DECL_SIMBOLO = re.compile(r"^(?:signal|const|enum)\s+([A-Za-z_]\w*)\b")
_CLASS_NAME = re.compile(r"^\s*class_name\s+([A-Za-z_]\w*)", re.MULTILINE)
_EXTENDS_NOMBRE = re.compile(r"^[ \t]*extends\s+([A-Za-z_]\w*)", re.MULTILINE)
_EXTENDS_RUTA = re.compile(r"""^[ \t]*extends\s+["'](res://[^"']+)["']""", re.MULTILINE)
_GUARDA_NULA = re.compile(r"\bif\b[^:\n]*==\s*null\b")

_HOT_PATH_COMUN = (
    re.compile(r"\b(?P<uso>get_node|get_node_or_null|find_child|find_children)\s*\("),
    re.compile(r"\b(?P<uso>ResourceLoader\s*\.\s*load)\s*\("),
    re.compile(r"\b(?P<uso>ShaderMaterial\s*\.\s*new)\s*\("),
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
    "_gui_input",
    "_integrate_forces",
    "_get_minimum_size",
    "_get_drag_data",
    "_can_drop_data",
    "_drop_data",
    "_notification",
    "_draw",
    "_to_string",
    "_validate_property",
    "_set",
    "_get",
    "_get_property_list",
    "_get_configuration_warnings",
})

_TRIVIALES = frozenset({"pass", "return", "else:", "continue", "break", "}", "]", ")"})

_COMENTARIO_NARRATIVO = re.compile(
    r"\b(?:pr\s*#\d+|"
    r"se\s+(?:agreg[oó]|cambi[oó]|quit[oó]|elimin[oó]|arregl[oó]|movi[oó])|"
    r"antes\s+(?:era|estaba|hac[ií]a|devolv[ií]a|usaba|ten[ií]a|se\s+\w+)|"
    r"ahora\s+(?:devuelve|usa|hace|retorna|se\s+\w+))\b",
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


def _tiene_guarda_nula(lineas_limpias: list[str], inicio: int, numero: int) -> bool:
    """Detecta un caché perezoso `if _x == null:` en la misma línea o en la rama envolvente."""
    actual = lineas_limpias[numero - 1]
    if _GUARDA_NULA.search(actual):
        return True
    sangria_actual = len(actual) - len(actual.lstrip(" \t"))
    for k in range(numero - 1, inicio, -1):
        previa = lineas_limpias[k - 1]
        if not previa.strip():
            continue
        sangria = len(previa) - len(previa.lstrip(" \t"))
        if sangria < sangria_actual:
            return bool(_GUARDA_NULA.search(previa))
    return False


def _evaluar_hot_paths(
    ruta: str, lineas_limpias: list[str], tocadas: set[int]
) -> tuple[list[Hallazgo], list[Hallazgo]]:
    bloqueantes: list[Hallazgo] = []
    alertas: list[Hallazgo] = []
    for nombre, inicio, fin in _rangos_de_funciones(lineas_limpias):
        if nombre not in ("_process", "_physics_process"):
            continue
        for numero in range(inicio + 1, fin + 1):
            if numero not in tocadas:
                continue
            linea = lineas_limpias[numero - 1]
            protegida = _tiene_guarda_nula(lineas_limpias, inicio, numero)
            for patron in _HOT_PATH_COMUN:
                for m in patron.finditer(linea):
                    simbolo = re.sub(r"\s+", "", m.group("uso"))
                    destino = alertas if protegida else bloqueantes
                    destino.append(
                        Hallazgo(
                            "hot_path",
                            ruta,
                            numero,
                            simbolo,
                            f"`{simbolo}` dentro de `{nombre}`",
                            not protegida,
                        )
                    )
            if nombre == "_process":
                for m in _SOLO_EN_PHYSICS.finditer(linea):
                    simbolo = m.group("uso")
                    bloqueantes.append(
                        Hallazgo(
                            "hot_path",
                            ruta,
                            numero,
                            simbolo,
                            f"`{simbolo}` en `_process` en vez de `_physics_process`",
                            True,
                        )
                    )
    return bloqueantes, alertas


def _subclases_de(
    archivo_origen: str,
    clase_origen: str | None,
    limpios_gd: dict[str, str],
    crudos_gd: dict[str, str],
) -> set[str]:
    recurso = f"res://{archivo_origen}"
    hijas: set[str] = set()
    for ruta, crudo in crudos_gd.items():
        if ruta == archivo_origen:
            continue
        if any(m.group(1) == recurso for m in _EXTENDS_RUTA.finditer(crudo)):
            hijas.add(ruta)
            continue
        if clase_origen:
            if any(m.group(1) == clase_origen for m in _EXTENDS_NOMBRE.finditer(limpios_gd[ruta])):
                hijas.add(ruta)
    return hijas


def _referencias_a_clase(
    clase: str,
    archivo_origen: str,
    limpios_gd: dict[str, str],
    crudos_gd: dict[str, str],
    escenas: dict[str, str],
) -> list[str]:
    patron_id = re.compile(rf"\b{re.escape(clase)}\b")
    recurso = f"res://{archivo_origen}"
    lectores: set[str] = set()
    for ruta, limpio in limpios_gd.items():
        if ruta == archivo_origen:
            continue
        if patron_id.search(limpio) or recurso in crudos_gd[ruta]:
            lectores.add(ruta)
    for ruta, texto in escenas.items():
        if recurso in texto:
            lectores.add(ruta)
    return sorted(lectores)


def _referencias_a_miembro(
    simbolo: str,
    archivo_origen: str,
    subclases: set[str],
    limpios_gd: dict[str, str],
    crudos_gd: dict[str, str],
    escenas: dict[str, str],
) -> tuple[int, int, bool, list[str]]:
    """Devuelve `(total_usos, usos_externos, en_connect, archivos_lectores)`."""
    esc = re.escape(simbolo)
    patron_local = re.compile(rf"\b{esc}\b")
    patron_subclase = re.compile(rf"\b{esc}\s*\(")
    patron_calificado = re.compile(rf"\.\s*{esc}\b")
    patron_connect = re.compile(rf"\bconnect\s*\([^)\n]*\b{esc}\b")
    patron_dinamico = re.compile(
        rf"""(?:call|call_deferred|Callable)\s*\([^)\n]*["']{esc}["']"""
    )
    patron_tscn = re.compile(rf"""(?:method|signal)\s*=\s*["']{esc}["']""")

    total = 0
    externos = 0
    en_connect = False
    lectores: list[str] = []
    for ruta, limpio in sorted(limpios_gd.items()):
        crudo = crudos_gd[ruta]
        if patron_connect.search(limpio):
            en_connect = True
        if ruta == archivo_origen:
            conteo = max(
                0,
                len(patron_local.findall(limpio)) + len(patron_dinamico.findall(crudo)) - 1,
            )
            total += conteo
            continue
        conteo = (
            len(patron_calificado.findall(limpio))
            + len(patron_connect.findall(limpio))
            + len(patron_dinamico.findall(crudo))
        )
        if conteo == 0 and ruta in subclases:
            conteo = len(patron_subclase.findall(limpio))
        if conteo > 0:
            total += conteo
            externos += conteo
            lectores.append(ruta)
    for ruta, texto in sorted(escenas.items()):
        conteo = len(patron_tscn.findall(texto))
        if conteo > 0:
            total += conteo
            externos += conteo
            lectores.append(ruta)
    return total, externos, en_connect, lectores


def _funciones_declaradas(texto: str) -> set[str]:
    limpio = _sin_comentarios_ni_strings(texto)
    return {m.group(1) for m in _FUNC_TOP.finditer(limpio)}


def _lineas_de_cuerpo(lineas_limpias: list[str], inicio: int, fin: int) -> int:
    cuenta = 0
    en_firma = not lineas_limpias[inicio - 1].rstrip().endswith(":")
    for numero in range(inicio + 1, fin + 1):
        texto = lineas_limpias[numero - 1].strip()
        if en_firma:
            if texto.endswith(":"):
                en_firma = False
            continue
        if texto:
            cuenta += 1
    return cuenta


def _evaluar_sobreingenieria(
    ruta: str,
    lineas_limpias: list[str],
    tocadas: set[int],
    funciones_base: set[str] | None,
    subclases: set[str],
    limpios_gd: dict[str, str],
    crudos_gd: dict[str, str],
    escenas: dict[str, str],
) -> list[Hallazgo]:
    hallazgos: list[Hallazgo] = []
    for nombre, inicio, fin in _rangos_de_funciones(lineas_limpias):
        if inicio not in tocadas:
            continue
        if nombre in _CALLBACKS_MOTOR:
            continue
        if funciones_base is not None and nombre in funciones_base:
            continue
        total, externos, en_connect, _ = _referencias_a_miembro(
            nombre, ruta, subclases, limpios_gd, crudos_gd, escenas
        )
        if total == 0:
            hallazgos.append(
                Hallazgo(
                    "sobreingenieria",
                    ruta,
                    inicio,
                    nombre,
                    f"`{nombre}` nueva sin usos en src/, test/ ni .tscn",
                    False,
                )
            )
        elif (
            total == 1
            and externos == 0
            and not en_connect
            and _lineas_de_cuerpo(lineas_limpias, inicio, fin) <= MAX_LINEAS_WRAPPER
        ):
            hallazgos.append(
                Hallazgo(
                    "sobreingenieria",
                    ruta,
                    inicio,
                    nombre,
                    f"`{nombre}` wrapper trivial ({_lineas_de_cuerpo(lineas_limpias, inicio, fin)} "
                    "líneas) con un único uso local: evaluar inline",
                    False,
                )
            )
    return hallazgos


def _sin_comentarios(texto: str) -> str:
    return _COMENTARIOS.sub(lambda m: re.sub(r"[^\n]", " ", m.group(0)), texto)


def _lineas_normalizadas(texto_crudo: str) -> list[tuple[int, str]]:
    resultado: list[tuple[int, str]] = []
    for numero, linea in enumerate(_sin_comentarios(texto_crudo).splitlines(), 1):
        normal = re.sub(r"\s+", " ", linea.strip())
        if not normal or normal in _TRIVIALES or normal.startswith("@export"):
            continue
        resultado.append((numero, normal))
    return resultado


def _evaluar_duplicacion(
    agregadas: dict[str, set[int]], src: dict[str, str]
) -> list[Hallazgo]:
    indice: dict[tuple[str, ...], list[tuple[str, int]]] = {}
    secuencias: dict[str, list[tuple[int, str]]] = {}
    for ruta in sorted(src):
        seq = _lineas_normalizadas(src[ruta])
        secuencias[ruta] = seq
        for i in range(len(seq) - VENTANA_DUPLICADO + 1):
            clave = tuple(item[1] for item in seq[i : i + VENTANA_DUPLICADO])
            indice.setdefault(clave, []).append((ruta, seq[i][0]))

    hallazgos: list[Hallazgo] = []
    pares_vistos: set[tuple[str, int, str, int]] = set()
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
            par = tuple(sorted([(ruta, inicio), (destino_ruta, destino_linea)]))
            clave_par = (par[0][0], par[0][1], par[1][0], par[1][1])
            if clave_par in pares_vistos:
                ultimo_reportado = i
                continue
            pares_vistos.add(clave_par)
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
        if len(tokens_com) < 3:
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
        if solape >= 0.75:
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
    tocadas_mapa: dict[str, set[int]],
    src: dict[str, str],
    src_base: dict[str, str],
    limpios_gd: dict[str, str],
    crudos_gd: dict[str, str],
    escenas: dict[str, str],
) -> list[Impacto]:
    impactos: list[Impacto] = []
    rutas = sorted(set(tocadas_mapa) | set(src_base))
    for ruta in rutas:
        tocadas = tocadas_mapa.get(ruta, set())
        if ruta.endswith(".tscn"):
            recurso = f"res://{ruta}"
            lectores = sorted(
                {r for r, txt in crudos_gd.items() if recurso in txt}
                | {r for r, txt in escenas.items() if r != ruta and recurso in txt}
            )
            impactos.append(Impacto(ruta, ruta, tuple(lectores)))
            continue
        if ruta not in src and ruta not in src_base:
            continue

        clase_match = _CLASS_NAME.search(src[ruta]) if ruta in src else None
        if clase_match is None and ruta in src_base:
            clase_match = _CLASS_NAME.search(src_base[ruta])
        clase_origen = clase_match.group(1) if clase_match else None
        subclases = _subclases_de(ruta, clase_origen, limpios_gd, crudos_gd)

        simbolos: list[str] = []
        if ruta in src:
            lineas_limpias = limpios_gd[ruta].splitlines()
            for nombre, inicio, fin in _rangos_de_funciones(lineas_limpias):
                if any(inicio <= ln <= fin for ln in tocadas):
                    simbolos.append(nombre)
            for numero in sorted(tocadas):
                if numero <= len(lineas_limpias):
                    m = _DECL_SIMBOLO.match(lineas_limpias[numero - 1])
                    if m and m.group(1) not in simbolos:
                        simbolos.append(m.group(1))
            if clase_origen:
                lectores_clase = _referencias_a_clase(
                    clase_origen, ruta, limpios_gd, crudos_gd, escenas
                )
                impactos.append(Impacto(ruta, clase_origen, tuple(lectores_clase)))

        if ruta in src_base:
            actuales = _funciones_declaradas(src[ruta]) if ruta in src else set()
            eliminadas = sorted(_funciones_declaradas(src_base[ruta]) - actuales)
            for nombre in eliminadas:
                if nombre not in simbolos:
                    simbolos.append(nombre)

        for simbolo in simbolos:
            if simbolo in _CALLBACKS_MOTOR:
                continue
            _, _, _, lectores = _referencias_a_miembro(
                simbolo, ruta, subclases, limpios_gd, crudos_gd, escenas
            )
            impactos.append(Impacto(ruta, simbolo, tuple(sorted(set(lectores)))))
    return impactos


def evaluar(
    diff: str,
    src: dict[str, str],
    tests: dict[str, str],
    escenas: dict[str, str],
    src_base: dict[str, str] | None = None,
    extra_agregadas: dict[str, set[int]] | None = None,
) -> Informe:
    """Evalúa el diff contra `src/`, `test/` y `.tscn` y devuelve el informe estructurado."""
    agregadas, tocadas_mapa = _parsear_diff(diff)
    if extra_agregadas:
        for ruta, lineas in extra_agregadas.items():
            agregadas.setdefault(ruta, set()).update(lineas)
            tocadas_mapa.setdefault(ruta, set()).update(lineas)
    base_map = src_base or {}
    if not agregadas and not tocadas_mapa and not base_map:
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
            bloq, aler = _evaluar_hot_paths(ruta, lineas_limpias, tocadas)
            bloqueantes.extend(bloq)
            alertas.extend(aler)
            clase_m = _CLASS_NAME.search(src[ruta])
            subclases = _subclases_de(
                ruta, clase_m.group(1) if clase_m else None, limpios_gd, crudos_gd
            )
            funcs_base = _funciones_declaradas(base_map[ruta]) if ruta in base_map else None
            alertas.extend(
                _evaluar_sobreingenieria(
                    ruta,
                    lineas_limpias,
                    tocadas,
                    funcs_base,
                    subclases,
                    limpios_gd,
                    crudos_gd,
                    escenas,
                )
            )
        if ruta in crudos_gd:
            alertas.extend(_evaluar_comentarios(ruta, crudos_gd[ruta], tocadas))

    alertas.extend(_evaluar_duplicacion(agregadas, src))
    impactos = _mapear_blast_radius(tocadas_mapa, src, base_map, limpios_gd, crudos_gd, escenas)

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
            if not imp.lectores:
                consumidores = "(sin lectores externos)"
            elif len(imp.lectores) > MAX_LECTORES_MOSTRADOS:
                muestra = ", ".join(imp.lectores[:MAX_LECTORES_MOSTRADOS])
                consumidores = f"{muestra} (+{len(imp.lectores) - MAX_LECTORES_MOSTRADOS} más)"
            else:
                consumidores = ", ".join(imp.lectores)
            lineas.append(f"  - {imp.archivo} :: {imp.simbolo} -> {consumidores}")

    return "\n".join(lineas)
