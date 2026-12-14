## La vista que sigue al joystick de la pantalla, sobre el local: sólo a él, y sumada al dedo que
## desliza.
extends "res://test/escenas/local_tactil.gd"

const PASO := 0.1


func _llevar_la_perilla(hacia: Vector2) -> void:
	var centro := _punto_del_joystick()
	_dedo(0, centro, true)
	_arrastrar(0, centro, centro + hacia * _radio_del_joystick())


func _seguir_el_paso() -> float:
	var antes := _yaw()
	_jugador.call("_seguir_el_paso", PASO)
	return _giro_desde(antes)


func _deslizar_a_la_derecha() -> void:
	var desde := _punto_de_la_mirada()
	_dedo(1, desde, true)
	_arrastrar(1, desde, desde + Vector2(60, 0))
	_dedo(1, desde + Vector2(60, 0), false)


func test_la_perilla_a_un_costado_lleva_la_vista() -> void:  # AC-PLY-264
	await _abrir()
	_jugador.set_process(false)
	_llevar_la_perilla(Vector2.RIGHT)
	assert_bool(Input.is_action_pressed(ReglasDelJugador.ACCION_DERECHA)).is_true()
	var al_paso := _seguir_el_paso()
	var antes := _yaw()
	_deslizar_a_la_derecha()
	var del_dedo := _giro_desde(antes)
	assert_float(al_paso).is_not_equal(0.0)
	assert_float(signf(al_paso)).is_equal(signf(del_dedo))
	antes = _yaw()
	_deslizar_a_la_derecha()
	_jugador.call("_seguir_el_paso", PASO)
	assert_float(_giro_desde(antes)).is_equal_approx(del_dedo + al_paso, 1e-4)


func test_media_inclinacion_de_la_perilla_gira_la_mitad() -> void:  # AC-PLY-263
	await _abrir()
	_jugador.set_process(false)
	_llevar_la_perilla(Vector2.RIGHT * 0.5)
	assert_float(_seguir_el_paso()).is_equal_approx(
		-ReglasDelJugador.GIRO_AL_PASO * PASO * 0.5, 1e-4
	)


func test_la_tecla_no_desvia_la_perilla_que_apunta_adelante() -> void:  # AC-PLY-264
	await _abrir()
	_jugador.set_process(false)
	_llevar_la_perilla(Vector2.UP)
	Input.action_press(ReglasDelJugador.ACCION_DERECHA)
	var giro := _seguir_el_paso()
	Input.action_release(ReglasDelJugador.ACCION_DERECHA)
	assert_float(giro).is_equal_approx(0.0, 1e-5)


func test_hacia_atras_la_vista_no_gira() -> void:  # AC-PLY-264
	await _abrir()
	_jugador.set_process(false)
	_llevar_la_perilla(Vector2.DOWN)
	assert_bool(Input.is_action_pressed(ReglasDelJugador.ACCION_ATRAS)).is_true()
	assert_float(_seguir_el_paso()).is_equal(0.0)


func test_sin_el_dedo_en_el_joystick_la_vista_no_sigue() -> void:  # AC-PLY-264
	await _abrir()
	_jugador.set_process(false)
	Input.action_press(ReglasDelJugador.ACCION_DERECHA)
	assert_float(_seguir_el_paso()).is_equal(0.0)
	Input.action_release(ReglasDelJugador.ACCION_DERECHA)
	var mando := InputEventJoypadMotion.new()
	mando.axis = JOY_AXIS_LEFT_X
	mando.axis_value = 1.0
	_entregar(mando.duplicate())
	assert_bool(Input.is_action_pressed(ReglasDelJugador.ACCION_DERECHA)).is_true()
	var giro := _seguir_el_paso()
	mando.axis_value = 0.0
	_entregar(mando)
	assert_float(giro).is_equal(0.0)


func _velocidad() -> Vector3:
	return _jugador.call("_velocidad_horizontal")


func test_con_la_perilla_a_un_costado_el_cuerpo_avanza_sin_correrse() -> void:  # AC-PLY-284
	await _abrir()
	_jugador.set_process(false)
	_llevar_la_perilla(Vector2.RIGHT)
	var velocidad := _velocidad()
	var adelante := -_jugador.global_basis.z
	assert_float(velocidad.dot(adelante)).is_greater(0.0)
	assert_float(velocidad.dot(_jugador.global_basis.x)).is_equal_approx(0.0, 1e-4)


func test_con_la_tecla_sin_el_dedo_el_cuerpo_se_corre_de_lado() -> void:  # AC-PLY-284
	await _abrir()
	_jugador.set_process(false)
	Input.action_press(ReglasDelJugador.ACCION_DERECHA)
	var velocidad := _velocidad()
	assert_float(velocidad.dot(_jugador.global_basis.x)).is_greater(0.0)
	assert_float(velocidad.dot(-_jugador.global_basis.z)).is_equal_approx(0.0, 1e-4)
