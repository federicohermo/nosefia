## El celular en el local con el dedo: el botón lo abre y lo cierra, la X cierra el libre y no el
## fijo, y girar en medio de la devolución no reinicia la cuenta.
extends "res://test/escenas/local_tactil.gd"

const AvanceDeDevolucion := preload("res://test/avance_de_devolucion.gd")
const RelojDePrueba := preload("res://test/reloj_de_prueba.gd")


func _sistema() -> CelularDelEmpleado:
	return _almacen.get_node("Interfaz/CelularDelEmpleado")


func _tecla_del_recordatorio() -> Control:
	return _almacen.get_node("Interfaz/PantallaDelCelular/Recordatorio/Tecla")


func test_el_boton_abre_y_cierra_y_la_x_cierra_el_libre() -> void:  # AC-INV-241
	await _abrir()
	assert_bool(_tecla_del_recordatorio().visible).is_false()
	await _tocar(ControlesTactiles.CELULAR)
	assert_bool(_sistema().celular().abierto()).is_true()
	assert_int(_sistema().celular().pantalla()).is_equal(Celular.Pantalla.MENU)
	assert_bool(_tecla_del_recordatorio().visible).is_false()
	await _tocar(ControlesTactiles.CELULAR)
	assert_bool(_sistema().celular().abierto()).is_false()
	await _tocar(ControlesTactiles.CELULAR)
	await _tocar(ControlesTactiles.SALIDA)
	assert_bool(_sistema().celular().abierto()).is_false()
	assert_bool(get_tree().paused).is_false()


func test_la_x_no_cierra_el_celular_fijo() -> void:  # AC-INV-241
	await _abrir()
	_sistema().mostrar_fijo(Conversacion.Interlocutor.JEFE)
	await _cuadros()
	await _tocar(ControlesTactiles.SALIDA)
	assert_bool(_sistema().celular().abierto()).is_true()


func test_girar_en_la_devolucion_no_reinicia_la_cuenta() -> void:  # AC-INV-249, AC-INV-275
	await _abrir()
	RelojDePrueba.avanzar_turno(
		_almacen.get_node("Servicios/RelojDelTurno"), Reglas.DURACION_DEL_TURNO
	)
	await _cuadros()
	var devolucion: PantallaDeDevolucion = _almacen.get("_pantalla")
	AvanceDeDevolucion.centrar_celular(devolucion)
	devolucion.set_process(false)
	var mensajes: Array = devolucion.get("_mensajes")
	assert_int(mensajes.size()).is_greater(1)
	var medio := DevolucionDelJefe.SEGUNDOS_ENTRE_MENSAJES / 2.0
	devolucion._process(medio)
	assert_int(devolucion.a_la_vista()).is_equal(1)
	get_window().size = Vector2i(390, 844)
	await _cuadros()
	assert_int(devolucion.a_la_vista()).is_equal(1)
	devolucion._process(medio)
	assert_int(devolucion.a_la_vista()).is_equal(2)
	var chat := _sistema().bandeja().mensajes_de(Conversacion.Interlocutor.JEFE)
	assert_int(chat.count(mensajes[0])).is_equal(1)


func test_cambiar_el_modo_en_la_devolucion_no_reinicia_la_cuenta() -> void:  # AC-INV-275
	await _abrir()
	RelojDePrueba.avanzar_turno(
		_almacen.get_node("Servicios/RelojDelTurno"), Reglas.DURACION_DEL_TURNO
	)
	await _cuadros()
	var devolucion: PantallaDeDevolucion = _almacen.get("_pantalla")
	AvanceDeDevolucion.centrar_celular(devolucion)
	devolucion.set_process(false)
	var mensajes: Array = devolucion.get("_mensajes")
	var medio := DevolucionDelJefe.SEGUNDOS_ENTRE_MENSAJES / 2.0
	devolucion._process(medio)
	assert_int(devolucion.a_la_vista()).is_equal(1)
	var detector: DetectorDeModoDeEntrada = auto_free(DetectorDeModoDeEntrada.new())
	add_child(detector)
	for modo: ModoDeEntrada.Modo in [M.TECLADO_Y_MOUSE, M.TACTIL]:
		detector.preferir(modo)
		get_viewport().size_changed.emit()
		await _cuadros()
		assert_int(devolucion.a_la_vista()).is_equal(1)
	devolucion._process(medio)
	assert_int(devolucion.a_la_vista()).is_equal(2)
	var chat := _sistema().bandeja().mensajes_de(Conversacion.Interlocutor.JEFE)
	assert_int(chat.count(mensajes[0])).is_equal(1)


func test_tocar_otra_fila_pasa_de_un_chat_al_otro_con_la_lista_a_la_vista() -> void:  # AC-INV-270
	await _abrir()
	var nota := Mensaje.new()
	nota.texto = "Una nota de prueba."
	_sistema().recibir_nota(nota)
	await _tocar(ControlesTactiles.CELULAR)
	var celular: PantallaDelCelular = _almacen.get_node("Interfaz/PantallaDelCelular")
	var filas: VBoxContainer = celular.get("_filas")
	assert_int(filas.get_child_count()).is_greater(1)
	(filas.get_child(0) as Button).pressed.emit()
	await _cuadros()
	assert_int(_sistema().celular().chat()).is_equal(Conversacion.Interlocutor.JEFE)
	assert_int(celular.get("_abierto")).is_equal(Conversacion.Interlocutor.JEFE)
	assert_bool((celular.get("_izquierda") as Control).is_visible_in_tree()).is_true()
	assert_bool((celular.get("_scroll") as Control).is_visible_in_tree()).is_true()
	(filas.get_child(filas.get_child_count() - 1) as Button).pressed.emit()
	await _cuadros()
	assert_int(_sistema().celular().chat()).is_equal(Conversacion.Interlocutor.NOTAS)
	assert_int(celular.get("_abierto")).is_equal(Conversacion.Interlocutor.NOTAS)
	assert_bool((celular.get("_izquierda") as Control).is_visible_in_tree()).is_true()
