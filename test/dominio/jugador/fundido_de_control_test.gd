## La opacidad de los controles táctiles: entran y salen de a poco, y un control que vuelve a mitad
## del fundido sigue desde donde estaba.
extends GdUnitTestSuite

const DURACION := 0.2


func _fundido() -> FundidoDeControl:
	return FundidoDeControl.new(DURACION, DURACION)


func test_empieza_transparente_y_sin_dibujarse() -> void:  # AC-PLY-287
	var fundido := _fundido()
	assert_float(fundido.opacidad()).is_zero()
	assert_bool(fundido.esta_visible()).is_false()


func test_al_ofrecerse_sube_hasta_opaco_en_su_duracion() -> void:  # AC-PLY-287
	var fundido := _fundido()
	fundido.avanzar(DURACION / 2.0, true)
	assert_float(fundido.opacidad()).is_equal_approx(0.5, 1e-5)
	assert_bool(fundido.esta_visible()).is_true()
	fundido.avanzar(DURACION / 2.0, true)
	assert_float(fundido.opacidad()).is_equal(1.0)
	fundido.avanzar(DURACION * 5.0, true)
	assert_float(fundido.opacidad()).is_equal(1.0)


func test_al_dejar_de_ofrecerse_baja_hasta_apagarse_en_su_duracion() -> void:  # AC-PLY-287
	var fundido := _fundido()
	fundido.avanzar(DURACION, true)
	fundido.avanzar(DURACION / 2.0, false)
	assert_float(fundido.opacidad()).is_equal_approx(0.5, 1e-5)
	assert_bool(fundido.esta_visible()).is_true()
	fundido.avanzar(DURACION / 2.0, false)
	assert_float(fundido.opacidad()).is_zero()
	assert_bool(fundido.esta_visible()).is_false()


func test_si_vuelve_a_mitad_del_fundido_sigue_desde_donde_estaba() -> void:  # AC-PLY-288
	var fundido := _fundido()
	fundido.avanzar(DURACION, true)
	fundido.avanzar(DURACION * 0.3, false)
	var yendose := fundido.opacidad()
	assert_float(yendose).is_between(0.0, 1.0)
	fundido.avanzar(0.0, true)
	assert_float(fundido.opacidad()).is_equal(yendose)
	fundido.avanzar(DURACION * 0.1, true)
	assert_float(fundido.opacidad()).is_equal_approx(yendose + 0.1, 1e-5)


func test_cada_sentido_tiene_su_duracion() -> void:  # AC-PLY-285
	var brillo := FundidoDeControl.new(0.0, DURACION)
	brillo.avanzar(0.001, true)
	assert_float(brillo.opacidad()).is_equal(1.0)
	brillo.avanzar(DURACION / 2.0, false)
	assert_float(brillo.opacidad()).is_equal_approx(0.5, 1e-5)
	brillo.avanzar(DURACION / 2.0, false)
	assert_float(brillo.opacidad()).is_zero()


func test_llenarlo_lo_deja_opaco_y_desde_ahi_se_apaga() -> void:  # AC-PLY-285
	var fundido := _fundido()
	fundido.llenar()
	assert_float(fundido.opacidad()).is_equal(1.0)
	fundido.avanzar(DURACION / 2.0, false)
	assert_float(fundido.opacidad()).is_equal_approx(0.5, 1e-5)


func test_un_tiempo_nulo_es_el_salto() -> void:  # AC-PLY-287
	var seco := FundidoDeControl.new(0.0, 0.0)
	seco.avanzar(0.0, true)
	assert_float(seco.opacidad()).is_equal(1.0)
	seco.avanzar(0.0, false)
	assert_float(seco.opacidad()).is_zero()


func test_las_duraciones_del_dominio_son_cortas_y_positivas() -> void:  # AC-PLY-287, AC-PLY-285
	assert_float(ReglasDelJugador.DURACION_DEL_FUNDIDO).is_greater(0.0)
	assert_float(ReglasDelJugador.DURACION_DEL_FUNDIDO).is_less(0.5)
	assert_float(ReglasDelJugador.DURACION_DEL_BRILLO).is_greater(0.0)
	assert_float(ReglasDelJugador.DURACION_DEL_BRILLO).is_less(1.0)
	assert_int(ReglasDelJugador.VIBRACION_AL_APRETAR_MS).is_greater(0)
	assert_int(ReglasDelJugador.VIBRACION_AL_APRETAR_MS).is_less(100)


func test_vaciarlo_lo_deja_transparente_y_desde_ahi_vuelve_a_entrar() -> void:  # AC-PLY-287
	var fundido := _fundido()
	fundido.llenar()
	fundido.vaciar()
	assert_float(fundido.opacidad()).is_zero()
	assert_bool(fundido.esta_visible()).is_false()
	fundido.avanzar(DURACION / 2.0, true)
	assert_float(fundido.opacidad()).is_equal_approx(0.5, 1e-5)
