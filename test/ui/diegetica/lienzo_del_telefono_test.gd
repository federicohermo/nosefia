## La escala del lienzo táctil: una pantalla apaisada con el modo táctil se mide en los mismos
## puntos que la vertical, y una chica achica el lienzo entero antes de cortarlo.
extends GdUnitTestSuite

const M := ModoDeEntrada.Modo
const VERTICAL := Vector2(390, 844)
const APAISADOS: Array[Vector2] = [Vector2(844, 390), Vector2(1180, 820)]
const ESCRITORIO := Vector2(1920, 1080)
## Lo que mide el lado corto de un teléfono más chico que el mínimo, en puntos.
const LADO_CORTO_CHICO := 280.0
const CHICO := Vector2(600, LADO_CORTO_CHICO)
## Los teléfonos apaisados más bajos que siguen con la escala del vertical: su lado corto mide lo
## mínimo o más, aunque el área segura les quite alto. El 863×308 es el navegador en un Edge 40.
const BAJOS: Array[Vector2] = [
	Vector2(667, 375), Vector2(640, 360), Vector2(915, 340), Vector2(640, 320), Vector2(863, 308)
]
const DENSIDAD_DE_TELEFONO := 2.625
## La letra mínima que se lee sin zoom, en puntos.
const LETRA_MINIMA := 16.0

var _detector: DetectorDeModoDeEntrada


func before_test() -> void:
	DetectorDeModoDeEntrada.olvidar()
	_detector = auto_free(DetectorDeModoDeEntrada.new())
	add_child(_detector)


func after_test() -> void:
	LienzoDelTelefono.restaurar_el_borde()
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
	assert_float(chica * LienzoDelTelefono.LADO_TOCABLE).is_less(
		normal * LienzoDelTelefono.LADO_TOCABLE
	)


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
	AreaSegura.olvidar()
	AreaSegura.simular_densidad(DENSIDAD_DE_TELEFONO)
	var fisica := Vector2(863, 308) * DENSIDAD_DE_TELEFONO
	var escala_densa := LienzoDelTelefono.escala_en(fisica)
	assert_float(escala_densa / DENSIDAD_DE_TELEFONO).is_equal_approx(del_vertical, 1e-4)


func test_el_apaisado_de_escritorio_no_cambia() -> void:  # AC-PLY-304
	assert_bool(LienzoDelTelefono.con_diseno_tactil(ESCRITORIO)).is_false()
	var marco := _marco(ESCRITORIO)
	assert_vector(marco.size).is_equal(LienzoDeManada.TAMANO_DEL_DISENO)
	assert_vector(marco.scale).is_equal(Vector2.ONE)
	_detector.preferir(M.TECLADO_Y_MOUSE)
	assert_bool(LienzoDelTelefono.con_diseno_tactil(APAISADOS[0])).is_false()
	assert_vector(_marco(APAISADOS[0]).size).is_equal(LienzoDeManada.TAMANO_DEL_DISENO)


func test_una_grilla_lleva_dos_o_tres_columnas_segun_su_ancho() -> void:  # AC-PLY-307
	var celda := LienzoDelTelefono.ANCHO_MINIMO_DE_LA_CELDA
	var separacion := LienzoDelTelefono.SEPARACION
	var minimas := LienzoDelTelefono.COLUMNAS_MINIMAS
	var maximas := LienzoDelTelefono.COLUMNAS_MAXIMAS
	assert_int(LienzoDelTelefono.columnas_de_la_grilla(0.0)).is_equal(minimas)
	assert_int(LienzoDelTelefono.columnas_de_la_grilla(celda)).is_equal(minimas)
	var para_tres := maximas * celda + (maximas - 1) * separacion
	assert_int(LienzoDelTelefono.columnas_de_la_grilla(para_tres - 1.0)).is_equal(minimas)
	assert_int(LienzoDelTelefono.columnas_de_la_grilla(para_tres)).is_equal(maximas)
	assert_int(LienzoDelTelefono.columnas_de_la_grilla(10.0 * para_tres)).is_equal(maximas)


func test_las_columnas_que_entran_son_las_menos_que_dejan_ver_todo() -> void:  # AC-CFG-083
	var fila := LienzoDelTelefono.LADO_TOCABLE
	var separacion := LienzoDelTelefono.SEPARACION
	var al_pie := fila
	# Ocho filas: en dos columnas son cuatro renglones y lo de abajo a la derecha va debajo; en
	# tres son tres, y la celda libre de la última deja ese lugar.
	var en_dos := 4.0 * fila + 3.0 * separacion + separacion + al_pie
	var en_tres := 3.0 * fila + 2.0 * separacion
	assert_int(LienzoDelTelefono.columnas_que_entran(8, fila, en_dos, al_pie)).is_equal(2)
	assert_int(LienzoDelTelefono.columnas_que_entran(8, fila, en_dos - 1.0, al_pie)).is_equal(3)
	assert_int(LienzoDelTelefono.columnas_que_entran(8, fila, en_tres, al_pie)).is_equal(3)
	assert_int(LienzoDelTelefono.columnas_que_entran(8, fila, en_tres - 1.0, al_pie)).is_zero()


func test_el_borde_de_un_boton_llega_a_un_pixel_con_cada_escala() -> void:  # AC-PLY-308
	for pantalla: Vector2 in APAISADOS + [VERTICAL, CHICO]:
		var escala := LienzoDelTelefono.escala_en(pantalla)
		var borde := LienzoDelTelefono.borde_en(escala)
		assert_float(borde * escala).is_greater_equal(LienzoDelTelefono.PIXELES_DEL_BORDE - 1e-3)
		assert_float((borde - 1) * escala).is_less(LienzoDelTelefono.PIXELES_DEL_BORDE)


func test_ajustar_de_nuevo_no_avisa_al_tema_si_el_borde_no_cambio() -> void:  # AC-PLY-308
	_detector.preferir(M.TACTIL)
	var marco := _marco(APAISADOS[0])
	var estilo := LienzoDelTelefono.TEMA.get_stylebox(&"normal", &"Button") as StyleBoxFlat
	var avisos: Array[int] = [0]
	var contar := func() -> void: avisos[0] += 1
	estilo.changed.connect(contar)
	LienzoDelTelefono.ajustar(marco, APAISADOS[0])
	estilo.changed.disconnect(contar)
	assert_int(avisos[0]).is_equal(0)
