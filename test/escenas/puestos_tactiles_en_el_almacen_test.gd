## Los puestos del local con el dedo: salir, leer las salidas, arrastrar las listas y verlos en
## vertical.
extends "res://test/escenas/local_tactil.gd"

const VERTICAL := Vector2i(390, 844)
const ANGOSTO := Vector2i(360, 800)
const ALTO := Vector2i(430, 932)
const TABLET := Vector2i(820, 1180)
## El diseño táctil también vale apaisado: el teléfono y la tablet de lado.
const CON_EL_DISENO_TACTIL: Array[Vector2i] = [
	MINIMO, VERTICAL, ANGOSTO, ALTO, TABLET, APAISADO, TABLET_APAISADA
]
const RESTAR := "Restar"
const UNIDADES := "Unidades"
const SUMAR := "Sumar"


func _computadora() -> Node3D:
	return _almacen.get_node("Estructura/base compu/StaticBody3D")


func _pantalla_de_la_computadora() -> PantallaDeComputadora:
	return _almacen.get_node("Interfaz/PantallaDeComputadora")


func _caja() -> Node3D:
	return _almacen.get("_puesto_de_la_caja")


func _programa() -> ProgramaDeTickets:
	return _almacen.get_node("Interfaz/ProgramaDeTickets")


func _notas() -> Node:
	return _almacen.get_node("Estructura/NotasDelAlmacen")


func _vista_de_la_nota() -> CanvasLayer:
	return _almacen.get_node("Interfaz/NotaEncuadrada")


func _abrir_una_nota(con_imagen: bool) -> void:
	for nota: Node in _notas().get("notas"):
		if (nota.call("imagen") != null) == con_imagen:
			nota.emit_signal(&"apertura_pedida")
			return
	fail("no hay una nota como la pedida")


func _fila(indice: int) -> Node:
	var filas: Container = _pantalla_de_la_computadora().caja().get("_filas")
	return filas.get_child(indice)


func _de_la_fila(indice: int, nombre: String) -> Control:
	return _fila(indice).find_child(nombre, true, false)


func _lista_del_registro() -> ScrollContainer:
	return _pantalla_de_la_computadora().caja().get("_scroll")


func _unidades(indice: int) -> String:
	return (_de_la_fila(indice, UNIDADES) as Label).text


func _medio(control: Control) -> Vector2:
	return _rect(control).get_center()


func _toque_en(punto: Vector2) -> void:
	_dedo(0, punto, true)
	_dedo(0, punto, false)
	await _cuadros()


## Apoya en `desde` y sube el dedo `alto` puntos en varios pasos.
func _subir_el_dedo(desde: Vector2, alto: float, levantar: bool = true) -> void:
	_dedo(0, desde, true)
	var punto := desde
	for _paso in 6:
		var siguiente := punto - Vector2(0, alto / 6.0)
		_arrastrar(0, punto, siguiente)
		punto = siguiente
	if levantar:
		_dedo(0, punto, false)
	await _cuadros()


## Lo que tarda en quedar quieta una lista soltada a la velocidad máxima.
func _hasta_que_frene() -> void:
	var frenado := InerciaDelArrastre.VELOCIDAD_MAXIMA / InerciaDelArrastre.FRENADO
	await get_tree().create_timer(frenado + 0.2).timeout


func _rueda_abajo(punto: Vector2) -> void:
	for apretada: bool in [true, false]:
		var rueda := InputEventMouseButton.new()
		rueda.button_index = MOUSE_BUTTON_WHEEL_DOWN
		rueda.pressed = apretada
		rueda.position = punto
		_entregar(rueda)
	await _cuadros()


func _clic_derecho() -> void:
	for apretado: bool in [true, false]:
		var clic := InputEventMouseButton.new()
		clic.button_index = MOUSE_BUTTON_RIGHT
		clic.pressed = apretado
		clic.position = Vector2(get_window().size) / 2.0
		_entregar(clic)
	await _cuadros()


## Lo que se lee y se toca. De una lista se mira su marco: lo demás se desplaza.
func _a_la_vista(raiz: Node) -> Array[Control]:
	var hallados: Array[Control] = []
	for hijo in raiz.get_children():
		if hijo is Control and not (hijo as Control).visible:
			continue
		if hijo is Label or hijo is BaseButton or hijo is TextureRect or hijo is RichTextLabel:
			hallados.append(hijo)
		if hijo is ScrollContainer:
			hallados.append(hijo)
		else:
			hallados.append_array(_a_la_vista(hijo))
	return hallados


func _afirmar_adentro(raiz: Node, donde: String) -> void:
	var pantalla := Rect2(Vector2.ZERO, Vector2(get_window().size)).grow(0.5)
	var controles := _a_la_vista(raiz)
	assert_array(controles).is_not_empty()
	for control in controles:
		(
			assert_bool(pantalla.encloses(_rect(control)))
			. override_failure_message("%s: %s en %s" % [donde, control.name, _rect(control)])
			. is_true()
		)


## En vertical: el lienzo del teléfono, todo dentro de la pantalla y nada bajo la franja de
## arriba. En el teléfono, además, se lee sin zoom y se acierta con el dedo. Una nota es sólo su
## imagen: en modo táctil no tiene textos que leer.
func _afirmar_vertical(pantalla: Node, marco: Control, tocables: Array, donde: String) -> void:
	var tamano := get_window().size
	_afirmar_lienzo_del_telefono(marco)
	_afirmar_adentro(pantalla, "%s %s" % [donde, tamano])
	_afirmar_libre_la_franja(_a_la_vista(pantalla), "%s %s" % [donde, tamano])
	if tamano in [VERTICAL, APAISADO]:
		if not _textos_visibles(pantalla).is_empty():
			_afirmar_legible(pantalla, donde)
		if not tocables.is_empty():
			_afirmar_tocables(tocables, donde)


func _afirmar_salida_es_la_x(salida: Label, raiz: Node) -> void:
	assert_bool(salida.is_visible_in_tree()).is_false()
	assert_bool(_a_la_vista(raiz).has(salida)).is_false()
	assert_bool(_control(ControlesTactiles.SALIDA).is_visible_in_tree()).is_true()


func test_la_x_cierra_la_computadora_la_caja_y_las_notas() -> void:  # AC-PLY-239
	await _abrir()
	var balde := await _balde_en_la_mano()
	var abridores: Array = [
		[func() -> void: _computadora().call("abrir"), _computadora()],
		[func() -> void: _caja().call("abrir"), _caja()],
		[func() -> void: _abrir_una_nota(false), _notas()],
	]
	for puesto: Array in abridores:
		(puesto[0] as Callable).call()
		await _cuadros()
		assert_bool(puesto[1].call("esta_abierta")).is_true()
		await _tocar(ControlesTactiles.SALIDA)
		assert_bool(puesto[1].call("esta_abierta")).is_false()
		assert_bool(get_tree().paused).is_false()
		assert_object(_en_la_mano()).is_same(balde.get("datos"))
		(puesto[0] as Callable).call()
		await _cuadros()
		await _clic_derecho()
		assert_bool(puesto[1].call("esta_abierta")).is_false()


func test_en_modo_tactil_la_salida_es_solo_la_x() -> void:  # AC-PLY-240
	await _abrir()
	_computadora().call("abrir")
	await _cuadros()
	var app := _pantalla_de_la_computadora().caja()
	_afirmar_salida_es_la_x(app.get("_salida"), _pantalla_de_la_computadora())
	assert_bool((app.get("_atajo_de_salida") as Label).visible).is_false()
	_computadora().call("cerrar")
	_caja().call("abrir")
	await _cuadros()
	_afirmar_salida_es_la_x(_programa().salida, _programa())
	_caja().call("cerrar")
	_abrir_una_nota(false)
	await _cuadros()
	_afirmar_salida_es_la_x(_vista_de_la_nota().get("_salida"), _vista_de_la_nota())


func test_al_dejar_el_modo_tactil_vuelven_los_textos() -> void:  # AC-PLY-240
	await _abrir(M.AUTOMATICO)
	_computadora().call("abrir")
	await _cuadros()
	var app := _pantalla_de_la_computadora().caja()
	var salida: Label = app.get("_salida")
	var atajo: Label = app.get("_atajo_de_salida")
	assert_str(salida.text).is_equal(AppCaja.TEXTO_DE_SALIDA)
	_dedo(0, _punto_de_la_mirada(), true)
	_dedo(0, _punto_de_la_mirada(), false)
	await _cuadros()
	assert_bool(salida.visible).is_false()
	assert_bool(atajo.visible).is_false()
	_mover_el_mouse()
	await _cuadros()
	assert_str(salida.text).is_equal(AppCaja.TEXTO_DE_SALIDA)
	assert_bool(salida.visible).is_true()
	assert_bool(atajo.visible).is_true()


func test_arrastrar_el_registro_desplaza_sin_anotar() -> void:  # AC-PLY-241, AC-PLY-243
	for tamano: Vector2i in [APAISADO, VERTICAL]:
		get_window().size = tamano
		await _abrir()
		_computadora().call("abrir")
		await _cuadros()
		var lista := _lista_del_registro()
		var alto := _rect(lista).size.y * 0.6
		var sumar: Button = _de_la_fila(2, SUMAR)
		await _subir_el_dedo(_medio(sumar), alto)
		assert_int(lista.scroll_vertical).is_greater(0)
		assert_str(_unidades(2)).is_equal("0")
		# Soltado en movimiento, sigue solo un rato.
		var al_soltar := lista.scroll_vertical
		await _cuadros(6)
		assert_int(lista.scroll_vertical).is_greater(al_soltar)
		await _hasta_que_frene()
		lista.scroll_vertical = 0
		await _cuadros()
		await _toque_en(_medio(sumar))
		assert_str(_unidades(2)).is_equal("1")
		await _toque_en(_medio(_de_la_fila(2, RESTAR)))
		assert_str(_unidades(2)).is_equal("0")
		await _rueda_abajo(_medio(sumar))
		assert_int(lista.scroll_vertical).is_greater(0)
		_almacen.free()


func test_ocultar_el_registro_termina_el_arrastre() -> void:  # AC-PLY-241
	await _abrir()
	_computadora().call("abrir")
	await _cuadros()
	var lista := _lista_del_registro()
	var desde := _medio(_de_la_fila(2, SUMAR))
	await _subir_el_dedo(desde, 100.0, false)
	_computadora().call("cerrar")
	await _cuadros()
	_computadora().call("abrir")
	await _cuadros()
	var antes := lista.scroll_vertical
	_arrastrar(0, desde, desde - Vector2(0, 120))
	await _cuadros()
	assert_int(lista.scroll_vertical).is_equal(antes)
	_dedo(0, desde, false)


func test_el_selector_se_usa_a_toques() -> void:  # AC-PLY-242
	await _abrir(M.TACTIL, Partida.desde({"jornada": GeneradorDeTickets.JORNADA_SIN_LECTOR}))
	_caja().call("abrir")
	await _cuadros()
	var selector := _programa().selectores[0]
	var cabecera: Button = selector.get_node("Cabecera")
	await _toque_en(_medio(cabecera))
	assert_bool(selector.esta_abierta()).is_true()
	await get_tree().create_timer(SelectorDeRenglon.DURACION_DE_LA_ANIMACION * 2.0).timeout
	var lista: ScrollContainer = selector.get_node("Lista/Desplazamiento")
	var items := lista.get_node("Items")
	var primero: Button = items.get_child(SelectorDeRenglon.PRIMER_PRODUCTO)
	await _subir_el_dedo(_medio(primero), _rect(lista).size.y * 0.6)
	assert_int(lista.scroll_vertical).is_greater(0)
	assert_bool(selector.esta_abierta()).is_true()
	assert_object(selector.elegido()).is_null()
	await _hasta_que_frene()
	lista.scroll_vertical = 0
	await _cuadros()
	await _toque_en(_medio(primero))
	assert_object(selector.elegido()).is_not_null()
	assert_bool(selector.esta_abierta()).is_false()
	await get_tree().create_timer(SelectorDeRenglon.DURACION_DE_LA_ANIMACION * 2.0).timeout
	await _toque_en(_medio(cabecera))
	await get_tree().create_timer(SelectorDeRenglon.DURACION_DE_LA_ANIMACION * 2.0).timeout
	await _toque_en(_medio(items.get_node("OpcionVacia")))
	assert_object(selector.elegido()).is_null()


func test_la_computadora_entra_con_el_diseno_tactil() -> void:  # AC-PLY-243, AC-PLY-305
	var jornada := ReglasDeLaPartida.PRIMERA_JORNADA
	while not Apertura.pide(jornada, Tarea.Tipo.RESPONDER_QUEJAS):
		jornada += 1
	for tamano: Vector2i in CON_EL_DISENO_TACTIL:
		get_window().size = tamano
		await _abrir(M.TACTIL, Partida.desde({"jornada": jornada}))
		_computadora().call("abrir")
		await _cuadros(4)
		var pantalla := _pantalla_de_la_computadora()
		var app := pantalla.caja()
		var filas: Container = app.get("_filas")
		_afirmar_vertical(
			pantalla,
			pantalla.get("_marco"),
			_botones(pantalla) + filas.get_children(),
			"computadora"
		)
		assert_bool((app.get("_total") as Control).is_visible_in_tree()).is_true()
		# La planilla no se sale de su lugar ni pisa la cabecera.
		assert_bool(_rect(app).grow(0.5).encloses(_rect(app.get_node("Columnas")))).is_true()
		_almacen.free()


func test_el_programa_de_tickets_entra_con_el_diseno_tactil() -> void:  # AC-PLY-243, AC-PLY-305
	for tamano: Vector2i in CON_EL_DISENO_TACTIL:
		get_window().size = tamano
		await _abrir(M.TACTIL, Partida.desde({"jornada": GeneradorDeTickets.JORNADA_SIN_LECTOR}))
		_caja().call("abrir")
		await _cuadros(4)
		_afirmar_vertical(_programa(), _programa().marco, _botones(_programa()), "tickets")
		var selector := _programa().selectores[2]
		var cabecera: Button = selector.get_node("Cabecera")
		await _toque_en(_medio(cabecera))
		await get_tree().create_timer(SelectorDeRenglon.DURACION_DE_LA_ANIMACION * 2.0).timeout
		var lista: Control = selector.get_node("Lista")
		var pantalla := Rect2(Vector2.ZERO, Vector2(tamano)).grow(0.5)
		assert_bool(pantalla.encloses(_rect(lista))).is_true()
		if tamano in [VERTICAL, APAISADO]:
			_afirmar_legible(lista, "lista de tickets")
			_afirmar_tocables(_botones(lista), "lista de tickets")
		_almacen.free()


func test_las_notas_entran_con_el_diseno_tactil() -> void:  # AC-PLY-243, AC-PLY-305
	for tamano: Vector2i in CON_EL_DISENO_TACTIL:
		get_window().size = tamano
		await _abrir()
		for con_imagen: bool in [false, true]:
			_abrir_una_nota(con_imagen)
			await _cuadros(4)
			assert_bool(_notas().call("esta_abierta")).is_true()
			var vista := _vista_de_la_nota()
			_afirmar_vertical(vista, vista.get("_marco"), [], "nota %s" % con_imagen)
			_notas().call("cerrar")
			await _cuadros()
		_almacen.free()


func _rectangulos(raiz: Node) -> Array[Rect2]:
	var hallados: Array[Rect2] = []
	for control in _a_la_vista(raiz):
		hallados.append(_rect(control))
	return hallados


func _girar(tamano: Vector2i) -> void:
	get_window().size = tamano
	await _cuadros(4)


func test_en_tablet_apaisada_la_x_no_tapa_el_titulo_de_la_computadora() -> void:  # AC-PLY-245
	get_window().size = TABLET_APAISADA
	await _abrir(M.AUTOMATICO)
	_computadora().call("abrir")
	await _cuadros(4)
	var pantalla := _pantalla_de_la_computadora()
	var titulo: Label = pantalla.get("_titulo")
	var con_mouse := _letras(titulo)
	_dedo(0, _punto_de_la_mirada(), true)
	_dedo(0, _punto_de_la_mirada(), false)
	await _cuadros(4)
	_afirmar_libre_de_la_x(titulo, pantalla.get("_marco"))
	pantalla.mostrar_conjunta(true)
	await _cuadros(4)
	_afirmar_libre_de_la_x(titulo, pantalla.get("_marco"))
	pantalla.mostrar_conjunta(false)
	_mover_el_mouse()
	await _cuadros(4)
	assert_array(_letras(titulo)).is_equal(con_mouse)


func test_rotar_la_computadora_no_cierra_ni_borra() -> void:  # AC-PLY-244
	await _abrir()
	_computadora().call("abrir")
	await _cuadros(4)
	await _toque_en(_medio(_de_la_fila(1, SUMAR)))
	var antes := _rectangulos(_pantalla_de_la_computadora())
	await _girar(VERTICAL)
	assert_bool(_computadora().call("esta_abierta")).is_true()
	assert_str(_unidades(1)).is_equal("1")
	await _girar(APAISADO)
	assert_str(_unidades(1)).is_equal("1")
	assert_array(_rectangulos(_pantalla_de_la_computadora())).is_equal(antes)


func test_rotar_los_tickets_y_la_nota_no_cierra_ni_borra() -> void:  # AC-PLY-244
	await _abrir(M.TACTIL, Partida.desde({"jornada": GeneradorDeTickets.JORNADA_SIN_LECTOR}))
	_caja().call("abrir")
	await _cuadros(4)
	var selector := _programa().selectores[0]
	await _toque_en(_medio(selector.get_node("Cabecera")))
	await get_tree().create_timer(SelectorDeRenglon.DURACION_DE_LA_ANIMACION * 2.0).timeout
	var items := selector.get_node("Lista/Desplazamiento/Items")
	await _toque_en(_medio(items.get_child(SelectorDeRenglon.PRIMER_PRODUCTO)))
	await get_tree().create_timer(SelectorDeRenglon.DURACION_DE_LA_ANIMACION * 2.0).timeout
	var elegido := selector.elegido()
	assert_object(elegido).is_not_null()
	var antes := _rectangulos(_programa())
	await _girar(VERTICAL)
	assert_bool(_caja().call("esta_abierta")).is_true()
	assert_object(selector.elegido()).is_same(elegido)
	await _girar(APAISADO)
	assert_array(_rectangulos(_programa())).is_equal(antes)
	_caja().call("cerrar")
	_abrir_una_nota(false)
	await _cuadros(4)
	antes = _rectangulos(_vista_de_la_nota())
	await _girar(VERTICAL)
	assert_bool(_notas().call("esta_abierta")).is_true()
	await _girar(APAISADO)
	assert_array(_rectangulos(_vista_de_la_nota())).is_equal(antes)


## Cambiar el modo de entrada con un puesto abierto lo reacomoda sin cerrarlo ni borrar lo cargado.
func _cambiar_el_modo(modo: M) -> void:
	var detector: DetectorDeModoDeEntrada = auto_free(DetectorDeModoDeEntrada.new())
	add_child(detector)
	detector.preferir(modo)
	get_window().size_changed.emit()
	await _cuadros(4)


func test_cambiar_el_modo_conserva_las_cantidades_del_registro() -> void:  # AC-PLY-305
	await _abrir()
	_computadora().call("abrir")
	await _cuadros(4)
	await _toque_en(_medio(_de_la_fila(1, SUMAR)))
	var unidades := _unidades(1)
	await _cambiar_el_modo(M.TECLADO_Y_MOUSE)
	assert_bool(_computadora().call("esta_abierta")).is_true()
	await _cambiar_el_modo(M.TACTIL)
	assert_bool(_computadora().call("esta_abierta")).is_true()
	assert_str(_unidades(1)).is_equal(unidades)


func test_cambiar_el_modo_conserva_el_producto_del_renglon_del_ticket() -> void:  # AC-PLY-305
	await _abrir(M.TACTIL, Partida.desde({"jornada": GeneradorDeTickets.JORNADA_SIN_LECTOR}))
	_caja().call("abrir")
	await _cuadros(4)
	var selector := _programa().selectores[0]
	await _toque_en(_medio(selector.get_node("Cabecera")))
	await get_tree().create_timer(SelectorDeRenglon.DURACION_DE_LA_ANIMACION * 2.0).timeout
	var items := selector.get_node("Lista/Desplazamiento/Items")
	await _toque_en(_medio(items.get_child(SelectorDeRenglon.PRIMER_PRODUCTO)))
	await get_tree().create_timer(SelectorDeRenglon.DURACION_DE_LA_ANIMACION * 2.0).timeout
	var elegido := selector.elegido()
	assert_object(elegido).is_not_null()
	await _cambiar_el_modo(M.TECLADO_Y_MOUSE)
	assert_bool(_caja().call("esta_abierta")).is_true()
	await _cambiar_el_modo(M.TACTIL)
	assert_bool(_caja().call("esta_abierta")).is_true()
	assert_object(selector.elegido()).is_same(elegido)


# AC-PLY-243, AC-PLY-305
func test_la_computadora_apaisada_pone_el_celular_encima_del_total() -> void:
	var jornada := ReglasDeLaPartida.PRIMERA_JORNADA
	while not Apertura.pide(jornada, Tarea.Tipo.RESPONDER_QUEJAS):
		jornada += 1
	get_window().size = APAISADO
	await _abrir(M.TACTIL, Partida.desde({"jornada": jornada}))
	_computadora().call("abrir")
	await _cuadros(4)
	var pantalla := _pantalla_de_la_computadora()
	var app := pantalla.caja()
	var info: Control = app.get("_panel_de_informacion")
	var tabla: Control = app.get("_tabla")
	var boton_celular := pantalla.boton_del_celular()
	var total: Control = app.get("_panel_del_total")
	assert_float(_rect(info).end.x).is_less_equal(_rect(tabla).position.x + 0.5)
	assert_bool(_rect(info).grow(0.5).encloses(_rect(boton_celular))).is_true()
	assert_bool(_rect(info).grow(0.5).encloses(_rect(total))).is_true()
	assert_float(_rect(boton_celular).end.y).is_less_equal(_rect(total).position.y + 0.5)
	assert_bool((app.get("_titulo_de_tabla") as Control).visible).is_false()
	assert_bool((app.get("_encabezado") as Control).visible).is_true()
	var lista := _lista_del_registro()
	assert_float(_rect(lista).size.y).is_greater_equal(_rect(_fila(0)).size.y * 4.0)


# AC-PLY-242, AC-PLY-305
func test_los_tickets_en_apaisado_tactil_no_superponen_ni_tapan_la_lista() -> void:
	get_window().size = APAISADO
	await _abrir(M.TACTIL, Partida.desde({"jornada": GeneradorDeTickets.JORNADA_SIN_LECTOR}))
	_caja().call("abrir")
	await _cuadros(4)
	var programa := _programa()
	var interior := programa.interior
	var panel := interior.get_parent() as Control
	var titulo: Control = panel.get_node("Titulo")
	assert_bool(_rect(titulo).intersects(_rect(programa.imprimir))).is_false()
	assert_bool(_rect(titulo).intersects(_rect(programa.borrar))).is_false()
	assert_float(_rect(programa.imprimir).end.y).is_less_equal(
		_rect(programa.borrar).position.y + 0.5
	)
	var primero := programa.selectores[0]
	var ultimo := programa.selectores[2]
	assert_float(_rect(primero).position.y).is_greater(_rect(interior).position.y + 4.0)
	assert_float(_rect(ultimo).end.y).is_less(_rect(interior).end.y - 4.0)
	var segundo := programa.selectores[1]
	var cabecera: Button = segundo.get_node("Cabecera")
	await _toque_en(_medio(cabecera))
	await get_tree().create_timer(SelectorDeRenglon.DURACION_DE_LA_ANIMACION * 2.0).timeout
	var lista: Control = segundo.get_node("Lista")
	var desplazamiento: Control = segundo.get_node("Lista/Desplazamiento")
	assert_float(_rect(cabecera).position.y).is_equal_approx(_rect(lista).position.y, 2.0)
	assert_bool(_rect(cabecera).intersects(_rect(desplazamiento))).is_false()
