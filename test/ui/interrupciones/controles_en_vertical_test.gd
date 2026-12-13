## La pantalla de controles en un teléfono vertical, en sus tres pestañas: lo que se lee se lee sin
## zoom, lo que se toca alcanza para un dedo, nada queda debajo de los controles táctiles de
## arriba, lo que no entra se alcanza desplazando la lista, y el pie no se mueve con ella.
extends GdUnitTestSuite

const ESCENA := "res://src/ui/interrupciones/pantalla_de_controles.tscn"
const D := DibujoDeDispositivo.Dispositivo
const TELEFONOS: Array[Vector2i] = [Vector2i(360, 800), Vector2i(390, 844), Vector2i(430, 932)]
const PESTANAS: Array[DibujoDeDispositivo.Dispositivo] = [D.TECLADO, D.MANDO, D.TACTIL]
## El lado mínimo de lo que se toca, en puntos de la pantalla.
const DEDO := 44.0
## La letra mínima de lo que se lee, en puntos de la pantalla.
const LETRA := 16.0
const TOLERANCIA := 0.5


func after_test() -> void:
	AreaSegura.olvidar()
	await await_idle_frame()


func _pantalla(tamano: Vector2i, cual: DibujoDeDispositivo.Dispositivo) -> PantallaDeControles:
	var ventana: SubViewport = auto_free(SubViewport.new())
	ventana.size = tamano
	add_child(ventana)
	var pantalla: PantallaDeControles = load(ESCENA).instantiate()
	ventana.add_child(pantalla)
	pantalla.preparar(AsignacionDeControles.new())
	pantalla.poner_joystick_conectado(true)
	pantalla.abrir()
	pantalla.elegir_pestana(cual)
	for _cuadro: int in 4:
		await get_tree().process_frame
	return pantalla


## Lo que el jugador ve o toca. El celular de ejemplo es un dibujo del local, a su escala.
func _contenido(pantalla: PantallaDeControles) -> Array[Control]:
	var contenido: Array[Control] = []
	var celular := pantalla.pagina_tactil.celular
	for control: Control in pantalla.marco().find_children("*", "Control", true, false):
		if not control.is_visible_in_tree() or control is ScrollBar:
			continue
		if celular.is_ancestor_of(control):
			continue
		if control is Label or control is BaseButton:
			contenido.append(control)
	return contenido


func _lista(pantalla: PantallaDeControles) -> ScrollContainer:
	return pantalla.marco().get_node("Desplazador")


func _en_la_lista(pantalla: PantallaDeControles, control: Control) -> bool:
	return _lista(pantalla).is_ancestor_of(control)


func _letra(control: Control) -> float:
	return control.get_theme_font_size(&"font_size") * control.get_global_transform().get_scale().y


func _texto(control: Control) -> String:
	if control is Label:
		return (control as Label).text
	return (control as Button).text


## Lo más bajo que llegan la pausa y el botón del celular de la capa táctil, en puntos.
## Lo que ocupa `control` en la pantalla: lo que está en la lista se ve sólo dentro de ella.
func _a_la_vista(pantalla: PantallaDeControles, control: Control) -> Rect2:
	var caja := control.get_global_rect()
	if _en_la_lista(pantalla, control):
		caja = caja.intersection(_lista(pantalla).get_global_rect())
	return caja


func test_lo_que_se_lee_no_baja_de_la_letra_minima() -> void:  # AC-CFG-072
	for tamano: Vector2i in TELEFONOS:
		for cual: int in PESTANAS:
			var pantalla := await _pantalla(tamano, cual)
			for control: Control in _contenido(pantalla):
				if _texto(control).strip_edges().is_empty():
					continue
				(
					assert_float(_letra(control))
					. override_failure_message(
						(
							"%s en %s, pestaña %d: «%s» mide %.1f"
							% [control.name, tamano, cual, _texto(control), _letra(control)]
						)
					)
					. is_greater_equal(LETRA)
				)


func test_lo_que_se_toca_alcanza_para_un_dedo() -> void:  # AC-CFG-072
	for tamano: Vector2i in TELEFONOS:
		for cual: int in PESTANAS:
			var pantalla := await _pantalla(tamano, cual)
			for control: Control in _contenido(pantalla):
				if not control is BaseButton:
					continue
				var lado := control.get_global_rect().size
				(
					assert_bool(lado.x >= DEDO and lado.y >= DEDO)
					. override_failure_message(
						"%s en %s, pestaña %d, mide %s" % [control.name, tamano, cual, lado]
					)
					. is_true()
				)


## Sin la pausa ni el celular a la vista, no hay franja que reservar: lo que cuenta es el área
## segura de un teléfono con isla.
func test_nada_queda_fuera_del_area_segura() -> void:  # AC-CFG-072
	AreaSegura.simular(
		PartidaDePrueba.ZONA_DEL_IPHONE_VERTICAL, PartidaDePrueba.ZONA_DEL_IPHONE_APAISADA
	)
	for tamano: Vector2i in TELEFONOS:
		var segura := AreaSegura.en(Vector2(tamano)).grow(TOLERANCIA)
		for cual: int in PESTANAS:
			var pantalla := await _pantalla(tamano, cual)
			for control: Control in _contenido(pantalla):
				var caja := _a_la_vista(pantalla, control)
				if not caja.has_area():
					continue
				(
					assert_bool(segura.encloses(caja))
					. override_failure_message(
						"%s en %s, pestaña %d, en %s" % [control.name, tamano, cual, caja]
					)
					. is_true()
				)


func test_lo_que_no_entra_se_alcanza_desplazando_la_lista() -> void:  # AC-CFG-072
	for tamano: Vector2i in TELEFONOS:
		for cual: int in PESTANAS:
			var pantalla := await _pantalla(tamano, cual)
			var encuadre := Rect2(Vector2.ZERO, tamano).grow(TOLERANCIA)
			var lista := _lista(pantalla)
			var vista := lista.get_global_rect()
			assert_bool(encuadre.encloses(vista)).is_true()
			assert_int(lista.vertical_scroll_mode).is_not_equal(
				ScrollContainer.SCROLL_MODE_DISABLED
			)
			for control: Control in _contenido(pantalla):
				var caja := control.get_global_rect()
				if _en_la_lista(pantalla, control):
					(
						assert_bool(
							(
								caja.position.x >= vista.position.x - TOLERANCIA
								and caja.end.x <= vista.end.x + TOLERANCIA
							)
						)
						. override_failure_message(
							(
								"%s en %s, pestaña %d, se sale a lo ancho: %s"
								% [control.name, tamano, cual, caja]
							)
						)
						. is_true()
					)
					continue
				(
					assert_bool(encuadre.encloses(caja))
					. override_failure_message(
						"%s en %s, pestaña %d, se sale: %s" % [control.name, tamano, cual, caja]
					)
					. is_true()
				)


func test_las_pestanas_y_volver_quedan_al_pie_quietos_al_desplazar() -> void:  # AC-CFG-072
	for tamano: Vector2i in TELEFONOS:
		var pantalla := await _pantalla(tamano, D.TECLADO)
		var volver := pantalla.marco().get_node("Volver") as Control
		var pestana := pantalla.get("_pestana_del_teclado") as Control
		var lista := _lista(pantalla)
		var antes := [volver.get_global_rect(), pestana.get_global_rect()]
		assert_float(pestana.get_global_rect().position.y).is_greater(lista.get_global_rect().end.y)
		assert_float(volver.get_global_rect().position.y).is_greater(
			pestana.get_global_rect().end.y
		)
		assert_float(volver.get_global_rect().end.y).is_less_equal(tamano.y)
		lista.scroll_vertical = int(lista.get_v_scroll_bar().max_value)
		await get_tree().process_frame
		assert_int(lista.scroll_vertical).is_greater(0)
		assert_bool(volver.get_global_rect().is_equal_approx(antes[0])).is_true()
		assert_bool(pestana.get_global_rect().is_equal_approx(antes[1])).is_true()
