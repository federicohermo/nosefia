## El epílogo de un final en pantalla: la placa con su fondo, su texto y «SIGUIENTE», y el negro de
## los fundidos (BR-SHF-072 a BR-SHF-074). Dibuja lo que `RecorridoDelEpilogo` decide: cuál placa,
## cuánto negro y cuánto se ve el texto.
##
## `terminado` avisa con la pantalla del todo negra, cuando la última placa se cerró: quien lo
## escucha pone debajo la pantalla de final, y el último fundido de entrada la descubre. La
## pantalla se libera sola al terminar ese fundido. Mientras el negro cubre algo, se queda con los
## clics; con la placa a la vista los deja pasar al botón.
class_name PantallaDeEpilogo
extends CanvasLayer

signal terminado

const TEXTO_DEL_BOTON := "SIGUIENTE"

## Las medidas del diseño vertical, en píxeles de su lienzo.
const TAMANO_DEL_BOTON_VERTICAL := Vector2(992, 144)
const LETRA_DEL_BOTON_VERTICAL := 48
const LETRA_DEL_TEXTO_VERTICAL := 50
const MARGEN_DEL_TEXTO_VERTICAL := 44.0

@export var _placa: Control
@export var _fondo: TextureRect
@export var _marco: Control
@export var _lectura: TextureRect
@export var _contenido: Control
@export var _texto: Label
@export var _boton: Button
@export var _negro: ColorRect

var _recorrido: RecorridoDelEpilogo
var _a_la_vista: EpilogosDeLosFinales.Placa = null
## La letra y el margen del texto en apaisado, que son los que trae la escena.
var _letra_apaisada: int
var _margen_apaisado: float


func _ready() -> void:
	visible = false
	set_process(false)
	_boton.text = TEXTO_DEL_BOTON
	_boton.pressed.connect(_pasar_a_la_siguiente)
	_letra_apaisada = _texto.get_theme_font_size("font_size")
	_margen_apaisado = _contenido.offset_left
	LienzoDeManada.admitir_vertical(_marco)
	get_viewport().size_changed.connect(_ajustar_al_viewport)
	_ajustar_al_viewport()


## Empieza el recorrido: el fundido a negro sale de lo que haya en pantalla.
func mostrar(placas: Array[EpilogosDeLosFinales.Placa]) -> void:
	_recorrido = RecorridoDelEpilogo.new(placas)
	_recorrido.cerrado.connect(terminado.emit)
	_placa.visible = false
	visible = true
	set_process(true)
	_pintar()


func _process(delta: float) -> void:
	avanzar(minf(delta, CabeceraConSolapa.PASO_MAXIMO))


## El tiempo del epílogo. `_process` lo llama con el del cuadro, sin dejar que un cuadro largo se
## coma un fundido.
func avanzar(segundos: float) -> void:
	_recorrido.avanzar(segundos)
	_pintar()
	if _recorrido.terminado():
		visible = false
		set_process(false)
		queue_free()


func placa_a_la_vista() -> EpilogosDeLosFinales.Placa:
	return _a_la_vista


func boton() -> Button:
	return _boton


func negro() -> float:
	return _negro.color.a


func opacidad_del_texto() -> float:
	return _contenido.modulate.a


func _pasar_a_la_siguiente() -> void:
	_recorrido.siguiente()


func _pintar() -> void:
	var placa := _recorrido.placa()
	if placa != _a_la_vista:
		_a_la_vista = placa
		_placa.visible = placa != null
		if placa != null:
			_fondo.texture = placa.fondo
			_texto.text = placa.texto
			_boton.grab_focus(true)
	_contenido.modulate.a = _recorrido.opacidad_del_texto()
	var oscuridad := _recorrido.negro()
	_negro.color.a = oscuridad
	_negro.mouse_filter = (
		Control.MOUSE_FILTER_STOP if oscuridad > 0.0 else Control.MOUSE_FILTER_IGNORE
	)


## Acomoda el marco en `disponible`. La franja de lectura sale del marco hasta los dos bordes: con
## una ventana más ancha que el diseño, la sombra no se corta a los costados.
func ajustar_a(disponible: Vector2) -> void:
	LienzoDeManada.ajustar_lectura(_marco, disponible)
	var diseno := LienzoDeManada.tamano_del_diseno(disponible)
	var vertical := diseno == LienzoDeManada.TAMANO_VERTICAL
	_contenido.anchor_top = 0 if vertical else 0.5
	_contenido.anchor_bottom = 1 if vertical else 0.5
	_contenido.offset_top = maxf(254.0, _marco.size.y * 0.42) if vertical else -240.0
	_contenido.offset_bottom = -44.0 if vertical else 300.0
	_texto.size_flags_vertical = Control.SIZE_EXPAND_FILL if vertical else Control.SIZE_FILL
	_texto.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_LEFT if vertical else HORIZONTAL_ALIGNMENT_CENTER
	)
	_texto.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM if vertical else VERTICAL_ALIGNMENT_CENTER
	_lectura.anchor_top = 0.28 if vertical else 0.5
	_lectura.anchor_bottom = 1.0 if vertical else 0.5
	_lectura.offset_top = 0.0 if vertical else -350.0
	_lectura.offset_bottom = 380.0 if vertical else 410.0
	var margen := MARGEN_DEL_TEXTO_VERTICAL if vertical else _margen_apaisado
	_contenido.offset_left = margen
	_contenido.offset_right = -margen
	_texto.add_theme_font_size_override(
		"font_size", LETRA_DEL_TEXTO_VERTICAL if vertical else _letra_apaisada
	)
	LienzoDeManada.agrandar_en_vertical(
		_boton, disponible, TAMANO_DEL_BOTON_VERTICAL, LETRA_DEL_BOTON_VERTICAL
	)
	_lectura.offset_left = -_marco.position.x / _marco.scale.x
	_lectura.offset_right = (disponible.x - _marco.position.x) / _marco.scale.x


func _ajustar_al_viewport() -> void:
	ajustar_a(get_viewport().get_visible_rect().size)
