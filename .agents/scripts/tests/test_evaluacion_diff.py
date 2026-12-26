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
    def test_bloquea_busquedas_cargas_y_fisica_en_process(self):
        ruta = "src/escenas/actor.gd"
        codigo = "\n".join([
            "extends Node3D",
            "func _process(delta: float) -> void:",
            '\tvar x := get_node("Hijo")',
            '\tvar y := find_child("Otro")',
            '\tvar s := load("res://a.tres")',
            "\tvar m := ShaderMaterial.new()",
            "\tmove_and_slide()",
        ])
        informe = evaluar(_diff_archivo(ruta, 2, codigo.splitlines()[1:]), {ruta: codigo}, {}, {})
        encontrados = {(h.linea, h.simbolo) for h in informe.bloqueantes}
        self.assertEqual(
            encontrados,
            {
                (3, "get_node"),
                (4, "find_child"),
                (5, "load"),
                (6, "ShaderMaterial.new"),
                (7, "move_and_slide"),
            },
        )

    def test_bloquea_busquedas_y_alocaciones_fisicas_en_physics_process_pero_admite_move(self):
        ruta = "src/escenas/actor.gd"
        codigo = "\n".join([
            "extends CharacterBody3D",
            "func _physics_process(_delta: float) -> void:",
            '\tvar q := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ONE)',
            '\tvar g := get_nodes_in_group("x")',
            "\tmove_and_slide()",
        ])
        informe = evaluar(_diff_archivo(ruta, 2, codigo.splitlines()[1:]), {ruta: codigo}, {}, {})
        encontrados = {(h.linea, h.simbolo) for h in informe.bloqueantes}
        self.assertEqual(
            encontrados,
            {(3, "PhysicsRayQueryParameters3D.create"), (4, "get_nodes_in_group")},
        )

    def test_ignora_comentarios_strings_y_lineas_fuera_del_diff(self):
        ruta = "src/escenas/actor.gd"
        codigo = "\n".join([
            "extends Node3D",
            "func _process(_delta: float) -> void:",
            '\tvar viejo := get_node("Preexistente")',
            '\t# get_node("EnComentario") y load("res://x")',
            '\tvar texto := "find_child(no_cuenta)"',
            "\tposition.x += 1.0",
        ])
        informe = evaluar(_diff_archivo(ruta, 4, codigo.splitlines()[3:]), {ruta: codigo}, {}, {})
        self.assertEqual(informe.bloqueantes, ())


class SobreingenieriaYDuplicacion(unittest.TestCase):
    def test_alerta_sobre_funciones_nuevas_con_cero_o_un_llamador(self):
        ruta = "src/dominio/util.gd"
        codigo = "\n".join([
            "class_name Util",
            "extends RefCounted",
            "func _ready() -> void:",
            "\tpass",
            "func _helper_unico() -> int:",
            "\treturn 1",
            "func _helper_muerto() -> int:",
            "\treturn 2",
            "func _helper_reusado() -> int:",
            "\treturn 3",
            "func usar() -> int:",
            "\treturn _helper_unico() + _helper_reusado() + _helper_reusado()",
        ])
        informe = evaluar(_diff_archivo(ruta, 3, codigo.splitlines()[2:]), {ruta: codigo}, {}, {})
        alertas = {
            h.simbolo: h.detalle for h in informe.alertas if h.categoria == "sobreingenieria"
        }
        self.assertIn("_helper_unico", alertas)
        self.assertIn("_helper_muerto", alertas)
        self.assertNotIn("_helper_reusado", alertas)
        self.assertNotIn("_ready", alertas)

    def test_detecta_bloque_duplicado_contra_otro_archivo_de_src(self):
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
            _diff_archivo(nuevo, 1, bloque),
            {viejo: "\n".join(bloque), nuevo: "\n".join(bloque)},
            {},
            {},
        )
        duplicados = [h for h in informe.alertas if h.categoria == "duplicacion"]
        self.assertEqual(len(duplicados), 1)
        self.assertEqual(duplicados[0].archivo, nuevo)
        self.assertIn(viejo, duplicados[0].detalle)


class ComentariosInferibles(unittest.TestCase):
    def test_alerta_comentarios_narrativos_y_parafraseo_pero_respeta_porques_y_citas(self):
        ruta = "src/dominio/balde.gd"
        codigo = "\n".join([
            "## Contrato del balde.",
            "class_name Balde",
            "func color_del_agua() -> Color:  # AC-CLN-020",
            "\t# Antes devolvía transparente si había mopa",
            "\t# devuelve el color del agua",
            "\tvar color_del_agua := Color.WHITE",
            "\t# Sin el clamp en WebGL2 el shader desborda el canal alfa",
            "\treturn color_del_agua",
        ])
        informe = evaluar(_diff_archivo(ruta, 1, codigo.splitlines()), {ruta: codigo}, {}, {})
        lineas = {h.linea for h in informe.alertas if h.categoria == "comentario"}
        self.assertEqual(lineas, {4, 5})


class MapaDeBlastRadius(unittest.TestCase):
    def test_lista_lectores_directos_dinamicos_y_de_escena(self):
        balde = "src/dominio/almacen/balde.gd"
        piso = "src/dominio/almacen/piso.gd"
        escena = "src/escenas/almacen.tscn"
        prueba = "test/dominio/almacen/balde_test.gd"
        src = {
            balde: "\n".join([
                "class_name Balde",
                "func tenir(agua: int) -> int:",
                "\treturn agua",
            ]),
            piso: "\n".join([
                "func aplicar(b: Balde) -> void:",
                '\tb.call("tenir", 1)',
            ]),
        }
        tests = {
            prueba: "func test_tenir() -> void:\n\tBalde.new().tenir(1)\n",
        }
        escenas = {
            escena: '[ext_resource type="Script" path="res://src/dominio/almacen/balde.gd"]\n',
        }
        informe = evaluar(_diff_archivo(balde, 3, ["\treturn agua"]), src, tests, escenas)
        por_simbolo = {imp.simbolo: imp.lectores for imp in informe.impactos}
        self.assertIn("tenir", por_simbolo)
        self.assertIn(piso, por_simbolo["tenir"])
        self.assertIn(prueba, por_simbolo["tenir"])
        self.assertIn("Balde", por_simbolo)
        self.assertIn(escena, por_simbolo["Balde"])
        texto = formatear_informe(informe)
        self.assertIn("Blast radius", texto)
        self.assertIn(piso, texto)

    def test_un_hunk_de_solo_borrado_tambien_reporta_blast_radius(self):
        balde = "src/dominio/almacen/balde.gd"
        piso = "src/dominio/almacen/piso.gd"
        diff = (
            f"diff --git a/{balde} b/{balde}\n"
            f"--- a/{balde}\n"
            f"+++ b/{balde}\n"
            "@@ -3,2 +2,0 @@\n"
            "-\tif _mopa:\n"
            "-\t\treturn 0\n"
        )
        src = {
            balde: "class_name Balde\nfunc tenir(agua: int) -> int:\n\treturn agua\n",
            piso: "func usar(b: Balde) -> int:\n\treturn b.tenir(1)\n",
        }
        informe = evaluar(diff, src, {}, {})
        por_simbolo = {imp.simbolo: imp.lectores for imp in informe.impactos}
        self.assertIn("tenir", por_simbolo)
        self.assertIn(piso, por_simbolo["tenir"])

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
            {piso: codigo, llamador: "func f(p: Piso) -> void:\n\tp.usar(&\"a\", &\"b\")\n"},
            {},
            {},
        )
        por_simbolo = {imp.simbolo: imp.lectores for imp in informe.impactos}
        self.assertIn("usar", por_simbolo)
        self.assertIn(llamador, por_simbolo["usar"])


if __name__ == "__main__":
    unittest.main()
