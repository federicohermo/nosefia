## La pantalla de la cuenta: sin sesión un mismo campo y un mismo botón piden el email y después el
## código; con sesión muestra el email y los dos botones. Avisa lo que el jugador pidió y no habla
## con la nube.
extends "res://test/suite_de_la_cuenta.gd"


func test_sin_sesion_pide_el_email_y_no_muestra_los_botones_de_la_cuenta() -> void:  # AC-CLD-030
	var pantalla := _pantalla(false)
	assert_bool(_campo(pantalla).visible).is_true()
	assert_str(_campo(pantalla).placeholder_text).is_equal(PantallaDeCuenta.TEXTO_DEL_EMAIL)
	assert_int(_campo(pantalla).max_length).is_zero()
	assert_str(_boton(pantalla, "Principal").text).is_equal(
		PantallaDeCuenta.TEXTO_DE_PEDIR_EL_CODIGO
	)
	for oculto: String in [
		"PedirOtro", "CerrarSesion", "BorrarCuenta", "Cancelar", "ConfirmarBorrado"
	]:
		assert_bool(_boton(pantalla, oculto).visible).is_false()


func test_con_sesion_muestra_el_email_y_los_dos_botones() -> void:  # AC-CLD-030
	var pantalla := _pantalla(true)
	assert_bool(_boton(pantalla, "CerrarSesion").visible).is_true()
	assert_bool(_boton(pantalla, "BorrarCuenta").visible).is_true()
	assert_bool(_campo(pantalla).visible).is_false()
	for oculto: String in ["Principal", "PedirOtro", "Cancelar", "ConfirmarBorrado"]:
		assert_bool(_boton(pantalla, oculto).visible).is_false()
	assert_str((pantalla.find_child("Cuenta", true, false) as Label).text).is_equal(CORREO)


func test_el_mismo_campo_y_el_mismo_boton_pasan_a_pedir_el_codigo() -> void:  # AC-CLD-003
	var pantalla := _pantalla(false)
	_campo(pantalla).text = " " + CORREO + " "
	_boton(pantalla, "Principal").pressed.emit()
	assert_array(_codigos).is_equal([CORREO])
	pantalla.codigo_enviado()
	var campo := _campo(pantalla)
	assert_bool(campo.visible).is_true()
	assert_str(campo.text).is_empty()
	assert_str(campo.placeholder_text).is_equal(PantallaDeCuenta.TEXTO_DEL_CODIGO)
	assert_int(campo.max_length).is_greater_equal(CODIGO.length())
	assert_bool(campo.has_focus()).is_true()
	assert_str(_boton(pantalla, "Principal").text).is_equal(PantallaDeCuenta.TEXTO_DE_ENTRAR)
	assert_bool(_boton(pantalla, "PedirOtro").visible).is_true()


func test_entrar_avisa_con_el_email_guardado_y_el_codigo() -> void:  # AC-CLD-003
	var pantalla := _esperando_el_codigo()
	_campo(pantalla).text = " " + CODIGO + " "
	_boton(pantalla, "Principal").pressed.emit()
	assert_array(_ingresos).is_equal([[CORREO, CODIGO]])


func test_el_enter_del_campo_hace_lo_del_boton_de_cada_paso() -> void:  # AC-CLD-003
	var pantalla := _pantalla(false)
	_campo(pantalla).text = CORREO
	_campo(pantalla).text_submitted.emit(CORREO)
	assert_array(_codigos).is_equal([CORREO])
	pantalla.codigo_enviado()
	_campo(pantalla).text = CODIGO
	_campo(pantalla).text_submitted.emit(CODIGO)
	assert_array(_ingresos).is_equal([[CORREO, CODIGO]])


func test_pedir_otro_codigo_vuelve_a_pedirlo_para_el_mismo_email() -> void:  # AC-CLD-004
	var pantalla := _esperando_el_codigo()
	_boton(pantalla, "PedirOtro").pressed.emit()
	assert_array(_codigos).is_equal([CORREO, CORREO])


func test_un_codigo_rechazado_deja_un_mensaje_y_deja_pedir_otro() -> void:  # AC-CLD-004
	var pantalla := _esperando_el_codigo()
	_campo(pantalla).text = "00000000"
	_boton(pantalla, "Principal").pressed.emit()
	pantalla.sesion_rechazada()
	assert_str(_mensaje(pantalla)).is_equal(PantallaDeCuenta.TEXTO_DEL_CODIGO_RECHAZADO)
	assert_str(_campo(pantalla).text).is_empty()
	assert_bool(_boton(pantalla, "PedirOtro").visible).is_true()
	_no_espera_nada(pantalla)


func test_el_mensaje_de_falla_es_el_de_lo_que_se_pidio() -> void:  # AC-CLD-004
	var pantalla := _pantalla(false)
	_campo(pantalla).text = CORREO
	_boton(pantalla, "Principal").pressed.emit()
	pantalla.sesion_rechazada()
	assert_str(_mensaje(pantalla)).is_equal(PantallaDeCuenta.TEXTO_DEL_PEDIDO_RECHAZADO)
	assert_str(_campo(pantalla).text).is_equal(CORREO)
	_no_espera_nada(pantalla)
	_boton(pantalla, "Principal").pressed.emit()
	pantalla.codigo_enviado()
	_campo(pantalla).text = "00000000"
	_boton(pantalla, "Principal").pressed.emit()
	pantalla.sesion_rechazada()
	assert_str(_mensaje(pantalla)).is_equal(PantallaDeCuenta.TEXTO_DEL_CODIGO_RECHAZADO)
	_boton(pantalla, "PedirOtro").pressed.emit()
	pantalla.sesion_rechazada()
	assert_str(_mensaje(pantalla)).is_equal(PantallaDeCuenta.TEXTO_DEL_PEDIDO_RECHAZADO)


func test_sin_nube_avisa_como_reactivarla_y_solo_deja_volver() -> void:  # AC-CLD-028
	var pantalla := _pantalla(false)
	pantalla.abrir("", false, false)
	assert_str(_mensaje(pantalla)).is_equal(PantallaDeCuenta.TEXTO_DE_LA_NUBE_DESACTIVADA)
	assert_bool(_campo(pantalla).visible).is_false()
	assert_bool((pantalla.find_child("Cuenta", true, false) as Label).visible).is_false()
	for boton: Button in pantalla.find_children("*", "Button", true, false):
		assert_bool(boton.visible).is_equal(boton == _boton(pantalla, "Volver"))
	assert_bool(_boton(pantalla, "Volver").has_focus()).is_true()
	pantalla._unhandled_input(_esc())
	assert_int(_cierres).is_equal(1)


func test_cerrar_la_sesion_avisa_una_vez() -> void:  # AC-CLD-024
	var pantalla := _pantalla(true)
	_boton(pantalla, "CerrarSesion").pressed.emit()
	assert_int(_cierres_de_sesion).is_equal(1)


func test_volver_cierra_y_avisa() -> void:
	var pantalla := _pantalla(true)
	_boton(pantalla, "Volver").pressed.emit()
	assert_int(_cierres).is_equal(1)
	assert_bool(pantalla.visible).is_false()


func test_el_conflicto_muestra_las_dos_jornadas_y_no_deja_volver() -> void:  # AC-CLD-009
	var pantalla := _preguntando()
	assert_str(_boton(pantalla, "Local").text).is_equal(PantallaDeCuenta.TEXTO_DE_LA_LOCAL % 2)
	assert_str(_boton(pantalla, "Nube").text).is_equal(PantallaDeCuenta.TEXTO_DE_LA_NUBE % 5)
	assert_str(_mensaje(pantalla)).is_equal(PantallaDeCuenta.TEXTO_DEL_CONFLICTO)
	assert_bool(_boton(pantalla, "Local").has_focus()).is_true()
	assert_bool(_campo(pantalla).visible).is_false()
	for oculto: String in ["Volver", "CerrarSesion", "BorrarCuenta", "Principal", "Cancelar"]:
		assert_bool(_boton(pantalla, oculto).visible).is_false()


func test_esc_no_cierra_el_conflicto_ni_elige() -> void:  # AC-CLD-009
	var pantalla := _preguntando()
	pantalla._unhandled_input(_esc())
	assert_bool(pantalla.visible).is_true()
	assert_bool(_boton(pantalla, "Local").visible).is_true()
	assert_int(_cierres).is_equal(0)
	assert_array(_resueltos).is_empty()


func test_volver_a_abrir_despues_del_conflicto_recupera_volver() -> void:  # AC-CLD-030
	var pantalla := _preguntando()
	pantalla.sesion_cerrada()
	assert_bool(pantalla.visible).is_false()
	pantalla.abrir("", false)
	assert_bool(_boton(pantalla, "Volver").visible).is_true()
	assert_bool(_boton(pantalla, "Local").visible).is_false()
	assert_bool(_boton(pantalla, "Nube").visible).is_false()
