## La inercia del arrastre del celular: cuánto sigue el contenido después de soltar.
extends GdUnitTestSuite

const CUADRO := 1.0 / 60.0


## Un dedo que baja `paso` en cada cuadro y suelta en movimiento.
func _soltada(paso: float, quieto: float = 0.0) -> InerciaDelArrastre:
	var inercia := InerciaDelArrastre.new()
	for cuadro: int in 12:
		inercia.anotar(paso, cuadro * CUADRO)
	inercia.soltar(11 * CUADRO + quieto)
	return inercia


func _pasos(inercia: InerciaDelArrastre) -> Array[float]:
	var pasos: Array[float] = []
	for _cuadro: int in 60:
		if not inercia.en_curso():
			break
		pasos.append(inercia.avanzar(CUADRO))
	return pasos


func test_sigue_en_el_mismo_sentido_frena_y_queda_quieta() -> void:  # AC-INV-245
	for paso: float in [8.0, -8.0]:
		var inercia := _soltada(paso)
		assert_bool(inercia.en_curso()).is_true()
		var pasos := _pasos(inercia)
		assert_bool(inercia.en_curso()).is_false()
		assert_float(pasos.size() * CUADRO).is_less(0.5)
		assert_int(pasos.size()).is_greater(1)
		for i: int in pasos.size():
			assert_float(pasos[i] * signf(paso)).is_greater(0.0)
			if i > 0:
				assert_float(absf(pasos[i])).is_less_equal(absf(pasos[i - 1]) + 0.001)


func test_un_dedo_quieto_antes_de_soltar_no_deja_inercia() -> void:  # AC-INV-245
	assert_bool(_soltada(8.0, 0.2).en_curso()).is_false()


func test_la_velocidad_tiene_un_tope() -> void:  # AC-INV-245
	var recorrido := 0.0
	for paso: float in _pasos(_soltada(10000.0)):
		recorrido += paso
	var tope := InerciaDelArrastre.VELOCIDAD_MAXIMA
	assert_float(recorrido).is_less_equal(tope * tope / (2.0 * InerciaDelArrastre.FRENADO) + 0.5)


func test_un_cuadro_largo_no_la_hace_volver() -> void:  # AC-INV-245
	var inercia := _soltada(8.0)
	assert_float(inercia.avanzar(10.0)).is_greater(0.0)
	assert_bool(inercia.en_curso()).is_false()
	assert_float(inercia.avanzar(CUADRO)).is_equal(0.0)


func test_detenerla_la_frena_y_olvida_el_recorrido() -> void:  # AC-INV-245
	var inercia := _soltada(8.0)
	inercia.detener()
	assert_bool(inercia.en_curso()).is_false()
	assert_float(inercia.avanzar(CUADRO)).is_equal(0.0)
	inercia.soltar(12 * CUADRO)
	assert_bool(inercia.en_curso()).is_false()
