"""Los tests de `lib/tdd.py`: sin `test/ui/`, aserciones (con helpers), apagado y nombre."""

import unittest

from lib.tdd import funciones_de_test, ruta_de_test, violaciones

CAPAS: tuple[str, ...] = ()
TESTS = "test"


def hallazgos(scripts, tests, capas=CAPAS):
    return violaciones(scripts, tests, capas, TESTS)


class SinEspejoObligatorio(unittest.TestCase):
    def test_un_script_de_dominio_sin_espejo_no_es_hallazgo(self):
        self.assertEqual(hallazgos({"src/dominio/turno.gd": "extends RefCounted\n"}, {}), [])

    def test_una_capa_vacia_devuelve_none_en_ruta_de_test(self):
        self.assertIsNone(ruta_de_test("src/dominio/turno.gd", CAPAS, TESTS))

    def test_si_se_pasan_capas_explicitas_conserva_el_calculo(self):
        self.assertEqual(
            ruta_de_test("src\\dominio\\turno.gd", ("src/dominio",), TESTS),
            "test/dominio/turno_test.gd",
        )


class ReglaDeCarpetasProhibidas(unittest.TestCase):
    def test_un_test_en_test_ui_es_hallazgo(self):
        encontrados = hallazgos(
            {},
            {"test/ui/hud_test.gd": "func test_algo():\n\tassert_int(1).is_equal(1)\n"},
        )
        self.assertEqual(len(encontrados), 1)
        self.assertIn("test/ui/", encontrados[0][1])


class ReglaDeLaAsercion(unittest.TestCase):
    def test_un_test_sin_asercion_es_hallazgo(self):
        encontrados = hallazgos({}, {"test/escenas/turno_test.gd": "func test_algo():\n\tpass\n"})
        self.assertEqual(len(encontrados), 1)
        self.assertIn("no tiene una sola aserción", encontrados[0][1])

    def test_delegar_asercion_a_helper_local_es_valido(self):
        texto = (
            "func _afirmar_estado(valor: int) -> void:\n"
            "\tassert_int(valor).is_equal(1)\n\n"
            "func test_usa_helper() -> void:\n"
            "\t_afirmar_estado(1)\n"
        )
        self.assertEqual(hallazgos({}, {"test/escenas/turno_test.gd": texto}), [])

    def test_delegar_asercion_a_helper_transitivo_es_valido(self):
        texto = (
            "func _hoja(v: int) -> void:\n\tassert_int(v).is_equal(1)\n\n"
            "func _puente(v: int) -> void:\n\t_hoja(v)\n\n"
            "func test_usa_puente() -> void:\n\t_puente(1)\n"
        )
        self.assertEqual(hallazgos({}, {"test/escenas/turno_test.gd": texto}), [])

    def test_helper_sin_asercion_no_salva_un_test_vacio(self):
        texto = (
            "func _armar() -> int:\n\treturn 1\n\n"
            "func test_sin_afirmar() -> void:\n\t_armar()\n"
        )
        encontrados = hallazgos({}, {"test/escenas/turno_test.gd": texto})
        self.assertEqual(len(encontrados), 1)
        self.assertIn("no tiene una sola aserción", encontrados[0][1])

    def test_cada_funcion_se_mira_por_separado(self):
        texto = (
            "func test_uno():\n\tassert_int(1).is_equal(1)\n\n"
            "func test_dos():\n\tvar x = 2\n"
        )
        encontrados = hallazgos({}, {"test/escenas/turno_test.gd": texto})
        self.assertEqual(len(encontrados), 1)
        self.assertIn("test_dos", encontrados[0][1])

    def test_una_funcion_que_no_es_test_no_necesita_asertar(self):
        texto = "func before_test():\n\tpass\n\nfunc test_uno():\n\tassert_bool(true).is_true()\n"
        self.assertEqual(hallazgos({}, {"test/escenas/turno_test.gd": texto}), [])

    def test_un_archivo_de_test_sin_una_sola_funcion_es_hallazgo(self):
        encontrados = hallazgos({}, {"test/escenas/turno_test.gd": "extends GdUnitTestSuite\n"})
        self.assertEqual(len(encontrados), 1)
        self.assertIn("sin una sola", encontrados[0][1])


class ReglaDelApagado(unittest.TestCase):
    def test_assert_not_yet_implemented_no_cuenta_como_asercion(self):
        texto = "func test_algo():\n\tassert_not_yet_implemented()\n"
        encontrados = hallazgos({}, {"test/escenas/turno_test.gd": texto})
        self.assertEqual(len(encontrados), 1)
        self.assertIn("apagado", encontrados[0][1])

    def _apagados(self, texto):
        encontrados = hallazgos({}, {"test/escenas/turno_test.gd": texto})
        return [h for h in encontrados if "apagado" in h[1]]

    def test_un_parametro_do_skip_es_hallazgo(self):
        texto = "func test_algo(do_skip := true) -> void:\n\tassert_int(1).is_equal(2)\n"
        self.assertEqual(len(self._apagados(texto)), 1)

    def test_do_skip_con_una_expresion_es_hallazgo(self):
        texto = (
            'func test_algo(do_skip = OS.get_name() == "Web") -> void:\n'
            "\tassert_int(1).is_equal(2)\n"
        )
        self.assertEqual(len(self._apagados(texto)), 1)

    def test_do_skip_en_falso_es_hallazgo(self):
        texto = "func test_algo(do_skip: bool = false) -> void:\n\tassert_int(1).is_equal(2)\n"
        self.assertEqual(len(self._apagados(texto)), 1)

    def test_do_skip_en_la_segunda_linea_de_la_firma_es_hallazgo(self):
        texto = (
            "func test_algo(\n\ttimeout := 2000,\n\tdo_skip := true\n) -> void:\n"
            "\tassert_int(1).is_equal(2)\n"
        )
        self.assertEqual(len(self._apagados(texto)), 1)

    def test_do_skip_con_guion_bajo_es_hallazgo(self):
        texto = "func test_algo(_do_skip := true) -> void:\n\tassert_int(1).is_equal(2)\n"
        self.assertEqual(len(self._apagados(texto)), 1)

    def test_do_skip_en_before_apaga_la_suite_y_es_hallazgo(self):
        texto = (
            "func before(do_skip := true) -> void:\n\tpass\n\n"
            "func test_algo() -> void:\n\tassert_int(1).is_equal(2)\n"
        )
        encontrados = hallazgos({}, {"test/escenas/turno_test.gd": texto})
        self.assertEqual(len(encontrados), 1)
        self.assertIn("la suite está apagada", encontrados[0][1])

    def test_do_skip_en_un_comentario_o_un_texto_no_es_hallazgo(self):
        texto = (
            "func test_algo() -> void:  # sin do_skip\n"
            "\t# do_skip := true\n"
            '\tassert_str("do_skip").is_equal("do_skip")\n'
        )
        self.assertEqual(hallazgos({}, {"test/escenas/turno_test.gd": texto}), [])

    def test_un_ayudante_con_do_skip_no_es_hallazgo(self):
        texto = (
            "func armar(do_skip := true) -> void:\n\tpass\n\n"
            "func test_algo() -> void:\n\tassert_int(1).is_equal(1)\n"
        )
        self.assertEqual(hallazgos({}, {"test/escenas/turno_test.gd": texto}), [])

    def test_el_apagado_gana_sobre_la_falta_de_asercion(self):
        texto = "func test_algo(do_skip := true) -> void:\n\tpass\n"
        encontrados = hallazgos({}, {"test/escenas/turno_test.gd": texto})
        self.assertEqual(len(encontrados), 1)
        self.assertIn("apagado", encontrados[0][1])


class ReglaDelNombre(unittest.TestCase):
    def test_un_test_en_un_archivo_mal_nombrado_es_hallazgo(self):
        encontrados = hallazgos(
            {}, {"test/escenas/ayudas.gd": "func test_algo():\n\tassert_int(1).is_equal(1)\n"}
        )
        self.assertEqual(len(encontrados), 1)
        self.assertIn("no se descubre", encontrados[0][1])

    def test_un_ayudante_sin_tests_no_es_hallazgo(self):
        self.assertEqual(hallazgos({}, {"test/ayudas/tablero.gd": "class_name Tablero\n"}), [])


class FuncionesDeTest(unittest.TestCase):
    def test_corta_el_cuerpo_en_la_funcion_siguiente(self):
        texto = "func test_uno():\n\tassert_int(1)\n\nfunc otra():\n\tpass\n"
        funciones = funciones_de_test(texto)
        self.assertEqual(len(funciones), 1)
        self.assertNotIn("otra", funciones[0][1])

    def test_la_ultima_funcion_llega_hasta_el_final(self):
        texto = "func otra():\n\tpass\n\nfunc test_uno():\n\tassert_int(1)\n"
        self.assertIn("assert_int", funciones_de_test(texto)[0][1])


if __name__ == "__main__":
    unittest.main()
