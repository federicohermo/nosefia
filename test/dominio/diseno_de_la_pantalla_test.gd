## El diseño que le toca a una pantalla: vertical, apaisado táctil o apaisado de escritorio.
extends GdUnitTestSuite

const D := DisenoDeLaPantalla.Diseno


func test_una_pantalla_mas_alta_que_ancha_es_vertical_con_o_sin_modo_tactil() -> void:  # AC-PLY-300
	for pantalla: Vector2 in [Vector2(390, 844), Vector2(820, 1180), Vector2(999, 1000)]:
		for tactil: bool in [false, true]:
			assert_int(DisenoDeLaPantalla.de(pantalla, tactil)).is_equal(D.VERTICAL)


func test_en_apaisado_el_modo_tactil_decide_entre_los_dos() -> void:  # AC-PLY-300
	for pantalla: Vector2 in [Vector2(844, 390), Vector2(1180, 820), Vector2(1920, 1080)]:
		assert_int(DisenoDeLaPantalla.de(pantalla, true)).is_equal(D.APAISADO_TACTIL)
		assert_int(DisenoDeLaPantalla.de(pantalla, false)).is_equal(D.APAISADO_DE_ESCRITORIO)


func test_una_pantalla_cuadrada_cuenta_como_apaisada() -> void:  # AC-PLY-300
	assert_int(DisenoDeLaPantalla.de(Vector2(800, 800), true)).is_equal(D.APAISADO_TACTIL)
	assert_int(DisenoDeLaPantalla.de(Vector2(800, 800), false)).is_equal(D.APAISADO_DE_ESCRITORIO)


func test_una_pantalla_sin_medida_es_de_escritorio() -> void:  # AC-PLY-300
	for pantalla: Vector2 in [Vector2.ZERO, Vector2(0, 844), Vector2(390, -1), Vector2(-1, 5)]:
		assert_int(DisenoDeLaPantalla.de(pantalla, true)).is_equal(D.APAISADO_DE_ESCRITORIO)


func test_el_vertical_y_el_apaisado_tactil_son_el_diseno_tactil() -> void:  # AC-PLY-300
	assert_bool(DisenoDeLaPantalla.es_tactil(D.VERTICAL)).is_true()
	assert_bool(DisenoDeLaPantalla.es_tactil(D.APAISADO_TACTIL)).is_true()
	assert_bool(DisenoDeLaPantalla.es_tactil(D.APAISADO_DE_ESCRITORIO)).is_false()
