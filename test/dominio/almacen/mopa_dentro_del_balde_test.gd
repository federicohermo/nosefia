## La mopa arranca en el balde vacío; meterla no gasta el agua y bloquea el balde. Con agua se moja
## al entrar y no se seca adentro.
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
	piso.desgastar_mopa(ObjetoDelAlmacen.SIN_ID, 1.0, 0.0)
	assert_float(piso.mopa().carga_restante()).is_less(carga)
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


func test_mojar_en_balde_con_agua_no_la_mete() -> void:  # AC-CLN-022
	var piso := PisoDelLocal.de_la_jornada(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA)
	var mopa := ReglasDeLaLimpieza.ID_DE_LA_MOPA
	var balde := ReglasDeLaLimpieza.ID_DEL_BALDE
	piso.sacar_mopa()
	assert_int(piso.usar(mopa, balde, false)).is_equal(ReglasDeLaLimpieza.Resultado.BALDE_VACIO)
	assert_bool(piso.balde().tiene_mopa()).is_false()
	assert_bool(piso.mopa().esta_mojada()).is_false()
	piso.balde().llenar()
	assert_int(piso.usar(mopa, balde, false)).is_equal(ReglasDeLaLimpieza.Resultado.MOPA_MOJADA)
	assert_bool(piso.balde().tiene_mopa()).is_false()
	assert_int(piso.mopa().agua()).is_equal(ReglasDeLaLimpieza.Agua.LIMPIA)
	# Con agua teñida tampoco la mete: la moja con el jabón.
	piso.balde().tenir(ReglasDeLaLimpieza.Agua.AMARILLO)
	assert_int(piso.usar(mopa, balde, false)).is_equal(ReglasDeLaLimpieza.Resultado.MOPA_MOJADA)
	assert_bool(piso.balde().tiene_mopa()).is_false()
	assert_int(piso.mopa().agua()).is_equal(ReglasDeLaLimpieza.Agua.AMARILLO)


# AC-CLN-081 AC-CLN-085
func test_con_agua_el_primario_la_mete_y_la_moja_de_lo_que_tiene_el_balde() -> void:
	var piso := PisoDelLocal.de_la_jornada(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA)
	var mopa := ReglasDeLaLimpieza.ID_DE_LA_MOPA
	var balde := ReglasDeLaLimpieza.ID_DEL_BALDE
	piso.sacar_mopa()
	piso.balde().llenar()
	assert_int(piso.usar(mopa, balde)).is_equal(PisoDelLocal.MOPA_GUARDADA)
	assert_int(piso.mopa().agua()).is_equal(ReglasDeLaLimpieza.Agua.LIMPIA)
	assert_float(piso.mopa().carga_restante()).is_equal(1.0)
	piso.sacar_mopa()
	piso.balde().vaciar()
	piso.balde().llenar()
	piso.balde().tenir(ReglasDeLaLimpieza.Agua.AZUL)
	piso.usar(mopa, balde, false)
	piso.balde().vaciar()
	piso.balde().llenar()
	piso.balde().tenir(ReglasDeLaLimpieza.Agua.ROSA)
	piso.mopa().desgastar(ReglasDeLaLimpieza.DURACION_DE_LA_CARGA * 0.5, 0.0)
	assert_int(piso.usar(mopa, balde)).is_equal(PisoDelLocal.MOPA_GUARDADA)
	assert_int(piso.mopa().agua()).is_equal(ReglasDeLaLimpieza.Agua.ROSA)
	assert_float(piso.mopa().carga_restante()).is_equal(1.0)
	assert_int(piso.balde().agua()).is_equal(ReglasDeLaLimpieza.Agua.ROSA)


# AC-CLN-085
func test_adentro_del_balde_con_agua_no_se_seca_y_afuera_vuelve_a_secarse() -> void:
	var piso := PisoDelLocal.de_la_jornada(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA)
	var mopa := ReglasDeLaLimpieza.ID_DE_LA_MOPA
	piso.sacar_mopa()
	piso.balde().llenar()
	piso.usar(mopa, ReglasDeLaLimpieza.ID_DEL_BALDE)
	var secada := piso.desgastar_mopa(
		ObjetoDelAlmacen.SIN_ID, ReglasDeLaLimpieza.DURACION_DE_LA_CARGA, 0.0
	)
	assert_bool(secada).is_false()
	assert_float(piso.mopa().carga_restante()).is_equal(1.0)
	piso.sacar_mopa()
	piso.desgastar_mopa(mopa, ReglasDeLaLimpieza.DURACION_DE_LA_CARGA * 0.5, 0.0)
	assert_float(piso.mopa().carga_restante()).is_less(1.0)


func test_con_la_mopa_adentro_no_se_llena_ni_vacia() -> void:  # AC-CLN-082
	var piso := PisoDelLocal.de_la_jornada(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA)
	assert_bool(piso.balde().tiene_mopa()).is_true()
	(
		assert_int(piso.usar(ReglasDeLaLimpieza.ID_DEL_BALDE, ReglasDeLaLimpieza.ID_DEL_LAVATORIO))
		. is_equal(ReglasDeLaLimpieza.Resultado.SIN_EFECTO)
	)
	assert_bool(piso.balde().tiene_agua()).is_false()
	(
		assert_int(piso.usar(ReglasDeLaLimpieza.ID_DEL_BALDE, ReglasDeLaLimpieza.ID_DEL_INODORO))
		. is_equal(ReglasDeLaLimpieza.Resultado.SIN_EFECTO)
	)
	assert_bool(piso.balde().tiene_agua()).is_false()
	assert_bool(piso.balde().tiene_mopa()).is_true()
	piso.sacar_mopa()
	piso.balde().llenar()
	piso.meter_mopa()
	for par: Array in [
		[ReglasDeLaLimpieza.ID_DEL_BALDE, ReglasDeLaLimpieza.ID_DEL_LAVATORIO],
		[ReglasDeLaLimpieza.ID_DEL_BALDE, ReglasDeLaLimpieza.ID_DEL_INODORO],
	]:
		assert_int(piso.usar(par[0], par[1])).is_equal(ReglasDeLaLimpieza.Resultado.SIN_EFECTO)
	assert_int(piso.balde().agua()).is_equal(ReglasDeLaLimpieza.Agua.LIMPIA)
	assert_bool(piso.balde().tiene_mopa()).is_true()


# AC-CLN-020 AC-CLN-061 AC-CLN-062 AC-CLN-068
func test_tenir_con_la_mopa_adentro_tine_agua_y_mopa_y_conserva_rechazos() -> void:
	var piso := PisoDelLocal.de_la_jornada(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA)
	var balde := ReglasDeLaLimpieza.ID_DEL_BALDE
	assert_int(piso.usar(&"jabon_rosa", balde, false)).is_equal(
		ReglasDeLaLimpieza.Resultado.BALDE_VACIO
	)
	assert_bool(piso.balde().tiene_agua()).is_false()
	assert_bool(piso.mopa().esta_mojada()).is_false()
	piso.sacar_mopa()
	piso.balde().llenar()
	piso.meter_mopa()
	assert_int(piso.usar(&"jabon_rosa", balde, false)).is_equal(
		ReglasDeLaLimpieza.Resultado.BALDE_TENIDO
	)
	assert_bool(piso.balde().tiene_mopa()).is_true()
	assert_int(piso.balde().agua()).is_equal(ReglasDeLaLimpieza.Agua.ROSA)
	assert_int(piso.mopa().agua()).is_equal(ReglasDeLaLimpieza.Agua.ROSA)
	assert_float(piso.mopa().carga_restante()).is_equal(1.0)
	for jabon: StringName in [&"jabon_amarillo", &"jabon_rosa"]:
		assert_int(piso.usar(jabon, balde, false)).is_equal(
			ReglasDeLaLimpieza.Resultado.BALDE_YA_TENIDO
		)
	assert_int(piso.balde().agua()).is_equal(ReglasDeLaLimpieza.Agua.ROSA)
	assert_int(piso.mopa().agua()).is_equal(ReglasDeLaLimpieza.Agua.ROSA)
	var j4 := PisoDelLocal.de_la_jornada(AnomaliasDeLaJornada.JORNADA_SIN_AZUL)
	var poetico := AnomaliasDeLaJornada.id_de_poetico()
	assert_int(j4.usar(poetico, balde, false)).is_equal(ReglasDeLaLimpieza.Resultado.BALDE_VACIO)
	j4.sacar_mopa()
	j4.balde().llenar()
	j4.meter_mopa()
	assert_int(j4.usar(poetico, balde, false)).is_equal(ReglasDeLaLimpieza.Resultado.BALDE_TENIDO)
	assert_int(j4.balde().agua()).is_equal(ReglasDeLaLimpieza.Agua.AZUL)
	assert_int(j4.mopa().agua()).is_equal(ReglasDeLaLimpieza.Agua.AZUL)
	assert_float(j4.mopa().carga_restante()).is_equal(1.0)


func test_sacar_la_mopa_devuelve_llenar_y_vaciar() -> void:  # AC-CLN-083
	var piso := PisoDelLocal.de_la_jornada(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA)
	assert_bool(piso.sacar_mopa()).is_true()
	assert_bool(piso.sacar_mopa()).is_false()
	(
		assert_int(piso.usar(ReglasDeLaLimpieza.ID_DEL_BALDE, ReglasDeLaLimpieza.ID_DEL_LAVATORIO))
		. is_equal(ReglasDeLaLimpieza.Resultado.BALDE_LLENADO)
	)
	(
		assert_int(piso.usar(ReglasDeLaLimpieza.ID_DEL_BALDE, ReglasDeLaLimpieza.ID_DEL_INODORO))
		. is_equal(ReglasDeLaLimpieza.Resultado.BALDE_VACIADO)
	)
	assert_bool(piso.balde().tiene_agua()).is_false()


# AC-PLY-014 AC-PLY-084 AC-PLY-309
func test_la_referencia_de_la_mopa_mete_por_primario_y_moja_por_secundario() -> void:
	var piso := PisoDelLocal.de_la_jornada(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA)
	var mopa := ReglasDeLaLimpieza.ID_DE_LA_MOPA
	var balde := ReglasDeLaLimpieza.ID_DEL_BALDE
	for con_agua: bool in [false, true]:
		var contexto := ReferenciaDeControles.contexto_del_uso(piso.efecto(mopa, balde), con_agua)
		assert_int(contexto.primario).is_equal(ReferenciaDeControles.Linea.METER)
		assert_int(contexto.secundario).is_equal(
			ReferenciaDeControles.Linea.MOJAR if con_agua else ReferenciaDeControles.Linea.NINGUNA
		)
		assert_int(contexto.ruta_primaria).is_equal(ReferenciaDeControles.Ruta.PEDIR_USO)
		# Con el balde vacío el secundario también pide el uso: se rechaza sin meterla.
		assert_int(contexto.ruta_secundaria).is_equal(ReferenciaDeControles.Ruta.PEDIR_USO)
	var inodoro := ReferenciaDeControles.contexto_del_uso(
		piso.efecto(mopa, ReglasDeLaLimpieza.ID_DEL_INODORO)
	)
	assert_int(inodoro.primario).is_equal(ReferenciaDeControles.Linea.MOJAR_PRIMARIO)
	assert_int(inodoro.ruta_secundaria).is_equal(ReferenciaDeControles.Ruta.IGNORAR)


# AC-PLY-322
func test_vertir_es_del_secundario_y_el_primario_deja() -> void:
	var piso := PisoDelLocal.de_la_jornada(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA)
	var contexto := ReferenciaDeControles.contexto_del_uso(
		piso.efecto(&"jabon_rosa", ReglasDeLaLimpieza.ID_DEL_BALDE)
	)
	assert_int(contexto.ruta_primaria).is_equal(ReferenciaDeControles.Ruta.GENERICA)
	assert_int(contexto.ruta_secundaria).is_equal(ReferenciaDeControles.Ruta.PEDIR_USO)
	(
		assert_array(
			ReferenciaDeControles.lineas(
				true, ReferenciaDeControles.Mira.LEVANTABLE, contexto, false
			)
		)
		. contains_exactly(
			[
				ReferenciaDeControles.Linea.EXAMINAR_LA_MANO,
				ReferenciaDeControles.Linea.DEJAR,
				ReferenciaDeControles.Linea.VERTIR,
			]
		)
	)


# AC-PLY-323
func test_en_tactil_cada_gesto_del_balde_tiene_su_boton() -> void:
	var piso := PisoDelLocal.de_la_jornada(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA)
	var mopa := ReglasDeLaLimpieza.ID_DE_LA_MOPA
	var balde := ReglasDeLaLimpieza.ID_DEL_BALDE
	var casos: Array[Array] = [
		[piso.efecto(mopa, balde), false, false],
		[piso.efecto(mopa, balde), true, true],
		[piso.efecto(&"jabon_rosa", balde), true, true],
		[piso.efecto(mopa, ReglasDeLaLimpieza.ID_DEL_INODORO), false, false],
	]
	for caso: Array in casos:
		var efecto: Uso.Efecto = caso[0]
		var con_agua: bool = caso[1]
		var interactuar: bool = caso[2]
		var lineas := ReferenciaDeControles.lineas(
			true,
			ReferenciaDeControles.Mira.LEVANTABLE,
			ReferenciaDeControles.contexto_del_uso(efecto, con_agua),
			false
		)
		assert_bool(BotonesTactiles.ofrece(BotonesTactiles.Boton.AGARRAR, lineas)).is_true()
		assert_bool(BotonesTactiles.ofrece(BotonesTactiles.Boton.INTERACTUAR, lineas)).is_equal(
			interactuar
		)
