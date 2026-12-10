## La pantalla de la cuenta con un pedido en vuelo, y el borrado de la cuenta con su confirmación.
extends "res://test/suite_de_la_cuenta.gd"


func test_pidiendo_el_codigo_el_boton_late_y_no_se_manda_dos_veces() -> void:  # AC-CLD-003
	var pantalla := _pantalla(false)
	_campo(pantalla).text = CORREO
	_boton(pantalla, "Principal").pressed.emit()
	_esta_en_espera(pantalla, "Principal", PantallaDeCuenta.TEXTO_DE_ENVIANDO)
	_boton(pantalla, "Principal").pressed.emit()
	_campo(pantalla).text_submitted.emit(CORREO)
	assert_array(_codigos).is_equal([CORREO])
	pantalla.codigo_enviado()
	_no_espera_nada(pantalla)


func test_pidiendo_otro_codigo_late_ese_boton() -> void:  # AC-CLD-004
	var pantalla := _esperando_el_codigo()
	_boton(pantalla, "PedirOtro").pressed.emit()
	_esta_en_espera(pantalla, "PedirOtro", PantallaDeCuenta.TEXTO_DE_ENVIANDO)
	assert_bool(_boton(pantalla, "Principal").disabled).is_true()
	pantalla.codigo_enviado()
	_no_espera_nada(pantalla)
	assert_str(_boton(pantalla, "PedirOtro").text).is_equal(PantallaDeCuenta.TEXTO_DE_PEDIR_OTRO)


func test_entrando_late_hasta_que_la_nube_decide() -> void:  # AC-CLD-003
	var pantalla := _entrando()
	assert_bool(_boton(pantalla, "PedirOtro").disabled).is_true()
	pantalla.sesion_iniciada(CORREO)
	_esta_en_espera(pantalla, "Principal", PantallaDeCuenta.TEXTO_DE_ENTRANDO)
	assert_bool(_boton(pantalla, "CerrarSesion").visible).is_false()
	pantalla.sincronizado()
	_no_espera_nada(pantalla)
	assert_bool(_boton(pantalla, "CerrarSesion").visible).is_true()
	assert_str(_mensaje(pantalla)).is_empty()


func test_con_conflicto_pasa_de_entrando_a_la_pregunta() -> void:  # AC-CLD-009
	var pantalla := _entrando()
	pantalla.sesion_iniciada(CORREO)
	pantalla.preguntar_conflicto(2, 5)
	_no_espera_nada(pantalla)
	assert_bool(_boton(pantalla, "Local").visible).is_true()
	assert_bool(_boton(pantalla, "CerrarSesion").visible).is_false()


func test_si_la_nube_falla_entrando_queda_en_la_cuenta_con_el_aviso() -> void:  # AC-CLD-031
	var pantalla := _entrando()
	pantalla.sesion_iniciada(CORREO)
	pantalla.sincronizacion_fallida()
	_no_espera_nada(pantalla)
	assert_str(_mensaje(pantalla)).is_equal(PantallaDeCuenta.TEXTO_DE_LA_FALLA)
	assert_bool(_boton(pantalla, "CerrarSesion").visible).is_true()


func test_elegir_en_el_conflicto_avisa_una_vez_y_late_en_ese_boton() -> void:  # AC-CLD-009
	for elegido: Array in [["Local", true], ["Nube", false]]:
		_resueltos = []
		var pantalla := _preguntando()
		var texto: String = _boton(pantalla, elegido[0]).text
		_boton(pantalla, elegido[0]).pressed.emit()
		_boton(pantalla, "Local").pressed.emit()
		_boton(pantalla, "Nube").pressed.emit()
		assert_array(_resueltos).is_equal([elegido[1]])
		_esta_en_espera(pantalla, elegido[0], texto)
		assert_bool(_boton(pantalla, "Local").disabled).is_true()
		assert_bool(_boton(pantalla, "Nube").disabled).is_true()


func test_una_eleccion_que_falla_deja_elegir_de_nuevo() -> void:  # AC-CLD-009
	var pantalla := _preguntando(true)
	_boton(pantalla, "Nube").pressed.emit()
	pantalla.sincronizacion_fallida()
	_no_espera_nada(pantalla)
	assert_str(_mensaje(pantalla)).is_equal(PantallaDeCuenta.TEXTO_DE_LA_FALLA)
	assert_bool(_boton(pantalla, "Local").visible).is_true()
	_boton(pantalla, "Nube").pressed.emit()
	assert_array(_resueltos).is_equal([false, false])
	assert_str(_mensaje(pantalla)).is_equal(PantallaDeCuenta.TEXTO_DEL_CONFLICTO)


func test_resuelto_el_conflicto_sobre_la_cuenta_muestra_la_cuenta() -> void:  # AC-CLD-009
	var pantalla := _preguntando()
	_boton(pantalla, "Local").pressed.emit()
	pantalla.sincronizado()
	_no_espera_nada(pantalla)
	assert_bool(pantalla.visible).is_true()
	assert_bool(_boton(pantalla, "CerrarSesion").visible).is_true()
	assert_bool(_boton(pantalla, "Volver").has_focus()).is_true()


func test_resuelto_el_conflicto_que_la_abrio_se_va_con_un_fundido() -> void:  # AC-CLD-009
	var pantalla := _preguntando(true)
	_boton(pantalla, "Local").pressed.emit()
	pantalla.sincronizado()
	assert_bool(pantalla.visible).is_true()
	await await_millis(400)
	assert_bool(pantalla.visible).is_false()
	assert_int(_cierres).is_equal(1)
	assert_bool(pantalla.se_abrio_sola()).is_true()
	pantalla.abrir(CORREO, true)
	assert_float(pantalla.marco().modulate.a).is_equal(1.0)


func test_sincronizar_sin_estar_esperandolo_no_toca_la_pantalla() -> void:  # AC-CLD-025
	var pantalla := _confirmando()
	_boton(pantalla, "ConfirmarBorrado").pressed.emit()
	pantalla.sincronizado()
	assert_bool(_boton(pantalla, "BorrarCuenta").visible).is_false()
	_esta_en_espera(pantalla, "ConfirmarBorrado", PantallaDeCuenta.TEXTO_DE_BORRANDO)


func test_los_puntos_laten_desfasados() -> void:  # AC-CLD-003
	var pantalla := _pantalla(false)
	_campo(pantalla).text = CORREO
	_boton(pantalla, "Principal").pressed.emit()
	var puntos := _puntos(pantalla)
	assert_int(puntos.size()).is_equal(3)
	if puntos.size() != 3:
		return
	await await_idle_frame()
	var opacidad := puntos[0].modulate.a
	await await_millis(200)
	assert_float(puntos[0].modulate.a).is_not_equal(opacidad)
	assert_float(puntos[0].modulate.a).is_not_equal(puntos[1].modulate.a)
	assert_float(puntos[0].position.x).is_less(puntos[1].position.x)


func test_la_respuesta_en_el_mismo_cuadro_no_deja_el_latido_puesto() -> void:  # AC-CLD-004
	var pantalla := _pantalla(false)
	pantalla.codigo_pedido.connect(func(_email: String) -> void: pantalla.codigo_enviado())
	_campo(pantalla).text = CORREO
	_boton(pantalla, "Principal").pressed.emit()
	_no_espera_nada(pantalla)
	assert_str(_boton(pantalla, "Principal").text).is_equal(PantallaDeCuenta.TEXTO_DE_ENTRAR)


func test_volver_a_abrir_arranca_limpio_en_el_email() -> void:  # AC-CLD-030
	var pantalla := _esperando_el_codigo()
	_campo(pantalla).text = CODIGO
	_boton(pantalla, "Principal").pressed.emit()
	pantalla.cerrar()
	assert_array(_puntos(pantalla)).is_empty()
	pantalla.abrir("", false)
	_no_espera_nada(pantalla)
	assert_str(_campo(pantalla).text).is_empty()
	assert_str(_campo(pantalla).placeholder_text).is_equal(PantallaDeCuenta.TEXTO_DEL_EMAIL)
	assert_str(_boton(pantalla, "Principal").text).is_equal(
		PantallaDeCuenta.TEXTO_DE_PEDIR_EL_CODIGO
	)


func test_borrar_la_cuenta_pasa_a_un_paso_de_confirmacion() -> void:  # AC-CLD-025
	var pantalla := _confirmando()
	assert_int(_borrados).is_equal(0)
	assert_str(_mensaje(pantalla)).is_equal(PantallaDeCuenta.TEXTO_DE_LA_CONFIRMACION)
	assert_bool(_boton(pantalla, "Cancelar").visible).is_true()
	assert_bool(_boton(pantalla, "ConfirmarBorrado").visible).is_true()
	assert_bool(_boton(pantalla, "Cancelar").has_focus()).is_true()
	assert_bool(_boton(pantalla, "CerrarSesion").visible).is_false()
	assert_bool(_boton(pantalla, "BorrarCuenta").visible).is_false()


func test_cancelar_vuelve_a_la_cuenta_sin_borrar() -> void:  # AC-CLD-025
	var pantalla := _confirmando()
	_boton(pantalla, "Cancelar").pressed.emit()
	assert_int(_borrados).is_equal(0)
	assert_bool(_boton(pantalla, "BorrarCuenta").visible).is_true()
	assert_bool(_boton(pantalla, "ConfirmarBorrado").visible).is_false()
	assert_str(_mensaje(pantalla)).is_empty()


func test_esc_en_la_confirmacion_cancela_y_no_cierra_la_pantalla() -> void:  # AC-CLD-025
	var pantalla := _confirmando()
	pantalla._unhandled_input(_esc())
	assert_bool(pantalla.visible).is_true()
	assert_int(_cierres).is_equal(0)
	assert_bool(_boton(pantalla, "BorrarCuenta").visible).is_true()
	pantalla._unhandled_input(_esc())
	assert_bool(pantalla.visible).is_false()
	assert_int(_cierres).is_equal(1)


func test_confirmar_el_borrado_avisa_una_vez_y_late() -> void:  # AC-CLD-025
	var pantalla := _confirmando()
	_boton(pantalla, "ConfirmarBorrado").pressed.emit()
	_boton(pantalla, "ConfirmarBorrado").pressed.emit()
	assert_int(_borrados).is_equal(1)
	_esta_en_espera(pantalla, "ConfirmarBorrado", PantallaDeCuenta.TEXTO_DE_BORRANDO)
	assert_bool(_boton(pantalla, "Cancelar").disabled).is_true()
	pantalla.cuenta_borrada()
	_no_espera_nada(pantalla)
	assert_str(_mensaje(pantalla)).is_equal(PantallaDeCuenta.TEXTO_DE_LA_CUENTA_BORRADA)
	assert_bool(_campo(pantalla).visible).is_true()
	assert_str(_campo(pantalla).placeholder_text).is_equal(PantallaDeCuenta.TEXTO_DEL_EMAIL)


func test_un_borrado_que_falla_vuelve_a_la_cuenta_con_el_mensaje() -> void:  # AC-CLD-025
	var pantalla := _confirmando()
	_boton(pantalla, "ConfirmarBorrado").pressed.emit()
	pantalla.sincronizacion_fallida()
	_no_espera_nada(pantalla)
	assert_str(_mensaje(pantalla)).is_equal(PantallaDeCuenta.TEXTO_DE_LA_FALLA)
	assert_bool(_boton(pantalla, "BorrarCuenta").visible).is_true()


func test_cada_paso_aparece_con_una_transicion_que_no_demora_la_logica() -> void:  # AC-CLD-030
	var pantalla := _pantalla(true)
	var columna: Control = pantalla.find_child("Columna", true, false)
	await await_millis(400)
	assert_float(columna.modulate.a).is_equal(1.0)
	_boton(pantalla, "BorrarCuenta").pressed.emit()
	assert_bool(_boton(pantalla, "Cancelar").visible).is_true()
	assert_float(columna.modulate.a).is_less(1.0)
	await await_millis(400)
	assert_float(columna.modulate.a).is_equal(1.0)


func test_la_respuesta_a_una_pantalla_cerrada_no_roba_el_foco() -> void:  # AC-CLD-030
	var afuera: Button = auto_free(Button.new())
	add_child(afuera)
	for respuesta: String in ["codigo_enviado", "cuenta_borrada", "sesion_iniciada"]:
		var pantalla := _esperando_el_codigo()
		pantalla.cerrar()
		afuera.grab_focus()
		if respuesta == "sesion_iniciada":
			pantalla.sesion_iniciada(CORREO)
		else:
			pantalla.call(respuesta)
		assert_bool(afuera.has_focus()).is_true()
