## La línea de `cabecera.svg`, con la solapa del tamaño de lo que lleva adentro. La imagen trae la
## solapa fija para un título corto, y uno largo se le salía por el costado.
##
## Dada vuelta es el pie: la solapa cuelga abajo a la derecha y se ensancha hacia la izquierda.
## No se hace más honda: lo que lleva adentro puede sobresalir por abajo. Lo que queda entero fuera
## de la línea, como VOLVER arriba del pie en vertical, no la ensancha.
##
## Al aparecer, la solapa crece o se achica desde la última que se ocultó en ese mismo lugar:
## pasar de una pantalla a la otra, de ida y de vuelta, no la hace saltar. Las pantallas que se
## turnan ponen sus líneas en el mismo lugar del lienzo, y por eso alcanza con recordar el cierre.
class_name CabeceraConSolapa
extends Control

const COLOR := Color("f0f4d1")
const GROSOR := 2.0
## Lo que la solapa pasa de lo que lleva adentro, en píxeles.
const AIRE := 32.0
## Lo que mide `cabecera.svg`: los puntos de abajo están en sus unidades.
const ANCHO := 1713.59
const ALTO := 70.3058
## La altura de la línea larga, en las unidades de `cabecera.svg`.
const Y_DE_LA_LINEA := 48.5
const CHAFLAN_IZQUIERDO := 35.292
const CHAFLAN_DERECHO := 1713.0 - 1684.42
const BORDE_DERECHO := 1713.0
const CIERRE_BASE := 282.61
## Cuánto tarda la solapa en crecer, en segundos.
const DURACION := 0.25
## El paso más largo que se le cuenta a un cuadro. El cuadro que abre una pantalla tarda, y con
## el tiempo entero se comía la animación de un salto.
const PASO_MAXIMO := 1.0 / 30.0

## El cierre de la última solapa que se ocultó, arriba y abajo. Es de todo el proceso: la que se
## oculta es de otra pantalla.
static var _ultimos_cierres: Dictionary[bool, float] = {}

@export var contenido: Control
@export var volteada := false
@export var animar := true

## El ancho con que `_draw` trazó la línea, en las unidades de la cabecera.
var ancho_trazado := NAN
## De 0, el cierre de la solapa anterior, a 1, el que pide el ancho de lo que lleva adentro.
var avance := 1.0:
	set(valor):
		avance = valor
		queue_redraw()

var _transcurrido := DURACION
## Si se veía en el último aviso. Una pantalla oculta recibe avisos igual —su capa, su marco—, y
## sin esto una solapa que ya estaba oculta pisaba el cierre que acababa de anotar otra.
var _a_la_vista := false
var _desde := NAN
var _cierre_dibujado := NAN


## Desplazamiento horizontal del chaflán izquierdo (o derecho, espejada) para un `alto` dado.
static func margen_del_chaflan(alto: float) -> float:
	return CHAFLAN_IZQUIERDO * alto / ALTO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if contenido != null:
		contenido.minimum_size_changed.connect(queue_redraw)
		contenido.resized.connect(queue_redraw)
	set_process(false)
	_a_la_vista = is_visible_in_tree()
	visibility_changed.connect(_al_cambiar_la_visibilidad)
	var capa := get_canvas_layer_node()
	if capa != null:
		capa.visibility_changed.connect(_al_cambiar_la_visibilidad)


func _al_cambiar_la_visibilidad() -> void:
	if is_visible_in_tree() == _a_la_vista:
		return
	_a_la_vista = is_visible_in_tree()
	if not animar:
		return
	if not _a_la_vista:
		if not is_nan(_cierre_dibujado):
			_ultimos_cierres[volteada] = _cierre_dibujado
		return
	_desde = _ultimos_cierres.get(volteada, NAN)
	_transcurrido = 0.0
	avance = 0.0
	set_process(true)


## Frena al llegar: la curva es la de un cúbico que sale rápido.
func _process(delta: float) -> void:
	_transcurrido = minf(_transcurrido + minf(delta, PASO_MAXIMO), DURACION)
	avance = 1.0 - pow(1.0 - _transcurrido / DURACION, 3.0)
	if _transcurrido >= DURACION:
		set_process(false)


## El ancho de la línea, en las unidades de la cabecera. Nunca menos de un píxel de la pantalla:
## más fina, en un teléfono se pierde a tramos y de la solapa queda sólo la diagonal.
func _grosor() -> float:
	var escala := get_global_transform_with_canvas().get_scale().abs()
	var menor := minf(escala.x, escala.y)
	return maxf(GROSOR, 1.0 / menor) if menor > 0.0 else GROSOR


## Los mismos puntos que el SVG, pero con los chaflanes escalados por el alto para no estirarse en
## marcos anchos. El cierre de la solapa sale de lo que lleva adentro: la de la imagen, si no lleva
## nada, o lo que haga falta para que entre. Se dibuja derecha y, si va dada vuelta, se espeja.
##
## Lo que sobresale tapa el borde de la solapa: ese tramo no se dibuja, porque el relleno del botón
## es translúcido y la línea se vería cruzándolo.
func _draw() -> void:
	ancho_trazado = _grosor()
	var escala_y := size.y / ALTO
	var x_izq := 1.0 * escala_y
	var x_chaflan_izq := CHAFLAN_IZQUIERDO * escala_y
	var x_der := size.x - (ANCHO - BORDE_DERECHO) * escala_y
	var x_antes_der := x_der - CHAFLAN_DERECHO * escala_y
	var cierre := CIERRE_BASE * escala_y
	var desde := cierre if is_nan(_desde) else _desde
	var borde := 1.0 * escala_y
	var tapado := Vector2(INF, INF)
	if contenido != null:
		var caja := Rect2(contenido.position - position, contenido.size)
		if volteada:
			caja = Rect2(size - caja.end, caja.size)
		else:
			caja.size.x = contenido.get_minimum_size().x
		if caja.end.y > 0.0 and caja.position.y < size.y:
			cierre = maxf(cierre, caja.end.x + AIRE)
		if caja.position.y < borde and caja.end.y > borde:
			tapado = Vector2(caja.position.x, caja.end.x)
	cierre = clampf(lerpf(desde, cierre, avance), x_chaflan_izq, maxf(x_chaflan_izq, x_antes_der))
	_cierre_dibujado = cierre
	if volteada:
		draw_set_transform(size, 0.0, -Vector2.ONE)
	var antes := PackedVector2Array(
		[
			Vector2(x_izq, 70.0 * escala_y),
			Vector2(x_izq, Y_DE_LA_LINEA * escala_y),
			Vector2(x_chaflan_izq, borde),
		]
	)
	var despues := PackedVector2Array(
		[
			Vector2(cierre, borde),
			Vector2(cierre, Y_DE_LA_LINEA * escala_y),
			Vector2(x_antes_der, Y_DE_LA_LINEA * escala_y),
			Vector2(x_der, 69.5 * escala_y),
		]
	)
	if tapado.x < cierre:
		antes.append(Vector2(tapado.x, borde))
		despues.insert(0, Vector2(minf(tapado.y, cierre), borde))
		draw_polyline(antes, COLOR, ancho_trazado)
		draw_polyline(despues, COLOR, ancho_trazado)
		return
	antes.append_array(despues)
	draw_polyline(antes, COLOR, ancho_trazado)
