"""Una suite pertenece a una sola partición, independientemente del orden y la plataforma."""

import math
from collections import Counter
from collections.abc import Mapping
from dataclasses import dataclass
from pathlib import PurePosixPath
from types import MappingProxyType
from xml.etree import ElementTree


# Suites de 8 s o más según el JUnit de staging (corrida 50917606989, commit c240ca9ea).
# El tiempo de capa_tactil_con_tope_test.gd viene del JUnit de la corrida 50917876810.
# Son estimaciones para balancear particiones, nunca el inventario.
SEGUNDOS_ESTIMADOS: Mapping[str, float] = MappingProxyType({
    "test/escenas/puestos_tactiles_en_el_almacen_test.gd": 476.0,
    "test/escenas/botones_tactiles_en_el_almacen_test.gd": 430.0,
    "test/escenas/ventanilla_con_el_dedo_test.gd": 387.0,
    "test/escenas/respuesta_al_toque_tactil_test.gd": 316.0,
    "test/escenas/capa_tactil_con_tope_test.gd": 267.0,
    "test/escenas/joystick_tactil_en_el_almacen_test.gd": 256.0,
    "test/escenas/juego_en_el_area_segura_test.gd": 150.0,
    "test/escenas/puestos_en_el_area_segura_test.gd": 145.0,
    "test/escenas/vista_al_paso_tactil_test.gd": 140.0,
    "test/escenas/puestos_apaisado_tactil_test.gd": 138.0,
    "test/escenas/celular_tactil_en_el_almacen_test.gd": 109.0,
    "test/escenas/reposicion_manual_test.gd": 88.0,
    "test/escenas/modo_tactil_en_el_almacen_test.gd": 79.0,
    "test/escenas/un_texto_por_vez_test.gd": 57.0,
    "test/escenas/celular_de_ejemplo_en_el_almacen_test.gd": 51.0,
    "test/escenas/router_del_wifi_en_el_almacen_test.gd": 44.0,
    "test/escenas/atencion_de_la_segunda_jornada_test.gd": 36.0,
    "test/escenas/puestos/caja_registradora_test.gd": 29.0,
    "test/escenas/jornada_integrada_test.gd": 27.0,
    "test/escenas/anomalia_de_la_segunda_jornada_test.gd": 24.0,
    "test/escenas/entrada_bloqueada_salvo_debug_test.gd": 24.0,
    "test/escenas/cierre_anticipado_en_el_almacen_test.gd": 23.0,
    "test/escenas/interaccion_directa_con_el_comprador_test.gd": 22.0,
    "test/escenas/corte_de_luz_en_el_almacen_test.gd": 21.0,
    "test/escenas/palanca_test.gd": 20.0,
    "test/escenas/freezer_fuera_de_servicio_test.gd": 19.0,
    "test/escenas/pistas_de_la_segunda_jornada_test.gd": 18.0,
    "test/escenas/ausencia_en_el_almacen_test.gd": 15.0,
    "test/escenas/cierre_de_la_segunda_jornada_test.gd": 15.0,
    "test/escenas/devolucion_en_el_almacen_test.gd": 15.0,
    "test/escenas/celular_en_el_almacen_test.gd": 15.0,
    "test/escenas/objetos/mopa_en_el_balde_fisica_test.gd": 15.0,
    "test/escenas/mopa_dentro_del_balde_escena_test.gd": 13.0,
    "test/dominio/almacen/dialogos_de_cami_y_tia_test.gd": 13.0,
    "test/escenas/entrada_a_la_noche_en_el_almacen_test.gd": 13.0,
    "test/escenas/tickets_del_cierre_test.gd": 12.0,
    "test/escenas/apertura_sorteada_test.gd": 12.0,
    "test/escenas/objetos/caja_que_recibe_y_cuenta_test.gd": 12.0,
    "test/escenas/cierre_del_almacen_test.gd": 11.0,
    "test/escenas/nota_bajo_la_puerta_test.gd": 10.0,
    "test/escenas/atencion_de_la_primera_jornada_test.gd": 9.0,
    "test/escenas/consecuencias_del_contenedor_test.gd": 9.0,
    "test/escenas/cierre_de_la_prueba_en_el_almacen_test.gd": 9.0,
    "test/escenas/utiles_y_cajas_en_la_mano_test.gd": 9.0,
})
SEGUNDOS_POR_SUITE_NUEVA = 1.0
# Los otros gates comparten la última partición.
SEGUNDOS_RESERVADOS_PARA_GATES = 50.0


# Suites que requieran ejecución aislada a `--fixed-fps 60`. Hoy vacío: todas corren en reloj normal.
SUITES_FISICA_60: frozenset[str] = frozenset()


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


def comprobar_reporte(suites: list[str], xml: str) -> list[str]:
    """Un exit cero con descubrimiento vacío no demuestra que corrieron los archivos pedidos."""
    try:
        raiz = ElementTree.fromstring(xml)
    except ElementTree.ParseError as error:
        raise ValueError(f"el reporte JUnit no es XML válido: {error}") from error
    if raiz.tag != "testsuites":
        raise ValueError("el reporte JUnit no contiene testsuites")
    ejecutadas = []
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
    return comprobar_cobertura(suites, ejecutadas)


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
