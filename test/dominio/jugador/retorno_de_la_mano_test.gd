## Reglas puras del retorno suavizado de las manos, los útiles y la caja.
extends GdUnitTestSuite


func test_retraccion_es_inmediata_y_vuelta_es_suavizada() -> void:
	assert_float(RetornoDeLaMano.siguiente(0.6, 0.25, 0.016)).is_equal_approx(0.25, 0.0001)
	assert_float(RetornoDeLaMano.siguiente(0.6, 0.0, 0.016)).is_equal_approx(0.6, 0.0001)
	var vuelto := RetornoDeLaMano.siguiente(0.2, 0.8, 0.05)
	assert_float(vuelto).is_greater(0.2)
	assert_float(vuelto).is_less(0.8)


func test_siguiente_acotado_admite_cero_y_delta_negativo_coloca_de_inmediato() -> void:
	assert_float(RetornoDeLaMano.siguiente_acotado(0.5, 0.0, 0.016)).is_equal_approx(0.0, 0.0001)
	assert_float(RetornoDeLaMano.siguiente_acotado(0.2, 0.799, -1.0)).is_equal_approx(0.799, 0.0001)
	assert_float(RetornoDeLaMano.siguiente_acotado(0.2, 0.799, 0.0)).is_equal_approx(0.2, 0.0001)
	assert_float(RetornoDeLaMano.siguiente_acotado(0.7, 0.3, 0.016)).is_equal_approx(0.3, 0.0001)
	var vuelto := RetornoDeLaMano.siguiente_acotado(0.2, 0.799, RetornoDeLaMano.TIEMPO_DE_VUELTA)
	assert_float(vuelto).is_greater(0.2)
	assert_float(vuelto).is_less(0.799)


func test_retorno_exponencial_es_independiente_del_delta() -> void:
	var paso := RetornoDeLaMano.TIEMPO_DE_VUELTA * 0.5
	var directo := RetornoDeLaMano.siguiente(0.2, 0.8, paso)
	var medio := RetornoDeLaMano.siguiente(0.2, 0.8, paso * 0.5)
	var doble := RetornoDeLaMano.siguiente(medio, 0.8, paso * 0.5)
	assert_float(doble).is_equal_approx(directo, 0.0001)

	var caja_directo := RetornoDeLaMano.siguiente_acotado(0.1, 0.799, paso)
	var caja_medio := RetornoDeLaMano.siguiente_acotado(0.1, 0.799, paso * 0.5)
	var caja_doble := RetornoDeLaMano.siguiente_acotado(caja_medio, 0.799, paso * 0.5)
	assert_float(caja_doble).is_equal_approx(caja_directo, 0.0001)

	var origen := Vector3(0.1, -0.5, -0.4)
	var meta := Vector3(0.3, -0.3, -0.618)
	var vec_directo := RetornoDeLaMano.acercar(origen, meta, paso)
	var vec_medio := RetornoDeLaMano.acercar(origen, meta, paso * 0.5)
	var vec_doble := RetornoDeLaMano.acercar(vec_medio, meta, paso * 0.5)
	assert_vector(vec_doble).is_equal_approx(vec_directo, Vector3.ONE * 0.0001)
