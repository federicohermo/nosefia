"""Pruebas del evaluador determinista sobre el diff de implementación."""

import unittest

from lib.evaluacion_diff import (
    evaluar,
    formatear_informe,
    parsear_lineas_agregadas,
)


def _diff_archivo(ruta: str, inicio: int, lineas_nuevas: list[str]) -> str:
    cuerpo = "\n".join(f"+{linea}" for linea in lineas_nuevas)
    return (
        f"diff --git a/{ruta} b/{ruta}\n"
        f"--- a/{ruta}\n"
        f"+++ b/{ruta}\n"
        f"@@ -{inicio},0 +{inicio},{len(lineas_nuevas)} @@\n"
        f"{cuerpo}\n"
    )


class ParseoDeDiff(unittest.TestCase):
    def test_extrae_lineas_agregadas_por_archivo(self):
        diff = (
            "diff --git a/src/dominio/a.gd b/src/dominio/a.gd\n"
            "--- a/src/dominio/a.gd\n"
            "+++ b/src/dominio/a.gd\n"
            "@@ -10,2 +10,4 @@\n"
            " contexto\n"
            "+agregada_1\n"
            "-borrada\n"
            "+agregada_2\n"
            " contexto_2\n"
            "+agregada_3\n"
        )
        self.assertEqual(parsear_lineas_agregadas(diff), {"src/dominio/a.gd": {11, 12, 14}})

    def test_ignora_archivos_borrados(self):
        diff = (
            "diff --git a/src/viejo.gd b/src/viejo.gd\n"
            "deleted file mode 100644\n"
            "--- a/src/viejo.gd\n"
            "+++ /dev/null\n"
            "@@ -1,2 +0,0 @@\n"
            "-a\n"
            "-b\n"
        )
        self.assertEqual(parsear_lineas_agregadas(diff), {})


class HotPathsEnBucle(unittest.TestCase):
    def test_alerta_busquedas_cargas_y_fisica_en_process(self):
        ruta = "src/escenas/actor.gd"
        codigo = "\n".join([
            "extends Node3D",
            "func _process(delta: float) -> void:",
            '\tvar x := get_node("Hijo")',
            '\tvar y := find_child("Otro")',
            '\tvar s := ResourceLoader.load("res://a.tres")',
            "\tvar m := ShaderMaterial.new()",
            "\tmove_and_slide()",
        ])
        informe = evaluar(_diff_archivo(ruta, 2, codigo.splitlines()[1:]), {ruta: codigo}, {}, {})
        self.assertEqual(informe.bloqueantes, ())
        encontrados = {(h.linea, h.simbolo) for h in informe.alertas if h.categoria == "hot_path"}
        self.assertEqual(
            encontrados,
            {
                (3, "get_node"),
                (4, "find_child"),
                (5, "ResourceLoader.load"),
                (6, "ShaderMaterial.new"),
                (7, "move_and_slide"),
            },
        )

    def test_admite_move_and_slide_raycast_y_custom_load_en_physics_process(self):
        ruta = "src/escenas/actor.gd"
        codigo = "\n".join([
            "extends CharacterBody3D",
            "func _physics_process(_delta: float) -> void:",
            "\tvar q := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ONE)",
            "\tvar d := guardado.load()",
            "\tmove_and_slide()",
        ])
        informe = evaluar(_diff_archivo(ruta, 2, codigo.splitlines()[1:]), {ruta: codigo}, {}, {})
        self.assertEqual([h for h in informe.alertas if h.categoria == "hot_path"], [])

    def test_ignora_comentarios_strings_y_lineas_fuera_del_diff(self):
        ruta = "src/escenas/actor.gd"
        codigo = "\n".join([
            "extends Node3D",
            "func _process(_delta: float) -> void:",
            '\tvar viejo := get_node("Preexistente")',
            '\t# get_node("EnComentario") y ResourceLoader.load("res://x")',
            '\tvar texto := "find_child(no_cuenta)"',
            "\tposition.x += 1.0",
        ])
        informe = evaluar(_diff_archivo(ruta, 4, codigo.splitlines()[3:]), {ruta: codigo}, {}, {})
        self.assertEqual([h for h in informe.alertas if h.categoria == "hot_path"], [])


class SobreingenieriaYDuplicacion(unittest.TestCase):
    def test_alerta_solo_funciones_nuevas_sin_usos_e_ignora_virtuales_y_editadas(self):
        ruta = "src/dominio/util.gd"
        base = "class_name Util\nextends RefCounted\nfunc existente(x):\n\treturn x\n"
        codigo = "\n".join([
            "class_name Util",
            "extends RefCounted",
            "func existente(x: int) -> int:",
            "\treturn x",
            "func _gui_input(_ev: InputEvent) -> void:",
            "\tpass",
            "func _helper_unico() -> int:",
            "\treturn 1",
            "func _helper_muerto() -> int:",
            "\treturn 2",
            "func usar() -> int:",
            "\treturn _helper_unico()",
        ])
        informe = evaluar(
            _diff_archivo(ruta, 3, codigo.splitlines()[2:]),
            {ruta: codigo},
            {},
            {},
            src_base={ruta: base},
        )
        alertas = {h.simbolo for h in informe.alertas if h.categoria == "sobreingenieria"}
        self.assertEqual(alertas, {"_helper_muerto", "usar"})

    def test_detecta_bloque_duplicado_una_sola_vez_y_no_colapsa_strings_ni_exports(self):
        viejo = "src/dominio/uno.gd"
        nuevo = "src/dominio/dos.gd"
        bloque = [
            "func calcular(a: int, b: int) -> int:",
            "\tvar total := a + b",
            "\tif total < 0:",
            "\t\ttotal = 0",
            "\tvar doble := total * 2",
            "\treturn doble + 1",
        ]
        informe = evaluar(
            _diff_archivo(nuevo, 2, bloque[1:]) + _diff_archivo(viejo, 2, bloque[1:]),
            {viejo: "\n".join(bloque), nuevo: "\n".join(bloque)},
            {},
            {},
        )
        duplicados = [h for h in informe.alertas if h.categoria == "duplicacion"]
        self.assertEqual(len(duplicados), 1)

        match_a = "\n".join([
            '@export var a: int = 1',
            '@export var b: int = 2',
            '@export var c: int = 3',
            '@export var d: int = 4',
            '@export var e: int = 5',
            'func etiqueta(x: int) -> String:',
            '\tmatch x:',
            '\t\t1: return "uno"',
            '\t\t2: return "dos"',
            '\t\t3: return "tres"',
            '\t\t4: return "cuatro"',
            '\t\t_: return "otro"',
        ])
        match_b = match_a.replace('"uno"', '"A"').replace('"dos"', '"B"').replace('"tres"', '"C"')
        inf_distinto = evaluar(
            _diff_archivo("src/dominio/b.gd", 1, match_b.splitlines()),
            {"src/dominio/a.gd": match_a, "src/dominio/b.gd": match_b},
            {},
            {},
        )
        self.assertEqual([h for h in inf_distinto.alertas if h.categoria == "duplicacion"], [])


class ComentariosInferibles(unittest.TestCase):
    def test_alerta_comentarios_de_pr_y_parafraseo_pero_acepta_adverbios_y_porques(self):
        ruta = "src/dominio/balde.gd"
        codigo = "\n".join([
            "## Contrato del balde.",
            "class_name Balde",
            "func color_del_agua() -> Color:  # AC-CLN-020",
            "\t# Jolt genera contactos antes de tocar la pared",
            "\t# Se cambió en PR #1081 para permitir verter",
            "\t# color del agua limpia",
            "\tvar color_del_agua_limpia := Color.WHITE",
            "\t# Sin el clamp en WebGL2 el shader desborda el canal alfa",
            "\treturn color_del_agua_limpia",
        ])
        informe = evaluar(_diff_archivo(ruta, 1, codigo.splitlines()), {ruta: codigo}, {}, {})
        lineas = {h.linea for h in informe.alertas if h.categoria == "comentario"}
        self.assertEqual(lineas, {5, 6})


class MapaDeBlastRadius(unittest.TestCase):
    def test_califica_llamadores_y_detecta_funciones_borradas_o_renombradas(self):
        balde = "src/dominio/almacen/balde.gd"
        piso = "src/dominio/almacen/piso.gd"
        ajeno = "src/dominio/otro.gd"
        escena = "src/escenas/almacen.tscn"
        prueba = "test/dominio/almacen/balde_test.gd"
        base = {
            balde: "class_name Balde\nfunc vieja(agua: int) -> int:\n\treturn agua\n",
        }
        src = {
            balde: "class_name Balde\nfunc nueva(agua: int) -> int:\n\treturn agua\n",
            piso: 'func aplicar(b: Balde) -> void:\n\tb.call("vieja", 1)\n',
            ajeno: "func ruido() -> void:\n\tvar vieja := 1\n\tprint(vieja)\n",
        }
        tests = {
            prueba: "func test_vieja() -> void:\n\tBalde.new().vieja(1)\n",
        }
        escenas = {
            escena: '[ext_resource type="Script" path="res://src/dominio/almacen/balde.gd"]\n',
        }
        informe = evaluar(
            _diff_archivo(balde, 2, ["func nueva(agua: int) -> int:"]),
            src,
            tests,
            escenas,
            src_base=base,
        )
        por_simbolo = {imp.simbolo: imp.lectores for imp in informe.impactos}
        self.assertIn("vieja", por_simbolo)
        self.assertIn(piso, por_simbolo["vieja"])
        self.assertIn(prueba, por_simbolo["vieja"])
        self.assertNotIn(ajeno, por_simbolo["vieja"])
        self.assertIn("Balde", por_simbolo)
        self.assertIn(escena, por_simbolo["Balde"])

    def test_incluye_archivos_untracked_via_extra_agregadas(self):
        ruta = "src/escenas/nuevo.gd"
        codigo = 'extends Node3D\nfunc _process(_d: float) -> void:\n\tget_node("X")\n'
        informe = evaluar("", {ruta: codigo}, {}, {}, extra_agregadas={ruta: {1, 2, 3}})
        self.assertEqual([h.simbolo for h in informe.alertas if h.categoria == "hot_path"], ["get_node"])

    def test_firma_multilinea_de_gdformat_detecta_simbolo_tocado(self):
        piso = "src/dominio/almacen/piso.gd"
        llamador = "src/sistemas/limpiador.gd"
        codigo = "\n".join([
            "class_name Piso",
            "func usar(",
            "\ten_la_mano: StringName, objetivo: StringName",
            ") -> int:",
            "\treturn 1",
        ])
        informe = evaluar(
            _diff_archivo(piso, 5, ["\treturn 1"]),
            {piso: codigo, llamador: 'func f(p: Piso) -> void:\n\tp.usar(&"a", &"b")\n'},
            {},
            {},
        )
        por_simbolo = {imp.simbolo: imp.lectores for imp in informe.impactos}
        self.assertIn("usar", por_simbolo)
        self.assertIn(llamador, por_simbolo["usar"])
        self.assertIn("Blast radius", formatear_informe(informe))


if __name__ == "__main__":
    unittest.main()
