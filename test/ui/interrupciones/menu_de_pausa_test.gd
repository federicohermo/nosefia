## El menú de pausa: cuatro botones, y cada uno emite su pedido aun con el árbol en pausa.
extends GdUnitTestSuite

const ESCENA := "res://src/ui/interrupciones/menu_de_pausa.tscn"
const SCRIPT := "res://src/ui/interrupciones/menu_de_pausa.gd"
const TEXTOS: Array[String] = ["REANUDAR", "CONFIGURACIONES", "LOGROS", "VOLVER AL MENÚ"]

var _reanudar: int = 0
var _volver: int = 0


func before_test() -> void:
	_reanudar = 0
	_volver = 0


func after_test() -> void:
	get_tree().paused = false


func _menu() -> MenuDePausa:
	var menu: MenuDePausa = auto_free(load(ESCENA).instantiate())
	menu.reanudar_pedido.connect(func() -> void: _reanudar += 1)
	menu.volver_al_menu_pedido.connect(func() -> void: _volver += 1)
	add_child(menu)
	return menu


func _botones(menu: MenuDePausa) -> Array[Button]:
	var botones: Array[Button] = []
	for boton: Button in menu.get_node("Fondo/Panel/Opciones").find_children(
		"*", "Button", true, false
	):
		botones.append(boton)
	return botones


func test_arranca_oculto_y_corre_solo_en_pausa() -> void:
	var menu := _menu()
	assert_bool(menu.visible).is_false()
	assert_int(menu.process_mode).is_equal(Node.PROCESS_MODE_WHEN_PAUSED)


func test_muestra_los_cuatro_botones_en_orden_y_los_cuatro_habilitados() -> void:  # AC-SAV-019
	var menu := _menu()
	var textos: Array[String] = []
	var habilitados: Array[String] = []
	for boton in _botones(menu):
		textos.append(boton.text)
		if not boton.disabled:
			habilitados.append(boton.text)
	assert_array(textos).is_equal(TEXTOS)
	assert_array(habilitados).is_equal(TEXTOS)


func test_no_ofrece_salir() -> void:  # AC-SAV-019
	for boton in _botones(_menu()):
		assert_str(boton.text).not_contains("SALIR")


func test_volver_al_menu_emite_su_pedido() -> void:  # AC-SAV-020
	var menu := _menu()
	(menu.get_node("Fondo/Panel/Opciones/VolverAlMenu") as Button).pressed.emit()
	assert_int(_volver).is_equal(1)
	assert_int(_reanudar).is_zero()


func test_con_el_arbol_en_pausa_el_clic_en_reanudar_llega() -> void:
	var menu := _menu()
	get_tree().paused = true
	menu.mostrar()
	await get_tree().process_frame
	await get_tree().process_frame
	var boton: Button = menu.get_node("Fondo/Panel/Opciones/Reanudar")
	var centro := boton.get_global_rect().get_center()
	for apretado: bool in [true, false]:
		var clic := InputEventMouseButton.new()
		clic.button_index = MOUSE_BUTTON_LEFT
		clic.pressed = apretado
		clic.position = centro
		clic.global_position = centro
		get_viewport().push_input(clic)
		await get_tree().process_frame
	assert_int(_reanudar).is_equal(1)


func test_mostrar_deja_el_foco_en_reanudar() -> void:
	var menu := _menu()
	menu.mostrar()
	assert_bool(menu.visible).is_true()
	assert_bool((menu.get_node("Fondo/Panel/Opciones/Reanudar") as Button).has_focus()).is_true()
	menu.ocultar()
	assert_bool(menu.visible).is_false()


func test_configuraciones_abre_la_pantalla_y_al_cerrarla_vuelve_a_reanudar() -> void:  # AC-CFG-010
	var menu := _menu()
	get_tree().paused = true
	menu.mostrar()
	(menu.get_node("Fondo/Panel/Opciones/Configuraciones") as Button).pressed.emit()
	var pantalla := menu.configuraciones()
	assert_bool(pantalla.visible).is_true()
	assert_bool(menu.configuraciones_abierta()).is_true()
	assert_bool((menu.get_node("Fondo/Panel") as Control).visible).is_false()
	assert_bool(get_tree().paused).is_true()
	assert_int(Input.mouse_mode).is_not_equal(Input.MOUSE_MODE_CAPTURED)
	menu.cerrar_configuraciones()
	assert_bool(pantalla.visible).is_false()
	assert_bool(menu.configuraciones_abierta()).is_false()
	assert_bool(menu.visible).is_true()
	assert_bool((menu.get_node("Fondo/Panel") as Control).visible).is_true()
	assert_bool((menu.get_node("Fondo/Panel/Opciones/Reanudar") as Button).has_focus()).is_true()
	assert_int(_reanudar).is_zero()


func test_ocultar_el_menu_cierra_tambien_configuraciones() -> void:
	var menu := _menu()
	menu.mostrar()
	menu.abrir_configuraciones()
	menu.ocultar()
	assert_bool(menu.configuraciones().visible).is_false()
	assert_bool((menu.get_node("Fondo/Panel") as Control).visible).is_true()


func test_logros_abre_su_pantalla_en_pausa_y_al_cerrarla_vuelve_el_foco() -> void:  # AC-ACH-014
	var menu := _menu()
	get_tree().paused = true
	menu.mostrar()
	(menu.get_node("Fondo/Panel/Opciones/Logros") as Button).pressed.emit()
	var pantalla := menu.pantalla_de_logros()
	assert_bool(pantalla.visible).is_true()
	assert_bool(menu.logros_abierta()).is_true()
	assert_bool((menu.get_node("Fondo/Panel") as Control).visible).is_false()
	assert_bool(pantalla.can_process()).is_true()
	assert_bool(get_tree().paused).is_true()
	menu.cerrar_logros()
	assert_bool(menu.logros_abierta()).is_false()
	assert_bool(menu.visible).is_true()
	assert_bool((menu.get_node("Fondo/Panel/Opciones/Logros") as Button).has_focus()).is_true()
	assert_int(_reanudar).is_zero()


func test_ocultar_el_menu_cierra_tambien_logros() -> void:
	var menu := _menu()
	menu.mostrar()
	menu.abrir_logros()
	menu.ocultar()
	assert_bool(menu.logros_abierta()).is_false()
	assert_bool((menu.get_node("Fondo/Panel") as Control).visible).is_true()


func test_el_menu_usa_el_tema_y_no_declara_estilos() -> void:
	var texto := FileAccess.get_file_as_string(ESCENA)
	assert_str(texto).contains("res://assets/ui/manada/tema.tres")
	assert_str(texto).not_contains("theme_override_")


func test_el_menu_no_decide() -> void:
	var texto := FileAccess.get_file_as_string(SCRIPT)
	var condicion := RegEx.create_from_string("\\b(if|elif|match)\\b")
	for linea in texto.split("\n"):
		assert_array(condicion.search_all(linea.split("#")[0])).is_empty()


func test_escala_con_el_lienzo_de_manada() -> void:
	var menu := _menu()
	var marco: Control = menu.get_node("Fondo/Panel")
	var visible := menu.get_viewport().get_visible_rect().size
	var esperado := minf(
		visible.x / LienzoDeManada.TAMANO_DEL_DISENO.x,
		visible.y / LienzoDeManada.TAMANO_DEL_DISENO.y
	)
	assert_vector(marco.scale).is_equal_approx(Vector2.ONE * esperado, Vector2.ONE * 1e-4)


func _menu_en(tamano: Vector2i) -> MenuDePausa:
	var ventana: SubViewport = auto_free(SubViewport.new())
	ventana.size = tamano
	add_child(ventana)
	var menu: MenuDePausa = load(ESCENA).instantiate()
	ventana.add_child(menu)
	menu.visible = true
	return menu


func _rectangulos(menu: MenuDePausa) -> Array[Rect2]:
	var rectangulos: Array[Rect2] = [
		(menu.get_node("Fondo/Panel/Titulo") as Control).get_global_rect()
	]
	for boton in _botones(menu):
		rectangulos.append(boton.get_global_rect())
	return rectangulos


func _asentar() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func test_en_vertical_el_titulo_y_las_opciones_se_apilan_dentro_de_la_pantalla() -> void:
	var tamano := Vector2i(390, 844)
	var menu := _menu_en(tamano)
	await _asentar()
	var pantalla := Rect2(Vector2.ZERO, tamano)
	var rectangulos := _rectangulos(menu)
	assert_float(rectangulos.back().end.y).is_greater(tamano.y * 0.85)
	for i in rectangulos.size():
		assert_bool(pantalla.encloses(rectangulos[i])).is_true()
		if i > 0:
			assert_float(rectangulos[i].position.y).is_greater_equal(rectangulos[i - 1].end.y)


## Un botón por debajo de 44 puntos no se acierta con un dedo en un teléfono.
func test_en_un_telefono_vertical_cada_boton_alcanza_para_un_dedo() -> void:
	var menu := _menu_en(Vector2i(390, 844))
	await _asentar()
	for boton in _botones(menu):
		var tamano := boton.get_global_rect().size
		assert_float(tamano.x).is_greater_equal(44.0)
		assert_float(tamano.y).is_greater_equal(44.0)


func test_girar_con_la_pausa_abierta_conserva_el_foco_y_vuelve_igual() -> void:
	var menu := _menu_en(Vector2i(1920, 1080))
	await _asentar()
	var apaisado := _rectangulos(menu)
	var logros := _botones(menu)[2]
	logros.grab_focus()
	var ventana := menu.get_viewport() as SubViewport
	ventana.size = Vector2i(390, 844)
	await _asentar()
	assert_bool(logros.has_focus()).is_true()
	ventana.size = Vector2i(1920, 1080)
	await _asentar()
	assert_bool(logros.has_focus()).is_true()
	var de_vuelta := _rectangulos(menu)
	for i in apaisado.size():
		assert_bool(de_vuelta[i].is_equal_approx(apaisado[i])).is_true()


func test_el_foco_de_la_pausa_queda_puesto_y_no_se_dibuja() -> void:  # AC-CFG-028
	var menu := _menu()
	menu.mostrar()
	var foco := menu.get_viewport().gui_get_focus_owner()
	assert_object(foco).is_not_null()
	assert_bool(foco != null and menu.is_ancestor_of(foco) and foco.has_focus()).is_true()
	assert_bool(foco != null and foco.has_focus(true)).is_false()
