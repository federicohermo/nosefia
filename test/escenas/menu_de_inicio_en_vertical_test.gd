## El menú de inicio y la carga en un teléfono: las opciones en una sola columna, en el orden de
## siempre, y cada una alcanza para un dedo.
extends GdUnitTestSuite

const ESCENA_DEL_MENU := "res://src/escenas/menu_de_inicio.tscn"
const ESCENA_DE_CARGA := preload("res://src/ui/interrupciones/pantalla_de_carga.tscn")
const TELEFONO := Vector2i(390, 844)
const APAISADO := Vector2i(1920, 1080)
## El lado mínimo de lo que se toca, en puntos de la pantalla.
const DEDO := 44.0

var _ruta: String


func before_test() -> void:
	_ruta = create_temp_dir("menu_en_vertical").path_join("partida.guardado")
	if FileAccess.file_exists(_ruta):
		DirAccess.remove_absolute(_ruta)


func after_test() -> void:
	var ajuste: AjusteDePreferencias = auto_free(AjusteDePreferencias.new())
	add_child(ajuste)
	ajuste.aplicar(Preferencias.new())


func _ventana(tamano: Vector2i) -> SubViewport:
	var ventana: SubViewport = auto_free(SubViewport.new())
	ventana.size = tamano
	add_child(ventana)
	return ventana


## Con las opciones de la web, que son las de un teléfono, y el guardado en una carpeta temporal.
func _menu(tamano: Vector2i) -> Control:
	var menu: Control = load(ESCENA_DEL_MENU).instantiate()
	(menu.get("_guardado") as Guardado).ruta = _ruta
	menu.set("_menu_de_la_web", true)
	_ventana(tamano).add_child(menu)
	return menu


func _asentar() -> void:
	for _cuadro: int in 3:
		await get_tree().process_frame


func _botones(menu: Control) -> Array[Button]:
	var botones: Array[Button] = []
	for boton: Button in menu.get_node("Marco").find_children("*", "Button", true, false):
		botones.append(boton)
	return botones


func _rectangulos(menu: Control) -> Array[Rect2]:
	var rectangulos: Array[Rect2] = [(menu.get_node("Marco/Titulo") as Control).get_global_rect()]
	for boton: Button in _botones(menu):
		rectangulos.append(boton.get_global_rect())
	return rectangulos


func _assert_en_una_columna(menu: Control) -> void:
	var pantalla := Rect2(Vector2.ZERO, TELEFONO)
	var rectangulos := _rectangulos(menu)
	for indice: int in rectangulos.size():
		assert_bool(pantalla.encloses(rectangulos[indice])).is_true()
		if indice > 0:
			assert_float(rectangulos[indice].position.y).is_greater_equal(
				rectangulos[indice - 1].end.y
			)
	var aviso: Label = menu.get("_aviso")
	for boton: Button in _botones(menu):
		assert_float(boton.get_global_rect().size.x).is_greater_equal(DEDO)
		assert_float(boton.get_global_rect().size.y).is_greater_equal(DEDO)
		assert_bool(aviso.get_global_rect().intersects(boton.get_global_rect())).is_false()
	assert_bool(pantalla.encloses(aviso.get_global_rect())).is_true()


func test_en_un_telefono_las_opciones_van_en_una_columna_y_se_tocan() -> void:
	var menu := _menu(TELEFONO)
	await _asentar()
	(menu.get("_aviso") as Label).visible = true
	await _asentar()
	assert_array(_botones(menu)).is_not_empty()
	_assert_en_una_columna(menu)
	var grandes := Preferencias.new()
	grandes.poner(Preferencias.Campo.TEXTOS, Preferencias.maximo(Preferencias.Campo.TEXTOS))
	var ajuste: AjusteDePreferencias = auto_free(AjusteDePreferencias.new())
	add_child(ajuste)
	ajuste.aplicar(grandes)
	await _asentar()
	_assert_en_una_columna(menu)


func test_girar_el_menu_conserva_el_foco_y_vuelve_igual() -> void:
	var menu := _menu(APAISADO)
	await _asentar()
	var apaisado := _rectangulos(menu)
	var logros := _botones(menu)[2]
	logros.grab_focus()
	var ventana := menu.get_viewport() as SubViewport
	for tamano: Vector2i in [TELEFONO, APAISADO]:
		ventana.size = tamano
		await _asentar()
		assert_bool(logros.has_focus()).is_true()
	var de_vuelta := _rectangulos(menu)
	for indice: int in apaisado.size():
		assert_bool(de_vuelta[indice].is_equal_approx(apaisado[indice])).is_true()


func test_la_carga_entra_en_un_telefono_y_girar_no_la_reinicia() -> void:
	var ventana := _ventana(TELEFONO)
	var carga: PantallaDeCarga = ESCENA_DE_CARGA.instantiate()
	ventana.add_child(carga)
	carga.mostrar()
	carga.pintar(0.5)
	carga.contar_preparacion(999, 999)
	await _asentar()
	var pantalla := Rect2(Vector2.ZERO, TELEFONO)
	for nodo: String in ["Marco/Centro/Borde", "Marco/Centro/Texto", "Marco/Centro/Detalle"]:
		var rect := (carga.get_node(nodo) as Control).get_global_rect()
		assert_bool(pantalla.encloses(rect)).is_true()
		assert_float(rect.get_center().x).is_equal_approx(TELEFONO.x / 2.0, 1.0)
	ventana.size = APAISADO
	await _asentar()
	assert_bool(carga.visible).is_true()
	assert_float(carga.progreso()).is_equal_approx(0.5, 1e-6)


func test_la_ultima_opcion_queda_al_alcance_del_pulgar() -> void:
	var menu := _menu(TELEFONO)
	await _asentar()
	var ultima := _botones(menu).back() as Button
	assert_float(ultima.get_global_rect().end.y).is_greater(TELEFONO.y * 0.85)
