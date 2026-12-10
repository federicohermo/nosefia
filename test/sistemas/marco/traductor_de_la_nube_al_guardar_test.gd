## Qué sube, qué baja y qué deja pendiente el traductor mientras se juega y al abrir el juego.
extends "res://test/suite_de_la_nube.gd"


func test_el_cierre_de_la_jornada_sube_la_partida_recien_guardada() -> void:  # AC-CLD-013
	_iniciar_la_sesion()
	_la_nube_acepta()
	var partida := PartidaSerializada.sanear(
		{PartidaSerializada.clave(PartidaSerializada.Campo.JORNADA): 3}
	)
	_traductor.subir_la_partida(partida)
	assert_int(_transporte.cantidad(POST, TABLA)).is_equal(1)
	assert_int(_partida_subida()).is_equal(3)
	assert_str(_transporte.cuerpo_de(POST, TABLA)["jugador_id"]).is_equal(JUGADOR)
	assert_bool(_pendiente()).is_false()


func test_un_logro_pista_o_final_nuevo_sube_una_vez_cada_uno() -> void:  # AC-CLD-014
	_iniciar_la_sesion()
	_la_nube_dice("[]")
	_la_nube_acepta()
	var logros := Logros.new()
	logros.desbloquear(Logros.Logro.REBELDE)
	_traductor.subir_los_logros(logros)
	logros.descubrir_pista("P1")
	_traductor.subir_los_logros(logros)
	logros.alcanzar_final(Partida.Final.DESPEDIDO)
	_traductor.subir_los_logros(logros)
	assert_int(_transporte.cantidad(POST, TABLA)).is_equal(3)
	var ultimos := Logros.desde(_transporte.cuerpo_de(POST, TABLA, 2)["logros"])
	assert_int(ultimos.cantidad()).is_equal(3)
	_transporte.olvidar_las_respuestas()
	_la_nube_dice(JSON.stringify([{"partida": null, "logros": logros.datos()}]))
	_la_nube_acepta()
	_traductor.subir_los_logros(logros)
	assert_int(_transporte.cantidad(POST, TABLA)).is_equal(3)
	assert_bool(_traductor.hay_pendiente()).is_false()


func test_dos_subidas_seguidas_de_la_misma_partida_dejan_la_nube_igual() -> void:  # AC-CLD-015
	_iniciar_la_sesion()
	_la_nube_acepta()
	var partida := PartidaSerializada.sanear(
		{PartidaSerializada.clave(PartidaSerializada.Campo.JORNADA): 3}
	)
	_traductor.subir_la_partida(partida)
	_traductor.subir_la_partida(partida)
	var primera: Dictionary = _transporte.cuerpo_de(POST, TABLA, 0)
	var segunda: Dictionary = _transporte.cuerpo_de(POST, TABLA, 1)
	assert_str(segunda["partida"]).is_equal(primera["partida"])
	assert_str(segunda["jugador_id"]).is_equal(primera["jugador_id"])
	# Una fila por jugador: la subida es un upsert, y la segunda no agrega otra fila.
	for pedido: Dictionary in _transporte.pedidos:
		assert_str(pedido["url"]).contains("on_conflict=jugador_id")


func test_borrar_la_partida_borra_la_de_la_nube_y_no_toca_los_logros() -> void:  # AC-CLD-016
	_iniciar_la_sesion()
	_la_nube_acepta()
	_traductor.borrar_la_partida()
	assert_int(_transporte.cantidad(POST, TABLA)).is_equal(1)
	var cuerpo: Dictionary = _transporte.cuerpo_de(POST, TABLA)
	assert_bool(cuerpo.has("partida")).is_true()
	assert_object(cuerpo["partida"]).is_null()
	assert_bool(cuerpo.has("logros")).is_false()


func test_al_abrir_con_cambios_pendientes_sube_la_del_dispositivo_y_no_baja() -> void:  # AC-CLD-023
	_guardar_local(3)
	_iniciar_la_sesion()
	var datos := _sesion.cargar()
	datos[ArchivoDeSesion.CLAVE_DEL_PENDIENTE] = true
	_sesion.escribir(datos)
	_la_nube_dice(_fila_con_partida(5))
	_la_nube_acepta()
	await _traductor.al_abrir_el_juego()
	assert_int(_partida_subida()).is_equal(3)
	assert_int(_jornada_local()).is_equal(3)
	assert_bool(_pendiente()).is_false()


func test_al_abrir_sin_pendientes_baja_la_partida_de_la_nube() -> void:  # AC-CLD-017
	_guardar_local(3)
	_iniciar_la_sesion()
	_la_nube_dice(_fila_con_partida(5))
	await _traductor.al_abrir_el_juego()
	assert_int(_jornada_local()).is_equal(5)
	assert_int(_transporte.cantidad(POST, TABLA)).is_equal(0)
	assert_int(_sincronizados).is_equal(1)


func test_al_abrir_con_partida_terminada_en_otro_equipo_se_borra_la_local() -> void:  # AC-CLD-018
	_guardar_local(3)
	_iniciar_la_sesion()
	_la_nube_dice('[{"partida": null, "logros": {}}]')
	await _traductor.al_abrir_el_juego()
	assert_bool(_guardado.hay_guardado()).is_false()
	assert_int(_transporte.cantidad(POST, TABLA)).is_equal(0)


func test_al_abrir_con_pendientes_y_sin_partida_local_borra_la_de_la_nube() -> void:  # AC-CLD-017
	_iniciar_la_sesion()
	var datos := _sesion.cargar()
	datos[ArchivoDeSesion.CLAVE_DEL_PENDIENTE] = true
	_sesion.escribir(datos)
	_la_nube_dice(_fila_con_partida(5))
	_la_nube_acepta()
	await _traductor.al_abrir_el_juego()
	assert_bool(_guardado.hay_guardado()).is_false()
	assert_object(_transporte.cuerpo_de(POST, TABLA)["partida"]).is_null()


func test_una_partida_de_una_version_mas_nueva_no_se_carga_ni_se_borra() -> void:  # AC-CLD-019
	_guardar_local(3)
	_iniciar_la_sesion()
	var futura := PartidaSerializada.sanear({})
	futura[PartidaSerializada.CLAVE_DE_VERSION] = PartidaSerializada.VERSION + 1
	_la_nube_dice(JSON.stringify([{"partida": var_to_str(futura), "logros": {}}]))
	await _traductor.al_abrir_el_juego()
	assert_int(_jornada_local()).is_equal(3)
	assert_int(_transporte.cantidad(POST, TABLA)).is_equal(0)


func test_una_partida_ilegible_en_la_nube_es_una_bajada_fallida() -> void:  # AC-CLD-019
	_guardar_local(3)
	_iniciar_la_sesion()
	_la_nube_dice('[{"partida": "esto no es una partida {{{", "logros": {}}]')
	await _traductor.al_abrir_el_juego()
	assert_int(_fallos).is_equal(1)
	assert_int(_jornada_local()).is_equal(3)


func test_una_partida_ilegible_en_la_nube_sin_partida_local_no_inventa_una() -> void:  # AC-CLD-019
	_iniciar_la_sesion()
	_la_nube_dice('[{"partida": "[1, 2", "logros": {}}]')
	await _traductor.al_abrir_el_juego()
	assert_int(_fallos).is_equal(1)
	assert_bool(_guardado.hay_guardado()).is_false()


func test_una_subida_que_falla_deja_pendiente_y_avisa_sin_interrumpir() -> void:  # AC-CLD-020
	_iniciar_la_sesion()
	_transporte.responder(POST, TABLA, 500, "{}")
	_traductor.subir_la_partida({})
	assert_int(_fallos).is_equal(1)
	assert_bool(_pendiente()).is_true()
	assert_int(_sincronizados).is_equal(0)


func test_un_tiempo_agotado_y_una_respuesta_ilegible_dan_el_mismo_resultado() -> void:  # AC-CLD-020
	_iniciar_la_sesion()
	# Sin una respuesta cargada, el doble contesta que no llegó: es un tiempo agotado.
	_traductor.subir_la_partida({})
	assert_int(_fallos).is_equal(1)
	assert_bool(_pendiente()).is_true()
	_guardar_local(3)
	_la_nube_dice("esto no es json {")
	await _traductor.al_abrir_el_juego()
	assert_int(_fallos).is_equal(2)
	assert_int(_jornada_local()).is_equal(3)


func test_un_borrado_que_falla_deja_pendiente() -> void:  # AC-CLD-021
	_iniciar_la_sesion()
	_transporte.responder(POST, TABLA, 500, "{}")
	_traductor.borrar_la_partida()
	assert_int(_fallos).is_equal(1)
	assert_bool(_pendiente()).is_true()


func test_la_marca_de_pendiente_sobrevive_a_cerrar_la_pestana() -> void:  # AC-CLD-022
	_iniciar_la_sesion()
	# Sin nube que conteste, la subida no termina: es la pestaña que se cerró a mitad de camino.
	_traductor.subir_la_partida({})
	var otro_arranque := _armar(true)
	assert_bool(otro_arranque.hay_pendiente()).is_true()


func test_ningun_pedido_lleva_las_preferencias() -> void:  # AC-CLD-029
	_iniciar_la_sesion()
	_la_nube_dice("[]")
	_la_nube_acepta()
	_traductor.subir_la_partida(PartidaSerializada.sanear({}))
	_traductor.subir_los_logros(Logros.new())
	_traductor.borrar_la_partida()
	var permitidas := ["jugador_id", "actualizada", "partida", "logros"]
	for n: int in 3:
		for clave: String in _transporte.cuerpo_de(POST, TABLA, n):
			assert_array(permitidas).contains([clave])


func test_al_abrir_con_sesion_los_logros_tambien_se_unen() -> void:  # AC-CLD-011
	_iniciar_la_sesion()
	var del_dispositivo := Logros.new()
	del_dispositivo.desbloquear(Logros.Logro.REBELDE)
	_logros.escribir(del_dispositivo)
	var de_la_nube := Logros.new()
	de_la_nube.desbloquear(Logros.Logro.A_LA_BASURA)
	_la_nube_dice(JSON.stringify([{"partida": null, "logros": de_la_nube.datos()}]))
	_la_nube_acepta()
	await _traductor.al_abrir_el_juego()
	var locales := _logros.cargar()
	assert_bool(locales.desbloqueado(Logros.Logro.A_LA_BASURA)).is_true()
	assert_bool(locales.desbloqueado(Logros.Logro.REBELDE)).is_true()
	var subidos := Logros.desde(_transporte.cuerpo_de(POST, TABLA)["logros"])
	assert_bool(subidos.desbloqueado(Logros.Logro.REBELDE)).is_true()


func _fallar_y_despues_subir_un_logro(operacion: Callable) -> void:
	_transporte.responder(POST, TABLA, 500, "{}")
	operacion.call()
	_transporte.olvidar_las_respuestas()
	_la_nube_dice("[]")
	_la_nube_acepta()
	var logros := Logros.new()
	logros.desbloquear(Logros.Logro.REBELDE)
	_traductor.subir_los_logros(logros)
	_transporte.olvidar_las_respuestas()


func test_unos_logros_subidos_no_limpian_la_partida_que_falto_subir() -> void:  # AC-CLD-023
	_guardar_local(3)
	_iniciar_la_sesion()
	_fallar_y_despues_subir_un_logro(_traductor.subir_la_partida.bind({}))
	assert_bool(_traductor.hay_pendiente()).is_true()
	_la_nube_dice(_fila_con_partida(5))
	_la_nube_acepta()
	await _traductor.al_abrir_el_juego()
	assert_int(_jornada_local()).is_equal(3)
	assert_bool(_traductor.hay_pendiente()).is_false()


func test_unos_logros_subidos_no_resucitan_una_partida_borrada() -> void:  # AC-CLD-023
	_iniciar_la_sesion()
	_fallar_y_despues_subir_un_logro(_traductor.borrar_la_partida)
	_la_nube_dice(_fila_con_partida(5))
	_la_nube_acepta()
	await _traductor.al_abrir_el_juego()
	assert_bool(_guardado.hay_guardado()).is_false()


func test_un_logro_sin_subir_no_pisa_la_partida_de_la_nube() -> void:  # AC-CLD-017
	_guardar_local(3)
	_iniciar_la_sesion()
	_transporte.responder(POST, TABLA, 500, "{}")
	_traductor.subir_los_logros(Logros.new())
	var logros := Logros.new()
	logros.desbloquear(Logros.Logro.REBELDE)
	_la_nube_dice("[]")
	_traductor.subir_los_logros(logros)
	assert_bool(_traductor.hay_pendiente()).is_true()
	_transporte.olvidar_las_respuestas()
	_la_nube_dice(_fila_con_partida(5))
	_la_nube_acepta()
	await _traductor.al_abrir_el_juego()
	assert_int(_jornada_local()).is_equal(5)
