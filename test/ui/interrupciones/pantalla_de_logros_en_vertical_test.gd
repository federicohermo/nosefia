## La pantalla de logros en un teléfono: una sección por vez, que se arrastra y se cambia
## deslizando el dedo o con las flechas.
extends GdUnitTestSuite

const ESCENA := "res://src/ui/interrupciones/pantalla_de_logros.tscn"
const TELEFONO := Vector2i(390, 844)
const TELEFONO_APAISADO := Vector2i(844, 390)
## El lado mínimo de lo que se toca, en puntos de la pantalla.
const DEDO := 44.0


func after_test() -> void:
	Input.emulate_touch_from_mouse = false


## Con `descubierto`, las pistas traen su foto al ancho y la sección no entra en el teléfono.
func _pantalla(tamano: Vector2i, descubierto: bool = false) -> PantallaDeLogros:
	var ventana: SubViewport = auto_free(SubViewport.new())
	ventana.size = tamano
	add_child(ventana)
	var pantalla: PantallaDeLogros = load(ESCENA).instantiate()
	ventana.add_child(pantalla)
	var caso := CasoDeInvestigacion.de_la_partida()
	pantalla.preparar(Logros.completos(caso) if descubierto else Logros.new(), caso)
	pantalla.abrir()
	return pantalla


func _asentar() -> void:
	for _cuadro: int in 3:
		await get_tree().process_frame


func _columnas(pantalla: PantallaDeLogros) -> Array[Rect2]:
	var rectangulos: Array[Rect2] = []
	for columna: Control in pantalla.get_node("Fondo/Panel/Desplazador/Columnas").get_children():
		rectangulos.append(columna.get_global_rect())
	return rectangulos


func _lista(pantalla: PantallaDeLogros) -> ScrollContainer:
	return pantalla.get_node("Fondo/Panel/Desplazador")


func _puntero(ventana: Viewport, evento: InputEventMouse, donde: Vector2) -> void:
	evento.position = donde
	evento.global_position = donde
	ventana.push_input(evento, true)
	await get_tree().process_frame


func _arrastrar(pantalla: PantallaDeLogros, desde: Vector2, hasta: Vector2) -> void:
	var ventana := pantalla.get_viewport()
	var apretar := InputEventMouseButton.new()
	apretar.button_index = MOUSE_BUTTON_LEFT
	apretar.button_mask = MOUSE_BUTTON_MASK_LEFT
	apretar.pressed = true
	await _puntero(ventana, apretar, desde)
	var antes := desde
	for paso: int in range(1, 11):
		var ahora := desde.lerp(hasta, paso / 10.0)
		var mover := InputEventMouseMotion.new()
		mover.button_mask = MOUSE_BUTTON_MASK_LEFT
		mover.relative = ahora - antes
		await _puntero(ventana, mover, ahora)
		antes = ahora
	var soltar := InputEventMouseButton.new()
	soltar.button_index = MOUSE_BUTTON_LEFT
	await _puntero(ventana, soltar, hasta)


func _columna_visible(pantalla: PantallaDeLogros) -> Control:
	var visibles: Array[Control] = []
	for columna: Control in pantalla.get_node("Fondo/Panel/Desplazador/Columnas").get_children():
		if columna.visible:
			visibles.append(columna)
	assert_int(visibles.size()).is_equal(1)
	return visibles[0]


func _assert_una_sola(pantalla: PantallaDeLogros) -> void:
	var rectangulo := _columna_visible(pantalla).get_global_rect()
	assert_float(rectangulo.position.x).is_greater_equal(0.0)
	assert_float(rectangulo.end.x).is_less_equal(float(TELEFONO.x))


## Un dedo que se apoya en la lista y se levanta a `recorrido` unidades del lienzo.
func _deslizar(pantalla: PantallaDeLogros, recorrido: Vector2) -> void:
	var ventana := pantalla.get_viewport()
	var desde := _lista(pantalla).get_global_rect().get_center()
	var toque := InputEventScreenTouch.new()
	toque.index = 0
	toque.position = desde
	toque.pressed = true
	ventana.push_input(toque, true)
	var suelta := InputEventScreenTouch.new()
	suelta.index = 0
	suelta.position = desde + recorrido * pantalla.marco().scale
	suelta.pressed = false
	ventana.push_input(suelta, true)
	await get_tree().process_frame


func _tocar(pantalla: PantallaDeLogros, flecha: String) -> void:
	(pantalla.get_node("Fondo/Panel/Navegacion/" + flecha) as Button).pressed.emit()
	await get_tree().process_frame


func _tecla(pantalla: PantallaDeLogros, accion: StringName) -> void:
	var evento := InputEventAction.new()
	evento.action = accion
	evento.pressed = true
	pantalla.get_viewport().push_input(evento)
	await get_tree().process_frame


func test_en_vertical_se_ve_una_sola_seccion_y_volver_alcanza_para_un_dedo() -> void:  # AC-ACH-015
	var pantalla := _pantalla(TELEFONO)
	await _asentar()
	_assert_una_sola(pantalla)
	assert_str(_columna_visible(pantalla).name).is_equal(PantallaDeLogros.TEXTO_DE_LAS_PISTAS)
	var volver := (pantalla.get_node("Fondo/Panel/Volver") as Control).get_global_rect()
	assert_float(volver.size.x).is_greater_equal(DEDO)
	assert_float(volver.size.y).is_greater_equal(DEDO)
	assert_bool(Rect2(Vector2.ZERO, TELEFONO).encloses(volver)).is_true()


func test_arrastrando_la_lista_se_llega_al_ultimo_logro() -> void:  # AC-ACH-015
	Input.emulate_touch_from_mouse = true
	var pantalla := _pantalla(TELEFONO, true)
	await _asentar()
	var lista := _lista(pantalla)
	var ultimo: Control = pantalla.entradas(PantallaDeLogros.TEXTO_DE_LAS_PISTAS).back()
	assert_bool(lista.get_global_rect().encloses(ultimo.get_global_rect())).is_false()
	var desde := lista.get_global_rect().get_center()
	await _arrastrar(pantalla, desde, desde - Vector2(0, 3000))
	assert_bool(lista.get_global_rect().grow(1.0).encloses(ultimo.get_global_rect())).is_true()


func test_girar_pone_las_columnas_de_costado_y_vuelve_al_mismo_lugar() -> void:  # AC-ACH-015
	var pantalla := _pantalla(TELEFONO, true)
	await _asentar()
	var lista := _lista(pantalla)
	lista.scroll_vertical = 100
	await _asentar()
	var lugar := lista.scroll_vertical
	assert_int(lugar).is_greater(0)
	var ventana := pantalla.get_viewport() as SubViewport
	ventana.size = TELEFONO_APAISADO
	await _asentar()
	assert_bool(pantalla.visible).is_true()
	var columnas := _columnas(pantalla)
	assert_int(columnas.size()).is_equal(3)
	for indice: int in range(1, columnas.size()):
		assert_float(columnas[indice].position.x).is_greater_equal(columnas[indice - 1].end.x)
	ventana.size = TELEFONO
	await _asentar()
	_assert_una_sola(pantalla)
	assert_int(lista.scroll_vertical).is_equal(lugar)


func test_la_foto_descubierta_se_lee_al_ancho_de_la_lista() -> void:  # AC-ACH-015
	var pantalla := _pantalla(TELEFONO, true)
	await _asentar()
	var entrada := pantalla.entradas(&"PISTAS")[0]
	var figura := entrada.get_child(0) as TextureRect
	var ancho := figura.get_global_rect().size.x
	assert_float(ancho).is_greater_equal(TELEFONO.x - 48.0)


func test_un_arrastre_rapido_continua_cuando_el_dedo_suelta() -> void:  # AC-ACH-015
	Input.emulate_touch_from_mouse = true
	var pantalla := _pantalla(TELEFONO, true)
	await _asentar()
	var lista := _lista(pantalla)
	var desde := lista.get_global_rect().get_center()
	var ventana := pantalla.get_viewport()
	var apretar := InputEventMouseButton.new()
	apretar.position = desde
	apretar.button_index = MOUSE_BUTTON_LEFT
	apretar.pressed = true
	ventana.push_input(apretar, true)
	var mover := InputEventMouseMotion.new()
	mover.relative = Vector2(0, -80)
	mover.position = desde + mover.relative
	mover.button_mask = MOUSE_BUTTON_MASK_LEFT
	ventana.push_input(mover, true)
	var soltar := InputEventMouseButton.new()
	soltar.position = mover.position
	soltar.button_index = MOUSE_BUTTON_LEFT
	ventana.push_input(soltar, true)
	var al_soltar := lista.scroll_vertical
	assert_int(al_soltar).is_greater(0)
	await get_tree().create_timer(0.5).timeout
	var al_frenar := lista.scroll_vertical
	assert_int(al_frenar).is_greater(al_soltar)
	await get_tree().create_timer(0.2).timeout
	assert_int(lista.scroll_vertical).is_equal(al_frenar)


func test_deslizar_a_los_costados_pasa_a_la_siguiente_o_a_la_anterior() -> void:  # AC-ACH-016
	var pantalla := _pantalla(TELEFONO)
	await _asentar()
	var lado := Vector2(2.0 * LienzoDelTelefono.LADO_TOCABLE, 0.0)
	var vistas: Array[StringName] = [pantalla.seccion_actual()]
	for _paso: int in 3:
		await _deslizar(pantalla, -lado)
		vistas.append(pantalla.seccion_actual())
	assert_array(vistas).is_equal(
		[&"PISTAS", &"FINALES", &"LOGROS", &"PISTAS"] as Array[StringName]
	)
	await _deslizar(pantalla, lado)
	assert_str(pantalla.seccion_actual()).is_equal(PantallaDeLogros.TEXTO_DE_LOS_LOGROS)
	assert_str(_columna_visible(pantalla).name).is_equal(PantallaDeLogros.TEXTO_DE_LOS_LOGROS)


func test_un_gesto_corto_o_vertical_no_cambia_de_seccion() -> void:  # AC-ACH-016
	var pantalla := _pantalla(TELEFONO)
	await _asentar()
	var minimo := LienzoDelTelefono.LADO_TOCABLE
	await _deslizar(pantalla, Vector2(-minimo * 0.5, 0.0))
	await _deslizar(pantalla, Vector2(-2.0 * minimo, 3.0 * minimo))
	assert_str(pantalla.seccion_actual()).is_equal(PantallaDeLogros.TEXTO_DE_LAS_PISTAS)


func test_las_flechas_llevan_a_la_vecina_y_alcanzan_para_un_dedo() -> void:  # AC-ACH-016
	var pantalla := _pantalla(TELEFONO)
	await _asentar()
	var anterior := pantalla.get_node("Fondo/Panel/Navegacion/Anterior") as Button
	var siguiente := pantalla.get_node("Fondo/Panel/Navegacion/Siguiente") as Button
	for flecha: Button in [anterior, siguiente]:
		var rectangulo := flecha.get_global_rect()
		assert_float(rectangulo.size.x).is_greater_equal(DEDO)
		assert_float(rectangulo.size.y).is_greater_equal(DEDO)
		assert_bool(Rect2(Vector2.ZERO, TELEFONO).encloses(rectangulo)).is_true()
	assert_str((anterior.get_node("Contenido/Nombre") as Label).text).is_equal(
		PantallaDeLogros.TEXTO_DE_LOS_LOGROS
	)
	assert_str((siguiente.get_node("Contenido/Nombre") as Label).text).is_equal(
		PantallaDeLogros.TEXTO_DE_LOS_FINALES
	)
	await _tocar(pantalla, "Anterior")
	assert_str(pantalla.seccion_actual()).is_equal(PantallaDeLogros.TEXTO_DE_LOS_LOGROS)
	await _tocar(pantalla, "Siguiente")
	await _tocar(pantalla, "Siguiente")
	assert_str(pantalla.seccion_actual()).is_equal(PantallaDeLogros.TEXTO_DE_LOS_FINALES)
	var titulo := pantalla.get_node("Fondo/Panel/Navegacion/Seccion") as Label
	assert_str(titulo.text).is_equal(PantallaDeLogros.TEXTO_DE_LOS_FINALES)


func test_con_el_teclado_derecha_e_izquierda_cambian_de_seccion() -> void:  # AC-ACH-016
	var pantalla := _pantalla(TELEFONO)
	await _asentar()
	await _tecla(pantalla, &"ui_right")
	assert_str(pantalla.seccion_actual()).is_equal(PantallaDeLogros.TEXTO_DE_LOS_FINALES)
	await _tecla(pantalla, &"ui_left")
	await _tecla(pantalla, &"ui_left")
	assert_str(pantalla.seccion_actual()).is_equal(PantallaDeLogros.TEXTO_DE_LOS_LOGROS)


func test_la_seccion_que_llega_entra_desde_el_costado_y_termina_quieta() -> void:  # AC-ACH-016
	var pantalla := _pantalla(TELEFONO)
	await _asentar()
	await _tocar(pantalla, "Siguiente")
	var columna := _columna_visible(pantalla)
	assert_float(columna.position.x).is_greater(0.0)
	await get_tree().create_timer(PantallaDeInstrucciones.DURACION_DEL_DESLIZAMIENTO * 3.0).timeout
	assert_float(columna.position.x).is_equal(0.0)
	await _tocar(pantalla, "Anterior")
	assert_float(_columna_visible(pantalla).position.x).is_less(0.0)


func test_hay_un_punto_por_seccion_y_se_distingue_el_de_la_que_se_ve() -> void:  # AC-ACH-016
	var pantalla := _pantalla(TELEFONO)
	await _asentar()
	var puntos := pantalla.get_node("Fondo/Panel/Puntos") as Control
	var secciones := pantalla.get_node("Fondo/Panel/Desplazador/Columnas").get_child_count()
	assert_bool(puntos.visible).is_true()
	assert_int(puntos.get_child_count()).is_equal(secciones)
	var seccion := 0
	for _vuelta: int in secciones:
		for indice: int in secciones:
			var opacidad := (puntos.get_child(indice) as Control).modulate.a
			if indice == seccion:
				assert_float(opacidad).is_equal(1.0)
			else:
				assert_float(opacidad).is_less(1.0)
		await _tocar(pantalla, "Siguiente")
		seccion = RuedaDeSecciones.siguiente(seccion, secciones)


func test_en_apaisado_no_hay_flechas_y_deslizar_no_cambia_nada() -> void:  # AC-ACH-015 AC-ACH-016
	var pantalla := _pantalla(TELEFONO_APAISADO)
	await _asentar()
	assert_bool((pantalla.get_node("Fondo/Panel/Navegacion") as Control).visible).is_false()
	assert_bool((pantalla.get_node("Fondo/Panel/Puntos") as Control).visible).is_false()
	await _deslizar(pantalla, Vector2(-2.0 * LienzoDelTelefono.LADO_TOCABLE, 0.0))
	assert_str(pantalla.seccion_actual()).is_equal(PantallaDeLogros.TEXTO_DE_LAS_PISTAS)
	for columna: Rect2 in _columnas(pantalla):
		assert_float(columna.size.x).is_greater(0.0)
