## Desplaza una lista con el dedo, también si el arrastre empieza sobre un botón. Al soltar sigue
## con la inercia del celular. Una lista de un renglón se desplaza de costado.
##
## Sólo atiende la copia de mouse de un toque: el mouse de verdad conserva lo que haga cada
## pantalla. Va en `_input` porque un botón se queda con el toque y la lista no se entera.
class_name ArrastreDeLista
extends Node

## Cuánto se mueve el dedo, en puntos de pantalla, antes de que el toque sea un arrastre.
const ZONA_MUERTA := 10.0

var _lista: ScrollContainer
var _horizontal: bool = false
var _apoyado: bool = false
var _arrastrando: bool = false
var _desde := Vector2.ZERO
var _posicion: float = 0.0
var _inercia := InerciaDelArrastre.new()


static func en(lista: ScrollContainer, horizontal: bool = false) -> void:
	var arrastre := ArrastreDeLista.new()
	arrastre._lista = lista
	arrastre._horizontal = horizontal
	lista.add_child(arrastre)
	lista.gui_input.connect(arrastre._quedarse_con_el_toque)
	lista.visibility_changed.connect(arrastre._al_cambiar_la_visibilidad)
	arrastre.set_process(false)


func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_parar()


func _input(evento: InputEvent) -> void:
	if evento.device != InputEvent.DEVICE_ID_EMULATION:
		return
	if evento is InputEventMouseButton:
		_al_tocar(evento as InputEventMouseButton)
	elif evento is InputEventMouseMotion and _apoyado:
		_al_mover(evento as InputEventMouseMotion)


func _al_tocar(toque: InputEventMouseButton) -> void:
	if toque.button_index != MOUSE_BUTTON_LEFT:
		return
	var arrastraba := _arrastrando
	_soltar()
	if not toque.pressed:
		if arrastraba:
			_inercia.soltar(_segundos())
			set_process(_inercia.en_curso())
		return
	_parar()
	if not _lista.is_visible_in_tree():
		return
	var zona := _lista.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, _lista.size)
	if zona.has_point(toque.position):
		_apoyado = true
		_desde = toque.position
		_posicion = _lista.scroll_horizontal if _horizontal else _lista.scroll_vertical


func _al_mover(movimiento: InputEventMouseMotion) -> void:
	if not _arrastrando:
		if absf(_sobre_el_eje(movimiento.position - _desde)) < ZONA_MUERTA:
			return
		_arrastrando = true
		# Cancela la pulsación del botón en el que empezó el dedo.
		_lista.propagate_notification(Control.NOTIFICATION_SCROLL_BEGIN)
	var escala := _sobre_el_eje(_lista.get_global_transform_with_canvas().get_scale())
	var recorrido := -_sobre_el_eje(movimiento.relative) / escala
	_inercia.anotar(recorrido, _segundos())
	_correr(recorrido)
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not _correr(_inercia.avanzar(delta)):
		_inercia.detener()
	set_process(_inercia.en_curso())


## Corre la lista sin pasarse de sus bordes, y dice si pudo correrla.
func _correr(recorrido: float) -> bool:
	var barra: ScrollBar = _lista.get_h_scroll_bar() if _horizontal else _lista.get_v_scroll_bar()
	var antes := _posicion
	_posicion = clampf(_posicion + recorrido, 0.0, maxf(0.0, barra.max_value - barra.page))
	if _horizontal:
		_lista.scroll_horizontal = roundi(_posicion)
	else:
		_lista.scroll_vertical = roundi(_posicion)
	return not is_equal_approx(antes, _posicion)


func _sobre_el_eje(vector: Vector2) -> float:
	return vector.x if _horizontal else vector.y


func _segundos() -> float:
	return Time.get_ticks_usec() / 1000000.0


## Sin esto, el desplazamiento propio del motor en una pantalla táctil se suma a éste.
func _quedarse_con_el_toque(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.device == InputEvent.DEVICE_ID_EMULATION:
		_lista.accept_event()


func _al_cambiar_la_visibilidad() -> void:
	if not _lista.is_visible_in_tree():
		_parar()


func _soltar() -> void:
	_apoyado = false
	_arrastrando = false


func _parar() -> void:
	_soltar()
	_inercia.detener()
	set_process(false)
