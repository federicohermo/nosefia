## La ventanilla con el dedo: la pista, el botón que avanza, la salida y el vertical.
extends "res://test/escenas/local_tactil.gd"

const Puesto := preload("res://src/escenas/puestos/ventanilla.gd")
const RelojDePrueba := preload("res://test/reloj_de_prueba.gd")

const VERTICAL := Vector2i(390, 844)
const ANGOSTO := Vector2i(360, 800)
const ALTO := Vector2i(430, 932)
const TABLET := Vector2i(820, 1180)
const PISTA := "5A"

var _pedidas: Array[String] = []


func _puesto() -> Puesto:
	return _almacen.get_node("Estructura/Ventanilla")


func _atenciones() -> Ventanilla:
	return _almacen.get("_atenciones")


func _panel() -> PanelDeLaVentanilla:
	return _almacen.get_node("Interfaz/PanelDeLaVentanilla")


func _texto() -> RichTextLabel:
	return _panel().get("_texto")


func _burbuja() -> Control:
	return _panel().get("_burbuja")


func _entrada() -> String:
	return _atenciones().atencion().dialogo().entrada_actual()


## La primera noche con un comprador hablando en la ventanilla.
func _con_un_comprador_hablando() -> void:
	await _abrir(M.TACTIL, Partida.nueva())
	await _atender_al_que_llega()


func _atender_al_que_llega() -> void:
	RelojDePrueba.avanzar_hasta(_almacen.get("_reloj"), Vector2i(22, 0))
	_atenciones().pedir_interaccion(null)
	await _cuadros(4)
	assert_bool(_burbuja().is_visible_in_tree()).is_true()


## El diálogo con un fragmento de pista al principio.
func _con_una_pista() -> void:
	_pedidas.clear()
	_panel().pista_pedida.connect(func(identidad: String) -> void: _pedidas.append(identidad))
	_texto().text = "[url=%s]PISTAPISTAPISTA[/url] y lo demás" % PISTA
	await _cuadros(4)


func _sobre_la_pista() -> Vector2:
	return _texto().get_global_transform_with_canvas() * Vector2(60, 24)


## La ventanilla sin agenda: un comprador que se cobra desde el panel.
func _con_el_panel_de_cobro(tamano: Vector2i, preferido: ModoDeEntrada.Modo = M.TACTIL) -> void:
	get_window().size = tamano
	await _abrir(preferido)
	var pedido := Venta.new()
	pedido.agregar(Catalogo.todos()[0], 1)
	var compradores: Array[Comprador] = [Comprador.new("Prueba", pedido, pedido.total())]
	var tarea := TareaDeAtender.new(compradores, Inventario.new(Catalogo.todos()))
	_atenciones().arrancar(tarea)
	_puesto().abrir()
	await _cuadros(4)
	assert_bool(tarea.fisica()).is_false()


func _toque_en(punto: Vector2) -> void:
	_dedo(0, punto, true)
	_dedo(0, punto, false)
	await _cuadros()


func _adentro(control: Control) -> void:
	(
		assert_bool(
			Rect2(Vector2.ZERO, Vector2(get_window().size)).grow(0.5).encloses(_rect(control))
		)
		. override_failure_message("%s en %s" % [control.name, _rect(control)])
		. is_true()
	)


func test_la_pista_se_pide_tocandola() -> void:  # AC-CTR-187
	await _con_un_comprador_hablando()
	await _con_una_pista()
	var antes := _entrada()
	var texto := _texto().text
	await _toque_en(_sobre_la_pista())
	assert_array(_pedidas).is_equal([PISTA])
	assert_str(_entrada()).is_equal(antes)
	assert_str(_texto().text).is_equal(texto)
	_dedo(0, _sobre_la_pista(), true)
	_arrastrar(0, _sobre_la_pista(), Vector2(10, 10))
	_dedo(0, Vector2(10, 10), false)
	await _cuadros()
	assert_array(_pedidas).is_equal([PISTA])


func test_un_toque_suelto_no_avanza_ni_entrega() -> void:  # AC-CTR-188
	await _abrir(M.TACTIL, Partida.nueva())
	var balde := await _balde_en_la_mano()
	await _atender_al_que_llega()
	var antes := _entrada()
	await _toque_en(Vector2(get_window().size) * Vector2(0.5, 0.2))
	assert_str(_entrada()).is_equal(antes)
	assert_object(_en_la_mano()).is_same(balde.get("datos"))
	for apretado: bool in [true, false]:
		var clic := InputEventMouseButton.new()
		clic.button_index = MOUSE_BUTTON_LEFT
		clic.pressed = apretado
		clic.position = Vector2(get_window().size) * Vector2(0.5, 0.2)
		_entregar(clic)
	await _cuadros()
	assert_str(_entrada()).is_not_equal(antes)


func test_agarrar_avanza_el_dialogo_hasta_cerrar() -> void:  # AC-CTR-189
	for tamano: Vector2i in [APAISADO, VERTICAL, TABLET]:
		get_window().size = tamano
		await _con_un_comprador_hablando()
		var boton := _control(ControlesTactiles.AGARRAR)
		_asentar_los_fundidos()
		assert_bool(boton.is_visible_in_tree()).is_true()
		assert_float(boton.modulate.a).is_equal(1.0)
		assert_bool(_control(ControlesTactiles.JOYSTICK).visible).is_false()
		assert_bool(_control(ControlesTactiles.INTERACTUAR).visible).is_false()
		assert_bool(_rect(boton).intersects(_rect(_burbuja()))).is_false()
		var antes := _entrada()
		await _tocar(ControlesTactiles.AGARRAR)
		assert_str(_entrada()).is_not_equal(antes)
		for _paso in 40:
			if not _puesto().get("_abierta"):
				break
			await _tocar(ControlesTactiles.AGARRAR)
		assert_bool(_puesto().get("_abierta")).is_false()
		assert_bool(_control(ControlesTactiles.AGACHARSE).visible).is_true()
		_almacen.free()


func test_en_modo_tactil_el_panel_no_muestra_su_salida() -> void:  # AC-PLY-240
	await _con_el_panel_de_cobro(APAISADO)
	var salida: Label = _panel().get("_salida")
	assert_bool(salida.is_visible_in_tree()).is_false()
	assert_bool(_control(ControlesTactiles.SALIDA).is_visible_in_tree()).is_true()


func test_en_tablet_apaisada_la_x_no_tapa_el_titulo_del_panel() -> void:  # AC-PLY-245
	await _con_el_panel_de_cobro(TABLET_APAISADA, M.AUTOMATICO)
	var titulo: Label = _panel().get("_titulo")
	var cabecera: Control = _panel().get_node("Fondo/Panel/Cabecera")
	var lugar := _rect(cabecera)
	_dedo(0, _punto_de_la_mirada(), true)
	_dedo(0, _punto_de_la_mirada(), false)
	await _cuadros(4)
	var marco: Control = _panel().get("_marco")
	_afirmar_libre_de_la_x(titulo, marco)
	# La cabecera que enmarca el título lo acompaña: no pisa la X, lo encierra entero y lo deja a
	# la distancia de siempre de su borde izquierdo.
	var escala := marco.get_global_transform_with_canvas().get_scale().x
	var letras := _letras(titulo)
	assert_bool(cabecera.is_visible_in_tree()).is_true()
	assert_bool(_rect(cabecera).intersects(_rect(_control(ControlesTactiles.SALIDA)))).is_false()
	var hueco := letras[0].position.x - _rect(cabecera).position.x
	assert_float(hueco).is_equal_approx(PanelDeLaVentanilla.RELLENO * escala, 3.0)
	assert_float(letras[-1].end.x).is_less_equal(_rect(cabecera).end.x + 0.5)
	var margen := LienzoDelTelefono.MARGEN * escala
	assert_float(_rect(cabecera).end.x).is_equal_approx(_rect(marco).end.x - margen, 0.5)
	_mover_el_mouse()
	await _cuadros(4)
	assert_that(_rect(cabecera)).is_equal(lugar)


func test_el_pedido_se_arrastra() -> void:  # AC-PLY-242
	await _con_el_panel_de_cobro(APAISADO)
	var lineas: Array[String] = []
	for numero in 40:
		lineas.append("Renglón %d" % numero)
	_panel().call("_pintar", lineas)
	await _cuadros(4)
	var lista: ScrollContainer = (_panel().get("_renglones") as Control).get_parent()
	var desde := _rect(lista).get_center()
	_dedo(0, desde, true)
	_arrastrar(0, desde, desde - Vector2(0, 40))
	_arrastrar(0, desde - Vector2(0, 40), desde - Vector2(0, 90))
	_dedo(0, desde - Vector2(0, 90), false)
	await _cuadros()
	assert_int(lista.scroll_vertical).is_greater(0)


func test_el_panel_entra_con_el_diseno_tactil() -> void:  # AC-PLY-243, AC-PLY-305
	for tamano: Vector2i in [MINIMO, VERTICAL, ANGOSTO, ALTO, TABLET, APAISADO, TABLET_APAISADA]:
		await _con_el_panel_de_cobro(tamano)
		assert_bool((_panel().get("_marco") as Control).is_visible_in_tree()).is_true()
		_afirmar_lienzo_del_telefono(_panel().get("_marco"))
		var a_la_vista: Array[Control] = [
			(_panel().get("_renglones") as Control).get_parent(),
			(_panel().get("_aviso") as Control).get_parent(),
		]
		for nombre: String in [
			"_titulo",
			"_cliente",
			"_nombre",
			"_pedido",
			"_cobro",
			"_salida",
			"_cobrar",
			"_despachar"
		]:
			a_la_vista.append(_panel().get(nombre))
		for control in a_la_vista:
			_adentro(control)
		_afirmar_libre_la_franja(a_la_vista, "ventanilla %s" % tamano)
		if tamano in [VERTICAL, APAISADO]:
			_afirmar_legible(_panel().get("_marco"), "ventanilla")
			_afirmar_tocables(_botones(_panel()), "ventanilla")
		_almacen.free()


## El diálogo del comprador se lee sin zoom y queda entre la franja de arriba y los botones de
## abajo, con los textos más largos que dicen los compradores.
func test_el_dialogo_se_lee_entre_la_franja_y_los_botones() -> void:  # AC-PLY-243
	for tamano: Vector2i in [VERTICAL, ANGOSTO, APAISADO]:
		get_window().size = tamano
		await _con_un_comprador_hablando()
		var agarrar := _control(ControlesTactiles.AGARRAR)
		assert_bool(agarrar.is_visible_in_tree()).is_true()
		for texto: String in [_entrada()] + _lineas_mas_largas():
			_texto().text = texto
			_panel().call("_acomodar_dialogo")
			await _cuadros(4)
			_adentro(_burbuja())
			_afirmar_libre_la_franja([_burbuja()], "diálogo %s" % tamano)
			assert_bool(_rect(_burbuja()).intersects(_rect(agarrar))).is_false()
			_afirmar_legible(_burbuja(), "diálogo %s" % tamano)
		_almacen.free()


## El rechazo con el pedido entero de cada comprador, y el pedido del ticket más largo.
func _lineas_mas_largas() -> Array[String]:
	var lineas: Array[String] = [DialogosDeCompradores.PIDE_EL_TICKET_DE_TIN]
	for comprador in Compradores.padron():
		var pedido := comprador.pedido()
		var rechazo := DialogosDeCompradores.recordatorio(
			pedido, RecepcionDeCompra.new(pedido), true, comprador.personaje
		)
		lineas.append(rechazo.entrada_actual())
	return lineas


func test_el_dialogo_entra_en_vertical_y_rotar_no_lo_pierde() -> void:  # AC-PLY-244
	await _con_un_comprador_hablando()
	var antes := _rect(_burbuja())
	var texto := _texto().text
	get_window().size = VERTICAL
	await _cuadros(4)
	_afirmar_lienzo_del_telefono(_panel().get("_fisico"))
	_adentro(_burbuja())
	assert_str(_texto().text).is_equal(texto)
	assert_bool(_puesto().get("_abierta")).is_true()
	get_window().size = APAISADO
	await _cuadros(4)
	assert_that(_rect(_burbuja())).is_equal(antes)
	assert_str(_texto().text).is_equal(texto)


func test_cambiar_el_modo_no_cierra_el_dialogo_ni_cambia_su_texto() -> void:  # AC-PLY-305
	await _con_un_comprador_hablando()
	var texto := _texto().text
	var detector: DetectorDeModoDeEntrada = auto_free(DetectorDeModoDeEntrada.new())
	add_child(detector)
	for modo: M in [M.TECLADO_Y_MOUSE, M.TACTIL]:
		detector.preferir(modo)
		get_window().size_changed.emit()
		await _cuadros(4)
		assert_bool(_puesto().get("_abierta")).is_true()
		assert_str(_texto().text).is_equal(texto)
