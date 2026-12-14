## Lo que el dedo siente al tocar los controles: el brillo que sobresale y se apaga de a poco, la
## vibración, y el fundido con que entran y salen. El tiempo avanza a mano, así los casos no
## dependen de cuánto tarda cada cuadro.
extends "res://test/escenas/local_tactil.gd"

const DESLIZAR := &"Deslizar"


## El brillo de un botón: su opacidad si se dibuja, y cero si no.
func _brillo(nombre: StringName) -> float:
	var halo := _control(nombre).get_node("Brillo") as Panel
	return halo.modulate.a if halo.visible else 0.0


## Cuánto sobresale el brillo del borde del botón.
func _alcance_del_brillo(nombre: StringName) -> float:
	var estilo := (_control(nombre).get_node("Brillo") as Panel).get_theme_stylebox(&"panel")
	var plano := estilo as StyleBoxFlat
	return plano.get_expand_margin(SIDE_LEFT) + float(plano.shadow_size)


## El tiempo pasa sin esperar cuadros.
func _pasar(segundos: float) -> void:
	_controles.call("_process", segundos)


## Un botón de acción a la vista: el balde en la mira ofrece Agarrar/Soltar.
func _ofrecer_agarrar() -> void:
	await _enfocar(_balde)
	_asentar_los_fundidos()


## Sin nada en la mira ni en la mano, Agarrar/Soltar deja de ofrecerse, y se publica sin esperar.
func _dejar_de_ofrecer_agarrar() -> void:
	_jugador.set("_enfocado", null)
	_jugador.call("_publicar_la_referencia")


func _opacidad(nombre: StringName) -> float:
	return _control(nombre).modulate.a


func test_el_boton_apretado_brilla_por_fuera_del_dedo() -> void:  # AC-PLY-285
	await _abrir()
	await _ofrecer_agarrar()
	for nombre: StringName in [ControlesTactiles.AGARRAR, ControlesTactiles.AGACHARSE]:
		assert_float(_brillo(nombre)).is_zero()
		_dedo(0, _centro(nombre), true)
		await _cuadros()
		assert_float(_brillo(nombre)).is_greater_equal(0.5)
		assert_float(_alcance_del_brillo(nombre)).is_greater(0.0)
		_dedo(0, _centro(nombre), false)
		_pasar(ReglasDelJugador.DURACION_DEL_BRILLO * 2.0)
		assert_float(_brillo(nombre)).is_zero()


func test_la_pausa_tambien_brilla() -> void:  # AC-PLY-285
	await _abrir()
	var nombre := ControlesTactiles.SALIDA
	_dedo(0, _centro(nombre), true)
	await _cuadros()
	assert_float(_brillo(nombre)).is_greater_equal(0.5)
	assert_float(_alcance_del_brillo(nombre)).is_greater(0.0)
	_dedo(0, _centro(nombre), false)


func test_el_celular_tambien_brilla() -> void:  # AC-PLY-285
	await _abrir()
	_dedo(0, _centro(ControlesTactiles.CELULAR), true)
	await _cuadros()
	assert_float(_brillo(ControlesTactiles.CELULAR)).is_greater_equal(0.5)
	assert_float(_alcance_del_brillo(ControlesTactiles.CELULAR)).is_greater(0.0)


func test_al_soltar_el_brillo_se_apaga_de_a_poco() -> void:  # AC-PLY-285
	await _abrir()
	var nombre := ControlesTactiles.AGACHARSE
	_dedo(0, _centro(nombre), true)
	await _cuadros()
	var apretado := _brillo(nombre)
	_dedo(0, _centro(nombre), false)
	_pasar(ReglasDelJugador.DURACION_DEL_BRILLO / 2.0)
	assert_float(_brillo(nombre)).is_between(0.05, apretado - 0.05)
	_pasar(ReglasDelJugador.DURACION_DEL_BRILLO)
	assert_float(_brillo(nombre)).is_zero()


func test_un_toque_de_un_solo_cuadro_deja_su_brillo() -> void:  # AC-PLY-285
	await _abrir()
	var nombre := ControlesTactiles.AGACHARSE
	_dedo(0, _centro(nombre), true)
	_dedo(0, _centro(nombre), false)
	_pasar(ReglasDelJugador.DURACION_DEL_BRILLO / 4.0)
	assert_float(_brillo(nombre)).is_greater(0.5)


func test_al_apretar_vibra_una_vez_con_la_duracion_del_dominio() -> void:  # AC-PLY-286
	await _abrir()
	var pedidas: Array[int] = []
	_controles.set("_vibrar", func(milisegundos: int) -> void: pedidas.append(milisegundos))
	await _tocar(ControlesTactiles.AGACHARSE)
	assert_array(pedidas).is_equal([ReglasDelJugador.VIBRACION_AL_APRETAR_MS])


func test_sin_vibracion_en_el_navegador_apretar_funciona_igual() -> void:  # AC-PLY-286
	await _abrir()
	var control: ControlDelJugador = _jugador.get("_control")
	await _tocar(ControlesTactiles.AGACHARSE)
	await _cuadros()
	assert_bool(control.get("_agachado")).is_true()


func test_un_boton_que_deja_de_ofrecerse_se_funde_y_luego_se_oculta() -> void:  # AC-PLY-287
	await _abrir()
	await _ofrecer_agarrar()
	var nombre := ControlesTactiles.AGARRAR
	assert_float(_opacidad(nombre)).is_equal(1.0)
	_dejar_de_ofrecer_agarrar()
	_pasar(ReglasDelJugador.DURACION_DEL_FUNDIDO / 2.0)
	assert_bool(_control(nombre).visible).is_true()
	assert_float(_opacidad(nombre)).is_between(0.1, 0.9)
	_pasar(ReglasDelJugador.DURACION_DEL_FUNDIDO)
	assert_bool(_control(nombre).visible).is_false()


func test_un_boton_que_empieza_a_ofrecerse_entra_con_un_fundido() -> void:  # AC-PLY-287
	await _abrir()
	var nombre := ControlesTactiles.AGARRAR
	assert_bool(_control(nombre).visible).is_false()
	_jugador.set("_enfocado", _balde)
	_jugador.call("_publicar_la_referencia")
	_pasar(ReglasDelJugador.DURACION_DEL_FUNDIDO / 2.0)
	assert_bool(_control(nombre).visible).is_true()
	assert_float(_opacidad(nombre)).is_between(0.1, 0.9)
	_pasar(ReglasDelJugador.DURACION_DEL_FUNDIDO)
	assert_float(_opacidad(nombre)).is_equal(1.0)


func test_el_joystick_flotante_se_funde_al_apoyar_y_al_soltar() -> void:  # AC-PLY-287
	await _abrir()
	var aro := _control(ControlesTactiles.JOYSTICK)
	_dedo(0, _punto_del_joystick(), true)
	_pasar(ReglasDelJugador.DURACION_DEL_FUNDIDO / 2.0)
	assert_float(aro.modulate.a).is_between(0.1, 0.9)
	_pasar(ReglasDelJugador.DURACION_DEL_FUNDIDO)
	assert_float(aro.modulate.a).is_equal(1.0)
	_dedo(0, _punto_del_joystick(), false)
	_pasar(ReglasDelJugador.DURACION_DEL_FUNDIDO / 2.0)
	assert_bool(aro.visible).is_true()
	assert_float(aro.modulate.a).is_between(0.1, 0.9)
	_pasar(ReglasDelJugador.DURACION_DEL_FUNDIDO)
	assert_bool(aro.visible).is_false()


func test_la_indicacion_de_deslizar_se_funde_al_irse() -> void:  # AC-PLY-287
	await _abrir()
	var pista := _control(DESLIZAR)
	_asentar_los_fundidos()
	assert_float(pista.modulate.a).is_equal(1.0)
	var recorrido := Vector2(60, 0)
	var desde := _punto_de_la_mirada()
	_dedo(0, desde, true)
	_arrastrar(0, desde, desde + recorrido)
	_dedo(0, desde + recorrido, false)
	_pasar(ReglasDelJugador.DURACION_DEL_FUNDIDO / 2.0)
	assert_bool(pista.visible).is_true()
	assert_float(pista.modulate.a).is_between(0.1, 0.9)
	_pasar(ReglasDelJugador.DURACION_DEL_FUNDIDO)
	assert_bool(pista.visible).is_false()


func test_un_boton_que_se_va_no_recibe_toques() -> void:  # AC-PLY-288
	await _abrir()
	await _ofrecer_agarrar()
	var nombre := ControlesTactiles.AGARRAR
	_dejar_de_ofrecer_agarrar()
	_pasar(ReglasDelJugador.DURACION_DEL_FUNDIDO / 2.0)
	assert_bool(_control(nombre).visible).is_true()
	_dedo(0, _centro(nombre), true)
	assert_array((_controles.get("_dedos") as Dictionary).values()).not_contains([nombre])
	assert_dict(_controles.get("_apretadas")).is_empty()
	_dedo(0, _centro(nombre), false)


func test_si_vuelve_a_ofrecerse_a_mitad_del_fundido_sigue_desde_ahi() -> void:  # AC-PLY-288
	await _abrir()
	await _ofrecer_agarrar()
	var nombre := ControlesTactiles.AGARRAR
	_dejar_de_ofrecer_agarrar()
	_pasar(ReglasDelJugador.DURACION_DEL_FUNDIDO / 2.0)
	var yendose := _opacidad(nombre)
	_jugador.set("_enfocado", _balde)
	_jugador.call("_publicar_la_referencia")
	_pasar(0.0)
	assert_float(_opacidad(nombre)).is_equal_approx(yendose, 1e-4)
	_pasar(ReglasDelJugador.DURACION_DEL_FUNDIDO / 4.0)
	assert_float(_opacidad(nombre)).is_greater(yendose)
	assert_float(_opacidad(nombre)).is_less(1.0)
	_dedo(0, _centro(nombre), true)
	assert_array((_controles.get("_dedos") as Dictionary).values()).contains([nombre])
	_dedo(0, _centro(nombre), false)
