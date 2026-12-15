## El celular en apaisado táctil: una app a pantalla completa con la lista a la izquierda y el chat
## a la derecha. Cada caso arma el modo táctil antes de abrir el celular.
extends GdUnitTestSuite

const ESCENA := preload("res://src/ui/diegetica/pantalla_del_celular.tscn")
const COMPUTADORA := preload("res://src/ui/diegetica/pantalla_de_computadora.tscn")
const AvanceDeDevolucion := preload("res://test/avance_de_devolucion.gd")
const FOTO := preload("res://assets/ui/manada/celular/enrique.png")
const M := ModoDeEntrada.Modo
const TELEFONO := Vector2i(844, 390)
## Un teléfono apaisado con la barra del navegador: el alto que queda es el más bajo que se juega.
const BAJO := Vector2i(915, 340)
const TABLET := Vector2i(1180, 820)
const VERTICAL := Vector2i(390, 844)
const APAISADOS: Array[Vector2i] = [BAJO, TELEFONO, TABLET]
## Las burbujas de un renglón que el historial muestra sin desplazar.
const BURBUJAS_A_LA_VISTA := 3
## La letra más chica que se lee sin zoom, en puntos.
const LETRA_LEGIBLE := 16.0
## Lo que un dedo acierta, en puntos.
const LADO_PARA_UN_DEDO := 44.0
const CUADRO := 16667
const PASOS := 5

var _tamano_anterior := Vector2i.ZERO
var _detector: DetectorDeModoDeEntrada
var _pantalla: PantallaDelCelular
var _ahora: Array[int] = [0]
var _chats: Array[Conversacion.Interlocutor] = []
var _volvio: Array[bool] = []


func before_test() -> void:
	_tamano_anterior = get_window().size
	_detector = auto_free(DetectorDeModoDeEntrada.new())
	add_child(_detector)
	_detector.preferir(M.TACTIL)


func after_test() -> void:
	_dedo(Vector2.ZERO, false)
	DetectorDeModoDeEntrada.olvidar()
	get_window().size = _tamano_anterior
	await get_tree().process_frame
	await get_tree().process_frame


func _girar(tamano: Vector2i) -> void:
	get_window().size = tamano
	await get_tree().process_frame
	await get_tree().process_frame


func _cuadros(cuantos: int = 4) -> void:
	for _cuadro in cuantos:
		await get_tree().process_frame


## El botón del celular del modo táctil, donde lo ponen los controles en esta pantalla.
func _zona_del_boton(tamano: Vector2i) -> Rect2:
	var unidad := mini(tamano.x, tamano.y) / ControlesTactiles.LADO_CORTO_DEL_DISENO
	var lado := PantallaDelCelular.LADO_DEL_BOTON
	var esquina := ControlesTactiles.ESQUINA_DEL_CELULAR
	var punto := Vector2(tamano.x / unidad - esquina.x - lado, esquina.y)
	return Rect2(punto * unidad, Vector2.ONE * lado * unidad)


## La pausa o la salida del modo táctil, arriba a la izquierda.
func _zona_de_la_salida(tamano: Vector2i) -> Rect2:
	var unidad := mini(tamano.x, tamano.y) / ControlesTactiles.LADO_CORTO_DEL_DISENO
	var lado := ControlesTactiles.LADO_DE_LA_SALIDA
	return Rect2(ControlesTactiles.ESQUINA_DE_LA_SALIDA * unidad, Vector2.ONE * lado * unidad)


func _abrir(tamano: Vector2i, subir: bool = true) -> void:
	await _girar(tamano)
	_chats.clear()
	_volvio.clear()
	if is_instance_valid(_pantalla):
		_pantalla.free()
	_pantalla = auto_free(ESCENA.instantiate())
	add_child(_pantalla)
	_ahora = [0]
	var reloj := _ahora
	_pantalla.set("_ahora", func() -> int: return reloj[0])
	_pantalla.zona_del_boton = _zona_del_boton(tamano)
	_pantalla.chat_pedido.connect(
		func(quien: Conversacion.Interlocutor) -> void: _chats.append(quien)
	)
	_pantalla.volver_pedido.connect(func() -> void: _volvio.append(true))
	if subir:
		_pantalla.subir()
		_terminar()
		await _cuadros()


func _terminar() -> void:
	AvanceDeDevolucion.animar_celular(
		_pantalla, _ahora, int(PantallaDelCelular.RECORRIDO_COMPLETO * 1000000.0) + 25000
	)


func _telefono() -> Control:
	return _pantalla.get("_telefono")


func _izquierda() -> Control:
	return _pantalla.get("_izquierda")


func _scroll() -> ScrollContainer:
	return _pantalla.get("_scroll")


func _scroll_de_la_lista() -> ScrollContainer:
	return _pantalla.get("_scroll_de_la_lista")


func _filas() -> VBoxContainer:
	return _pantalla.get("_filas")


func _en_pantalla(control: Control) -> Rect2:
	return control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)


func _mensaje(texto: String) -> Mensaje:
	var mensaje := Mensaje.new()
	mensaje.texto = texto
	return mensaje


func _conversacion(
	quien: Conversacion.Interlocutor = Conversacion.Interlocutor.JEFE
) -> Conversacion:
	var conversacion := Conversacion.new()
	conversacion.interlocutor = quien
	conversacion.nombre = "Contacto %d" % quien
	for indice in 16:
		conversacion.mensajes.append(_mensaje("Mensaje %d de un historial largo." % indice))
	return conversacion


## Una conversación por cada interlocutor, en el orden de la bandeja.
func _bandeja_con_todos() -> Bandeja:
	var conversaciones: Array[Conversacion] = []
	for quien: int in Conversacion.Interlocutor.values():
		conversaciones.append(_conversacion(quien as Conversacion.Interlocutor))
	return Bandeja.new(conversaciones)


## Lo que lleva un chat de verdad: una foto, un mensaje con error de red y una opción.
func _con_todo(conversacion: Conversacion) -> Conversacion:
	var foto := Mensaje.new()
	foto.foto = PlaceholderTexture2D.new()
	(foto.foto as PlaceholderTexture2D).size = Vector2(400, 300)
	foto.hora = "21:30"
	conversacion.mensajes.append(foto)
	var fallido := Mensaje.new()
	fallido.texto = "No salió."
	fallido.con_error = true
	fallido.propio = true
	fallido.hora = "21:31"
	conversacion.mensajes.append(fallido)
	return conversacion


func _abrir_el_chat(conversacion: Conversacion, fijo: bool = false) -> void:
	_pantalla.mostrar_chat(conversacion, conversacion.mensajes, fijo, 1)
	_terminar()
	await _cuadros()


func _marcada(fila: Control) -> bool:
	var estilo := fila.get_theme_stylebox(&"normal") as StyleBoxFlat
	return estilo.bg_color == PantallaDelCelular.FILA_MARCADA


## Lo que se lee o se aprieta en el teléfono, fuera de la barra de estado. Lo que asoma de un
## historial cuenta sólo si se ve por él.
func _contenido_a_la_vista() -> Array[Control]:
	var barra := _pantalla.barra_de_estado()
	var historiales: Array[ScrollContainer] = [_scroll(), _scroll_de_la_lista()]
	var contenido: Array[Control] = []
	for nodo: Node in _telefono().find_children("*", "Control", true, false):
		var control := nodo as Control
		if not control.is_visible_in_tree() or control.name == "Funda":
			continue
		var se_ve := control is Label or control is RichTextLabel or control is LineEdit
		se_ve = se_ve or control is BaseButton or control is TextureRect
		if not se_ve or barra.is_ancestor_of(control):
			continue
		var recortado := false
		for historial: ScrollContainer in historiales:
			if (
				historial.is_ancestor_of(control)
				and not _en_pantalla(historial).intersects(_en_pantalla(control))
			):
				recortado = true
		if not recortado:
			contenido.append(control)
	return contenido


## La letra de un texto, en puntos de la pantalla.
func _letra_en_pantalla(control: Control) -> float:
	var propiedad := &"normal_font_size" if control is RichTextLabel else &"font_size"
	var escala := control.get_global_transform_with_canvas().get_scale().y
	return control.get_theme_font_size(propiedad) * escala


func _alcanza_para_un_dedo(control: Control) -> void:
	var lado := _en_pantalla(control).size
	(
		assert_float(minf(lado.x, lado.y))
		. override_failure_message("%s mide %s en la pantalla" % [control.name, lado])
		. is_greater_equal(LADO_PARA_UN_DEDO - 1e-3)
	)


func _leer_sin_zoom(tamano: Vector2i) -> int:
	var leidos := 0
	for clase: String in ["Label", "RichTextLabel", "Button", "LineEdit"]:
		for nodo: Node in _telefono().find_children("*", clase, true, false):
			var texto := nodo as Control
			if not texto.is_visible_in_tree():
				continue
			if texto.get("text") == "" and not texto is LineEdit:
				continue
			leidos += 1
			(
				assert_float(_letra_en_pantalla(texto))
				. override_failure_message("«%s» no se lee en %s" % [texto.get("text"), tamano])
				. is_greater_equal(LETRA_LEGIBLE)
			)
	return leidos


## El pie de la columna derecha mide un renglón de dedo: no hay dos botones uno sobre otro.
func _en_un_renglon(que: String, tamano: Vector2i) -> void:
	var alto := _en_pantalla(_pantalla.get("_pie")).size.y
	(
		assert_float(alto)
		. override_failure_message("%s ocupan %s de alto en %s" % [que, alto, tamano])
		. is_less(2.0 * LADO_PARA_UN_DEDO)
	)


func test_la_lista_y_la_columna_vacia_llenan_la_pantalla() -> void:  # AC-INV-270
	for tamano: Vector2i in APAISADOS:
		await _abrir(tamano)
		_pantalla.mostrar_menu(_bandeja_con_todos())
		_terminar()
		await _cuadros()
		var pantalla := Rect2(Vector2.ZERO, Vector2(tamano))
		var telefono := _en_pantalla(_telefono())
		(
			assert_bool(
				telefono.grow(0.5).encloses(pantalla) and pantalla.grow(0.5).encloses(telefono)
			)
			. is_true()
		)
		assert_bool((_telefono().get_node("Funda") as Control).visible).is_false()
		var marco := _telefono().get_theme_stylebox(&"panel") as StyleBoxFlat
		assert_bool(marco.bg_color == PantallaDelCelular.FONDO_DE_LA_PANTALLA).is_true()
		var lista := _en_pantalla(_izquierda())
		var ancho := lista.size.x / pantalla.size.x
		(
			assert_float(ancho)
			. override_failure_message("la lista mide %s del ancho" % ancho)
			. is_between(0.28, 0.4)
		)
		assert_float(lista.position.x).is_less(pantalla.size.x / 2.0)
		assert_int(_filas().get_child_count()).is_equal(Conversacion.Interlocutor.size())
		assert_bool(_scroll().is_visible_in_tree()).is_false()
		assert_bool((_pantalla.get("_cabecera") as Control).is_visible_in_tree()).is_false()
		assert_int((_pantalla.get("_mensajes") as Control).get_child_count()).is_zero()
		assert_bool((_pantalla.get("_busqueda") as Control).is_visible_in_tree()).is_true()


func test_tocar_una_fila_abre_el_chat_a_la_derecha_sin_deslizar_y_la_marca() -> void:  # AC-INV-270
	await _abrir(TELEFONO)
	var bandeja := _bandeja_con_todos()
	_pantalla.mostrar_menu(bandeja)
	await _cuadros()
	var filas := _filas()
	(filas.get_child(1) as Button).pressed.emit()
	assert_array(_chats).is_equal([Conversacion.Interlocutor.PROVEEDOR])
	var conversacion := bandeja.conversacion_de(Conversacion.Interlocutor.PROVEEDOR)
	_pantalla.mostrar_chat(conversacion, bandeja.mensajes_de(conversacion.interlocutor), false, 1)
	assert_bool(_pantalla.call("_desliza")).is_false()
	await _cuadros()
	assert_bool(_izquierda().is_visible_in_tree()).is_true()
	assert_bool(_scroll().is_visible_in_tree()).is_true()
	assert_float(_en_pantalla(_scroll()).position.x).is_greater_equal(
		_en_pantalla(_izquierda()).end.x
	)
	for indice in filas.get_child_count():
		assert_bool(_marcada(filas.get_child(indice))).is_equal(indice == 1)
	# Otra fila: el celular vuelve al menú y abre el otro chat. La del chat abierto no hace nada.
	(filas.get_child(1) as Button).pressed.emit()
	assert_array(_chats).has_size(1)
	assert_array(_volvio).is_empty()
	(filas.get_child(0) as Button).pressed.emit()
	assert_array(_volvio).has_size(1)
	assert_array(_chats).is_equal(
		[Conversacion.Interlocutor.PROVEEDOR, Conversacion.Interlocutor.JEFE]
	)
	_pantalla.mostrar_menu(bandeja)
	for fila in _filas().get_children():
		assert_bool(_marcada(fila)).is_false()


func test_el_buscador_filtra_la_lista_y_al_cerrar_se_vacia_y_suelta_el_foco() -> void:  # AC-INV-251
	await _abrir(TELEFONO)
	var bandeja := _bandeja_con_todos()
	_pantalla.mostrar_menu(bandeja)
	await _cuadros()
	var buscador: LineEdit = _pantalla.get("_busqueda")
	var todas := _filas().get_child_count()
	buscador.grab_focus()
	var buscado := _conversacion(Conversacion.Interlocutor.JEFE).nombre
	buscador.text = buscado
	buscador.text_changed.emit(buscado)
	await _cuadros()
	assert_int(_filas().get_child_count()).is_between(1, todas - 1)
	_pantalla.bajar()
	assert_bool(buscador.has_focus()).is_false()
	assert_str(buscador.text).is_empty()


func test_un_mensaje_de_otro_contacto_actualiza_su_fila_y_no_cambia_el_chat() -> void:  # AC-INV-270
	await _abrir(TELEFONO)
	var bandeja := _bandeja_con_todos()
	_pantalla.mostrar_menu(bandeja)
	var abierto := bandeja.conversacion_de(Conversacion.Interlocutor.JEFE)
	var otro := Conversacion.Interlocutor.YASMIN
	await _abrir_el_chat(abierto)
	var mensajes: Control = _pantalla.get("_mensajes")
	var en_el_chat := mensajes.get_child_count()
	var fila: Control = _filas().get_child(otro)
	var cuenta := fila.find_child("NoLeidos", true, false).get_child(0) as Label
	var antes := cuenta.text
	assert_bool(bandeja.recibir(otro, _mensaje("Llegó de otro contacto."))).is_true()
	_pantalla.mostrar_no_leidos(bandeja.no_leidos_totales())
	await _cuadros()
	var nueva: Control = _filas().get_child(otro)
	var cuenta_nueva := nueva.find_child("NoLeidos", true, false).get_child(0) as Label
	assert_str(cuenta_nueva.text).is_not_equal(antes)
	assert_str(cuenta_nueva.text).is_equal(str(bandeja.no_leidos(otro)))
	assert_int(mensajes.get_child_count()).is_equal(en_el_chat)
	assert_bool(_marcada(_filas().get_child(Conversacion.Interlocutor.JEFE))).is_true()


func test_el_chat_fijo_ocupa_la_pantalla_sin_la_lista_y_sin_cerrarse() -> void:  # AC-INV-271
	for tamano: Vector2i in APAISADOS:
		await _abrir(tamano)
		_pantalla.mostrar_menu(_bandeja_con_todos())
		await _abrir_el_chat(_conversacion(), true)
		assert_bool(_izquierda().is_visible_in_tree()).is_false()
		assert_bool((_pantalla.get("_volver") as Control).visible).is_false()
		var ancho := _en_pantalla(_scroll()).size.x
		assert_float(ancho).is_greater(tamano.x * 0.8)


func test_la_hora_no_pisa_los_botones_y_el_celular_no_reserva_la_franja() -> void:  # AC-INV-271
	for tamano: Vector2i in APAISADOS:
		await _abrir(tamano)
		var conversacion := _con_todo(_conversacion())
		_pantalla.mostrar_menu(Bandeja.new([conversacion] as Array[Conversacion]))
		await _abrir_el_chat(conversacion)
		var pantalla := Rect2(Vector2.ZERO, Vector2(tamano))
		var botones: Array[Rect2] = [_zona_del_boton(tamano), _zona_de_la_salida(tamano)]
		var barra := _pantalla.barra_de_estado()
		var iconos := barra.find_children("*Wifi", "TextureRect", false, false)
		iconos.append(barra.get_node("Hora"))
		for icono: Control in iconos:
			if not icono.visible:
				continue
			var dibujo := _en_pantalla(icono)
			assert_bool(pantalla.encloses(dibujo)).is_true()
			for boton in botones:
				assert_bool(boton.intersects(dibujo)).is_false()
		_scroll().scroll_vertical = 0
		await _cuadros()
		var vistos := _contenido_a_la_vista()
		assert_int(vistos.size()).is_greater(5)
		var franja := ControlesTactiles.franja_de_arriba(Vector2(tamano))
		var arriba := INF
		for control: Control in vistos:
			var lugar := _en_pantalla(control)
			arriba = minf(arriba, lugar.position.y)
			for boton in botones:
				(
					assert_bool(boton.intersects(lugar))
					. override_failure_message("%s pisa un botón táctil" % control.name)
					. is_false()
				)
		(
			assert_float(arriba)
			. override_failure_message("el celular deja libre la franja de %s" % franja)
			. is_less(franja.end.y)
		)


func test_el_historial_muestra_tres_burbujas_con_la_cabecera_de_un_renglon() -> void:  # AC-INV-277
	for tamano: Vector2i in APAISADOS:
		await _abrir(tamano)
		var conversacion := _conversacion()
		conversacion.mensajes.clear()
		for indice in BURBUJAS_A_LA_VISTA * 2:
			conversacion.mensajes.append(_mensaje("Hola %d" % indice))
		conversacion.mensajes.append(_mensaje("palabra ".repeat(40)))
		_pantalla.mostrar_menu(Bandeja.new([conversacion] as Array[Conversacion]))
		await _abrir_el_chat(conversacion)
		_scroll().scroll_vertical = 0
		await _cuadros()
		var historial := _en_pantalla(_scroll())
		var enteras := 0
		for burbuja: Control in _pantalla.get("_burbujas"):
			enteras += int(historial.grow(0.5).encloses(_en_pantalla(burbuja)))
		(
			assert_int(enteras)
			. override_failure_message("el historial muestra %d burbujas en %s" % [enteras, tamano])
			. is_greater_equal(BURBUJAS_A_LA_VISTA)
		)
		_el_texto_de_las_burbujas_se_ve_entero(tamano)
		var titulo: Control = _pantalla.get("_titulo")
		var foto: Control = _pantalla.get("_avatar_del_chat")
		assert_bool((_pantalla.get("_subtitulo") as Control).visible).is_false()
		assert_float(_en_pantalla(titulo).get_center().y).is_equal_approx(
			_en_pantalla(foto).get_center().y, 2.0
		)
	var cabecera: Control = _pantalla.get("_cabecera")
	assert_float(cabecera.custom_minimum_size.y).is_equal(0.0)
	var de_la_escena: Control = auto_free(ESCENA.instantiate()).get("_cabecera")
	assert_float(de_la_escena.custom_minimum_size.y).is_greater(0.0)
	await _girar(VERTICAL)
	await _cuadros()
	assert_float(cabecera.custom_minimum_size.y).is_equal(de_la_escena.custom_minimum_size.y)


func test_entra_y_sale_por_el_borde_inferior() -> void:  # AC-INV-271
	await _abrir(TELEFONO, false)
	_pantalla.subir()
	await _cuadros()
	assert_float(_en_pantalla(_telefono()).position.y).is_greater_equal(float(TELEFONO.y))
	_terminar()
	assert_float(_en_pantalla(_telefono()).position.y).is_less(1.0)
	_pantalla.bajar()
	await _cuadros()
	assert_float(_en_pantalla(_telefono()).position.y).is_greater_equal(0.0)
	_terminar()
	assert_bool(_telefono().visible).is_false()


func test_el_dedo_acierta_y_el_texto_se_lee_en_dos_columnas() -> void:  # AC-INV-272
	for tamano: Vector2i in APAISADOS:
		await _abrir(tamano)
		var conversacion := _con_todo(_conversacion())
		conversacion.ofrece_pedido = true
		var bandeja := Bandeja.new([conversacion] as Array[Conversacion])
		_pantalla.mostrar_menu(bandeja)
		await _cuadros()
		var leidos := _leer_sin_zoom(tamano)
		for fila in _filas().get_children():
			_alcanza_para_un_dedo(fila)
		_alcanza_para_un_dedo(_pantalla.get("_busqueda"))
		_pantalla.mostrar_chat(
			conversacion, conversacion.mensajes, false, 1, Celular.AL_FINAL, true
		)
		_pantalla.mostrar_opcion("Seguir")
		await _cuadros()
		leidos += _leer_sin_zoom(tamano)
		_alcanza_para_un_dedo(_pantalla.get("_volver"))
		_alcanza_para_un_dedo(_pantalla.opcion())
		for boton: Control in (_pantalla.get("_respuestas") as Control).get_children():
			_alcanza_para_un_dedo(boton)
		_pantalla.pedido = PedidoAlProveedor.new(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA + 3)
		_pantalla.mostrar_chat(conversacion, conversacion.mensajes, false, 1)
		await _cuadros()
		var hacer: Button = _pantalla.get("_hacer_pedido")
		_alcanza_para_un_dedo(hacer)
		hacer.pressed.emit()
		await _cuadros()
		_alcanza_para_un_dedo(_pantalla.get("_enviar_pedido"))
		var casillas := (_pantalla.get("_mensajes") as Node).find_children(
			"Casilla", "CheckBox", true, false
		)
		assert_array(casillas).is_not_empty()
		for casilla: Control in casillas:
			_alcanza_para_un_dedo(casilla)
		leidos += _leer_sin_zoom(tamano)
		assert_int(leidos).is_greater(10)


func test_la_opcion_y_las_respuestas_quedan_al_pie_de_la_columna_derecha() -> void:  # AC-INV-273
	await _abrir(TELEFONO)
	var conversacion := _conversacion()
	_pantalla.mostrar_menu(Bandeja.new([conversacion] as Array[Conversacion]))
	_pantalla.mostrar_chat(conversacion, conversacion.mensajes, false, 1, Celular.AL_FINAL, true)
	_pantalla.mostrar_opcion("Seguir")
	await _cuadros()
	var scroll := _scroll()
	var pantalla := Rect2(Vector2.ZERO, Vector2(TELEFONO))
	var respuestas: Control = _pantalla.get("_respuestas")
	for lugar: int in [0, int(scroll.get_v_scroll_bar().max_value)]:
		scroll.scroll_vertical = lugar
		await _cuadros()
		for fijo: Control in [_pantalla.opcion(), respuestas]:
			var caja := _en_pantalla(fijo)
			assert_bool(pantalla.encloses(caja)).is_true()
			assert_float(caja.position.y).is_greater_equal(_en_pantalla(scroll).end.y - 0.5)
			assert_float(caja.position.x).is_greater_equal(_en_pantalla(_izquierda()).end.x)


func test_las_opciones_y_las_respuestas_del_pie_van_en_un_renglon() -> void:  # AC-INV-277
	for tamano: Vector2i in APAISADOS:
		await _abrir(tamano)
		var conversacion := _conversacion()
		_pantalla.mostrar_menu(Bandeja.new([conversacion] as Array[Conversacion]))
		_pantalla.mostrar_chat(
			conversacion, conversacion.mensajes, false, 1, Celular.AL_FINAL, true
		)
		await _cuadros()
		var respuestas: BoxContainer = _pantalla.get("_respuestas")
		var botones := respuestas.get_children()
		assert_int(botones.size()).is_equal(2)
		assert_bool(respuestas.vertical).is_false()
		var carril: ScrollContainer = _pantalla.get("_carril_de_respuestas")
		assert_int(carril.horizontal_scroll_mode).is_not_equal(ScrollContainer.SCROLL_MODE_DISABLED)
		assert_float(_en_pantalla(botones[1]).position.x).is_greater_equal(
			_en_pantalla(botones[0]).end.x
		)
		_en_un_renglon("las respuestas", tamano)
		await _arrastrar_las_respuestas_de_costado()
		_pantalla.mostrar_chat(conversacion, conversacion.mensajes, false, 1)
		_pantalla.mostrar_opcion("Seguir")
		await _cuadros()
		assert_bool((_pantalla.get("_entrada") as Control).visible).is_false()
		_en_un_renglon("la opción", tamano)
		_pantalla.quitar_opcion()
		_pantalla.pedido = PedidoAlProveedor.new(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA + 3)
		conversacion.ofrece_pedido = true
		_pantalla.mostrar_chat(conversacion, conversacion.mensajes, false, 1)
		await _cuadros()
		_en_un_renglon("«Hacer pedido»", tamano)
		(_pantalla.get("_hacer_pedido") as Button).pressed.emit()
		await _cuadros()
		_en_un_renglon("«Enviar»", tamano)


func test_la_foto_ocupa_la_columna_sin_pasar_de_la_pantalla() -> void:  # AC-INV-273
	for tamano: Vector2i in APAISADOS:
		await _abrir(tamano)
		var conversacion := _con_todo(_conversacion())
		await _abrir_el_chat(conversacion)
		var foto: TextureButton = _telefono().find_children("*", "TextureButton", true, false)[0]
		var mensajes: Control = _pantalla.get("_mensajes")
		assert_float(_en_pantalla(foto).size.x).is_greater_equal(
			_en_pantalla(mensajes).size.x * 0.85
		)
		var pantalla := Rect2(Vector2.ZERO, Vector2(tamano))
		var derecha: Control = _pantalla.get("_derecha")
		(
			assert_bool(pantalla.grow(0.5).encloses(_en_pantalla(derecha)))
			. override_failure_message(
				"la columna derecha mide %s en %s" % [_en_pantalla(derecha), tamano]
			)
			. is_true()
		)


func test_la_foto_ampliada_ocupa_la_pantalla() -> void:  # AC-INV-273
	await _abrir(TELEFONO)
	var conversacion := _con_todo(_conversacion())
	await _abrir_el_chat(conversacion)
	var alta := Mensaje.new()
	alta.foto = PlaceholderTexture2D.new()
	(alta.foto as PlaceholderTexture2D).size = Vector2(736, 922)
	_pantalla.ampliar(alta, null)
	await _cuadros()
	var imagen := _en_pantalla(_pantalla.get("_imagen"))
	var pantalla := Rect2(Vector2.ZERO, Vector2(TELEFONO))
	var panel: Control = _pantalla.get("_foto_ampliada")
	var estilo := panel.get_theme_stylebox(&"panel") as StyleBoxFlat
	var escala := panel.get_global_transform_with_canvas().get_scale()
	var ampliada := _en_pantalla(panel).grow_individual(
		estilo.expand_margin_left * escala.x,
		estilo.expand_margin_top * escala.y,
		estilo.expand_margin_right * escala.x,
		estilo.expand_margin_bottom * escala.y
	)
	assert_bool(ampliada.grow(0.5).encloses(pantalla)).is_true()
	assert_bool(pantalla.grow(0.5).encloses(imagen)).is_true()
	_pantalla.cerrar_foto()


func test_la_reflexion_y_la_conjunta_abren_el_celular_encima() -> void:  # AC-INV-274
	await _girar(TELEFONO)
	var computadora: PantallaDeComputadora = auto_free(COMPUTADORA.instantiate())
	add_child(computadora)
	await _cuadros()
	var registro := _en_pantalla(computadora.get("_marco"))
	await _abrir(TELEFONO, false)
	computadora.mostrar_conjunta(true)
	_pantalla.abrir_en_la_conjunta()
	_terminar()
	var con_el_celular := _en_pantalla(computadora.get("_marco"))
	assert_vector(con_el_celular.size).is_equal_approx(registro.size, Vector2.ONE)
	assert_vector(_en_pantalla(_telefono()).size).is_equal_approx(Vector2(TELEFONO), Vector2.ONE)
	computadora.mostrar_conjunta(false)
	_pantalla.bajar()
	_terminar()
	assert_bool(_telefono().visible).is_false()
	assert_vector(_en_pantalla(computadora.get("_marco")).size).is_equal_approx(
		registro.size, Vector2.ONE
	)
	await _abrir(TELEFONO)
	var centro := _en_pantalla(_telefono()).get_center()
	var llegadas: Array[bool] = []
	_pantalla.celular_desplazado.connect(func() -> void: llegadas.append(true))
	_pantalla.desplazar_a_la_izquierda()
	_terminar()
	assert_vector(_en_pantalla(_telefono()).get_center()).is_equal_approx(centro, Vector2.ONE)
	assert_array(llegadas).has_size(1)


func test_girar_conserva_la_vista_el_chat_y_el_lugar() -> void:  # AC-INV-275
	await _abrir(VERTICAL)
	var bandeja := _bandeja_con_todos()
	_pantalla.mostrar_menu(bandeja)
	await _cuadros()
	await _girar(TELEFONO)
	await _cuadros()
	assert_bool(_izquierda().is_visible_in_tree()).is_true()
	assert_bool(_scroll().is_visible_in_tree()).is_false()
	assert_int(_filas().get_child_count()).is_equal(Conversacion.Interlocutor.size())
	assert_int((_pantalla.get("_mensajes") as Control).get_child_count()).is_zero()
	await _girar(VERTICAL)
	await _cuadros()
	assert_int((_pantalla.get("_mensajes") as Control).get_child_count()).is_equal(
		Conversacion.Interlocutor.size()
	)
	assert_bool(_izquierda().visible).is_false()
	var conversacion := bandeja.conversacion_de(Conversacion.Interlocutor.YASMIN)
	await _abrir_el_chat(conversacion)
	var scroll := _scroll()
	scroll.scroll_vertical = scroll.scroll_vertical / 4
	var lugar := scroll.scroll_vertical
	assert_int(lugar).is_greater(0)
	for tamano: Vector2i in [TELEFONO, VERTICAL]:
		await _girar(tamano)
		await _cuadros()
		assert_bool(_telefono().visible).is_true()
		assert_bool(scroll.is_visible_in_tree()).is_true()
		assert_int(scroll.scroll_vertical).is_equal(lugar)
		assert_bool(_izquierda().visible).is_equal(tamano.x > tamano.y)
		if tamano.x > tamano.y:
			var fila := _filas().get_child(Conversacion.Interlocutor.YASMIN) as Control
			assert_bool(_marcada(fila)).is_true()


func test_cambiar_el_modo_de_entrada_conserva_el_chat_y_el_lugar() -> void:  # AC-INV-275
	await _abrir(TELEFONO)
	var bandeja := _bandeja_con_todos()
	_pantalla.mostrar_menu(bandeja)
	await _abrir_el_chat(bandeja.conversacion_de(Conversacion.Interlocutor.YASMIN))
	var scroll := _scroll()
	scroll.scroll_vertical = scroll.scroll_vertical / 4
	var lugar := scroll.scroll_vertical
	assert_int(lugar).is_greater(0)
	for modo: ModoDeEntrada.Modo in [M.TECLADO_Y_MOUSE, M.TACTIL]:
		_detector.preferir(modo)
		get_viewport().size_changed.emit()
		await _cuadros()
		assert_bool(scroll.is_visible_in_tree()).is_true()
		assert_int(scroll.scroll_vertical).is_equal(lugar)
		assert_bool(_izquierda().visible).is_equal(modo == M.TACTIL)
		assert_int(_pantalla.get("_abierto")).is_equal(Conversacion.Interlocutor.YASMIN)


func test_arrastrar_la_lista_no_mueve_el_chat_ni_abre_otro() -> void:  # AC-INV-276
	await _abrir(TELEFONO)
	var bandeja := _bandeja_con_todos()
	_pantalla.mostrar_menu(bandeja)
	await _abrir_el_chat(bandeja.conversacion_de(Conversacion.Interlocutor.JEFE))
	var lista := _scroll_de_la_lista()
	var chat := _scroll()
	chat.scroll_vertical = 50
	await _cuadros()
	assert_int(chat.scroll_vertical).is_greater(0)
	var del_chat := chat.scroll_vertical
	var fila := _filas().get_child(1) as Control
	var punto := _en_pantalla(fila).intersection(_en_pantalla(lista)).get_center()
	var en := _deslizar(punto, Vector2(0, -100))
	var soltado := lista.scroll_vertical
	assert_int(soltado).is_greater(0)
	assert_int(chat.scroll_vertical).is_equal(del_chat)
	_dedo(en, false)
	_avanzar(30)
	assert_int(lista.scroll_vertical).is_greater(soltado)
	assert_int(chat.scroll_vertical).is_equal(del_chat)
	await _cuadros()
	assert_array(_chats).is_empty()
	var antes := lista.scroll_vertical
	var sobre_el_chat := _en_pantalla(chat).get_center()
	_dedo(_deslizar(sobre_el_chat, Vector2(0, 100)), false)
	assert_int(chat.scroll_vertical).is_not_equal(del_chat)
	assert_int(lista.scroll_vertical).is_equal(antes)


## Ningún texto se recorta, uno corto va en un renglón y uno largo usa el ancho de la columna.
func _el_texto_de_las_burbujas_se_ve_entero(tamano: Vector2i) -> void:
	var ancho_de_la_columna: float = _pantalla.call("_ancho_de_la_foto")
	var mas_ancho := 0.0
	for burbuja: Control in _pantalla.get("_burbujas"):
		for texto: RichTextLabel in burbuja.find_children("*", "RichTextLabel", true, false):
			(
				assert_int(texto.get_content_width())
				. override_failure_message("«%s» se recorta en %s" % [texto.text.left(12), tamano])
				. is_less_equal(ceili(texto.size.x) + 1)
			)
			if texto.get_parsed_text().length() < 20:
				assert_int(texto.get_line_count()).is_equal(1)
			mas_ancho = maxf(mas_ancho, texto.custom_minimum_size.x)
	(
		assert_float(mas_ancho)
		. override_failure_message(
			"el texto más largo ocupa %s de %s en %s" % [mas_ancho, ancho_de_la_columna, tamano]
		)
		. is_greater_equal(ancho_de_la_columna - 1.0)
	)


## Con un ancho que no entra, un arrastre sobre un botón desplaza el carril y el pie no crece.
func _arrastrar_las_respuestas_de_costado() -> void:
	var carril: ScrollContainer = _pantalla.get("_carril_de_respuestas")
	var respuestas: Control = _pantalla.get("_respuestas")
	respuestas.custom_minimum_size.x = carril.size.x * 2.0
	await _cuadros()
	var alto := _en_pantalla(_pantalla.get("_pie")).size.y
	assert_int(carril.scroll_horizontal).is_equal(0)
	var sobre_un_boton := _en_pantalla(respuestas.get_child(0) as Control).get_center()
	_dedo(_deslizar(sobre_un_boton, Vector2(-100, 0)), false)
	assert_int(carril.scroll_horizontal).is_greater(0)
	assert_float(_en_pantalla(_pantalla.get("_pie")).size.y).is_equal(alto)
	respuestas.custom_minimum_size.x = 0.0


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


func _avanzar(cuadros: int) -> void:
	for _cuadro in cuadros:
		_ahora[0] += CUADRO
		_pantalla._process(0.0)
