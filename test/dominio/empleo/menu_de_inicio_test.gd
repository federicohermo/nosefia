## Qué opciones muestra el menú de inicio y cuáles se pueden elegir, sin levantar la escena.
extends GdUnitTestSuite

const TODAS: Array[MenuDeInicio.Opcion] = [
	MenuDeInicio.Opcion.CONTINUAR,
	MenuDeInicio.Opcion.NUEVO_JUEGO,
	MenuDeInicio.Opcion.LOGROS,
	MenuDeInicio.Opcion.CONFIGURACIONES,
	MenuDeInicio.Opcion.SALIR,
]


func test_fuera_de_la_web_muestra_las_cinco_opciones_en_orden() -> void:
	assert_array(MenuDeInicio.new(false).opciones()).is_equal(TODAS)


func test_la_web_no_ofrece_salir() -> void:  # AC-SAV-016
	var en_la_web := MenuDeInicio.new(true).opciones()
	var fuera := MenuDeInicio.new(false).opciones()
	fuera.erase(MenuDeInicio.Opcion.SALIR)
	assert_array(en_la_web).not_contains([MenuDeInicio.Opcion.SALIR])
	en_la_web.erase(MenuDeInicio.Opcion.SESION)
	assert_array(en_la_web).is_equal(fuera)


func test_la_sesion_va_despues_de_logros_y_solo_en_la_web() -> void:  # AC-SAV-053
	var en_la_web := MenuDeInicio.new(true).opciones()
	(
		assert_array(en_la_web)
		. is_equal(
			[
				MenuDeInicio.Opcion.CONTINUAR,
				MenuDeInicio.Opcion.NUEVO_JUEGO,
				MenuDeInicio.Opcion.LOGROS,
				MenuDeInicio.Opcion.SESION,
				MenuDeInicio.Opcion.CONFIGURACIONES,
			]
		)
	)
	assert_array(MenuDeInicio.new(false).opciones()).not_contains([MenuDeInicio.Opcion.SESION])


func test_el_texto_de_la_sesion_depende_de_si_hay_sesion() -> void:  # AC-SAV-053
	var menu := MenuDeInicio.new(true)
	assert_str(menu.texto_de_la_sesion()).is_equal(MenuDeInicio.TEXTO_DE_INICIAR_SESION)
	menu.hay_sesion = true
	assert_str(menu.texto_de_la_sesion()).is_equal(MenuDeInicio.TEXTO_DE_CERRAR_SESION)
	assert_str(MenuDeInicio.TEXTO_DE_INICIAR_SESION).is_not_equal(
		MenuDeInicio.TEXTO_DE_CERRAR_SESION
	)


func test_la_sesion_esta_habilitada_con_y_sin_guardado() -> void:  # AC-SAV-053
	for hay_guardado: bool in [false, true]:
		(
			assert_bool(MenuDeInicio.new(true, hay_guardado).habilitada(MenuDeInicio.Opcion.SESION))
			. is_true()
		)


func test_mientras_sincroniza_no_se_empieza_ni_se_sigue_una_partida() -> void:  # AC-CLD-010
	var menu := MenuDeInicio.new(true, true)
	menu.sincronizando = true
	assert_bool(menu.habilitada(MenuDeInicio.Opcion.CONTINUAR)).is_false()
	assert_bool(menu.habilitada(MenuDeInicio.Opcion.NUEVO_JUEGO)).is_false()
	assert_bool(menu.habilitada(MenuDeInicio.Opcion.SESION)).is_true()
	menu.sincronizando = false
	assert_bool(menu.habilitada(MenuDeInicio.Opcion.CONTINUAR)).is_true()


func test_el_aviso_de_pendientes_sale_solo_con_sesion_y_cambios_sin_subir() -> void:  # AC-CLD-023
	var menu := MenuDeInicio.new(true)
	menu.hay_cambios_pendientes = true
	assert_bool(menu.muestra_el_aviso()).is_false()
	menu.hay_sesion = true
	assert_bool(menu.muestra_el_aviso()).is_true()
	menu.hay_cambios_pendientes = false
	assert_bool(menu.muestra_el_aviso()).is_false()


func test_nuevo_juego_configuraciones_y_salir_estan_habilitadas() -> void:  # AC-CFG-010
	var menu := MenuDeInicio.new(false)
	assert_bool(menu.habilitada(MenuDeInicio.Opcion.NUEVO_JUEGO)).is_true()
	assert_bool(menu.habilitada(MenuDeInicio.Opcion.CONFIGURACIONES)).is_true()
	assert_bool(menu.habilitada(MenuDeInicio.Opcion.SALIR)).is_true()


func test_con_guardado_continuar_se_habilita() -> void:
	assert_bool(MenuDeInicio.new(false, true).habilitada(MenuDeInicio.Opcion.CONTINUAR)).is_true()


func test_sin_guardado_continuar_se_ve_deshabilitada() -> void:
	var menu := MenuDeInicio.new(false)
	assert_bool(menu.opciones().has(MenuDeInicio.Opcion.CONTINUAR)).is_true()
	assert_bool(menu.habilitada(MenuDeInicio.Opcion.CONTINUAR)).is_false()


func test_logros_se_habilita_con_o_sin_guardado() -> void:  # AC-ACH-014
	for hay_guardado: bool in [false, true]:
		var menu := MenuDeInicio.new(false, hay_guardado)
		assert_bool(menu.opciones().has(MenuDeInicio.Opcion.LOGROS)).is_true()
		assert_bool(menu.habilitada(MenuDeInicio.Opcion.LOGROS)).is_true()
