## Regresiones del diseño apaisado táctil en la computadora y el programa de tickets.
extends "res://test/escenas/local_tactil.gd"

const VERTICAL := Vector2i(390, 844)


func _computadora() -> Node3D:
	return _almacen.get_node("Estructura/base compu/StaticBody3D")


func _pantalla_de_la_computadora() -> PantallaDeComputadora:
	return _almacen.get_node("Interfaz/PantallaDeComputadora")


func _caja() -> Node3D:
	return _almacen.get("_puesto_de_la_caja")


func _programa() -> ProgramaDeTickets:
	return _almacen.get_node("Interfaz/ProgramaDeTickets")


func _medio(control: Control) -> Vector2:
	return _rect(control).get_center()


func _toque_en(punto: Vector2) -> void:
	_dedo(0, punto, true)
	_dedo(0, punto, false)
	await _cuadros()


func _girar(a: Vector2i) -> void:
	get_window().size = a
	await _cuadros(4)


func _cambiar_el_modo(modo: M) -> void:
	var detector: DetectorDeModoDeEntrada = auto_free(DetectorDeModoDeEntrada.new())
	add_child(detector)
	detector.preferir(modo)
	get_window().size_changed.emit()
	await _cuadros(4)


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
	var info := app.get_node("Columnas/Informacion") as Control
	var tabla := app.get_node("Columnas/Tabla") as Control
	var boton_celular := pantalla.boton_del_celular()
	var total := app.find_child("Total", true, false) as Control
	assert_float(_rect(info).end.x).is_less_equal(_rect(tabla).position.x + 0.5)
	assert_bool(_rect(info).grow(0.5).encloses(_rect(boton_celular))).is_true()
	assert_bool(_rect(info).grow(0.5).encloses(_rect(total))).is_true()
	assert_float(_rect(boton_celular).end.y).is_less_equal(_rect(total).position.y + 0.5)
	assert_bool((app.get_node("Columnas/Tabla/Contenido/Titulo") as Control).visible).is_false()
	assert_bool((app.get_node("Columnas/Tabla/Contenido/Encabezado") as Control).visible).is_true()
	var lista := app.get_node("Columnas/Tabla/Contenido/Desplazamiento") as ScrollContainer
	var filas := app.get_node("Columnas/Tabla/Contenido/Desplazamiento/Margen/Filas")
	assert_float(_rect(lista).size.y).is_greater_equal(_rect(filas.get_child(0)).size.y * 4.0)


# AC-PLY-243, AC-PLY-305
func test_volver_a_escritorio_restaura_el_orden_y_estilo_de_la_computadora() -> void:
	var jornada := ReglasDeLaPartida.PRIMERA_JORNADA
	while not Apertura.pide(jornada, Tarea.Tipo.RESPONDER_QUEJAS):
		jornada += 1
	get_window().size = APAISADO
	await _abrir(M.TECLADO_Y_MOUSE, Partida.desde({"jornada": jornada}))
	_computadora().call("abrir")
	await _cuadros(4)
	var pantalla := _pantalla_de_la_computadora()
	var app := pantalla.caja()
	var contenido := app.get_node("Columnas/Informacion/Margenes/Contenido")
	var cabecera := pantalla.get_node("Fondo/Marco/Margenes/Contenido/Cabecera")
	var marco := pantalla.get_node("Fondo/Marco")
	var boton_celular := pantalla.boton_del_celular()
	var orden_inicial: Array[String] = []
	for hijo in contenido.get_children():
		orden_inicial.append(hijo.name)
	var variacion_inicial := boton_celular.theme_type_variation
	await _cambiar_el_modo(M.TACTIL)
	assert_str(String(boton_celular.theme_type_variation)).is_equal("BotonDelRegistro")
	assert_object(boton_celular.get_parent()).is_same(app.ranura_del_celular())
	await _cambiar_el_modo(M.TECLADO_Y_MOUSE)
	var orden_restaurado: Array[String] = []
	for hijo in contenido.get_children():
		orden_restaurado.append(hijo.name)
	assert_array(orden_restaurado.slice(0, 7)).is_equal(orden_inicial.slice(0, 7))
	assert_object(boton_celular.get_parent()).is_same(marco)
	assert_str(String(boton_celular.theme_type_variation)).is_equal(String(variacion_inicial))
	assert_object(cabecera.get_node("Titulo")).is_not_null()
	assert_bool(app.ranura_de_titulo().visible).is_false()
	assert_bool(app.ranura_del_celular().visible).is_false()
	await _cambiar_el_modo(M.TACTIL)
	assert_object(boton_celular.get_parent()).is_same(app.ranura_del_celular())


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


# AC-PLY-242, AC-PLY-305
func test_rotar_tickets_con_selector_abierto_y_volver_a_escritorio() -> void:
	get_window().size = APAISADO
	await _abrir(M.TACTIL, Partida.desde({"jornada": GeneradorDeTickets.JORNADA_SIN_LECTOR}))
	_caja().call("abrir")
	await _cuadros(4)
	var programa := _programa()
	var segundo := programa.selectores[1]
	var cabecera: Button = segundo.get_node("Cabecera")
	await _toque_en(_medio(cabecera))
	await get_tree().create_timer(SelectorDeRenglon.DURACION_DE_LA_ANIMACION * 2.0).timeout
	assert_bool(segundo.esta_abierta()).is_true()
	await _girar(VERTICAL)
	var lista: Control = segundo.get_node("Lista")
	var desplazamiento: Control = segundo.get_node("Lista/Desplazamiento")
	assert_bool(segundo.esta_abierta()).is_true()
	assert_float(_rect(cabecera).position.y).is_equal_approx(_rect(lista).position.y, 2.0)
	assert_bool(_rect(cabecera).intersects(_rect(desplazamiento))).is_false()
	assert_str(String(programa.imprimir.theme_type_variation)).is_empty()
	await _cambiar_el_modo(M.TECLADO_Y_MOUSE)
	assert_str(String(programa.imprimir.theme_type_variation)).is_empty()
	assert_str(String(programa.borrar.theme_type_variation)).is_empty()
	var panel := programa.interior.get_parent() as Control
	assert_bool((panel.get_node("DivisorDeColumnas") as Control).visible).is_false()
	assert_bool((panel.get_node("SubtituloDeModo") as Control).visible).is_false()
