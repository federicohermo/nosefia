## La sesión vive en el almacenamiento de la pestaña: vuelve al recargar la página, se pierde al
## cerrar la pestaña, y lo que una versión anterior dejó en el disco no la inicia.
extends GdUnitTestSuite

var _carpeta: String = ""


## Una pestaña cuyo almacenamiento el navegador no deja usar.
class PestanaBloqueada:
	extends ArchivoDeSesion.AlmacenDeLaPestana

	func leer() -> String:
		return ""

	func escribir(_texto: String) -> bool:
		return false


func before_test() -> void:
	_carpeta = create_temp_dir("sesion")
	# La carpeta temporal dura toda la suite: lo que dejó el caso anterior no puede decidir éste.
	for archivo: String in DirAccess.get_files_at(_carpeta):
		DirAccess.remove_absolute(_carpeta.path_join(archivo))


func _pestana() -> ArchivoDeSesion.AlmacenDeLaPestana:
	return ArchivoDeSesion.AlmacenDeLaPestana.new()


func _archivo(pestana: ArchivoDeSesion.AlmacenDeLaPestana) -> ArchivoDeSesion:
	var archivo := ArchivoDeSesion.new(pestana)
	archivo.ruta = _carpeta.path_join("sesion.datos")
	return archivo


func _con_sesion() -> Dictionary:
	var datos := ArchivoDeSesion.sanear({})
	datos[ArchivoDeSesion.CLAVE_DEL_EMAIL] = "jugador@correo.com"
	datos[ArchivoDeSesion.CLAVE_DEL_JUGADOR] = "jugador-1"
	datos[ArchivoDeSesion.CLAVE_DEL_ACCESO] = "acceso"
	datos[ArchivoDeSesion.CLAVE_DE_LA_RENOVACION] = "renovacion"
	datos[ArchivoDeSesion.CLAVE_DEL_VENCIMIENTO] = 1900000000
	return datos


func _escribir_en_el_disco(ruta: String, texto: String) -> void:
	var archivo := FileAccess.open(ruta, FileAccess.WRITE)
	archivo.store_string(texto)
	archivo.close()


func test_la_corrida_de_tests_no_apunta_al_archivo_del_usuario() -> void:
	assert_str(ArchivoDeSesion.ruta_por_defecto).is_not_equal(ArchivoDeSesion.RUTA_DEL_USUARIO)
	assert_str(ArchivoDeSesion.new().ruta).is_equal(ArchivoDeSesion.ruta_por_defecto)


func test_recargar_la_pagina_devuelve_la_sesion_y_sus_marcas() -> void:  # AC-CLD-005, AC-CLD-022
	var pestana := _pestana()
	var datos := _con_sesion()
	datos[ArchivoDeSesion.CLAVE_DEL_PENDIENTE] = true
	datos[ArchivoDeSesion.CLAVE_DE_LOS_LOGROS_PENDIENTES] = true
	datos[ArchivoDeSesion.CLAVE_DE_LO_SIN_RESOLVER] = true
	var archivo := _archivo(pestana)
	assert_bool(archivo.escribir(datos)).is_true()
	var leido := _archivo(pestana).cargar()
	assert_bool(ArchivoDeSesion.hay_sesion(leido)).is_true()
	assert_bool(leido[ArchivoDeSesion.CLAVE_DEL_PENDIENTE]).is_true()
	assert_bool(leido[ArchivoDeSesion.CLAVE_DE_LOS_LOGROS_PENDIENTES]).is_true()
	assert_bool(leido[ArchivoDeSesion.CLAVE_DE_LO_SIN_RESOLVER]).is_true()
	assert_int(typeof(leido[ArchivoDeSesion.CLAVE_DEL_VENCIMIENTO])).is_equal(TYPE_INT)
	assert_int(leido[ArchivoDeSesion.CLAVE_DEL_VENCIMIENTO]).is_equal(
		datos[ArchivoDeSesion.CLAVE_DEL_VENCIMIENTO]
	)
	assert_bool(FileAccess.file_exists(archivo.ruta)).is_false()


func test_cerrar_la_pestana_deja_sin_sesion_ni_marcas() -> void:  # AC-CLD-005, AC-CLD-022
	var datos := _con_sesion()
	datos[ArchivoDeSesion.CLAVE_DEL_PENDIENTE] = true
	datos[ArchivoDeSesion.CLAVE_DE_LOS_LOGROS_PENDIENTES] = true
	datos[ArchivoDeSesion.CLAVE_DE_LO_SIN_RESOLVER] = true
	_archivo(_pestana()).escribir(datos)
	var leido := _archivo(_pestana()).cargar()
	assert_bool(ArchivoDeSesion.hay_sesion(leido)).is_false()
	assert_bool(leido[ArchivoDeSesion.CLAVE_DEL_PENDIENTE]).is_false()
	assert_bool(leido[ArchivoDeSesion.CLAVE_DE_LOS_LOGROS_PENDIENTES]).is_false()
	assert_bool(leido[ArchivoDeSesion.CLAVE_DE_LO_SIN_RESOLVER]).is_false()


func test_una_sesion_permanente_vieja_no_inicia_sesion_y_se_borra() -> void:  # AC-CLD-005
	var archivo := _archivo(_pestana())
	_escribir_en_el_disco(archivo.ruta, var_to_str(_con_sesion()))
	var vecino := _carpeta.path_join("partida.guardado")
	_escribir_en_el_disco(vecino, "la partida local")
	assert_bool(ArchivoDeSesion.hay_sesion(archivo.cargar())).is_false()
	assert_bool(FileAccess.file_exists(archivo.ruta)).is_false()
	assert_str(FileAccess.get_file_as_string(vecino)).is_equal("la partida local")


func test_una_pestana_bloqueada_deja_sin_sesion_sin_fallar() -> void:  # AC-CLD-005
	var archivo := _archivo(PestanaBloqueada.new())
	assert_bool(archivo.escribir(_con_sesion())).is_false()
	assert_bool(ArchivoDeSesion.hay_sesion(archivo.cargar())).is_false()
	assert_bool(FileAccess.file_exists(archivo.ruta)).is_false()


func test_un_texto_ilegible_en_la_pestana_deja_sin_sesion() -> void:  # AC-CLD-005
	var pestana := _pestana()
	pestana.escribir("esto no es un diccionario {{{")
	assert_bool(ArchivoDeSesion.hay_sesion(_archivo(pestana).cargar())).is_false()


func test_los_pedidos_al_navegador_escapan_el_texto_y_no_lanzan() -> void:  # AC-CLD-005
	var texto := var_to_str(_con_sesion()) + "\"comillas\" 'simples'\n</script>"
	var escritura := ArchivoDeSesion.AlmacenDelNavegador.script_de_escritura(texto)
	assert_bool(escritura.contains("\n")).is_false()
	assert_bool(escritura.contains(JSON.stringify(texto))).is_true()
	var clave := JSON.stringify(ArchivoDeSesion.CLAVE_DE_LA_PESTANA)
	for script: String in [
		ArchivoDeSesion.AlmacenDelNavegador.script_de_lectura(),
		escritura,
		ArchivoDeSesion.AlmacenDelNavegador.script_de_borrado(),
	]:
		assert_bool(script.contains(clave)).is_true()
		assert_int(script.find("try {")).is_between(0, script.find("sessionStorage"))
		assert_bool(script.contains("catch")).is_true()


func test_un_campo_mal_tipado_vuelve_con_su_defecto() -> void:
	var datos := ArchivoDeSesion.sanear({ArchivoDeSesion.CLAVE_DEL_PENDIENTE: "si"})
	assert_bool(datos[ArchivoDeSesion.CLAVE_DEL_PENDIENTE]).is_false()


func test_con_el_acceso_solo_no_hay_sesion() -> void:  # AC-CLD-005
	var datos := _con_sesion()
	datos[ArchivoDeSesion.CLAVE_DE_LA_RENOVACION] = ""
	assert_bool(ArchivoDeSesion.hay_sesion(datos)).is_false()


func test_borrar_deja_al_jugador_sin_sesion_y_sin_pendientes() -> void:  # AC-CLD-024
	var pestana := _pestana()
	var archivo := _archivo(pestana)
	var datos := _con_sesion()
	datos[ArchivoDeSesion.CLAVE_DEL_PENDIENTE] = true
	archivo.escribir(datos)
	archivo.borrar()
	var leido := _archivo(pestana).cargar()
	assert_bool(ArchivoDeSesion.hay_sesion(leido)).is_false()
	assert_bool(leido[ArchivoDeSesion.CLAVE_DEL_PENDIENTE]).is_false()
	assert_str(pestana.leer()).is_empty()


func test_ultima_actividad_se_guarda_y_sanea() -> void:  # AC-CLD-036
	var pestana := _pestana()
	var archivo := _archivo(pestana)
	var datos := _con_sesion()
	datos[ArchivoDeSesion.CLAVE_DE_ULTIMA_ACTIVIDAD] = 1700001234
	assert_bool(archivo.escribir(datos)).is_true()
	var leido := _archivo(pestana).cargar()
	assert_int(typeof(leido[ArchivoDeSesion.CLAVE_DE_ULTIMA_ACTIVIDAD])).is_equal(TYPE_INT)
	assert_int(leido[ArchivoDeSesion.CLAVE_DE_ULTIMA_ACTIVIDAD]).is_equal(1700001234)
	assert_int(ArchivoDeSesion.sanear({})[ArchivoDeSesion.CLAVE_DE_ULTIMA_ACTIVIDAD]).is_equal(0)
	(
		assert_int(
			ArchivoDeSesion.sanear({ArchivoDeSesion.CLAVE_DE_ULTIMA_ACTIVIDAD: "ayer"})[
				ArchivoDeSesion.CLAVE_DE_ULTIMA_ACTIVIDAD
			]
		)
		. is_equal(0)
	)
	(
		assert_int(
			ArchivoDeSesion.sanear({ArchivoDeSesion.CLAVE_DE_ULTIMA_ACTIVIDAD: 123.5})[
				ArchivoDeSesion.CLAVE_DE_ULTIMA_ACTIVIDAD
			]
		)
		. is_equal(0)
	)
	(
		assert_int(
			ArchivoDeSesion.sanear({ArchivoDeSesion.CLAVE_DE_ULTIMA_ACTIVIDAD: -500})[
				ArchivoDeSesion.CLAVE_DE_ULTIMA_ACTIVIDAD
			]
		)
		. is_equal(0)
	)


func test_borrar_limpia_ultima_actividad() -> void:  # AC-CLD-033
	var pestana := _pestana()
	var archivo := _archivo(pestana)
	var datos := _con_sesion()
	datos[ArchivoDeSesion.CLAVE_DE_ULTIMA_ACTIVIDAD] = 1700001234
	archivo.escribir(datos)
	archivo.borrar()
	var leido := _archivo(pestana).cargar()
	assert_int(leido[ArchivoDeSesion.CLAVE_DE_ULTIMA_ACTIVIDAD]).is_equal(0)
