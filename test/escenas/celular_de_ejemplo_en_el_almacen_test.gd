## El celular de ejemplo de la pestaña TÁCTIL contra los controles táctiles del local, en las dos
## orientaciones: un cambio en la capa del local que no llegue al dibujo pone este caso en rojo.
extends "res://test/escenas/local_tactil.gd"

const ESCENA_DE_CONTROLES := "res://src/ui/interrupciones/pantalla_de_controles.tscn"
## La pantalla del celular de ejemplo, apaisada y vertical: su lado corto es el del diseño táctil.
const PANTALLAS_DEL_EJEMPLO: Array[Vector2i] = [Vector2i(904, 430), Vector2i(430, 904)]
## Los controles que tienen un lugar fijo en el local.
const ANCLADOS: Array[StringName] = [
	ControlesTactiles.AGARRAR,
	ControlesTactiles.INTERACTUAR,
	ControlesTactiles.EXAMINAR,
	ControlesTactiles.AGACHARSE,
	ControlesTactiles.SALIDA,
	ControlesTactiles.CELULAR,
	&"Deslizar",
]
const TOLERANCIA := Vector2(0.5, 0.5)


func test_el_celular_de_ejemplo_dibuja_los_controles_del_local() -> void:  # AC-CFG-069
	for tamano: Vector2i in PANTALLAS_DEL_EJEMPLO:
		get_window().size = tamano
		await _abrir()
		var pantalla: PantallaDeControles = auto_free(load(ESCENA_DE_CONTROLES).instantiate())
		add_child(pantalla)
		await _cuadros()
		var ejemplo := pantalla.pagina_tactil.celular
		var apaisado := tamano.x > tamano.y
		var marco := ejemplo.custom_minimum_size
		assert_bool(marco.x > marco.y).is_equal(apaisado)
		for nombre: StringName in ANCLADOS:
			_coincide(_controles.get_node("Marco/%s" % nombre), ejemplo.control(nombre))
		var textos: Array[String] = []
		for nodo: Node in ejemplo.find_children("*", "Label", true, false):
			textos.append((nodo as Label).text)
		assert_array(textos).contains_exactly([ControlesTactiles.TEXTO_DE_DESLIZAR])
		_almacen.free()
		pantalla.free()


## Sin un lugar fijo en el local, el joystick del ejemplo va bajo un pulgar en la mitad izquierda,
## con su tamaño y su dibujo, y no tapa ningún botón.
func test_el_joystick_del_ejemplo_aparece_bajo_el_pulgar() -> void:  # AC-CFG-069
	for tamano: Vector2i in PANTALLAS_DEL_EJEMPLO:
		get_window().size = tamano
		await _abrir()
		var pantalla: PantallaDeControles = auto_free(load(ESCENA_DE_CONTROLES).instantiate())
		add_child(pantalla)
		await _cuadros()
		var ejemplo := pantalla.pagina_tactil.celular
		var del_local := _control(ControlesTactiles.JOYSTICK)
		var joystick := ejemplo.control(ControlesTactiles.JOYSTICK)
		assert_vector(joystick.size).is_equal_approx(del_local.size, TOLERANCIA)
		_mismo_estilo(del_local as Panel, joystick as Panel)
		var perilla := joystick.get_node("Perilla") as Control
		assert_vector(perilla.size).is_equal_approx(
			(del_local.get_node("Perilla") as Control).size, TOLERANCIA
		)
		var aro := Rect2(joystick.position, joystick.size)
		assert_float(aro.get_center().x).is_less(tamano.x / 2.0)
		assert_bool(Rect2(Vector2.ZERO, tamano).encloses(aro)).is_true()
		for nombre: StringName in ANCLADOS:
			var otro := ejemplo.control(nombre)
			assert_bool(aro.intersects(Rect2(otro.position, otro.size))).is_false()
		var dedo := joystick.get_node("Dedo") as Control
		assert_bool(dedo.visible).is_true()
		_almacen.free()
		pantalla.free()


func _coincide(del_local: Control, del_ejemplo: Control) -> void:
	assert_vector(del_ejemplo.position).is_equal_approx(del_local.position, TOLERANCIA)
	assert_vector(del_ejemplo.size).is_equal_approx(del_local.size, TOLERANCIA)
	# Un botón de acción oculto no dice nada: el ejemplo muestra el de cada gesto.
	if del_local.has_node("Icono") and del_local.is_visible_in_tree():
		assert_object((del_ejemplo.get_node("Icono") as TextureRect).texture).is_same(
			(del_local.get_node("Icono") as TextureRect).texture
		)
	if del_local is Panel:
		_mismo_estilo(del_local as Panel, del_ejemplo as Panel)


func _mismo_estilo(del_local: Panel, del_ejemplo: Panel) -> void:
	var uno := del_local.get_theme_stylebox(&"panel") as StyleBoxFlat
	var otro := del_ejemplo.get_theme_stylebox(&"panel") as StyleBoxFlat
	if uno == null:
		return
	assert_bool(otro.bg_color.is_equal_approx(uno.bg_color)).is_true()
	assert_bool(otro.border_color.is_equal_approx(uno.border_color)).is_true()
	assert_int(otro.border_width_left).is_equal(uno.border_width_left)
	assert_int(otro.corner_radius_top_left).is_equal(uno.corner_radius_top_left)
