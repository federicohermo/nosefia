## Escucha los toques, el mouse y las teclas, y dice si el juego está en modo táctil.
##
## **Lo visto es de todo el proceso**: el dedo que tocó en el menú sigue mandando en el almacén, y
## quien sólo pregunta no necesita el nodo. Cada nodo avisa los cambios a quien lo escucha.
##
## Escucha en la ventana y no en `_input`: recibe cada evento antes que cualquier pantalla que se
## lo quede.
##
## Un cambio de modo cambia el diseño de las pantallas abiertas. Se les avisa como a un cambio de
## orientación: con `size_changed` de la ventana, que todas escuchan. El aviso espera a que no haya
## un dedo ni un botón del mouse apoyados: el toque que activa el modo táctil cae sobre el diseño de
## antes, y el botón que apretó tiene que seguir ahí cuando se levanta el dedo.
class_name DetectorDeModoDeEntrada
extends Node

signal modo_tactil_cambiado(activo: bool)

static var _preferido := ModoDeEntrada.Modo.AUTOMATICO
static var _fijado_por_la_url := false
static var _ultimo_fue_un_toque := false

## Si hay un mouse o un panel táctil de precisión. Un teléfono sin mouse no lo tiene: el navegador
## entrega el dedo que se arrastra también como `pointermove`, y el motor lo convierte en un
## movimiento de mouse que no es la copia de un toque. Ahí el mouse no cuenta.
var hay_puntero_fino: Callable = _puntero_fino_de_la_web

var _avisado := false
## El navegador del teléfono entrega cada dedo que se mueve también como un movimiento del puntero,
## que no es la copia del motor: con un dedo apoyado, ese movimiento no prueba que haya un mouse.
var _dedos_apoyados: Dictionary[int, bool] = {}
var _mouse_apoyado := false
var _reacomodo_pendiente := false


static func tactil_activo() -> bool:
	return _fijado_por_la_url or ModoDeEntrada.tactil_activo(_preferido, _ultimo_fue_un_toque)


## Vuelve al estado de un juego recién abierto.
static func olvidar() -> void:
	_preferido = ModoDeEntrada.Modo.AUTOMATICO
	_fijado_por_la_url = false
	_ultimo_fue_un_toque = false


func _ready() -> void:
	_avisado = tactil_activo()
	aplicar_la_prueba(PartidaDePrueba.desde_busqueda(ArranqueDePrueba.busqueda_de_la_pagina()))


func _enter_tree() -> void:
	get_window().window_input.connect(atender)


func _exit_tree() -> void:
	get_window().window_input.disconnect(atender)


## El modo elegido en Configuraciones.
func preferir(modo: ModoDeEntrada.Modo) -> void:
	_preferido = modo
	_avisar()


## Lo que pide la URL de la build web: el modo táctil hasta recargar, sin tocar las preferencias.
func aplicar_la_prueba(prueba: PartidaDePrueba) -> void:
	if prueba != null and prueba.tactil:
		_fijado_por_la_url = true
		_avisar()


## Sin foco, el levantar del dedo puede no llegar.
func _notification(que: int) -> void:
	if que in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_dedos_apoyados.clear()
		_mouse_apoyado = false
		_reacomodar_si_se_puede()


func atender(evento: InputEvent) -> void:
	_seguir_lo_apoyado(evento)
	if _es_un_toque(evento):
		_ultimo_fue_un_toque = true
	elif _es_mouse_o_tecla(evento):
		_ultimo_fue_un_toque = false
	_avisar()
	_reacomodar_si_se_puede()
	if evento is InputEventScreenTouch and not evento.is_pressed():
		_soltar_lo_que_quedo_bajo_el_dedo()


func _seguir_lo_apoyado(evento: InputEvent) -> void:
	if evento is InputEventScreenTouch:
		var toque := evento as InputEventScreenTouch
		if toque.pressed and not toque.canceled:
			_dedos_apoyados[toque.index] = true
		else:
			_dedos_apoyados.erase(toque.index)
	elif evento is InputEventMouseButton:
		_mouse_apoyado = evento.is_pressed()


func _reacomodar_si_se_puede() -> void:
	if not _reacomodo_pendiente or _mouse_apoyado or not _dedos_apoyados.is_empty():
		return
	_reacomodo_pendiente = false
	_reacomodar.call_deferred()


func _reacomodar() -> void:
	if is_inside_tree():
		get_viewport().size_changed.emit()


## El mouse que emula el motor se queda donde se levantó el dedo, y el control de abajo sigue
## dibujado con su hover. La copia del clic ya llegó: el motor la entrega antes que el toque.
func _soltar_lo_que_quedo_bajo_el_dedo() -> void:
	if get_window().gui_get_hovered_control() != null:
		get_window().notify_mouse_exited()


## El motor entrega la copia de mouse de un toque **antes** que el toque: la copia ya lo prueba, y
## quien la reciba tiene que encontrar el modo puesto.
static func _es_un_toque(evento: InputEvent) -> bool:
	if evento is InputEventScreenTouch:
		return true
	return evento is InputEventMouse and evento.device == InputEvent.DEVICE_ID_EMULATION


func _es_mouse_o_tecla(evento: InputEvent) -> bool:
	if evento is InputEventMouseButton:
		return evento.is_pressed() and _hay_mouse()
	if evento is InputEventMouseMotion:
		return (
			_dedos_apoyados.is_empty()
			and (evento as InputEventMouseMotion).relative != Vector2.ZERO
			and _hay_mouse()
		)
	if evento is InputEventKey:
		return evento.is_pressed() and not evento.is_echo() and not _escribiendo()
	return false


## Sólo se pregunta con el modo táctil puesto: es el único caso en que el mouse cambiaría algo.
func _hay_mouse() -> bool:
	return not _ultimo_fue_un_toque or hay_puntero_fino.call()


## Fuera de la web siempre hay mouse. `JavaScriptBridge.eval` devuelve un booleano como `int`, y
## compararlo con `true` es un error.
static func _puntero_fino_de_la_web() -> bool:
	if not OS.has_feature("web"):
		return true
	var hay := str(JavaScriptBridge.eval("window.matchMedia('(any-pointer: fine)').matches"))
	return hay != "0" and hay != "false"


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
	_reacomodo_pendiente = true
	modo_tactil_cambiado.emit(activo)
	_reacomodar_si_se_puede()
