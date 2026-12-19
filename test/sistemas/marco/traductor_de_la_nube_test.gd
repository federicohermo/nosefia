## El traductor de la nube con la sesión en la pestaña: recargar la conserva, cerrar la pestaña la
## pierde con sus marcas, e iniciar sesión con la misma partida en los dos lados no pregunta.
##
## Recargar la página es armar otro traductor sobre la misma pestaña. Cerrarla es armarlo sobre
## una pestaña nueva, con el mismo disco. Ningún caso toca la red.
extends GdUnitTestSuite

const GET := HTTPClient.METHOD_GET
const POST := HTTPClient.METHOD_POST
const TABLA := ConfiguracionDeLaNube.TABLA
const VERIFICAR := "/auth/v1/verify"
const RENOVAR := "/auth/v1/token"
const CORREO := "jugador@correo.com"
const CODIGO := "12345678"
const SESION_BUENA := (
	'{"access_token": "acceso-nuevo", "refresh_token": "renovacion-nueva", "expires_in": 3600,'
	+ ' "user": {"id": "jugador-1", "email": "jugador@correo.com"}}'
)

var _carpeta: String = ""
var _pestana: ArchivoDeSesion.AlmacenDeLaPestana
var _transporte: TransporteFalso
var _guardado: Guardado
var _logros: ArchivoDeLogros
var _preferencias: ArchivoDePreferencias
var _traductor: TraductorDeLaNube
var _fallos: int = 0
var _sincronizados: int = 0
var _rechazos: int = 0
var _iniciadas: int = 0
var _cerradas: int = 0
var _conflictos: Array[Vector2i] = []


## Una nube de mentira: contesta lo que el caso le cargó y anota cada pedido. Sin una respuesta
## cargada, el pedido no llegó, como un tiempo agotado.
class TransporteFalso:
	extends TransporteDeLaNube

	var pedidos: Array[Dictionary] = []
	var _respuestas: Array[Dictionary] = []

	## La primera respuesta cargada cuyo método y cuyo fragmento de url coinciden es la que sale.
	func responder(
		metodo: HTTPClient.Method, fragmento: String, codigo: int, cuerpo: String = ""
	) -> void:
		(
			_respuestas
			. append(
				{
					"metodo": metodo,
					"fragmento": fragmento,
					"respuesta": RespuestaDeLaNube.con(codigo, cuerpo),
				}
			)
		)

	func pedir(
		metodo: HTTPClient.Method, url: String, _cabeceras: PackedStringArray, cuerpo: String = ""
	) -> RespuestaDeLaNube:
		pedidos.append({"metodo": metodo, "url": url, "cuerpo": cuerpo})
		for cargada: Dictionary in _respuestas:
			if cargada["metodo"] == metodo and url.contains(cargada["fragmento"]):
				return cargada["respuesta"]
		return RespuestaDeLaNube.fallida()

	## Los cuerpos de los pedidos que coinciden, ya leídos y en orden. Un pedido sin cuerpo da `{}`.
	func cuerpos(metodo: HTTPClient.Method, fragmento: String) -> Array[Dictionary]:
		var leidos: Array[Dictionary] = []
		for pedido: Dictionary in pedidos:
			if pedido["metodo"] == metodo and (pedido["url"] as String).contains(fragmento):
				# `parse_string` imprime un error del motor con un cuerpo vacío; `parse` lo calla.
				var lector := JSON.new()
				var legible := lector.parse(pedido["cuerpo"]) == OK and lector.data is Dictionary
				leidos.append(lector.data if legible else {})
		return leidos


## Una pestaña cuyo almacenamiento el navegador no deja usar.
class PestanaBloqueada:
	extends ArchivoDeSesion.AlmacenDeLaPestana

	func leer() -> String:
		return ""

	func escribir(_texto: String) -> bool:
		return false


func before_test() -> void:
	_fallos = 0
	_sincronizados = 0
	_rechazos = 0
	_iniciadas = 0
	_cerradas = 0
	_conflictos = []
	_carpeta = create_temp_dir("nube")
	# La carpeta temporal dura toda la suite: lo que dejó el caso anterior no puede decidir éste.
	for archivo: String in DirAccess.get_files_at(_carpeta):
		DirAccess.remove_absolute(_carpeta.path_join(archivo))
	_guardado = Guardado.new()
	_guardado.ruta = _carpeta.path_join("partida.guardado")
	_logros = ArchivoDeLogros.new()
	_logros.ruta = _carpeta.path_join("logros.datos")
	_preferencias = ArchivoDePreferencias.new()
	_preferencias.ruta = _carpeta.path_join("preferencias.datos")
	_preferencias.escribir(Preferencias.new())
	_pestana = ArchivoDeSesion.AlmacenDeLaPestana.new()
	_transporte = auto_free(TransporteFalso.new())
	_traductor = _armar(_pestana)


## El juego que abre sobre una pestaña: la misma al recargar, una nueva al volver a entrar.
func _armar(
	pestana: ArchivoDeSesion.AlmacenDeLaPestana,
	activa: bool = true,
	transporte: TransporteFalso = _transporte
) -> TraductorDeLaNube:
	var traductor: TraductorDeLaNube = auto_free(TraductorDeLaNube.new())
	traductor.preparar(transporte, _sesion(pestana), _guardado, _logros, activa)
	traductor.sincronizacion_fallida.connect(func() -> void: _fallos += 1)
	traductor.sincronizado.connect(func() -> void: _sincronizados += 1)
	traductor.sesion_cerrada.connect(func() -> void: _cerradas += 1)
	traductor.sesion_rechazada.connect(func() -> void: _rechazos += 1)
	traductor.sesion_iniciada.connect(func(_email: String) -> void: _iniciadas += 1)
	traductor.conflicto_planteado.connect(
		func(local: int, nube: int) -> void: _conflictos.append(Vector2i(local, nube))
	)
	return traductor


func _sesion(pestana: ArchivoDeSesion.AlmacenDeLaPestana) -> ArchivoDeSesion:
	var sesion := ArchivoDeSesion.new(pestana)
	sesion.ruta = _carpeta.path_join("sesion.datos")
	return sesion


func _cerrar_la_pestana() -> ArchivoDeSesion.AlmacenDeLaPestana:
	_pestana = ArchivoDeSesion.AlmacenDeLaPestana.new()
	return _pestana


func _iniciar_la_sesion(vencida: bool = false) -> void:
	var datos := ArchivoDeSesion.sanear({})
	datos[ArchivoDeSesion.CLAVE_DEL_EMAIL] = CORREO
	datos[ArchivoDeSesion.CLAVE_DEL_JUGADOR] = "jugador-1"
	datos[ArchivoDeSesion.CLAVE_DEL_ACCESO] = "acceso"
	datos[ArchivoDeSesion.CLAVE_DE_LA_RENOVACION] = "renovacion"
	if not vencida:
		datos[ArchivoDeSesion.CLAVE_DEL_VENCIMIENTO] = (
			int(Time.get_unix_time_from_system()) + 100000
		)
	_sesion(_pestana).escribir(datos)


func _partida(jornada: int, medios: int = 0) -> Dictionary:
	return (
		PartidaSerializada
		. sanear(
			{
				PartidaSerializada.clave(PartidaSerializada.Campo.JORNADA): jornada,
				PartidaSerializada.clave(PartidaSerializada.Campo.MEDIOS): medios,
				PartidaSerializada.clave(PartidaSerializada.Campo.EXPEDIENTE): ["pista-1"],
				PartidaSerializada.clave(PartidaSerializada.Campo.ELECCIONES):
				{"2": {"camino": "a"}},
			}
		)
	)


## La fila de la nube, escrita en otro momento que la partida local.
func _fila(partida: Dictionary, logros: Dictionary = {}) -> String:
	return JSON.stringify(
		[{"partida": var_to_str(partida), "logros": logros, "actualizada": "2026-01-01T00:00:00Z"}]
	)


func _la_nube_dice(cuerpo: String) -> void:
	_transporte.responder(GET, TABLA, 200, cuerpo)


func _la_nube_acepta() -> void:
	_transporte.responder(POST, TABLA, 201)


func _el_codigo_es_bueno() -> void:
	_transporte.responder(POST, VERIFICAR, 200, SESION_BUENA)


func _jornada_local() -> int:
	return _guardado.cargar().get(PartidaSerializada.clave(PartidaSerializada.Campo.JORNADA), 0)


## Las partidas que llegaron a la nube, en orden. Una subida de logros no lleva partida.
func _partidas_subidas() -> Array[Dictionary]:
	var subidas: Array[Dictionary] = []
	for cuerpo: Dictionary in _transporte.cuerpos(POST, TABLA):
		if cuerpo.get("partida") is String:
			subidas.append(str_to_var(cuerpo["partida"]))
	return subidas


func _logros_con(logro: Logros.Logro) -> Logros:
	var logros := Logros.new()
	logros.desbloquear(logro)
	return logros


func _sin_resolver() -> bool:
	return _sesion(_pestana).cargar()[ArchivoDeSesion.CLAVE_DE_LO_SIN_RESOLVER]


func test_recargar_la_pagina_conserva_la_sesion() -> void:  # AC-CLD-005
	_el_codigo_es_bueno()
	_la_nube_dice("[]")
	_la_nube_acepta()
	await _traductor.iniciar_sesion(CORREO, CODIGO)
	assert_int(_iniciadas).is_equal(1)
	var recargado := _armar(_pestana)
	assert_bool(recargado.hay_sesion()).is_true()
	assert_str(recargado.email()).is_equal(CORREO)


func test_cerrar_la_pestana_deja_sin_sesion_y_lo_local_igual() -> void:  # AC-CLD-005
	_guardado.escribir(_partida(3))
	_logros.escribir(_logros_con(Logros.Logro.REBELDE))
	var preferencias := FileAccess.get_file_as_string(_preferencias.ruta)
	_el_codigo_es_bueno()
	_la_nube_dice("[]")
	_la_nube_acepta()
	await _traductor.iniciar_sesion(CORREO, CODIGO)
	assert_bool(_traductor.hay_sesion()).is_true()
	var pedidos := _transporte.pedidos.size()
	var otra_visita := _armar(_cerrar_la_pestana())
	await otra_visita.al_abrir_el_juego()
	assert_bool(otra_visita.hay_sesion()).is_false()
	assert_str(otra_visita.email()).is_empty()
	assert_int(_transporte.pedidos.size()).is_equal(pedidos)
	assert_dict(_guardado.cargar()).is_equal(_partida(3))
	assert_bool(_logros.cargar().desbloqueado(Logros.Logro.REBELDE)).is_true()
	assert_str(FileAccess.get_file_as_string(_preferencias.ruta)).is_equal(preferencias)


func test_una_renovacion_que_sale_bien_sigue_la_sesion() -> void:  # AC-CLD-005
	_iniciar_la_sesion(true)
	_transporte.responder(POST, RENOVAR, 200, SESION_BUENA)
	_la_nube_dice("[]")
	await _traductor.al_abrir_el_juego()
	assert_bool(_traductor.hay_sesion()).is_true()
	assert_int(_sincronizados).is_equal(1)
	var recargado := _sesion(_pestana).cargar()
	assert_str(recargado[ArchivoDeSesion.CLAVE_DEL_ACCESO]).is_equal("acceso-nuevo")


func test_una_renovacion_rechazada_deja_sin_sesion_y_lo_local_igual() -> void:  # AC-CLD-005
	_guardado.escribir(_partida(3))
	_logros.escribir(_logros_con(Logros.Logro.REBELDE))
	_iniciar_la_sesion(true)
	_transporte.responder(POST, RENOVAR, 401, '{"error_code": "refresh_token_not_found"}')
	await _traductor.al_abrir_el_juego()
	assert_bool(_traductor.hay_sesion()).is_false()
	assert_int(_cerradas).is_equal(1)
	assert_int(_transporte.cuerpos(GET, TABLA).size()).is_equal(0)
	assert_int(_transporte.cuerpos(POST, TABLA).size()).is_equal(0)
	assert_dict(_guardado.cargar()).is_equal(_partida(3))
	assert_bool(_logros.cargar().desbloqueado(Logros.Logro.REBELDE)).is_true()


func test_una_renovacion_que_no_llega_sigue_la_sesion_y_cuenta_como_falla() -> void:  # AC-CLD-005
	_iniciar_la_sesion(true)
	await _traductor.al_abrir_el_juego()
	assert_bool(_traductor.hay_sesion()).is_true()
	assert_int(_fallos).is_equal(1)
	_transporte.responder(POST, RENOVAR, 500, "{}")
	await _traductor.al_abrir_el_juego()
	assert_bool(_traductor.hay_sesion()).is_true()
	assert_int(_fallos).is_equal(2)
	assert_int(_cerradas).is_equal(0)


func test_una_pestana_bloqueada_rechaza_la_sesion_sin_tocar_lo_local() -> void:  # AC-CLD-005
	_guardado.escribir(_partida(3))
	_logros.escribir(_logros_con(Logros.Logro.REBELDE))
	var bloqueada := _armar(PestanaBloqueada.new())
	_el_codigo_es_bueno()
	_la_nube_dice("[]")
	_la_nube_acepta()
	await bloqueada.iniciar_sesion(CORREO, CODIGO)
	assert_int(_rechazos).is_equal(1)
	assert_int(_iniciadas).is_equal(0)
	assert_bool(bloqueada.hay_sesion()).is_false()
	assert_int(_transporte.cuerpos(GET, TABLA).size()).is_equal(0)
	assert_int(_transporte.cuerpos(POST, TABLA).size()).is_equal(0)
	assert_dict(_guardado.cargar()).is_equal(_partida(3))
	assert_int(_logros.cargar().cantidad()).is_equal(1)


func test_la_misma_partida_no_pregunta_y_une_los_logros() -> void:  # AC-CLD-009, AC-CLD-011
	_guardado.escribir(_partida(3, 2))
	_logros.escribir(_logros_con(Logros.Logro.REBELDE))
	var de_la_nube := _logros_con(Logros.Logro.A_LA_BASURA)
	_el_codigo_es_bueno()
	_la_nube_dice(_fila(_partida(3, 2), de_la_nube.datos()))
	_la_nube_acepta()
	await _traductor.iniciar_sesion(CORREO, CODIGO)
	assert_array(_conflictos).is_empty()
	assert_int(_traductor.ultima_accion).is_equal(SincronizacionDeLaNube.Accion.NADA)
	assert_int(_sincronizados).is_equal(1)
	assert_bool(_sin_resolver()).is_false()
	assert_array(_partidas_subidas()).is_empty()
	assert_dict(_guardado.cargar()).is_equal(_partida(3, 2))
	assert_bool(_logros.cargar().desbloqueado(Logros.Logro.A_LA_BASURA)).is_true()
	var subidos := Logros.desde(_transporte.cuerpos(POST, TABLA)[0]["logros"])
	assert_bool(subidos.desbloqueado(Logros.Logro.REBELDE)).is_true()
	assert_bool(subidos.desbloqueado(Logros.Logro.A_LA_BASURA)).is_true()


func test_partidas_distintas_en_la_misma_jornada_preguntan_una_vez() -> void:  # AC-CLD-009
	_guardado.escribir(_partida(3, 2))
	_el_codigo_es_bueno()
	_la_nube_dice(_fila(_partida(3, 5)))
	await _traductor.iniciar_sesion(CORREO, CODIGO)
	assert_array(_conflictos).is_equal([Vector2i(3, 3)])
	assert_dict(_guardado.cargar()).is_equal(_partida(3, 2))
	assert_array(_partidas_subidas()).is_empty()
	assert_int(_sincronizados).is_equal(0)


func test_partidas_de_jornadas_distintas_preguntan_una_vez() -> void:  # AC-CLD-009
	_guardado.escribir(_partida(2))
	_el_codigo_es_bueno()
	_la_nube_dice(_fila(_partida(5)))
	await _traductor.iniciar_sesion(CORREO, CODIGO)
	assert_array(_conflictos).is_equal([Vector2i(2, 5)])
	assert_int(_jornada_local()).is_equal(2)
	assert_array(_partidas_subidas()).is_empty()
	assert_int(_sincronizados).is_equal(0)


func test_la_pregunta_vuelve_al_recargar_y_se_pierde_al_cerrar_la_pestana() -> void:  # AC-CLD-010
	_guardado.escribir(_partida(2))
	_el_codigo_es_bueno()
	_la_nube_dice(_fila(_partida(5)))
	await _traductor.iniciar_sesion(CORREO, CODIGO)
	await _armar(_pestana).al_abrir_el_juego()
	assert_array(_conflictos).is_equal([Vector2i(2, 5), Vector2i(2, 5)])
	var otra_visita := _armar(_cerrar_la_pestana())
	await otra_visita.al_abrir_el_juego()
	assert_bool(otra_visita.hay_sesion()).is_false()
	assert_array(_conflictos).is_equal([Vector2i(2, 5), Vector2i(2, 5)])
	await otra_visita.iniciar_sesion(CORREO, CODIGO)
	assert_array(_conflictos).is_equal([Vector2i(2, 5), Vector2i(2, 5), Vector2i(2, 5)])
	assert_int(_jornada_local()).is_equal(2)
	assert_array(_partidas_subidas()).is_empty()


func test_el_pendiente_sobrevive_a_recargar_y_sube_lo_local() -> void:  # AC-CLD-022
	_iniciar_la_sesion()
	_guardado.escribir(_partida(3))
	_traductor.subir_la_partida(_guardado.cargar())
	assert_int(_fallos).is_equal(1)
	var intentos := _partidas_subidas().size()
	_la_nube_dice(_fila(_partida(2)))
	_la_nube_acepta()
	var recargado := _armar(_pestana)
	assert_bool(recargado.hay_pendiente()).is_true()
	await recargado.al_abrir_el_juego()
	var subidas := _partidas_subidas()
	assert_int(subidas.size()).is_equal(intentos + 1)
	assert_dict(subidas.back()).is_equal(_partida(3))
	assert_bool(recargado.hay_pendiente()).is_false()
	assert_int(_jornada_local()).is_equal(3)


func test_el_pendiente_se_pierde_al_cerrar_la_pestana_y_lo_local_queda() -> void:  # AC-CLD-022
	_iniciar_la_sesion()
	_guardado.escribir(_partida(3))
	_traductor.subir_la_partida(_guardado.cargar())
	assert_bool(_traductor.hay_pendiente()).is_true()
	var otra_visita := _armar(_cerrar_la_pestana())
	assert_bool(otra_visita.hay_pendiente()).is_false()
	assert_bool(otra_visita.hay_sesion()).is_false()
	assert_int(_jornada_local()).is_equal(3)
	_el_codigo_es_bueno()
	_la_nube_dice(_fila(_partida(2)))
	await otra_visita.iniciar_sesion(CORREO, CODIGO)
	assert_array(_conflictos).is_equal([Vector2i(3, 2)])
	assert_int(_jornada_local()).is_equal(3)


func test_una_nube_muda_al_iniciar_sesion_se_repite_al_recargar() -> void:  # AC-CLD-031
	_guardado.escribir(_partida(3))
	_el_codigo_es_bueno()
	_transporte.responder(GET, TABLA, 500, "{}")
	await _traductor.iniciar_sesion(CORREO, CODIGO)
	assert_int(_fallos).is_equal(1)
	assert_int(_jornada_local()).is_equal(3)
	assert_array(_partidas_subidas()).is_empty()
	assert_bool(_sin_resolver()).is_true()
	var nube_sana: TransporteFalso = auto_free(TransporteFalso.new())
	nube_sana.responder(GET, TABLA, 200, _fila(_partida(5)))
	await _armar(_pestana, true, nube_sana).al_abrir_el_juego()
	assert_array(_conflictos).is_equal([Vector2i(3, 5)])
	assert_int(_jornada_local()).is_equal(3)


func test_una_nube_muda_al_iniciar_sesion_se_olvida_al_cerrar_la_pestana() -> void:  # AC-CLD-031
	_guardado.escribir(_partida(3))
	_el_codigo_es_bueno()
	_transporte.responder(GET, TABLA, 500, "{}")
	await _traductor.iniciar_sesion(CORREO, CODIGO)
	assert_bool(_sin_resolver()).is_true()
	var nube_sana: TransporteFalso = auto_free(TransporteFalso.new())
	nube_sana.responder(GET, TABLA, 200, _fila(_partida(5)))
	await _armar(_cerrar_la_pestana(), true, nube_sana).al_abrir_el_juego()
	assert_array(nube_sana.pedidos).is_empty()
	assert_array(_conflictos).is_empty()
	assert_int(_jornada_local()).is_equal(3)


func test_el_arranque_de_prueba_no_pide_nada_aunque_haya_sesion() -> void:  # AC-CLD-028
	_iniciar_la_sesion()
	_guardado.escribir(_partida(3))
	var prueba := _armar(_pestana, false)
	await prueba.al_abrir_el_juego()
	prueba.subir_la_partida(_guardado.cargar())
	prueba.subir_los_logros(_logros_con(Logros.Logro.REBELDE))
	prueba.borrar_la_partida()
	assert_array(_transporte.pedidos).is_empty()
	assert_bool(prueba.hay_sesion()).is_false()
	assert_int(_jornada_local()).is_equal(3)
