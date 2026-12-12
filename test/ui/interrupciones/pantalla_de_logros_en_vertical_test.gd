## La pantalla de logros en un teléfono: las tres columnas apiladas en una lista que se arrastra.
extends GdUnitTestSuite

const ESCENA := "res://src/ui/interrupciones/pantalla_de_logros.tscn"
const TELEFONO := Vector2i(390, 844)
const TELEFONO_APAISADO := Vector2i(844, 390)
## El lado mínimo de lo que se toca, en puntos de la pantalla.
const DEDO := 44.0


func after_test() -> void:
	Input.emulate_touch_from_mouse = false


func _pantalla(tamano: Vector2i) -> PantallaDeLogros:
	var ventana: SubViewport = auto_free(SubViewport.new())
	ventana.size = tamano
	add_child(ventana)
	var pantalla: PantallaDeLogros = load(ESCENA).instantiate()
	ventana.add_child(pantalla)
	pantalla.preparar(Logros.new(), CasoDeInvestigacion.de_la_partida())
	pantalla.abrir()
	return pantalla


func _asentar() -> void:
	for _cuadro: int in 3:
		await get_tree().process_frame


func _columnas(pantalla: PantallaDeLogros) -> Array[Rect2]:
	var rectangulos: Array[Rect2] = []
	for columna: Control in pantalla.get_node("Fondo/Panel/Desplazador/Columnas").get_children():
		rectangulos.append(columna.get_global_rect())
	return rectangulos


func _lista(pantalla: PantallaDeLogros) -> ScrollContainer:
	return pantalla.get_node("Fondo/Panel/Desplazador")


func _puntero(ventana: Viewport, evento: InputEventMouse, donde: Vector2) -> void:
	evento.position = donde
	evento.global_position = donde
	ventana.push_input(evento, true)
	await get_tree().process_frame


func _arrastrar(pantalla: PantallaDeLogros, desde: Vector2, hasta: Vector2) -> void:
	var ventana := pantalla.get_viewport()
	var apretar := InputEventMouseButton.new()
	apretar.button_index = MOUSE_BUTTON_LEFT
	apretar.button_mask = MOUSE_BUTTON_MASK_LEFT
	apretar.pressed = true
	await _puntero(ventana, apretar, desde)
	var antes := desde
	for paso: int in range(1, 11):
		var ahora := desde.lerp(hasta, paso / 10.0)
		var mover := InputEventMouseMotion.new()
		mover.button_mask = MOUSE_BUTTON_MASK_LEFT
		mover.relative = ahora - antes
		await _puntero(ventana, mover, ahora)
		antes = ahora
	var soltar := InputEventMouseButton.new()
	soltar.button_index = MOUSE_BUTTON_LEFT
	await _puntero(ventana, soltar, hasta)


func _assert_apiladas(pantalla: PantallaDeLogros) -> void:
	var columnas := _columnas(pantalla)
	assert_int(columnas.size()).is_equal(3)
	for indice: int in columnas.size():
		assert_float(columnas[indice].position.x).is_greater_equal(0.0)
		assert_float(columnas[indice].end.x).is_less_equal(float(TELEFONO.x))
		if indice > 0:
			assert_float(columnas[indice].position.y).is_greater_equal(
				columnas[indice - 1].end.y - 0.5
			)


func test_en_vertical_las_columnas_se_apilan_y_volver_alcanza_para_un_dedo() -> void:  # AC-ACH-015
	var pantalla := _pantalla(TELEFONO)
	await _asentar()
	_assert_apiladas(pantalla)
	var volver := (pantalla.get_node("Fondo/Panel/Volver") as Control).get_global_rect()
	assert_float(volver.size.x).is_greater_equal(DEDO)
	assert_float(volver.size.y).is_greater_equal(DEDO)
	assert_bool(Rect2(Vector2.ZERO, TELEFONO).encloses(volver)).is_true()


func test_arrastrando_la_lista_se_llega_al_ultimo_logro() -> void:  # AC-ACH-015
	Input.emulate_touch_from_mouse = true
	var pantalla := _pantalla(TELEFONO)
	await _asentar()
	var lista := _lista(pantalla)
	var ultimo: Control = pantalla.entradas(PantallaDeLogros.TEXTO_DE_LOS_LOGROS).back()
	assert_bool(lista.get_global_rect().encloses(ultimo.get_global_rect())).is_false()
	var desde := lista.get_global_rect().get_center()
	await _arrastrar(pantalla, desde, desde - Vector2(0, 3000))
	assert_bool(lista.get_global_rect().grow(1.0).encloses(ultimo.get_global_rect())).is_true()


func test_girar_pone_las_columnas_de_costado_y_vuelve_al_mismo_lugar() -> void:  # AC-ACH-015
	var pantalla := _pantalla(TELEFONO)
	await _asentar()
	var lista := _lista(pantalla)
	lista.scroll_vertical = 100
	await _asentar()
	var lugar := lista.scroll_vertical
	assert_int(lugar).is_greater(0)
	var ventana := pantalla.get_viewport() as SubViewport
	ventana.size = TELEFONO_APAISADO
	await _asentar()
	assert_bool(pantalla.visible).is_true()
	var columnas := _columnas(pantalla)
	for indice: int in range(1, columnas.size()):
		assert_float(columnas[indice].position.x).is_greater_equal(columnas[indice - 1].end.x)
	ventana.size = TELEFONO
	await _asentar()
	_assert_apiladas(pantalla)
	assert_int(lista.scroll_vertical).is_equal(lugar)
