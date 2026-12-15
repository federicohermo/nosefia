## La escala del lienzo táctil: una pantalla apaisada con el modo táctil se mide en los mismos
## puntos que la vertical, y una chica achica el lienzo entero antes de cortarlo.
extends GdUnitTestSuite

const M := ModoDeEntrada.Modo
const VERTICAL := Vector2(390, 844)
const APAISADOS: Array[Vector2] = [Vector2(844, 390), Vector2(1180, 820)]
const ESCRITORIO := Vector2(1920, 1080)
## Lo que mide el lado corto de un teléfono chico, en puntos.
const LADO_CORTO_CHICO := 320.0
const CHICO := Vector2(640, LADO_CORTO_CHICO)
## Los teléfonos apaisados más bajos que siguen con la escala del vertical: su lado corto mide 360
## puntos o más, aunque el área segura les quite alto.
const BAJOS: Array[Vector2] = [Vector2(667, 375), Vector2(640, 360)]
## La letra mínima que se lee sin zoom, en puntos.
const LETRA_MINIMA := 16.0

var _detector: DetectorDeModoDeEntrada


func before_test() -> void:
	DetectorDeModoDeEntrada.olvidar()
	_detector = auto_free(DetectorDeModoDeEntrada.new())
	add_child(_detector)


func after_test() -> void:
	DetectorDeModoDeEntrada.olvidar()
	AreaSegura.olvidar()


func _marco(pantalla: Vector2) -> Control:
	var marco: Control = auto_free(Control.new())
	marco.size = LienzoDeManada.TAMANO_DEL_DISENO
	LienzoDeManada.admitir_diseno_tactil(marco)
	add_child(marco)
	LienzoDeManada.ajustar(marco, pantalla)
	return marco


func test_el_apaisado_tactil_usa_la_escala_del_vertical() -> void:  # AC-PLY-300
	_detector.preferir(M.TACTIL)
	var del_vertical := LienzoDelTelefono.escala_en(VERTICAL)
	for pantalla: Vector2 in APAISADOS:
		assert_float(LienzoDelTelefono.escala_en(pantalla)).is_equal_approx(del_vertical, 1e-4)
		assert_bool(LienzoDelTelefono.con_diseno_tactil(pantalla)).is_true()
		assert_bool(LienzoDelTelefono.es_apaisada_tactil(pantalla)).is_true()


func test_un_marco_apaisado_tactil_mide_un_punto_como_en_vertical() -> void:  # AC-PLY-301
	_detector.preferir(M.TACTIL)
	for pantalla: Vector2 in APAISADOS:
		var marco := _marco(pantalla)
		var puntos := LienzoDelTelefono.LADO_TOCABLE * marco.scale.y
		var del_vertical := LienzoDelTelefono.LADO_TOCABLE * _marco(VERTICAL).scale.y
		assert_float(puntos).is_equal_approx(del_vertical, 1e-3)
		assert_float(marco.size.x).is_greater(marco.size.y)


func test_una_pantalla_chica_achica_el_lienzo_entero() -> void:  # AC-PLY-300
	_detector.preferir(M.TACTIL)
	var normal := LienzoDelTelefono.escala_en(APAISADOS[0])
	var chica := LienzoDelTelefono.escala_en(CHICO)
	assert_float(chica).is_less(normal)
	assert_float(chica * LienzoDelTelefono.ANCHO).is_less_equal(LADO_CORTO_CHICO + 1e-3)


func test_el_lado_corto_se_mide_en_la_pantalla_y_no_en_el_area_segura() -> void:  # AC-PLY-300
	_detector.preferir(M.TACTIL)
	var del_vertical := LienzoDelTelefono.escala_en(VERTICAL)
	AreaSegura.simular(
		PartidaDePrueba.ZONA_DEL_IPHONE_VERTICAL, PartidaDePrueba.ZONA_DEL_IPHONE_APAISADA
	)
	for pantalla: Vector2 in BAJOS:
		var segura := LienzoDeManada.area_segura(pantalla)
		assert_float(segura.size.y).is_less(minf(pantalla.x, pantalla.y))
		var escala := LienzoDelTelefono.escala_en(pantalla)
		assert_float(escala).is_equal_approx(del_vertical, 1e-4)
		assert_float(LienzoDelTelefono.LETRA_DE_LECTURA * escala).is_greater_equal(LETRA_MINIMA)
		var marco := _marco(pantalla)
		assert_vector(marco.position).is_equal(segura.position)
		assert_float(marco.size.y * marco.scale.y).is_equal_approx(segura.size.y, 1e-3)


func test_el_apaisado_de_escritorio_no_cambia() -> void:  # AC-PLY-304
	assert_bool(LienzoDelTelefono.con_diseno_tactil(ESCRITORIO)).is_false()
	var marco := _marco(ESCRITORIO)
	assert_vector(marco.size).is_equal(LienzoDeManada.TAMANO_DEL_DISENO)
	assert_vector(marco.scale).is_equal(Vector2.ONE)
	_detector.preferir(M.TECLADO_Y_MOUSE)
	assert_bool(LienzoDelTelefono.con_diseno_tactil(APAISADOS[0])).is_false()
	assert_vector(_marco(APAISADOS[0]).size).is_equal(LienzoDeManada.TAMANO_DEL_DISENO)
