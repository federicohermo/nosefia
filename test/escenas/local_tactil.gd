## La base de las suites de los controles táctiles: el local abierto en una pantalla de teléfono y
## los dedos que lo tocan. Los toques entran por `Input`, como los entrega el motor, con sus copias
## de mouse.
extends GdUnitTestSuite

const ALMACEN := preload("res://src/escenas/almacen.tscn")
const M := ModoDeEntrada.Modo
## El teléfono más angosto que no achica el lienzo.
const MINIMO := Vector2i(320, 568)
const APAISADO := Vector2i(844, 390)
const TABLET_APAISADA := Vector2i(1180, 820)
const LADO_MINIMO := 44.0
## La letra más chica que se lee sin zoom, en puntos de la pantalla.
const LETRA_MINIMA := 16.0

var _almacen: Node3D
var _jugador: Node3D
var _controles: ControlesTactiles
var _balde: Node3D
var _tamano_anterior := Vector2i.ZERO


func before_test() -> void:
	_tamano_anterior = get_window().size
	get_window().size = APAISADO


func after_test() -> void:
	get_tree().paused = false
	for accion: StringName in [
		ReglasDelJugador.ACCION_ADELANTE,
		ReglasDelJugador.ACCION_ATRAS,
		ReglasDelJugador.ACCION_IZQUIERDA,
		ReglasDelJugador.ACCION_DERECHA,
		ReglasDelJugador.ACCION_CORRER,
		ReglasDelJugador.ACCION_AGACHARSE,
		ReglasDelJugador.ACCION_USAR,
		ReglasDeLosObjetos.ACCION_AGARRAR,
		ReglasDeLosObjetos.ACCION_EXAMINAR,
	]:
		Input.action_release(accion)
	Input.flush_buffered_events()
	if is_instance_valid(_almacen):
		_almacen.free()
	_almacen = null
	DetectorDeModoDeEntrada.olvidar()
	LienzoDelTelefono.restaurar_el_borde()
	get_window().size = _tamano_anterior


## La física del jugador queda quieta: lo enfocado lo pone cada caso.
func _abrir(
	preferido: ModoDeEntrada.Modo = M.TACTIL,
	partida: Partida = Partida.desde({"jornada": ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA})
) -> void:
	var preferencias := Preferencias.new()
	preferencias.poner_modo_de_entrada(preferido)
	ArchivoDePreferencias.new().escribir(preferencias)
	DetectorDeModoDeEntrada.olvidar()
	var detector := DetectorDeModoDeEntrada.new()
	detector.aplicar_la_prueba(PartidaDePrueba.desde_busqueda("?debug_entrada=1"))
	detector.free()
	_almacen = auto_free(ALMACEN.instantiate())
	_almacen.set("_partida", partida)
	add_child(_almacen)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_almacen.get_node("Interfaz/PersianaDeLaNoche").terminar()
	_jugador = _almacen.get("_jugador")
	_jugador.set_physics_process(false)
	_controles = _almacen.get_node("Interfaz/ControlesTactiles")
	# Al soltarlo cambia de padre: se guarda mientras está en su lugar.
	_balde = _almacen.get_node("Objetos/Balde")
	await _esperar_carga()
	await _cuadros()


func _cuadros(cuantos: int = 2) -> void:
	for _cuadro in cuantos:
		await get_tree().process_frame


func _esperar_carga(max_cuadros: int = 10) -> void:
	var cuadros := 0
	while DetectorDeModoDeEntrada.cargando() and cuadros < max_cuadros:
		await get_tree().process_frame
		cuadros += 1


## Los controles que se están yendo terminan de fundirse: lo que ya no se ofrece queda oculto.
func _asentar_los_fundidos() -> void:
	_controles.call("_process", ReglasDelJugador.DURACION_DEL_FUNDIDO * 2.0)


func _control(nombre: StringName) -> Control:
	return _controles.get_node("Marco/%s" % nombre)


func _rect(control: Control) -> Rect2:
	return control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)


func _centro(nombre: StringName) -> Vector2:
	return _rect(_control(nombre)).get_center()


func _radio_del_joystick() -> float:
	return _rect(_control(ControlesTactiles.JOYSTICK)).size.x / 2.0


## Un punto de la mitad izquierda sin ningún botón.
func _punto_del_joystick() -> Vector2:
	return Vector2(get_window().size) * Vector2(0.2, 0.6)


## Un punto de la mitad derecha sin ningún control.
func _punto_de_la_mirada() -> Vector2:
	return Vector2(get_window().size) * Vector2(0.65, 0.4)


func _entregar(evento: InputEvent) -> void:
	Input.parse_input_event(evento)
	Input.flush_buffered_events()


func _dedo(indice: int, en: Vector2, apoyado: bool, cancelado: bool = false) -> void:
	var toque := InputEventScreenTouch.new()
	toque.index = indice
	toque.position = en
	toque.pressed = apoyado
	toque.canceled = cancelado
	_entregar(toque)


func _arrastrar(indice: int, desde: Vector2, hasta: Vector2) -> void:
	var arrastre := InputEventScreenDrag.new()
	arrastre.index = indice
	arrastre.position = hasta
	arrastre.relative = hasta - desde
	_entregar(arrastre)


## Un toque entero sobre un control: apoya y levanta en el mismo cuadro, y deja pasar dos.
func _tocar(nombre: StringName) -> void:
	_dedo(0, _centro(nombre), true)
	_dedo(0, _centro(nombre), false)
	await _cuadros()


func _mover_el_mouse() -> void:
	var movimiento := InputEventMouseMotion.new()
	movimiento.relative = Vector2(5, 5)
	_entregar(movimiento)


func _yaw() -> float:
	return (_jugador.get("_control") as ControlDelJugador).yaw()


func _giro_desde(antes: float) -> float:
	return wrapf(_yaw() - antes, -PI, PI)


func _enfocar(cuerpo: Node3D) -> void:
	_jugador.set("_enfocado", cuerpo)
	_jugador.call("_publicar_la_referencia")
	await _cuadros()


func _en_la_mano() -> ObjetoDelAlmacen:
	return (_almacen.get("_agarre") as Agarre).manos().sostenido()


func _balde_en_la_mano() -> Node3D:
	var agarre: Agarre = _almacen.get("_agarre")
	assert_bool(agarre.pedir_agarrar(_balde.get("datos"), _balde)).is_true()
	await _enfocar(null)
	return _balde


## Los botones que la pantalla muestra, sacados de la escena.
func _botones(raiz: Node) -> Array[Node]:
	return raiz.find_children("*", "BaseButton", true, false).filter(
		func(boton: BaseButton) -> bool: return boton.is_visible_in_tree()
	)


func _afirmar_tocables(controles: Array, donde: String) -> void:
	assert_array(controles).is_not_empty()
	for control: Control in controles:
		var lado := _rect(control).size
		(
			assert_float(minf(lado.x, lado.y))
			. override_failure_message("%s: %s mide %s" % [donde, control.name, lado])
			. is_greater_equal(LADO_MINIMO - 1e-3)
		)


## Los textos visibles bajo `raiz`, también los que hay que desplazar para ver.
func _textos_visibles(raiz: Node) -> Array[Control]:
	var hallados: Array[Control] = []
	var candidatos: Array[Node] = raiz.find_children("*", "Control", true, false)
	if raiz is Control:
		candidatos.append(raiz)
	for control: Control in candidatos:
		if not control.is_visible_in_tree():
			continue
		if control is Label or control is Button:
			if not str(control.get("text")).strip_edges().is_empty():
				hallados.append(control)
		elif (
			control is RichTextLabel and not (control as RichTextLabel).get_parsed_text().is_empty()
		):
			hallados.append(control)
	return hallados


## La letra de `texto` en puntos de la pantalla.
func _letra_en_pantalla(texto: Control) -> float:
	var propiedad := &"normal_font_size" if texto is RichTextLabel else &"font_size"
	var escala := texto.get_global_transform_with_canvas().get_scale().y
	return texto.get_theme_font_size(propiedad) * escala


func _afirmar_legible(raiz: Node, donde: String) -> void:
	var textos := _textos_visibles(raiz)
	assert_array(textos).is_not_empty()
	for texto in textos:
		(
			assert_float(_letra_en_pantalla(texto))
			. override_failure_message(
				"%s: «%s» mide %.1f" % [donde, texto.get("text"), _letra_en_pantalla(texto)]
			)
			. is_greater_equal(LETRA_MINIMA)
		)


## La franja de arriba: hasta el pie de la X y del botón del celular, de borde a borde.
func _franja_de_arriba() -> Rect2:
	var pie := maxf(
		_rect(_control(ControlesTactiles.SALIDA)).end.y,
		_rect(_control(ControlesTactiles.CELULAR)).end.y
	)
	return Rect2(0.0, 0.0, get_window().size.x, pie)


func _afirmar_libre_la_franja(controles: Array, donde: String) -> void:
	assert_bool(_control(ControlesTactiles.SALIDA).is_visible_in_tree()).is_true()
	var franja := _franja_de_arriba()
	for control: Control in controles:
		(
			assert_bool(_rect(control).intersects(franja))
			. override_failure_message(
				"%s: %s en %s pisa la franja %s" % [donde, control.name, _rect(control), franja]
			)
			. is_false()
		)


## El lienzo vertical mide al menos su ancho mínimo y ocupa la pantalla entera.
func _afirmar_lienzo_del_telefono(marco: Control) -> void:
	assert_float(marco.size.x).is_greater_equal(LienzoDelTelefono.ANCHO - 0.5)
	var pantalla := Rect2(Vector2.ZERO, Vector2(get_window().size))
	assert_bool(_rect(marco).grow(0.5).encloses(pantalla)).is_true()
	assert_bool(pantalla.grow(0.5).encloses(_rect(marco))).is_true()


## Lo que ocupa cada letra de un título, en la pantalla. Los espacios no se ven.
func _letras(titulo: Label) -> Array[Rect2]:
	var letras: Array[Rect2] = []
	var en_pantalla := titulo.get_global_transform_with_canvas()
	for indice in titulo.text.length():
		if titulo.text[indice] != " ":
			letras.append(en_pantalla * titulo.get_character_bounds(indice))
	return letras


## Libre de la X y entero dentro del marco de su pantalla.
func _afirmar_libre_de_la_x(titulo: Label, marco: Control) -> void:
	var salida := _rect(_control(ControlesTactiles.SALIDA))
	assert_bool(_control(ControlesTactiles.SALIDA).is_visible_in_tree()).is_true()
	var letras := _letras(titulo)
	assert_array(letras).is_not_empty()
	for letra in letras:
		(
			assert_bool(letra.has_area() and not letra.intersects(salida))
			. override_failure_message("la X %s tapa %s en %s" % [salida, titulo.text, letra])
			. is_true()
		)
		(
			assert_bool(_rect(marco).grow(0.5).encloses(letra))
			. override_failure_message(
				"%s se sale de %s en %s" % [titulo.text, _rect(marco), letra]
			)
			. is_true()
		)
