## Qué hace el traductor al iniciar sesión según lo que tengan los dos lados.
extends "res://test/suite_de_la_nube.gd"


func test_solo_el_dispositivo_tiene_partida_sube_a_una_nube_sin_fila() -> void:  # AC-CLD-007
	_guardar_local(3)
	_transporte.responder(POST, "/auth/v1/verify", 200, SESION_BUENA)
	_la_nube_dice("[]")
	_la_nube_acepta()
	await _traductor.iniciar_sesion(CORREO, "12345678")
	assert_int(_transporte.cantidad(POST, TABLA)).is_equal(1)
	assert_int(_partida_subida()).is_equal(3)
	assert_int(_jornada_local()).is_equal(3)
	assert_int(_sincronizados).is_equal(1)


func test_solo_el_dispositivo_tiene_partida_sube_a_una_fila_sin_partida() -> void:  # AC-CLD-007
	_guardar_local(3)
	_transporte.responder(POST, "/auth/v1/verify", 200, SESION_BUENA)
	_la_nube_dice('[{"partida": null, "logros": {}}]')
	_la_nube_acepta()
	await _traductor.iniciar_sesion(CORREO, "12345678")
	assert_int(_partida_subida()).is_equal(3)
	assert_int(_jornada_local()).is_equal(3)


func test_solo_la_nube_tiene_partida_baja_al_dispositivo() -> void:  # AC-CLD-008
	_transporte.responder(POST, "/auth/v1/verify", 200, SESION_BUENA)
	_la_nube_dice(_fila_con_partida(4))
	await _traductor.iniciar_sesion(CORREO, "12345678")
	assert_bool(_guardado.hay_guardado()).is_true()
	assert_int(_jornada_local()).is_equal(4)
	assert_int(_transporte.cantidad(POST, TABLA)).is_equal(0)


func test_con_partida_en_los_dos_lados_pregunta_una_vez_y_no_pisa_nada() -> void:  # AC-CLD-009
	_guardar_local(2)
	_transporte.responder(POST, "/auth/v1/verify", 200, SESION_BUENA)
	_la_nube_dice(_fila_con_partida(5))
	await _traductor.iniciar_sesion(CORREO, "12345678")
	assert_array(_conflictos).is_equal([Vector2i(2, 5)])
	assert_int(_jornada_local()).is_equal(2)
	assert_int(_transporte.cantidad(POST, TABLA)).is_equal(0)
	assert_int(_sincronizados).is_equal(0)


func test_elegir_la_local_la_deja_en_los_dos_lados() -> void:  # AC-CLD-009
	_guardar_local(2)
	_iniciar_la_sesion()
	_la_nube_dice(_fila_con_partida(5))
	_la_nube_acepta()
	await _traductor.resolver_el_conflicto(true)
	assert_int(_jornada_local()).is_equal(2)
	assert_int(_partida_subida()).is_equal(2)


func test_elegir_la_de_la_nube_la_deja_en_los_dos_lados() -> void:  # AC-CLD-009
	_guardar_local(2)
	_iniciar_la_sesion()
	_la_nube_dice(_fila_con_partida(5))
	await _traductor.resolver_el_conflicto(false)
	assert_int(_jornada_local()).is_equal(5)
	assert_int(_transporte.cantidad(POST, TABLA)).is_equal(0)


func test_la_pregunta_sin_respuesta_vuelve_al_recargar_y_no_pisa_nada() -> void:  # AC-CLD-010
	_guardar_local(2)
	_transporte.responder(POST, "/auth/v1/verify", 200, SESION_BUENA)
	_la_nube_dice(_fila_con_partida(5))
	await _traductor.iniciar_sesion(CORREO, "12345678")
	var recargado := _armar(true)
	await recargado.al_abrir_el_juego()
	assert_array(_conflictos).is_equal([Vector2i(2, 5), Vector2i(2, 5)])
	assert_int(_jornada_local()).is_equal(2)
	assert_int(_transporte.cantidad(POST, TABLA)).is_equal(0)


func test_los_logros_de_los_dos_lados_quedan_unidos_en_los_dos() -> void:  # AC-CLD-011
	var del_dispositivo := Logros.new()
	del_dispositivo.desbloquear(Logros.Logro.REBELDE)
	del_dispositivo.descubrir_pista("P1")
	del_dispositivo.alcanzar_final(Partida.Final.DESPEDIDO)
	_logros.escribir(del_dispositivo)
	var de_la_nube := Logros.new()
	de_la_nube.desbloquear(Logros.Logro.A_LA_BASURA)
	de_la_nube.descubrir_pista("P2")
	de_la_nube.alcanzar_final(Partida.Final.LOCURA_PARANOICA)
	_transporte.responder(POST, "/auth/v1/verify", 200, SESION_BUENA)
	_la_nube_dice(JSON.stringify([{"partida": null, "logros": de_la_nube.datos()}]))
	_la_nube_acepta()
	await _traductor.iniciar_sesion(CORREO, "12345678")
	var locales := _logros.cargar()
	assert_int(locales.cantidad()).is_equal(6)
	assert_bool(locales.desbloqueado(Logros.Logro.A_LA_BASURA)).is_true()
	assert_bool(locales.pista_descubierta("P2")).is_true()
	assert_bool(locales.final_alcanzado(Partida.Final.LOCURA_PARANOICA)).is_true()
	var subidos := Logros.desde(_transporte.cuerpo_de(POST, TABLA)["logros"])
	assert_int(subidos.cantidad()).is_equal(6)
	assert_bool(subidos.desbloqueado(Logros.Logro.REBELDE)).is_true()
	assert_bool(subidos.pista_descubierta("P1")).is_true()


func test_sin_partida_en_ningun_lado_los_logros_se_unen_igual() -> void:  # AC-CLD-012
	var del_dispositivo := Logros.new()
	del_dispositivo.desbloquear(Logros.Logro.REBELDE)
	_logros.escribir(del_dispositivo)
	_transporte.responder(POST, "/auth/v1/verify", 200, SESION_BUENA)
	_la_nube_dice("[]")
	_la_nube_acepta()
	await _traductor.iniciar_sesion(CORREO, "12345678")
	assert_bool(_guardado.hay_guardado()).is_false()
	assert_int(_transporte.cantidad(POST, TABLA)).is_equal(1)
	var cuerpo: Dictionary = _transporte.cuerpo_de(POST, TABLA)
	assert_bool(cuerpo.has("partida")).is_false()
	assert_bool(Logros.desde(cuerpo["logros"]).desbloqueado(Logros.Logro.REBELDE)).is_true()


func test_una_nube_muda_al_iniciar_sesion_no_cambia_nada_y_se_repite() -> void:  # AC-CLD-031
	_guardar_local(3)
	_transporte.responder(POST, "/auth/v1/verify", 200, SESION_BUENA)
	_transporte.responder(GET, TABLA, 500, "{}")
	await _traductor.iniciar_sesion(CORREO, "12345678")
	assert_int(_fallos).is_equal(1)
	assert_int(_jornada_local()).is_equal(3)
	assert_int(_transporte.cantidad(POST, TABLA)).is_equal(0)
	var sano := _armar(true)
	var nube_sana: TransporteDePrueba = auto_free(TransporteDePrueba.new())
	sano._transporte = nube_sana
	nube_sana.responder(GET, TABLA, 200, _fila_con_partida(5))
	await sano.al_abrir_el_juego()
	assert_array(_conflictos).is_equal([Vector2i(3, 5)])
	assert_int(_jornada_local()).is_equal(3)
