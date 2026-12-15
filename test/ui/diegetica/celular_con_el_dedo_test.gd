## El celular en modo táctil: el dedo desplaza el chat y la lista sin apretar lo que toca, y al
## soltar queda una inercia corta. Los toques entran por `Input`, con sus copias de mouse.
extends GdUnitTestSuite

const ESCENA := preload("res://src/ui/diegetica/pantalla_del_celular.tscn")
const AvanceDeDevolucion := preload("res://test/avance_de_devolucion.gd")
const FOTO := preload("res://assets/ui/manada/celular/enrique.png")
const M := ModoDeEntrada.Modo
const CUADRO := 16667
const PASOS := 5
const TELEFONO := Vector2i(390, 844)
const TRAMO := "PISTA DE PRUEBA"

var _tamano_anterior := Vector2i.ZERO
var _detector: DetectorDeModoDeEntrada
var _pantalla: PantallaDelCelular
var _ahora: Array[int] = [0]
var _chats: Array[Conversacion.Interlocutor] = []
var _fotos: Array[int] = []
var _opciones: Array[bool] = []
var _tramos: Array[String] = []


func before_test() -> void:
	_tamano_anterior = get_window().size
	get_window().size = TELEFONO
	_detector = auto_free(DetectorDeModoDeEntrada.new())
	add_child(_detector)
	_detector.preferir(M.TACTIL)
	await get_tree().process_frame


func after_test() -> void:
	_dedo(Vector2.ZERO, false)
	DetectorDeModoDeEntrada.olvidar()
	get_window().size = _tamano_anterior
	await get_tree().process_frame


func _abrir() -> void:
	_chats.clear()
	_fotos.clear()
	_opciones.clear()
	_tramos.clear()
	if is_instance_valid(_pantalla):
		_pantalla.free()
	_pantalla = auto_free(ESCENA.instantiate())
	add_child(_pantalla)
	_ahora = [0]
	var reloj := _ahora
	_pantalla.set("_ahora", func() -> int: return reloj[0])
	_pantalla.chat_pedido.connect(
		func(quien: Conversacion.Interlocutor) -> void: _chats.append(quien)
	)
	_pantalla.foto_pedida.connect(func(indice: int) -> void: _fotos.append(indice))
	_pantalla.opcion_elegida.connect(func() -> void: _opciones.append(true))
	_pantalla.tramo_pedido.connect(
		func(_identidad: String, tramo: String) -> void: _tramos.append(tramo)
	)
	_pantalla.subir()
	_terminar_de_deslizar()


## El celular entra y el chat se desliza: los toques esperan a que lleguen.
func _terminar_de_deslizar() -> void:
	AvanceDeDevolucion.animar_celular(
		_pantalla, _ahora, int(PantallaDelCelular.RECORRIDO_COMPLETO * 1000000.0) + 25000
	)


func _mensaje(texto: String) -> Mensaje:
	var mensaje := Mensaje.new()
	mensaje.texto = texto
	return mensaje


func _conversacion() -> Conversacion:
	var conversacion := Conversacion.new()
	conversacion.nombre = "Contacto"
	for indice in 16:
		conversacion.mensajes.append(_mensaje("Mensaje %d de un historial largo." % indice))
	return conversacion


func _cuadros(cuantos: int = 4) -> void:
	for _cuadro in cuantos:
		await get_tree().process_frame


## Un chat que termina en una foto y una opción, parado en el último mensaje.
func _abrir_un_chat(con_tramo: bool = false) -> void:
	_abrir()
	var conversacion := _conversacion()
	if con_tramo:
		var con_pista := _mensaje(TRAMO + " y el resto.")
		con_pista.identidad = "prueba"
		con_pista.tramo_de_pista = "tramo"
		con_pista.texto_del_tramo = TRAMO
		con_pista.pista = "2A"
		conversacion.mensajes.append(con_pista)
	var foto := _mensaje("")
	foto.foto = FOTO
	conversacion.mensajes.append(foto)
	_pantalla.mostrar_chat(conversacion, conversacion.mensajes, false, 1)
	_pantalla.mostrar_opcion("Seguir")
	_terminar_de_deslizar()
	await _cuadros()


func _abrir_el_menu() -> void:
	_abrir()
	var conversaciones: Array[Conversacion] = []
	for quien: int in Conversacion.Interlocutor.values():
		var conversacion := _conversacion()
		conversacion.interlocutor = quien as Conversacion.Interlocutor
		conversacion.nombre = "Contacto %d" % quien
		conversaciones.append(conversacion)
	_pantalla.mostrar_menu(Bandeja.new(conversaciones))
	await _cuadros()


func _scroll() -> ScrollContainer:
	return _pantalla.get("_scroll")


func _lista() -> VBoxContainer:
	return _pantalla.get("_mensajes")


func _al_final() -> int:
	var barra := _scroll().get_v_scroll_bar()
	return int(barra.max_value - barra.page)


## El centro de la parte visible del control. La opción fija vive fuera del historial.
func _punto(control: Control) -> Vector2:
	if not _scroll().is_ancestor_of(control):
		return control.get_global_rect().get_center()
	return control.get_global_rect().intersection(_scroll().get_global_rect()).get_center()


func _foto() -> Control:
	return _lista().find_children("*", "TextureButton", true, false)[0]


func _burbuja_de_texto() -> Control:
	var burbujas: Array = _pantalla.get("_burbujas")
	return burbujas[burbujas.size() - 4]


func _entregar(evento: InputEvent) -> void:
	Input.parse_input_event(evento)
	Input.flush_buffered_events()


func _dedo(en: Vector2, apoyado: bool) -> void:
	var toque := InputEventScreenTouch.new()
	toque.position = en
	toque.pressed = apoyado
	_entregar(toque)


## Apoya en `desde` y lleva el dedo en cuadros parejos. Contesta dónde quedó, sin levantarlo.
func _deslizar(desde: Vector2, recorrido: Vector2) -> Vector2:
	_dedo(desde, true)
	var en := desde
	for _paso in PASOS:
		_ahora[0] += CUADRO
		var arrastre := InputEventScreenDrag.new()
		arrastre.relative = recorrido / PASOS
		en += arrastre.relative
		arrastre.position = en
		_entregar(arrastre)
	return en


func _tocar(en: Vector2) -> void:
	_dedo(en, true)
	_dedo(en, false)
	await _cuadros(2)


func _avanzar(cuadros: int) -> void:
	for _cuadro in cuadros:
		_ahora[0] += CUADRO
		_pantalla._process(0.0)


func test_arrastrar_desde_un_mensaje_una_foto_o_la_opcion_no_los_aprieta() -> void:  # AC-INV-242
	await _abrir_un_chat(true)
	var tramo: RichTextLabel
	for texto: RichTextLabel in _lista().find_children("*", "RichTextLabel", true, false):
		if texto.get_parsed_text().begins_with(TRAMO):
			tramo = texto
	for control: Control in [_burbuja_de_texto(), _foto(), _pantalla.opcion(), tramo]:
		if _scroll().is_ancestor_of(control):
			_scroll().ensure_control_visible(control)
		await _cuadros()
		var antes := _scroll().scroll_vertical
		var desde := _punto(control)
		if control == tramo:
			desde = tramo.get_global_rect().position + Vector2(20, 14)
		var en := _deslizar(desde, Vector2(0, 160))
		assert_int(_scroll().scroll_vertical).is_less(antes)
		_ahora[0] += 500000
		_dedo(en, false)
		await _cuadros()
		assert_array(_fotos).is_empty()
		assert_array(_opciones).is_empty()
		assert_array(_tramos).is_empty()


func test_en_vertical_la_opcion_fija_tambien_se_arrastra() -> void:  # AC-INV-242
	# Abierto en vertical, y girado a vertical con la opción ya en el historial.
	for al_abrir: Vector2i in [TELEFONO, Vector2i(1920, 1080)]:
		get_window().size = al_abrir
		await _cuadros(2)
		await _abrir_un_chat()
		get_window().size = TELEFONO
		await _cuadros()
		var opcion := _pantalla.opcion()
		var centro := opcion.get_global_transform_with_canvas() * (opcion.size / 2.0)
		var antes := _scroll().scroll_vertical
		# Suelta todavía adentro del botón: lo que evita que la elija es el arrastre.
		var en := _deslizar(centro, Vector2(0, opcion.get_global_rect().size.y / 3.0))
		assert_int(_scroll().scroll_vertical).is_less(antes)
		_ahora[0] += 500000
		_dedo(en, false)
		await _cuadros()
		assert_array(_opciones).is_empty()
		await _tocar(centro)
		assert_array(_opciones).has_size(1)


func test_un_toque_sin_moverse_aprieta() -> void:  # AC-INV-242
	await _abrir_un_chat(true)
	_scroll().ensure_control_visible(_foto())
	await _cuadros()
	await _tocar(_punto(_foto()))
	assert_array(_fotos).has_size(1)
	_scroll().scroll_vertical = _al_final()
	await _cuadros()
	await _tocar(_punto(_pantalla.opcion()))
	assert_array(_opciones).has_size(1)


func test_un_toque_sobre_el_tramo_rojo_pide_la_pista() -> void:  # AC-INV-041, AC-INV-242
	for modo: ModoDeEntrada.Modo in [M.TACTIL, M.TECLADO_Y_MOUSE]:
		_detector.preferir(modo)
		await _abrir_un_chat(true)
		var tramo: RichTextLabel
		for texto: RichTextLabel in _lista().find_children("*", "RichTextLabel", true, false):
			if texto.get_parsed_text().begins_with(TRAMO):
				tramo = texto
		_scroll().ensure_control_visible(tramo)
		await _cuadros()
		var en := tramo.get_global_rect().position + Vector2(20, 14)
		if modo == M.TACTIL:
			await _tocar(en)
		else:
			_arrastrar_con_el_mouse(en, Vector2.ZERO)
			await _cuadros(2)
		assert_array(_tramos).override_failure_message("modo %d" % modo).is_equal(["tramo"])


func test_arrastrar_una_fila_desplaza_la_lista_y_no_abre_el_chat() -> void:  # AC-INV-243
	await _abrir_el_menu()
	var fila: Control = _lista().get_child(1)
	var en := _deslizar(_punto(fila), Vector2(0, -160))
	assert_int(_scroll().scroll_vertical).is_greater(0)
	_ahora[0] += 500000
	_dedo(en, false)
	await _cuadros()
	assert_array(_chats).is_empty()
	# El arrastre anterior no deja al dedo agarrado de su fila: el toque siguiente abre.
	_scroll().scroll_vertical = 0
	await _cuadros()
	await _tocar(_punto(_lista().get_child(0)))
	assert_array(_chats).has_size(1)


func test_la_ayuda_no_nombra_la_rueda_en_modo_tactil() -> void:  # AC-INV-244
	await _abrir_un_chat()
	var ayuda: Label = _pantalla.get("_ayuda")
	assert_str(ayuda.text).is_equal(PantallaDelCelular.AYUDA_TACTIL)
	assert_str(ayuda.text).not_contains("RUEDA")
	_detector.preferir(M.TECLADO_Y_MOUSE)
	var movimiento := InputEventMouseMotion.new()
	movimiento.relative = Vector2(5, 5)
	_entregar(movimiento)
	assert_str(ayuda.text).is_equal(PantallaDelCelular.AYUDA)


func test_con_mouse_la_lista_no_se_arrastra_y_el_chat_queda_donde_se_suelta() -> void:
	# AC-INV-244, AC-INV-245
	_detector.preferir(M.TECLADO_Y_MOUSE)
	await _abrir_el_menu()
	var centro := _punto(_lista().get_child(1))
	_arrastrar_con_el_mouse(centro, Vector2(0, -160))
	assert_int(_scroll().scroll_vertical).is_zero()
	await _abrir_un_chat()
	var antes := _scroll().scroll_vertical
	# Sobre un mensaje: con mouse, un botón se queda con el clic y no arrastra.
	_arrastrar_con_el_mouse(_scroll().get_global_rect().position + Vector2(60, 60), Vector2(0, 160))
	var soltado := _scroll().scroll_vertical
	assert_int(soltado).is_less(antes)
	_avanzar(30)
	assert_int(_scroll().scroll_vertical).is_equal(soltado)


func _arrastrar_con_el_mouse(desde: Vector2, recorrido: Vector2) -> void:
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.pressed = true
	clic.position = desde
	get_viewport().push_input(clic, true)
	var en := desde
	for _paso in PASOS:
		_ahora[0] += CUADRO
		var movimiento := InputEventMouseMotion.new()
		movimiento.relative = recorrido / PASOS
		en += movimiento.relative
		movimiento.position = en
		movimiento.button_mask = MOUSE_BUTTON_MASK_LEFT
		get_viewport().push_input(movimiento, true)
	var suelto := clic.duplicate() as InputEventMouseButton
	suelto.pressed = false
	suelto.position = en
	get_viewport().push_input(suelto, true)


func test_arrastrar_sobre_lo_que_tapa_al_celular_no_lo_desplaza() -> void:  # AC-INV-242
	await _abrir_un_chat()
	var capa: CanvasLayer = auto_free(CanvasLayer.new())
	capa.layer = _pantalla.layer + 1
	var encima := Control.new()
	encima.size = Vector2(get_window().size)
	capa.add_child(encima)
	add_child(capa)
	await _cuadros()
	var antes := _scroll().scroll_vertical
	var en := _deslizar(_scroll().get_global_rect().get_center(), Vector2(0, 160))
	assert_int(_scroll().scroll_vertical).is_equal(antes)
	_dedo(en, false)


func test_al_soltar_en_movimiento_sigue_un_poco_y_se_detiene() -> void:  # AC-INV-245
	await _abrir_un_chat()
	var en := _deslizar(_scroll().get_global_rect().get_center(), Vector2(0, 100))
	var soltado := _scroll().scroll_vertical
	_dedo(en, false)
	_avanzar(30)
	var quieto := _scroll().scroll_vertical
	assert_int(quieto).is_less(soltado)
	_avanzar(10)
	assert_int(_scroll().scroll_vertical).is_equal(quieto)
	_scroll().scroll_vertical = 30
	await _cuadros()
	_dedo(_deslizar(_scroll().get_global_rect().get_center(), Vector2(0, 100)), false)
	_avanzar(30)
	assert_int(_scroll().scroll_vertical).is_zero()


func test_la_lista_tambien_sigue_al_soltar() -> void:  # AC-INV-245
	await _abrir_el_menu()
	var en := _deslizar(_punto(_lista().get_child(2)), Vector2(0, -100))
	var soltado := _scroll().scroll_vertical
	_dedo(en, false)
	_avanzar(30)
	assert_int(_scroll().scroll_vertical).is_greater(soltado)


func test_el_dedo_quieto_antes_de_soltar_no_deja_inercia() -> void:  # AC-INV-245
	await _abrir_un_chat()
	var en := _deslizar(_scroll().get_global_rect().get_center(), Vector2(0, 100))
	var soltado := _scroll().scroll_vertical
	_ahora[0] += 200000
	_dedo(en, false)
	_avanzar(30)
	assert_int(_scroll().scroll_vertical).is_equal(soltado)


func test_un_toque_cambiar_de_vista_o_cerrar_detienen_la_inercia() -> void:  # AC-INV-245
	await _abrir_un_chat()
	var centro := _scroll().get_global_rect().get_center()
	_dedo(_deslizar(centro, Vector2(0, 100)), false)
	_avanzar(2)
	_dedo(centro, true)
	var apoyado := _scroll().scroll_vertical
	_avanzar(20)
	assert_int(_scroll().scroll_vertical).is_equal(apoyado)
	_dedo(centro, false)
	_dedo(_deslizar(centro, Vector2(0, 100)), false)
	_pantalla.bajar()
	var al_cerrar := _scroll().scroll_vertical
	_avanzar(5)
	assert_int(_scroll().scroll_vertical).is_equal(al_cerrar)
	await _abrir_un_chat()
	var conversacion := _conversacion()
	_dedo(_deslizar(centro, Vector2(0, 100)), false)
	_pantalla.mostrar_chat(conversacion, conversacion.mensajes, false, 1)
	await _cuadros()
	_avanzar(20)
	assert_int(_scroll().scroll_vertical).is_equal(_al_final())


func test_un_mensaje_no_corta_el_arrastre_ni_la_inercia() -> void:  # AC-INV-246
	await _abrir_un_chat()
	var centro := _scroll().get_global_rect().get_center()
	# Parado en el último mensaje, que es cuando una llegada bajaría la lista.
	var en := _deslizar(centro, Vector2(0, -40))
	var antes := _scroll().scroll_vertical
	assert_int(antes).is_equal(_al_final())
	var mensajes := _lista().get_child_count()
	_pantalla.recibir(_mensaje("Llega mientras se arrastra."), 17)
	await _cuadros()
	assert_int(_lista().get_child_count()).is_greater(mensajes)
	assert_int(_scroll().scroll_vertical).is_equal(antes)
	var arrastre := InputEventScreenDrag.new()
	arrastre.relative = Vector2(0, 100)
	arrastre.position = en + arrastre.relative
	_entregar(arrastre)
	var soltado := _scroll().scroll_vertical
	assert_int(soltado).is_less(antes)
	_dedo(arrastre.position, false)
	_pantalla.recibir(_mensaje("Llega durante la inercia."), 18)
	await _cuadros()
	assert_int(_scroll().scroll_vertical).is_equal(soltado)
	_avanzar(5)
	assert_int(_scroll().scroll_vertical).is_less(soltado)


func test_el_buscador_filtra_y_al_cerrar_suelta_el_foco() -> void:  # AC-INV-251
	await _abrir_el_menu()
	var buscador: LineEdit = _pantalla.get("_busqueda")
	var filas := _lista().get_child_count()
	buscador.grab_focus()
	var tecla := InputEventKey.new()
	tecla.keycode = KEY_2
	tecla.unicode = "2".unicode_at(0)
	tecla.pressed = true
	_entregar(tecla)
	await _cuadros()
	assert_str(buscador.text).is_equal("2")
	assert_int(_lista().get_child_count()).is_between(1, filas - 1)
	_pantalla.bajar()
	assert_bool(buscador.has_focus()).is_false()
