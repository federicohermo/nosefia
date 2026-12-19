## El nodo que escucha toques, mouse y teclas: traduce cada evento y avisa cuando el modo cambia.
extends GdUnitTestSuite

const M := ModoDeEntrada.Modo

var _avisos: Array[bool] = []


func before_test() -> void:
	_avisos = []
	DetectorDeModoDeEntrada.olvidar()


func after_test() -> void:
	DetectorDeModoDeEntrada.olvidar()


func _detector(modo: ModoDeEntrada.Modo = M.AUTOMATICO) -> DetectorDeModoDeEntrada:
	var detector: DetectorDeModoDeEntrada = auto_free(DetectorDeModoDeEntrada.new())
	add_child(detector)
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
		detector.atender(entrada)
		detector.atender(entrada)
		assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_false()
		assert_array(_avisos).is_equal([true, false])


func test_un_movimiento_sin_recorrido_y_un_boton_suelto_no_apagan() -> void:  # AC-CFG-049
	var detector := _detector()
	detector.atender(_toque())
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
	detector.atender(_movimiento())
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_false()


func test_sin_foco_se_olvidan_los_dedos_apoyados() -> void:  # AC-PLY-260
	var detector := _detector()
	for aviso: int in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		detector.atender(_toque())
		detector.notification(aviso)
		detector.atender(_movimiento())
		assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_false()


func test_escribir_en_un_campo_de_texto_no_apaga() -> void:  # AC-CFG-049
	var detector := _detector()
	detector.atender(_toque())
	for campo: Control in [LineEdit.new(), TextEdit.new()]:
		add_child(auto_free(campo))
		campo.grab_focus()
		detector.atender(_tecla())
		assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()


func test_en_los_modos_fijos_no_cambia_nada() -> void:  # AC-CFG-048
	var detector := _detector(M.TACTIL)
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


func test_la_url_fija_el_modo_tactil_por_la_sesion() -> void:
	var detector := _detector(M.TECLADO_Y_MOUSE)
	detector.aplicar_la_prueba(PartidaDePrueba.desde_busqueda("?tactil=1"))
	detector.atender(_movimiento())
	detector.preferir(M.TECLADO_Y_MOUSE)
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()
	assert_array(_avisos).is_equal([true])


func test_sin_partida_de_prueba_la_url_no_cambia_nada() -> void:
	var detector := _detector()
	detector.aplicar_la_prueba(null)
	detector.aplicar_la_prueba(PartidaDePrueba.desde_busqueda("?joystick=1"))
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_false()
