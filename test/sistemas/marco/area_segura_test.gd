## El área segura: lo que no tapan la isla, el notch ni el indicador de inicio.
extends GdUnitTestSuite


func after_test() -> void:
	AreaSegura.olvidar()


func test_sin_area_informada_la_pantalla_entera_es_segura() -> void:
	var pantalla := Vector2(390, 844)
	assert_bool(AreaSegura.en(pantalla) == Rect2(Vector2.ZERO, pantalla)).is_true()
	assert_bool(AreaSegura.simulada()).is_false()


func test_la_simulada_recorta_cada_borde_segun_la_orientacion() -> void:
	AreaSegura.simular(Vector4(59, 34, 0, 0), Vector4(0, 21, 59, 59))
	assert_bool(AreaSegura.simulada()).is_true()
	var vertical := AreaSegura.en(Vector2(390, 844))
	assert_vector(vertical.position).is_equal(Vector2(0, 59))
	assert_vector(vertical.end).is_equal(Vector2(390, 844 - 34))
	var apaisada := AreaSegura.en(Vector2(844, 390))
	assert_vector(apaisada.position).is_equal(Vector2(59, 0))
	assert_vector(apaisada.end).is_equal(Vector2(844 - 59, 390 - 21))


func test_olvidar_vuelve_a_la_pantalla_entera() -> void:
	AreaSegura.simular(Vector4(59, 34, 0, 0), Vector4(0, 21, 59, 59))
	AreaSegura.olvidar()
	var pantalla := Vector2(844, 390)
	assert_bool(AreaSegura.en(pantalla) == Rect2(Vector2.ZERO, pantalla)).is_true()


func test_la_zona_de_la_url_se_simula() -> void:
	AreaSegura.simular_la_prueba(PartidaDePrueba.desde_busqueda("?zona_segura=iphone"))
	var vertical := AreaSegura.en(Vector2(390, 844))
	assert_float(vertical.position.y).is_equal(PartidaDePrueba.ZONA_DEL_IPHONE_VERTICAL.x)
	AreaSegura.simular_la_prueba(PartidaDePrueba.desde_busqueda("?tactil=1"))
	assert_bool(AreaSegura.simulada()).is_false()
