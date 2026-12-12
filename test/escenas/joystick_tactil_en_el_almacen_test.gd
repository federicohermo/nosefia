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


## Apoya un dedo en el centro del joystick y lo sube `radios` del aro.
func _subir(indice: int, radios: float) -> Vector2:
	var centro := _centro(ControlesTactiles.JOYSTICK)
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
	await _cuadros()
	for nombre: StringName in [
		ControlesTactiles.JOYSTICK,
		ControlesTactiles.AGARRAR,
		ControlesTactiles.INTERACTUAR,
		ControlesTactiles.EXAMINAR,
		ControlesTactiles.AGACHARSE,
		ControlesTactiles.SALIDA,
		&"Divisor",
		&"Deslizar",
	]:
		assert_bool(_control(nombre).is_visible_in_tree()).is_true()
	assert_bool(referencia.visible).is_false()
	_mover_el_mouse()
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
	perilla = _rect(_control(ControlesTactiles.JOYSTICK).get_node("Perilla"))
	assert_vector(perilla.get_center()).is_equal_approx(aro.get_center(), Vector2.ONE)
	assert_bool(_nada_apretado()).is_true()


func test_el_borde_del_joystick_corre() -> void:  # AC-PLY-221
	await _abrir()
	var hasta := _subir(0, 1.0)
	assert_bool(Input.is_action_pressed(ReglasDelJugador.ACCION_CORRER)).is_true()
	var centro := _centro(ControlesTactiles.JOYSTICK)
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
			func() -> void: _dedo(0, _centro(ControlesTactiles.JOYSTICK), false, true),
			func() -> void: pass,
		],
		[_mover_el_mouse, func() -> void: pass],
	]
	for corte: Array in cortes:
		_dedo(0, _punto_de_la_mirada(), true)
		_dedo(0, _punto_de_la_mirada(), false)
		await _cuadros()
		_subir(0, 1.0)
		assert_bool(Input.is_action_pressed(ReglasDelJugador.ACCION_CORRER)).is_true()
		(corte[0] as Callable).call()
		await _cuadros()
		assert_bool(_nada_apretado()).is_true()
		(corte[1] as Callable).call()
		await _cuadros()
		_arrastrar(0, _centro(ControlesTactiles.JOYSTICK), _punto_de_la_mirada())
		assert_bool(_nada_apretado()).is_true()
		_dedo(0, _punto_de_la_mirada(), false)
		await _cuadros()


func test_agacharse_es_un_toque() -> void:  # AC-PLY-228
	await _abrir()
	var control: ControlDelJugador = _jugador.get("_control")
	await _tocar(ControlesTactiles.AGACHARSE)
	await _cuadros()
	assert_bool(control.get("_agachado")).is_true()
	assert_bool(Input.is_action_pressed(ReglasDelJugador.ACCION_AGACHARSE)).is_false()
	await _tocar(ControlesTactiles.AGACHARSE)
	assert_bool(control.get("_agachado")).is_false()
