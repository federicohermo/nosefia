## El celular en vertical: ocupa la pantalla como una app sin meterse bajo los botones táctiles,
## se lee sin zoom, se acierta con el dedo, girar no le cambia nada y no se corre al costado.
extends GdUnitTestSuite

const ESCENA := preload("res://src/ui/diegetica/pantalla_del_celular.tscn")
const COMPUTADORA := preload("res://src/ui/diegetica/pantalla_de_computadora.tscn")
const AvanceDeDevolucion := preload("res://test/avance_de_devolucion.gd")
const TELEFONO := Vector2i(390, 844)
const TABLET := Vector2i(820, 1180)
## Del más angosto al más ancho de los teléfonos en vertical.
const TELEFONOS: Array[Vector2i] = [Vector2i(360, 800), TELEFONO, Vector2i(430, 932)]
## La letra más chica que se lee sin zoom, en puntos.
const LETRA_LEGIBLE := 16.0
## Lo que un dedo acierta, en puntos de una pantalla de 390×844.
const LADO_PARA_UN_DEDO := 44.0

var _tamano_anterior := Vector2i.ZERO
var _pantalla: PantallaDelCelular
var _ahora: Array[int] = [0]


func before_test() -> void:
	_tamano_anterior = get_window().size


func after_test() -> void:
	get_window().size = _tamano_anterior
	await get_tree().process_frame
	await get_tree().process_frame


func _girar(tamano: Vector2i) -> void:
	get_window().size = tamano
	await get_tree().process_frame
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
	if is_instance_valid(_pantalla):
		_pantalla.free()
	_pantalla = auto_free(ESCENA.instantiate())
	add_child(_pantalla)
	_ahora = [0]
	var reloj := _ahora
	_pantalla.set("_ahora", func() -> int: return reloj[0])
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


func _en_pantalla(control: Control) -> Rect2:
	return control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)


## El teléfono con su funda, que sobresale del nodo que la dibuja.
func _con_la_funda() -> Rect2:
	var funda: Panel = _telefono().get_node("Funda")
	var estilo := funda.get_theme_stylebox("panel") as StyleBoxFlat
	var dibujada := Rect2(Vector2.ZERO, funda.size).grow_individual(
		estilo.expand_margin_left,
		estilo.expand_margin_top,
		estilo.expand_margin_right,
		estilo.expand_margin_bottom
	)
	return funda.get_global_transform_with_canvas() * dibujada


## Lo que se ve del teléfono: con la funda, si la lleva.
func _dibujado() -> Rect2:
	if (_telefono().get_node("Funda") as Control).visible:
		return _con_la_funda()
	return _en_pantalla(_telefono())


## Lo que se lee o se aprieta en el teléfono, fuera de la barra de estado. Lo del historial cuenta
## sólo si asoma por el historial.
func _contenido_a_la_vista() -> Array[Control]:
	var barra := _pantalla.barra_de_estado()
	var scroll: ScrollContainer = _pantalla.get("_scroll")
	var visto := _en_pantalla(scroll)
	var contenido: Array[Control] = []
	for nodo: Node in _telefono().find_children("*", "Control", true, false):
		var control := nodo as Control
		if not control.is_visible_in_tree() or control.name == "Funda":
			continue
		var se_ve := control is Label or control is RichTextLabel or control is LineEdit
		se_ve = se_ve or control is BaseButton or control is TextureRect
		if not se_ve or barra.is_ancestor_of(control):
			continue
		if scroll.is_ancestor_of(control) and not visto.intersects(_en_pantalla(control)):
			continue
		contenido.append(control)
	return contenido


## La letra de un texto, en puntos de la pantalla.
func _letra_en_pantalla(control: Control) -> float:
	var propiedad := &"normal_font_size" if control is RichTextLabel else &"font_size"
	var escala := control.get_global_transform_with_canvas().get_scale().y
	return control.get_theme_font_size(propiedad) * escala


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
	conversacion.rol = "Proveedor"
	return conversacion


func _conversacion() -> Conversacion:
	var conversacion := Conversacion.new()
	conversacion.nombre = "Contacto"
	for indice in 16:
		var mensaje := Mensaje.new()
		mensaje.texto = "Mensaje %d de un historial largo." % indice
		conversacion.mensajes.append(mensaje)
	return conversacion


func _cuadros() -> void:
	for _cuadro in 4:
		await get_tree().process_frame


func _alcanza_para_un_dedo(control: Control) -> void:
	var lado := _en_pantalla(control).size
	(
		assert_float(minf(lado.x, lado.y))
		. override_failure_message("%s mide %s en la pantalla" % [control.name, lado])
		. is_greater_equal(LADO_PARA_UN_DEDO - 1e-3)
	)


func test_en_vertical_ocupa_la_pantalla_sin_pisar_los_botones() -> void:  # AC-INV-247
	for tamano: Vector2i in TELEFONOS + [TABLET]:
		await _abrir(tamano)
		var zona := _zona_del_boton(tamano)
		_pantalla.zona_del_boton = zona
		await _cuadros()
		var pantalla := Rect2(Vector2.ZERO, Vector2(tamano))
		var telefono := _dibujado()
		(
			assert_bool(
				telefono.grow(0.5).encloses(pantalla) and pantalla.grow(0.5).encloses(telefono)
			)
			. override_failure_message("el teléfono %s no ocupa %s" % [telefono, tamano])
			. is_true()
		)
		var barra := _pantalla.barra_de_estado()
		for hay_wifi: bool in [true, false]:
			barra.mostrar_el_wifi(hay_wifi)
			await _cuadros()
			var iconos := barra.find_children("*Wifi", "TextureRect", false, false)
			iconos.append(barra.get_node("Hora"))
			for icono: Control in iconos:
				if not icono.visible:
					continue
				var dibujo := _en_pantalla(icono)
				assert_bool(pantalla.encloses(dibujo)).is_true()
				for boton: Rect2 in [zona, _zona_de_la_salida(tamano)]:
					(
						assert_bool(boton.intersects(dibujo))
						. override_failure_message("%s pisa un botón en %s" % [icono.name, tamano])
						. is_false()
					)


func test_en_vertical_los_costados_dejan_su_aire() -> void:
	await _abrir(TELEFONO)
	_pantalla.mostrar_menu(Bandeja.new([_conversacion()]))
	await _cuadros()
	var historial := _en_pantalla(_pantalla.get("_scroll"))
	var aire := PantallaDelCelular.MARGEN_LATERAL_EN_VERTICAL
	assert_float(historial.position.x).is_equal_approx(aire, 0.5)
	assert_float(TELEFONO.x - historial.end.x).is_equal_approx(aire, 0.5)


func test_en_vertical_la_ayuda_deja_abajo_el_aire_de_los_costados() -> void:
	await _abrir(TELEFONO)
	var conversacion := _conversacion()
	_pantalla.mostrar_chat(conversacion, conversacion.mensajes, false, 1)
	_terminar()
	await _cuadros()
	# El juego vuelve a pintar el chat con el teléfono ya quieto.
	_pantalla.mostrar_chat(conversacion, conversacion.mensajes, false, 1)
	await _cuadros()
	var ayuda := _en_pantalla(_pantalla.get("_ayuda"))
	var aire := PantallaDelCelular.MARGEN_LATERAL_EN_VERTICAL
	assert_float(TELEFONO.y - ayuda.end.y).is_equal_approx(aire, 0.5)


func test_en_vertical_nada_queda_en_la_franja_de_los_botones() -> void:  # AC-INV-247
	await _abrir(TELEFONO)
	var zona := _zona_del_boton(TELEFONO)
	_pantalla.zona_del_boton = zona
	var conversacion := _con_todo(_conversacion())
	_pantalla.mostrar_menu(Bandeja.new([conversacion]))
	await _cuadros()
	assert_int(_debajo_de_la_franja(zona)).is_greater(0)
	_pantalla.mostrar_chat(conversacion, conversacion.mensajes, false, 1, Celular.AL_FINAL, true)
	_terminar()
	await _cuadros()
	(_pantalla.get("_scroll") as ScrollContainer).scroll_vertical = 0
	await _cuadros()
	assert_int(_debajo_de_la_franja(zona)).is_greater(0)


## Cuántos de los controles a la vista se revisaron: cada uno queda debajo de la franja.
func _debajo_de_la_franja(zona: Rect2) -> int:
	var vista := _contenido_a_la_vista()
	for control: Control in vista:
		(
			assert_float(_en_pantalla(control).position.y)
			. override_failure_message("%s entra en la franja de los botones" % control.name)
			. is_greater_equal(zona.end.y - 0.5)
		)
	return vista.size()


func test_en_vertical_la_letra_se_lee_sin_zoom() -> void:  # AC-INV-252
	for tamano: Vector2i in TELEFONOS:
		await _abrir(tamano)
		_pantalla.zona_del_boton = _zona_del_boton(tamano)
		var conversacion := _con_todo(_conversacion())
		_pantalla.mostrar_menu(Bandeja.new([conversacion]))
		await _cuadros()
		var leidos := _letras_legibles(tamano)
		_pantalla.mostrar_chat(
			conversacion, conversacion.mensajes, false, 1, Celular.AL_FINAL, true
		)
		_pantalla.mostrar_opcion("Seguir")
		await _cuadros()
		leidos += _letras_legibles(tamano)
		assert_int(leidos).is_greater(10)
	var hora: Label = _pantalla.barra_de_estado().get_node("Hora")
	var en_vertical := hora.get_theme_font_size(&"font_size")
	await _girar(Vector2i(1920, 1080))
	await _cuadros()
	assert_int(hora.get_theme_font_size(&"font_size")).is_less(en_vertical)


## Cuántos textos a la vista hay en el teléfono. Cada uno tiene que leerse sin zoom.
func _letras_legibles(tamano: Vector2i) -> int:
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


func test_en_vertical_la_opcion_queda_fija_abajo() -> void:  # AC-INV-253
	await _abrir(TELEFONO)
	_pantalla.zona_del_boton = _zona_del_boton(TELEFONO)
	var conversacion := _conversacion()
	_pantalla.mostrar_chat(conversacion, conversacion.mensajes, true, 1)
	_pantalla.mostrar_opcion("Seguir")
	_terminar()
	await _cuadros()
	var scroll: ScrollContainer = _pantalla.get("_scroll")
	var pantalla := Rect2(Vector2.ZERO, Vector2(TELEFONO))
	for lugar: int in [0, int(scroll.get_v_scroll_bar().max_value)]:
		scroll.scroll_vertical = lugar
		await _cuadros()
		var opcion := _en_pantalla(_pantalla.opcion())
		assert_bool(pantalla.encloses(opcion)).is_true()
		assert_float(opcion.position.y).is_greater_equal(_en_pantalla(scroll).end.y)
		_alcanza_para_un_dedo(_pantalla.opcion())
	await _girar(Vector2i(1920, 1080))
	await _cuadros()
	assert_bool(scroll.is_ancestor_of(_pantalla.opcion())).is_true()
	await _girar(TELEFONO)
	await _cuadros()
	assert_bool(scroll.is_ancestor_of(_pantalla.opcion())).is_false()


func test_en_vertical_la_foto_ocupa_el_ancho_del_historial() -> void:  # AC-INV-253
	await _abrir(TELEFONO)
	var conversacion := _con_todo(_conversacion())
	_pantalla.mostrar_chat(conversacion, conversacion.mensajes, false, 1)
	_terminar()
	await _cuadros()
	var foto: TextureButton = _telefono().find_children("*", "TextureButton", true, false)[0]
	var mensajes: Control = _pantalla.get("_mensajes")
	var ancho := _en_pantalla(foto).size.x
	assert_float(ancho).is_greater_equal(_en_pantalla(mensajes).size.x * 0.85)
	await _girar(Vector2i(1920, 1080))
	await _cuadros()
	assert_float(_en_pantalla(foto).size.x).is_less(_en_pantalla(mensajes).size.x * 0.85)


func test_en_apaisado_queda_donde_estaba() -> void:  # AC-INV-247
	for tamano: Vector2i in [Vector2i(844, 390), Vector2i(1180, 820), Vector2i(1920, 1080)]:
		await _abrir(tamano)
		_pantalla.zona_del_boton = _zona_del_boton(tamano)
		assert_vector(_telefono().scale).is_equal(Vector2.ONE)
		assert_vector(_telefono().position).is_equal(
			PantallaDelCelular.CENTRO - PantallaDelCelular.TAMANO / 2.0
		)


func test_cerrado_sale_por_abajo_y_no_queda_nada() -> void:  # AC-INV-247
	await _abrir(TELEFONO, false)
	_pantalla.subir()
	await _cuadros()
	assert_float(_dibujado().position.y).is_greater_equal(float(TELEFONO.y))
	_terminar()
	_pantalla.bajar()
	_terminar()
	assert_bool(_telefono().visible).is_false()
	assert_float(_dibujado().position.y).is_greater_equal(float(TELEFONO.y))


func test_las_filas_la_opcion_y_volver_alcanzan_para_un_dedo() -> void:  # AC-INV-248
	await _abrir(TELEFONO)
	_pantalla.zona_del_boton = _zona_del_boton(TELEFONO)
	var conversacion := _conversacion()
	_pantalla.mostrar_menu(Bandeja.new([conversacion]))
	await _cuadros()
	_alcanza_para_un_dedo((_pantalla.get("_mensajes") as VBoxContainer).get_child(0))
	_alcanza_para_un_dedo(_pantalla.get("_busqueda"))
	_pantalla.mostrar_chat(conversacion, conversacion.mensajes, false, 1)
	_terminar()
	_pantalla.mostrar_opcion("Seguir")
	await _cuadros()
	_alcanza_para_un_dedo(_pantalla.opcion())
	_alcanza_para_un_dedo(_pantalla.get("_volver"))
	var volver: Control = _pantalla.get("_volver")
	var en_vertical := volver.size.x
	await _girar(Vector2i(1920, 1080))
	await _cuadros()
	assert_float(volver.size.x).is_less(en_vertical)


func test_las_respuestas_y_el_pedido_alcanzan_para_un_dedo() -> void:  # AC-INV-248
	await _abrir(TELEFONO)
	_pantalla.zona_del_boton = _zona_del_boton(TELEFONO)
	var conversacion := _conversacion()
	_pantalla.mostrar_chat(conversacion, conversacion.mensajes, false, 1, Celular.AL_FINAL, true)
	await _cuadros()
	for boton: Control in (_pantalla.get("_respuestas") as Control).get_children():
		_alcanza_para_un_dedo(boton)
	conversacion.ofrece_pedido = true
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


func test_girar_conserva_el_chat_y_su_lugar() -> void:  # AC-INV-249
	await _abrir(TELEFONO)
	var conversacion := _conversacion()
	_pantalla.mostrar_chat(conversacion, conversacion.mensajes, false, 1)
	_terminar()
	await _cuadros()
	var scroll: ScrollContainer = _pantalla.get("_scroll")
	scroll.scroll_vertical = scroll.scroll_vertical / 2
	var lugar := scroll.scroll_vertical
	assert_int(lugar).is_greater(0)
	for tamano: Vector2i in [Vector2i(844, 390), TELEFONO]:
		await _girar(tamano)
		await _cuadros()
		assert_bool(_telefono().visible).is_true()
		assert_bool((_pantalla.get("_volver") as Control).visible).is_true()
		assert_int(scroll.scroll_vertical).is_equal(lugar)
		assert_bool(Rect2(Vector2.ZERO, Vector2(tamano)).grow(0.5).encloses(_dibujado())).is_true()


func test_en_vertical_la_reflexion_no_lo_corre_del_centro() -> void:  # AC-INV-250
	await _abrir(TELEFONO)
	var centro := _en_pantalla(_telefono()).get_center()
	var llegadas: Array[bool] = []
	_pantalla.celular_desplazado.connect(func() -> void: llegadas.append(true))
	_pantalla.desplazar_a_la_izquierda()
	_terminar()
	assert_vector(_en_pantalla(_telefono()).get_center()).is_equal_approx(centro, Vector2.ONE)
	assert_array(llegadas).has_size(1)


func test_en_vertical_la_conjunta_abre_el_celular_sobre_el_registro_entero() -> void:  # AC-INV-250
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
	assert_vector(con_el_celular.position).is_equal_approx(registro.position, Vector2.ONE)
	assert_vector(con_el_celular.size).is_equal_approx(registro.size, Vector2.ONE)
	assert_float(_en_pantalla(_telefono()).get_center().x).is_equal_approx(TELEFONO.x / 2.0, 1.0)
	assert_bool(Rect2(Vector2.ZERO, Vector2(TELEFONO)).grow(0.5).encloses(_dibujado())).is_true()
	_pantalla.bajar()
	computadora.mostrar_conjunta(false)
	_terminar()
	assert_bool(_telefono().visible).is_false()
	assert_vector(_en_pantalla(computadora.get("_marco")).size).is_equal_approx(
		registro.size, Vector2.ONE
	)
