## Los gestos con el dedo en un teléfono apaisado (844×390) y en una tablet (1180×820): arrastrar
## una lista y una barra, deslizar las secciones y los pasos, y lo que se conserva al cambiar de
## modo. Las pantallas y los gestos vienen de `apoyo_del_apaisado_tactil.gd`.
extends "res://test/ui/interrupciones/apoyo_del_apaisado_tactil.gd"

const CHICO := Vector2i(568, 320)


## En un teléfono chico las filas no entran enteras y la lista se desplaza.
func _configuraciones() -> PantallaDeConfiguraciones:
	var pantalla: PantallaDeConfiguraciones = _montar(CHICO, CONFIGURACIONES)
	pantalla.preparar(_preferencias())
	pantalla.preferencias_cambiadas.connect(func(_p: Preferencias) -> void: _avisos += 1)
	pantalla.abrir()
	return pantalla


func _lista_de(pantalla: Node) -> ScrollContainer:
	return pantalla.get_node("Fondo/Panel/Desplazador")


func _primero_de(raiz: Node, tipo: Variant, adentro: Rect2) -> Control:
	for hijo: Node in raiz.find_children("*", "", true, false):
		var control := hijo as Control
		if (
			is_instance_of(control, tipo)
			and control.is_visible_in_tree()
			and adentro.encloses(control.get_global_rect())
		):
			return control
	return null


func _logros(tamano: Vector2i, logros: Logros) -> PantallaDeLogros:
	var pantalla: PantallaDeLogros = _montar(tamano, LOGROS)
	pantalla.preparar(logros, CasoDeInvestigacion.de_la_partida())
	pantalla.abrir()
	return pantalla


func _deslizar_logros(pantalla: PantallaDeLogros, sentido: int) -> void:
	var lista := _lista_de(pantalla).get_global_rect()
	_deslizar(pantalla.get_viewport(), lista.get_center(), Vector2(sentido * lista.size.x / 2.0, 0))
	await _asentar()


func _pasos(pantalla: PantallaDeInstrucciones) -> InstruccionesDelJefe:
	return pantalla.get("_instrucciones")


func _recorrido_minimo(pantalla: PantallaDeInstrucciones) -> float:
	var escala := (pantalla.get("_recuadro") as Control).get_global_transform().get_scale().x
	return LienzoDelTelefono.LADO_TOCABLE * escala


func test_al_soltar_la_lista_sigue_un_rato() -> void:  # AC-PLY-302, AC-CFG-081
	Input.emulate_touch_from_mouse = true
	var pantalla := _configuraciones()
	await _asentar()
	var lista := _lista_de(pantalla)
	var nombre := (pantalla.filas()[0].get_child(0) as Control).get_global_rect().get_center()
	await _arrastrar(pantalla, nombre, nombre - Vector2(0, 150))
	var al_soltar := lista.scroll_vertical
	await _asentar()
	assert_int(lista.scroll_vertical).is_greater(al_soltar)


# AC-CFG-081
func test_arrastrar_sobre_un_boton_desplaza_la_lista_y_no_cambia_ningun_valor() -> void:
	Input.emulate_touch_from_mouse = true
	var pantalla := _configuraciones()
	await _asentar()
	var lista := _lista_de(pantalla)
	var boton := _primero_de(pantalla, Button, lista.get_global_rect())
	assert_object(boton).is_not_null()
	var centro := boton.get_global_rect().get_center()
	await _arrastrar(pantalla, centro, centro - Vector2(0, 150))
	assert_int(lista.scroll_vertical).is_greater(0)
	assert_int(_avisos).is_zero()


func test_arrastrar_una_barra_de_un_tope_al_otro_no_mueve_la_lista() -> void:  # AC-CFG-081
	Input.emulate_touch_from_mouse = true
	var pantalla := _configuraciones()
	await _asentar()
	var lista := _lista_de(pantalla)
	var barra := _primero_de(pantalla, HSlider, lista.get_global_rect()) as HSlider
	assert_object(barra).is_not_null()
	var caja := barra.get_global_rect()
	var altura := caja.get_center().y
	await _arrastrar(pantalla, Vector2(caja.position.x + 2.0, altura), Vector2(caja.end.x, altura))
	assert_float(barra.value).is_equal(barra.max_value)
	assert_int(lista.scroll_vertical).is_zero()
	await _arrastrar(pantalla, Vector2(caja.end.x - 2.0, altura), Vector2(caja.position.x, altura))
	assert_float(barra.value).is_equal(barra.min_value)
	assert_int(lista.scroll_vertical).is_zero()


func test_los_logros_se_pasan_deslizando() -> void:  # AC-ACH-020
	for tamano: Vector2i in TAMANOS:
		var pantalla := _logros(tamano, Logros.new())
		await _asentar()
		var visibles: Array[StringName] = []
		for nombre: StringName in pantalla.columnas():
			if (pantalla.get("_columnas") as Control).get_node(String(nombre)).visible:
				visibles.append(nombre)
		assert_array(visibles).has_size(1)
		assert_str(pantalla.seccion_actual()).is_equal(visibles[0])
		await _deslizar_logros(pantalla, -1)
		assert_str(pantalla.seccion_actual()).is_equal(pantalla.columnas()[1])
		await _deslizar_logros(pantalla, 1)
		await _deslizar_logros(pantalla, 1)
		assert_str(pantalla.seccion_actual()).is_equal(pantalla.columnas()[2])


func test_con_todo_descubierto_la_ultima_pista_llega_y_volver_no_se_mueve() -> void:  # AC-ACH-020
	Input.emulate_touch_from_mouse = true
	var pantalla := _logros(APAISADO, Logros.completos(CasoDeInvestigacion.de_la_partida()))
	await _asentar()
	var lista := _lista_de(pantalla)
	var volver := (pantalla.get("_volver") as Control).get_global_rect()
	var abajo := lista.get_global_rect().get_center()
	for _vez: int in 40:
		var antes := lista.scroll_vertical
		await _arrastrar(pantalla, abajo, abajo - Vector2(0, lista.size.y * 0.8))
		await _asentar()
		if lista.scroll_vertical == antes:
			break
	var entradas := pantalla.entradas(pantalla.columnas()[0])
	assert_bool(entradas.is_empty()).is_false()
	var ultima := entradas[-1].get_global_rect()
	var visible := lista.get_global_rect()
	assert_float(ultima.end.y).is_less_equal(visible.end.y + TOLERANCIA)
	(
		assert_bool((pantalla.get("_volver") as Control).get_global_rect().is_equal_approx(volver))
		. is_true()
	)


# AC-ACH-020
func test_los_logros_vuelven_a_tres_columnas_y_conservan_la_seccion_y_el_lugar() -> void:
	var pantalla := _logros(APAISADO, Logros.completos(CasoDeInvestigacion.de_la_partida()))
	await _asentar()
	await _deslizar_logros(pantalla, -1)
	await _deslizar_logros(pantalla, -1)
	var lista := _lista_de(pantalla)
	var seccion := pantalla.seccion_actual()
	var barra := lista.get_v_scroll_bar()
	var lugar := roundi((barra.max_value - barra.page) / 2.0)
	assert_int(lugar).is_greater(0)
	lista.scroll_vertical = lugar
	_detector.preferir(M.TECLADO_Y_MOUSE)
	pantalla.get_viewport().size_changed.emit()
	await _asentar()
	var columnas := (pantalla.get("_columnas") as Control).get_children()
	var anterior := -INF
	for columna: Control in columnas:
		assert_bool(columna.is_visible_in_tree()).is_true()
		assert_float(columna.get_global_rect().position.x).is_greater(anterior)
		anterior = columna.get_global_rect().end.x - TOLERANCIA
	_detector.preferir(M.TACTIL)
	pantalla.get_viewport().size_changed.emit()
	await _asentar()
	assert_str(pantalla.seccion_actual()).is_equal(seccion)
	assert_int(lista.scroll_vertical).is_equal(lugar)


func test_las_instrucciones_avanzan_y_vuelven_deslizando() -> void:  # AC-SHF-160
	for tamano: Vector2i in TAMANOS:
		var ahora: Array[int] = [0]
		var pantalla := _instrucciones(tamano, ahora)
		pantalla.mostrar(InstruccionesDelJefe.de_la_jornada(GUION.mensajes, 1))
		_avanzar_el_reloj(pantalla, ahora, 1000000)
		var caja := (pantalla.get("_recuadro") as Control).get_global_rect()
		var vista := pantalla.get_viewport()
		var largo := Vector2(caja.size.x * 0.5, 0)
		var pasos := _pasos(pantalla)
		assert_bool(pasos.se_puede_volver()).is_false()
		_deslizar(vista, caja.get_center(), largo)
		assert_int(pasos.paso_actual()).is_equal(1)
		_deslizar(vista, caja.get_center(), -largo)
		assert_int(pasos.paso_actual()).is_equal(2)
		_deslizar(vista, caja.get_center(), largo)
		assert_int(pasos.paso_actual()).is_equal(1)


# AC-SHF-160
func test_las_instrucciones_no_pasan_de_los_bordes_ni_con_un_gesto_corto_o_vertical() -> void:
	var ahora: Array[int] = [0]
	var pantalla := _instrucciones(APAISADO, ahora)
	pantalla.mostrar(InstruccionesDelJefe.de_la_jornada(GUION.mensajes, 1))
	_avanzar_el_reloj(pantalla, ahora, 1000000)
	var caja := (pantalla.get("_recuadro") as Control).get_global_rect()
	var vista := pantalla.get_viewport()
	var pasos := _pasos(pantalla)
	var minimo := _recorrido_minimo(pantalla)
	_deslizar(vista, caja.get_center(), Vector2(-minimo * 0.5, 0))
	assert_int(pasos.paso_actual()).is_equal(1)
	_deslizar(vista, caja.get_center(), Vector2(-minimo, minimo * 1.5))
	assert_int(pasos.paso_actual()).is_equal(1)
	while not pasos.en_el_ultimo():
		pantalla.call("_al_avanzar")
	var ultimo := pasos.paso_actual()
	_deslizar(vista, caja.get_center(), Vector2(-caja.size.x * 0.5, 0))
	assert_int(pasos.paso_actual()).is_equal(ultimo)
	assert_bool(pasos.terminadas()).is_false()


func test_un_deslizamiento_vertical_desplaza_el_texto_del_paso() -> void:  # AC-SHF-160
	var ahora: Array[int] = [0]
	var pantalla := _instrucciones(APAISADO, ahora)
	var jornada := ReglasDeLaPartida.PRIMERA_JORNADA
	pantalla.mostrar(InstruccionesDelJefe.de_la_jornada(GUION.mensajes, jornada))
	var recuadro: Control = pantalla.get("_recuadro")
	var pasos := _pasos(pantalla)
	var largo := false
	while not largo and not pasos.en_el_ultimo():
		_avanzar_el_reloj(pantalla, ahora, 1000000)
		largo = recuadro.call("sigue_abajo")
		if not largo:
			pantalla.call("_al_avanzar")
	assert_bool(largo).is_true()
	var caja := recuadro.get_global_rect()
	_deslizar(pantalla.get_viewport(), caja.get_center(), Vector2(0, -caja.size.y * 0.4))
	assert_float((recuadro.get("hoja") as Control).position.y).is_less(0.0)


func test_cambiar_de_modo_conserva_el_paso_de_las_instrucciones() -> void:  # AC-PLY-303
	var ahora: Array[int] = [0]
	var pantalla := _instrucciones(APAISADO, ahora)
	pantalla.mostrar(InstruccionesDelJefe.de_la_jornada(GUION.mensajes, 1))
	_avanzar_el_reloj(pantalla, ahora, 1000000)
	pantalla.call("_al_avanzar")
	var paso := _pasos(pantalla).paso_actual()
	var contador: Label = pantalla.get("_contador")
	var texto := contador.text
	_detector.preferir(M.TECLADO_Y_MOUSE)
	pantalla.get_viewport().size_changed.emit()
	await _asentar()
	_detector.preferir(M.TACTIL)
	pantalla.get_viewport().size_changed.emit()
	await _asentar()
	assert_bool(pantalla.visible).is_true()
	assert_int(_pasos(pantalla).paso_actual()).is_equal(paso)
	assert_str(contador.text).is_equal(texto)


# AC-INV-260
func test_cambiar_de_modo_conserva_la_opcion_de_la_hipotesis_sin_elegir_ni_navegar() -> void:
	var expediente := Expediente.new(CasoDeInvestigacion.de_la_partida())
	expediente.registrar("2A")
	var reflexion := ReflexionDeCierre.para(4, expediente)
	reflexion.empezar()
	var pantalla: PantallaDeHipotesis = _montar(APAISADO, HIPOTESIS)
	var pedidos := [0]
	pantalla.eleccion_pedida.connect(func(_i: String) -> void: pedidos[0] += 1)
	pantalla.anterior_pedido.connect(func() -> void: pedidos[0] += 1)
	pantalla.siguiente_pedido.connect(func() -> void: pedidos[0] += 1)
	pantalla.mostrar(reflexion)
	reflexion.siguiente()
	pantalla.mostrar(reflexion)
	await _asentar()
	var opcion := reflexion.mostrada()
	_detector.preferir(M.TECLADO_Y_MOUSE)
	pantalla.get_viewport().size_changed.emit()
	await _asentar()
	_detector.preferir(M.TACTIL)
	pantalla.get_viewport().size_changed.emit()
	await _asentar()
	assert_object(reflexion.mostrada()).is_same(opcion)
	assert_str((pantalla.get("_titulo") as Label).text).is_equal(opcion.titulo)
	assert_int(pedidos[0]).is_zero()
