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


class TransporteFalso:
	extends TransporteDeLaNube

	func pedir(
		_metodo: HTTPClient.Method,
		_url: String,
		_cabeceras: PackedStringArray,
		_cuerpo: String = ""
	) -> RespuestaDeLaNube:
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
	var transporte := TransporteFalso.new()
	menu.add_child(transporte)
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
	nube.preparar(transporte, _sesion, _guardado, _logros, true)
	return nube


func _puntos_del_aviso(aviso: Label) -> Array[ColorRect]:
	var puntos: Array[ColorRect] = []
	for hijo: Node in aviso.get_children():
		if hijo is ColorRect:
			puntos.append(hijo)
	return puntos


func _foto_de_los_puntos(puntos: Array[ColorRect]) -> Array[Vector3]:
	var foto: Array[Vector3] = []
	for punto: ColorRect in puntos:
		foto.append(Vector3(punto.scale.x, punto.scale.y, punto.modulate.a))
	return foto


func _botones_del_menu(menu: Control) -> Dictionary:
	return menu.get("_botones")


func test_sin_sesion_no_muestra_sincronizando_ni_anima_los_puntos() -> void:
	var menu := await _abrir_el_menu(false)
	var aviso: Label = menu.get("_aviso")
	var puntos := _puntos_del_aviso(aviso)

	assert_bool(aviso.visible).is_false()
	assert_int(puntos.size()).is_equal(3)
	for punto: ColorRect in puntos:
		assert_bool(punto.visible).is_false()
		assert_int(punto.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)

	var antes := _foto_de_los_puntos(puntos)
	menu._process(0.25)
	var despues := _foto_de_los_puntos(puntos)
	assert_array(despues).is_equal(antes)


func test_mientras_sincroniza_muestra_texto_y_puntos_latiendo_con_botones_correctos() -> void:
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

	var antes := _foto_de_los_puntos(puntos)
	menu._process(0.25)
	var despues := _foto_de_los_puntos(puntos)
	assert_array(despues).is_not_equal(antes)

	assert_bool(botones[MenuDeInicio.Opcion.CONTINUAR].disabled).is_true()
	assert_bool(botones[MenuDeInicio.Opcion.NUEVO_JUEGO].disabled).is_true()
	assert_bool(botones[MenuDeInicio.Opcion.LOGROS].disabled).is_false()
	assert_bool(botones[MenuDeInicio.Opcion.SESION].disabled).is_false()
	assert_str(botones[MenuDeInicio.Opcion.SESION].text).is_equal(
		MenuDeInicio.TEXTO_DE_CERRAR_SESION
	)
	assert_bool(botones[MenuDeInicio.Opcion.CONFIGURACIONES].disabled).is_false()


func test_al_sincronizar_oculta_el_aviso_y_detiene_los_puntos() -> void:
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
	var antes := _foto_de_los_puntos(puntos)
	menu._process(0.3)
	assert_array(_foto_de_los_puntos(puntos)).is_equal(antes)


func test_si_falla_con_pendientes_muestra_aviso_sin_puntos_y_si_no_oculta() -> void:
	var menu := await _abrir_el_menu(true)
	var nube := _conectar_la_nube_falsa(menu, true)
	var aviso: Label = menu.get("_aviso")
	var puntos := _puntos_del_aviso(aviso)

	nube.sesion_iniciada.emit("jugador@correo.com")
	menu._process(0.2)
	nube.sincronizacion_fallida.emit()

	assert_bool(aviso.visible).is_true()
	assert_str(aviso.text).is_equal(TEXTO_PENDIENTES)
	for punto: ColorRect in puntos:
		assert_bool(punto.visible).is_false()
	var antes := _foto_de_los_puntos(puntos)
	menu._process(0.3)
	assert_array(_foto_de_los_puntos(puntos)).is_equal(antes)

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

	var antes := _foto_de_los_puntos(puntos)
	menu._process(0.25)
	assert_array(_foto_de_los_puntos(puntos)).is_not_equal(antes)


func test_conflicto_resuelto_deja_el_indicador_apagado_al_volver_al_menu() -> void:
	var menu := await _abrir_el_menu(true)
	var nube := _conectar_la_nube_falsa(menu, false)
	var cuenta: PantallaDeCuenta = menu.get("_cuenta_pantalla")
	var marco: Control = menu.get("_marco")
	var aviso: Label = menu.get("_aviso")
	var puntos := _puntos_del_aviso(aviso)

	nube.sesion_iniciada.emit("jugador@correo.com")
	assert_bool(aviso.visible).is_true()
	assert_str(aviso.text).is_equal(TEXTO_SINCRONIZANDO)
	nube.conflicto_planteado.emit(2, 3)
	assert_bool(marco.visible).is_false()

	nube.sincronizado.emit()
	cuenta.cerrar()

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
