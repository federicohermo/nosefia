## En modo táctil, un toque sobre el local no es un clic: no agarra, no gira, no toma el cursor y
## no pausa al perderlo. La interfaz y lo examinado siguen respondiendo al dedo.
##
## El modo se elige por las preferencias o por un toque: el detector es el del almacén.
extends GdUnitTestSuite

const ALMACEN := preload("res://src/escenas/almacen.tscn")
const M := ModoDeEntrada.Modo

var _modo: Array[Input.MouseMode] = []
var _escrituras: Array[Input.MouseMode] = []


func before_test() -> void:
	_modo = [Input.MOUSE_MODE_VISIBLE]
	_escrituras = []


func after_test() -> void:
	get_tree().paused = false
	DetectorDeModoDeEntrada.olvidar()


func _almacen(preferido: ModoDeEntrada.Modo, web: bool) -> Node3D:
	var preferencias := Preferencias.new()
	preferencias.poner_modo_de_entrada(preferido)
	ArchivoDePreferencias.new().escribir(preferencias)
	DetectorDeModoDeEntrada.olvidar()
	var detector := DetectorDeModoDeEntrada.new()
	detector.aplicar_la_prueba(PartidaDePrueba.desde_busqueda("?debug_entrada=1"))
	detector.free()
	var almacen: Node3D = auto_free(ALMACEN.instantiate())
	almacen.set("_partida", Partida.desde({"jornada": ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA}))
	add_child(almacen)
	await get_tree().physics_frame
	await get_tree().physics_frame
	almacen.get_node("Interfaz/PersianaDeLaNoche").terminar()
	var jugador: Node3D = almacen.get("_jugador")
	jugador.set_physics_process(false)
	jugador.set_process(false)
	jugador.set("_en_web", web)
	jugador.set("_leer_cursor", func() -> Input.MouseMode: return _modo[0])
	jugador.set(
		"_escribir_cursor",
		func(modo: Input.MouseMode) -> void:
			_modo[0] = modo
			_escrituras.append(modo)
	)
	return almacen


## Lo que el motor entrega: la ventana primero, y después quien no lo consumió antes.
func _entregar(jugador: Node3D, evento: InputEvent) -> void:
	get_window().window_input.emit(evento)
	jugador.call("_unhandled_input", evento)


func _clic(device: int) -> InputEventMouseButton:
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.pressed = true
	clic.device = device
	return clic


## Un toque llega primero como su copia de clic, y después como toque.
func _tocar(jugador: Node3D) -> void:
	_entregar(jugador, _clic(InputEvent.DEVICE_ID_EMULATION))
	var toque := InputEventScreenTouch.new()
	toque.pressed = true
	_entregar(jugador, toque)


## Con un dedo apoyado, mover el puntero no deja el modo táctil: el mouse llega con la mano libre.
func _levantar(jugador: Node3D) -> void:
	var toque := InputEventScreenTouch.new()
	_entregar(jugador, toque)


func _movimiento(device: int, con_el_clic: bool = false) -> InputEventMouseMotion:
	var movimiento := InputEventMouseMotion.new()
	movimiento.relative = Vector2(80, 50)
	movimiento.device = device
	if con_el_clic:
		movimiento.button_mask = MOUSE_BUTTON_MASK_LEFT
	return movimiento


func _llevar_el_balde(almacen: Node3D) -> Node3D:
	var balde: Node3D = almacen.get_node("Objetos/Balde")
	var agarre: Agarre = almacen.get("_agarre")
	assert_bool(agarre.pedir_agarrar(balde.get("datos"), balde)).is_true()
	return balde


# AC-PLY-199 AC-CFG-085
func test_un_toque_no_suelta_no_gira_y_no_pide_el_cursor() -> void:
	var almacen := await _almacen(M.AUTOMATICO, true)
	var jugador: Node3D = almacen.get("_jugador")
	var agarre: Agarre = almacen.get("_agarre")
	var partida: Partida = almacen.get("_partida")
	var aviso: AvisoDeCargaDeEntrada = (
		(almacen.get_node("Interfaz/MenuDePausa") as MenuDePausa).configuraciones().aviso_de_carga()
	)
	var balde := _llevar_el_balde(almacen)
	var control: ControlDelJugador = jugador.get("_control")
	var yaw := control.yaw()
	_tocar(jugador)
	_entregar(jugador, _movimiento(InputEvent.DEVICE_ID_EMULATION, true))
	jugador.call("_aplicar_el_modo_del_cursor")
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()
	assert_bool(aviso.visible).is_true()
	assert_object(agarre.manos().sostenido()).is_same(balde.get("datos"))
	assert_float(control.yaw()).is_equal(yaw)
	assert_array(_escrituras).is_empty()
	assert_int(_modo[0]).is_equal(Input.MOUSE_MODE_VISIBLE)
	_levantar(jugador)
	await _esperar_carga()
	assert_bool(aviso.visible).is_false()
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_false()
	assert_object(almacen.get("_partida")).is_same(partida)
	assert_object(agarre.manos().sostenido()).is_same(balde.get("datos"))


func test_con_teclado_y_mouse_el_mismo_toque_es_un_clic() -> void:  # AC-PLY-199
	var almacen := await _almacen(M.TECLADO_Y_MOUSE, true)
	_tocar(almacen.get("_jugador"))
	assert_array(_escrituras).is_equal([Input.MOUSE_MODE_CAPTURED])


func test_en_el_escritorio_el_mouse_no_gira_ni_agarra_en_modo_tactil() -> void:  # AC-PLY-199
	var almacen := await _almacen(M.TACTIL, false)
	var jugador: Node3D = almacen.get("_jugador")
	var agarre: Agarre = almacen.get("_agarre")
	_llevar_el_balde(almacen)
	var control: ControlDelJugador = jugador.get("_control")
	var yaw := control.yaw()
	_entregar(jugador, _movimiento(InputEvent.DEVICE_ID_MOUSE))
	_entregar(jugador, _clic(InputEvent.DEVICE_ID_MOUSE))
	assert_float(control.yaw()).is_equal(yaw)
	assert_object(agarre.manos().sostenido()).is_not_null()


func _esperar_carga(max_cuadros: int = 10) -> void:
	var cuadros := 0
	while DetectorDeModoDeEntrada.cargando() and cuadros < max_cuadros:
		await get_tree().process_frame
		cuadros += 1


func test_el_modo_tactil_suelta_el_cursor_y_el_mouse_lo_vuelve_a_tomar() -> void:  # AC-PLY-200
	var almacen := await _almacen(M.AUTOMATICO, false)
	var jugador: Node3D = almacen.get("_jugador")
	_modo[0] = Input.MOUSE_MODE_CAPTURED
	_tocar(jugador)
	jugador.call("_aplicar_el_modo_del_cursor")
	assert_array(_escrituras).is_equal([Input.MOUSE_MODE_VISIBLE])
	jugador.call("suspender")
	jugador.call("reanudar")
	jugador.call("tomar_el_cursor_desde_entrada")
	jugador.call("_aplicar_el_modo_del_cursor")
	assert_int(_modo[0]).is_equal(Input.MOUSE_MODE_VISIBLE)
	_levantar(jugador)
	await _esperar_carga()
	_entregar(jugador, _movimiento(InputEvent.DEVICE_ID_MOUSE))
	jugador.call("_aplicar_el_modo_del_cursor")
	assert_int(_modo[0]).is_equal(Input.MOUSE_MODE_CAPTURED)


func test_perder_el_cursor_pausa_solo_fuera_del_modo_tactil() -> void:  # AC-PLY-201
	var almacen := await _almacen(M.AUTOMATICO, true)
	var pausa: ControlDePausa = almacen.get_node("Interfaz/ControlDePausa")
	_tocar(almacen.get("_jugador"))
	pausa.set("_cursor_antes", true)
	pausa.call("_mirar_el_cursor")
	assert_bool(get_tree().paused).is_false()
	_levantar(almacen.get("_jugador"))
	await _esperar_carga()
	_entregar(almacen.get("_jugador"), _movimiento(InputEvent.DEVICE_ID_MOUSE))
	pausa.set("_cursor_antes", true)
	pausa.call("_mirar_el_cursor")
	assert_bool(get_tree().paused).is_true()


func test_arrastrar_el_dedo_gira_lo_examinado() -> void:  # AC-PLY-202
	var almacen := await _almacen(M.TACTIL, false)
	var jugador: Node3D = almacen.get("_jugador")
	var balde := _llevar_el_balde(almacen)
	var examen: Examen = jugador.get("examen")
	jugador.set("_enfocado", balde)
	var examinar := InputEventAction.new()
	examinar.action = ReglasDeLosObjetos.ACCION_EXAMINAR
	examinar.pressed = true
	_entregar(jugador, examinar)
	assert_bool(examen.esta_examinando()).is_true()
	var antes := balde.global_basis
	_entregar(jugador, _movimiento(InputEvent.DEVICE_ID_EMULATION, true))
	balde.call("_process", 0.016)
	assert_bool(balde.global_basis.is_equal_approx(antes)).is_false()


func test_un_toque_aprieta_un_boton_de_la_interfaz() -> void:  # AC-PLY-202
	var detector: DetectorDeModoDeEntrada = auto_free(DetectorDeModoDeEntrada.new())
	add_child(detector)
	detector.preferir(M.TACTIL)
	var capa: CanvasLayer = auto_free(CanvasLayer.new())
	capa.layer = 128
	add_child(capa)
	var boton := Button.new()
	boton.size = Vector2(200, 100)
	capa.add_child(boton)
	var apretadas: Array[int] = []
	boton.pressed.connect(func() -> void: apretadas.append(1))
	await get_tree().process_frame
	for apretado: bool in [true, false]:
		var toque := InputEventScreenTouch.new()
		toque.position = Vector2(20, 20)
		toque.pressed = apretado
		Input.parse_input_event(toque)
		Input.flush_buffered_events()
	assert_int(apretadas.size()).is_equal(1)
