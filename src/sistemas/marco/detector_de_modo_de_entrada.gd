## Escucha los toques, el mouse y las teclas, y dice si el juego está en modo táctil.
##
## **Lo visto es de todo el proceso**: el dedo que tocó en el menú sigue mandando en el almacén, y
## quien sólo pregunta no necesita el nodo. Cada nodo avisa los cambios a quien lo escucha.
##
## Escucha en la ventana y no en `_input`: recibe cada evento antes que cualquier pantalla que se
## lo quede.
class_name DetectorDeModoDeEntrada
extends Node

signal modo_tactil_cambiado(activo: bool)

static var _preferido := ModoDeEntrada.Modo.AUTOMATICO
static var _fijado_por_la_url := false
static var _ultimo_fue_un_toque := false
## El navegador del teléfono entrega cada dedo que se mueve también como un movimiento del puntero,
## que no es la copia del motor: con un dedo apoyado, ese movimiento no prueba que haya un mouse.
static var _dedos_apoyados: Dictionary[int, bool] = {}

var _avisado := false


static func tactil_activo() -> bool:
	return _fijado_por_la_url or ModoDeEntrada.tactil_activo(_preferido, _ultimo_fue_un_toque)


## Vuelve al estado de un juego recién abierto.
static func olvidar() -> void:
	_preferido = ModoDeEntrada.Modo.AUTOMATICO
	_fijado_por_la_url = false
	_ultimo_fue_un_toque = false
	_dedos_apoyados.clear()


func _ready() -> void:
	_avisado = tactil_activo()
	aplicar_la_prueba(PartidaDePrueba.desde_busqueda(ArranqueDePrueba.busqueda_de_la_pagina()))


func _enter_tree() -> void:
	get_window().window_input.connect(atender)


func _exit_tree() -> void:
	get_window().window_input.disconnect(atender)


## Sin foco, el levantar del dedo puede no llegar.
func _notification(que: int) -> void:
	if que in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_dedos_apoyados.clear()


## El modo elegido en Configuraciones.
func preferir(modo: ModoDeEntrada.Modo) -> void:
	_preferido = modo
	_avisar()


## Lo que pide la URL de la build web: el modo táctil hasta recargar, sin tocar las preferencias.
func aplicar_la_prueba(prueba: PartidaDePrueba) -> void:
	if prueba != null and prueba.tactil:
		_fijado_por_la_url = true
		_avisar()


func atender(evento: InputEvent) -> void:
	if evento is InputEventScreenTouch:
		var toque := evento as InputEventScreenTouch
		if toque.pressed and not toque.canceled:
			_dedos_apoyados[toque.index] = true
		else:
			_dedos_apoyados.erase(toque.index)
	if _es_un_toque(evento):
		_ultimo_fue_un_toque = true
	elif _es_mouse_o_tecla(evento):
		_ultimo_fue_un_toque = false
	_avisar()


## El motor entrega la copia de mouse de un toque **antes** que el toque: la copia ya lo prueba, y
## quien la reciba tiene que encontrar el modo puesto.
static func _es_un_toque(evento: InputEvent) -> bool:
	if evento is InputEventScreenTouch:
		return true
	return evento is InputEventMouse and evento.device == InputEvent.DEVICE_ID_EMULATION


func _es_mouse_o_tecla(evento: InputEvent) -> bool:
	if evento is InputEventMouseButton:
		return evento.is_pressed()
	if evento is InputEventMouseMotion:
		return (
			_dedos_apoyados.is_empty()
			and (evento as InputEventMouseMotion).relative != Vector2.ZERO
		)
	if evento is InputEventKey:
		return evento.is_pressed() and not evento.is_echo() and not _escribiendo()
	return false


## Lo que se escribe en un campo de texto sale, en el teléfono, del teclado en pantalla: no dice
## que haya un teclado.
func _escribiendo() -> bool:
	var foco := get_viewport().gui_get_focus_owner()
	return foco is LineEdit or foco is TextEdit


func _avisar() -> void:
	var activo := tactil_activo()
	if activo == _avisado:
		return
	_avisado = activo
	modo_tactil_cambiado.emit(activo)
