## Cuánto abre la vista en cada forma de pantalla, sin una escena.
extends GdUnitTestSuite

## El campo vertical de una cámara cualquiera: lo declara la escena, no esta regla.
const DE_LA_ESCENA := 75.0


func test_en_vertical_el_campo_horizontal_queda_en_el_minimo() -> void:  # AC-PLY-209
	for pantalla: Vector2 in [Vector2(390, 844), Vector2(820, 1180)]:
		var vertical := CampoDeVision.vertical(DE_LA_ESCENA, pantalla)
		assert_float(vertical).is_greater(DE_LA_ESCENA)
		var horizontal := rad_to_deg(
			atan(tan(deg_to_rad(vertical) / 2.0) * pantalla.x / pantalla.y) * 2.0
		)
		assert_float(horizontal).is_equal_approx(CampoDeVision.HORIZONTAL_MINIMO, 0.001)


func test_en_apaisado_y_en_cuadrado_la_vista_no_cambia() -> void:  # AC-PLY-210
	for pantalla: Vector2 in [
		Vector2(844, 390),
		Vector2(1180, 820),
		Vector2(1920, 1080),
		Vector2(1000, 1000),
		Vector2.ZERO,
		Vector2(0, 844),
		Vector2(-1, 844),
	]:
		assert_float(CampoDeVision.vertical(DE_LA_ESCENA, pantalla)).is_equal(DE_LA_ESCENA)


func test_una_vertical_que_ya_alcanza_el_minimo_no_abre_la_vista() -> void:  # AC-PLY-210
	assert_float(CampoDeVision.vertical(DE_LA_ESCENA, Vector2(990, 1000))).is_equal(DE_LA_ESCENA)
