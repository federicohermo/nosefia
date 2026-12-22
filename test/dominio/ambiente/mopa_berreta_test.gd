extends GdUnitTestSuite

const G := SubtitulosDeLosGestos.Id


func test_se_muestra_una_vez_en_la_mano_y_marca_la_partida() -> void:  # AC-SUB-019
	var gestos := SubtitulosDeLosGestos.new()
	var partida := Partida.desde({"jornada": ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA})
	assert_bool(partida.mopa_secada()).is_false()
	assert_int(gestos.al_secarse_la_mopa(partida, true, false)).is_equal(G.MOPA_BERRETA)
	assert_bool(partida.mopa_secada()).is_true()
	assert_int(gestos.al_secarse_la_mopa(partida, true, false)).is_equal(G.NINGUNO)
	var retomada := Partida.desde(PoliticaDeGuardado.datos(partida))
	assert_bool(retomada.mopa_secada()).is_true()
	assert_int(SubtitulosDeLosGestos.new().al_secarse_la_mopa(retomada, true, false)).is_equal(
		G.NINGUNO
	)
	var nueva := Partida.desde({"jornada": ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA})
	assert_int(SubtitulosDeLosGestos.new().al_secarse_la_mopa(nueva, true, false)).is_equal(
		G.MOPA_BERRETA
	)


func test_no_se_muestra_fuera_de_la_mano_ni_marca() -> void:  # AC-SUB-064
	var gestos := SubtitulosDeLosGestos.new()
	var partida := Partida.desde({"jornada": ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA})
	assert_int(gestos.al_secarse_la_mopa(partida, false, false)).is_equal(G.NINGUNO)
	assert_bool(partida.mopa_secada()).is_false()


func test_no_se_muestra_con_otro_texto_ni_marca() -> void:  # AC-SUB-065
	var gestos := SubtitulosDeLosGestos.new()
	var partida := Partida.desde({"jornada": ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA})
	assert_int(gestos.al_secarse_la_mopa(partida, true, true)).is_equal(G.NINGUNO)
	assert_bool(partida.mopa_secada()).is_false()


func test_secados_omitidos_permiten_mostrarla_en_el_proximo_valido() -> void:  # AC-SUB-068
	var gestos := SubtitulosDeLosGestos.new()
	var partida := Partida.desde({"jornada": ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA})
	assert_int(gestos.al_secarse_la_mopa(partida, false, false)).is_equal(G.NINGUNO)
	assert_int(gestos.al_secarse_la_mopa(partida, true, true)).is_equal(G.NINGUNO)
	assert_int(gestos.al_secarse_la_mopa(partida, true, true)).is_equal(G.NINGUNO)
	assert_bool(partida.mopa_secada()).is_false()
	assert_int(gestos.al_secarse_la_mopa(partida, true, false)).is_equal(G.MOPA_BERRETA)
	assert_bool(partida.mopa_secada()).is_true()
