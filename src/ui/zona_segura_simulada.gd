## Pinta translúcido lo que queda fuera del área segura simulada con `?zona_segura=`, para ver en
## un navegador de escritorio qué tapan la isla y el indicador de inicio de un teléfono.
##
## Cuelga de la raíz del árbol, por encima de todas las capas, y sobrevive al pasar del menú al
## almacén.
class_name ZonaSeguraSimulada
extends CanvasLayer

const NOMBRE := &"ZonaSeguraSimulada"
const CAPA := 128
const COLOR := Color(1.0, 0.1, 0.4, 0.35)

var _lienzo: Control


## La agrega una sola vez por carga de la página.
static func mostrar_en(arbol: SceneTree) -> void:
	if arbol.root.has_node(NodePath(NOMBRE)):
		return
	var zona := ZonaSeguraSimulada.new()
	zona.name = NOMBRE
	arbol.root.add_child.call_deferred(zona)


func _ready() -> void:
	layer = CAPA
	_lienzo = Control.new()
	_lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lienzo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lienzo.draw.connect(_dibujar)
	add_child(_lienzo)
	get_viewport().size_changed.connect(_lienzo.queue_redraw)


func _dibujar() -> void:
	var pantalla := _lienzo.get_viewport_rect().size
	var segura := LienzoDeManada.area_segura(pantalla)
	_lienzo.draw_rect(Rect2(0, 0, pantalla.x, segura.position.y), COLOR)
	_lienzo.draw_rect(Rect2(0, segura.end.y, pantalla.x, pantalla.y - segura.end.y), COLOR)
	_lienzo.draw_rect(Rect2(0, segura.position.y, segura.position.x, segura.size.y), COLOR)
	_lienzo.draw_rect(
		Rect2(segura.end.x, segura.position.y, pantalla.x - segura.end.x, segura.size.y), COLOR
	)
