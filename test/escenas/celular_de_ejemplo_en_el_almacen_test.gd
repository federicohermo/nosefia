## El celular de ejemplo de la pestaña TÁCTIL contra los controles táctiles del local: un cambio en
## la capa del local que no llegue al dibujo pone este caso en rojo.
extends "res://test/escenas/local_tactil.gd"

const ESCENA_DE_CONTROLES := "res://src/ui/interrupciones/pantalla_de_controles.tscn"
## La pantalla del celular de ejemplo. Es apaisada y su lado corto es el del diseño táctil.
const PANTALLA_DEL_EJEMPLO := Vector2i(904, 430)
const BOTONES: Array[StringName] = [
	ControlesTactiles.JOYSTICK,
	ControlesTactiles.AGARRAR,
	ControlesTactiles.INTERACTUAR,
	ControlesTactiles.EXAMINAR,
	ControlesTactiles.AGACHARSE,
	ControlesTactiles.SALIDA,
	ControlesTactiles.CELULAR,
]
const TOLERANCIA := Vector2(0.5, 0.5)


func test_el_celular_de_ejemplo_dibuja_los_controles_del_local() -> void:  # AC-CFG-069
	get_window().size = PANTALLA_DEL_EJEMPLO
	await _abrir()
	var pantalla: PantallaDeControles = auto_free(load(ESCENA_DE_CONTROLES).instantiate())
	add_child(pantalla)
	await _cuadros()
	var ejemplo := pantalla.pagina_tactil.celular
	assert_float(ejemplo.custom_minimum_size.x).is_greater(ejemplo.custom_minimum_size.y)
	for nombre: StringName in BOTONES:
		_coincide(_control(nombre), ejemplo.control(nombre))
	for nombre: String in ["Divisor", "Deslizar"]:
		var del_local: Control = _controles.get_node("Marco/%s" % nombre)
		_coincide(del_local, ejemplo.control(StringName(nombre)))
	var textos: Array[String] = []
	for nodo: Node in ejemplo.find_children("*", "Label", true, false):
		textos.append((nodo as Label).text)
	assert_array(textos).contains_exactly([ControlesTactiles.TEXTO_DE_DESLIZAR])


func _coincide(del_local: Control, del_ejemplo: Control) -> void:
	assert_vector(del_ejemplo.position).is_equal_approx(del_local.position, TOLERANCIA)
	assert_vector(del_ejemplo.size).is_equal_approx(del_local.size, TOLERANCIA)
	if del_local.has_node("Icono"):
		assert_object((del_ejemplo.get_node("Icono") as TextureRect).texture).is_same(
			(del_local.get_node("Icono") as TextureRect).texture
		)
	if del_local is Panel:
		_mismo_estilo(del_local as Panel, del_ejemplo as Panel)
	if del_local.has_node("Perilla"):
		_coincide(del_local.get_node("Perilla"), del_ejemplo.get_node("Perilla"))


func _mismo_estilo(del_local: Panel, del_ejemplo: Panel) -> void:
	var uno := del_local.get_theme_stylebox(&"panel") as StyleBoxFlat
	var otro := del_ejemplo.get_theme_stylebox(&"panel") as StyleBoxFlat
	assert_bool(otro.bg_color.is_equal_approx(uno.bg_color)).is_true()
	assert_bool(otro.border_color.is_equal_approx(uno.border_color)).is_true()
	assert_int(otro.border_width_left).is_equal(uno.border_width_left)
	assert_int(otro.corner_radius_top_left).is_equal(uno.corner_radius_top_left)
