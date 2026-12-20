## La mopa arranca en el balde vacío; meterla no rechaza ni cambia su humedad, y bloquea el balde.
extends GdUnitTestSuite


func test_piso_de_cada_jornada_arranca_con_la_mopa_en_el_balde_vacio() -> void:  # AC-CLN-080
	for jornada in range(
		ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA - 1,
		ReglasDeLaPartida.PRIMERA_JORNADA + ReglasDeLaPartida.JORNADAS_DE_LA_PARTIDA
	):
		var piso := PisoDelLocal.de_la_jornada(jornada)
		assert_bool(piso.balde().tiene_mopa()).is_true()
		assert_bool(piso.balde().tiene_agua()).is_false()
		assert_bool(piso.mopa().esta_mojada()).is_false()


# AC-CLN-081 AC-CLN-022
func test_meter_mopa_en_balde_vacio_conserva_humedad_y_no_rechaza() -> void:
	var piso := PisoDelLocal.de_la_jornada(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA)
	assert_bool(piso.sacar_mopa()).is_true()
	assert_bool(piso.balde().tiene_mopa()).is_false()
	(
		assert_int(piso.usar(ReglasDeLaLimpieza.ID_DE_LA_MOPA, ReglasDeLaLimpieza.ID_DEL_BALDE))
		. is_equal(PisoDelLocal.MOPA_GUARDADA)
	)
	assert_bool(piso.balde().tiene_mopa()).is_true()
	assert_bool(piso.mopa().esta_mojada()).is_false()
	# Mopa mojada metida en balde vacío conserva su humedad y su carga.
	assert_bool(piso.sacar_mopa()).is_true()
	piso.mopa().enjuagar()
	piso.mopa().desgastar(3.0, 0.0)
	var carga := piso.mopa().carga_restante()
	assert_bool(piso.mopa().esta_mojada()).is_true()
	(
		assert_int(piso.usar(ReglasDeLaLimpieza.ID_DE_LA_MOPA, ReglasDeLaLimpieza.ID_DEL_BALDE))
		. is_equal(PisoDelLocal.MOPA_GUARDADA)
	)
	assert_bool(piso.balde().tiene_mopa()).is_true()
	assert_int(piso.mopa().agua()).is_equal(ReglasDeLaLimpieza.Agua.LIMPIA)
	assert_float(piso.mopa().carga_restante()).is_equal(carga)
	# Usar mopa sobre balde que ya la tiene adentro devuelve SIN_EFECTO.
	(
		assert_int(piso.usar(ReglasDeLaLimpieza.ID_DE_LA_MOPA, ReglasDeLaLimpieza.ID_DEL_BALDE))
		. is_equal(ReglasDeLaLimpieza.Resultado.SIN_EFECTO)
	)


func test_meter_dos_veces_seguidas_no_cambia_estado() -> void:  # AC-CLN-081
	var balde := Balde.new()
	assert_bool(balde.meter_mopa()).is_true()
	assert_bool(balde.tiene_mopa()).is_true()
	assert_bool(balde.meter_mopa()).is_false()
	assert_bool(balde.tiene_mopa()).is_true()


func test_mojar_en_balde_con_agua_no_la_mete() -> void:  # AC-CLN-081 AC-CLN-022
	var piso := PisoDelLocal.de_la_jornada(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA)
	piso.sacar_mopa()
	(
		assert_int(piso.usar(ReglasDeLaLimpieza.ID_DEL_BALDE, ReglasDeLaLimpieza.ID_DEL_LAVATORIO))
		. is_equal(ReglasDeLaLimpieza.Resultado.BALDE_LLENADO)
	)
	(
		assert_int(piso.usar(ReglasDeLaLimpieza.ID_DE_LA_MOPA, ReglasDeLaLimpieza.ID_DEL_BALDE))
		. is_equal(ReglasDeLaLimpieza.Resultado.MOPA_MOJADA)
	)
	assert_bool(piso.balde().tiene_mopa()).is_false()
	assert_bool(piso.balde().meter_mopa()).is_false()
	assert_int(piso.mopa().agua()).is_equal(ReglasDeLaLimpieza.Agua.LIMPIA)
	# Con agua teñida tampoco la mete: la moja con el jabón.
	assert_int(piso.usar(&"jabon_amarillo", ReglasDeLaLimpieza.ID_DEL_BALDE)).is_equal(
		ReglasDeLaLimpieza.Resultado.BALDE_TENIDO
	)
	(
		assert_int(piso.usar(ReglasDeLaLimpieza.ID_DE_LA_MOPA, ReglasDeLaLimpieza.ID_DEL_BALDE))
		. is_equal(ReglasDeLaLimpieza.Resultado.MOPA_MOJADA)
	)
	assert_bool(piso.balde().tiene_mopa()).is_false()
	assert_int(piso.mopa().agua()).is_equal(ReglasDeLaLimpieza.Agua.AMARILLO)


func test_con_la_mopa_adentro_no_se_llena_ni_tine_ni_vacia() -> void:  # AC-CLN-082
	var piso := PisoDelLocal.de_la_jornada(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA)
	assert_bool(piso.balde().tiene_mopa()).is_true()
	(
		assert_int(piso.usar(ReglasDeLaLimpieza.ID_DEL_BALDE, ReglasDeLaLimpieza.ID_DEL_LAVATORIO))
		. is_equal(ReglasDeLaLimpieza.Resultado.SIN_EFECTO)
	)
	assert_bool(piso.balde().tiene_agua()).is_false()
	assert_int(piso.usar(&"jabon_rosa", ReglasDeLaLimpieza.ID_DEL_BALDE)).is_equal(
		ReglasDeLaLimpieza.Resultado.SIN_EFECTO
	)
	assert_bool(piso.balde().tiene_agua()).is_false()
	(
		assert_int(piso.usar(ReglasDeLaLimpieza.ID_DEL_BALDE, ReglasDeLaLimpieza.ID_DEL_INODORO))
		. is_equal(ReglasDeLaLimpieza.Resultado.SIN_EFECTO)
	)
	assert_bool(piso.balde().tiene_agua()).is_false()
	assert_bool(piso.balde().tiene_mopa()).is_true()


func test_sacar_la_mopa_devuelve_llenar_tenir_y_vaciar() -> void:  # AC-CLN-083
	var piso := PisoDelLocal.de_la_jornada(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA)
	assert_bool(piso.sacar_mopa()).is_true()
	assert_bool(piso.sacar_mopa()).is_false()
	(
		assert_int(piso.usar(ReglasDeLaLimpieza.ID_DEL_BALDE, ReglasDeLaLimpieza.ID_DEL_LAVATORIO))
		. is_equal(ReglasDeLaLimpieza.Resultado.BALDE_LLENADO)
	)
	assert_int(piso.usar(&"jabon_azul", ReglasDeLaLimpieza.ID_DEL_BALDE)).is_equal(
		ReglasDeLaLimpieza.Resultado.BALDE_TENIDO
	)
	(
		assert_int(piso.usar(ReglasDeLaLimpieza.ID_DEL_BALDE, ReglasDeLaLimpieza.ID_DEL_INODORO))
		. is_equal(ReglasDeLaLimpieza.Resultado.BALDE_VACIADO)
	)
	assert_bool(piso.balde().tiene_agua()).is_false()


# AC-PLY-014 AC-PLY-084 AC-PLY-309
func test_uso_y_referencia_distinguen_balde_vacio_y_con_agua() -> void:
	var piso := PisoDelLocal.de_la_jornada(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA)
	var mopa := ReglasDeLaLimpieza.ID_DE_LA_MOPA
	var balde := ReglasDeLaLimpieza.ID_DEL_BALDE
	assert_int(piso.efecto(mopa, balde)).is_equal(Uso.Efecto.GUARDAR)
	var ctx_vacio := ReferenciaDeControles.contexto_del_uso(piso.efecto(mopa, balde))
	assert_int(ctx_vacio.primario).is_equal(ReferenciaDeControles.Linea.METER)
	assert_int(ctx_vacio.primario).is_not_equal(ReferenciaDeControles.Linea.MOJAR)
	assert_int(ctx_vacio.primario).is_not_equal(ReferenciaDeControles.Linea.DEJAR)
	assert_int(ctx_vacio.ruta_primaria).is_equal(ReferenciaDeControles.Ruta.PEDIR_USO)
	piso.sacar_mopa()
	piso.balde().llenar()
	assert_int(piso.efecto(mopa, balde)).is_equal(Uso.Efecto.MOJAR)
	var ctx_agua := ReferenciaDeControles.contexto_del_uso(piso.efecto(mopa, balde))
	assert_int(ctx_agua.primario).is_equal(ReferenciaDeControles.Linea.MOJAR)
	assert_int(ctx_agua.ruta_primaria).is_equal(ReferenciaDeControles.Ruta.PEDIR_USO)
	assert_int(piso.efecto(mopa, ReglasDeLaLimpieza.ID_DEL_INODORO)).is_equal(Uso.Efecto.ENJUAGAR)
	(
		assert_int(
			(
				ReferenciaDeControles
				. contexto_del_uso(piso.efecto(mopa, ReglasDeLaLimpieza.ID_DEL_INODORO))
				. primario
			)
		)
		. is_equal(ReferenciaDeControles.Linea.MOJAR)
	)
	(
		assert_int(
			(
				ReferenciaDeControles
				. contexto_del_uso(Uso.resolver_con_balde(Uso.Efecto.MOJAR, false))
				. primario
			)
		)
		. is_equal(ReferenciaDeControles.Linea.METER)
	)
	(
		assert_int(
			(
				ReferenciaDeControles
				. contexto_del_uso(Uso.resolver_con_balde(Uso.Efecto.MOJAR, true))
				. primario
			)
		)
		. is_equal(ReferenciaDeControles.Linea.MOJAR)
	)
