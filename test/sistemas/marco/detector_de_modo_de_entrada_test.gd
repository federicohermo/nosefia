## El nodo que escucha toques, mouse y teclas: traduce cada evento y avisa cuando el modo cambia.
extends GdUnitTestSuite

const M := ModoDeEntrada.Modo

var _avisos: Array[bool] = []


func before_test() -> void:
	_avisos = []
	DetectorDeModoDeEntrada.olvidar()


func after_test() -> void:
	DetectorDeModoDeEntrada.olvidar()


func _esperar_carga(max_cuadros: int = 10) -> void:
	var cuadros := 0
	while DetectorDeModoDeEntrada.cargando() and cuadros < max_cuadros:
		await await_idle_frame()
		cuadros += 1


func _detector(
	modo: ModoDeEntrada.Modo = M.AUTOMATICO, con_debug: bool = false
) -> DetectorDeModoDeEntrada:
	var detector: DetectorDeModoDeEntrada = auto_free(DetectorDeModoDeEntrada.new())
	add_child(detector)
	if con_debug or modo != M.AUTOMATICO:
		detector.aplicar_la_prueba(PartidaDePrueba.desde_busqueda("?debug_entrada=1"))
	detector.preferir(modo)
	detector.modo_tactil_cambiado.connect(func(activo: bool) -> void: _avisos.append(activo))
	return detector


func _toque() -> InputEventScreenTouch:
	var toque := InputEventScreenTouch.new()
	toque.pressed = true
	return toque


func _copia_del_clic() -> InputEventMouseButton:
	var clic := _clic()
	clic.device = InputEvent.DEVICE_ID_EMULATION
	return clic


func _clic() -> InputEventMouseButton:
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.pressed = true
	return clic


func _movimiento() -> InputEventMouseMotion:
	var movimiento := InputEventMouseMotion.new()
	movimiento.relative = Vector2(4, 0)
	return movimiento


func _tecla() -> InputEventKey:
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_W
	tecla.pressed = true
	return tecla


func test_el_primer_toque_activa_y_su_copia_de_mouse_no_apaga() -> void:  # AC-CFG-049
	var detector := _detector()
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_false()
	detector.atender(_toque())
	var copia := _movimiento()
	copia.device = InputEvent.DEVICE_ID_EMULATION
	detector.atender(_copia_del_clic())
	detector.atender(copia)
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()
	assert_array(_avisos).is_equal([true])


func test_la_copia_del_clic_llega_antes_que_el_toque_y_ya_cuenta() -> void:  # AC-CFG-049
	var detector := _detector()
	detector.atender(_copia_del_clic())
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()


func _levantado(indice: int = 0) -> InputEventScreenTouch:
	var toque := _toque()
	toque.index = indice
	toque.pressed = false
	return toque


func test_el_mouse_y_las_teclas_apagan_el_modo_tactil() -> void:  # AC-CFG-049
	var detector := _detector()
	for entrada: InputEvent in [_movimiento(), _clic(), _tecla()]:
		_avisos.clear()
		detector.atender(_toque())
		detector.atender(_levantado())
		await _esperar_carga()
		detector.atender(entrada)
		detector.atender(entrada)
		if entrada is InputEventMouseButton:
			var suelto := _clic()
			suelto.pressed = false
			detector.atender(suelto)
		await _esperar_carga()
		assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_false()
		assert_array(_avisos).is_equal([true, false])


func test_un_movimiento_sin_recorrido_y_un_boton_suelto_no_apagan() -> void:  # AC-CFG-049
	var detector := _detector()
	detector.atender(_toque())
	detector.atender(_levantado())
	await _esperar_carga()
	var quieto := InputEventMouseMotion.new()
	var suelto := _clic()
	suelto.pressed = false
	var tecla := _tecla()
	tecla.pressed = false
	for entrada: InputEvent in [quieto, suelto, tecla]:
		detector.atender(entrada)
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()


## El navegador del teléfono entrega cada dedo que se mueve también como un movimiento del puntero,
## que no es la copia del motor.
func test_con_un_dedo_apoyado_el_puntero_no_apaga() -> void:  # AC-PLY-260
	var detector := _detector()
	var segundo := _toque()
	segundo.index = 1
	detector.atender(_toque())
	detector.atender(segundo)
	detector.atender(_movimiento())
	detector.atender(_levantado(0))
	detector.atender(_movimiento())
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()
	detector.atender(_levantado(1))
	await _esperar_carga()
	detector.atender(_movimiento())
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_false()


func test_sin_foco_se_olvidan_los_dedos_apoyados() -> void:  # AC-PLY-260
	var detector := _detector()
	for aviso: int in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		detector.atender(_toque())
		detector.notification(aviso)
		await _esperar_carga()
		detector.atender(_movimiento())
		await _esperar_carga()
		assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_false()


func test_escribir_en_un_campo_de_texto_no_apaga() -> void:  # AC-CFG-049
	var detector := _detector()
	detector.atender(_toque())
	detector.atender(_levantado())
	await _esperar_carga()
	for campo: Control in [LineEdit.new(), TextEdit.new()]:
		add_child(auto_free(campo))
		campo.grab_focus()
		detector.atender(_tecla())
		assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()


## En un teléfono sin mouse, el navegador entrega el dedo que se arrastra también como
## `pointermove`, y el motor lo convierte en un movimiento de mouse que no es una copia.
func test_sin_puntero_fino_un_movimiento_o_un_clic_de_mouse_no_apagan() -> void:  # AC-CFG-049
	var detector := _detector()
	detector.hay_puntero_fino = func() -> bool: return false
	detector.atender(_toque())
	detector.atender(_levantado())
	await _esperar_carga()
	for entrada: InputEvent in [_movimiento(), _clic()]:
		detector.atender(entrada)
		assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()
	detector.atender(_tecla())
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_false()
	assert_array(_avisos).is_equal([true, false])


func test_con_puntero_fino_el_mouse_apaga_como_siempre() -> void:  # AC-CFG-049
	var detector := _detector()
	detector.hay_puntero_fino = func() -> bool: return true
	detector.atender(_toque())
	detector.atender(_levantado())
	await _esperar_carga()
	detector.atender(_movimiento())
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_false()


func test_en_los_modos_fijos_no_cambia_nada() -> void:  # AC-CFG-048
	var detector := _detector(M.TACTIL)
	await _esperar_carga()
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()
	for entrada: InputEvent in [_movimiento(), _clic(), _tecla()]:
		detector.atender(entrada)
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()
	detector.preferir(M.TECLADO_Y_MOUSE)
	detector.atender(_toque())
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_false()
	assert_array(_avisos).is_equal([false])


## La ventana entrega cada evento antes que cualquier pantalla que se lo quede.
func test_escucha_en_la_ventana() -> void:
	_detector()
	get_window().window_input.emit(_toque())
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()


## El mouse que emula el motor se queda donde se levantó el dedo: sin esto, el botón tocado sigue
## dibujado con su estilo de hover.
func test_al_levantar_el_dedo_no_queda_nada_bajo_el_puntero() -> void:
	var detector := _detector()
	var boton: Button = auto_free(Button.new())
	boton.size = Vector2(40, 40)
	add_child(boton)
	var encima := _movimiento()
	encima.position = boton.size / 2.0
	get_window().push_input(encima, true)
	assert_bool(boton.is_hovered()).is_true()
	var suelto := _toque()
	suelto.pressed = false
	detector.atender(suelto)
	assert_bool(boton.is_hovered()).is_false()
	get_window().push_input(encima, true)
	assert_bool(boton.is_hovered()).is_true()


func test_la_url_fija_el_modo_tactil_por_la_sesion() -> void:
	var detector := _detector(M.TECLADO_Y_MOUSE)
	detector.aplicar_la_prueba(PartidaDePrueba.desde_busqueda("?tactil=1"))
	await _esperar_carga()
	detector.atender(_movimiento())
	detector.preferir(M.TECLADO_Y_MOUSE)
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()
	assert_array(_avisos).is_equal([true])


func test_sin_partida_de_prueba_la_url_no_cambia_nada() -> void:
	var detector := _detector()
	detector.aplicar_la_prueba(null)
	detector.aplicar_la_prueba(PartidaDePrueba.desde_busqueda("?joystick=1"))
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_false()


func _dedo(apoyado: bool) -> InputEventScreenTouch:
	var toque := _toque()
	toque.pressed = apoyado
	return toque


func _cambios_de_diseno() -> Array[int]:
	var cuenta: Array[int] = [0]
	get_viewport().size_changed.connect(func() -> void: cuenta[0] += 1)
	return cuenta


# AC-PLY-303 AC-CFG-084 AC-CFG-087
func test_el_cambio_de_modo_reacomoda_las_pantallas_al_levantar_el_dedo() -> void:
	var detector := _detector()
	var cambios := _cambios_de_diseno()
	detector.atender(_dedo(true))
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_true()
	for _cuadro: int in range(3):
		await await_idle_frame()
	assert_int(cambios[0]).is_equal(0)
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_true()
	detector.atender(_dedo(false))
	await _esperar_carga()
	assert_int(cambios[0]).is_equal(1)
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_false()


# AC-PLY-303 AC-CFG-084 AC-CFG-087
func test_el_cambio_de_modo_con_el_mouse_apoyado_espera_a_soltarlo() -> void:
	var detector := _detector(M.TECLADO_Y_MOUSE)
	var cambios := _cambios_de_diseno()
	detector.atender(_clic())
	detector.preferir(M.TACTIL)
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_true()
	for _cuadro: int in range(3):
		await await_idle_frame()
	assert_int(cambios[0]).is_equal(0)
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_true()
	var suelto := _clic()
	suelto.pressed = false
	detector.atender(suelto)
	await _esperar_carga()
	assert_int(cambios[0]).is_equal(1)
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_false()


# AC-CFG-084 AC-CFG-085 AC-CFG-086
func test_el_cambio_sin_dedos_apoyados_avisa_un_cuadro_antes_de_reacomodar() -> void:
	var detector := _detector(M.AUTOMATICO, true)
	var cambios := _cambios_de_diseno()
	var estados: Array[bool] = []
	DetectorDeModoDeEntrada.suscribir_carga(func(activa: bool) -> void: estados.append(activa))
	detector.preferir(M.TACTIL)
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_true()
	assert_int(cambios[0]).is_equal(0)
	await await_idle_frame()
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_true()
	assert_int(cambios[0]).is_equal(0)
	await _esperar_carga()
	assert_int(cambios[0]).is_equal(1)
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_false()
	assert_array(estados).is_equal([true, false])
	detector.preferir(M.TACTIL)
	await _esperar_carga()
	assert_int(cambios[0]).is_equal(1)


# AC-CFG-087
func test_con_dos_botones_del_mouse_espera_la_ultima_liberacion() -> void:
	var detector := _detector()
	detector.hay_puntero_fino = func() -> bool: return false
	var cambios := _cambios_de_diseno()
	detector.atender(_dedo(true))
	detector.atender(_dedo(false))
	await _esperar_carga()
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()
	cambios[0] = 0
	var izquierdo := _clic()
	var derecho := _clic()
	derecho.button_index = MOUSE_BUTTON_RIGHT
	detector.atender(izquierdo)
	detector.atender(_tecla())
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_true()
	detector.atender(derecho)
	var derecho_suelto := _clic()
	derecho_suelto.button_index = MOUSE_BUTTON_RIGHT
	derecho_suelto.pressed = false
	detector.atender(derecho_suelto)
	for _cuadro: int in range(3):
		await await_idle_frame()
	assert_int(cambios[0]).is_equal(0)
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_true()
	var izquierdo_suelto := _clic()
	izquierdo_suelto.pressed = false
	detector.atender(izquierdo_suelto)
	await _esperar_carga()
	assert_int(cambios[0]).is_equal(1)
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_false()
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_false()


func test_mientras_carga_no_entra_otro_cambio() -> void:  # AC-CFG-086
	var detector := _detector(M.AUTOMATICO, true)
	var cambios := _cambios_de_diseno()
	detector.atender(_dedo(true))
	detector.atender(_dedo(false))
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_true()
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()
	detector.atender(_tecla())
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()
	assert_array(_avisos).is_equal([true])
	await _esperar_carga()
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()
	assert_int(cambios[0]).is_equal(1)
	detector.atender(_tecla())
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_false()
	assert_array(_avisos).is_equal([true, false])
	await _esperar_carga()
	assert_int(cambios[0]).is_equal(2)


func test_cambiar_preferencia_sin_cambiar_el_modo_tactil_no_avisa() -> void:  # AC-CFG-086
	var detector := _detector(M.AUTOMATICO, true)
	var cambios := _cambios_de_diseno()
	var estados: Array[bool] = []
	DetectorDeModoDeEntrada.suscribir_carga(func(activa: bool) -> void: estados.append(activa))
	detector.preferir(M.TECLADO_Y_MOUSE)
	await await_idle_frame()
	await await_idle_frame()
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_false()
	assert_int(cambios[0]).is_equal(0)
	assert_array(estados).is_empty()


func test_perder_el_foco_durante_la_carga_mantiene_el_aviso_hasta_terminar() -> void:  # AC-CFG-087
	var detector := _detector()
	var cambios := _cambios_de_diseno()
	detector.atender(_dedo(true))
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_true()
	detector.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_true()
	await _esperar_carga()
	assert_int(cambios[0]).is_equal(1)
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_false()


func test_sin_debug_entrada_preferir_un_modo_fijo_se_ignora() -> void:  # AC-CFG-095
	var detector := _detector()
	assert_bool(DetectorDeModoDeEntrada.cambio_de_entrada_habilitado()).is_false()
	detector.preferir(M.TACTIL)
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_false()
	detector.atender(_toque())
	detector.atender(_levantado())
	await _esperar_carga()
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()
	detector.preferir(M.TECLADO_Y_MOUSE)
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()
	detector.atender(_tecla())
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_false()


func test_debug_entrada_habilita_el_cambio_y_ignora_otros_valores() -> void:  # AC-CFG-098
	var detector := _detector()
	detector.aplicar_la_prueba(PartidaDePrueba.desde_busqueda("?debug_entrada=0"))
	assert_bool(DetectorDeModoDeEntrada.cambio_de_entrada_habilitado()).is_false()
	detector.aplicar_la_prueba(PartidaDePrueba.desde_busqueda("?debug_entrada=1"))
	assert_bool(DetectorDeModoDeEntrada.cambio_de_entrada_habilitado()).is_true()
	detector.preferir(M.TACTIL)
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()


func test_tactil_por_url_y_debug_entrada_combinados() -> void:  # AC-CFG-099
	var detector := _detector()
	detector.aplicar_la_prueba(PartidaDePrueba.desde_busqueda("?tactil=1"))
	await _esperar_carga()
	assert_bool(DetectorDeModoDeEntrada.cambio_de_entrada_habilitado()).is_false()
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()
	detector.aplicar_la_prueba(PartidaDePrueba.desde_busqueda("?debug_entrada=1&tactil=1"))
	assert_bool(DetectorDeModoDeEntrada.cambio_de_entrada_habilitado()).is_true()
	detector.preferir(M.TECLADO_Y_MOUSE)
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()


func test_soporta_toques_fuera_de_la_web_usa_el_motor() -> void:  # AC-CFG-096 AC-CFG-097
	assert_bool(DetectorDeModoDeEntrada.soporta_toques()).is_equal(
		DisplayServer.is_touchscreen_available()
	)
