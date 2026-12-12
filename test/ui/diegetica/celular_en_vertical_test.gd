## El celular en vertical: entra entero debajo de los botones táctiles, se acierta con el dedo,
## girar no le cambia nada y no se corre al costado.
extends GdUnitTestSuite

const ESCENA := preload("res://src/ui/diegetica/pantalla_del_celular.tscn")
const COMPUTADORA := preload("res://src/ui/diegetica/pantalla_de_computadora.tscn")
const AvanceDeDevolucion := preload("res://test/avance_de_devolucion.gd")
const TELEFONO := Vector2i(390, 844)
const TABLET := Vector2i(820, 1180)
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
	var lado := ControlesTactiles.LADO_DEL_CELULAR
	var esquina := ControlesTactiles.ESQUINA_DEL_CELULAR
	var punto := Vector2(tamano.x / unidad - esquina.x - lado, esquina.y)
	return Rect2(punto * unidad, Vector2.ONE * lado * unidad)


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
		. is_greater_equal(LADO_PARA_UN_DEDO)
	)


func test_en_vertical_entra_entero_y_debajo_de_los_botones() -> void:  # AC-INV-247
	for tamano: Vector2i in [TELEFONO, TABLET]:
		await _abrir(tamano)
		var zona := _zona_del_boton(tamano)
		_pantalla.zona_del_boton = zona
		var visible := Rect2(Vector2.ZERO, Vector2(tamano))
		var entero := _con_la_funda()
		(
			assert_bool(visible.grow(0.5).encloses(entero))
			. override_failure_message("el teléfono %s no entra en %s" % [entero, tamano])
			. is_true()
		)
		assert_float(entero.position.y).is_greater_equal(zona.end.y)
		assert_vector(_telefono().size).is_equal_approx(PantallaDelCelular.TAMANO, Vector2.ONE)
		# Tan grande como se puede: toca los costados o el alto libre.
		var sobra := Vector2(tamano.x - entero.size.x, tamano.y - zona.end.y - entero.size.y)
		assert_float(minf(sobra.x, sobra.y)).is_less(tamano.y * 0.05)
		var barra := _pantalla.barra_de_estado()
		for hay_wifi: bool in [true, false]:
			barra.mostrar_el_wifi(hay_wifi)
			await _cuadros()
			for icono: Control in barra.find_children("*Wifi", "TextureRect", false, false):
				if icono.visible:
					assert_bool(visible.encloses(_en_pantalla(icono))).is_true()
			assert_bool(visible.encloses(_en_pantalla(barra.get_node("Hora")))).is_true()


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
	assert_float(_con_la_funda().position.y).is_greater_equal(float(TELEFONO.y))
	_terminar()
	_pantalla.bajar()
	_terminar()
	assert_bool(_telefono().visible).is_false()
	assert_float(_con_la_funda().position.y).is_greater_equal(float(TELEFONO.y))


func test_las_filas_la_opcion_y_volver_alcanzan_para_un_dedo() -> void:  # AC-INV-248
	await _abrir(TELEFONO)
	_pantalla.zona_del_boton = _zona_del_boton(TELEFONO)
	var conversacion := _conversacion()
	_pantalla.mostrar_menu(Bandeja.new([conversacion]))
	await _cuadros()
	_alcanza_para_un_dedo((_pantalla.get("_mensajes") as VBoxContainer).get_child(0))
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
		(
			assert_bool(Rect2(Vector2.ZERO, Vector2(tamano)).grow(0.5).encloses(_con_la_funda()))
			. is_true()
		)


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
	(
		assert_bool(Rect2(Vector2.ZERO, Vector2(TELEFONO)).grow(0.5).encloses(_con_la_funda()))
		. is_true()
	)
	_pantalla.bajar()
	computadora.mostrar_conjunta(false)
	_terminar()
	assert_bool(_telefono().visible).is_false()
	assert_vector(_en_pantalla(computadora.get("_marco")).size).is_equal_approx(
		registro.size, Vector2.ONE
	)
