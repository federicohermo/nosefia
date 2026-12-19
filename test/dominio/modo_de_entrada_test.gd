## El modo de entrada: cuándo se juega con el dedo, y qué viaja al archivo.
extends GdUnitTestSuite

const M := ModoDeEntrada.Modo


func test_los_modos_fijos_no_miran_el_ultimo_toque() -> void:  # AC-CFG-048
	for toque: bool in [false, true]:
		assert_bool(ModoDeEntrada.tactil_activo(M.TACTIL, toque)).is_true()
		assert_bool(ModoDeEntrada.tactil_activo(M.TECLADO_Y_MOUSE, toque)).is_false()


func test_en_automatico_manda_el_ultimo_dispositivo() -> void:  # AC-CFG-049
	assert_bool(ModoDeEntrada.tactil_activo(M.AUTOMATICO, false)).is_false()
	assert_bool(ModoDeEntrada.tactil_activo(M.AUTOMATICO, true)).is_true()


func test_siguiente_recorre_los_tres_y_da_la_vuelta() -> void:  # AC-CFG-051
	assert_int(ModoDeEntrada.siguiente(M.AUTOMATICO, 1)).is_equal(M.TACTIL)
	assert_int(ModoDeEntrada.siguiente(M.TACTIL, 1)).is_equal(M.TECLADO_Y_MOUSE)
	assert_int(ModoDeEntrada.siguiente(M.TECLADO_Y_MOUSE, 1)).is_equal(M.AUTOMATICO)
	assert_int(ModoDeEntrada.siguiente(M.AUTOMATICO, -1)).is_equal(M.TECLADO_Y_MOUSE)


func test_cada_modo_vuelve_de_su_clave_y_lo_demas_es_automatico() -> void:  # AC-CFG-050
	for modo: ModoDeEntrada.Modo in M.values():
		assert_int(ModoDeEntrada.desde(ModoDeEntrada.clave(modo))).is_equal(modo)
	for crudo: Variant in [null, "", "gestos", 1, 2.0, {}]:
		assert_int(ModoDeEntrada.desde(crudo)).is_equal(M.AUTOMATICO)


func test_el_modo_arranca_en_automatico_y_viaja_con_las_preferencias() -> void:  # AC-CFG-050
	var preferencias := Preferencias.new()
	assert_int(preferencias.modo_de_entrada()).is_equal(ModoDeEntrada.Modo.AUTOMATICO)
	preferencias.poner_modo_de_entrada(ModoDeEntrada.Modo.TACTIL)
	var leidas := Preferencias.desde(preferencias.datos())
	assert_int(leidas.modo_de_entrada()).is_equal(ModoDeEntrada.Modo.TACTIL)
	assert_int(preferencias.copia().modo_de_entrada()).is_equal(ModoDeEntrada.Modo.TACTIL)


func test_sin_modo_o_con_uno_desconocido_queda_automatico_y_lo_demas() -> void:  # AC-CFG-050
	var preferencias := Preferencias.new()
	preferencias.poner(Preferencias.Campo.MUSICA, 30.0)
	preferencias.poner_modo_de_entrada(ModoDeEntrada.Modo.TACTIL)
	var sin_modo := preferencias.datos()
	sin_modo.erase(Preferencias.CLAVE_DEL_MODO)
	var desconocido := preferencias.datos()
	desconocido[Preferencias.CLAVE_DEL_MODO] = "gestos"
	for datos: Dictionary in [sin_modo, desconocido]:
		var leidas := Preferencias.desde(datos)
		assert_int(leidas.modo_de_entrada()).is_equal(ModoDeEntrada.Modo.AUTOMATICO)
		assert_float(leidas.valor(Preferencias.Campo.MUSICA)).is_equal_approx(30.0, 1e-6)
