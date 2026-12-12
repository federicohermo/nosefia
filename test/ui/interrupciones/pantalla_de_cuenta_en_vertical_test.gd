## La pantalla de cuenta en un teléfono: el campo queda donde el teclado del sistema no lo tapa, y
## cada paso entra entero.
extends GdUnitTestSuite

const ESCENA := "res://src/ui/interrupciones/pantalla_de_cuenta.tscn"
const TELEFONO := Vector2i(390, 844)
const TELEFONO_APAISADO := Vector2i(844, 390)
## El lado mínimo de lo que se toca, en puntos de la pantalla.
const DEDO := 44.0


func after_test() -> void:
	DetectorDeModoDeEntrada.olvidar()


func _pantalla(tamano: Vector2i) -> PantallaDeCuenta:
	var ventana: SubViewport = auto_free(SubViewport.new())
	ventana.size = tamano
	add_child(ventana)
	var pantalla: PantallaDeCuenta = load(ESCENA).instantiate()
	ventana.add_child(pantalla)
	return pantalla


func _jugar_con_el_dedo() -> void:
	var detector: DetectorDeModoDeEntrada = auto_free(DetectorDeModoDeEntrada.new())
	detector.preferir(ModoDeEntrada.Modo.TACTIL)


func _asentar() -> void:
	for _cuadro: int in 3:
		await get_tree().process_frame


func _nodo(pantalla: PantallaDeCuenta, nombre: String) -> Control:
	return pantalla.get_node("Fondo/Panel/Columna/" + nombre)


func _assert_en_la_mitad_de_arriba(pantalla: PantallaDeCuenta, tamano: Vector2i) -> void:
	for nombre: String in ["Campo", "Principal"]:
		var control := _nodo(pantalla, nombre)
		assert_bool(control.is_visible_in_tree()).is_true()
		var rect := control.get_global_rect()
		assert_float(rect.position.y).is_greater_equal(0.0)
		assert_float(rect.end.y).is_less_equal(tamano.y / 2.0)


func _assert_entra_y_se_toca(pantalla: PantallaDeCuenta) -> void:
	var adentro := Rect2(Vector2.ZERO, TELEFONO).grow(0.5)
	for control: Control in pantalla.marco().find_children("*", "Control", true, false):
		if not control.is_visible_in_tree():
			continue
		var rect := control.get_global_rect()
		(
			assert_bool(adentro.encloses(rect))
			. override_failure_message("%s se sale: %s" % [control.name, rect])
			. is_true()
		)
		if control is Button or control is LineEdit:
			assert_float(rect.size.x).is_greater_equal(DEDO)
			assert_float(rect.size.y).is_greater_equal(DEDO)


func test_en_vertical_el_campo_y_el_boton_quedan_sobre_el_teclado() -> void:  # AC-CLD-032
	var pantalla := _pantalla(TELEFONO)
	pantalla.abrir("", false)
	await _asentar()
	_assert_en_la_mitad_de_arriba(pantalla, TELEFONO)
	pantalla.codigo_enviado()
	await _asentar()
	assert_bool(_nodo(pantalla, "PedirOtro").is_visible_in_tree()).is_true()
	_assert_en_la_mitad_de_arriba(pantalla, TELEFONO)


func test_en_apaisado_con_el_dedo_el_campo_queda_sobre_el_teclado() -> void:  # AC-CLD-032
	_jugar_con_el_dedo()
	var pantalla := _pantalla(TELEFONO_APAISADO)
	pantalla.abrir("", false)
	await _asentar()
	_assert_en_la_mitad_de_arriba(pantalla, TELEFONO_APAISADO)
	pantalla.codigo_enviado()
	await _asentar()
	assert_bool(_nodo(pantalla, "PedirOtro").is_visible_in_tree()).is_true()
	_assert_en_la_mitad_de_arriba(pantalla, TELEFONO_APAISADO)


func test_en_un_telefono_cada_paso_entra_y_se_toca_con_un_dedo() -> void:  # AC-CLD-032
	var pantalla := _pantalla(TELEFONO)
	var pasos: Array[Callable] = [
		func() -> void: pantalla.abrir("", false),
		func() -> void: pantalla.codigo_enviado(),
		func() -> void: pantalla.abrir("alguien@ejemplo.com", true),
		func() -> void: (_nodo(pantalla, "BorrarCuenta") as Button).pressed.emit(),
		func() -> void: pantalla.preguntar_conflicto(3, 4),
		func() -> void: pantalla.abrir("", false, false),
	]
	for paso: Callable in pasos:
		paso.call()
		await _asentar()
		assert_bool(pantalla.visible).is_true()
		_assert_entra_y_se_toca(pantalla)


func test_girar_conserva_el_texto_y_el_foco_del_campo() -> void:  # AC-CLD-032
	var pantalla := _pantalla(TELEFONO)
	pantalla.abrir("", false)
	await _asentar()
	var campo := _nodo(pantalla, "Campo") as LineEdit
	campo.text = "alguien@ej"
	campo.grab_focus()
	var ventana := pantalla.get_viewport() as SubViewport
	for tamano: Vector2i in [TELEFONO_APAISADO, TELEFONO]:
		ventana.size = tamano
		await _asentar()
		assert_bool(pantalla.visible).is_true()
		assert_str(campo.text).is_equal("alguien@ej")
		assert_bool(campo.has_focus()).is_true()
