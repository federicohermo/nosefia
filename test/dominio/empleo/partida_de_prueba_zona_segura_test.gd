## El parámetro `zona_segura` de la URL: simula el área segura de un teléfono en la build web.
extends GdUnitTestSuite


func test_cuatro_numeros_valen_en_las_dos_orientaciones() -> void:
	var prueba := PartidaDePrueba.desde_busqueda("?zona_segura=59,34,0,12")
	assert_bool(prueba.con_zona_segura).is_true()
	assert_vector(prueba.zona_segura_vertical).is_equal(Vector4(59, 34, 0, 12))
	assert_vector(prueba.zona_segura_apaisada).is_equal(Vector4(59, 34, 0, 12))


func test_iphone_toma_la_de_un_iphone_con_isla_en_cada_orientacion() -> void:
	var prueba := PartidaDePrueba.desde_busqueda("?zona_segura=iphone")
	assert_bool(prueba.con_zona_segura).is_true()
	assert_vector(prueba.zona_segura_vertical).is_equal(PartidaDePrueba.ZONA_DEL_IPHONE_VERTICAL)
	assert_vector(prueba.zona_segura_apaisada).is_equal(PartidaDePrueba.ZONA_DEL_IPHONE_APAISADA)
	assert_bool(prueba.zona_segura_vertical == prueba.zona_segura_apaisada).is_false()


func test_una_zona_mal_escrita_se_ignora() -> void:
	for valor: String in ["", "1,2,3", "1,2,3,x", "-1,0,0,0", "iphon", "1,2,3,4,5"]:
		assert_object(PartidaDePrueba.desde_busqueda("?zona_segura=" + valor)).is_null()


func test_sin_zona_no_hay_zona_simulada() -> void:
	assert_bool(PartidaDePrueba.desde_busqueda("?tactil=1").con_zona_segura).is_false()
