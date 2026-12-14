extends GdUnitTestSuite

const ESCENA := "res://src/ui/pila_de_notificaciones.tscn"
const COMPUTADORA := "res://src/ui/diegetica/pantalla_de_computadora.tscn"
const INTERFAZ := preload("res://src/escenas/puestos/interfaz_del_almacen.tscn")


func after_test() -> void:
	get_tree().paused = false
	DetectorDeModoDeEntrada.olvidar()


func _pila() -> PilaDeNotificaciones:
	var pila: PilaDeNotificaciones = auto_free(load(ESCENA).instantiate())
	add_child(pila)
	return pila


func test_avisos_de_salida_entran_y_dejan_pasar_el_clic() -> void:  # AC-NTF-027
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = Vector2i(1920, 1080)
	add_child(viewport)
	var pila: PilaDeNotificaciones = load(ESCENA).instantiate()
	viewport.add_child(pila)
	pila.set_process(false)
	pila.avisar_pista()
	pila.actualizar_salida(true)
	assert_str(_textos(pila)[0]).is_equal(
		PilaDeNotificaciones.TEXTOS[Notificaciones.Tipo.TAREAS_TERMINADAS]
	)
	await _verificar_carteles_de_salida(viewport, pila, "/notificacion_tareas_completadas.svg", 2)


func _verificar_carteles_de_salida(
	viewport: SubViewport, pila: PilaDeNotificaciones, simbolo_esperado: String, renglones: int
) -> void:
	pila._process(1.0)
	for tamano: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		viewport.size = tamano
		await get_tree().process_frame
		await get_tree().process_frame
		var carteles := pila.get_node("Marco/Pila").get_children()
		var cartel: PanelContainer = carteles[0]
		var fila: HBoxContainer = cartel.get_child(0)
		var simbolo: TextureRect = fila.get_child(0)
		var texto: Label = cartel.find_children("*", "Label", true, false).back()
		assert_int(texto.get_line_count()).is_equal(renglones)
		assert_float(texto.size.x).is_greater_equal(texto.get_minimum_size().x)
		(
			assert_bool(Rect2(Vector2.ZERO, Vector2(tamano)).encloses(cartel.get_global_rect()))
			. is_true()
		)
		assert_float(cartel.size.x).is_equal_approx(
			fila.get_combined_minimum_size().x + pila._estilo.get_minimum_size().x, 1.0
		)
		assert_float(cartel.get_global_rect().end.x).is_equal_approx(
			(carteles[1] as Control).get_global_rect().end.x, 0.1
		)
		assert_float(simbolo.get_global_rect().end.x).is_less(texto.get_global_rect().position.x)
		assert_object(texto.get_theme_font("font")).is_same(pila._marco.get_theme_font("font"))
		assert_str(simbolo.texture.resource_path).ends_with(simbolo_esperado)
		for control: Control in pila.find_children("*", "Control", true, false):
			assert_int(control.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


# AC-NTF-044, AC-NTF-045
func test_tareas_terminadas_sigue_a_la_vista_hasta_deshacer() -> void:
	var pila := _pila()
	pila.set_process(false)
	pila.avisar_pista()
	pila.actualizar_salida(true)
	pila._process(Notificaciones.DURACION * 10.0)
	get_tree().paused = true
	await get_tree().process_frame
	assert_bool(pila.can_process()).is_false()
	assert_array(_textos(pila)).is_equal(
		[PilaDeNotificaciones.TEXTOS[Notificaciones.Tipo.TAREAS_TERMINADAS]]
	)
	get_tree().paused = false
	pila.actualizar_salida(false)
	assert_array(_textos(pila)).is_empty()
	pila.actualizar_salida(true)
	assert_array(_textos(pila)).is_equal(
		[PilaDeNotificaciones.TEXTOS[Notificaciones.Tipo.TAREAS_TERMINADAS]]
	)
	pila.vaciar()
	assert_array(_textos(pila)).is_empty()


func test_la_salida_tiene_el_texto_y_simbolo_de_figma_y_respeta_pausa() -> void:  # AC-NTF-011
	var pila := _pila()
	pila.avisar_salida(Compradores.de_la_jornada(ReglasDeLaPartida.PRIMERA_JORNADA)[0])
	assert_array(_textos(pila)).is_equal(["EL CLIENTE SE CANSÓ DE ESPERAR."])
	var simbolo := pila.find_children("*", "TextureRect", true, false)[0] as TextureRect
	assert_str(simbolo.texture.resource_path).ends_with("/notificacion_salida.svg")
	pila._process(2.9)
	get_tree().paused = true
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(pila.can_process()).is_false()
	assert_array(_textos(pila)).has_size(1)
	get_tree().paused = false
	pila._process(0.1)
	assert_array(_textos(pila)).is_empty()


func test_el_cartel_con_titulo_pone_el_titulo_sobre_el_cuerpo() -> void:  # AC-NTF-043
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = Vector2i(1920, 1080)
	add_child(viewport)
	var pila: PilaDeNotificaciones = load(ESCENA).instantiate()
	viewport.add_child(pila)
	pila.set_process(false)
	pila.avisar_pista()
	pila.actualizar_salida(true)
	pila._process(1.0)
	for tamano: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		viewport.size = tamano
		await get_tree().process_frame
		await get_tree().process_frame
		var carteles := pila.get_node("Marco/Pila").get_children()
		var titulado: PanelContainer = carteles[0]
		var titulo: Label = titulado.find_child("Titulo", true, false)
		var cuerpo: Label = titulado.find_children("*", "Label", true, false).back()
		assert_object(titulo).is_not_null()
		assert_str(titulo.text).is_not_empty()
		assert_str(cuerpo.text).is_equal(
			PilaDeNotificaciones.TEXTOS[Notificaciones.Tipo.TAREAS_TERMINADAS]
		)
		assert_float(titulo.get_global_rect().end.y).is_less_equal(
			cuerpo.get_global_rect().position.y
		)
		assert_int(titulo.get_theme_font_size("font_size")).is_less(
			cuerpo.get_theme_font_size("font_size")
		)
		var letra_de_otro_cartel: Label = (
			(carteles[1] as Control).find_children("*", "Label", true, false)[0]
		)
		var letra_del_tema := pila._marco.get_theme_default_font_size()
		assert_int(letra_de_otro_cartel.get_theme_font_size("font_size")).is_equal(letra_del_tema)
		assert_int(cuerpo.get_theme_font_size("font_size")).is_equal(letra_del_tema)
		(
			assert_str(
				titulado.find_children("*", "TextureRect", true, false)[0].texture.resource_path
			)
			. ends_with("/notificacion_tareas_completadas.svg")
		)
		assert_object((carteles[1] as Control).find_child("Titulo", true, false)).is_null()
		assert_array((carteles[1] as Control).find_children("*", "Label", true, false)).has_size(1)
		assert_float(titulado.get_global_rect().end.x).is_equal_approx(
			(carteles[1] as Control).get_global_rect().end.x, 0.1
		)
		(
			assert_bool(Rect2(Vector2.ZERO, Vector2(tamano)).encloses(titulado.get_global_rect()))
			. is_true()
		)


func test_el_cierre_proximo_lleva_titulo_y_el_reloj_de_arena() -> void:  # AC-NTF-043
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = Vector2i(1920, 1080)
	add_child(viewport)
	var pila: PilaDeNotificaciones = load(ESCENA).instantiate()
	viewport.add_child(pila)
	pila.set_process(false)
	pila.avisar_pista()
	pila.actualizar_tiempo(3600.0)
	pila._process(1.0)
	for tamano: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		viewport.size = tamano
		await get_tree().process_frame
		await get_tree().process_frame
		var carteles := pila.get_node("Marco/Pila").get_children()
		var cierre: PanelContainer = carteles[0]
		var titulo: Label = cierre.find_child("Titulo", true, false)
		var cuerpo: Label = cierre.find_children("*", "Label", true, false).back()
		assert_object(titulo).is_not_null()
		assert_str(titulo.text).is_equal(
			PilaDeNotificaciones.TITULOS[Notificaciones.Tipo.CIERRE_PROXIMO]
		)
		assert_str(cuerpo.text).is_equal(
			PilaDeNotificaciones.TEXTOS[Notificaciones.Tipo.CIERRE_PROXIMO]
		)
		assert_float(titulo.get_global_rect().end.y).is_less_equal(
			cuerpo.get_global_rect().position.y
		)
		assert_int(titulo.get_theme_font_size("font_size")).is_less(
			cuerpo.get_theme_font_size("font_size")
		)
		(
			assert_str(
				cierre.find_children("*", "TextureRect", true, false)[0].texture.resource_path
			)
			. ends_with("/notificacion_cierre.svg")
		)
		assert_object((carteles[1] as Control).find_child("Titulo", true, false)).is_null()
		assert_float(cierre.get_global_rect().end.x).is_equal_approx(
			(carteles[1] as Control).get_global_rect().end.x, 0.1
		)
		(
			assert_bool(Rect2(Vector2.ZERO, Vector2(tamano)).encloses(cierre.get_global_rect()))
			. is_true()
		)


func test_la_salida_con_productos_usa_el_simbolo_de_salida_y_respeta_pausa() -> void:  # AC-NTF-033
	var pila := _pila()
	pila.avisar_salida(Compradores.de_la_jornada(ReglasDeLaPartida.PRIMERA_JORNADA)[0], true)
	assert_array(_textos(pila)).is_equal(
		[PilaDeNotificaciones.TEXTOS[Notificaciones.Tipo.CLIENTE_CANSADO_CON_PRODUCTOS]]
	)
	var simbolo := pila.find_children("*", "TextureRect", true, false)[0] as TextureRect
	assert_str(simbolo.texture.resource_path).ends_with("/notificacion_salida.svg")
	pila._process(2.9)
	get_tree().paused = true
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(pila.can_process()).is_false()
	assert_array(_textos(pila)).has_size(1)
	get_tree().paused = false
	pila._process(0.1)
	assert_array(_textos(pila)).is_empty()


func _textos(pila: PilaDeNotificaciones) -> Array[String]:
	var textos: Array[String] = []
	for label: Label in pila.get_node("Marco/Pila").find_children("*", "Label", true, false):
		if label.name != &"Titulo":
			textos.append(label.text)
	return textos


func test_los_textos_se_pintan_en_el_orden_del_dominio() -> void:  # AC-NTF-009
	var pila := _pila()
	pila.avisar_pista()
	pila.avisar_llegada(Comprador.new("Comprador", Venta.new(), 0))
	pila.avisar_lectura_rechazada(GeneradorDeTickets.Resultado.LLENO)
	assert_array(_textos(pila)).is_equal(
		["NO SE PUDO LEER", "¡HAY UN CLIENTE!", "Nueva pista desbloqueada"]
	)
	var simbolos := pila.find_children("*", "TextureRect", true, false)
	assert_int(simbolos.size()).is_equal(3)
	assert_str((simbolos[0] as TextureRect).texture.resource_path).is_equal(
		"res://assets/ui/manada/notificacion_lectura.svg"
	)
	assert_str((simbolos[1] as TextureRect).texture.resource_path).is_equal(
		"res://assets/ui/manada/notificacion_cliente.svg"
	)
	assert_str((simbolos[2] as TextureRect).texture.resource_path).is_equal(
		"res://assets/ui/manada/notificacion_pista.svg"
	)


func test_los_tres_carteles_entran_en_la_esquina_en_dos_resoluciones() -> void:  # AC-NTF-009
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = Vector2i(1920, 1080)
	add_child(viewport)
	var pila: PilaDeNotificaciones = load(ESCENA).instantiate()
	viewport.add_child(pila)
	pila.set_process(false)
	pila.avisar_pista()
	pila.avisar_llegada(Comprador.new("Comprador", Venta.new(), 0))
	pila.avisar_lectura_rechazada(GeneradorDeTickets.Resultado.LLENO)
	pila._process(1.0)
	for tamano: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		viewport.size = tamano
		await get_tree().process_frame
		await get_tree().process_frame
		var pantalla := Rect2(Vector2.ZERO, Vector2(tamano))
		var carteles := pila.get_node("Marco/Pila").get_children()
		assert_int(carteles.size()).is_equal(3)
		for cartel: Control in carteles:
			var rect := cartel.get_global_rect()
			assert_bool(pantalla.encloses(rect)).is_true()
			assert_bool(rect.get_center().x > pantalla.size.x / 2.0).is_true()
			assert_bool(rect.get_center().y < pantalla.size.y / 2.0).is_true()
			var fila: HBoxContainer = cartel.get_child(0)
			var simbolo: TextureRect = fila.get_child(0)
			var texto: Label = fila.get_child(1)
			(
				assert_bool(simbolo.get_global_rect().end.x <= texto.get_global_rect().position.x)
				. is_true()
			)


func test_vaciar_retira_los_carteles_del_arbol() -> void:  # AC-NTF-006
	var pila := _pila()
	pila.avisar_llegada(Comprador.new("Comprador", Venta.new(), 0))
	pila.avisar_lectura_rechazada(GeneradorDeTickets.Resultado.LLENO)
	assert_int(_textos(pila).size()).is_equal(2)
	pila.vaciar()
	assert_array(pila.find_children("*", "Label", true, false)).is_empty()


func test_pausar_suspende_el_procesamiento_sin_borrar_el_aviso() -> void:  # AC-NTF-008
	var pila := _pila()
	pila.avisar_llegada(Comprador.new("Comprador", Venta.new(), 0))
	pila._process(2.0)
	get_tree().paused = true
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(pila.can_process()).is_false()
	assert_array(_textos(pila)).is_equal(["¡HAY UN CLIENTE!"])
	get_tree().paused = false
	pila.set_process(false)
	pila._process(0.9)
	assert_int(_textos(pila).size()).is_equal(1)
	pila._process(0.1)
	assert_array(_textos(pila)).is_empty()


func test_ningun_control_de_la_pila_intercepta_el_mouse() -> void:  # AC-NTF-010
	var pila := _pila()
	pila.avisar_llegada(Comprador.new("Comprador", Venta.new(), 0))
	pila.avisar_lectura_rechazada(GeneradorDeTickets.Resultado.LLENO)
	var controles := pila.find_children("*", "Control", true, false)
	assert_int(controles.size()).is_greater(2)
	for control: Control in controles:
		assert_int(control.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


func test_el_clic_sobre_el_aviso_llega_a_la_computadora() -> void:  # AC-NTF-010, AC-NTF-027
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = Vector2i(1920, 1080)
	add_child(viewport)
	var pantalla: PantallaDeComputadora = load(COMPUTADORA).instantiate()
	viewport.add_child(pantalla)
	var pedidos: Array[bool] = []
	pantalla.boton_pulsado.connect(func() -> void: pedidos.append(true))
	var boton := Button.new()
	boton.size = Vector2(64, 64)
	pantalla.add_child(boton)
	var pila: PilaDeNotificaciones = load(ESCENA).instantiate()
	viewport.add_child(pila)
	pila.set_process(false)
	pila.actualizar_salida(true)
	pila._process(1.0)
	for tamano: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		viewport.size = tamano
		pantalla.mostrar()
		await get_tree().process_frame
		await get_tree().process_frame
		var cartel: Control = pila.get_node("Marco/Pila").get_child(0)
		boton.position = cartel.get_global_rect().get_center() - boton.size / 2.0
		var centro := boton.get_global_rect().get_center()
		assert_bool(pantalla.visible).is_true()
		assert_bool(cartel.get_global_rect().has_point(centro)).is_true()
		for apretado: bool in [true, false]:
			var clic := InputEventMouseButton.new()
			clic.button_index = MOUSE_BUTTON_LEFT
			clic.pressed = apretado
			clic.position = centro
			clic.global_position = centro
			viewport.push_input(clic)
			await get_tree().process_frame
	assert_array(pedidos).is_equal([true, true])


func test_todos_los_avisos_usan_una_linea_y_el_ancho_de_su_contenido() -> void:  # AC-NTF-013
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = Vector2i(1920, 1080)
	add_child(viewport)
	var pila: PilaDeNotificaciones = load(ESCENA).instantiate()
	viewport.add_child(pila)
	pila.set_process(false)
	pila.avisar_pista()
	pila.avisar_llegada(Comprador.new("Comprador", Venta.new(), 0))
	pila.avisar_lectura_rechazada(GeneradorDeTickets.Resultado.LLENO)
	pila.avisar_salida(Comprador.new("Otro", Venta.new(), 0))
	pila.avisar_salida(Comprador.new("Con productos", Venta.new(), 0), true)
	pila._process(1.0)
	for tamano: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		viewport.size = tamano
		await get_tree().process_frame
		await get_tree().process_frame
		var carteles := pila.get_node("Marco/Pila").get_children()
		assert_int(carteles.size()).is_equal(5)
		var derecha: float = carteles[0].get_global_rect().end.x
		for cartel: PanelContainer in carteles:
			var fila: HBoxContainer = cartel.get_child(0)
			var simbolo: TextureRect = fila.get_child(0)
			var texto: Label = fila.get_child(1)
			assert_int(texto.get_line_count()).is_equal(1)
			assert_int(texto.get_theme_font_size("font_size")).is_equal(
				texto.get_theme_default_font_size()
			)
			assert_float(cartel.size.x).is_equal_approx(
				fila.get_combined_minimum_size().x + pila._estilo.get_minimum_size().x, 1.0
			)
			assert_float(cartel.get_global_rect().end.x).is_equal_approx(derecha, 0.1)
			(
				assert_bool(Rect2(Vector2.ZERO, Vector2(tamano)).encloses(cartel.get_global_rect()))
				. is_true()
			)
			assert_float(simbolo.get_global_rect().get_center().y).is_equal_approx(
				texto.get_global_rect().get_center().y, 1.0
			)
		assert_float((carteles[0] as Control).size.x).is_greater((carteles[3] as Control).size.x)


func test_el_aviso_de_una_hora_conserva_su_resto_en_pausa() -> void:  # AC-NTF-023
	var pila := _pila()
	pila.set_process(false)
	pila.actualizar_tiempo(3600.0)
	pila._process(2.0)
	get_tree().paused = true
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(pila.can_process()).is_false()
	assert_array(_textos(pila)).is_equal(
		[PilaDeNotificaciones.TEXTOS[Notificaciones.Tipo.CIERRE_PROXIMO]]
	)
	get_tree().paused = false
	pila._process(0.9)
	assert_array(_textos(pila)).has_size(1)
	pila._process(0.1)
	assert_array(_textos(pila)).is_empty()
	pila.actualizar_tiempo(3500.0)
	assert_array(_textos(pila)).is_empty()


func test_una_hora_comparte_esquina_y_su_texto_entra_en_ambas_resoluciones() -> void:  # AC-NTF-024
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = Vector2i(1920, 1080)
	add_child(viewport)
	var pila: PilaDeNotificaciones = load(ESCENA).instantiate()
	viewport.add_child(pila)
	pila.set_process(false)
	pila.avisar_llegada(Comprador.new("Comprador", Venta.new(), 0))
	pila.avisar_salida(Comprador.new("Otro", Venta.new(), 0))
	pila.avisar_lectura_rechazada(GeneradorDeTickets.Resultado.LLENO)
	pila.actualizar_tiempo(3600.0)
	assert_str(_textos(pila)[0]).is_equal(
		PilaDeNotificaciones.TEXTOS[Notificaciones.Tipo.CIERRE_PROXIMO]
	)
	pila._process(1.0)
	for tamano: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		viewport.size = tamano
		await get_tree().process_frame
		await get_tree().process_frame
		var carteles := pila.get_node("Marco/Pila").get_children()
		assert_int(carteles.size()).is_equal(4)
		var derecha: float = carteles[0].get_global_rect().end.x
		for cartel: PanelContainer in carteles:
			var fila: HBoxContainer = cartel.get_child(0)
			var simbolo: TextureRect = fila.get_child(0)
			var texto: Label = cartel.find_children("*", "Label", true, false).back()
			var renglones := 2 if cartel == carteles[0] else 1
			assert_int(texto.get_line_count()).is_equal(renglones)
			assert_float(texto.size.x).is_greater_equal(texto.get_minimum_size().x)
			assert_object(texto.get_theme_font("font")).is_same(pila._marco.get_theme_font("font"))
			assert_float(cartel.get_global_rect().end.x).is_equal_approx(derecha, 0.1)
			(
				assert_bool(Rect2(Vector2.ZERO, Vector2(tamano)).encloses(cartel.get_global_rect()))
				. is_true()
			)
			assert_float(cartel.size.x).is_equal_approx(
				fila.get_combined_minimum_size().x + pila._estilo.get_minimum_size().x, 1.0
			)
			assert_float(simbolo.get_global_rect().end.x).is_less(
				texto.get_global_rect().position.x
			)
		for control: Control in pila.find_children("*", "Control", true, false):
			assert_int(control.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


func test_el_aviso_de_una_hora_deja_pasar_el_clic_hacia_la_computadora() -> void:  # AC-NTF-024
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = Vector2i(1920, 1080)
	add_child(viewport)
	var pantalla: PantallaDeComputadora = load(COMPUTADORA).instantiate()
	viewport.add_child(pantalla)
	var pedidos: Array[bool] = []
	pantalla.boton_pulsado.connect(func() -> void: pedidos.append(true))
	var boton := Button.new()
	boton.size = Vector2(64, 64)
	pantalla.add_child(boton)
	var pila: PilaDeNotificaciones = load(ESCENA).instantiate()
	viewport.add_child(pila)
	pila.set_process(false)
	pila.actualizar_tiempo(3600.0)
	pila._process(1.0)
	for tamano: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		viewport.size = tamano
		pantalla.mostrar()
		await get_tree().process_frame
		await get_tree().process_frame
		var cartel: Control = pila.get_node("Marco/Pila").get_child(0)
		boton.position = cartel.get_global_rect().get_center() - boton.size / 2.0
		var centro := boton.get_global_rect().get_center()
		assert_bool(pantalla.visible).is_true()
		assert_bool(cartel.get_global_rect().has_point(centro)).is_true()
		for apretado: bool in [true, false]:
			var clic := InputEventMouseButton.new()
			clic.button_index = MOUSE_BUTTON_LEFT
			clic.pressed = apretado
			clic.position = centro
			clic.global_position = centro
			viewport.push_input(clic)
			await get_tree().process_frame
	assert_array(pedidos).is_equal([true, true])


# AC-NTF-014, AC-NTF-016
func test_la_pista_tiene_su_simbolo_y_la_pausa_conserva_su_tiempo() -> void:
	var pila := _pila()
	pila.set_process(false)
	get_tree().paused = true
	pila.avisar_pista()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(pila.can_process()).is_false()
	assert_array(_textos(pila)).is_equal(["Nueva pista desbloqueada"])
	var fila: HBoxContainer = pila.get_node("Marco/Pila").get_child(0).get_child(0)
	assert_str((fila.get_child(0) as TextureRect).texture.resource_path).is_equal(
		"res://assets/ui/manada/notificacion_pista.svg"
	)
	assert_object(fila.get_child(1)).is_instanceof(Label)
	var cartel: Control = pila.get_node("Marco/Pila").get_child(0)
	assert_bool(get_viewport().get_visible_rect().encloses(cartel.get_global_rect())).is_true()
	get_tree().paused = false
	pila._process(2.9)
	assert_array(_textos(pila)).has_size(1)
	pila._process(0.1)
	assert_array(_textos(pila)).is_empty()
	pila.avisar_pista()
	pila.vaciar()
	assert_array(_textos(pila)).is_empty()


## El borde inferior de los botones táctiles de las esquinas superiores en una pantalla de ese
## tamaño, medido en la capa real de los controles.
func _borde_de_los_botones(tamano: Vector2i) -> float:
	var detector: DetectorDeModoDeEntrada = auto_free(DetectorDeModoDeEntrada.new())
	add_child(detector)
	detector.preferir(ModoDeEntrada.Modo.TACTIL)
	var vista: SubViewport = auto_free(SubViewport.new())
	vista.size = tamano
	add_child(vista)
	var interfaz := INTERFAZ.instantiate()
	vista.add_child(interfaz)
	await get_tree().process_frame
	await get_tree().process_frame
	var borde := 0.0
	for nombre: StringName in [ControlesTactiles.SALIDA, ControlesTactiles.CELULAR]:
		var boton: Control = interfaz.get_node("ControlesTactiles/Marco/%s" % nombre)
		borde = maxf(borde, boton.get_global_rect().end.y)
	interfaz.free()
	DetectorDeModoDeEntrada.olvidar()
	return borde


func _pila_en(viewport: SubViewport) -> PilaDeNotificaciones:
	add_child(viewport)
	var pila: PilaDeNotificaciones = load(ESCENA).instantiate()
	viewport.add_child(pila)
	pila.set_process(false)
	return pila


func test_en_vertical_cada_cartel_entra_entero_bajo_los_botones() -> void:  # AC-NTF-047
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = Vector2i(390, 844)
	var borde := await _borde_de_los_botones(viewport.size)
	var pila := _pila_en(viewport)
	pila.avisar_llegada(Comprador.new("Comprador", Venta.new(), 0))
	pila.avisar_lectura_rechazada(GeneradorDeTickets.Resultado.LLENO)
	pila.avisar_salida(Comprador.new("Otro", Venta.new(), 0))
	pila.avisar_salida(Comprador.new("Con productos", Venta.new(), 0), true)
	pila.actualizar_tiempo(1.0)
	pila.avisar_pista()
	pila.actualizar_salida(true)
	for logro: Logros.Logro in Logros.Logro.values():
		pila.avisar_logro(logro)
	pila._process(1.0)
	await get_tree().process_frame
	await get_tree().process_frame
	var carteles := pila.get_node("Marco/Pila").get_children()
	assert_int(carteles.size()).is_greater_equal(Notificaciones.Tipo.size())
	var celular := ControlesTactiles.zona_del_celular(Vector2(viewport.size))
	var fallas: Array[String] = []
	for cartel: Control in carteles:
		var caja := cartel.get_global_rect()
		var texto: Label = cartel.find_children("*", "Label", true, false).back()
		for linea: Label in cartel.find_children("*", "Label", true, false):
			if (
				linea.get_theme_font_size("font_size") * linea.get_global_transform().get_scale().y
				< 16
			):
				fallas.append("%s tiene letra menor de 16 px" % linea.text)
		if caja.position.x < 0.0 or caja.end.x > viewport.size.x + 0.5:
			fallas.append("%s sale a lo ancho: %s" % [texto.text, caja])
		if caja.end.x > celular.end.x + 0.5:
			fallas.append("%s pasa el borde del celular: %s" % [texto.text, caja])
		if caja.position.y < borde:
			fallas.append("%s tapa los botones: %s" % [texto.text, caja])
		if caja.end.y > viewport.size.y + 0.5:
			fallas.append("%s sale por abajo: %s" % [texto.text, caja])
		if texto.get_minimum_size().y > texto.size.y + 0.5:
			fallas.append("%s se recorta" % texto.text)
	assert_array(fallas).is_empty()
	# Dejar el modo táctil en vertical no la sube hasta los botones.
	pila.subir()
	await get_tree().process_frame
	assert_float((carteles[0] as Control).get_global_rect().position.y).is_greater_equal(borde)


func test_en_modo_tactil_apaisado_la_pila_va_junto_al_celular() -> void:  # AC-NTF-048, AC-PLY-234
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = Vector2i(844, 390)
	var borde := await _borde_de_los_botones(viewport.size)
	var pila := _pila_en(viewport)
	pila.avisar_pista()
	pila._process(1.0)
	await get_tree().process_frame
	await get_tree().process_frame
	var cartel: Control = pila.get_node("Marco/Pila").get_child(0)
	var arriba := cartel.get_global_rect().position.y
	assert_float(arriba).is_less(borde)
	var detector: DetectorDeModoDeEntrada = auto_free(DetectorDeModoDeEntrada.new())
	add_child(detector)
	detector.preferir(ModoDeEntrada.Modo.TACTIL)
	pila._process(0.0)
	await get_tree().process_frame
	await get_tree().process_frame
	# En apaisado sube a la franja de los botones, a la izquierda del celular, sin tapar ninguno.
	var pantalla := Vector2(viewport.size)
	var zona := ControlesTactiles.zona_de_los_avisos(pantalla)
	var botones: Array[Rect2] = [
		ControlesTactiles.zona_de_la_salida(pantalla), ControlesTactiles.zona_del_celular(pantalla)
	]
	var caja := cartel.get_global_rect()
	assert_float(caja.position.y).is_equal_approx(zona.position.y, 0.5)
	assert_float(caja.position.x).is_greater_equal(zona.position.x - 0.5)
	assert_float(caja.end.x).is_less_equal(zona.end.x + 0.5)
	for boton: Rect2 in botones:
		assert_bool(caja.intersects(boton)).is_false()
	# Lo que piden los controles no lo pisa un cambio de modo ni de tamaño.
	var pedido := viewport.size.y / 2.0
	pila.bajar(pedido)
	detector.preferir(ModoDeEntrada.Modo.TECLADO_Y_MOUSE)
	pila._process(0.0)
	viewport.size += Vector2i(1, 0)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(cartel.get_global_rect().position.y).is_greater_equal(pedido)
	pila.subir()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(cartel.get_global_rect().position.y).is_equal_approx(arriba, 0.5)
