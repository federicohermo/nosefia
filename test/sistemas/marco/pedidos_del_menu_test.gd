## Los pedidos del menú de inicio, ejercidos sin levantar la escena.
##
## El nodo no entra al árbol: así el pedido de salir se afirma sin cerrar la corrida de tests.
extends GdUnitTestSuite

const TransporteDePrueba := preload("res://test/transporte_de_prueba.gd")
const CIERRE_DEL_JUEGO := "get_tree().quit("
const UNICO_LUGAR_DEL_CIERRE := "res://src/sistemas/marco/pedidos_del_menu.gd"

var _nuevos: int = 0
var _salidas: int = 0
var _continuaciones: int = 0
var _configuraciones: int = 0
var _logros: int = 0
var _sesiones: int = 0
var _guardado: Guardado


func _pedidos(hay_guardado: bool = false) -> PedidosDelMenu:
	_nuevos = 0
	_salidas = 0
	_continuaciones = 0
	_configuraciones = 0
	_logros = 0
	_sesiones = 0
	_guardado = Guardado.new()
	_guardado.ruta = create_temp_dir("pedidos").path_join("partida.guardado")
	_guardado.borrar()
	if hay_guardado:
		_guardado.escribir(PartidaSerializada.sanear({}))
	var pedidos: PedidosDelMenu = auto_free(PedidosDelMenu.new())
	pedidos.preparar(MenuDeInicio.new(false, hay_guardado), _guardado)
	pedidos.nuevo_juego_pedido.connect(func() -> void: _nuevos += 1)
	pedidos.salir_pedido.connect(func() -> void: _salidas += 1)
	pedidos.continuar_pedido.connect(func() -> void: _continuaciones += 1)
	pedidos.configuraciones_pedida.connect(func() -> void: _configuraciones += 1)
	pedidos.logros_pedida.connect(func() -> void: _logros += 1)
	return pedidos


func test_nuevo_juego_pide_una_sola_vez_con_doble_clic() -> void:
	var pedidos := _pedidos()
	pedidos.elegir(MenuDeInicio.Opcion.NUEVO_JUEGO)
	pedidos.elegir(MenuDeInicio.Opcion.NUEVO_JUEGO)
	assert_int(_nuevos).is_equal(1)
	assert_int(_salidas).is_equal(0)


func test_salir_pide_una_sola_vez_con_doble_clic() -> void:
	var pedidos := _pedidos()
	pedidos.elegir(MenuDeInicio.Opcion.SALIR)
	pedidos.elegir(MenuDeInicio.Opcion.SALIR)
	assert_int(_salidas).is_equal(1)
	assert_int(_nuevos).is_equal(0)


func test_rearmado_nuevo_juego_vuelve_a_pedir() -> void:
	var pedidos := _pedidos()
	pedidos.elegir(MenuDeInicio.Opcion.NUEVO_JUEGO)
	pedidos.rearmar()
	pedidos.elegir(MenuDeInicio.Opcion.NUEVO_JUEGO)
	pedidos.elegir(MenuDeInicio.Opcion.NUEVO_JUEGO)
	assert_int(_nuevos).is_equal(2)


func test_las_opciones_deshabilitadas_no_piden_nada() -> void:
	var pedidos := _pedidos()
	pedidos.elegir(MenuDeInicio.Opcion.CONTINUAR)
	assert_int(_nuevos + _salidas + _continuaciones + _configuraciones + _logros).is_equal(0)


func test_logros_se_pide_cada_vez_y_no_traba_el_menu() -> void:  # AC-ACH-014
	var pedidos := _pedidos()
	pedidos.elegir(MenuDeInicio.Opcion.LOGROS)
	pedidos.elegir(MenuDeInicio.Opcion.LOGROS)
	assert_int(_logros).is_equal(2)
	pedidos.elegir(MenuDeInicio.Opcion.NUEVO_JUEGO)
	assert_int(_nuevos).is_equal(1)


func test_la_sesion_se_pide_cada_vez_y_no_traba_el_menu() -> void:  # AC-SAV-054
	var pedidos := _pedidos()
	pedidos.sesion_pedida.connect(func() -> void: _sesiones += 1)
	pedidos.elegir(MenuDeInicio.Opcion.SESION)
	pedidos.elegir(MenuDeInicio.Opcion.SESION)
	assert_int(_sesiones).is_equal(2)
	assert_int(_nuevos + _continuaciones + _salidas).is_equal(0)
	pedidos.elegir(MenuDeInicio.Opcion.NUEVO_JUEGO)
	assert_int(_nuevos).is_equal(1)


func test_mientras_la_nube_se_compara_nuevo_juego_no_pide_nada() -> void:  # AC-CLD-010
	var pedidos := _pedidos(true)
	var menu := MenuDeInicio.new(true, true)
	menu.sincronizando = true
	pedidos.preparar(menu, _guardado)
	pedidos.elegir(MenuDeInicio.Opcion.NUEVO_JUEGO)
	pedidos.elegir(MenuDeInicio.Opcion.CONTINUAR)
	assert_int(_nuevos + _continuaciones).is_equal(0)
	assert_bool(_guardado.hay_guardado()).is_true()


func test_con_guardado_continuar_pide_una_sola_vez_con_doble_clic() -> void:
	var pedidos := _pedidos(true)
	pedidos.elegir(MenuDeInicio.Opcion.CONTINUAR)
	pedidos.elegir(MenuDeInicio.Opcion.CONTINUAR)
	assert_int(_continuaciones).is_equal(1)
	assert_int(_nuevos).is_equal(0)
	assert_bool(_guardado.hay_guardado()).is_true()


func test_con_guardado_nuevo_juego_borra_y_empieza_directamente() -> void:  # AC-SAV-014
	var pedidos := _pedidos(true)
	pedidos.elegir(MenuDeInicio.Opcion.NUEVO_JUEGO)
	pedidos.elegir(MenuDeInicio.Opcion.NUEVO_JUEGO)
	assert_int(_nuevos).is_equal(1)
	assert_bool(_guardado.hay_guardado()).is_false()


func test_sin_guardado_nuevo_juego_es_directo() -> void:  # AC-SAV-014
	_pedidos().elegir(MenuDeInicio.Opcion.NUEVO_JUEGO)
	assert_int(_nuevos).is_equal(1)


## Configuraciones no es una salida del menú: después de cerrarla, el menú sigue aceptando un
## pedido.
func test_configuraciones_se_pide_cada_vez_y_no_traba_el_menu() -> void:  # AC-CFG-010
	var pedidos := _pedidos()
	pedidos.elegir(MenuDeInicio.Opcion.CONFIGURACIONES)
	pedidos.elegir(MenuDeInicio.Opcion.CONFIGURACIONES)
	pedidos.elegir(MenuDeInicio.Opcion.NUEVO_JUEGO)
	assert_int(_configuraciones).is_equal(2)
	assert_int(_nuevos).is_equal(1)


func test_nuevo_juego_no_toca_las_preferencias() -> void:  # AC-CFG-011
	var preferencias := Preferencias.new()
	preferencias.poner(Preferencias.Campo.MUSICA, 30.0)
	var archivo := ArchivoDePreferencias.new()
	archivo.ruta = create_temp_dir("pedidos").path_join("preferencias")
	assert_bool(archivo.escribir(preferencias)).is_true()
	_pedidos(true).elegir(MenuDeInicio.Opcion.NUEVO_JUEGO)
	assert_bool(_guardado.hay_guardado()).is_false()
	assert_float(archivo.cargar().valor(Preferencias.Campo.MUSICA)).is_equal_approx(30.0, 1e-6)


## Los mismos pedidos, con una cuenta iniciada contra una nube de mentira.
func _pedidos_con_cuenta(transporte: TransporteDePrueba) -> TraductorDeLaNube:
	var carpeta := create_temp_dir("pedidos_nube")
	var sesion := ArchivoDeSesion.new()
	sesion.ruta = carpeta.path_join("sesion.datos")
	var datos := ArchivoDeSesion.sanear({})
	datos[ArchivoDeSesion.CLAVE_DEL_JUGADOR] = "jugador-1"
	datos[ArchivoDeSesion.CLAVE_DEL_ACCESO] = "acceso"
	datos[ArchivoDeSesion.CLAVE_DE_LA_RENOVACION] = "renovacion"
	datos[ArchivoDeSesion.CLAVE_DEL_VENCIMIENTO] = int(Time.get_unix_time_from_system()) + 100000
	sesion.escribir(datos)
	var logros := ArchivoDeLogros.new()
	logros.ruta = carpeta.path_join("logros.datos")
	var nube: TraductorDeLaNube = auto_free(TraductorDeLaNube.new())
	nube.preparar(transporte, sesion, _guardado, logros, true)
	return nube


func test_con_cuenta_nuevo_juego_borra_la_partida_de_la_nube() -> void:  # AC-CLD-016
	var pedidos := _pedidos(true)
	var transporte: TransporteDePrueba = auto_free(TransporteDePrueba.new())
	transporte.responder(HTTPClient.METHOD_POST, ConfiguracionDeLaNube.TABLA, 201)
	var nube := _pedidos_con_cuenta(transporte)
	pedidos.preparar(MenuDeInicio.new(true, true), _guardado, nube)
	pedidos.elegir(MenuDeInicio.Opcion.NUEVO_JUEGO)
	assert_int(transporte.pedidos.size()).is_equal(1)
	var cuerpo := transporte.cuerpo_de(HTTPClient.METHOD_POST, ConfiguracionDeLaNube.TABLA)
	assert_bool(cuerpo.has("partida")).is_true()
	assert_object(cuerpo["partida"]).is_null()
	assert_bool(cuerpo.has("logros")).is_false()
	assert_bool(nube.hay_pendiente()).is_false()


func test_con_la_nube_caida_nuevo_juego_sigue_y_deja_el_borrado_pendiente() -> void:  # AC-CLD-021
	var pedidos := _pedidos(true)
	var nube := _pedidos_con_cuenta(auto_free(TransporteDePrueba.new()))
	pedidos.preparar(MenuDeInicio.new(true, true), _guardado, nube)
	pedidos.elegir(MenuDeInicio.Opcion.NUEVO_JUEGO)
	assert_int(_nuevos).is_equal(1)
	assert_bool(_guardado.hay_guardado()).is_false()
	assert_bool(nube.hay_pendiente()).is_true()


func test_salir_es_el_unico_cierre_del_juego() -> void:  # AC-SAV-015
	var apariciones: Array[String] = []
	for ruta: String in _scripts_de("res://src"):
		for i: int in FileAccess.get_file_as_string(ruta).count(CIERRE_DEL_JUEGO):
			apariciones.append(ruta)
	assert_array(apariciones).is_equal([UNICO_LUGAR_DEL_CIERRE])
	var pedidos := _pedidos()
	for opcion: MenuDeInicio.Opcion in MenuDeInicio.new(false).opciones():
		if opcion != MenuDeInicio.Opcion.SALIR:
			pedidos.elegir(opcion)
	assert_int(_salidas).is_equal(0)


func _scripts_de(carpeta: String) -> Array[String]:
	var rutas: Array[String] = []
	for sub: String in DirAccess.get_directories_at(carpeta):
		rutas.append_array(_scripts_de(carpeta.path_join(sub)))
	for archivo: String in DirAccess.get_files_at(carpeta):
		if archivo.ends_with(".gd"):
			rutas.append(carpeta.path_join(archivo))
	return rutas
