## Qué gesto del mouse hace cada botón de acción, según las líneas de la referencia.
extends GdUnitTestSuite

const L := ReferenciaDeControles.Linea
const B := BotonesTactiles.Boton


func _lineas(lineas: Array) -> Array[ReferenciaDeControles.Linea]:
	var valen: Array[ReferenciaDeControles.Linea] = []
	valen.assign(lineas)
	return valen


func test_cada_boton_es_un_gesto_del_mouse() -> void:  # AC-PLY-226
	assert_str(BotonesTactiles.accion(B.AGARRAR)).is_equal(ReglasDeLosObjetos.ACCION_AGARRAR)
	assert_str(BotonesTactiles.accion(B.INTERACTUAR)).is_equal(ReglasDelJugador.ACCION_USAR)
	assert_str(BotonesTactiles.accion(B.EXAMINAR)).is_equal(ReglasDeLosObjetos.ACCION_EXAMINAR)


func test_cada_linea_la_ofrece_el_boton_de_su_clic() -> void:  # AC-PLY-227
	for linea: ReferenciaDeControles.Linea in L.values():
		if linea == L.NINGUNA:
			continue
		var ofrecida := _lineas([linea])
		for boton: BotonesTactiles.Boton in B.values():
			assert_bool(BotonesTactiles.ofrece(boton, ofrecida)).is_equal(
				ReferenciaDeControles.accion(linea) == BotonesTactiles.accion(boton)
			)


func test_sin_lineas_ningun_boton_tiene_que_ofrecer() -> void:  # AC-PLY-229
	for boton: BotonesTactiles.Boton in B.values():
		assert_bool(BotonesTactiles.ofrece(boton, _lineas([]))).is_false()


func test_con_algo_en_la_mano_se_sabe_por_la_linea_de_examinarlo() -> void:  # AC-PLY-229
	assert_bool(BotonesTactiles.con_algo_en_la_mano(_lineas([L.EXAMINAR_LA_MANO]))).is_true()
	assert_bool(BotonesTactiles.con_algo_en_la_mano(_lineas([L.EXAMINAR, L.AGARRAR]))).is_false()
