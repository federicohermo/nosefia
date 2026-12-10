## El archivo de la sesión: lo que llega al disco vuelve igual, y lo que no se puede leer deja al
## jugador sin sesión sin interrumpir a nadie.
extends GdUnitTestSuite


func _archivo() -> ArchivoDeSesion:
	var archivo := ArchivoDeSesion.new()
	archivo.ruta = create_temp_dir("sesion").path_join("sesion.datos")
	archivo.borrar()
	return archivo


func _con_sesion() -> Dictionary:
	var datos := ArchivoDeSesion.sanear({})
	datos[ArchivoDeSesion.CLAVE_DEL_JUGADOR] = "jugador-1"
	datos[ArchivoDeSesion.CLAVE_DEL_ACCESO] = "acceso"
	datos[ArchivoDeSesion.CLAVE_DE_LA_RENOVACION] = "renovacion"
	return datos


func test_la_corrida_de_tests_no_apunta_al_archivo_del_usuario() -> void:
	assert_str(ArchivoDeSesion.ruta_por_defecto).is_not_equal(ArchivoDeSesion.RUTA_DEL_USUARIO)
	assert_str(ArchivoDeSesion.new().ruta).is_equal(ArchivoDeSesion.ruta_por_defecto)


func test_sin_archivo_no_hay_sesion_ni_pendientes() -> void:  # AC-CLD-005
	var datos := _archivo().cargar()
	assert_bool(ArchivoDeSesion.hay_sesion(datos)).is_false()
	assert_bool(datos[ArchivoDeSesion.CLAVE_DEL_PENDIENTE]).is_false()


func test_lo_escrito_vuelve_en_otro_arranque() -> void:  # AC-CLD-005, AC-CLD-022
	var archivo := _archivo()
	var datos := _con_sesion()
	datos[ArchivoDeSesion.CLAVE_DEL_PENDIENTE] = true
	datos[ArchivoDeSesion.CLAVE_DE_LO_SIN_RESOLVER] = true
	assert_bool(archivo.escribir(datos)).is_true()
	var otro_arranque := ArchivoDeSesion.new()
	otro_arranque.ruta = archivo.ruta
	var leido := otro_arranque.cargar()
	assert_bool(ArchivoDeSesion.hay_sesion(leido)).is_true()
	assert_bool(leido[ArchivoDeSesion.CLAVE_DEL_PENDIENTE]).is_true()
	assert_bool(leido[ArchivoDeSesion.CLAVE_DE_LO_SIN_RESOLVER]).is_true()


func test_un_archivo_ilegible_deja_sin_sesion_sin_fallar() -> void:  # AC-CLD-005
	var archivo := _archivo()
	var crudo := FileAccess.open(archivo.ruta, FileAccess.WRITE)
	crudo.store_string("esto no es un diccionario {{{")
	crudo.close()
	assert_bool(ArchivoDeSesion.hay_sesion(archivo.cargar())).is_false()


func test_un_campo_mal_tipado_vuelve_con_su_defecto() -> void:
	var datos := ArchivoDeSesion.sanear({ArchivoDeSesion.CLAVE_DEL_PENDIENTE: "si"})
	assert_bool(datos[ArchivoDeSesion.CLAVE_DEL_PENDIENTE]).is_false()


func test_con_el_acceso_solo_no_hay_sesion() -> void:  # AC-CLD-005
	var datos := _con_sesion()
	datos[ArchivoDeSesion.CLAVE_DE_LA_RENOVACION] = ""
	assert_bool(ArchivoDeSesion.hay_sesion(datos)).is_false()


func test_borrar_deja_al_jugador_sin_sesion_y_sin_pendientes() -> void:  # AC-CLD-024
	var archivo := _archivo()
	var datos := _con_sesion()
	datos[ArchivoDeSesion.CLAVE_DEL_PENDIENTE] = true
	archivo.escribir(datos)
	archivo.borrar()
	var leido := archivo.cargar()
	assert_bool(ArchivoDeSesion.hay_sesion(leido)).is_false()
	assert_bool(leido[ArchivoDeSesion.CLAVE_DEL_PENDIENTE]).is_false()
