## El lienzo vertical de todas las pantallas: menús, lecturas, puestos y celular. Ocupa el área
## segura entera y no deja bandas. En apaisado es el lienzo de Manada de siempre.
##
## Es la única escala de la interfaz en vertical. Una unidad del lienzo mide un tercio de punto, así
## que una medida de acá mide lo mismo en todo teléfono donde entra `ANCHO`; en uno más angosto el
## lienzo se achica entero. Un teléfono más ancho tiene un lienzo más ancho, no letras más grandes.
## Las medidas de abajo son las de todas las pantallas: ninguna trae las suyas.
class_name LienzoDelTelefono
extends RefCounted

const UNIDADES_POR_PUNTO := 3.0
## Lo más angosto que es el lienzo: el ancho de un teléfono de 360 puntos. En uno más angosto el
## lienzo se achica entero, para que entre.
const ANCHO := 1080.0
## 16 puntos: la letra más chica que se lee sin zoom.
const LETRA_DE_LECTURA := 48
const LETRA_DE_TITULO := 64
const LETRA_DESTACADA := 80
## 44 puntos: lo que un dedo acierta.
const LADO_TOCABLE := 132.0
const MARGEN := 48.0
const SEPARACION := 24.0
## 24 puntos: lo que queda libre arriba y abajo de los menús y las lecturas, para que no toquen
## los bordes del dispositivo.
const AIRE := 72.0

const _LETRA_APAISADA := &"letra_apaisada"
const _LUGAR_APAISADO := &"lugar_apaisado_del_telefono"


static func es_vertical(pantalla: Vector2) -> bool:
	return pantalla.x > 0.0 and pantalla.x < pantalla.y


## Ajusta `marco` al área segura de `pantalla` y dice si quedó en vertical.
static func ajustar(marco: Control, pantalla: Vector2) -> bool:
	if not es_vertical(pantalla):
		marco.size = LienzoDeManada.TAMANO_DEL_DISENO
		LienzoDeManada.ajustar(marco, pantalla)
		return false
	var segura := LienzoDeManada.area_segura(pantalla)
	var escala := escala_en(pantalla)
	marco.size = segura.size / escala
	marco.scale = Vector2.ONE * escala
	marco.position = segura.position
	return true


## Los píxeles de `pantalla` que ocupa una unidad del lienzo vertical.
static func escala_en(pantalla: Vector2) -> float:
	var segura := LienzoDeManada.area_segura(pantalla)
	var por_punto := AreaSegura.pixeles_por_punto(pantalla) / UNIDADES_POR_PUNTO
	return minf(por_punto, segura.size.x / ANCHO)


## Lo que en el lienzo de `marco` dejan libre la franja de arriba y los botones de acción, con
## los márgenes de los costados. Con un puesto abierto los botones de acción no se ven: abajo
## queda sólo el margen.
static func libre(marco: Control, pantalla: Vector2, con_botones: bool = false) -> Rect2:
	var escala := marco.scale.y
	var franja := ControlesTactiles.franja_con_los_avisos(pantalla).end.y
	var arriba := (franja - marco.position.y) / escala + SEPARACION
	var abajo := marco.size.y - MARGEN
	if con_botones:
		abajo = (ControlesTactiles.zona_libre(pantalla).end.y - marco.position.y) / escala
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
		# De los offsets de la escena y no del tamaño: un texto con autoajuste lo estira antes de
		# que el contenedor mida.
		var desde := Vector2(control.offset_left, control.offset_top)
		var hasta := Vector2(control.offset_right, control.offset_bottom)
		control.set_meta(_LUGAR_APAISADO, Rect2(desde, hasta - desde))
	var destino: Rect2 = lugar if es_vertical(pantalla) else control.get_meta(_LUGAR_APAISADO)
	control.offset_left = destino.position.x
	control.offset_top = destino.position.y
	control.offset_right = destino.end.x
	control.offset_bottom = destino.end.y
