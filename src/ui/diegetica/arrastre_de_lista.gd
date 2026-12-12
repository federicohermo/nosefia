## Desplaza una lista con el dedo, también si el arrastre empieza sobre un botón.
##
## Sólo atiende la copia de mouse de un toque: el mouse de verdad conserva lo que haga cada
## pantalla. Va en `_input` porque un botón se queda con el toque y la lista no se entera.
class_name ArrastreDeLista
extends Node

## Cuánto se mueve el dedo, en puntos de pantalla, antes de que el toque sea un arrastre.
const ZONA_MUERTA := 10.0

var _lista: ScrollContainer
var _apoyado: bool = false
var _arrastrando: bool = false
var _desde := Vector2.ZERO
var _posicion: float = 0.0


static func en(lista: ScrollContainer) -> void:
	var arrastre := ArrastreDeLista.new()
	arrastre._lista = lista
	lista.add_child(arrastre)
	lista.gui_input.connect(arrastre._quedarse_con_el_toque)
	lista.visibility_changed.connect(arrastre._al_cambiar_la_visibilidad)


func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_soltar()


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
	_soltar()
	if not toque.pressed or not _lista.is_visible_in_tree():
		return
	var zona := _lista.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, _lista.size)
	if zona.has_point(toque.position):
		_apoyado = true
		_desde = toque.position
		_posicion = _lista.scroll_vertical


func _al_mover(movimiento: InputEventMouseMotion) -> void:
	if not _arrastrando:
		if absf(movimiento.position.y - _desde.y) < ZONA_MUERTA:
			return
		_arrastrando = true
		# Cancela la pulsación del botón en el que empezó el dedo.
		_lista.propagate_notification(Control.NOTIFICATION_SCROLL_BEGIN)
	var escala := _lista.get_global_transform_with_canvas().get_scale().y
	var barra := _lista.get_v_scroll_bar()
	_posicion = clampf(
		_posicion - movimiento.relative.y / escala, 0.0, maxf(0.0, barra.max_value - barra.page)
	)
	_lista.scroll_vertical = roundi(_posicion)
	get_viewport().set_input_as_handled()


## Sin esto, el desplazamiento propio del motor en una pantalla táctil se suma a éste.
func _quedarse_con_el_toque(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.device == InputEvent.DEVICE_ID_EMULATION:
		_lista.accept_event()


func _al_cambiar_la_visibilidad() -> void:
	if not _lista.is_visible_in_tree():
		_soltar()


func _soltar() -> void:
	_apoyado = false
	_arrastrando = false
