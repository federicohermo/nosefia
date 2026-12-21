## Flujo observable del aviso «CARGANDO LA NUEVA ENTRADA» desde Configuraciones y en cambios solos.
extends GdUnitTestSuite

const CONFIGURACIONES := "res://src/ui/interrupciones/pantalla_de_configuraciones.tscn"
const PANEL_DE_LA_VENTANILLA := "res://src/ui/diegetica/panel_de_la_ventanilla.tscn"
const M := ModoDeEntrada.Modo

var _tamano_anterior := Vector2i.ZERO


func before_test() -> void:
	_tamano_anterior = get_window().size
	DetectorDeModoDeEntrada.olvidar()


func after_test() -> void:
	DetectorDeModoDeEntrada.olvidar()
	LienzoDelTelefono.restaurar_el_borde()
	get_window().size = _tamano_anterior


func _armar(tamano: Vector2i = Vector2i(1280, 720)) -> Array:
	get_window().size = tamano
	var detector: DetectorDeModoDeEntrada = auto_free(DetectorDeModoDeEntrada.new())
	add_child(detector)
	detector.aplicar_la_prueba(PartidaDePrueba.desde_busqueda("?debug_entrada=1"))
	var pantalla: PantallaDeConfiguraciones = auto_free(load(CONFIGURACIONES).instantiate())
	add_child(pantalla)
	var cambios_pref: Array[ModoDeEntrada.Modo] = []
	pantalla.preferencias_cambiadas.connect(
		func(pref: Preferencias) -> void:
			cambios_pref.append(pref.modo_de_entrada())
			detector.preferir(pref.modo_de_entrada())
	)
	pantalla.preparar(Preferencias.new())
	pantalla.abrir()
	await await_idle_frame()
	return [pantalla, detector, cambios_pref]


func _boton_de_entrada(pantalla: PantallaDeConfiguraciones, texto: String) -> Button:
	var fila := pantalla.filas().back() as Container
	for hijo: Node in fila.get_children():
		if hijo is Button and (hijo as Button).text == texto:
			return hijo as Button
	return null


func _esperar_cierre(aviso: AvisoDeCargaDeEntrada, max_cuadros: int = 10) -> void:
	var cuadros := 0
	while aviso.visible and cuadros < max_cuadros:
		await await_idle_frame()
		cuadros += 1


# AC-CFG-084
func test_cambiar_entrada_muestra_el_aviso_antes_del_reacomodo_y_lo_oculta() -> void:
	var armado := await _armar()
	var pantalla: PantallaDeConfiguraciones = armado[0]
	var aviso := pantalla.aviso_de_carga()
	var reacomodos: Array[int] = [0]
	get_viewport().size_changed.connect(func() -> void: reacomodos[0] += 1)
	assert_bool(aviso.visible).is_false()

	var siguiente := _boton_de_entrada(pantalla, PantallaDeConfiguraciones.TEXTO_SIGUIENTE)
	siguiente.pressed.emit()
	assert_bool(aviso.visible).is_true()
	assert_str(aviso.texto()).is_equal(AvisoDeCargaDeEntrada.TEXTO)
	assert_int(reacomodos[0]).is_equal(0)

	await await_idle_frame()
	assert_bool(aviso.visible).is_true()
	assert_int(reacomodos[0]).is_equal(0)

	await _esperar_cierre(aviso)
	assert_bool(aviso.visible).is_false()
	assert_int(reacomodos[0]).is_equal(1)
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()


# AC-CFG-086
func test_apretar_la_flecha_varias_veces_mientras_carga_no_entra_otro_cambio() -> void:
	var armado := await _armar()
	var pantalla: PantallaDeConfiguraciones = armado[0]
	var cambios_pref: Array[ModoDeEntrada.Modo] = armado[2]
	var aviso := pantalla.aviso_de_carga()
	var siguiente := _boton_de_entrada(pantalla, PantallaDeConfiguraciones.TEXTO_SIGUIENTE)

	siguiente.pressed.emit()
	assert_bool(aviso.visible).is_true()
	siguiente.pressed.emit()
	siguiente.pressed.emit()
	assert_array(cambios_pref).is_equal([M.TACTIL])

	await _esperar_cierre(aviso)
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()


# AC-CFG-086
func test_pasar_de_automatico_a_teclado_sin_cambio_tactil_no_muestra_el_aviso() -> void:
	var armado := await _armar()
	var pantalla: PantallaDeConfiguraciones = armado[0]
	var aviso := pantalla.aviso_de_carga()
	var reacomodos: Array[int] = [0]
	get_viewport().size_changed.connect(func() -> void: reacomodos[0] += 1)

	var anterior := _boton_de_entrada(pantalla, PantallaDeConfiguraciones.TEXTO_ANTERIOR)
	anterior.pressed.emit()
	await await_idle_frame()
	await await_idle_frame()
	assert_bool(aviso.visible).is_false()
	assert_int(reacomodos[0]).is_equal(0)
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_false()


func test_el_cambio_automatico_muestra_el_aviso_y_lo_oculta() -> void:  # AC-CFG-084
	var armado := await _armar()
	var pantalla: PantallaDeConfiguraciones = armado[0]
	var detector: DetectorDeModoDeEntrada = armado[1]
	var aviso := pantalla.aviso_de_carga()
	var reacomodos: Array[int] = [0]
	get_viewport().size_changed.connect(func() -> void: reacomodos[0] += 1)

	var toque := InputEventScreenTouch.new()
	toque.pressed = true
	detector.atender(toque)
	assert_bool(aviso.visible).is_true()
	assert_int(reacomodos[0]).is_equal(0)
	toque.pressed = false
	detector.atender(toque)
	await _esperar_cierre(aviso)
	assert_bool(aviso.visible).is_false()
	assert_int(reacomodos[0]).is_equal(1)

	reacomodos[0] = 0
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_W
	tecla.pressed = true
	detector.atender(tecla)
	assert_bool(aviso.visible).is_true()
	assert_int(reacomodos[0]).is_equal(0)
	await _esperar_cierre(aviso)
	assert_bool(aviso.visible).is_false()
	assert_int(reacomodos[0]).is_equal(1)
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_false()


func test_en_vertical_el_aviso_se_muestra_igual() -> void:  # AC-CFG-084
	var armado := await _armar(Vector2i(390, 844))
	var pantalla: PantallaDeConfiguraciones = armado[0]
	var aviso := pantalla.aviso_de_carga()
	var siguiente := _boton_de_entrada(pantalla, PantallaDeConfiguraciones.TEXTO_SIGUIENTE)
	siguiente.pressed.emit()
	assert_bool(aviso.visible).is_true()
	await _esperar_cierre(aviso)
	assert_bool(aviso.visible).is_false()
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()


# AC-PLY-303 AC-CFG-084
func test_el_primer_toque_sobre_un_boton_con_el_aviso_no_se_pierde() -> void:
	var armado := await _armar()
	var pantalla: PantallaDeConfiguraciones = armado[0]
	var aviso := pantalla.aviso_de_carga()
	var capa: CanvasLayer = auto_free(CanvasLayer.new())
	capa.layer = AvisoDeCargaDeEntrada.CAPA - 1
	add_child(capa)
	var boton := Button.new()
	boton.size = Vector2(200, 100)
	capa.add_child(boton)
	var apretadas: Array[int] = [0]
	boton.pressed.connect(func() -> void: apretadas[0] += 1)
	await await_idle_frame()

	var down := InputEventScreenTouch.new()
	down.position = Vector2(40, 40)
	down.pressed = true
	Input.parse_input_event(down)
	Input.flush_buffered_events()
	assert_bool(aviso.visible).is_true()
	await await_idle_frame()
	assert_bool(aviso.visible).is_true()

	var up := InputEventScreenTouch.new()
	up.position = Vector2(40, 40)
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	assert_int(apretadas[0]).is_equal(1)

	await _esperar_cierre(aviso)
	assert_bool(aviso.visible).is_false()
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()


# AC-CFG-084 AC-CFG-087
func test_con_dialogo_en_apaisado_espera_sin_reacomodar_ni_cambiar_el_borde() -> void:
	var armado := await _armar(Vector2i(844, 390))
	var pantalla: PantallaDeConfiguraciones = armado[0]
	var detector: DetectorDeModoDeEntrada = armado[1]
	var aviso := pantalla.aviso_de_carga()
	var panel: PanelDeLaVentanilla = auto_free(load(PANEL_DE_LA_VENTANILLA).instantiate())
	add_child(panel)
	panel.preparar(true)
	(panel.get("_burbuja") as Control).visible = true
	panel.visible = true
	await await_idle_frame()
	assert_bool(panel.get("_tactil") as bool).is_false()
	var borde_antes: int = LienzoDelTelefono._borde_puesto

	var toque := InputEventScreenTouch.new()
	toque.pressed = true
	detector.atender(toque)
	assert_bool(aviso.visible).is_true()
	for _cuadro: int in range(3):
		await await_idle_frame()
		assert_bool(aviso.visible).is_true()
		assert_bool(panel.get("_tactil") as bool).is_false()
		assert_int(LienzoDelTelefono._borde_puesto).is_equal(borde_antes)

	toque.pressed = false
	detector.atender(toque)
	await _esperar_cierre(aviso)
	assert_bool(aviso.visible).is_false()
	assert_bool(panel.get("_tactil") as bool).is_true()
	assert_int(LienzoDelTelefono._borde_puesto).is_not_equal(borde_antes)


func _boton_en_fila(
	pantalla: PantallaDeConfiguraciones, nombre_de_fila: String, texto_del_boton: String
) -> Button:
	for fila: Container in pantalla.filas():
		var etiqueta := fila.get_child(0) as Label
		if etiqueta != null and etiqueta.text == nombre_de_fila:
			for hijo: Node in fila.get_children():
				if hijo is Button and (hijo as Button).text == texto_del_boton:
					return hijo as Button
	return null


func _es_foco_habilitado_en(control: Control, marco: Control) -> bool:
	if control == null or not control.is_visible_in_tree():
		return false
	if not marco.is_ancestor_of(control):
		return false
	return not (control is BaseButton and (control as BaseButton).disabled)


# AC-PLY-303 AC-CFG-084 AC-CFG-085
func test_el_primer_toque_sobre_mas_de_efectos_cambia_el_valor_una_vez() -> void:
	var armado := await _armar(Vector2i(844, 390))
	var pantalla: PantallaDeConfiguraciones = armado[0]
	var aviso := pantalla.aviso_de_carga()
	var desplazador := pantalla.get("_desplazador") as ScrollContainer
	var volver := pantalla.get("_volver") as Button
	var inicial := Preferencias.new()
	var campo := Preferencias.Campo.EFECTOS
	var paso := Preferencias.paso(campo)
	var valor_inicial := Preferencias.maximo(campo) - 2.0 * paso
	inicial.poner(campo, valor_inicial)
	pantalla.preparar(inicial)
	var valores: Array[float] = []
	pantalla.preferencias_cambiadas.connect(
		func(pref: Preferencias) -> void: valores.append(pref.valor(campo))
	)
	await await_idle_frame()
	await await_idle_frame()

	var mas := _boton_en_fila(
		pantalla, PantallaDeConfiguraciones.TEXTOS[campo], PantallaDeConfiguraciones.TEXTO_DE_MAS
	)
	assert_object(mas).is_not_null()
	var punto := (
		(mas.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, mas.size)).get_center()
	)

	var down := InputEventScreenTouch.new()
	down.position = punto
	down.pressed = true
	Input.parse_input_event(down)
	Input.flush_buffered_events()
	assert_bool(aviso.visible).is_true()
	await await_idle_frame()
	assert_bool(aviso.visible).is_true()
	assert_bool(desplazador.visible).is_true()
	assert_bool(volver.disabled).is_false()

	var up := InputEventScreenTouch.new()
	up.position = punto
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	await await_idle_frame()
	assert_bool(desplazador.visible).is_false()
	assert_bool(volver.disabled).is_true()

	await _esperar_cierre(aviso)
	assert_bool(aviso.visible).is_false()
	assert_bool(desplazador.visible).is_true()
	assert_bool(volver.disabled).is_false()
	assert_int(valores.size()).is_equal(1)
	assert_float(valores[0]).is_equal_approx(valor_inicial + paso, 0.001)
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()


# AC-CFG-027 AC-CFG-028 AC-CFG-085
func test_al_terminar_la_carga_recupera_el_foco_y_la_navegacion() -> void:
	var armado := await _armar()
	var pantalla: PantallaDeConfiguraciones = armado[0]
	var aviso := pantalla.aviso_de_carga()
	var marco := pantalla.marco()
	var siguiente := _boton_de_entrada(pantalla, PantallaDeConfiguraciones.TEXTO_SIGUIENTE)
	siguiente.grab_focus()
	await await_idle_frame()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(siguiente)

	var aceptar_down := InputEventAction.new()
	aceptar_down.action = &"ui_accept"
	aceptar_down.pressed = true
	Input.parse_input_event(aceptar_down)
	var aceptar_up := InputEventAction.new()
	aceptar_up.action = &"ui_accept"
	aceptar_up.pressed = false
	Input.parse_input_event(aceptar_up)
	Input.flush_buffered_events()
	await await_idle_frame()
	assert_bool(aviso.visible).is_true()

	await _esperar_cierre(aviso)
	var foco_recuperado := get_viewport().gui_get_focus_owner()
	assert_bool(_es_foco_habilitado_en(foco_recuperado, marco)).is_true()

	var subir_down := InputEventAction.new()
	subir_down.action = &"ui_up"
	subir_down.pressed = true
	Input.parse_input_event(subir_down)
	var subir_up := InputEventAction.new()
	subir_up.action = &"ui_up"
	subir_up.pressed = false
	Input.parse_input_event(subir_up)
	Input.flush_buffered_events()
	await await_idle_frame()
	var foco_navegado := get_viewport().gui_get_focus_owner()
	assert_object(foco_navegado).is_not_null()
	assert_bool(foco_navegado.is_visible_in_tree()).is_true()
	assert_bool(marco.is_ancestor_of(foco_navegado)).is_true()
	assert_object(foco_navegado).is_not_same(foco_recuperado)


# AC-CFG-084 AC-CFG-085
func test_en_configuraciones_el_aviso_deja_el_marco_y_oculta_el_centro() -> void:
	var armado := await _armar()
	var pantalla: PantallaDeConfiguraciones = armado[0]
	var aviso := pantalla.aviso_de_carga()
	var marco := pantalla.marco()
	var cabecera := marco.get_node("Cabecera") as Control
	var titulo := marco.get_node("Titulo") as Control
	var pie := marco.get_node("Pie") as Control
	var desplazador := pantalla.get("_desplazador") as ScrollContainer
	var volver := pantalla.get("_volver") as Button
	var fondo_aviso := aviso.get("_fondo") as ColorRect

	var siguiente := _boton_de_entrada(pantalla, PantallaDeConfiguraciones.TEXTO_SIGUIENTE)
	siguiente.pressed.emit()
	assert_bool(aviso.visible).is_true()
	assert_str(aviso.texto()).contains(AvisoDeCargaDeEntrada.TEXTO)

	await await_idle_frame()
	assert_bool(desplazador.visible).is_false()
	assert_bool(marco.is_visible_in_tree()).is_true()
	assert_bool(cabecera.is_visible_in_tree()).is_true()
	assert_bool(titulo.is_visible_in_tree()).is_true()
	assert_bool(pie.is_visible_in_tree()).is_true()
	assert_bool(volver.disabled).is_true()
	assert_int(fondo_aviso.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)

	await _esperar_cierre(aviso)
	assert_bool(aviso.visible).is_false()
	assert_bool(desplazador.visible).is_true()
	assert_bool(volver.disabled).is_false()


# AC-CFG-084 AC-CFG-085
func test_en_vertical_desde_configuraciones_no_colapsa_el_marco() -> void:
	var armado := await _armar(Vector2i(390, 844))
	var pantalla: PantallaDeConfiguraciones = armado[0]
	var aviso := pantalla.aviso_de_carga()
	var marco := pantalla.marco()
	var cabecera := marco.get_node("Cabecera") as Control
	var pie := marco.get_node("Pie") as Control
	var velo := marco.get_node("Velo") as Control
	var desplazador := pantalla.get("_desplazador") as ScrollContainer
	var volver := pantalla.get("_volver") as Button

	var siguiente := _boton_de_entrada(pantalla, PantallaDeConfiguraciones.TEXTO_SIGUIENTE)
	siguiente.pressed.emit()
	assert_bool(aviso.visible).is_true()

	await await_idle_frame()
	assert_bool(desplazador.visible).is_false()
	assert_bool(velo.is_visible_in_tree()).is_true()
	assert_bool(cabecera.is_visible_in_tree()).is_true()
	assert_bool(pie.is_visible_in_tree()).is_true()
	assert_bool(volver.disabled).is_true()

	await _esperar_cierre(aviso)
	assert_bool(aviso.visible).is_false()
	assert_bool(desplazador.visible).is_true()
	assert_bool(volver.disabled).is_false()
	assert_bool(marco.is_visible_in_tree()).is_true()
	assert_bool(cabecera.is_visible_in_tree()).is_true()
	assert_bool(pie.is_visible_in_tree()).is_true()


# AC-CFG-084 AC-CFG-085
func test_cerrar_configuraciones_durante_la_carga_restaura_y_oscurece_el_aviso() -> void:
	var armado := await _armar()
	var pantalla: PantallaDeConfiguraciones = armado[0]
	var aviso := pantalla.aviso_de_carga()
	var desplazador := pantalla.get("_desplazador") as ScrollContainer
	var volver := pantalla.get("_volver") as Button
	var fondo_aviso := aviso.get("_fondo") as ColorRect

	var siguiente := _boton_de_entrada(pantalla, PantallaDeConfiguraciones.TEXTO_SIGUIENTE)
	siguiente.pressed.emit()
	await await_idle_frame()
	assert_bool(aviso.visible).is_true()
	assert_bool(desplazador.visible).is_false()
	assert_bool(volver.disabled).is_true()

	pantalla.cerrar()
	assert_bool(desplazador.visible).is_true()
	assert_bool(volver.disabled).is_false()
	assert_bool(aviso.visible).is_true()
	assert_bool(fondo_aviso.color == AvisoDeCargaDeEntrada.COLOR_DEL_FONDO).is_true()

	await _esperar_cierre(aviso)
	assert_bool(aviso.visible).is_false()


# AC-CFG-084 AC-CFG-085
func test_abrir_configuraciones_durante_la_carga_mantiene_el_bloqueo_hasta_terminar() -> void:
	var armado := await _armar()
	var pantalla: PantallaDeConfiguraciones = armado[0]
	var detector: DetectorDeModoDeEntrada = armado[1]
	var aviso := pantalla.aviso_de_carga()
	var marco := pantalla.marco()
	var desplazador := pantalla.get("_desplazador") as ScrollContainer
	var volver := pantalla.get("_volver") as Button

	pantalla.cerrar()
	detector.preferir(M.TACTIL)
	assert_bool(aviso.visible).is_true()

	pantalla.abrir()
	assert_bool(desplazador.visible).is_false()
	assert_bool(volver.disabled).is_true()

	await _esperar_cierre(aviso)
	assert_bool(aviso.visible).is_false()
	assert_bool(desplazador.visible).is_true()
	assert_bool(volver.disabled).is_false()
	assert_bool(_es_foco_habilitado_en(get_viewport().gui_get_focus_owner(), marco)).is_true()


# AC-CFG-084 AC-CFG-085
func test_abrir_configuraciones_durante_la_carga_con_dedo_apoyado_bloquea_de_inmediato() -> void:
	var armado := await _armar()
	var pantalla: PantallaDeConfiguraciones = armado[0]
	var detector: DetectorDeModoDeEntrada = armado[1]
	var aviso := pantalla.aviso_de_carga()
	var marco := pantalla.marco()
	var desplazador := pantalla.get("_desplazador") as ScrollContainer
	var volver := pantalla.get("_volver") as Button
	var cerradas: Array[int] = [0]
	pantalla.cerrada.connect(func() -> void: cerradas[0] += 1)

	pantalla.cerrar()
	cerradas[0] = 0
	var dedo_uno := InputEventScreenTouch.new()
	dedo_uno.index = 0
	dedo_uno.pressed = true
	detector.atender(dedo_uno)
	var dedo_dos := InputEventScreenTouch.new()
	dedo_dos.index = 1
	dedo_dos.pressed = true
	detector.atender(dedo_dos)
	dedo_uno.pressed = false
	detector.atender(dedo_uno)
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_true()
	assert_bool(DetectorDeModoDeEntrada.hay_entrada_apoyada()).is_true()
	assert_bool(aviso.visible).is_true()

	pantalla.abrir()
	assert_bool(aviso.visible).is_true()
	assert_bool(desplazador.visible).is_false()
	assert_bool(volver.disabled).is_true()

	await await_idle_frame()
	assert_bool(desplazador.visible).is_false()
	assert_bool(volver.disabled).is_true()

	var centro_volver := (
		(volver.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, volver.size)).get_center()
	)
	var clic_down := InputEventMouseButton.new()
	clic_down.button_index = MOUSE_BUTTON_LEFT
	clic_down.position = centro_volver
	clic_down.pressed = true
	Input.parse_input_event(clic_down)
	var clic_up := InputEventMouseButton.new()
	clic_up.button_index = MOUSE_BUTTON_LEFT
	clic_up.position = centro_volver
	clic_up.pressed = false
	Input.parse_input_event(clic_up)
	Input.flush_buffered_events()
	await await_idle_frame()
	assert_int(cerradas[0]).is_equal(0)
	assert_bool(pantalla.visible).is_true()
	assert_bool(desplazador.visible).is_false()
	assert_bool(volver.disabled).is_true()

	dedo_dos.pressed = false
	detector.atender(dedo_dos)
	await _esperar_cierre(aviso)
	assert_bool(aviso.visible).is_false()
	assert_bool(desplazador.visible).is_true()
	assert_bool(volver.disabled).is_false()
	assert_bool(_es_foco_habilitado_en(get_viewport().gui_get_focus_owner(), marco)).is_true()


# AC-CFG-084
func test_fuera_de_configuraciones_el_aviso_tiene_fondo_opaco() -> void:
	var armado := await _armar()
	var pantalla: PantallaDeConfiguraciones = armado[0]
	var detector: DetectorDeModoDeEntrada = armado[1]
	var aviso := pantalla.aviso_de_carga()
	var desplazador := pantalla.get("_desplazador") as ScrollContainer
	var fondo_aviso := aviso.get("_fondo") as ColorRect

	pantalla.cerrar()
	var toque := InputEventScreenTouch.new()
	toque.pressed = true
	detector.atender(toque)
	assert_bool(aviso.visible).is_true()
	assert_bool(fondo_aviso.color == AvisoDeCargaDeEntrada.COLOR_DEL_FONDO).is_true()
	assert_bool(desplazador.visible).is_true()
	toque.pressed = false
	detector.atender(toque)
	await _esperar_cierre(aviso)
	assert_bool(aviso.visible).is_false()

	pantalla.abrir()
	await await_idle_frame()
	pantalla.call("_abrir_los_controles")
	await await_idle_frame()
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_W
	tecla.pressed = true
	detector.atender(tecla)
	assert_bool(aviso.visible).is_true()
	assert_bool(fondo_aviso.color == AvisoDeCargaDeEntrada.COLOR_DEL_FONDO).is_true()
	assert_bool(desplazador.visible).is_true()
	await _esperar_cierre(aviso)
	assert_bool(aviso.visible).is_false()
