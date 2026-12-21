## El joystick de la pantalla y el dedo que gira la vista, sobre el local.
extends "res://test/escenas/local_tactil.gd"

const DIRECCIONES: Array[StringName] = [
	ReglasDelJugador.ACCION_ADELANTE,
	ReglasDelJugador.ACCION_ATRAS,
	ReglasDelJugador.ACCION_IZQUIERDA,
	ReglasDelJugador.ACCION_DERECHA,
	ReglasDelJugador.ACCION_CORRER,
]


func _camino() -> Vector2:
	return Input.get_vector(
		ReglasDelJugador.ACCION_IZQUIERDA,
		ReglasDelJugador.ACCION_DERECHA,
		ReglasDelJugador.ACCION_ADELANTE,
		ReglasDelJugador.ACCION_ATRAS
	)


func _nada_apretado() -> bool:
	return DIRECCIONES.all(
		func(accion: StringName) -> bool: return not Input.is_action_pressed(accion)
	)


## Apoya un dedo en la mitad izquierda, donde nace el joystick, y lo sube `radios` del aro.
func _subir(indice: int, radios: float) -> Vector2:
	var centro := _punto_del_joystick()
	var hasta := centro + Vector2.UP * _radio_del_joystick() * radios
	_dedo(indice, centro, true)
	_arrastrar(indice, centro, hasta)
	return hasta


func _deslizar(indice: int, desde: Vector2, recorrido: Vector2) -> void:
	_dedo(indice, desde, true)
	_arrastrar(indice, desde, desde + recorrido)
	_dedo(indice, desde + recorrido, false)


func test_los_controles_existen_solo_en_modo_tactil() -> void:  # AC-PLY-219
	await _abrir(M.AUTOMATICO)
	var referencia: Label = _almacen.get_node("Interfaz/Hud/Controles")
	var marco: Control = _controles.get_node("Marco")
	assert_bool(marco.is_visible_in_tree()).is_false()
	assert_bool(referencia.visible).is_true()
	_dedo(0, _punto_de_la_mirada(), true)
	_dedo(0, _punto_de_la_mirada(), false)
	await _esperar_carga()
	await _enfocar(null)
	for nombre: StringName in [ControlesTactiles.AGACHARSE, ControlesTactiles.SALIDA, &"Deslizar"]:
		assert_bool(_control(nombre).is_visible_in_tree()).is_true()
	for nombre: StringName in [
		ControlesTactiles.JOYSTICK,
		ControlesTactiles.AGARRAR,
		ControlesTactiles.INTERACTUAR,
		ControlesTactiles.EXAMINAR,
	]:
		assert_bool(_control(nombre).is_visible_in_tree()).is_false()
	assert_bool(referencia.visible).is_false()
	_mover_el_mouse()
	await _esperar_carga()
	await _cuadros()
	assert_bool(marco.is_visible_in_tree()).is_false()
	assert_bool(referencia.visible).is_true()


func test_el_joystick_camina_como_el_del_mando_y_vuelve_al_centro() -> void:  # AC-PLY-220
	await _abrir()
	var mando := InputEventJoypadMotion.new()
	mando.axis = JOY_AXIS_LEFT_Y
	mando.axis_value = -0.5
	_entregar(mando.duplicate())
	var del_mando := _camino()
	mando.axis_value = 0.0
	_entregar(mando.duplicate())
	assert_float(del_mando.y).is_less(0.0)
	var hasta := _subir(0, 0.5)
	assert_vector(_camino()).is_equal_approx(del_mando, Vector2.ONE * 0.01)
	var lejos := hasta + Vector2.UP * _radio_del_joystick() * 3.0
	_arrastrar(0, hasta, lejos)
	var fuerza := Input.get_action_strength(ReglasDelJugador.ACCION_ADELANTE)
	assert_float(fuerza).is_equal_approx(1.0, 0.001)
	var aro := _rect(_control(ControlesTactiles.JOYSTICK))
	var perilla := _rect(_control(ControlesTactiles.JOYSTICK).get_node("Perilla"))
	assert_bool(aro.grow(0.5).encloses(perilla)).is_true()
	_dedo(0, lejos, false)
	await _cuadros()
	_asentar_los_fundidos()
	assert_bool(_control(ControlesTactiles.JOYSTICK).visible).is_false()
	assert_bool(_nada_apretado()).is_true()


func test_el_borde_del_joystick_corre() -> void:  # AC-PLY-221
	await _abrir()
	var hasta := _subir(0, 1.0)
	assert_bool(Input.is_action_pressed(ReglasDelJugador.ACCION_CORRER)).is_true()
	var centro := _punto_del_joystick()
	_arrastrar(0, hasta, centro + Vector2.UP * _radio_del_joystick() * 0.5)
	assert_bool(Input.is_action_pressed(ReglasDelJugador.ACCION_CORRER)).is_false()
	assert_bool(Input.is_action_pressed(ReglasDelJugador.ACCION_ADELANTE)).is_true()


func test_deslizar_a_la_derecha_gira_con_la_sensibilidad() -> void:  # AC-PLY-222
	await _abrir()
	var recorrido := Vector2(60, 0)
	_jugador.call("ajustar_sensibilidad", 0.001)
	var antes := _yaw()
	_deslizar(0, _punto_de_la_mirada(), recorrido)
	var giro := _giro_desde(antes)
	assert_float(giro).is_not_equal(0.0)
	_jugador.call("ajustar_sensibilidad", 0.002)
	antes = _yaw()
	_deslizar(0, _punto_de_la_mirada(), recorrido)
	assert_float(_giro_desde(antes)).is_equal_approx(giro * 2.0, 0.0001)
	antes = _yaw()
	_deslizar(0, _punto_de_la_mirada(), Vector2.ZERO)
	_deslizar(0, Vector2(get_window().size) * Vector2(0.3, 0.4), recorrido)
	assert_float(_yaw()).is_equal(antes)
	assert_object(_en_la_mano()).is_null()


func test_el_dedo_y_el_joystick_derecho_suman_sus_giros() -> void:  # AC-PLY-222
	await _abrir()
	_jugador.set_process(false)
	var antes := _yaw()
	_deslizar(0, _punto_de_la_mirada(), Vector2(60, 0))
	var del_dedo := _giro_desde(antes)
	Input.action_press(ReglasDelJugador.ACCION_MIRAR_DERECHA)
	antes = _yaw()
	_jugador.call("_mirar_con_el_joystick", 0.1)
	var del_mando := _giro_desde(antes)
	antes = _yaw()
	_deslizar(0, _punto_de_la_mirada(), Vector2(60, 0))
	_jugador.call("_mirar_con_el_joystick", 0.1)
	Input.action_release(ReglasDelJugador.ACCION_MIRAR_DERECHA)
	assert_float(del_mando).is_not_equal(0.0)
	assert_float(_giro_desde(antes)).is_equal_approx(del_dedo + del_mando, 0.0001)


func test_dos_dedos_y_un_boton_a_la_vez() -> void:  # AC-PLY-223
	await _abrir()
	_subir(0, 0.7)
	var antes := _yaw()
	var desde := _punto_de_la_mirada()
	_dedo(1, desde, true)
	_arrastrar(1, desde, desde + Vector2(60, 0))
	assert_float(_yaw()).is_not_equal(antes)
	_dedo(2, _centro(ControlesTactiles.AGACHARSE), true)
	await _cuadros()
	assert_bool((_jugador.get("_control") as ControlDelJugador).get("_agachado")).is_true()
	assert_bool(Input.is_action_pressed(ReglasDelJugador.ACCION_ADELANTE)).is_true()


## El navegador del teléfono entrega cada dedo que se mueve también como un movimiento del puntero,
## que no es la copia del motor.
func _arrastrar_con_el_puntero(indice: int, desde: Vector2, hasta: Vector2) -> void:
	_arrastrar(indice, desde, hasta)
	var puntero := InputEventMouseMotion.new()
	puntero.position = hasta
	puntero.relative = hasta - desde
	_entregar(puntero)


func test_dos_dedos_con_la_copia_del_navegador() -> void:  # AC-PLY-260
	await _abrir(M.AUTOMATICO)
	_dedo(0, _punto_de_la_mirada(), true)
	_dedo(0, _punto_de_la_mirada(), false)
	await _esperar_carga()
	await _cuadros()
	var centro := _punto_del_joystick()
	_dedo(0, centro, true)
	_arrastrar_con_el_puntero(0, centro, centro + Vector2.UP * _radio_del_joystick() * 0.7)
	var antes := _yaw()
	var mirada := _punto_de_la_mirada()
	_dedo(1, mirada, true)
	_arrastrar_con_el_puntero(1, mirada, mirada + Vector2(60, 0))
	await _cuadros()
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()
	assert_float(_yaw()).is_not_equal(antes)
	assert_bool(Input.is_action_pressed(ReglasDelJugador.ACCION_ADELANTE)).is_true()
	var boton := _centro(ControlesTactiles.AGACHARSE)
	_dedo(2, boton, true)
	_arrastrar_con_el_puntero(2, boton, boton + Vector2.RIGHT)
	await _cuadros()
	assert_bool((_jugador.get("_control") as ControlDelJugador).get("_agachado")).is_true()
	assert_bool(Input.is_action_pressed(ReglasDelJugador.ACCION_ADELANTE)).is_true()
	for indice in 3:
		_dedo(indice, mirada, false)
	_mover_el_mouse()
	await _esperar_carga()
	await _cuadros()
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_false()


func test_cada_dedo_mide_su_propio_recorrido() -> void:  # AC-PLY-261
	await _abrir()
	var mirada := _punto_de_la_mirada()
	var recorrido := Vector2(20, 0)
	var antes := _yaw()
	_deslizar(1, mirada, recorrido)
	var solo := _giro_desde(antes)
	assert_float(solo).is_not_equal(0.0)
	var joystick := _subir(0, 0.5)
	_dedo(1, mirada, true)
	antes = _yaw()
	# El motor web mide el recorrido desde el último dedo que se movió, no desde éste.
	var arrastre := InputEventScreenDrag.new()
	arrastre.index = 1
	arrastre.position = mirada + recorrido
	arrastre.relative = arrastre.position - joystick
	_entregar(arrastre)
	assert_float(_giro_desde(antes)).is_equal_approx(solo, 1e-4)


func test_cada_dedo_conserva_su_control() -> void:  # AC-PLY-224
	await _abrir()
	await _balde_en_la_mano()
	var hasta := _subir(0, 0.5)
	var antes := _yaw()
	_arrastrar(0, hasta, _punto_de_la_mirada())
	assert_float(_yaw()).is_equal(antes)
	assert_bool(_nada_apretado()).is_false()
	_dedo(0, _punto_de_la_mirada(), false)
	var desde := _punto_de_la_mirada()
	_dedo(1, desde, true)
	_arrastrar(1, desde, _centro(ControlesTactiles.AGARRAR))
	_dedo(1, _centro(ControlesTactiles.AGARRAR), false)
	await _cuadros()
	assert_float(_yaw()).is_not_equal(antes)
	assert_object(_en_la_mano()).is_not_null()


func test_nada_queda_apretado() -> void:  # AC-PLY-225
	await _abrir(M.AUTOMATICO)
	var pausa: ControlDePausa = _almacen.get_node("Interfaz/ControlDePausa")
	var cortes: Array = [
		[pausa.pedir_esc, pausa.pedir_esc],
		[_jugador.suspender, _jugador.reanudar],
		[
			_controles.notification.bind(Node.NOTIFICATION_APPLICATION_FOCUS_OUT),
			func() -> void: pass,
		],
		[
			func() -> void: _dedo(0, _punto_del_joystick(), false, true),
			func() -> void: pass,
		],
		[_hacer_clic, func() -> void: pass],
	]
	for corte: Array in cortes:
		_dedo(0, _punto_de_la_mirada(), true)
		_dedo(0, _punto_de_la_mirada(), false)
		await _esperar_carga()
		await _cuadros()
		_subir(0, 1.0)
		assert_bool(Input.is_action_pressed(ReglasDelJugador.ACCION_CORRER)).is_true()
		(corte[0] as Callable).call()
		await _cuadros()
		assert_bool(_nada_apretado()).is_true()
		(corte[1] as Callable).call()
		await _cuadros()
		_arrastrar(0, _punto_del_joystick(), _punto_de_la_mirada())
		assert_bool(_nada_apretado()).is_true()
		_dedo(0, _punto_de_la_mirada(), false)
		await _cuadros()


func test_al_pausar_en_espera_de_carga_se_suelta_el_joystick() -> void:  # AC-PLY-225
	await _abrir(M.AUTOMATICO)
	var pausa: ControlDePausa = _almacen.get_node("Interfaz/ControlDePausa")
	_dedo(0, _punto_de_la_mirada(), true)
	_dedo(0, _punto_de_la_mirada(), false)
	await _esperar_carga()
	await _cuadros()
	_mover_el_mouse()
	await _esperar_carga()
	await _cuadros()
	assert_bool(DetectorDeModoDeEntrada.tactil_en_pantalla()).is_false()
	var hasta := _subir(0, 1.0)
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()
	assert_bool(DetectorDeModoDeEntrada.tactil_en_pantalla()).is_false()
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_true()
	assert_bool(Input.is_action_pressed(ReglasDelJugador.ACCION_CORRER)).is_true()
	pausa.pedir_esc()
	await _cuadros()
	assert_bool(get_tree().paused).is_true()
	assert_bool(_nada_apretado()).is_true()
	assert_bool(DetectorDeModoDeEntrada.tactil_en_pantalla()).is_false()
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_true()
	pausa.pedir_esc()
	await _cuadros()
	assert_bool(get_tree().paused).is_false()
	assert_bool(_nada_apretado()).is_true()
	_arrastrar(0, hasta, _punto_de_la_mirada())
	assert_bool(_nada_apretado()).is_true()
	assert_bool(DetectorDeModoDeEntrada.tactil_en_pantalla()).is_false()
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_true()
	_dedo(0, _punto_de_la_mirada(), false)
	await _esperar_carga()
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_false()


## Un mouse de verdad: con un dedo apoyado, moverlo no deja el modo táctil, y hacer clic sí.
func _hacer_clic() -> void:
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.pressed = true
	_entregar(clic)
	clic = clic.duplicate()
	clic.pressed = false
	_entregar(clic)


func test_agacharse_es_un_toque() -> void:  # AC-PLY-228
	await _abrir()
	var control: ControlDelJugador = _jugador.get("_control")
	await _tocar(ControlesTactiles.AGACHARSE)
	await _cuadros()
	assert_bool(control.get("_agachado")).is_true()
	assert_bool(Input.is_action_pressed(ReglasDelJugador.ACCION_AGACHARSE)).is_false()
	await _tocar(ControlesTactiles.AGACHARSE)
	assert_bool(control.get("_agachado")).is_false()


func test_el_joystick_aparece_donde_apoya_el_pulgar() -> void:  # AC-PLY-255
	await _abrir()
	var aro := _control(ControlesTactiles.JOYSTICK)
	assert_bool(aro.visible).is_false()
	var otro_punto := Vector2(get_window().size) * Vector2(0.35, 0.8)
	for en: Vector2 in [_punto_del_joystick(), otro_punto]:
		_dedo(0, en, true)
		await _cuadros()
		assert_bool(aro.is_visible_in_tree()).is_true()
		assert_vector(_rect(aro).get_center()).is_equal_approx(en, Vector2.ONE)
		assert_bool(_nada_apretado()).is_true()
		_dedo(1, _punto_del_joystick() + Vector2(30, -30), true)
		await _cuadros()
		assert_vector(_rect(aro).get_center()).is_equal_approx(en, Vector2.ONE)
		_dedo(1, en, false)
		_dedo(0, en, false)
		await _cuadros()
		_asentar_los_fundidos()
		assert_bool(aro.visible).is_false()


## La pausa es el botón de la mitad izquierda.
func test_sobre_un_boton_de_la_izquierda_no_nace_el_joystick() -> void:  # AC-PLY-255
	get_window().size = Vector2i(390, 844)
	await _abrir()
	var en := _centro(ControlesTactiles.SALIDA)
	assert_float(en.x).is_less(get_window().size.x / 2.0)
	_dedo(0, en, true)
	await _cuadros()
	assert_bool(_control(ControlesTactiles.JOYSTICK).visible).is_false()
	assert_bool(get_tree().paused).is_true()


func test_deslizar_se_va_con_el_primer_giro() -> void:  # AC-PLY-256
	var partida := Partida.desde({"jornada": ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA})
	await _abrir(M.TACTIL, partida)
	var pista := _control(&"Deslizar")
	var recorrido := Vector2(60, 0)
	_deslizar(0, _punto_de_la_mirada(), Vector2.ZERO)
	_deslizar(0, _punto_del_joystick(), recorrido)
	var computadora := _almacen.get_node("Estructura/base compu/StaticBody3D")
	computadora.call("abrir")
	await _cuadros()
	_deslizar(0, _punto_de_la_mirada(), recorrido)
	computadora.call("cerrar")
	await _cuadros()
	assert_bool(pista.is_visible_in_tree()).is_true()
	_deslizar(0, _punto_de_la_mirada(), recorrido)
	await _cuadros()
	_asentar_los_fundidos()
	assert_bool(pista.visible).is_false()
	assert_bool(partida.vista_deslizada).is_true()


func test_una_partida_que_ya_giro_no_muestra_la_pista() -> void:  # AC-PLY-256
	var jornada := ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA
	await _abrir(M.TACTIL, Partida.desde({"jornada": jornada, "vista_deslizada": true}))
	assert_bool(_control(&"Deslizar").visible).is_false()
