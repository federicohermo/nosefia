"""Una suite pertenece a una sola partición, independientemente del orden y la plataforma."""

import math
from collections import Counter
from collections.abc import Mapping
from dataclasses import dataclass
from pathlib import Path, PurePosixPath
from types import MappingProxyType
from xml.etree import ElementTree


# Suites de 6 s o más medidas en JUnit con 4 workers tras las optimizaciones de carga de
# `almacen.tscn`, caches estáticos y `SUITES_FISICA_60` en el mismo pool de workers.
# Son estimaciones para balancear particiones, nunca el inventario.
SEGUNDOS_ESTIMADOS: Mapping[str, float] = MappingProxyType({
    "test/escenas/reposicion_manual_test.gd": 29.0,
    "test/escenas/puestos_tactiles_en_el_almacen_test.gd": 26.0,
    "test/escenas/interaccion_directa_con_el_comprador_test.gd": 17.0,
    "test/escenas/atencion_de_la_segunda_jornada_test.gd": 17.0,
    "test/escenas/palanca_test.gd": 16.0,
    "test/escenas/cierre_anticipado_en_el_almacen_test.gd": 15.0,
    "test/escenas/corte_de_luz_en_el_almacen_test.gd": 14.0,
    "test/escenas/botones_tactiles_en_el_almacen_test.gd": 12.0,
    "test/escenas/puestos/caja_registradora_test.gd": 12.0,
    "test/escenas/puestos_en_el_area_segura_test.gd": 12.0,
    "test/escenas/pistas_de_la_segunda_jornada_test.gd": 11.0,
    "test/escenas/ventanilla_con_el_dedo_test.gd": 11.0,
    "test/escenas/jornada_integrada_test.gd": 11.0,
    "test/escenas/objetos/mopa_en_el_balde_fisica_test.gd": 11.0,
    "test/escenas/celular_en_el_almacen_test.gd": 10.0,
    "test/escenas/anomalia_de_la_segunda_jornada_test.gd": 10.0,
    "test/escenas/cierre_de_la_segunda_jornada_test.gd": 9.0,
    "test/escenas/joystick_tactil_en_el_almacen_test.gd": 9.0,
    "test/escenas/apertura_sorteada_test.gd": 9.0,
    "test/escenas/cierre_del_almacen_test.gd": 9.0,
    "test/escenas/entrada_a_la_noche_en_el_almacen_test.gd": 8.0,
    "test/escenas/respuesta_al_toque_tactil_test.gd": 8.0,
    "test/escenas/router_del_wifi_en_el_almacen_test.gd": 8.0,
    "test/escenas/objetos/caja_que_recibe_y_cuenta_test.gd": 8.0,
    "test/escenas/tickets_del_cierre_test.gd": 8.0,
    "test/escenas/nota_bajo_la_puerta_test.gd": 8.0,
    "test/escenas/mopa_dentro_del_balde_escena_test.gd": 7.0,
    "test/escenas/un_texto_por_vez_test.gd": 7.0,
    "test/escenas/freezer_fuera_de_servicio_test.gd": 6.0,
    "test/escenas/ausencia_en_el_almacen_test.gd": 6.0,
    "test/escenas/utiles_y_cajas_en_la_mano_test.gd": 6.0,
})
SEGUNDOS_POR_SUITE_NUEVA = 1.0
# Los otros gates comparten la última partición.
SEGUNDOS_RESERVADOS_PARA_GATES = 50.0


# Costo aproximado de levantar un segundo proceso Godot en un mismo worker.
SEGUNDOS_ARRANQUE_GRUPO_EXTRA = 4.0

# Estas suites afirman pasos de simulación y estado físico a 60 Hz, sin depender de
# duración real ni relojes monotónicos, y aceleran de forma verificada con `--fixed-fps 60`.
SUITES_FISICA_60: frozenset[str] = frozenset({
    "test/escenas/freezer_fuera_de_servicio_test.gd",
    "test/escenas/jornada_integrada_test.gd",
    "test/escenas/puestos/caja_registradora_test.gd",
    "test/escenas/reposicion_manual_test.gd",
})


@dataclass(frozen=True)
class GrupoTests:
    suites: tuple[str, ...]
    fps_fijos: int | None = None

    @property
    def nombre(self) -> str:
        return "normal" if self.fps_fijos is None else "fisica60"


def agrupar_suites(suites: list[str]) -> tuple[GrupoTests, ...]:
    normalizadas = sorted(_ruta_relativa(ruta) for ruta in suites)
    if len(set(normalizadas)) != len(normalizadas):
        raise ValueError("la lista contiene suites duplicadas")
    normales = tuple(ruta for ruta in normalizadas if ruta not in SUITES_FISICA_60)
    fisicas = tuple(ruta for ruta in normalizadas if ruta in SUITES_FISICA_60)
    return tuple(
        grupo for grupo in (GrupoTests(normales), GrupoTests(fisicas, 60)) if grupo.suites
    )


@dataclass(frozen=True)
class ParticionTests:
    indice: int
    total: int

    def __post_init__(self) -> None:
        if self.total < 1 or not 0 <= self.indice < self.total:
            raise ValueError("la partición requiere 0 <= índice < total y total positivo")

    @classmethod
    def desde_texto(cls, texto: str) -> "ParticionTests":
        try:
            indice, total = texto.split("/")
            return cls(int(indice), int(total))
        except ValueError as error:
            raise ValueError(
                "la partición debe tener la forma ÍNDICE/TOTAL, por ejemplo 0/4"
            ) from error


def _ruta_relativa(ruta: str) -> str:
    normalizada = PurePosixPath(ruta.replace("\\", "/"))
    if (
        normalizada.is_absolute()
        or not normalizada.parts
        or ".." in normalizada.parts
        or ":" in str(normalizada)
    ):
        raise ValueError(f"la suite debe tener una ruta relativa al proyecto: {ruta!r}")
    return normalizada.as_posix()


def _validar_suites(suites: list[str]) -> list[str]:
    normalizadas = sorted(_ruta_relativa(ruta) for ruta in suites)
    if len(set(normalizadas)) != len(normalizadas):
        raise ValueError("la lista contiene suites duplicadas")
    return normalizadas


def _validar_estimaciones(
    segundos_estimados: Mapping[str, float] | None,
) -> dict[str, float]:
    estimaciones = SEGUNDOS_ESTIMADOS if segundos_estimados is None else segundos_estimados
    costos: dict[str, float] = {}
    for ruta, segundos in estimaciones.items():
        normalizada = _ruta_relativa(ruta)
        if normalizada in costos:
            raise ValueError("las estimaciones contienen suites duplicadas")
        if (
            isinstance(segundos, bool)
            or not isinstance(segundos, (int, float))
            or not math.isfinite(segundos)
            or segundos <= 0
        ):
            raise ValueError(f"el costo estimado debe ser finito y positivo: {ruta!r}")
        costos[normalizada] = segundos
    return costos


def _asignar_lotes(
    suites: list[str],
    total: int,
    segundos_estimados: Mapping[str, float] | None = None,
    reservar_ultima: float = 0.0,
) -> list[list[str]]:
    normalizadas = _validar_suites(suites)
    costos = _validar_estimaciones(segundos_estimados)
    cargas = [0.0] * total
    cargas[-1] = reservar_ultima
    asignadas: list[list[str]] = [[] for _ in range(total)]
    for ruta in sorted(
        normalizadas,
        key=lambda ruta: (-costos.get(ruta, SEGUNDOS_POR_SUITE_NUEVA), ruta),
    ):
        indice = min(
            range(total),
            key=lambda indice: (
                bool(asignadas[indice]),
                cargas[indice],
                indice,
            ),
        )
        asignadas[indice].append(ruta)
        cargas[indice] += costos.get(ruta, SEGUNDOS_POR_SUITE_NUEVA)
    return [sorted(lote) for lote in asignadas]


def seleccionar_suites(
    suites: list[str],
    particion: ParticionTests,
    segundos_estimados: Mapping[str, float] | None = None,
) -> list[str]:
    asignadas = _asignar_lotes(
        suites,
        particion.total,
        segundos_estimados,
        reservar_ultima=SEGUNDOS_RESERVADOS_PARA_GATES,
    )
    seleccionadas = asignadas[particion.indice]
    if not seleccionadas:
        raise ValueError(f"la partición {particion.indice}/{particion.total} no contiene suites")
    return seleccionadas


def repartir_en_lotes(
    suites: list[str],
    cantidad: int,
    segundos_estimados: Mapping[str, float] | None = None,
) -> list[list[str]]:
    """Reparte las suites en hasta `cantidad` lotes parejos para correr workers en paralelo."""
    if isinstance(cantidad, bool) or not isinstance(cantidad, int) or cantidad < 1:
        raise ValueError("la cantidad de workers debe ser un entero positivo")
    normalizadas = _validar_suites(suites)
    if not normalizadas:
        return []
    total = min(cantidad, len(normalizadas))
    return _asignar_lotes(normalizadas, total, segundos_estimados, reservar_ultima=0.0)


def repartir_grupos_en_workers(
    grupos: tuple[GrupoTests, ...],
    cantidad: int,
    segundos_estimados: Mapping[str, float] | None = None,
) -> list[list[GrupoTests]]:
    """Reparte todos los grupos en hasta `cantidad` workers concurrentes sin barreras entre grupos."""
    if isinstance(cantidad, bool) or not isinstance(cantidad, int) or cantidad < 1:
        raise ValueError("la cantidad de workers debe ser un entero positivo")
    activos = [grupo for grupo in grupos if grupo.suites]
    if not activos:
        return []
    if len(activos) == 1:
        grupo = activos[0]
        return [
            [GrupoTests(tuple(lote), grupo.fps_fijos)]
            for lote in repartir_en_lotes(list(grupo.suites), cantidad, segundos_estimados)
        ]
    costos = _validar_estimaciones(segundos_estimados)
    total_suites = sum(len(grupo.suites) for grupo in activos)
    total_workers = min(cantidad, total_suites)
    costo_por_grupo = [
        sum(costos.get(ruta, SEGUNDOS_POR_SUITE_NUEVA) for ruta in grupo.suites)
        for grupo in activos
    ]
    costo_total = sum(costo_por_grupo)
    indice_mayor = max(
        range(len(activos)),
        key=lambda i: (costo_por_grupo[i], len(activos[i].suites)),
    )
    cargas = [0.0] * total_workers
    planes: list[list[GrupoTests]] = [[] for _ in range(total_workers)]

    for indice, grupo in enumerate(activos):
        if indice == indice_mayor:
            continue
        proporcion = costo_por_grupo[indice] / costo_total if costo_total > 0 else 0.0
        shards = min(
            total_workers,
            len(grupo.suites),
            max(1, round(total_workers * proporcion)),
        )
        for lote in repartir_en_lotes(list(grupo.suites), shards, costos):
            elegido = min(range(total_workers), key=lambda i: (cargas[i], i))
            planes[elegido].append(GrupoTests(tuple(lote), grupo.fps_fijos))
            costo_lote = sum(costos.get(ruta, SEGUNDOS_POR_SUITE_NUEVA) for ruta in lote)
            cargas[elegido] += costo_lote + SEGUNDOS_ARRANQUE_GRUPO_EXTRA

    mayor = activos[indice_mayor]
    lotes_mayor: list[list[str]] = [[] for _ in range(total_workers)]
    for ruta in sorted(
        _validar_suites(list(mayor.suites)),
        key=lambda ruta: (-costos.get(ruta, SEGUNDOS_POR_SUITE_NUEVA), ruta),
    ):
        elegido = min(range(total_workers), key=lambda i: (cargas[i], i))
        lotes_mayor[elegido].append(ruta)
        cargas[elegido] += costos.get(ruta, SEGUNDOS_POR_SUITE_NUEVA)

    for indice, lote in enumerate(lotes_mayor):
        if lote:
            planes[indice].insert(0, GrupoTests(tuple(sorted(lote)), mayor.fps_fijos))
    return [plan for plan in planes if plan]


UMBRAL_SUITE_SIN_ESTIMAR = 15.0
FACTOR_DERIVA_ESTIMACION = 2.0
MINIMO_DERIVA_SEGUNDOS = 10.0


def _segundos_del_atributo(valor: str | None) -> float:
    if not valor:
        return 0.0
    try:
        segundos = float(valor)
    except ValueError:
        return 0.0
    if not math.isfinite(segundos) or segundos < 0:
        return 0.0
    return segundos


def leer_reporte(suites: list[str], xml: str) -> dict[str, float]:
    """Valida cobertura de suites en JUnit y devuelve la duración en segundos por ruta."""
    try:
        raiz = ElementTree.fromstring(xml)
    except ElementTree.ParseError as error:
        raise ValueError(f"el reporte JUnit no es XML válido: {error}") from error
    if raiz.tag != "testsuites":
        raise ValueError("el reporte JUnit no contiene testsuites")
    ejecutadas: list[str] = []
    tiempos: dict[str, float] = {}
    for suite in raiz.findall("testsuite"):
        nombre = suite.get("name", "")
        paquete = suite.get("package", "")
        if not nombre or not paquete:
            raise ValueError("el reporte contiene una suite sin nombre o paquete")
        ruta = _ruta_relativa(f"{paquete}/{nombre}.gd")
        casos = int(suite.get("tests", "0"))
        if casos < 1 or len(suite.findall("testcase")) != casos:
            raise ValueError(f"el reporte contiene una suite sin todos sus casos: {ruta}")
        ejecutadas.append(ruta)
        tiempos[ruta] = _segundos_del_atributo(suite.get("time"))
    comprobar_cobertura(suites, ejecutadas)
    return {ruta: tiempos[ruta] for ruta in sorted(tiempos)}


def comprobar_reporte(suites: list[str], xml: str) -> list[str]:
    """Un exit cero con descubrimiento vacío no demuestra que corrieron los archivos pedidos."""
    return list(leer_reporte(suites, xml))


def comprobar_cobertura(suites: list[str], ejecutadas: list[str]) -> list[str]:
    esperadas = Counter(_ruta_relativa(ruta) for ruta in suites)
    observadas = Counter(_ruta_relativa(ruta) for ruta in ejecutadas)
    if not esperadas or esperadas != observadas:
        faltantes = sorted((esperadas - observadas).elements())
        sobrantes = sorted((observadas - esperadas).elements())
        raise ValueError(
            f"cobertura de suites incompleta: faltantes={faltantes}, sobrantes={sobrantes}"
        )
    return sorted(ejecutadas)


def alertas_de_tiempos(
    tiempos: Mapping[str, float],
    segundos_estimados: Mapping[str, float] | None = None,
    *,
    umbral_sin_estimar: float = UMBRAL_SUITE_SIN_ESTIMAR,
    factor_deriva: float = FACTOR_DERIVA_ESTIMACION,
    minimo_deriva: float = MINIMO_DERIVA_SEGUNDOS,
) -> list[str]:
    """Detecta suites lentas sin estimar o desviadas respecto a `SEGUNDOS_ESTIMADOS`."""
    costos = _validar_estimaciones(segundos_estimados)
    alertas: list[str] = []
    for ruta, real in sorted(tiempos.items(), key=lambda par: (-par[1], par[0])):
        estimada = costos.get(ruta)
        if estimada is None:
            if real >= umbral_sin_estimar:
                alertas.append(
                    f"{ruta}: {real:.1f}s (sin estimar en SEGUNDOS_ESTIMADOS; "
                    f"umbral {umbral_sin_estimar:.0f}s)"
                )
        elif real >= minimo_deriva and real > estimada * factor_deriva:
            alertas.append(f"{ruta}: {real:.1f}s (estimada {estimada:.1f}s, >{factor_deriva:g}x)")
    return alertas


def resumen_de_tiempos(
    tiempos: Mapping[str, float],
    segundos_estimados: Mapping[str, float] | None = None,
    *,
    top: int = 5,
) -> str:
    """Resumen compacto de tiempos JUnit y deriva para consola."""
    total = sum(tiempos.values())
    if total <= 0.0:
        return ""
    mas_lentas = [
        (r, s) for r, s in sorted(tiempos.items(), key=lambda par: (-par[1], par[0]))[:top] if s > 0
    ]
    top_texto = ", ".join(f"{PurePosixPath(r).name} {s:.1f}s" for r, s in mas_lentas)
    lineas = [f"Tiempos JUnit: {total:.1f}s total | Top {len(mas_lentas)}: {top_texto}"]
    alertas = alertas_de_tiempos(tiempos, segundos_estimados)
    if alertas:
        lineas.append("Deriva de tiempos (revisar rendimiento o recalibrar SEGUNDOS_ESTIMADOS):")
        lineas.extend(f"  - {alerta}" for alerta in alertas)
    return "\n".join(lineas)


def resumen_markdown_de_tiempos(
    alcance: str,
    tiempos: Mapping[str, float],
    segundos_estimados: Mapping[str, float] | None = None,
    *,
    top: int = 8,
) -> str:
    """Tabla Markdown para `$GITHUB_STEP_SUMMARY` con las suites más lentas y alertas de deriva."""
    total = sum(tiempos.values())
    if total <= 0.0:
        return ""
    costos = _validar_estimaciones(segundos_estimados)
    mas_lentas = [
        (r, s) for r, s in sorted(tiempos.items(), key=lambda par: (-par[1], par[0]))[:top] if s > 0
    ]
    lineas = [
        f"### {alcance} — {total:.1f}s JUnit ({len(tiempos)} suites)",
        "",
        "| Suite | Real | Estimada |",
        "|---|---:|---:|",
    ]
    for ruta, real in mas_lentas:
        estimada = costos.get(ruta)
        est_texto = f"{estimada:.1f}s" if estimada is not None else "—"
        lineas.append(f"| `{ruta}` | {real:.1f}s | {est_texto} |")
    alertas = alertas_de_tiempos(tiempos, segundos_estimados)
    if alertas:
        lineas.extend(["", "**Alertas de deriva:**"])
        lineas.extend(f"- {alerta}" for alerta in alertas)
    lineas.append("")
    return "\n".join(lineas)


def formatear_estimaciones(tiempos: Mapping[str, float], umbral: float = 6.0) -> str:
    """Genera el diccionario `SEGUNDOS_ESTIMADOS` listo para pegar a partir de tiempos reales."""
    ordenadas = [
        (ruta, round(segundos))
        for ruta, segundos in sorted(tiempos.items(), key=lambda par: (-par[1], par[0]))
        if segundos >= umbral
    ]
    lineas = ["SEGUNDOS_ESTIMADOS: Mapping[str, float] = MappingProxyType({"]
    for ruta, segundos in ordenadas:
        lineas.append(f'    "{ruta}": {float(segundos):.1f},')
    lineas.append("})")
    return "\n".join(lineas)


def cargar_tiempos_de_carpeta(carpeta: Path) -> dict[str, float]:
    """Recoge duraciones por suite de todos los `results.xml` bajo una carpeta de reportes."""
    tiempos: dict[str, float] = {}
    for archivo in sorted(carpeta.rglob("results.xml")):
        try:
            raiz = ElementTree.fromstring(archivo.read_text(encoding="utf-8"))
        except (OSError, ElementTree.ParseError):
            continue
        for suite in raiz.findall("testsuite"):
            nombre = suite.get("name", "")
            paquete = suite.get("package", "")
            if not nombre or not paquete:
                continue
            ruta = _ruta_relativa(f"{paquete}/{nombre}.gd")
            tiempos[ruta] = max(tiempos.get(ruta, 0.0), _segundos_del_atributo(suite.get("time")))
    return dict(sorted(tiempos.items()))


if __name__ == "__main__":
    import argparse
    import sys

    sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
    from lib.consola import configurar

    configurar()

    parser = argparse.ArgumentParser(
        description="Imprime el bloque SEGUNDOS_ESTIMADOS calibrado desde reportes JUnit."
    )
    parser.add_argument(
        "carpeta",
        nargs="?",
        default="reports",
        help="carpeta raíz donde buscar archivos results.xml (por defecto: reports)",
    )
    parser.add_argument(
        "--umbral",
        type=float,
        default=6.0,
        help="duración mínima en segundos para incluir una suite (por defecto: 6.0)",
    )
    args = parser.parse_args()
    objetivo = Path(args.carpeta)
    corridas = sorted(
        (p for p in objetivo.glob("suite-*") if p.is_dir()),
        key=lambda p: p.stat().st_mtime,
    )
    if corridas and not list(objetivo.glob("particion-*")):
        objetivo = corridas[-1]
        print(f"# Calibrado desde {objetivo.as_posix()}", file=sys.stderr)
    encontrados = cargar_tiempos_de_carpeta(objetivo)
    if not encontrados:
        print(f"No se encontraron reportes JUnit en {objetivo}.", file=sys.stderr)
        sys.exit(1)
    print(formatear_estimaciones(encontrados, umbral=args.umbral))

