## La espera mínima de la pantalla de carga cuenta el tiempo real y no retrocede ante deltas
## negativos o cero.
extends GdUnitTestSuite


func test_permite_entrar_recien_con_carga_terminada_y_minimo_cumplido() -> void:
	var espera := EsperaDeLaCarga.new()
	assert_bool(espera.puede_entrar()).is_false()
	espera.terminar_carga()
	assert_bool(espera.puede_entrar()).is_false()
	espera.avanzar(EsperaDeLaCarga.MINIMO * 0.5)
	assert_bool(espera.puede_entrar()).is_false()
	espera.avanzar(EsperaDeLaCarga.MINIMO * 0.5)
	assert_bool(espera.puede_entrar()).is_true()


func test_ausencia_mayor_al_minimo_cumple_la_espera_en_un_solo_cuadro() -> void:
	var espera := EsperaDeLaCarga.new()
	espera.terminar_carga()
	espera.avanzar(EsperaDeLaCarga.MINIMO + 5.0)
	assert_bool(espera.puede_entrar()).is_true()


func test_tiempo_no_positivo_no_avanza_ni_descuenta_lo_acumulado() -> void:
	var espera := EsperaDeLaCarga.new()
	espera.terminar_carga()
	espera.avanzar(EsperaDeLaCarga.MINIMO * 0.6)
	espera.avanzar(0.0)
	espera.avanzar(-EsperaDeLaCarga.MINIMO)
	assert_bool(espera.puede_entrar()).is_false()
	espera.avanzar(EsperaDeLaCarga.MINIMO * 0.4)
	assert_bool(espera.puede_entrar()).is_true()
