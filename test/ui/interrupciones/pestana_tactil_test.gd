## La pestaña TÁCTIL de la pantalla de controles y el diseño vertical: está siempre, se abre en
## modo táctil, muestra el celular de ejemplo y las leyendas, no reasigna nada, y la pantalla
## entra en un teléfono vertical sin perder la pestaña ni la espera al girar.
extends GdUnitTestSuite

const ESCENA := "res://src/ui/interrupciones/pantalla_de_controles.tscn"
const M := ModoDeEntrada.Modo
const D := DibujoDeDispositivo.Dispositivo
const DEL_JOYSTICK := AsignacionDeControles.TipoDeEntrada.BOTON_DEL_JOYSTICK
const EN_EL_JOYSTICK := AsignacionDeControles.RANURA_DEL_JOYSTICK
const APAISADO := Vector2i(1920, 1080)
const TELEFONO_VERTICAL := Vector2i(390, 844)
const TELEFONO_APAISADO := Vector2i(844, 390)
const PESTANAS: Array[DibujoDeDispositivo.Dispositivo] = [D.TECLADO, D.MANDO, D.TACTIL]
## El lado mínimo de lo que se toca, en puntos.
const LADO_PARA_UN_DEDO := 44.0
const TOLERANCIA := 1.0

var _avisos: Array[AsignacionDeControles] = []


func before_test() -> void:
	_avisos = []


func after_test() -> void:
	DetectorDeModoDeEntrada.olvidar()


func _preferir(modo: ModoDeEntrada.Modo) -> void:
	var detector: DetectorDeModoDeEntrada = auto_free(DetectorDeModoDeEntrada.new())
	add_child(detector)
	detector.preferir(modo)


func _ventana(tamano: Vector2i) -> SubViewport:
	var ventana: SubViewport = auto_free(SubViewport.new())
	ventana.size = tamano
	add_child(ventana)
	return ventana


func _pantalla(tamano: Vector2i = APAISADO, conectado: bool = false) -> PantallaDeControles:
	var pantalla: PantallaDeControles = load(ESCENA).instantiate()
	_ventana(tamano).add_child(pantalla)
	pantalla.preparar(AsignacionDeControles.new())
	pantalla.poner_joystick_conectado(conectado)
	pantalla.controles_cambiados.connect(func(a: AsignacionDeControles) -> void: _avisos.append(a))
	pantalla.abrir()
	await _asentar()
	return pantalla


func _asentar() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func _girar(pantalla: PantallaDeControles, tamano: Vector2i) -> void:
	(pantalla.get_viewport() as SubViewport).size = tamano
	await _asentar()


func _boton_de_pestana(pantalla: PantallaDeControles, cual: int) -> Button:
	var nombres := {
		D.TECLADO: "_pestana_del_teclado",
		D.MANDO: "_pestana_del_joystick",
		D.TACTIL: "_pestana_tactil",
	}
	return pantalla.get(nombres[cual])


func _tocar_la_pestana(pantalla: PantallaDeControles, cual: int) -> void:
	_boton_de_pestana(pantalla, cual).pressed.emit()
	await _asentar()


func _flecha(pantalla: PantallaDeControles) -> Button:
	return pantalla.get("_flecha")


func _volver(pantalla: PantallaDeControles) -> Button:
	return pantalla.marco().get_node("Volver")


func _boton(indice: int) -> InputEventJoypadButton:
	var evento := InputEventJoypadButton.new()
	evento.button_index = indice as JoyButton
	evento.pressed = true
	return evento


func _tecla(codigo: int) -> InputEventKey:
	var evento := InputEventKey.new()
	evento.physical_keycode = codigo as Key
	evento.pressed = true
	return evento


func _clic() -> InputEventMouseButton:
	var evento := InputEventMouseButton.new()
	evento.button_index = MOUSE_BUTTON_LEFT
	evento.pressed = true
	return evento


func _se_ve_el_ejemplo(pantalla: PantallaDeControles) -> bool:
	var celular := pantalla.pagina_tactil.celular.is_visible_in_tree()
	return celular and pantalla.pagina_tactil.columnas()[0].is_visible_in_tree()


func test_tactil_esta_siempre_disponible() -> void:  # AC-CFG-068
	var pantalla := await _pantalla()
	assert_bool(_boton_de_pestana(pantalla, D.TACTIL).disabled).is_false()
	assert_bool(_se_ve_el_ejemplo(pantalla)).is_false()
	await _tocar_la_pestana(pantalla, D.TACTIL)
	assert_int(pantalla.pestana()).is_equal(D.TACTIL)
	assert_bool(_se_ve_el_ejemplo(pantalla)).is_true()
	for del_joystick: bool in [false, true]:
		for fila: HFlowContainer in pantalla.filas(del_joystick):
			assert_bool(fila.is_visible_in_tree()).is_false()
	_preferir(M.TECLADO_Y_MOUSE)
	pantalla.poner_joystick_conectado(true)
	assert_int(pantalla.pestana()).is_equal(D.TACTIL)
	assert_bool(_se_ve_el_ejemplo(pantalla)).is_true()


func test_la_pestana_elegida_tiene_el_fondo_claro_y_el_texto_oscuro() -> void:  # AC-CFG-068
	var pantalla := await _pantalla(APAISADO, true)
	for elegida: int in PESTANAS:
		await _tocar_la_pestana(pantalla, elegida)
		for cual: int in PESTANAS:
			var pestana := _boton_de_pestana(pantalla, cual)
			var texto := pestana.find_children("*", "Label", true, false)[0] as Label
			assert_bool(pestana.button_pressed).is_equal(cual == elegida)
			var fondo := pestana.get_theme_stylebox("pressed") as StyleBoxFlat
			assert_float(fondo.bg_color.get_luminance()).is_greater(0.5)
			var letra := texto.get_theme_color("font_color").get_luminance()
			assert_bool(letra < 0.5).is_equal(cual == elegida)


func test_joystick_elegida_sin_joystick_sigue_apagada() -> void:  # AC-CFG-068
	var pantalla := await _pantalla()
	await _tocar_la_pestana(pantalla, D.TACTIL)
	_flecha(pantalla).pressed.emit()
	var del_joystick := _boton_de_pestana(pantalla, D.MANDO)
	assert_bool(del_joystick.button_pressed).is_true()
	assert_float(del_joystick.modulate.a).is_less(1.0)


func test_en_modo_tactil_se_abre_en_tactil() -> void:  # AC-CFG-032
	var pantalla := await _pantalla(APAISADO, true)
	assert_int(pantalla.pestana()).is_equal(D.TECLADO)
	pantalla.cerrar()
	_preferir(M.TACTIL)
	pantalla.abrir()
	assert_int(pantalla.pestana()).is_equal(D.TACTIL)
	pantalla.cerrar()
	pantalla.abrir(true)
	assert_int(pantalla.pestana()).is_equal(D.MANDO)
	pantalla.cerrar()
	pantalla.poner_joystick_conectado(false)
	pantalla.abrir(true)
	assert_int(pantalla.pestana()).is_equal(D.TACTIL)
	pantalla.cerrar()
	_preferir(M.TECLADO_Y_MOUSE)
	pantalla.abrir()
	assert_int(pantalla.pestana()).is_equal(D.TECLADO)


func test_hay_dos_leyendas_con_un_icono_y_un_texto_en_cada_renglon() -> void:  # AC-CFG-070
	var pantalla := await _pantalla()
	await _tocar_la_pestana(pantalla, D.TACTIL)
	var columnas := pantalla.pagina_tactil.columnas()
	assert_int(columnas.size()).is_equal(2)
	assert_int(columnas[0].get_child_count()).is_equal(5)
	assert_int(columnas[1].get_child_count()).is_equal(4)
	for columna: VBoxContainer in columnas:
		for renglon: Node in columna.get_children():
			var icono := renglon.get_child(0) as Control
			assert_int(icono.get_child_count()).is_greater(0)
			assert_str((renglon.get_child(1) as Label).text).is_not_empty()
	var celular := pantalla.pagina_tactil.celular.get_global_rect()
	var primera := columnas[0].get_global_rect()
	var segunda := columnas[1].get_global_rect()
	assert_float(primera.end.x).is_less(segunda.position.x)
	assert_float(primera.position.y).is_greater_equal(celular.end.y)
	assert_float(segunda.position.y).is_greater_equal(celular.end.y)
	var nota := pantalla.pagina_tactil.nota()
	assert_bool(nota.is_visible_in_tree()).is_true()
	assert_str(nota.text).is_equal(PaginaTactil.TEXTO_DE_LA_NOTA)
	var caja := nota.get_global_rect()
	assert_float(caja.position.y).is_greater_equal(celular.end.y)
	assert_bool(caja.intersects(primera)).is_false()
	assert_bool(caja.intersects(segunda)).is_false()
	var lista := (pantalla.marco().get_node("Desplazador") as Control).get_global_rect()
	assert_bool(lista.encloses(caja)).is_true()


func test_tactil_no_reasigna_ni_espera_nada() -> void:  # AC-CFG-071
	var pantalla := await _pantalla(APAISADO, true)
	pantalla.elegir(AsignacionDeControles.EXAMINAR, AsignacionDeControles.RANURA_PRINCIPAL)
	await _tocar_la_pestana(pantalla, D.TACTIL)
	assert_bool(pantalla.capturando()).is_false()
	var pagina: Control = pantalla.pagina_tactil
	assert_array(pagina.find_children("*", "Button", true, false)).is_empty()
	for nodo: Node in pagina.find_children("*", "Control", true, false):
		assert_bool(nodo.has_meta(&"fijo")).is_false()
	for nodo: Node in pantalla.pagina_tactil.celular.find_children("*", "Control", true, false):
		assert_int((nodo as Control).mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	for evento: InputEvent in [_tecla(KEY_F), _clic(), _tecla(KEY_DELETE), _boton(JOY_BUTTON_A)]:
		assert_bool(pantalla.atender(evento)).is_false()
	assert_bool(pantalla.capturando()).is_false()
	assert_array(_avisos).is_empty()
	_flecha(pantalla).pressed.emit()
	assert_int(pantalla.pestana()).is_equal(D.MANDO)
	assert_bool(_flecha(pantalla).is_visible_in_tree()).is_false()


func test_en_vertical_las_pestanas_van_en_una_fila_y_alcanzan_para_un_dedo() -> void:  # AC-CFG-072
	var pantalla := await _pantalla(TELEFONO_VERTICAL, true)
	await _tocar_la_pestana(pantalla, D.TACTIL)
	var encuadre := Rect2(Vector2.ZERO, TELEFONO_VERTICAL)
	var primera := _boton_de_pestana(pantalla, D.TECLADO).get_global_rect()
	var tocables: Array[Button] = [_volver(pantalla)]
	assert_bool(_flecha(pantalla).is_visible_in_tree()).is_false()
	for cual: int in PESTANAS:
		var pestana := _boton_de_pestana(pantalla, cual)
		assert_float(pestana.get_global_rect().position.y).is_equal_approx(
			primera.position.y, TOLERANCIA
		)
		tocables.append(pestana)
	for boton: Button in tocables:
		var caja := boton.get_global_rect()
		assert_float(caja.size.x).is_greater_equal(LADO_PARA_UN_DEDO)
		assert_float(caja.size.y).is_greater_equal(LADO_PARA_UN_DEDO)
		assert_bool(encuadre.grow(TOLERANCIA).encloses(caja)).is_true()


func test_en_vertical_el_contenido_de_cada_pestana_entra_en_el_ancho() -> void:  # AC-CFG-072
	var pantalla := await _pantalla(TELEFONO_VERTICAL, true)
	for cual: int in PESTANAS:
		await _tocar_la_pestana(pantalla, cual)
		for nodo: Node in pantalla.marco().find_children("*", "Label", true, false):
			var texto := nodo as Label
			if not texto.is_visible_in_tree() or texto.text.is_empty():
				continue
			var caja := texto.get_global_rect()
			assert_float(caja.position.x).is_greater_equal(-TOLERANCIA)
			assert_float(caja.end.x).is_less_equal(TELEFONO_VERTICAL.x + TOLERANCIA)
	await _tocar_la_pestana(pantalla, D.TACTIL)
	var celular := pantalla.pagina_tactil.celular.get_global_rect()
	assert_float(celular.position.x).is_greater_equal(-TOLERANCIA)
	assert_float(celular.end.x).is_less_equal(TELEFONO_VERTICAL.x + TOLERANCIA)
	var columnas := pantalla.pagina_tactil.columnas()
	assert_float(columnas[0].get_global_rect().position.y).is_greater_equal(celular.end.y)
	assert_float(columnas[1].get_global_rect().position.y).is_greater_equal(
		columnas[0].get_global_rect().end.y
	)


func test_l1_y_r1_se_ven_en_apaisado_y_no_en_vertical() -> void:  # AC-CFG-072
	var pantalla := await _pantalla(APAISADO, true)
	var pildoras: Array[GlifoDeEntrada] = pantalla.get("_pildoras_de_las_pestanas")
	assert_array(pildoras).is_not_empty()
	for pildora: GlifoDeEntrada in pildoras:
		assert_bool(pildora.is_visible_in_tree()).is_true()
	await _girar(pantalla, TELEFONO_VERTICAL)
	for pildora: GlifoDeEntrada in pildoras:
		assert_bool(pildora.is_visible_in_tree()).is_false()
	assert_bool(pantalla.atender(_boton(JOY_BUTTON_RIGHT_SHOULDER))).is_true()
	assert_int(pantalla.pestana()).is_equal(D.MANDO)


func test_girar_conserva_la_pestana_y_vuelve_al_mismo_diseno() -> void:  # AC-CFG-072
	var pantalla := await _pantalla(TELEFONO_VERTICAL)
	await _tocar_la_pestana(pantalla, D.TACTIL)
	var vertical := pantalla.pagina_tactil.celular.get_global_rect()
	var ancho_vertical := pantalla.marco().size.x
	await _girar(pantalla, TELEFONO_APAISADO)
	assert_int(pantalla.pestana()).is_equal(D.TACTIL)
	assert_vector(pantalla.marco().size).is_equal(LienzoDeManada.TAMANO_DEL_DISENO)
	var columnas := pantalla.pagina_tactil.columnas()
	assert_float(columnas[0].get_global_rect().end.x).is_less(
		columnas[1].get_global_rect().position.x
	)
	await _girar(pantalla, TELEFONO_VERTICAL)
	assert_int(pantalla.pestana()).is_equal(D.TACTIL)
	assert_float(pantalla.marco().size.x).is_equal(ancho_vertical)
	(
		assert_bool(pantalla.pagina_tactil.celular.get_global_rect().is_equal_approx(vertical))
		. is_true()
	)


func test_girar_esperando_un_boton_no_deja_la_espera_a_medias() -> void:  # AC-CFG-073
	var pantalla := await _pantalla(TELEFONO_VERTICAL, true)
	await _tocar_la_pestana(pantalla, D.MANDO)
	var examinar := AsignacionDeControles.EXAMINAR
	pantalla.elegir(examinar, EN_EL_JOYSTICK)
	await _girar(pantalla, TELEFONO_APAISADO)
	assert_bool(pantalla.capturando()).is_true()
	assert_str((pantalla.get("_mensaje") as Label).text).is_equal(
		PantallaDeControles.TEXTO_DE_ESPERA_DEL_JOYSTICK
	)
	assert_bool(pantalla.atender(_boton(JOY_BUTTON_BACK))).is_true()
	assert_int(_avisos.size()).is_equal(1)
	var entrada := _avisos[0].entrada(examinar, EN_EL_JOYSTICK)
	assert_vector(Vector2i(entrada["tipo"], entrada["codigo"])).is_equal(
		Vector2i(DEL_JOYSTICK, JOY_BUTTON_BACK)
	)


func test_con_la_letra_mas_grande_cada_pestana_contiene_lo_suyo() -> void:  # AC-CFG-031
	var pantalla := await _pantalla(APAISADO, true)
	var ajuste: AjusteDePreferencias = auto_free(AjusteDePreferencias.new())
	add_child(ajuste)
	var grandes := Preferencias.new()
	grandes.poner(Preferencias.Campo.TEXTOS, Preferencias.maximo(Preferencias.Campo.TEXTOS))
	ajuste.aplicar(grandes)
	await _asentar()
	for tamano: Vector2i in [APAISADO, TELEFONO_VERTICAL]:
		await _girar(pantalla, tamano)
		for cual: int in PESTANAS:
			var pestana := _boton_de_pestana(pantalla, cual)
			var contenido := pestana.get_child(0) as Control
			var caja := pestana.get_global_rect().grow(TOLERANCIA)
			for parte: Node in contenido.get_children():
				assert_bool(caja.encloses((parte as Control).get_global_rect())).is_true()
	ajuste.aplicar(Preferencias.new())
