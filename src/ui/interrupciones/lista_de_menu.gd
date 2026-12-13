## El contenedor distingue el gesto sobre una barra del arrastre de la lista.
## Al levantar el dedo, la lista sigue con el mismo frenado que el celular del juego.
extends ScrollContainer

var _inercia := InerciaDelArrastre.new()
var _arrastrando := false
var _lugar := 0.0


func _ready() -> void:
	scroll_started.connect(_al_arrastrar)
	get_v_scroll_bar().value_changed.connect(_al_desplazar)
	visibility_changed.connect(_detener)
	get_viewport().size_changed.connect(_detener)
	_detener()


func _al_arrastrar() -> void:
	if get_viewport_rect().size.x >= get_viewport_rect().size.y:
		return
	_inercia.detener()
	_lugar = get_v_scroll_bar().value
	_arrastrando = true
	set_process_input(true)


func _al_desplazar(valor: float) -> void:
	if _arrastrando:
		_inercia.anotar(valor - _lugar, Time.get_ticks_usec() / 1000000.0)
		_lugar = valor


func _input(evento: InputEvent) -> void:
	if evento is not InputEventMouseButton or evento.button_index != MOUSE_BUTTON_LEFT:
		return
	if evento.pressed:
		_detener()
	elif _arrastrando:
		_arrastrando = false
		# Asignar la posición termina el arrastre nativo antes de su desaceleración.
		scroll_vertical = roundi(_lugar)
		_inercia.soltar(Time.get_ticks_usec() / 1000000.0)
		set_process(_inercia.en_curso())
		set_process_input(_inercia.en_curso())


func _process(delta: float) -> void:
	_lugar += _inercia.avanzar(delta)
	get_v_scroll_bar().value = _lugar
	if not _inercia.en_curso() or absf(get_v_scroll_bar().value - _lugar) > 1.0:
		_detener()


func _detener() -> void:
	_arrastrando = false
	_inercia.detener()
	set_process(false)
	set_process_input(false)
