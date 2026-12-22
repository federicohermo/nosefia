## El margen izquierdo de un título en modo táctil: la X de salida va sobre las pantallas, así que
## el texto que taparía se corre lo justo para quedar a su derecha.
class_name MargenDeLaSalida
extends Node

## Lo que queda entre la X y el texto, en unidades del lienzo del título.
const AIRE := 24.0

var _titulo: Label
var _fondo: Control
var _margen: float = 0.0


## `fondo` es el dibujo que enmarca al texto, hermano del título: se achica desde la izquierda lo
## mismo que el texto se corre.
static func poner_en(titulo: Label, fondo: Control = null) -> void:
	var margen := MargenDeLaSalida.new()
	margen._titulo = titulo
	margen._fondo = fondo
	titulo.add_child(margen)


## Por cuadro: el título se mueve con la ventana y con la pantalla conjunta, y el modo cambia
## con la pantalla ya abierta.
func _process(_delta: float) -> void:
	var margen := _lo_que_tapa_la_x()
	if margen == _margen:
		return
	_margen = margen
	_correr_el_fondo()
	if margen == 0.0:
		_titulo.remove_theme_stylebox_override(&"normal")
		return
	var estilo := StyleBoxEmpty.new()
	estilo.content_margin_left = margen
	_titulo.add_theme_stylebox_override(&"normal", estilo)


## El margen no mueve el borde izquierdo ni cambia el alto, así que no realimenta la cuenta.
func _lo_que_tapa_la_x() -> float:
	if not DetectorDeModoDeEntrada.tactil_en_pantalla() or not _titulo.is_visible_in_tree():
		return 0.0
	var salida := ControlesTactiles.zona_de_la_salida(_titulo.get_viewport_rect().size)
	var en_pantalla := _titulo.get_global_transform_with_canvas()
	var lugar := en_pantalla * Rect2(Vector2.ZERO, _titulo.size)
	if not lugar.intersects(salida):
		return 0.0
	return (salida.end.x - lugar.position.x) / en_pantalla.get_scale().x + AIRE


## Con la escala y el pivote, y no con la posición: ésas las escribe el reacomodo en vertical.
func _correr_el_fondo() -> void:
	if _fondo == null:
		return
	_fondo.pivot_offset = Vector2(_fondo.size.x, 0.0)
	_fondo.scale.x = 1.0 - _margen / _fondo.size.x
