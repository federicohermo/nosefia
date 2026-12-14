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


func _de_base(boton: BotonesTactiles.Boton) -> BotonesTactiles.Icono:
	return BotonesTactiles.icono(boton, _lineas([]))


func test_cada_linea_con_icono_propio_lo_pone_en_su_boton() -> void:  # AC-PLY-265
	for linea: ReferenciaDeControles.Linea in BotonesTactiles.ICONOS:
		var ofrecida := _lineas([linea])
		for boton: BotonesTactiles.Boton in B.values():
			var esperado := _de_base(boton)
			if ReferenciaDeControles.accion(linea) == BotonesTactiles.accion(boton):
				esperado = BotonesTactiles.ICONOS[linea]
			elif boton == B.AGARRAR and linea == L.EXAMINAR_LA_MANO:
				esperado = BotonesTactiles.ICONOS[L.DEJAR]
			assert_int(BotonesTactiles.icono(boton, ofrecida)).is_equal(esperado)


func test_sin_icono_propio_queda_el_de_base() -> void:  # AC-PLY-265
	for linea: ReferenciaDeControles.Linea in L.values():
		if linea in BotonesTactiles.ICONOS:
			continue
		for boton: BotonesTactiles.Boton in B.values():
			assert_int(BotonesTactiles.icono(boton, _lineas([linea]))).is_equal(_de_base(boton))


## Una línea nueva tiene que decidir su ícono o entrar en esta lista.
func test_solo_mirar_y_el_primario_generico_van_sin_icono_propio() -> void:  # AC-PLY-265
	var sin_icono: Array = L.values().filter(
		func(linea: ReferenciaDeControles.Linea) -> bool: return linea not in BotonesTactiles.ICONOS
	)
	assert_array(sin_icono).contains_exactly_in_any_order(
		[L.MIRAR, L.INTERACTUAR_PRIMARIO, L.NINGUNA]
	)


func test_cada_icono_es_de_un_solo_boton() -> void:  # AC-PLY-265
	var botones_de: Dictionary = {}
	for linea: ReferenciaDeControles.Linea in BotonesTactiles.ICONOS:
		var icono: BotonesTactiles.Icono = BotonesTactiles.ICONOS[linea]
		botones_de.get_or_add(icono, {})[ReferenciaDeControles.accion(linea)] = true
	assert_array(botones_de.keys()).contains_exactly_in_any_order(BotonesTactiles.Icono.values())
	for botones: Dictionary in botones_de.values():
		assert_int(botones.size()).is_equal(1)


func test_el_de_base_de_agarrar_suelta_con_algo_en_la_mano() -> void:  # AC-PLY-265
	var suelto := BotonesTactiles.icono(B.AGARRAR, _lineas([L.DEJAR]))
	assert_int(suelto).is_not_equal(_de_base(B.AGARRAR))
	var tira := _lineas([L.EXAMINAR_LA_MANO, L.INTERACTUAR_PRIMARIO])
	assert_int(BotonesTactiles.icono(B.AGARRAR, tira)).is_equal(suelto)


func test_con_dos_lineas_cada_boton_toma_la_de_su_gesto() -> void:  # AC-PLY-265
	var ambas := _lineas([L.EXAMINAR, L.ABRIR, L.SACAR_PRODUCTO])
	for linea: ReferenciaDeControles.Linea in ambas:
		for boton: BotonesTactiles.Boton in B.values():
			if ReferenciaDeControles.accion(linea) == BotonesTactiles.accion(boton):
				assert_int(BotonesTactiles.icono(boton, ambas)).is_equal(
					BotonesTactiles.ICONOS[linea]
				)
