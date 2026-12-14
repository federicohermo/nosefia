## Configuraciones en un teléfono: el nombre de cada fila arriba de sus controles, un dedo acierta
## a cada uno, la lista se desplaza y girar no pierde nada.
extends GdUnitTestSuite

const ESCENA := "res://src/ui/interrupciones/pantalla_de_configuraciones.tscn"
const C := Preferencias.Campo
const TELEFONO := Vector2i(390, 844)
const TELEFONO_APAISADO := Vector2i(844, 390)
## Un teléfono chico, donde la lista no entra entera y se desplaza.
const TELEFONO_CHICO := Vector2i(360, 640)
const TELEFONO_CHICO_APAISADO := Vector2i(640, 360)
## Más ancha que el lienzo vertical en proporción: el marco queda más ancho que en un teléfono.
const TABLET := Vector2i(820, 1180)
## El lado mínimo de lo que se toca, en puntos de la pantalla.
const DEDO := 44.0

var _avisos: int = 0


func before_test() -> void:
	_avisos = 0


func after_test() -> void:
	Input.emulate_touch_from_mouse = false
	var ajuste: AjusteDePreferencias = auto_free(AjusteDePreferencias.new())
	add_child(ajuste)
	ajuste.aplicar(Preferencias.new())


func _pantalla(tamano: Vector2i) -> PantallaDeConfiguraciones:
	var ventana: SubViewport = auto_free(SubViewport.new())
	ventana.size = tamano
	add_child(ventana)
	var pantalla: PantallaDeConfiguraciones = load(ESCENA).instantiate()
	ventana.add_child(pantalla)
	pantalla.preparar(Preferencias.new())
	pantalla.preferencias_cambiadas.connect(func(_p: Preferencias) -> void: _avisos += 1)
	pantalla.abrir()
	return pantalla


func _con_la_letra_al_maximo() -> void:
	var grande := Preferencias.new()
	grande.poner(C.TEXTOS, Preferencias.maximo(C.TEXTOS))
	var ajuste: AjusteDePreferencias = auto_free(AjusteDePreferencias.new())
	add_child(ajuste)
	ajuste.aplicar(grande)


func _asentar() -> void:
	for _cuadro: int in 3:
		await get_tree().process_frame


func _nombre(pantalla: PantallaDeConfiguraciones, indice: int) -> Control:
	return pantalla.filas()[indice].get_child(0)


func _tocables(fila: Node) -> Array[Node]:
	var tocables := fila.find_children("*", "Button", false, false)
	tocables.append_array(fila.find_children("*", "HSlider", false, false))
	return tocables


func _barra(pantalla: PantallaDeConfiguraciones, campo: Preferencias.Campo) -> HSlider:
	var fila := pantalla.filas()[Preferencias.CAMPOS.find(campo)]
	return fila.find_children("*", "HSlider", false, false)[0]


func _lista(pantalla: PantallaDeConfiguraciones) -> ScrollContainer:
	return pantalla.get_node("Fondo/Panel/Desplazador")


func _puntero(ventana: Viewport, evento: InputEventMouse, donde: Vector2) -> void:
	evento.position = donde
	evento.global_position = donde
	ventana.push_input(evento, true)
	await get_tree().process_frame


func _arrastrar(pantalla: PantallaDeConfiguraciones, desde: Vector2, hasta: Vector2) -> void:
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


func test_en_un_telefono_el_nombre_va_arriba_y_cada_control_se_toca() -> void:  # AC-CFG-058
	for con_letra_grande: bool in [false, true]:
		if con_letra_grande:
			_con_la_letra_al_maximo()
		var pantalla := _pantalla(TELEFONO)
		await _asentar()
		for indice: int in pantalla.filas().size():
			var nombre := _nombre(pantalla, indice).get_global_rect()
			for control: Control in _tocables(pantalla.filas()[indice]):
				var rect := control.get_global_rect()
				assert_float(rect.size.x).is_greater_equal(DEDO)
				assert_float(rect.size.y).is_greater_equal(DEDO)
				assert_float(rect.position.x).is_greater_equal(0.0)
				assert_float(rect.end.x).is_less_equal(float(TELEFONO.x))
				assert_float(rect.position.y).is_greater_equal(nombre.end.y - 0.5)
			assert_float(nombre.end.x).is_less_equal(float(TELEFONO.x))
		var volver := (pantalla.get_node("Fondo/Panel/Volver") as Control).get_global_rect()
		assert_float(volver.size.x).is_greater_equal(DEDO)
		assert_float(volver.size.y).is_greater_equal(DEDO)
		assert_bool(Rect2(Vector2.ZERO, TELEFONO).encloses(volver)).is_true()


func test_en_apaisado_cada_nombre_queda_a_la_izquierda_de_sus_controles() -> void:  # AC-CFG-058
	var pantalla := _pantalla(Vector2i(1920, 1080))
	await _asentar()
	for indice: int in pantalla.filas().size():
		var nombre := _nombre(pantalla, indice).get_global_rect()
		for control: Control in _tocables(pantalla.filas()[indice]):
			var rect := control.get_global_rect()
			assert_float(rect.position.x).is_greater_equal(nombre.end.x)
			assert_float(rect.position.y).is_less(nombre.end.y)
			assert_float(rect.end.y).is_greater(nombre.position.y)


func test_en_una_tablet_los_controles_comparten_el_renglon_de_abajo() -> void:  # AC-CFG-058
	var pantalla := _pantalla(TABLET)
	await _asentar()
	for indice: int in pantalla.filas().size():
		var nombre := _nombre(pantalla, indice).get_global_rect()
		var controles := _tocables(pantalla.filas()[indice])
		var renglon := (controles[0] as Control).get_global_rect().get_center().y
		for control: Control in controles:
			var rect := control.get_global_rect()
			assert_float(rect.position.y).is_greater_equal(nombre.end.y - 0.5)
			assert_float(rect.position.y).is_less(renglon)
			assert_float(rect.end.y).is_greater(renglon)
			assert_float(rect.end.x).is_less_equal(float(TABLET.x))


func test_en_390x844_la_lista_entra_sin_desplazar() -> void:  # AC-CFG-058
	var pantalla := _pantalla(TELEFONO)
	await _asentar()
	var lista := _lista(pantalla)
	var barra := lista.get_v_scroll_bar()
	assert_float(barra.max_value - barra.page).is_less_equal(0.0)


func test_arrastrar_fuera_de_las_barras_desplaza_y_no_cambia_nada() -> void:  # AC-CFG-059
	Input.emulate_touch_from_mouse = true
	_con_la_letra_al_maximo()
	var pantalla := _pantalla(TELEFONO_CHICO)
	await _asentar()
	var lista := _lista(pantalla)
	var menos: Button = pantalla.filas()[0].get_child(1)
	for desde: Vector2 in [
		_nombre(pantalla, 2).get_global_rect().get_center(),
		menos.get_global_rect().get_center(),
	]:
		lista.scroll_vertical = 0
		await _asentar()
		await _arrastrar(pantalla, desde, desde - Vector2(0, 150))
		assert_int(lista.scroll_vertical).is_greater(0)
	assert_int(_avisos).is_zero()


func test_arrastrar_una_barra_cambia_su_valor_y_no_desplaza() -> void:  # AC-CFG-059
	Input.emulate_touch_from_mouse = true
	_con_la_letra_al_maximo()
	var pantalla := _pantalla(TELEFONO_CHICO)
	await _asentar()
	var barra := _barra(pantalla, C.EFECTOS)
	var rect := barra.get_global_rect()
	var derecha := Vector2(rect.end.x - 1.0, rect.get_center().y)
	var izquierda := Vector2(rect.position.x + 1.0, rect.get_center().y - 60.0)
	await _arrastrar(pantalla, derecha, izquierda)
	assert_float(barra.value).is_equal_approx(Preferencias.minimo(C.EFECTOS), 1e-6)
	assert_int(_lista(pantalla).scroll_vertical).is_zero()


func test_girar_no_cierra_ni_pierde_el_valor_el_foco_ni_el_lugar() -> void:  # AC-CFG-060
	_con_la_letra_al_maximo()
	var pantalla := _pantalla(TELEFONO_CHICO)
	await _asentar()
	var barra := _barra(pantalla, C.BRILLO)
	barra.value = Preferencias.maximo(C.BRILLO)
	barra.grab_focus()
	var lista := _lista(pantalla)
	await _asentar()
	lista.scroll_vertical = 40
	await _asentar()
	var lugar := lista.scroll_vertical
	assert_int(lugar).is_greater(0)
	var ventana := pantalla.get_viewport() as SubViewport
	for tamano: Vector2i in [TELEFONO_CHICO_APAISADO, TELEFONO_CHICO]:
		ventana.size = tamano
		await _asentar()
		assert_bool(pantalla.visible).is_true()
		assert_float(barra.value).is_equal_approx(Preferencias.maximo(C.BRILLO), 1e-6)
		assert_bool(barra.has_focus()).is_true()
	assert_int(lista.scroll_vertical).is_equal(lugar)


func test_volver_queda_quieto_al_pie_mientras_la_lista_se_desplaza() -> void:  # AC-CFG-058
	_con_la_letra_al_maximo()
	var tamano := TELEFONO_CHICO
	var pantalla := _pantalla(tamano)
	await _asentar()
	var lista := _lista(pantalla)
	var volver: Control = pantalla.get_node("Fondo/Panel/Volver")
	var pie := volver.get_global_rect()
	lista.scroll_vertical = int(lista.get_v_scroll_bar().max_value)
	await _asentar()
	var ultimo := _tocables(pantalla.filas().back()).back() as Control
	assert_bool(lista.get_global_rect().grow(1.0).encloses(ultimo.get_global_rect())).is_true()
	assert_bool(volver.get_global_rect().is_equal_approx(pie)).is_true()
	assert_float(pie.end.y).is_greater_equal(tamano.y - 64.0)
	assert_float(pie.size.y).is_greater_equal(DEDO)
