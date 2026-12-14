## El lienzo de Manada: qué diseño toca en cada pantalla y cómo se escala y centra el marco.
extends GdUnitTestSuite


func after_test() -> void:
	AreaSegura.olvidar()


func _marco(con_vertical: bool) -> Control:
	var marco: Control = auto_free(Control.new())
	marco.size = LienzoDeManada.TAMANO_DEL_DISENO
	if con_vertical:
		LienzoDeManada.admitir_vertical(marco)
	add_child(marco)
	return marco


func test_vertical_sale_solo_cuando_es_mas_alto_que_ancho() -> void:
	for pantalla: Vector2 in [Vector2(390, 844), Vector2(820, 1180), Vector2(999, 1000)]:
		assert_vector(LienzoDeManada.tamano_del_diseno(pantalla)).is_equal(
			LienzoDeManada.TAMANO_VERTICAL
		)
	for pantalla: Vector2 in [
		Vector2(844, 390),
		Vector2(1180, 820),
		Vector2(1000, 1000),
		Vector2.ZERO,
		Vector2(0, 844),
		Vector2(390, -1),
	]:
		assert_vector(LienzoDeManada.tamano_del_diseno(pantalla)).is_equal(
			LienzoDeManada.TAMANO_DEL_DISENO
		)


func test_un_marco_con_diseno_vertical_toma_el_tamano_de_cada_orientacion() -> void:
	var marco := _marco(true)
	var pantalla := LienzoDeManada.TAMANO_VERTICAL
	LienzoDeManada.ajustar(marco, pantalla)
	assert_vector(marco.size * marco.scale).is_equal_approx(pantalla, Vector2.ONE * 1e-3)
	assert_float(marco.size.x).is_greater_equal(LienzoDelTelefono.ANCHO)
	assert_vector(marco.position).is_equal(Vector2.ZERO)
	LienzoDeManada.ajustar(marco, LienzoDeManada.TAMANO_DEL_DISENO)
	assert_vector(marco.size).is_equal(LienzoDeManada.TAMANO_DEL_DISENO)
	assert_vector(marco.scale).is_equal(Vector2.ONE)


func test_un_marco_sin_diseno_vertical_sigue_apaisado_y_achicado() -> void:
	var marco := _marco(false)
	var telefono := Vector2(390, 844)
	LienzoDeManada.ajustar(marco, telefono)
	var diseno := LienzoDeManada.TAMANO_DEL_DISENO
	var factor := telefono.x / diseno.x
	assert_vector(marco.size).is_equal(diseno)
	assert_vector(marco.scale).is_equal_approx(Vector2.ONE * factor, Vector2.ONE * 1e-4)
	assert_vector(marco.position).is_equal_approx(
		(telefono - diseno * factor) / 2.0, Vector2.ONE * 1e-3
	)


func test_la_unidad_vertical_sigue_a_la_densidad_y_se_achica_en_un_telefono_angosto() -> void:
	var puntos_del_lienzo := LienzoDelTelefono.ANCHO / LienzoDelTelefono.UNIDADES_POR_PUNTO
	for densidad: float in [1.0, 2.625, 3.0]:
		AreaSegura.simular_densidad(densidad)
		var holgado := Vector2(1.2, 2.4) * puntos_del_lienzo * densidad
		assert_float(LienzoDelTelefono.escala_en(holgado)).is_equal_approx(
			densidad / LienzoDelTelefono.UNIDADES_POR_PUNTO, 1e-4
		)
		var angosto := Vector2(0.8, 1.6) * puntos_del_lienzo * densidad
		assert_float(LienzoDelTelefono.escala_en(angosto)).is_equal_approx(
			angosto.x / LienzoDelTelefono.ANCHO, 1e-4
		)


func test_una_pantalla_sin_tamano_no_rompe() -> void:
	for con_vertical: bool in [true, false]:
		var marco := _marco(con_vertical)
		LienzoDeManada.ajustar(marco, Vector2.ZERO)
		assert_vector(marco.position).is_equal(Vector2.ZERO)


func test_la_lectura_vertical_llega_al_pie_del_telefono() -> void:  # AC-SHF-149
	var telefono := Vector2(390, 844)
	var marco := _marco(true)
	LienzoDeManada.ajustar(marco, telefono)
	assert_float(marco.position.y).is_zero()
	assert_float(marco.size.y).is_equal_approx(telefono.y / marco.scale.y, 1e-3)


func test_la_lectura_apaisada_no_guarda_rastro_de_la_vertical() -> void:  # AC-SHF-149
	var tableta := Vector2(1180, 820)
	var marco := _marco(true)
	var referencia := _marco(true)
	LienzoDeManada.ajustar(marco, Vector2(390, 844))
	LienzoDeManada.ajustar(marco, tableta)
	LienzoDeManada.ajustar(referencia, tableta)
	assert_vector(marco.position).is_equal(referencia.position)
	assert_vector(marco.size).is_equal(referencia.size)
