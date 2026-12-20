## El aviso de sincronización en el menú de inicio: texto, puntos que laten, botones y cierres.
extends GdUnitTestSuite

const RUTA_DEL_MENU := "res://src/escenas/menu_de_inicio.tscn"
const TEXTO_SINCRONIZANDO := "SINCRONIZANDO CON LA NUBE"
const TEXTO_PENDIENTES := "HAY CAMBIOS SIN SUBIR A LA NUBE"

var _carpeta: String = ""
var _pestana: ArchivoDeSesion.AlmacenDeLaPestana
var _sesion: ArchivoDeSesion
var _guardado: Guardado
var _logros: ArchivoDeLogros
var _transporte: TransporteFalso


class TransporteFalso:
	extends TransporteDeLaNube

	var _respuestas: Array[Dictionary] = []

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
		metodo: HTTPClient.Method, url: String, _cabeceras: PackedStringArray, _cuerpo: String = ""
	) -> RespuestaDeLaNube:
		for cargada: Dictionary in _respuestas:
			if cargada["metodo"] == metodo and url.contains(cargada["fragmento"]):
				return cargada["respuesta"]
		return RespuestaDeLaNube.fallida()


func before_test() -> void:
	_carpeta = create_temp_dir("menu_sync")
	for archivo: String in DirAccess.get_files_at(_carpeta):
		DirAccess.remove_absolute(_carpeta.path_join(archivo))
	_pestana = ArchivoDeSesion.AlmacenDeLaPestana.new()
	_sesion = ArchivoDeSesion.new(_pestana)
	_guardado = Guardado.new()
	_guardado.ruta = _carpeta.path_join("partida.datos")
	_logros = ArchivoDeLogros.new()
	_logros.ruta = _carpeta.path_join("logros.datos")


func _abrir_el_menu(es_web: bool = true) -> Control:
	var menu: Control = auto_free(load(RUTA_DEL_MENU).instantiate())
	menu.set("_menu_de_la_web", es_web)
	add_child(menu)
	await get_tree().process_frame
	return menu


func _conectar_la_nube_falsa(menu: Control, pendiente: bool = false) -> TraductorDeLaNube:
	_transporte = TransporteFalso.new()
	menu.add_child(_transporte)
	(
		_sesion
		. escribir(
			(
				ArchivoDeSesion
				. sanear(
					{
						ArchivoDeSesion.CLAVE_DEL_EMAIL: "jugador@correo.com",
						ArchivoDeSesion.CLAVE_DEL_JUGADOR: "jugador-1",
						ArchivoDeSesion.CLAVE_DEL_ACCESO: "acceso-1",
						ArchivoDeSesion.CLAVE_DE_LA_RENOVACION: "renovacion-1",
						ArchivoDeSesion.CLAVE_DEL_VENCIMIENTO:
						int(Time.get_unix_time_from_system()) + 3600,
						ArchivoDeSesion.CLAVE_DEL_PENDIENTE: pendiente,
					}
				)
			)
		)
	)
	var nube: TraductorDeLaNube = menu.get("_nube")
	nube.preparar(_transporte, _sesion, _guardado, _logros, true)
	return nube


func _puntos_del_aviso(aviso: Label) -> Array[ColorRect]:
	var puntos: Array[ColorRect] = []
	for hijo: Node in aviso.get_children():
		if hijo is ColorRect:
			puntos.append(hijo)
	return puntos


func _botones_del_menu(menu: Control) -> Dictionary:
	return menu.get("_botones")


func test_sin_sesion_no_muestra_sincronizando_ni_los_puntos() -> void:
	var menu := await _abrir_el_menu(false)
	var aviso: Label = menu.get("_aviso")
	var puntos := _puntos_del_aviso(aviso)

	assert_bool(aviso.visible).is_false()
	assert_int(puntos.size()).is_equal(3)
	for punto: ColorRect in puntos:
		assert_bool(punto.visible).is_false()
		assert_int(punto.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


func test_mientras_sincroniza_muestra_texto_y_puntos_con_botones_correctos() -> void:
	var menu := await _abrir_el_menu(true)
	var nube := _conectar_la_nube_falsa(menu, true)
	var aviso: Label = menu.get("_aviso")
	var botones := _botones_del_menu(menu)
	var puntos := _puntos_del_aviso(aviso)

	nube.sesion_iniciada.emit("jugador@correo.com")

	assert_bool(aviso.visible).is_true()
	assert_str(aviso.text).is_equal(TEXTO_SINCRONIZANDO)
	assert_int(puntos.size()).is_equal(3)
	for punto: ColorRect in puntos:
		assert_bool(punto.visible).is_true()
		assert_int(punto.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)

	assert_bool(botones[MenuDeInicio.Opcion.CONTINUAR].disabled).is_true()
	assert_bool(botones[MenuDeInicio.Opcion.NUEVO_JUEGO].disabled).is_true()
	assert_bool(botones[MenuDeInicio.Opcion.LOGROS].disabled).is_false()
	assert_bool(botones[MenuDeInicio.Opcion.SESION].disabled).is_false()
	assert_str(botones[MenuDeInicio.Opcion.SESION].text).is_equal(
		MenuDeInicio.TEXTO_DE_CERRAR_SESION
	)
	assert_bool(botones[MenuDeInicio.Opcion.CONFIGURACIONES].disabled).is_false()


func test_al_sincronizar_oculta_el_aviso_y_los_puntos() -> void:
	var menu := await _abrir_el_menu(true)
	var nube := _conectar_la_nube_falsa(menu, true)
	var aviso: Label = menu.get("_aviso")
	var puntos := _puntos_del_aviso(aviso)

	nube.sesion_iniciada.emit("jugador@correo.com")
	assert_bool(aviso.visible).is_true()
	assert_str(aviso.text).is_equal(TEXTO_SINCRONIZANDO)

	# Sincronización exitosa limpia los pendientes de la sesión.
	var datos := _sesion.cargar()
	datos[ArchivoDeSesion.CLAVE_DEL_PENDIENTE] = false
	_sesion.escribir(datos)
	nube.sincronizado.emit()

	assert_bool(aviso.visible).is_false()
	for punto: ColorRect in puntos:
		assert_bool(punto.visible).is_false()


func test_si_falla_con_pendientes_muestra_aviso_sin_puntos_y_si_no_oculta() -> void:
	var menu := await _abrir_el_menu(true)
	var nube := _conectar_la_nube_falsa(menu, true)
	var aviso: Label = menu.get("_aviso")
	var puntos := _puntos_del_aviso(aviso)

	nube.sesion_iniciada.emit("jugador@correo.com")
	nube.sincronizacion_fallida.emit()

	assert_bool(aviso.visible).is_true()
	assert_str(aviso.text).is_equal(TEXTO_PENDIENTES)
	for punto: ColorRect in puntos:
		assert_bool(punto.visible).is_false()

	# Sin pendientes, el fallo deja el aviso oculto.
	var datos := _sesion.cargar()
	datos[ArchivoDeSesion.CLAVE_DEL_PENDIENTE] = false
	_sesion.escribir(datos)
	nube.sesion_iniciada.emit("jugador@correo.com")
	assert_str(aviso.text).is_equal(TEXTO_SINCRONIZANDO)
	nube.sincronizacion_fallida.emit()
	assert_bool(aviso.visible).is_false()
	for punto: ColorRect in puntos:
		assert_bool(punto.visible).is_false()


func test_cerrar_sesion_y_borrar_cuenta_mientras_sincroniza_apagan_y_habilitan() -> void:
	var menu := await _abrir_el_menu(true)
	var nube := _conectar_la_nube_falsa(menu, true)
	var aviso: Label = menu.get("_aviso")
	var botones := _botones_del_menu(menu)
	var puntos := _puntos_del_aviso(aviso)

	nube.sesion_iniciada.emit("jugador@correo.com")
	assert_bool(aviso.visible).is_true()
	assert_bool(botones[MenuDeInicio.Opcion.NUEVO_JUEGO].disabled).is_true()

	_sesion.borrar()
	nube.sesion_cerrada.emit()
	assert_bool(aviso.visible).is_false()
	for punto: ColorRect in puntos:
		assert_bool(punto.visible).is_false()
	assert_bool(botones[MenuDeInicio.Opcion.NUEVO_JUEGO].disabled).is_false()

	_conectar_la_nube_falsa(menu, true)
	nube.sesion_iniciada.emit("jugador@correo.com")
	assert_bool(aviso.visible).is_true()
	_sesion.borrar()
	nube.cuenta_borrada.emit()
	assert_bool(aviso.visible).is_false()
	for punto: ColorRect in puntos:
		assert_bool(punto.visible).is_false()
	assert_bool(botones[MenuDeInicio.Opcion.NUEVO_JUEGO].disabled).is_false()


func test_cerrar_pantalla_de_cuenta_mientras_sincroniza_deja_visible_el_aviso() -> void:
	var menu := await _abrir_el_menu(true)
	var nube := _conectar_la_nube_falsa(menu, false)
	var cuenta: PantallaDeCuenta = menu.get("_cuenta_pantalla")
	var marco: Control = menu.get("_marco")
	var aviso: Label = menu.get("_aviso")
	var puntos := _puntos_del_aviso(aviso)

	menu.call("_abrir_la_cuenta")
	assert_bool(marco.visible).is_false()
	nube.sesion_iniciada.emit("jugador@correo.com")
	cuenta.cerrar()

	assert_bool(marco.visible).is_true()
	assert_bool(aviso.visible).is_true()
	assert_str(aviso.text).is_equal(TEXTO_SINCRONIZANDO)
	for punto: ColorRect in puntos:
		assert_bool(punto.visible).is_true()


func test_conflicto_resuelto_deja_el_indicador_apagado_al_volver_al_menu() -> void:
	var menu := await _abrir_el_menu(true)
	var nube := _conectar_la_nube_falsa(menu, false)
	var cuenta: PantallaDeCuenta = menu.get("_cuenta_pantalla")
	var marco: Control = menu.get("_marco")
	var aviso: Label = menu.get("_aviso")
	var puntos := _puntos_del_aviso(aviso)
	var local: Button = cuenta.get("_local")
	var tabla := ConfiguracionDeLaNube.TABLA
	var partida_local := PartidaSerializada.sanear(
		{PartidaSerializada.clave(PartidaSerializada.Campo.JORNADA): 2}
	)
	var partida_nube := PartidaSerializada.sanear(
		{PartidaSerializada.clave(PartidaSerializada.Campo.JORNADA): 3}
	)
	_guardado.escribir(partida_local)
	var fila := JSON.stringify(
		[{"partida": var_to_str(partida_nube), "logros": {}, "actualizada": "2026-01-01T00:00:00Z"}]
	)
	_transporte.responder(HTTPClient.METHOD_GET, "/rest/v1/" + tabla, 200, fila)
	_transporte.responder(HTTPClient.METHOD_POST, "/rest/v1/" + tabla, 201)

	nube.sesion_iniciada.emit("jugador@correo.com")
	assert_bool(aviso.visible).is_true()
	assert_str(aviso.text).is_equal(TEXTO_SINCRONIZANDO)
	nube.conflicto_planteado.emit(2, 3)
	assert_bool(marco.visible).is_false()
	assert_bool(cuenta.visible).is_true()
	assert_bool(local.visible).is_true()

	monitor_signals(cuenta, false)
	local.pressed.emit()
	await assert_signal(cuenta).wait_until(2000).is_emitted("cerrada")

	assert_bool(cuenta.visible).is_false()
	assert_bool(marco.visible).is_true()
	assert_bool(aviso.visible).is_false()
	for punto: ColorRect in puntos:
		assert_bool(punto.visible).is_false()


func test_fallo_de_sincronizacion_no_interrumpe_el_fundido_de_nuevo_juego() -> void:
	var menu := await _abrir_el_menu(true)
	var nube := _conectar_la_nube_falsa(menu, false)
	var reloj := [1000000]
	menu.set("_ahora", func() -> int: return reloj[0])

	nube.sesion_iniciada.emit("jugador@correo.com")
	nube.sincronizacion_fallida.emit()

	menu.empezar_partida_nueva()
	var fundido: ColorRect = menu.get("_fundido")
	assert_bool(fundido.visible).is_true()
	assert_float(fundido.modulate.a).is_equal(0.0)

	reloj[0] += 150000
	menu._process(0.15)
	assert_float(fundido.modulate.a).is_greater(0.0)


func test_aviso_esta_centrado_debajo_de_la_fila_y_encima_de_la_barra_inferior() -> void:
	var menu := await _abrir_el_menu(true)
	var nube := _conectar_la_nube_falsa(menu, true)
	var aviso: Label = menu.get("_aviso")
	var fila: Control = menu.get("_fila")
	var barra_inferior: Control = menu.get("_marco").get_node("BarraInferior")

	nube.sesion_iniciada.emit("jugador@correo.com")
	await get_tree().process_frame

	assert_that(aviso.theme_type_variation).is_equal(&"DetalleDeCarga")
	assert_int(aviso.horizontal_alignment).is_equal(HORIZONTAL_ALIGNMENT_CENTER)
	assert_int(aviso.vertical_alignment).is_equal(VERTICAL_ALIGNMENT_CENTER)
	assert_float(aviso.anchor_left).is_equal_approx(0.0, 0.01)
	assert_float(aviso.anchor_right).is_equal_approx(1.0, 0.01)
	assert_float(aviso.anchor_top).is_equal_approx(1.0, 0.01)
	assert_float(aviso.anchor_bottom).is_equal_approx(1.0, 0.01)

	var centro_aviso := aviso.position.x + aviso.size.x / 2.0
	var centro_fila := fila.position.x + fila.size.x / 2.0
	assert_float(centro_aviso).is_equal_approx(centro_fila, 1.0)
	assert_float(aviso.position.y).is_greater_equal(fila.position.y + fila.size.y)
	assert_float(aviso.position.y + aviso.size.y).is_less_equal(barra_inferior.position.y)

	var posicion_sincronizando := aviso.position
	var tamano_sincronizando := aviso.size
	nube.sincronizacion_fallida.emit()
	await get_tree().process_frame

	assert_str(aviso.text).is_equal(TEXTO_PENDIENTES)
	assert_vector(aviso.position).is_equal_approx(posicion_sincronizando, Vector2.ONE * 0.5)
	assert_vector(aviso.size).is_equal_approx(tamano_sincronizando, Vector2.ONE * 0.5)


func test_en_una_linea_los_tres_puntos_quedan_a_la_derecha_del_centro_dentro_del_aviso() -> void:
	var menu := await _abrir_el_menu(true)
	var nube := _conectar_la_nube_falsa(menu, false)
	var aviso: Label = menu.get("_aviso")
	var puntos := _puntos_del_aviso(aviso)

	nube.sesion_iniciada.emit("jugador@correo.com")
	await get_tree().process_frame
	menu._process(0.016)

	var centro := aviso.size.x / 2.0
	var fuente := aviso.get_theme_font("font")
	var letra := aviso.get_theme_font_size("font_size")
	var ancho_texto := fuente.get_string_size(aviso.text, HORIZONTAL_ALIGNMENT_LEFT, -1, letra).x
	var fin_del_texto := (aviso.size.x + ancho_texto) / 2.0

	for punto: ColorRect in puntos:
		assert_float(punto.position.x).is_greater(centro)
		assert_float(punto.position.x).is_greater_equal(fin_del_texto)
		assert_float(punto.position.x + punto.size.x).is_less_equal(aviso.size.x)
		assert_float(punto.position.y).is_greater_equal(0.0)
		assert_float(punto.position.y + punto.size.y).is_less_equal(aviso.size.y)


func _medir_ultimo_renglon(aviso: Label) -> Dictionary:
	var parrafo := TextParagraph.new()
	parrafo.alignment = aviso.horizontal_alignment
	parrafo.break_flags = (
		TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	)
	parrafo.width = aviso.size.x
	parrafo.add_string(
		aviso.text, aviso.get_theme_font("font"), aviso.get_theme_font_size("font_size")
	)
	var renglones := parrafo.get_line_count()
	var ultimo := renglones - 1
	var separacion := aviso.get_theme_constant("line_spacing")
	var alto_texto := 0.0
	for indice: int in renglones:
		if indice > 0:
			alto_texto += separacion
		alto_texto += parrafo.get_line_size(indice).y
	var y_ultimo := (aviso.size.y - alto_texto) / 2.0
	for indice: int in ultimo:
		y_ultimo += parrafo.get_line_size(indice).y + separacion
	var tamano_ultimo := parrafo.get_line_size(ultimo)
	var fin_x := (aviso.size.x + tamano_ultimo.x) / 2.0
	return {
		"renglones": renglones,
		"fin_x": fin_x,
		"y_arriba": y_ultimo,
		"y_abajo": y_ultimo + tamano_ultimo.y,
	}


func test_con_autowrap_angosto_los_tres_puntos_no_se_salen_del_ancho_del_aviso() -> void:
	var menu := await _abrir_el_menu(true)
	var nube := _conectar_la_nube_falsa(menu, false)
	var aviso: Label = menu.get("_aviso")
	var puntos := _puntos_del_aviso(aviso)

	nube.sesion_iniciada.emit("jugador@correo.com")
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aviso.anchor_left = 0.0
	aviso.anchor_right = 0.0

	# 240 px envuelve a dos renglones y deja lugar para los puntos a la derecha del último.
	aviso.offset_left = 0.0
	aviso.offset_right = 240.0
	aviso.size = Vector2(240.0, 150.0)
	await get_tree().process_frame
	menu._process(0.016)
	var al_lado := _medir_ultimo_renglon(aviso)
	assert_int(al_lado["renglones"]).is_greater(1)
	for punto: ColorRect in puntos:
		assert_float(punto.position.x).is_greater_equal(al_lado["fin_x"])
		assert_float(punto.position.x + punto.size.x).is_less_equal(aviso.size.x)
		assert_float(punto.position.y).is_greater_equal(al_lado["y_arriba"])
		assert_float(punto.position.y + punto.size.y).is_less_equal(al_lado["y_abajo"])

	# 200 px también envuelve a dos renglones, pero los puntos no caben al lado y bajan centrados.
	aviso.offset_left = 0.0
	aviso.offset_right = 200.0
	aviso.size = Vector2(200.0, 150.0)
	await get_tree().process_frame
	menu._process(0.016)
	var debajo := _medir_ultimo_renglon(aviso)
	assert_int(debajo["renglones"]).is_greater(1)
	var centro_grupo := (puntos[0].position.x + puntos[-1].position.x + puntos[-1].size.x) / 2.0
	assert_float(centro_grupo).is_equal_approx(aviso.size.x / 2.0, 1.0)
	for punto: ColorRect in puntos:
		assert_float(punto.position.x).is_greater_equal(0.0)
		assert_float(punto.position.x + punto.size.x).is_less_equal(aviso.size.x)
		assert_float(punto.position.y).is_greater_equal(debajo["y_abajo"])
		assert_float(punto.position.y + punto.size.y).is_less_equal(aviso.size.y)


func test_en_vertical_tactil_el_aviso_va_bajo_la_fila_con_puntos_adentro() -> void:
	var ventana: SubViewport = auto_free(SubViewport.new())
	ventana.size = Vector2i(390, 844)
	add_child(ventana)
	var menu: Control = load(RUTA_DEL_MENU).instantiate()
	menu.set("_menu_de_la_web", true)
	ventana.add_child(menu)
	await get_tree().process_frame
	var nube := _conectar_la_nube_falsa(menu, false)
	var aviso: Label = menu.get("_aviso")
	var fila: Control = menu.get("_fila")
	var puntos := _puntos_del_aviso(aviso)

	nube.sesion_iniciada.emit("jugador@correo.com")
	await get_tree().process_frame
	menu._process(0.016)

	assert_int((menu.get("_menu") as MenuDeInicio).aviso()).is_equal(
		MenuDeInicio.Aviso.SINCRONIZANDO
	)
	assert_bool(aviso.visible).is_true()
	assert_str(aviso.text).is_equal(TEXTO_SINCRONIZANDO)
	assert_float(aviso.position.y).is_greater_equal(fila.position.y + fila.size.y)
	assert_int(puntos.size()).is_equal(3)
	for punto: ColorRect in puntos:
		assert_bool(punto.visible).is_true()
		assert_float(punto.position.x).is_greater_equal(0.0)
		assert_float(punto.position.x + punto.size.x).is_less_equal(aviso.size.x)
		assert_float(punto.position.y).is_greater_equal(0.0)
		assert_float(punto.position.y + punto.size.y).is_less_equal(aviso.size.y)
