## Pide una escena en otro hilo y avisa cuando está lista o cuando falló.
##
## Cada pedido termina en una sola señal: `lista` o `fallo`. Un pedido con la carga en curso no
## arranca otra.
class_name CargaEnSegundoPlano
extends Node

signal lista(escena: PackedScene)
signal fallo

const INTERVALO_CONSULTA_WEB_USEC := 250000

## Lo que ya se cargó, por ruta. Es de la clase y no del nodo: el menú muere al entrar al almacén,
## con él la última referencia a la escena, y el motor la descarta. Volver al menú la cargaría
## entera otra vez.
static var _cargadas: Dictionary[String, PackedScene] = {}

var _ruta := ""
var _progreso := 0.0
var _estado_web := -1
var _progreso_web := -1.0
var _ultima_consulta_web_usec := -1
var _oculta_web := false
var _en_la_web := OS.has_feature("web")
var _ahora_usec: Callable = Time.get_ticks_usec
var _leer_oculta_web: Callable = _consultar_oculta_web
var _evaluar_js_web: Callable = _evaluar_js_web_nativo


func _init() -> void:
	set_process(false)


## El motor guarda cada pedido hasta que alguien retira la escena. Si el nodo muere antes, la
## retira acá: sin eso, la carga sigue en otro hilo mientras el juego se cierra.
func _notification(que: int) -> void:
	if que == NOTIFICATION_PREDELETE and not _ruta.is_empty() and not _cargadas.has(_ruta):
		ResourceLoader.load_threaded_get(_ruta)


func pedir(ruta: String) -> void:
	if not _ruta.is_empty():
		return
	_ruta = ruta
	_estado_web = -1
	_progreso_web = -1.0
	_ultima_consulta_web_usec = -1
	_oculta_web = false
	if _cargadas.has(ruta):
		_progreso = 1.0
		_entregar_la_cargada.call_deferred()
		return
	_progreso = 0.0
	if ResourceLoader.load_threaded_request(ruta, "PackedScene") != OK:
		_terminar()
		fallo.emit.call_deferred()
		return
	set_process(true)


func progreso() -> float:
	return _progreso


func _process(_delta: float) -> void:
	var avance: Array = []
	var estado := ResourceLoader.load_threaded_get_status(_ruta, avance)
	if estado == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		if not avance.is_empty():
			_registrar_progreso(float(avance[0]))
		_publicar_consulta_web(estado, _progreso)
		return
	var valor_final := 1.0 if estado == ResourceLoader.THREAD_LOAD_LOADED else _progreso
	_publicar_consulta_web(estado, valor_final)
	var escena := (
		ResourceLoader.load_threaded_get(_ruta) as PackedScene
		if estado in [ResourceLoader.THREAD_LOAD_LOADED, ResourceLoader.THREAD_LOAD_FAILED]
		else null
	)
	var ruta := _ruta
	_terminar()
	if escena == null:
		fallo.emit()
		return
	_cargadas[ruta] = escena
	_progreso = 1.0
	lista.emit(escena)


## Diferida como las señales de una carga de verdad: quien pide conecta después de pedir.
func _entregar_la_cargada() -> void:
	var escena := _cargadas[_ruta]
	_terminar()
	lista.emit(escena)


func _registrar_progreso(valor: float) -> void:
	_progreso = maxf(_progreso, valor)


func _publicar_consulta_web(estado: int, progreso_actual: float) -> void:
	if not _en_la_web:
		return
	var ahora := int(_ahora_usec.call())
	var oculta := bool(_leer_oculta_web.call())
	var cambio_visibilidad := _ultima_consulta_web_usec >= 0 and oculta != _oculta_web
	var cambio := estado != _estado_web or absf(progreso_actual - _progreso_web) >= 0.005
	var vencio := (
		_ultima_consulta_web_usec < 0
		or ahora - _ultima_consulta_web_usec >= INTERVALO_CONSULTA_WEB_USEC
	)
	if not cambio and not vencio and not cambio_visibilidad:
		return
	_estado_web = estado
	_progreso_web = progreso_actual
	_ultima_consulta_web_usec = ahora
	_oculta_web = oculta
	_evaluar_js_web.call(
		(
			(
				"window.__cargaEstado={estado:%d,progreso:%.4f,hidden:document.hidden};"
				+ "window.__registrarConsultaCarga?.(%.4f,%d)"
			)
			% [estado, progreso_actual, progreso_actual, estado]
		)
	)


func _consultar_oculta_web() -> bool:
	return bool(JavaScriptBridge.eval("Boolean(document.hidden)"))


func _evaluar_js_web_nativo(codigo: String) -> void:
	JavaScriptBridge.eval(codigo)


func _terminar() -> void:
	_ruta = ""
	set_process(false)
