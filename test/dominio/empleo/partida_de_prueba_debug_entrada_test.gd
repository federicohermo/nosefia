## El parámetro `debug_entrada` de la URL: habilita ENTRADA y la pestaña TÁCTIL en la build web.
extends GdUnitTestSuite


func test_debug_entrada_uno_habilita_el_campo() -> void:  # AC-CFG-098
	var prueba := PartidaDePrueba.desde_busqueda("?debug_entrada=1")
	assert_object(prueba).is_not_null()
	assert_bool(prueba.debug_entrada).is_true()


func test_debug_entrada_con_otro_valor_se_ignora() -> void:  # AC-CFG-098
	for valor: String in ["", "0", "true", "si", "2"]:
		assert_object(PartidaDePrueba.desde_busqueda("?debug_entrada=" + valor)).is_null()


func test_sin_debug_entrada_el_campo_es_falso() -> void:  # AC-CFG-099
	var prueba := PartidaDePrueba.desde_busqueda("?tactil=1")
	assert_object(prueba).is_not_null()
	assert_bool(prueba.debug_entrada).is_false()
	assert_bool(prueba.tactil).is_true()


func test_debug_entrada_junto_con_tactil_activa_los_dos() -> void:  # AC-CFG-099
	var prueba := PartidaDePrueba.desde_busqueda("?debug_entrada=1&tactil=1")
	assert_object(prueba).is_not_null()
	assert_bool(prueba.debug_entrada).is_true()
	assert_bool(prueba.tactil).is_true()
