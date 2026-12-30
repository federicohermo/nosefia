"""Pruebas de `evaluar_ast_gdscript.py`, clones Tipo 2 y los fixtures de evaluación."""

import json
import shutil
import subprocess
import sys
import unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / ".claude" / "scripts"))
sys.path.insert(0, str(RAIZ / ".github" / "scripts"))

from evaluar_ast_gdscript import evaluar_ast  # noqa: E402
from lib.evaluacion_diff import evaluar  # noqa: E402

EVALS = RAIZ / ".github" / "evals" / "implementacion"
FIXTURES = EVALS / "fixtures.json"
LOADER = EVALS / "cargar_fixtures.mjs"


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
        self.assertEqual(
            [h.categoria for h in evaluar_ast(diff5, {ruta: prof5}, {}).alertas], ["complejidad"]
        )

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

    def test_parametro_opcional_cuenta_argumentos_de_call_y_respeta_bind(self):
        ruta = "src/dominio/usar.gd"
        llamador = "test/dominio/usar_test.gd"
        codigo = "\n".join([
            "func medir(a: int, limite: float = INF) -> int:",
            "\treturn a",
            "func abrir(modo: int, rapido: bool = false) -> int:",
            "\treturn 1 if rapido else modo",
            "func cerrar(suave: bool = false) -> void:",
            "\tpass",
        ])
        test_src = "\n".join([
            "func test_ok(obj: Variant) -> void:",
            '\tobj.call("medir", 1)',
            '\tobj.call("abrir", 1, true)',
            "\tvar c := cerrar.bind(true)",
        ])
        diff = _construir_diff({"src": {ruta: codigo}, "diff_archivo": ruta, "diff_inicio": 1})
        alertas = [h.simbolo for h in evaluar_ast(diff, {ruta: codigo}, {llamador: test_src}).alertas]
        self.assertEqual(alertas, ["medir(limite)"])

    def test_alocacion_en_rama_fria_alerta_y_no_bloquea_y_match_for_in_no_disparan(self):
        ruta = "src/escenas/actor.gd"
        codigo = "\n".join([
            "extends Node3D",
            "var _lista: Array = []",
            "func _physics_process(_delta: float) -> void:",
            "\tfor x: int in [1, 2]:",
            "\t\tif x in [1, 2]:",
            "\t\t\tvar frio := []",
            "\t\t\tmatch _lista:",
            "\t\t\t\t[1]:",
            "\t\t\t\t\tpass",
        ])
        diff = _construir_diff({"src": {ruta: codigo}, "diff_archivo": ruta, "diff_inicio": 3})
        inf = evaluar_ast(diff, {ruta: codigo}, {})
        self.assertEqual(inf.bloqueantes, ())
        self.assertEqual([(h.linea, h.simbolo) for h in inf.alertas], [(6, "[]")])

    def test_ratchet_clon_tipo_2_no_bloquea_si_el_clon_ya_existia_en_base(self):
        a = "src/dominio/a.gd"
        b = "src/dominio/b.gd"
        fn_a = "\n".join([
            "func acotar_balde(valor: int, piso: int, techo: int, paso: int) -> int:",
            "\tvar salida := valor + paso",
            "\tif salida < piso:",
            "\t\tsalida = piso",
            "\tif salida > techo:",
            "\t\tsalida = techo",
            "\tvar ajuste := (salida - piso) * 2",
            "\treturn salida + ajuste",
        ])
        fn_b = fn_a.replace("balde", "tacho").replace("salida", "total")
        fn_b_editada = fn_b.replace("total = piso", "total = piso  # comentario")
        diff = _construir_diff({"src": {b: fn_b_editada}, "diff_archivo": b, "diff_inicio": 4})
        inf = evaluar_ast(diff, {a: fn_a, b: fn_b_editada}, {}, src_base={b: fn_b})
        self.assertEqual(inf.bloqueantes, ())

    def test_clon_tipo_2_ignora_tablas_enum_y_const_fuera_de_funciones(self):
        a = "src/dominio/enum_a.gd"
        b = "src/dominio/enum_b.gd"
        cuerpo = "enum Estado {\n" + "".join(f"\tITEM_{i},\n" for i in range(30)) + "}\n"
        cuerpo_b = "enum Accion {\n" + "".join(f"\tPASO_{i},\n" for i in range(30)) + "}\n"
        diff = _construir_diff({"src": {b: cuerpo_b}, "diff_archivo": b, "diff_inicio": 1})
        self.assertEqual(evaluar_ast(diff, {a: cuerpo, b: cuerpo_b}, {}).bloqueantes, ())

    def test_wrapper_passthrough_alerta_reenvio_vacio_y_respeta_callable_override_cache_y_predicado(self):
        ruta = "src/escenas/panel.gd"
        codigo = "\n".join([
            "class_name PanelPrueba",
            "var _eval_js: Callable = _js_nativo",
            "var _cache: int = -1",
            "func _js_nativo(cod: String) -> Variant:",
            "\treturn JavaScriptBridge.eval(cod)",
            "func _caras_malla(m: Mesh) -> PackedVector3Array:",
            "\treturn m.get_faces()",
            "func _cache_dato(x: int) -> int:",
            "\tif _cache < 0:",
            "\t\t_cache = x",
            "\treturn _cache",
            "func _es_tarde(h: int) -> bool:",
            "\treturn h >= 20",
            "func _vacio(lista: Array) -> int:",
            "\treturn lista.size()",
            "func _reusado(lista: Array) -> int:",
            "\treturn lista.size()",
            "func usar(m: Mesh, lista: Array) -> int:",
            "\t_caras_malla(m)",
            "\tif _es_tarde(21):",
            "\t\treturn _cache_dato(_vacio(lista)) + _reusado(lista) + _reusado(lista)",
            "\treturn 0",
        ])
        test_override = (
            "class Doble extends PanelPrueba:\n"
            "\tfunc _caras_malla(m: Mesh) -> PackedVector3Array:\n"
            "\t\treturn PackedVector3Array()\n"
        )
        diff = _construir_diff({"src": {ruta: codigo}, "diff_archivo": ruta, "diff_inicio": 1})
        inf = evaluar_ast(diff, {ruta: codigo}, {"test/escenas/panel_test.gd": test_override})
        alertas = [h.simbolo for h in inf.alertas if h.categoria == "wrapper_passthrough"]
        self.assertEqual(alertas, ["_vacio"])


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
                if "ast_bloqueantes_categorias" in espera:
                    self.assertEqual(
                        sorted({h.categoria for h in inf_ast.bloqueantes}),
                        sorted(espera["ast_bloqueantes_categorias"]),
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

    def test_loader_promptfoo_genera_casos_desde_fixtures_sin_duplicacion(self):
        node = shutil.which("node")
        if node is None:
            self.skipTest("node no está disponible en este entorno")
        hecho = subprocess.run(
            [
                node,
                "--input-type=module",
                "-e",
                f"import f from {json.dumps(LOADER.as_uri())}; console.log(JSON.stringify(f()));",
            ],
            capture_output=True,
            text=True,
            encoding="utf-8",
            check=True,
        )
        casos = json.loads(hecho.stdout)
        self.assertEqual([c["description"] for c in casos], ["invariante_mopa_en_balde_roto", "control_limpio_minimo"])


if __name__ == "__main__":
    unittest.main()
