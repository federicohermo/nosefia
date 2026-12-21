## Qué aviso muestra el menú de inicio según la sesión, la sincronización y los cambios pendientes.
extends GdUnitTestSuite


func test_aviso_es_sincronizando_mientras_sincroniza_aunque_haya_pendientes() -> void:
	var menu := MenuDeInicio.new(true, true)
	menu.sincronizando = true

	assert_int(menu.aviso()).is_equal(MenuDeInicio.Aviso.SINCRONIZANDO)
	assert_bool(menu.muestra_el_aviso()).is_false()

	menu.hay_sesion = true
	assert_int(menu.aviso()).is_equal(MenuDeInicio.Aviso.SINCRONIZANDO)
	assert_bool(menu.muestra_el_aviso()).is_false()

	menu.hay_cambios_pendientes = true
	assert_int(menu.aviso()).is_equal(MenuDeInicio.Aviso.SINCRONIZANDO)
	assert_bool(menu.muestra_el_aviso()).is_true()


func test_aviso_es_pendientes_solo_sin_sincronizar_con_sesion_y_cambios() -> void:
	var menu := MenuDeInicio.new(true, false)
	menu.sincronizando = false
	menu.hay_sesion = true
	menu.hay_cambios_pendientes = true

	assert_int(menu.aviso()).is_equal(MenuDeInicio.Aviso.PENDIENTES)
	assert_bool(menu.muestra_el_aviso()).is_true()

	menu.hay_sesion = false
	assert_int(menu.aviso()).is_equal(MenuDeInicio.Aviso.NINGUNO)
	assert_bool(menu.muestra_el_aviso()).is_false()

	menu.hay_sesion = true
	menu.hay_cambios_pendientes = false
	assert_int(menu.aviso()).is_equal(MenuDeInicio.Aviso.NINGUNO)
	assert_bool(menu.muestra_el_aviso()).is_false()

	menu.hay_sesion = false
	assert_int(menu.aviso()).is_equal(MenuDeInicio.Aviso.NINGUNO)
	assert_bool(menu.muestra_el_aviso()).is_false()


func test_mientras_sincroniza_solo_continuar_y_nuevo_juego_se_deshabilitan() -> void:
	var menu := MenuDeInicio.new(true, true)
	menu.hay_sesion = true
	menu.sincronizando = true

	assert_bool(menu.habilitada(MenuDeInicio.Opcion.CONTINUAR)).is_false()
	assert_bool(menu.habilitada(MenuDeInicio.Opcion.NUEVO_JUEGO)).is_false()
	assert_bool(menu.habilitada(MenuDeInicio.Opcion.LOGROS)).is_true()
	assert_bool(menu.habilitada(MenuDeInicio.Opcion.SESION)).is_true()
	assert_bool(menu.habilitada(MenuDeInicio.Opcion.CONFIGURACIONES)).is_true()
	assert_str(menu.texto_de_la_sesion()).is_equal(MenuDeInicio.TEXTO_DE_CERRAR_SESION)

	menu.sincronizando = false
	assert_bool(menu.habilitada(MenuDeInicio.Opcion.CONTINUAR)).is_true()
	assert_bool(menu.habilitada(MenuDeInicio.Opcion.NUEVO_JUEGO)).is_true()
