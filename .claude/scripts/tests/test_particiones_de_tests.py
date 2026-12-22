"""Particionar conserva todas las suites y exige evidencia nueva de que corrieron."""

import io
import json
import re
import tempfile
import unittest
from collections import Counter
from contextlib import redirect_stderr, redirect_stdout
from pathlib import Path
from unittest.mock import patch

import verificar
from lib.particiones_de_tests import (
    SEGUNDOS_ESTIMADOS,
    SEGUNDOS_POR_SUITE_NUEVA,
    SEGUNDOS_RESERVADOS_PARA_GATES,
    ParticionTests,
    agrupar_suites,
    comprobar_cobertura,
    comprobar_reporte,
    seleccionar_suites,
)


RAIZ = Path(__file__).resolve().parents[3]
# La holgura que se tolera entre la partición más cargada y la más liviana.
HOLGURA_ENTRE_PARTICIONES = 1.25
SUITES = ["test/dominio/ejemplo_test.gd", "test/escenas/ejemplo_test.gd"]
XML = """<testsuites tests="2">
<testsuite name="ejemplo_test" package="test/dominio" tests="1">
<testcase name="test_regla" /></testsuite>
<testsuite name="ejemplo_test" package="test/escenas" tests="1">
<testcase name="test_escena" /></testsuite>
</testsuites>"""
FISICAS = [
    "test/escenas/agarre_fisico_test.gd",
    "test/escenas/lo_soltado_fuera_de_los_solidos_test.gd",
]


def reporte(suites):
    return "<testsuites>" + "".join(
        f'<testsuite name="{Path(ruta).stem}" package="{Path(ruta).parent.as_posix()}" '
        'tests="1"><testcase name="test_regla" /></testsuite>' for ruta in suites
    ) + "</testsuites>"


class GruposTemporales(unittest.TestCase):
    def test_solo_las_rutas_configuradas_reciben_fps_fijos(self):
        nueva = "test/escenas/nueva_fisica_test.gd"
        suites = [*SUITES, nueva, *FISICAS]
        with patch("lib.particiones_de_tests.SUITES_FISICA_60", frozenset(FISICAS)):
            normal, fisica = agrupar_suites(list(reversed(suites)))
        self.assertEqual((normal.nombre, normal.fps_fijos), ("normal", None))
        self.assertEqual((fisica.nombre, fisica.fps_fijos), ("fisica60", 60))
        self.assertEqual(normal.suites, tuple(sorted([*SUITES, nueva])))
        self.assertEqual(fisica.suites, tuple(FISICAS))
        self.assertEqual(Counter(normal.suites + fisica.suites), Counter(suites))

    def test_omite_grupos_vacios_y_normaliza_rutas(self):
        self.assertEqual(agrupar_suites([]), ())
        self.assertEqual(len(agrupar_suites(SUITES)), 1)
        with patch("lib.particiones_de_tests.SUITES_FISICA_60", frozenset(FISICAS)):
            grupo, = agrupar_suites([ruta.replace("/", "\\") for ruta in FISICAS])
        self.assertEqual(grupo.suites, tuple(FISICAS))
        self.assertEqual(grupo.fps_fijos, 60)

    def test_rechaza_rutas_invalidas_y_duplicadas(self):
        for suites in ([SUITES[0], SUITES[0].replace("/", "\\")], ["../test.gd"]):
            with self.subTest(suites=suites), self.assertRaises(ValueError):
                agrupar_suites(suites)


class SeleccionDeSuites(unittest.TestCase):
    def test_las_particiones_cubren_cada_suite_exactamente_una_vez(self):
        suites = [f"test/escenas/suite_{numero}_test.gd" for numero in range(200)]
        particiones = [seleccionar_suites(suites, ParticionTests(i, 4)) for i in range(4)]
        self.assertEqual(Counter(ruta for parte in particiones for ruta in parte), Counter(suites))
        self.assertTrue(all(particiones))

    def test_balancea_costos_y_reserva_tiempo_para_los_gates_de_la_ultima(self):
        costos = {"a.gd": 100.0, "b.gd": 80.0, "c.gd": 50.0, "d.gd": 20.0}
        particiones = [
            seleccionar_suites(list(costos), ParticionTests(i, 2), costos) for i in range(2)
        ]
        self.assertEqual(particiones, [["a.gd", "c.gd"], ["b.gd", "d.gd"]])
        self.assertEqual(
            [sum(costos[ruta] for ruta in parte) for parte in particiones], [150.0, 100.0]
        )

    def test_asigna_las_suites_mas_costosas_primero(self):
        costos = {"a.gd": 1.0, "b.gd": 90.0, "c.gd": 100.0, "d.gd": 80.0}
        self.assertEqual(
            seleccionar_suites(list(costos), ParticionTests(0, 2), costos), ["c.gd", "d.gd"]
        )
        self.assertEqual(
            seleccionar_suites(list(costos), ParticionTests(1, 2), costos), ["a.gd", "b.gd"]
        )

    def test_desempata_por_ruta_y_por_indice_con_cualquier_total(self):
        costos = {f"{letra}.gd": 60.0 for letra in "fedcba"}
        particiones = [
            seleccionar_suites(list(costos), ParticionTests(i, 3), costos) for i in range(3)
        ]
        self.assertEqual(
            particiones, [["a.gd", "d.gd"], ["b.gd", "e.gd"], ["c.gd", "f.gd"]]
        )

    def test_una_suite_nueva_cuesta_un_segundo_y_una_borrada_no_se_ejecuta(self):
        suites = ["a.gd", "b.gd", "nueva.gd"]
        costos = {"a.gd": 100.0, "b.gd": 100.0, "borrada.gd": 1000.0}
        self.assertEqual(
            seleccionar_suites(suites, ParticionTests(0, 2), costos), ["a.gd", "nueva.gd"]
        )
        self.assertEqual(seleccionar_suites(suites, ParticionTests(1, 2), costos), ["b.gd"])
        self.assertEqual(
            seleccionar_suites(suites, ParticionTests(0, 2), {**costos, "nueva.gd": 1.0}),
            seleccionar_suites(suites, ParticionTests(0, 2), costos),
        )

    def test_el_orden_de_descubrimiento_no_cambia_la_asignacion(self):
        suites = [f"test/dominio/suite_{numero}_test.gd" for numero in range(100)]
        for indice in range(4):
            with self.subTest(indice=indice):
                particion = ParticionTests(indice, 4)
                self.assertEqual(
                    seleccionar_suites(suites, particion),
                    seleccionar_suites(list(reversed(suites)), particion),
                )

    def test_la_reserva_no_deja_un_runner_vacio_si_alcanzan_las_suites(self):
        suites = ["a.gd", "b.gd", "c.gd", "d.gd"]
        particiones = [
            seleccionar_suites(suites, ParticionTests(i, 4), {}) for i in range(4)
        ]
        self.assertEqual(particiones, [["a.gd"], ["b.gd"], ["c.gd"], ["d.gd"]])

    def test_las_estimaciones_vigentes_reparten_las_suites_del_checkout_parejo(self):
        flujo = (RAIZ / ".github/workflows/verify.yml").read_text(encoding="utf-8")
        total = len(re.findall(r"^\s+- particion: \d+$", flujo, re.MULTILINE))
        self.assertGreater(total, 1)
        suites = sorted(
            ruta.relative_to(RAIZ).as_posix() for ruta in (RAIZ / "test").rglob("*_test.gd")
        )
        cargas = []
        for indice in range(total):
            elegidas = seleccionar_suites(suites, ParticionTests(indice, total))
            carga = sum(SEGUNDOS_ESTIMADOS.get(ruta, SEGUNDOS_POR_SUITE_NUEVA) for ruta in elegidas)
            cargas.append(carga + (SEGUNDOS_RESERVADOS_PARA_GATES if indice == total - 1 else 0.0))
        self.assertLessEqual(max(cargas), min(cargas) * HOLGURA_ENTRE_PARTICIONES, cargas)

    def test_normaliza_barras_y_puntos_antes_de_asignar(self):
        unix = [f"test/dominio/ejemplo_{numero}_test.gd" for numero in range(100)]
        windows = [".\\" + ruta.replace("/", "\\") for ruta in unix]
        costos = {ruta: float(numero + 1) for numero, ruta in enumerate(unix)}
        costos_windows = {".\\" + ruta.replace("/", "\\"): costo for ruta, costo in costos.items()}
        for indice in range(4):
            with self.subTest(indice=indice):
                particion = ParticionTests(indice, 4)
                self.assertEqual(
                    seleccionar_suites(windows, particion, costos_windows),
                    seleccionar_suites(unix, particion, costos),
                )

    def test_una_sola_particion_conserva_todas_las_suites(self):
        self.assertEqual(
            seleccionar_suites(list(reversed(SUITES)), ParticionTests(0, 1)), SUITES
        )

    def test_rechaza_parametros_invalidos(self):
        for texto in ("", "0", "0/0", "-1/4", "4/4", "1/-4", "a/4", "0/4/2"):
            with self.subTest(texto=texto), self.assertRaises(ValueError):
                ParticionTests.desde_texto(texto)

    def test_rechaza_indices_invalidos_tambien_sin_cli(self):
        for indice, total in ((-1, 4), (4, 4), (0, 0), (0, -1)):
            with self.subTest(indice=indice, total=total), self.assertRaises(ValueError):
                ParticionTests(indice, total)

    def test_rechaza_un_descubrimiento_vacio_y_una_particion_vacia(self):
        for suites in ([], ["abc"]):
            with self.subTest(suites=suites), self.assertRaisesRegex(ValueError, "no contiene"):
                seleccionar_suites(suites, ParticionTests(1, 4))

    def test_la_reserva_no_excluye_suites_de_una_particion_unica(self):
        self.assertEqual(seleccionar_suites(["nueva.gd"], ParticionTests(0, 1)), ["nueva.gd"])

    def test_rechaza_costos_invalidos(self):
        for costo in (0, -1, float("nan"), float("inf"), float("-inf"), True, "1", None):
            with self.subTest(costo=costo), self.assertRaises(ValueError):
                seleccionar_suites(["a.gd"], ParticionTests(0, 1), {"a.gd": costo})

    def test_rechaza_estimaciones_duplicadas_despues_de_normalizar(self):
        with self.assertRaisesRegex(ValueError, "duplicadas"):
            seleccionar_suites(
                ["test/a.gd"], ParticionTests(0, 1), {"test/a.gd": 1.0, "test\\a.gd": 2.0}
            )

    def test_rechaza_duplicados_despues_de_normalizar(self):
        with self.assertRaisesRegex(ValueError, "duplicadas"):
            seleccionar_suites(["test/a.gd", "test\\a.gd"], ParticionTests(0, 1))

    def test_rechaza_rutas_que_no_son_relativas_al_checkout(self):
        for ruta in ("", ".", "/test/a.gd", "C:\\test\\a.gd", "test/../a.gd"):
            with self.subTest(ruta=ruta), self.assertRaises(ValueError):
                seleccionar_suites([ruta], ParticionTests(0, 1))


class EvidenciaDeEjecucion(unittest.TestCase):
    def test_la_union_rechaza_grupos_ausentes_y_suites_repetidas(self):
        for ejecutadas in (SUITES[:1], [*SUITES, SUITES[0]]):
            with self.subTest(ejecutadas=ejecutadas), self.assertRaises(ValueError):
                comprobar_cobertura(SUITES, ejecutadas)

    def test_el_paquete_distingue_suites_con_el_mismo_nombre(self):
        self.assertEqual(comprobar_reporte(SUITES, XML), SUITES)

    def test_rechaza_una_suite_faltante_una_ajena_y_una_repetida(self):
        primero = '<testsuite name="ejemplo_test" package="test/dominio" tests="1">'
        cierre = '<testcase name="test_regla" /></testsuite>'
        for cuerpo in (primero + cierre, (primero + cierre) * 2, XML.replace("escenas", "ui")):
            xml = (
                cuerpo if cuerpo.startswith("<testsuites")
                else f"<testsuites>{cuerpo}</testsuites>"
            )
            with self.subTest(xml=xml), self.assertRaisesRegex(ValueError, "faltantes="):
                comprobar_reporte(SUITES, xml)

    def test_rechaza_xml_vacio_roto_o_sin_suites(self):
        for xml in ("", "<testsuites>", "<otra />", "<testsuites />"):
            with self.subTest(xml=xml), self.assertRaises(ValueError):
                comprobar_reporte(SUITES, xml)

    def test_rechaza_suites_sin_identidad_o_casos_ejecutados(self):
        for xml in (
            XML.replace('package="test/dominio"', ""),
            XML.replace('name="ejemplo_test"', ""),
            XML.replace('tests="1"', 'tests="0"'),
            XML.replace('tests="1"', 'tests="2"'),
            XML.replace('<testcase name="test_regla" />', ""),
        ):
            with self.subTest(xml=xml), self.assertRaises(ValueError):
                comprobar_reporte(SUITES, xml)


class CableadoDeLaSuite(unittest.TestCase):
    def _correr_suite(self, particion, xml=XML, codigo=0, suites=SUITES, repetido=False):
        self.temporal = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporal.cleanup)
        self.raiz = Path(self.temporal.name)
        self.comandos = []
        anterior = self.raiz / "reports" / "report_anterior"
        anterior.mkdir(parents=True)
        (anterior / "results.xml").write_text(XML, encoding="utf-8")

        def correr(nodo, comando, **opciones):
            self.comandos.append((comando, opciones))
            if "-rd" in comando:
                reportes = self.raiz / comando[comando.index("-rd") + 1]
                contenido = xml.get(reportes.name) if isinstance(xml, dict) else xml
                if contenido is not None:
                    (reportes / "report_1").mkdir()
                    (reportes / "report_1" / "results.xml").write_text(
                        contenido, encoding="utf-8"
                    )
                    if repetido:
                        (reportes / "report_2").mkdir()
                        (reportes / "report_2" / "results.xml").write_text(
                            contenido, encoding="utf-8"
                        )
                retorno = codigo.get(reportes.name, 0) if isinstance(codigo, dict) else codigo
            else:
                retorno = 0
            return verificar.Resultado(
                nodo, retorno, "salida de gdUnit4", 0.1
            )

        with (
            patch.object(verificar, "RAIZ", self.raiz),
            patch.object(verificar, "scripts_gd", return_value=dict.fromkeys(suites, "")),
            patch.object(verificar, "resolver", return_value=("godot", None)),
            patch.object(verificar, "validar_motor", return_value={}),
            patch.object(verificar, "_correr", side_effect=correr),
        ):
            return verificar.nodo_tests(particion, workers=1)

    def test_pasa_archivos_individuales_y_conserva_evidencia(self):
        resultado = self._correr_suite(ParticionTests(0, 1))
        comando, opciones = self.comandos[1]
        entradas = [comando[i + 1] for i, valor in enumerate(comando) if valor == "-a"]
        self.assertEqual(entradas, SUITES)
        self.assertEqual(resultado.codigo, 0)
        self.assertIn("2/2 suites", resultado.aviso)
        self.assertIn("--continue", comando)
        self.assertIn("--ignoreHeadlessMode", comando)
        self.assertEqual(comando[comando.index("--remote-debug") + 1], "tcp://127.0.0.1:0")
        self.assertIn("entorno", opciones)
        directorio = comando[comando.index("-rd") + 1]
        self.assertFalse(Path(directorio).is_absolute())
        self.assertTrue(directorio.startswith("reports/particion-0-de-1-"))
        reportes = self.raiz / directorio
        self.assertEqual(reportes.name, "normal")
        self.assertNotIn("--fixed-fps", comando)
        self.assertEqual(
            (reportes / "suites-esperadas.txt").read_text(encoding="utf-8").splitlines(), SUITES
        )
        self.assertEqual(
            (reportes / "salida-gdunit4.log").read_text(encoding="utf-8"), "salida de gdUnit4"
        )
        self.assertIn("2/2 suites", (reportes / "cobertura.txt").read_text(encoding="utf-8"))
        raiz_reportes = reportes.parent
        self.assertEqual(
            json.loads((raiz_reportes / "grupos.json").read_text(encoding="utf-8")),
            [{"nombre": "normal", "suites": SUITES, "fps_fijos": None}],
        )
        self.assertIn("2/2 suites", (raiz_reportes / "cobertura.txt").read_text(encoding="utf-8"))

    def test_sin_particion_exige_archivos_explicitos_y_reportes_nuevos(self):
        resultado = self._correr_suite(None)
        comando, _ = self.comandos[1]
        self.assertEqual(resultado.codigo, 0)
        self.assertEqual(
            [comando[i + 1] for i, valor in enumerate(comando) if valor == "-a"], SUITES
        )
        self.assertTrue(comando[comando.index("-rd") + 1].startswith("reports/suite-"))

    def test_ambos_modos_local_y_particionado_importan_una_vez_y_aislan_relojes(self):
        suites = [*SUITES, *FISICAS]
        xml = {"normal": XML, "fisica60": reporte(FISICAS)}
        with patch("lib.particiones_de_tests.SUITES_FISICA_60", frozenset(FISICAS)):
            for particion in (None, ParticionTests(0, 1)):
                with self.subTest(particion=particion):
                    resultado = self._correr_suite(particion, xml, suites=suites)
                    self.assertEqual(resultado.codigo, 0)
                    self.assertAlmostEqual(resultado.segundos, 0.2)
                    self.assertEqual(len(self.comandos), 3)
                    self.assertIn("--import", self.comandos[0][0])
                    normal, fisica = [comando for comando, _ in self.comandos[1:]]
                    self.assertNotIn("--fixed-fps", normal)
                    self.assertEqual(fisica[fisica.index("--fixed-fps") + 1], "60")
                    self.assertEqual(
                        [fisica[i + 1] for i, valor in enumerate(fisica) if valor == "-a"], FISICAS
                    )
                    self.assertIn("4/4 suites", resultado.aviso)

    def test_un_grupo_ausente_no_se_rescata_con_el_reporte_del_otro(self):
        with patch("lib.particiones_de_tests.SUITES_FISICA_60", frozenset(FISICAS)):
            for faltante in ("normal", "fisica60"):
                xml = {"normal": XML, "fisica60": reporte(FISICAS), faltante: None}
                with self.subTest(faltante=faltante):
                    resultado = self._correr_suite(None, xml, suites=[*SUITES, *FISICAS])
                    self.assertEqual(resultado.codigo, 1)
                    self.assertEqual(len(self.comandos), 3)
                    self.assertIn("faltantes=", resultado.aviso)

    def test_un_solo_grupo_fisico_no_lanza_un_proceso_normal_vacio(self):
        with patch("lib.particiones_de_tests.SUITES_FISICA_60", frozenset(FISICAS)):
            resultado = self._correr_suite(None, reporte(FISICAS), suites=FISICAS)
        self.assertEqual(resultado.codigo, 0)
        self.assertEqual(len(self.comandos), 2)
        self.assertIn("--fixed-fps", self.comandos[1][0])

    def test_un_fallo_no_impide_el_otro_grupo_ni_se_oculta_con_su_exito(self):
        with patch("lib.particiones_de_tests.SUITES_FISICA_60", frozenset(FISICAS)):
            for fallido in ("normal", "fisica60"):
                with self.subTest(fallido=fallido):
                    resultado = self._correr_suite(
                        None, {"normal": XML, "fisica60": reporte(FISICAS)},
                        codigo={fallido: 3}, suites=[*SUITES, *FISICAS],
                    )
                    self.assertEqual(resultado.codigo, 3)
                    self.assertEqual(len(self.comandos), 3)

    def test_dos_xml_en_un_grupo_no_demuestran_una_ejecucion_unica(self):
        self.assertEqual(self._correr_suite(None, repetido=True).codigo, 1)

    def test_un_reporte_viejo_no_rescata_una_corrida_sin_suites(self):
        for particion in (None, ParticionTests(0, 1)):
            for xml in (None, "<testsuites />"):
                with self.subTest(particion=particion, xml=xml):
                    self.assertEqual(self._correr_suite(particion, xml).codigo, 1)

    def test_un_reporte_completo_no_oculta_el_codigo_de_fallo_del_motor(self):
        for xml in (XML, "<testsuites />"):
            with self.subTest(xml=xml):
                self.assertEqual(self._correr_suite(ParticionTests(0, 1), xml, codigo=3).codigo, 3)

    def test_un_fallo_de_importacion_no_lanza_los_tests(self):
        with (
            patch.object(verificar, "scripts_gd", return_value=dict.fromkeys(SUITES, "")),
            patch.object(verificar, "resolver", return_value=("godot", None)),
            patch.object(verificar, "validar_motor", return_value={}),
            patch.object(
                verificar, "_correr", return_value=verificar.Resultado("tests", 1, "", 0)
            ) as correr,
        ):
            self.assertEqual(verificar.nodo_tests(ParticionTests(0, 1)).codigo, 1)
            self.assertEqual(correr.call_count, 1)

    def test_motor_oficial_rechazado_no_lanza_importacion_ni_tests(self):
        with (
            patch.object(verificar, "scripts_gd", return_value=dict.fromkeys(SUITES, "")),
            patch.object(verificar, "resolver", return_value=("oficial", None)),
            patch.object(verificar, "validar_motor", side_effect=ValueError("sin parche")),
            patch.object(verificar, "_correr") as correr,
        ):
            resultado = verificar.nodo_tests()
        self.assertEqual(resultado.codigo, 1)
        self.assertIn("sin parche", resultado.salida)
        correr.assert_not_called()

    def test_godot_bin_oficial_pide_cambiar_la_variable_y_no_descargar(self):
        # La variable le gana a la copia gestionada: descargarla dejaría el mismo rojo.
        with (
            patch.object(verificar, "scripts_gd", return_value=dict.fromkeys(SUITES, "")),
            patch.object(verificar, "resolver", return_value=("oficial", verificar.ENTORNO)),
            patch.object(verificar, "validar_motor", side_effect=ValueError("sin parche")),
            patch.object(verificar, "_correr") as correr,
        ):
            resultado = verificar.nodo_tests()
        self.assertEqual(resultado.codigo, 1)
        self.assertIn("GODOT_BIN", resultado.salida)
        self.assertNotIn("descargar_godot_nativo.py descargar", resultado.salida)
        correr.assert_not_called()

    def test_copia_gestionada_con_manifiesto_incompleto_es_un_rojo_explicito(self):
        with (
            patch.object(verificar, "scripts_gd", return_value=dict.fromkeys(SUITES, "")),
            patch.object(verificar, "resolver", side_effect=KeyError("receta_sha256")),
            patch.object(verificar, "_correr") as correr,
        ):
            resultado = verificar.nodo_tests()
        self.assertEqual(resultado.codigo, 1)
        self.assertIn("Motor nativo no válido", resultado.salida)
        self.assertIn("descargar_godot_nativo.py descargar", resultado.salida)
        correr.assert_not_called()


class SeleccionDeNodos(unittest.TestCase):
    def _invocar(self, argumentos):
        llamadas = []

        def doble(nombre):
            def nodo(particion=None):
                llamadas.append((nombre, particion))
                return verificar.Resultado(nombre, 0, "", 0)

            nodo.__name__ = "nodo_" + nombre
            return nodo

        nodos = tuple(doble(n.__name__.removeprefix("nodo_")) for n in verificar.NODOS)
        with (
            patch.object(verificar, "NODOS", nodos),
            redirect_stdout(io.StringIO()),
            redirect_stderr(io.StringIO()),
            self.assertRaises(SystemExit) as salida,
        ):
            verificar.main(argumentos)
        return salida.exception.code, llamadas

    def test_los_gates_corren_una_vez_y_tests_en_cada_particion(self):
        llamadas = []
        for indice in range(4):
            codigo, nuevas = self._invocar(["--particion-tests", f"{indice}/4"])
            self.assertEqual(codigo, 0)
            esperados_en_esta = (
                {n.__name__.removeprefix("nodo_") for n in verificar.NODOS}
                if indice == 3 else {"tests"}
            )
            self.assertEqual({nombre for nombre, _ in nuevas}, esperados_en_esta)
            llamadas.extend(nuevas)
        esperados = {n.__name__.removeprefix("nodo_"): 1 for n in verificar.NODOS}
        esperados["tests"] = 4
        self.assertEqual(Counter(nombre for nombre, _ in llamadas), esperados)
        self.assertEqual(
            sorted(p.indice for nombre, p in llamadas if nombre == "tests"), [0, 1, 2, 3]
        )

    def test_sin_argumento_corre_todos_los_nodos_completos(self):
        codigo, llamadas = self._invocar([])
        self.assertEqual(codigo, 0)
        self.assertEqual(
            {nombre for nombre, _ in llamadas},
            {n.__name__.removeprefix("nodo_") for n in verificar.NODOS},
        )
        self.assertTrue(all(particion is None for _, particion in llamadas))

    def test_solo_tests_conserva_el_mismo_nodo_con_o_sin_particion(self):
        self.assertEqual(self._invocar(["--solo", "tests"]), (0, [("tests", None)]))
        self.assertEqual(
            self._invocar(["--solo", "tests", "--particion-tests", "0/1"]),
            (0, [("tests", ParticionTests(0, 1))]),
        )

    def test_un_argumento_invalido_no_lanza_ningun_nodo(self):
        for argumentos in (
            ["--particion-tests", "4/4"],
            ["--particion-tests", "0/0"],
            ["--particion-tests", "1/4", "--solo", "lint"],
            ["--workers-tests", "0"],
            ["--workers-tests", "2", "--solo", "lint"],
        ):
            with self.subTest(argumentos=argumentos):
                self.assertEqual(self._invocar(argumentos), (2, []))


class WorkersLocalesEnParalelo(unittest.TestCase):
    def test_repartir_en_lotes_divide_parejo_sin_reserva_de_gates(self):
        from lib.particiones_de_tests import repartir_en_lotes

        costos = {"a.gd": 100.0, "b.gd": 90.0, "c.gd": 50.0, "d.gd": 40.0}
        lotes = repartir_en_lotes(list(costos), 2, costos)
        self.assertEqual(lotes, [["a.gd", "d.gd"], ["b.gd", "c.gd"]])
        self.assertEqual(repartir_en_lotes(["a.gd"], 4, {"a.gd": 10.0}), [["a.gd"]])
        with self.assertRaises(ValueError):
            repartir_en_lotes(["a.gd"], 0)

    def test_workers_por_defecto_es_automatico_solo_sin_particion(self):
        from lib.particiones_de_tests import ParticionTests

        with patch("verificar.os.cpu_count", return_value=8):
            self.assertEqual(verificar._workers_para_grupo(10, None, None), 4)
            self.assertEqual(verificar._workers_para_grupo(4, None, None), 1)
            self.assertEqual(verificar._workers_para_grupo(10, ParticionTests(0, 2), None), 1)
            self.assertEqual(verificar._workers_para_grupo(10, None, 3), 3)
            self.assertEqual(verificar._workers_para_grupo(1, None, 3), 1)

    def test_nodo_tests_con_workers_aisla_entornos_y_verifica_cobertura_total(self):
        suites = [f"test/dominio/s{i}_test.gd" for i in range(4)]
        with tempfile.TemporaryDirectory() as tmp:
            raiz = Path(tmp)
            entornos_vistos: list[dict[str, str]] = []

            def correr(nodo, comando, **opciones):
                if "-rd" in comando:
                    entornos_vistos.append(opciones["entorno"])
                    reportes = raiz / comando[comando.index("-rd") + 1]
                    elegidas = [comando[i + 1] for i, v in enumerate(comando) if v == "-a"]
                    (reportes / "report_1").mkdir()
                    (reportes / "report_1" / "results.xml").write_text(
                        reporte(elegidas), encoding="utf-8"
                    )
                return verificar.Resultado(nodo, 0, "ok", 0.5)

            with (
                patch.object(verificar, "RAIZ", raiz),
                patch.object(verificar, "scripts_gd", return_value=dict.fromkeys(suites, "")),
                patch.object(verificar, "resolver", return_value=("godot", None)),
                patch.object(verificar, "validar_motor", return_value={}),
                patch.object(verificar, "_correr", side_effect=correr),
            ):
                resultado = verificar.nodo_tests(None, workers=2)

            self.assertEqual(resultado.codigo, 0)
            self.assertEqual(len(entornos_vistos), 2)
            clave = "APPDATA" if "APPDATA" in entornos_vistos[0] else "XDG_DATA_HOME"
            if clave in entornos_vistos[0]:
                self.assertNotEqual(entornos_vistos[0][clave], entornos_vistos[1][clave])
            self.assertIn("2 workers", resultado.aviso)
            self.assertIn("4/4 suites", resultado.aviso)

    def test_repartir_grupos_en_workers_combina_normal_y_fisica60_sin_barrera(self):
        from lib.particiones_de_tests import GrupoTests, repartir_grupos_en_workers

        grupos = (
            GrupoTests(("a.gd", "b.gd", "c.gd", "d.gd")),
            GrupoTests(("f1.gd",), 60),
        )
        costos = {"a.gd": 30.0, "b.gd": 25.0, "c.gd": 20.0, "d.gd": 15.0, "f1.gd": 24.0}
        planes = repartir_grupos_en_workers(grupos, 2, costos)
        self.assertEqual(len(planes), 2)
        vistas = [ruta for plan in planes for grupo in plan for ruta in grupo.suites]
        self.assertEqual(sorted(vistas), sorted(costos))
        self.assertTrue(any(g.fps_fijos == 60 for plan in planes for g in plan))
        self.assertEqual(
            sum(1 for plan in planes for g in plan if g.fps_fijos == 60), 1
        )
        with self.assertRaises(ValueError):
            repartir_grupos_en_workers(grupos, 0, costos)

    def test_nodo_tests_con_workers_ejecuta_normal_y_fisica60_en_mismo_pool(self):
        suites = [*SUITES, *FISICAS]
        with tempfile.TemporaryDirectory() as tmp:
            raiz = Path(tmp)
            llamadas: list[tuple[list[str], dict[str, str]]] = []

            def correr(nodo, comando, **opciones):
                if "-rd" in comando:
                    llamadas.append((comando, opciones["entorno"]))
                    reportes = raiz / comando[comando.index("-rd") + 1]
                    elegidas = [comando[i + 1] for i, v in enumerate(comando) if v == "-a"]
                    (reportes / "report_1").mkdir()
                    (reportes / "report_1" / "results.xml").write_text(
                        reporte(elegidas), encoding="utf-8"
                    )
                return verificar.Resultado(nodo, 0, "ok", 0.5)

            with (
                patch("lib.particiones_de_tests.SUITES_FISICA_60", frozenset(FISICAS)),
                patch.object(verificar, "RAIZ", raiz),
                patch.object(verificar, "scripts_gd", return_value=dict.fromkeys(suites, "")),
                patch.object(verificar, "resolver", return_value=("godot", None)),
                patch.object(verificar, "validar_motor", return_value={}),
                patch.object(verificar, "_correr", side_effect=correr),
            ):
                resultado = verificar.nodo_tests(None, workers=2)

            self.assertEqual(resultado.codigo, 0)
            self.assertIn("2 workers", resultado.aviso)
            self.assertIn("4/4 suites", resultado.aviso)
            self.assertTrue(any("--fixed-fps" in cmd for cmd, _ in llamadas))
            self.assertTrue(any("--fixed-fps" not in cmd for cmd, _ in llamadas))

    def test_workers_por_defecto_es_consistente_en_distintos_perfiles_de_cpu(self):
        esperados = {
            1: (1, 1),
            2: (1, 1),
            4: (1, 2),
            8: (1, 4),
        }
        for cpus, (pocas, muchas) in esperados.items():
            with self.subTest(cpus=cpus), patch("verificar.os.cpu_count", return_value=cpus):
                self.assertEqual(verificar._workers_para_grupo(2, None, None), pocas)
                self.assertEqual(verificar._workers_para_grupo(16, None, None), muchas)


class TelemetriaDeTiempos(unittest.TestCase):
    def test_leer_reporte_extrae_duraciones_en_segundos_y_tolera_ausentes(self):
        from lib.particiones_de_tests import leer_reporte

        xml = (
            "<testsuites>"
            '<testsuite name="ejemplo_test" package="test/dominio" tests="1" time="12.5">'
            '<testcase name="test_regla" />'
            "</testsuite>"
            '<testsuite name="ejemplo_test" package="test/escenas" tests="1">'
            '<testcase name="test_regla" />'
            "</testsuite>"
            "</testsuites>"
        )
        tiempos = leer_reporte(SUITES, xml)
        self.assertEqual(
            tiempos,
            {
                "test/dominio/ejemplo_test.gd": 12.5,
                "test/escenas/ejemplo_test.gd": 0.0,
            },
        )

    def test_alertas_detectan_suite_lenta_sin_estimar_y_deriva_mayor_al_doble(self):
        from lib.particiones_de_tests import alertas_de_tiempos

        estimadas = {
            "test/escenas/lenta_test.gd": 10.0,
            "test/escenas/chica_test.gd": 3.0,
        }
        tiempos = {
            "test/escenas/lenta_test.gd": 22.0,
            "test/escenas/chica_test.gd": 7.0,
            "test/escenas/nueva_pesada_test.gd": 16.0,
            "test/escenas/nueva_rapida_test.gd": 4.0,
        }
        alertas = alertas_de_tiempos(tiempos, estimadas)
        self.assertEqual(len(alertas), 2)
        self.assertTrue(any("lenta_test.gd" in a and ">2x" in a for a in alertas))
        self.assertTrue(any("nueva_pesada_test.gd" in a and "sin estimar" in a for a in alertas))

    def test_resumenes_y_formateo_de_estimaciones(self):
        from lib.particiones_de_tests import (
            cargar_tiempos_de_carpeta,
            formatear_estimaciones,
            resumen_de_tiempos,
            resumen_markdown_de_tiempos,
        )

        self.assertEqual(resumen_de_tiempos({"test/dominio/a_test.gd": 0.0}), "")
        tiempos = {
            "test/escenas/a_test.gd": 18.4,
            "test/escenas/b_test.gd": 5.2,
        }
        consola = resumen_de_tiempos(tiempos, {"test/escenas/a_test.gd": 8.0})
        self.assertIn("23.6s total", consola)
        self.assertIn("a_test.gd 18.4s", consola)
        self.assertIn("Deriva de tiempos", consola)

        markdown = resumen_markdown_de_tiempos(
            "Partición 0/4", tiempos, {"test/escenas/a_test.gd": 8.0}
        )
        self.assertIn("### Partición 0/4 — 23.6s JUnit (2 suites)", markdown)
        self.assertIn("`test/escenas/a_test.gd`", markdown)
        self.assertIn("**Alertas de deriva:**", markdown)

        bloque = formatear_estimaciones(tiempos, umbral=6.0)
        self.assertIn('"test/escenas/a_test.gd": 18.0,', bloque)
        self.assertNotIn("b_test.gd", bloque)

        with tempfile.TemporaryDirectory() as tmp:
            carpeta = Path(tmp)
            (carpeta / "results.xml").write_text(
                "<testsuites>"
                '<testsuite name="a_test" package="test/escenas" tests="1" time="9.25">'
                '<testcase name="test_ok" />'
                "</testsuite>"
                "</testsuites>",
                encoding="utf-8",
            )
            self.assertEqual(cargar_tiempos_de_carpeta(carpeta), {"test/escenas/a_test.gd": 9.25})

    def test_nodo_tests_guarda_tiempos_json_y_escribe_github_step_summary(self):
        xml = (
            "<testsuites>"
            '<testsuite name="ejemplo_test" package="test/dominio" tests="1" time="16.5">'
            '<testcase name="test_regla" />'
            "</testsuite>"
            '<testsuite name="ejemplo_test" package="test/escenas" tests="1" time="1.5">'
            '<testcase name="test_regla" />'
            "</testsuite>"
            "</testsuites>"
        )
        with tempfile.TemporaryDirectory() as tmp:
            raiz = Path(tmp)
            summary = raiz / "summary.md"

            def correr(nodo, comando, **opciones):
                if "-rd" in comando:
                    reportes = raiz / comando[comando.index("-rd") + 1]
                    (reportes / "report_1").mkdir()
                    (reportes / "report_1" / "results.xml").write_text(xml, encoding="utf-8")
                return verificar.Resultado(nodo, 0, "ok", 0.2)

            with (
                patch.dict("os.environ", {"GITHUB_STEP_SUMMARY": str(summary)}),
                patch.object(verificar, "RAIZ", raiz),
                patch.object(verificar, "scripts_gd", return_value=dict.fromkeys(SUITES, "")),
                patch.object(verificar, "resolver", return_value=("godot", None)),
                patch.object(verificar, "validar_motor", return_value={}),
                patch.object(verificar, "_correr", side_effect=correr),
            ):
                resultado = verificar.nodo_tests(ParticionTests(0, 1), workers=1)

            self.assertEqual(resultado.codigo, 0)
            self.assertIn("18.0s total", resultado.aviso)
            self.assertIn("Deriva de tiempos", resultado.aviso)
            tiempos_archivos = list((raiz / "reports").rglob("tiempos.json"))
            self.assertEqual(len(tiempos_archivos), 1)
            self.assertEqual(
                json.loads(tiempos_archivos[0].read_text(encoding="utf-8")),
                {
                    "test/dominio/ejemplo_test.gd": 16.5,
                    "test/escenas/ejemplo_test.gd": 1.5,
                },
            )
            resumen_md = summary.read_text(encoding="utf-8")
            self.assertIn("Partición 0/1 — 18.0s JUnit (2 suites)", resumen_md)
            self.assertIn("ejemplo_test.gd", resumen_md)


if __name__ == "__main__":
    unittest.main()
