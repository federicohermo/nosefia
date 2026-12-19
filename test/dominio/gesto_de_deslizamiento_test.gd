extends GdUnitTestSuite


func test_el_gesto_se_decide_por_eje_y_umbral() -> void:  # AC-ACH-016 AC-EMP-120
	var minimo := 100.0
	var izquierda := Vector2(-minimo, 0.0)
	var derecha := Vector2(minimo, 0.0)
	assert_int(GestoDeDeslizamiento.sentido(izquierda, minimo)).is_equal(1)
	assert_int(GestoDeDeslizamiento.sentido(derecha, minimo)).is_equal(-1)
	assert_int(GestoDeDeslizamiento.sentido(izquierda * 0.9, minimo)).is_equal(0)
	assert_int(GestoDeDeslizamiento.sentido(Vector2(-200, 201), minimo)).is_equal(0)
	assert_int(GestoDeDeslizamiento.sentido(Vector2(-200, -199), minimo)).is_equal(1)
