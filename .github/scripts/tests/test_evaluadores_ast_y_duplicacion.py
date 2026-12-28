"""Pruebas de `evaluar_ast_gdscript.py`, `ratchet_duplicacion.py` y los fixtures de evaluación."""

import json
import sys
import unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / ".claude" / "scripts"))
sys.path.insert(0, str(RAIZ / ".github" / "scripts"))

from evaluar_ast_gdscript import evaluar_ast  # noqa: E402
from lib.evaluacion_diff import evaluar  # noqa: E402
from ratchet_duplicacion import clones_en_diff  # noqa: E402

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
    def test_detecta_complejidad_y_anidamiento_sobre_p99(self):
        ruta = "src/dominio/complejo.gd"
        codigo = "\n".join([
            "func enredada(a: int, b: int, c: int, d: int, e: int) -> int:",
            "\tif a > 0:",
            "\t\tif b > 0:",
            "\t\t\tif c > 0:",
            "\t\t\t\tif d > 0:",
            "\t\t\t\t\tif e > 0:",
            "\t\t\t\t\t\treturn 1",
            "\treturn 0",
        ])
        diff = _construir_diff({"src": {ruta: codigo}, "diff_archivo": ruta, "diff_inicio": 1})
        informe = evaluar_ast(diff, {ruta: codigo}, {})
        self.assertEqual(informe.bloqueantes, ())
        self.assertEqual([h.categoria for h in informe.alertas], ["complejidad"])

    def test_parametro_opcional_usado_por_un_llamador_no_alerta(self):
        ruta = "src/dominio/usar.gd"
        llamador = "test/dominio/usar_test.gd"
        codigo = "func abrir(modo: int, rapido: bool = false) -> int:\n\treturn 1 if rapido else modo\n"
        test_src = "func test_rapido() -> void:\n\tabrir(1, true)\n"
        diff = _construir_diff({"src": {ruta: codigo}, "diff_archivo": ruta, "diff_inicio": 1})
        informe = evaluar_ast(diff, {ruta: codigo}, {llamador: test_src})
        self.assertEqual(informe.alertas, ())

    def test_ignora_alocacion_en_loop_si_la_linea_no_esta_en_el_diff(self):
        ruta = "src/escenas/viejo.gd"
        codigo = "\n".join([
            "extends Node3D",
            "func _physics_process(_delta: float) -> void:",
            "\tfor i: int in range(3):",
            "\t\tvar preexistente := []",
            "\t\tprint(preexistente)",
            "\tposition.x += 1.0",
        ])
        diff = _construir_diff({"src": {ruta: codigo}, "diff_archivo": ruta, "diff_inicio": 6})
        informe = evaluar_ast(diff, {ruta: codigo}, {})
        self.assertEqual(informe.bloqueantes, ())


class RatchetDeDuplicacion(unittest.TestCase):
    def test_filtra_solo_clones_que_tocan_lineas_del_diff(self):
        clones = [
            {
                "firstFile": {"name": "dominio/viejo_a.gd", "start": 10, "end": 18},
                "secondFile": {"name": "dominio/viejo_b.gd", "start": 20, "end": 28},
                "lines": 9,
                "tokens": 60,
            },
            {
                "firstFile": {"name": "src/dominio/nuevo.gd", "start": 1, "end": 7},
                "secondFile": {"name": "src/dominio/base.gd", "start": 30, "end": 36},
                "lines": 7,
                "tokens": 55,
            },
        ]
        nuevos = clones_en_diff(clones, {"src/dominio/nuevo.gd": {4, 5}})
        self.assertEqual(len(nuevos), 1)
        self.assertEqual(nuevos[0]["archivo_a"], "src/dominio/nuevo.gd")
        self.assertEqual(nuevos[0]["archivo_b"], "src/dominio/base.gd")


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

                if "diff_bloqueantes" in espera:
                    self.assertEqual(
                        sorted(h.simbolo for h in inf_diff.bloqueantes),
                        sorted(espera["diff_bloqueantes"]),
                    )
                if "diff_alertas" in espera:
                    self.assertEqual(
                        sorted({h.categoria for h in inf_diff.alertas}),
                        sorted(espera["diff_alertas"]),
                    )
                if "ast_bloqueantes" in espera:
                    self.assertEqual(
                        sorted(h.simbolo for h in inf_ast.bloqueantes),
                        sorted(espera["ast_bloqueantes"]),
                    )
                if "ast_alertas" in espera:
                    self.assertEqual(
                        sorted({h.categoria for h in inf_ast.alertas}),
                        sorted(espera["ast_alertas"]),
                    )
                if "blast_radius_contiene" in espera:
                    lectores = {
                        lector for imp in inf_diff.impactos for lector in imp.lectores
                    }
                    self.assertIn(espera["blast_radius_contiene"], lectores)


if __name__ == "__main__":
    unittest.main()
