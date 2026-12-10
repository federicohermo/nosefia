## La cuenta del traductor de la nube: el código, la sesión, cerrarla y borrarla, y lo que no
## sincroniza. Ningún caso toca la red.
extends "res://test/suite_de_la_nube.gd"


func test_sin_sesion_ningun_guardado_borrado_ni_carga_hace_un_pedido() -> void:  # AC-CLD-001
	_guardar_local(3)
	_traductor.subir_la_partida({"jornada": 3})
	_traductor.borrar_la_partida()
	_traductor.subir_los_logros(Logros.new())
	await _traductor.al_abrir_el_juego()
	assert_int(_transporte.pedidos.size()).is_equal(0)
	assert_bool(_traductor.hay_sesion()).is_false()
	assert_bool(ArchivoDeSesion.hay_sesion(_sesion.cargar())).is_false()


func test_fuera_de_la_web_no_hay_cuenta_aunque_haya_un_archivo_de_sesion() -> void:  # AC-CLD-002
	_iniciar_la_sesion()
	var inactivo := _armar(false)
	assert_bool(inactivo.hay_sesion()).is_false()
	inactivo.subir_la_partida({})
	inactivo.borrar_la_partida()
	await inactivo.al_abrir_el_juego()
	await inactivo.pedir_el_codigo(CORREO)
	await inactivo.iniciar_sesion(CORREO, "12345678")
	assert_int(_transporte.pedidos.size()).is_equal(0)


func test_el_codigo_se_pide_con_el_email_y_sin_contrasena() -> void:  # AC-CLD-003
	_transporte.responder(POST, "/auth/v1/otp", 200, "{}")
	await _traductor.pedir_el_codigo(CORREO)
	assert_int(_codigos).is_equal(1)
	var cuerpo: Dictionary = _transporte.cuerpo_de(POST, "/auth/v1/otp")
	assert_str(cuerpo["email"]).is_equal(CORREO)
	assert_bool(cuerpo.has("password")).is_false()
	await _traductor.pedir_el_codigo(CORREO)
	assert_int(_transporte.cantidad(POST, "/auth/v1/otp")).is_equal(2)
	assert_int(_codigos).is_equal(2)


func test_el_codigo_bueno_inicia_la_sesion() -> void:  # AC-CLD-003
	_transporte.responder(POST, "/auth/v1/verify", 200, SESION_BUENA)
	_la_nube_dice("[]")
	await _traductor.iniciar_sesion(CORREO, "12345678")
	assert_int(_iniciadas).is_equal(1)
	assert_bool(_traductor.hay_sesion()).is_true()
	assert_str(_traductor.email()).is_equal(CORREO)
	var cuerpo: Dictionary = _transporte.cuerpo_de(POST, "/auth/v1/verify")
	assert_str(cuerpo["token"]).is_equal("12345678")
	assert_bool(cuerpo.has("password")).is_false()


func test_un_codigo_equivocado_o_vencido_deja_sin_sesion_y_lo_local_igual() -> void:  # AC-CLD-004
	_guardar_local(3)
	_transporte.responder(POST, "/auth/v1/verify", 403, '{"error": "otp_expired"}')
	await _traductor.iniciar_sesion(CORREO, "00000000")
	assert_int(_rechazos).is_equal(1)
	assert_bool(_traductor.hay_sesion()).is_false()
	assert_int(_jornada_local()).is_equal(3)
	assert_int(_transporte.cantidad(POST, TABLA)).is_equal(0)


func test_la_sesion_sobrevive_a_recargar_la_pagina() -> void:  # AC-CLD-005
	_iniciar_la_sesion()
	var otro_arranque := _armar(true)
	assert_bool(otro_arranque.hay_sesion()).is_true()
	assert_str(otro_arranque.email()).is_equal(CORREO)


func test_una_sesion_vencida_se_renueva_sola() -> void:  # AC-CLD-005
	_iniciar_la_sesion(true)
	_transporte.responder(POST, "grant_type=refresh_token", 200, SESION_BUENA)
	_la_nube_dice("[]")
	await _traductor.al_abrir_el_juego()
	assert_int(_transporte.cantidad(POST, "grant_type=refresh_token")).is_equal(1)
	assert_bool(_traductor.hay_sesion()).is_true()
	assert_str(_sesion.cargar()[ArchivoDeSesion.CLAVE_DEL_ACCESO]).is_equal("acceso-nuevo")
	assert_str(_traductor.email()).is_equal(CORREO)


func test_una_sesion_que_no_se_renueva_deja_sin_sesion_y_lo_local_igual() -> void:  # AC-CLD-005
	_iniciar_la_sesion(true)
	_guardar_local(4)
	_transporte.responder(POST, "grant_type=refresh_token", 400, '{"error": "invalid"}')
	await _traductor.al_abrir_el_juego()
	assert_bool(_traductor.hay_sesion()).is_false()
	assert_int(_jornada_local()).is_equal(4)
	assert_int(_transporte.cantidad(GET, TABLA)).is_equal(0)


func test_cerrar_la_sesion_no_borra_nada_de_la_nube_ni_del_dispositivo() -> void:  # AC-CLD-024
	_guardar_local(3)
	var logros := Logros.new()
	logros.desbloquear(Logros.Logro.REBELDE)
	_logros.escribir(logros)
	_iniciar_la_sesion()
	var datos := _sesion.cargar()
	datos[ArchivoDeSesion.CLAVE_DEL_PENDIENTE] = true
	_sesion.escribir(datos)
	_traductor.cerrar_sesion()
	assert_bool(_traductor.hay_sesion()).is_false()
	assert_int(_transporte.pedidos.size()).is_equal(0)
	assert_int(_jornada_local()).is_equal(3)
	assert_bool(_logros.cargar().desbloqueado(Logros.Logro.REBELDE)).is_true()
	assert_bool(_traductor.hay_pendiente()).is_false()


func test_borrar_la_cuenta_borra_la_nube_y_deja_lo_del_dispositivo() -> void:  # AC-CLD-025
	_guardar_local(3)
	_iniciar_la_sesion()
	var datos := _sesion.cargar()
	datos[ArchivoDeSesion.CLAVE_DEL_PENDIENTE] = true
	_sesion.escribir(datos)
	_transporte.responder(POST, "/rpc/" + ConfiguracionDeLaNube.FUNCION_DE_BORRADO, 204)
	await _traductor.borrar_la_cuenta()
	(
		assert_int(_transporte.cantidad(POST, "/rpc/" + ConfiguracionDeLaNube.FUNCION_DE_BORRADO))
		. is_equal(1)
	)
	assert_bool(_traductor.hay_sesion()).is_false()
	assert_bool(_traductor.hay_pendiente()).is_false()
	assert_int(_jornada_local()).is_equal(3)


func test_si_la_nube_no_borra_la_cuenta_el_jugador_sigue_con_sesion() -> void:  # AC-CLD-025
	_iniciar_la_sesion()
	_transporte.responder(POST, "/rpc/", 500, "{}")
	await _traductor.borrar_la_cuenta()
	assert_bool(_traductor.hay_sesion()).is_true()
	assert_int(_fallos).is_equal(1)


func test_el_arranque_de_prueba_no_sube_ni_baja_con_la_sesion_iniciada() -> void:  # AC-CLD-028
	_iniciar_la_sesion()
	_guardar_local(3)
	var en_prueba := _armar(false)
	await en_prueba.al_abrir_el_juego()
	en_prueba.subir_la_partida({})
	en_prueba.borrar_la_partida()
	en_prueba.subir_los_logros(Logros.new())
	assert_int(_transporte.pedidos.size()).is_equal(0)
	assert_int(_jornada_local()).is_equal(3)
