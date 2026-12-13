## Las seis pantallas de afuera de la jornada en un teléfono vertical: lo que se lee se lee sin
## zoom, lo que se toca alcanza para un dedo, nada queda debajo de la franja de la capa táctil y
## lo que no entra se alcanza desplazando la lista.
extends GdUnitTestSuite

const TELEFONOS: Array[Vector2i] = [Vector2i(360, 800), Vector2i(390, 844), Vector2i(430, 932)]
const PANTALLAS: Array[StringName] = [
	&"menu", &"pausa", &"configuraciones", &"logros", &"cuenta", &"carga"
]
## El lado mínimo de lo que se toca, en puntos de la pantalla.
const DEDO := 44.0
## La letra mínima de lo que se lee, en puntos de la pantalla.
const LETRA := 16.0

var _ruta: String


func before_test() -> void:
	_ruta = create_temp_dir("marco_de_menu").path_join("partida.guardado")


func after_test() -> void:
	AreaSegura.olvidar()
	await await_idle_frame()


func _marco_de(nombre: StringName, tamano: Vector2i) -> Control:
	var ventana: SubViewport = auto_free(SubViewport.new())
	ventana.size = tamano
	add_child(ventana)
	match nombre:
		&"menu":
			var menu: Control = load("res://src/escenas/menu_de_inicio.tscn").instantiate()
			(menu.get("_guardado") as Guardado).ruta = _ruta
			menu.set("_menu_de_la_web", true)
			ventana.add_child(menu)
			return menu.get_node("Marco")
		&"pausa":
			var pausa: MenuDePausa = (
				load("res://src/ui/interrupciones/menu_de_pausa.tscn").instantiate()
			)
			ventana.add_child(pausa)
			pausa.visible = true
			return pausa.get_node("Fondo/Panel")
		&"configuraciones":
			var configuraciones: PantallaDeConfiguraciones = (
				load("res://src/ui/interrupciones/pantalla_de_configuraciones.tscn").instantiate()
			)
			ventana.add_child(configuraciones)
			configuraciones.preparar(Preferencias.new())
			configuraciones.abrir()
			return configuraciones.marco()
		&"logros":
			var logros: PantallaDeLogros = (
				load("res://src/ui/interrupciones/pantalla_de_logros.tscn").instantiate()
			)
			ventana.add_child(logros)
			var caso := CasoDeInvestigacion.de_la_partida()
			logros.preparar(Logros.completos(caso), caso)
			logros.abrir()
			return logros.marco()
		&"cuenta":
			var cuenta: PantallaDeCuenta = (
				load("res://src/ui/interrupciones/pantalla_de_cuenta.tscn").instantiate()
			)
			ventana.add_child(cuenta)
			cuenta.abrir("", false)
			return cuenta.marco()
	var carga: PantallaDeCarga = (
		load("res://src/ui/interrupciones/pantalla_de_carga.tscn").instantiate()
	)
	ventana.add_child(carga)
	carga.mostrar()
	carga.contar_compilacion(999)
	return carga.get_node("Marco")


func _asentar() -> void:
	for _cuadro: int in 4:
		await get_tree().process_frame


## Lo que el jugador ve o toca: los contenedores y los velos no cuentan.
func _contenido(marco: Control) -> Array[Control]:
	var contenido: Array[Control] = []
	for control: Control in marco.find_children("*", "Control", true, false):
		if not control.is_visible_in_tree() or control is ScrollBar:
			continue
		if control is Label or control is BaseButton or control is Range or control is LineEdit:
			contenido.append(control)
		elif control is TextureRect and (control as TextureRect).texture != null:
			contenido.append(control)
	return contenido


## La lista que se desplaza con `control` adentro: la de afuera de todo, si hay varias.
func _lista_de(control: Control) -> ScrollContainer:
	var lista: ScrollContainer = null
	var padre := control.get_parent()
	while padre != null:
		if (
			padre is ScrollContainer
			and (
				(padre as ScrollContainer).vertical_scroll_mode
				!= ScrollContainer.SCROLL_MODE_DISABLED
			)
		):
			lista = padre
		padre = padre.get_parent()
	return lista


func _letra(control: Control) -> float:
	return control.get_theme_font_size(&"font_size") * control.get_global_transform().get_scale().y


func _texto(control: Control) -> String:
	if control is Label:
		return (control as Label).text
	if control is Button:
		return (control as Button).text
	if control is LineEdit:
		return (control as LineEdit).text + (control as LineEdit).placeholder_text
	return ""


func test_lo_que_se_lee_no_baja_de_la_letra_minima() -> void:  # AC-CFG-058 AC-ACH-015 AC-CLD-032
	for nombre: StringName in PANTALLAS:
		for tamano: Vector2i in TELEFONOS:
			var marco := _marco_de(nombre, tamano)
			await _asentar()
			for control: Control in _contenido(marco):
				if _texto(control).strip_edges().is_empty():
					continue
				(
					assert_float(_letra(control))
					. override_failure_message(
						(
							"%s/%s en %s: «%s» mide %.1f"
							% [nombre, control.name, tamano, _texto(control), _letra(control)]
						)
					)
					. is_greater_equal(LETRA)
				)


func test_lo_que_se_toca_alcanza_para_un_dedo() -> void:  # AC-CFG-058 AC-ACH-015 AC-CLD-032
	for nombre: StringName in PANTALLAS:
		for tamano: Vector2i in TELEFONOS:
			var marco := _marco_de(nombre, tamano)
			await _asentar()
			for control: Control in _contenido(marco):
				if not (control is BaseButton or control is Slider or control is LineEdit):
					continue
				var lado := control.get_global_rect().size
				(
					assert_bool(lado.x >= DEDO and lado.y >= DEDO)
					. override_failure_message(
						"%s/%s en %s mide %s" % [nombre, control.name, tamano, lado]
					)
					. is_true()
				)


## Sin la pausa ni el celular a la vista, no hay franja que reservar: lo que cuenta es el área
## segura de un teléfono con isla.
func test_nada_queda_fuera_del_area_segura() -> void:  # AC-CFG-058 AC-ACH-015 AC-CLD-032
	AreaSegura.simular(
		PartidaDePrueba.ZONA_DEL_IPHONE_VERTICAL, PartidaDePrueba.ZONA_DEL_IPHONE_APAISADA
	)
	for nombre: StringName in PANTALLAS:
		for tamano: Vector2i in TELEFONOS:
			var marco := _marco_de(nombre, tamano)
			await _asentar()
			var segura := AreaSegura.en(Vector2(tamano)).grow(0.5)
			for control: Control in _contenido(marco):
				var caja := control.get_global_rect()
				var lista := _lista_de(control)
				if lista != null:
					caja = caja.intersection(lista.get_global_rect())
				if not caja.has_area():
					continue
				(
					assert_bool(segura.encloses(caja))
					. override_failure_message(
						"%s/%s en %s en %s" % [nombre, control.name, tamano, caja]
					)
					. is_true()
				)


func test_lo_que_no_entra_se_alcanza_desplazando_la_lista() -> void:  # AC-CFG-058 AC-ACH-015
	for nombre: StringName in PANTALLAS:
		for tamano: Vector2i in TELEFONOS:
			var marco := _marco_de(nombre, tamano)
			await _asentar()
			var pantalla := Rect2(Vector2.ZERO, tamano).grow(0.5)
			for control: Control in _contenido(marco):
				var rect := control.get_global_rect()
				var lista := _lista_de(control)
				if lista != null:
					var vista := lista.get_global_rect()
					var arriba := rect.position.y - vista.position.y + lista.scroll_vertical
					rect = Rect2(Vector2(rect.position.x, vista.position.y), rect.size)
					rect.size.y = minf(rect.size.y, vista.size.y)
					assert_bool(pantalla.encloses(vista)).is_true()
					assert_float(arriba).is_greater_equal(-0.5)
				(
					assert_bool(pantalla.encloses(rect))
					. override_failure_message(
						"%s/%s en %s se sale: %s" % [nombre, control.name, tamano, rect]
					)
					. is_true()
				)
