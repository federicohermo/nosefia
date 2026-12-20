## Ventana de lectura. La hoja conserva su ancho y puede crecer más que el área visible.
##
## Mientras queda hoja más abajo, el pie de la ventana se funde con `fondo`: es la seña de que
## sigue. Con la hoja ya subida, el borde de arriba se funde igual, y no corta un renglón seco.
extends Control

## El dedo se levantó, a `recorrido` de donde se apoyó.
signal soltado(recorrido: Vector2)

const Inercia := preload("res://src/dominio/investigacion/inercia_del_arrastre.gd")
const ALTO_DEL_FUNDIDO := 160.0

var hoja: Control:
	set(nueva):
		hoja = nueva
		hoja.resized.connect(_sombrear)
var fondo := Color.BLACK:
	set(nuevo):
		fondo = nuevo
		_degrade.set_color(0, Color(fondo, 0.0))
		_degrade.set_color(1, fondo)
## Lo que miden los fundidos de arriba y de abajo. Una ventana baja los achica para no tapar lo que
## se lee.
var alto_del_fundido := ALTO_DEL_FUNDIDO:
	set(nuevo):
		alto_del_fundido = nuevo
		_sombrear()
var _dedo := -1
var _apoyo := Vector2.ZERO
var _inercia := Inercia.new()
var _degrade := Gradient.new()
var _arriba: TextureRect
var _abajo: TextureRect


func _init() -> void:
	_arriba = _fundido(Vector2(0, 1), Vector2.ZERO)
	_abajo = _fundido(Vector2.ZERO, Vector2(0, 1))
	clip_contents = true
	set_process(false)
	fondo = Color.BLACK
	resized.connect(_sombrear)


func _fundido(desde: Vector2, hasta: Vector2) -> TextureRect:
	var degrade := GradientTexture2D.new()
	degrade.gradient = _degrade
	degrade.fill_from = desde
	degrade.fill_to = hasta
	degrade.width = 4
	degrade.height = 64
	var fundido := TextureRect.new()
	fundido.texture = degrade
	fundido.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundido.stretch_mode = TextureRect.STRETCH_SCALE
	fundido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundido.visible = false
	add_child(fundido)
	return fundido


func volver_al_inicio() -> void:
	_dedo = -1
	_inercia.detener()
	set_process(false)
	hoja.position.y = 0.0
	_sombrear()


## Si queda hoja debajo del borde inferior.
func sigue_abajo() -> bool:
	return hoja != null and hoja.position.y + hoja.size.y > size.y + 1.0


func _gui_input(evento: InputEvent) -> void:
	if hoja == null:
		return
	var ahora := Time.get_ticks_usec() / 1000000.0
	if evento is InputEventScreenTouch:
		var toque := evento as InputEventScreenTouch
		if toque.pressed and _dedo == -1:
			_dedo = toque.index
			_apoyo = toque.position
			_inercia.detener()
		elif not toque.pressed and toque.index == _dedo:
			_dedo = -1
			_inercia.soltar(ahora)
			set_process(not toque.canceled and _inercia.en_curso())
			if not toque.canceled:
				soltado.emit(toque.position - _apoyo)
		accept_event()
	elif evento is InputEventScreenDrag and evento.index == _dedo:
		var paso := (evento as InputEventScreenDrag).relative.y
		_mover(paso)
		_inercia.anotar(paso, ahora)
		accept_event()
	elif evento is InputEventMouseButton and evento.pressed:
		if evento.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_mover(96.0 if evento.button_index == MOUSE_BUTTON_WHEEL_UP else -96.0)
			accept_event()


func _process(delta: float) -> void:
	_mover(_inercia.avanzar(delta))
	set_process(_inercia.en_curso())


func _mover(paso: float) -> void:
	hoja.position.y = clampf(hoja.position.y + paso, minf(0, size.y - hoja.size.y), 0)
	_sombrear()


func _sombrear() -> void:
	if hoja == null:
		return
	_abajo.visible = sigue_abajo()
	_abajo.position = Vector2(0, size.y - alto_del_fundido)
	_arriba.visible = hoja.position.y < -1.0
	for fundido: TextureRect in [_arriba, _abajo]:
		fundido.size = Vector2(size.x, alto_del_fundido)
		move_child(fundido, -1)
