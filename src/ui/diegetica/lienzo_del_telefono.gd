## El lienzo de los puestos en vertical: 1080 de ancho y el alto que tenga la pantalla, así que
## ocupa la pantalla entera y no deja bandas. En apaisado es el lienzo de Manada de siempre.
##
## Las medidas salen de un teléfono de 360 de ancho, el más angosto que se considera: ahí una
## unidad del lienzo mide un tercio de punto. En uno más ancho todo queda un poco más grande.
class_name LienzoDelTelefono
extends RefCounted

const ANCHO := 1080.0
## 16 puntos: la letra más chica que se lee sin zoom.
const LETRA_DE_LECTURA := 48
const LETRA_DE_TITULO := 64
const LETRA_DESTACADA := 80
## 44 puntos: lo que un dedo acierta.
const LADO_TOCABLE := 132.0
const MARGEN := 48.0
const SEPARACION := 24.0

const _LETRA_APAISADA := &"letra_apaisada"
const _LUGAR_APAISADO := &"lugar_apaisado_del_telefono"


static func es_vertical(pantalla: Vector2) -> bool:
	return pantalla.x > 0.0 and pantalla.x < pantalla.y


## Ajusta `marco` a `pantalla` y dice si quedó en vertical.
static func ajustar(marco: Control, pantalla: Vector2) -> bool:
	if not es_vertical(pantalla):
		marco.size = LienzoDeManada.TAMANO_DEL_DISENO
		LienzoDeManada.ajustar(marco, pantalla)
		return false
	var escala := pantalla.x / ANCHO
	marco.size = Vector2(ANCHO, pantalla.y / escala)
	marco.scale = Vector2.ONE * escala
	marco.position = Vector2.ZERO
	return true


## Lo que en el lienzo de `marco` dejan libre la franja de arriba y los botones de acción, con
## los márgenes de los costados. Con un puesto abierto los botones de acción no se ven: abajo
## queda sólo el margen.
static func libre(marco: Control, pantalla: Vector2, con_botones: bool = false) -> Rect2:
	var escala := marco.scale.y
	var arriba := ControlesTactiles.franja_de_arriba(pantalla).end.y / escala + SEPARACION
	var abajo := marco.size.y - MARGEN
	if con_botones:
		abajo = ControlesTactiles.zona_libre(pantalla).end.y / escala
	return Rect2(MARGEN, arriba, marco.size.x - 2.0 * MARGEN, abajo - arriba)


## En vertical `texto` lleva `letra`; en apaisado, la que trae la escena. `propiedad` es la del
## tema: la de un `RichTextLabel` es `normal_font_size`.
static func letra(
	texto: Control, letra_vertical: int, vertical: bool, propiedad: StringName = &"font_size"
) -> void:
	if not texto.has_meta(_LETRA_APAISADA):
		if not vertical:
			return
		texto.set_meta(_LETRA_APAISADA, texto.get_theme_font_size(propiedad))
	var apaisada: int = texto.get_meta(_LETRA_APAISADA)
	texto.add_theme_font_size_override(propiedad, letra_vertical if vertical else apaisada)


## Mientras `pantalla` sea vertical, `control` ocupa `lugar`; en apaisado vuelve a donde estaba.
## `control` va anclado arriba a la izquierda. Se ubica por sus márgenes y no por su tamaño: un
## tamaño se recorta con el mínimo que el control tenía en el cuadro anterior y queda recortado.
static func colocar(control: Control, pantalla: Vector2, lugar: Rect2) -> void:
	if not control.has_meta(_LUGAR_APAISADO):
		control.set_meta(_LUGAR_APAISADO, Rect2(control.position, control.size))
	var destino: Rect2 = lugar if es_vertical(pantalla) else control.get_meta(_LUGAR_APAISADO)
	control.offset_left = destino.position.x
	control.offset_top = destino.position.y
	control.offset_right = destino.end.x
	control.offset_bottom = destino.end.y
