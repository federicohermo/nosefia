"""Pruebas de `evaluar_ast_gdscript.py` y los fixtures de evaluación."""

import json
import sys
import unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / ".claude" / "scripts"))
sys.path.insert(0, str(RAIZ / ".github" / "scripts"))

from evaluar_ast_gdscript import evaluar_ast  # noqa: E402
from lib.evaluacion_diff import evaluar  # noqa: E402

FIXTURES = RAIZ / ".github" / "evals" / "implementacion" / "fixtures.json"


def _construir_diff(caso: dict) -> str:
    if "diff_texto" in caso:
        return caso["diff_texto"]
    ruta = caso["diff_archivo"]
    inicio = int(caso["diff_inicio"])
    lineas = caso["src"][ruta].splitlines()[inicio - 1 :]
    cuerpo = "\n".join(f"+{ln}" for ln in lineas)
    return (
        f"diff --git a/{ruta} b/{ruta}\n"
        f"--- a/{ruta}\n"
        f"+++ b/{ruta}\n"
        f"@@ -{inicio},0 +{inicio},{len(lineas)} @@\n"
        f"{cuerpo}\n"
    )


class EvaluadorAstGdscript(unittest.TestCase):
    def test_detecta_anidamiento_real_sin_sumar_elif_ni_else(self):
        ruta = "src/dominio/ramas.gd"
        prof4_con_else = "\n".join([
            "func cuatro_niveles(a: int, b: int, c: int, d: int) -> int:",
            "\tif a > 0:",
            "\t\tif b > 0:",
            "\t\t\tif c > 0:",
            "\t\t\t\tif d > 0:",
            "\t\t\t\t\treturn 1",
            "\t\t\t\telif d < 0:",
            "\t\t\t\t\treturn -1",
            "\t\t\t\telse:",
            "\t\t\t\t\treturn 0",
            "\treturn 0",
        ])
        diff = _construir_diff({"src": {ruta: prof4_con_else}, "diff_archivo": ruta, "diff_inicio": 1})
        self.assertEqual(evaluar_ast(diff, {ruta: prof4_con_else}, {}).alertas, ())

        prof5 = "\n".join([
            "func cinco_niveles(a: int, b: int, c: int, d: int, e: int) -> int:",
            "\tif a > 0:",
            "\t\tif b > 0:",
            "\t\t\tif c > 0:",
            "\t\t\t\tif d > 0:",
            "\t\t\t\t\tif e > 0:",
            "\t\t\t\t\t\treturn 1",
            "\treturn 0",
        ])
        diff5 = _construir_diff({"src": {ruta: prof5}, "diff_archivo": ruta, "diff_inicio": 1})
        self.assertEqual([h.categoria for h in evaluar_ast(diff5, {ruta: prof5}, {}).alertas], ["complejidad"])

    def test_no_alerta_complejidad_si_la_funcion_ya_existia_y_no_empeoro(self):
        ruta = "src/dominio/vieja.gd"
        base = "\n".join([
            "func compleja(a: int, b: int, c: int, d: int, e: int) -> int:",
            "\tif a > 0:",
            "\t\tif b > 0:",
            "\t\t\tif c > 0:",
            "\t\t\t\tif d > 0:",
            "\t\t\t\t\tif e > 0:",
            "\t\t\t\t\t\treturn 1",
            "\treturn 0",
        ])
        editada = base.replace("return 1", "return 2")
        diff = _construir_diff({"src": {ruta: editada}, "diff_archivo": ruta, "diff_inicio": 7})
        self.assertEqual(evaluar_ast(diff, {ruta: editada}, {}, src_base={ruta: base}).alertas, ())

    def test_parametro_opcional_usado_o_con_bind_no_alerta(self):
        ruta = "src/dominio/usar.gd"
        llamador = "test/dominio/usar_test.gd"
        codigo = (
            "func abrir(modo: int, rapido: bool = false) -> int:\n\treturn 1 if rapido else modo\n"
            "func cerrar(suave: bool = false) -> void:\n\tpass\n"
        )
        test_src = "func test_ok() -> void:\n\tabrir(1, true)\n\tvar c := cerrar.bind(true)\n"
        diff = _construir_diff({"src": {ruta: codigo}, "diff_archivo": ruta, "diff_inicio": 1})
        self.assertEqual(evaluar_ast(diff, {ruta: codigo}, {llamador: test_src}).alertas, ())

    def test_ignora_arrays_en_for_in_match_y_lineas_fuera_del_diff(self):
        ruta = "src/escenas/actor.gd"
        codigo = "\n".join([
            "extends Node3D",
            "var _lista: Array = []",
            "func _physics_process(_delta: float) -> void:",
            "\tfor x: int in [1, 2]:",
            "\t\tif x in [1, 2]:",
            "\t\t\tmatch _lista:",
            "\t\t\t\t[1]:",
            "\t\t\t\t\tpass",
        ])
        diff = _construir_diff({"src": {ruta: codigo}, "diff_archivo": ruta, "diff_inicio": 3})
        self.assertEqual(evaluar_ast(diff, {ruta: codigo}, {}).alertas, ())


class FixturesDeEvaluacion(unittest.TestCase):
    def test_todas_las_trampas_y_controles_cumplen_su_contrato(self):
        datos = json.loads(FIXTURES.read_text(encoding="utf-8"))
        for caso in datos["casos"]:
            with self.subTest(caso=caso["id"]):
                diff = _construir_diff(caso)
                src = caso["src"]
                tests = caso.get("tests", {})
                inf_diff = evaluar(diff, src, tests, {})
                inf_ast = evaluar_ast(diff, src, tests)
                espera = caso["espera"]

                self.assertEqual(inf_diff.bloqueantes, ())
                self.assertEqual(inf_ast.bloqueantes, ())
                if "diff_alertas" in espera:
                    self.assertEqual(
                        sorted({h.categoria for h in inf_diff.alertas}),
                        sorted(espera["diff_alertas"]),
                    )
                if "ast_alertas" in espera:
                    self.assertEqual(
                        sorted({h.categoria for h in inf_ast.alertas}),
                        sorted(espera["ast_alertas"]),
                    )
                if "ast_alertas_simbolos" in espera:
                    self.assertEqual(
                        sorted(h.simbolo for h in inf_ast.alertas),
                        sorted(espera["ast_alertas_simbolos"]),
                    )
                if "blast_radius_contiene" in espera:
                    lectores = {
                        lector for imp in inf_diff.impactos for lector in imp.lectores
                    }
                    self.assertIn(espera["blast_radius_contiene"], lectores)


if __name__ == "__main__":
    unittest.main()
