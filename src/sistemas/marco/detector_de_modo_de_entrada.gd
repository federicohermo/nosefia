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

enum Fase { QUIETO, ESPERANDO_AVISO, CERRANDO }

## El cambio puede llegar antes del `_process` de este mismo cuadro: esperar dos ticks garantiza
## que al menos un cuadro completo se dibuje con el aviso a la vista antes de reacomodar.
const CUADROS_ANTES_DE_REACOMODAR := 2

static var _preferido := ModoDeEntrada.Modo.AUTOMATICO
static var _debug_entrada := false
static var _fijado_por_la_url := false
static var _ultimo_fue_un_toque := false
static var _cambiando := false
static var _tactil_en_pantalla := false
static var _hay_apoyado := false
static var _oyentes_de_carga: Array[Callable] = []

## Si hay un mouse o un panel táctil de precisión. Un teléfono sin mouse no lo tiene: el navegador
## entrega el dedo que se arrastra también como `pointermove`, y el motor lo convierte en un
## movimiento de mouse que no es la copia de un toque. Ahí el mouse no cuenta.
var hay_puntero_fino: Callable = _puntero_fino_de_la_web

var _avisado := false
## El navegador del teléfono entrega cada dedo que se mueve también como un movimiento del puntero,
## que no es la copia del motor: con un dedo apoyado, ese movimiento no prueba que haya un mouse.
var _dedos_apoyados: Dictionary[int, bool] = {}
var _botones_apoyados: Dictionary[int, bool] = {}
var _reacomodo_pendiente := false
var _fase: Fase = Fase.QUIETO
var _cuadros_de_aviso := 0


static func tactil_activo() -> bool:
	if _fijado_por_la_url:
		return true
	var modo := _preferido if _debug_entrada else ModoDeEntrada.Modo.AUTOMATICO
	return ModoDeEntrada.tactil_activo(modo, _ultimo_fue_un_toque)


static func cambio_de_entrada_habilitado() -> bool:
	return _debug_entrada


## Si el navegador soporta toques. Fuera de la web lo contesta el motor.
## `JavaScriptBridge.eval` devuelve un booleano como `int`, y compararlo con `true` es un error.
static func soporta_toques() -> bool:
	if not OS.has_feature("web"):
		return DisplayServer.is_touchscreen_available()
	var hay := str(
		JavaScriptBridge.eval(
			(
				"((navigator.maxTouchPoints || 0) > 0) || "
				+ "(!!window.matchMedia && window.matchMedia('(any-pointer: coarse)').matches)"
			)
		)
	)
	return hay == "1" or hay == "true"


## El modo que rige el diseño en pantalla: durante la espera del aviso y de la liberación conserva
## el diseño anterior para que ninguna pantalla se reacomode ni cambie el tema compartido antes.
static func tactil_en_pantalla() -> bool:
	return _tactil_en_pantalla if _cambiando else tactil_activo()


static func hay_entrada_apoyada() -> bool:
	return _hay_apoyado


static func cargando() -> bool:
	return _cambiando


static func suscribir_carga(oyente: Callable) -> void:
	if oyente.is_valid() and not _oyentes_de_carga.has(oyente):
		_oyentes_de_carga.append(oyente)


static func desuscribir_carga(oyente: Callable) -> void:
	_oyentes_de_carga.erase(oyente)


## Vuelve al estado de un juego recién abierto.
static func olvidar() -> void:
	_preferido = ModoDeEntrada.Modo.AUTOMATICO
	_debug_entrada = false
	_fijado_por_la_url = false
	_ultimo_fue_un_toque = false
	_cambiando = false
	_tactil_en_pantalla = false
	_hay_apoyado = false
	_oyentes_de_carga.clear()


static func _notificar_carga(activa: bool) -> void:
	_cambiando = activa
	var vigentes: Array[Callable] = []
	for oyente: Callable in _oyentes_de_carga:
		if oyente.is_valid():
			vigentes.append(oyente)
	_oyentes_de_carga = vigentes
	for oyente: Callable in vigentes:
		oyente.call(activa)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_avisado = tactil_activo()
	_tactil_en_pantalla = _avisado
	set_process(false)
	aplicar_la_prueba(PartidaDePrueba.desde_busqueda(ArranqueDePrueba.busqueda_de_la_pagina()))


func _enter_tree() -> void:
	get_window().window_input.connect(atender)


func _exit_tree() -> void:
	get_window().window_input.disconnect(atender)
	_hay_apoyado = false
	if _fase != Fase.QUIETO:
		_fase = Fase.QUIETO
		_reacomodo_pendiente = false
		_cuadros_de_aviso = 0
		_tactil_en_pantalla = tactil_activo()
		_notificar_carga(false)


## El modo elegido en Configuraciones. Sin `?debug_entrada=1` se ignora al consultar
## `tactil_activo()`, sin tocar las preferencias guardadas.
func preferir(modo: ModoDeEntrada.Modo) -> void:
	if _cambiando:
		return
	_preferido = modo
	_avisar()


## Lo que pide la URL de la build web: habilitar el cambio de entrada y/o fijar el modo táctil
## hasta recargar, sin tocar las preferencias.
func aplicar_la_prueba(prueba: PartidaDePrueba) -> void:
	if prueba == null:
		return
	if prueba.debug_entrada:
		_debug_entrada = true
	if prueba.tactil:
		_fijado_por_la_url = true
	_avisar()


## Sin foco, el levantar del dedo puede no llegar.
func _notification(que: int) -> void:
	if que in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_dedos_apoyados.clear()
		_botones_apoyados.clear()
		_hay_apoyado = false


func atender(evento: InputEvent) -> void:
	_seguir_lo_apoyado(evento)
	if _cambiando:
		if evento is InputEventScreenTouch and not evento.is_pressed():
			_soltar_lo_que_quedo_bajo_el_dedo()
		return
	if _es_un_toque(evento):
		_ultimo_fue_un_toque = true
	elif _es_mouse_o_tecla(evento):
		_ultimo_fue_un_toque = false
	_avisar()
	if evento is InputEventScreenTouch and not evento.is_pressed():
		_soltar_lo_que_quedo_bajo_el_dedo()


func _process(_delta: float) -> void:
	match _fase:
		Fase.ESPERANDO_AVISO:
			_cuadros_de_aviso += 1
			if _cuadros_de_aviso < CUADROS_ANTES_DE_REACOMODAR:
				return
			if not _reacomodo_pendiente or _hay_entrada_apoyada():
				return
			_reacomodo_pendiente = false
			_fase = Fase.CERRANDO
			_reacomodar()
		Fase.CERRANDO:
			_fase = Fase.QUIETO
			set_process(false)
			_notificar_carga(false)
		_:
			set_process(false)


func _hay_entrada_apoyada() -> bool:
	return not _dedos_apoyados.is_empty() or not _botones_apoyados.is_empty()


func _seguir_lo_apoyado(evento: InputEvent) -> void:
	if evento is InputEventScreenTouch:
		var toque := evento as InputEventScreenTouch
		if toque.pressed and not toque.canceled:
			_dedos_apoyados[toque.index] = true
		else:
			_dedos_apoyados.erase(toque.index)
		_hay_apoyado = _hay_entrada_apoyada()
	elif evento is InputEventMouseButton and evento.device != InputEvent.DEVICE_ID_EMULATION:
		var boton := evento as InputEventMouseButton
		if (
			boton.button_index
			not in [
				MOUSE_BUTTON_WHEEL_UP,
				MOUSE_BUTTON_WHEEL_DOWN,
				MOUSE_BUTTON_WHEEL_LEFT,
				MOUSE_BUTTON_WHEEL_RIGHT,
			]
		):
			if boton.pressed:
				_botones_apoyados[boton.button_index] = true
			else:
				_botones_apoyados.erase(boton.button_index)
			_hay_apoyado = _hay_entrada_apoyada()


func _reacomodar() -> void:
	_tactil_en_pantalla = _avisado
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
	if activo == _avisado or _cambiando:
		return
	_tactil_en_pantalla = _avisado
	_avisado = activo
	_reacomodo_pendiente = true
	_fase = Fase.ESPERANDO_AVISO
	_cuadros_de_aviso = 0
	_notificar_carga(true)
	modo_tactil_cambiado.emit(activo)
	set_process(true)
