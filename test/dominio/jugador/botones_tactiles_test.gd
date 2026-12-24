## Qué gesto del mouse hace cada botón de acción, según las líneas de la referencia.
extends GdUnitTestSuite

const L := ReferenciaDeControles.Linea
const B := BotonesTactiles.Boton
const F := ReferenciaDeControles.Familia
const I := BotonesTactiles.Icono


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


## El botón que hace el gesto de `linea`.
func _boton_de(linea: ReferenciaDeControles.Linea) -> BotonesTactiles.Boton:
	for boton: BotonesTactiles.Boton in B.values():
		if BotonesTactiles.accion(boton) == ReferenciaDeControles.accion(linea):
			return boton
	return B.AGARRAR


func _icono(
	linea: ReferenciaDeControles.Linea,
	mano: ReferenciaDeControles.Familia = F.NINGUNA,
	mira: ReferenciaDeControles.Familia = F.NINGUNA
) -> BotonesTactiles.Icono:
	return BotonesTactiles.icono(_boton_de(linea), _lineas([linea]), mano, mira)


func _de(familia: ReferenciaDeControles.Familia) -> BotonesTactiles.Icono:
	return BotonesTactiles.ICONOS[familia]


func test_cada_linea_toma_el_icono_de_lo_que_usa() -> void:  # AC-PLY-265
	var mano := F.CAJA
	var mira := F.PAPEL
	var esperados := {
		L.DEJAR: _de(mano),
		L.LLENAR: _de(mano),
		L.VACIAR: _de(mano),
		L.MOJAR: _de(mano),
		L.MOJAR_PRIMARIO: _de(mano),
		L.METER: _de(mano),
		L.LIMPIAR: _de(mano),
		L.INTERACTUAR_PRIMARIO: _de(mano),
		L.AGARRAR: _de(mira),
		L.ABRIR: _de(mira),
		L.CERRAR: _de(mira),
		L.MIRAR: _de(mira),
		L.HABLAR: _de(mira),
		L.VERTIR: _de(mira),
		L.INTERACTUAR: _de(mira),
		L.SACAR_PRODUCTO: _de(F.PRODUCTO),
		L.METER_PRODUCTO: _de(F.PRODUCTO),
		L.ENTREGAR: I.ENTREGAR,
		L.EXAMINAR: I.OJO,
		L.EXAMINAR_LA_MANO: I.OJO,
		L.VOLVER: I.VOLVER,
	}
	var todas: Array = L.values().filter(
		func(linea: ReferenciaDeControles.Linea) -> bool: return linea != L.NINGUNA
	)
	assert_array(esperados.keys()).contains_exactly_in_any_order(todas)
	for linea: ReferenciaDeControles.Linea in esperados:
		assert_int(_icono(linea, mano, mira)).is_equal(esperados[linea])


func test_con_dos_lineas_cada_boton_toma_la_de_su_gesto() -> void:  # AC-PLY-265
	var ambas := _lineas([L.EXAMINAR, L.ABRIR, L.SACAR_PRODUCTO])
	for linea: ReferenciaDeControles.Linea in ambas:
		var sola := _icono(linea, F.NINGUNA, F.CAJA)
		var junta := BotonesTactiles.icono(_boton_de(linea), ambas, F.NINGUNA, F.CAJA)
		assert_int(junta).is_equal(sola)


func test_cada_familia_tiene_un_icono_que_la_distingue() -> void:  # AC-PLY-277
	assert_array(BotonesTactiles.ICONOS.keys()).contains_exactly_in_any_order(F.values())
	var sin_dibujo_propio := [F.NINGUNA, F.OTRO, F.APARATO]
	var propios: Dictionary = {}
	for familia: ReferenciaDeControles.Familia in F.values():
		if familia in sin_dibujo_propio:
			assert_int(_de(familia)).is_equal(I.MANO)
		else:
			propios[_de(familia)] = true
	assert_int(propios.size()).is_equal(F.size() - sin_dibujo_propio.size())


func test_la_herramienta_conserva_su_icono_en_todas_sus_acciones() -> void:  # AC-PLY-275
	for util: ReferenciaDeControles.Familia in [F.BALDE, F.MOPA]:
		assert_int(_icono(L.AGARRAR, F.NINGUNA, util)).is_equal(_de(util))
		assert_int(_icono(L.DEJAR, util)).is_equal(_de(util))
	assert_int(_icono(L.LLENAR, F.BALDE)).is_equal(_de(F.BALDE))
	assert_int(_icono(L.VACIAR, F.BALDE)).is_equal(_de(F.BALDE))
	assert_int(_icono(L.VERTIR, F.PRODUCTO, F.BALDE)).is_equal(_de(F.BALDE))
	assert_int(_icono(L.LIMPIAR, F.MOPA)).is_equal(_de(F.MOPA))
	# Con la mopa sobre el balde (vacío o con agua), gana la de la mano.
	assert_int(_icono(L.METER, F.MOPA, F.BALDE)).is_equal(_de(F.MOPA))
	assert_int(_icono(L.MOJAR, F.MOPA, F.BALDE)).is_equal(_de(F.MOPA))
	assert_int(_icono(L.DEJAR, F.PRODUCTO, F.BALDE)).is_equal(_de(F.PRODUCTO))


func test_la_persona_es_el_globo_salvo_al_entregar() -> void:  # AC-PLY-276
	for mano: ReferenciaDeControles.Familia in F.values():
		assert_int(_icono(L.HABLAR, mano, F.PERSONA)).is_equal(I.GLOBO)
		assert_int(_icono(L.ENTREGAR, mano, F.PERSONA)).is_equal(I.ENTREGAR)
		# Mientras la conversación espera el clic, la referencia está vacía.
		var sin_lineas := BotonesTactiles.icono(B.AGARRAR, _lineas([]), mano, F.PERSONA)
		assert_int(sin_lineas).is_equal(I.GLOBO)


func test_un_objeto_tiene_un_solo_icono_al_agarrarlo_y_al_dejarlo() -> void:  # AC-PLY-277
	for objeto: ReferenciaDeControles.Familia in [F.CAJA, F.PRODUCTO, F.PAPEL, F.BOLSA, F.OTRO]:
		assert_int(_icono(L.AGARRAR, F.NINGUNA, objeto)).is_equal(_icono(L.DEJAR, objeto))


func test_frente_al_lector_el_producto_da_el_lector() -> void:  # AC-PLY-278
	assert_int(_icono(L.INTERACTUAR_PRIMARIO, F.PRODUCTO, F.LECTOR)).is_equal(I.LECTOR)


func test_abrir_y_cerrar_dan_el_icono_de_lo_que_se_abre() -> void:  # AC-PLY-279
	for abierto: ReferenciaDeControles.Familia in [F.PUERTA, F.PAPEL, F.BOLSA, F.NINGUNA]:
		for linea: ReferenciaDeControles.Linea in [L.ABRIR, L.CERRAR]:
			assert_int(_icono(linea, F.CAJA, abierto)).is_equal(_de(abierto))
			assert_bool(_icono(linea, F.CAJA, abierto) == I.PUERTA).is_equal(abierto == F.PUERTA)


func test_tirar_muestra_lo_que_se_tira_y_accionar_lo_accionado() -> void:  # AC-PLY-280
	for recibe: ReferenciaDeControles.Familia in [F.BOLSA, F.NINGUNA]:
		assert_int(_icono(L.INTERACTUAR_PRIMARIO, F.PAPEL, recibe)).is_equal(_de(F.PAPEL))
		assert_int(_icono(L.INTERACTUAR_PRIMARIO, F.NINGUNA, recibe)).is_equal(_de(recibe))
	for accionado: ReferenciaDeControles.Familia in [F.APARATO, F.PUERTA, F.LECTOR]:
		assert_int(_icono(L.INTERACTUAR_PRIMARIO, F.BALDE, accionado)).is_equal(_de(accionado))


func test_examinar_es_el_ojo_o_volver_con_cualquier_objeto() -> void:  # AC-PLY-265
	for familia: ReferenciaDeControles.Familia in F.values():
		assert_int(_icono(L.EXAMINAR, familia, familia)).is_equal(I.OJO)
		assert_int(_icono(L.VOLVER, familia, familia)).is_equal(I.VOLVER)
