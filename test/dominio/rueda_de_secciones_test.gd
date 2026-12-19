extends GdUnitTestSuite

const CANTIDAD := 3


func test_siguiente_recorre_todas_y_vuelve_a_la_primera() -> void:  # AC-ACH-016
	var visitadas: Array[int] = []
	var actual := 0
	for _paso: int in CANTIDAD:
		visitadas.append(actual)
		actual = RuedaDeSecciones.siguiente(actual, CANTIDAD)
	assert_array(visitadas).contains_exactly_in_any_order(range(CANTIDAD))
	assert_int(actual).is_equal(0)


func test_anterior_de_la_primera_es_la_ultima() -> void:  # AC-ACH-016
	assert_int(RuedaDeSecciones.anterior(0, CANTIDAD)).is_equal(CANTIDAD - 1)
	assert_int(RuedaDeSecciones.siguiente(CANTIDAD - 1, CANTIDAD)).is_equal(0)


func test_anterior_deshace_a_siguiente_en_cada_seccion() -> void:  # AC-ACH-016
	for seccion: int in CANTIDAD:
		var adelante := RuedaDeSecciones.siguiente(seccion, CANTIDAD)
		assert_int(RuedaDeSecciones.anterior(adelante, CANTIDAD)).is_equal(seccion)
