## Aviso a pantalla completa mientras cambia el modo de entrada y se reacomodan las pantallas.
## Reusa la letra y los tres puntos que laten de `PantallaDeCarga`, sin tocar el tema compartido
## ni pedir un reacomodo propio que agrave la traba.
class_name AvisoDeCargaDeEntrada
extends CanvasLayer

const TEXTO := "CARGANDO LA NUEVA ENTRADA"
## Encima de todas las pantallas y avisos del juego, debajo de la zona segura simulada.
const CAPA := 20
const TEMA := preload("res://assets/ui/manada/tema.tres")
const COLOR_DEL_FONDO := Color(0, 0, 0, 1)
const COLOR_DEL_FONDO_TRANSPARENTE := Color(0, 0, 0, 0)
const COLOR_DEL_PUNTO_RESPALDO := Color(0.847059, 0.705882, 0.407843, 1)
const MARGEN_HORIZONTAL := 32.0
const LETRA_MINIMA := 22.0
const LETRA_MAXIMA := 38.0
const PROPORCION_DE_LETRA := 0.035

var _fondo: ColorRect
var _texto: Label
var _puntos: Array[ColorRect] = []
var _tiempo_del_latido := 0.0
var _pantalla_anterior := Vector2.ZERO
var _clave_del_latido: Array = []
var _inicio_del_latido := Vector2.ZERO
var _lado_del_latido := 0.0
var _fondo_transparente := false
var _area_libre := Rect2()
var _area_anterior := Rect2()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = CAPA
	visible = false


func _ready() -> void:
	_fondo = ColorRect.new()
	_fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fondo.color = COLOR_DEL_FONDO_TRANSPARENTE if _fondo_transparente else COLOR_DEL_FONDO
	_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fondo.theme = TEMA
	add_child(_fondo)

	_texto = Label.new()
	_texto.text = TEXTO
	_texto.theme_type_variation = &"TextoDeCarga"
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_texto.autowrap_mode = TextServer.AUTOWRAP_OFF
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fondo.add_child(_texto)

	var color_del_punto := _color_del_punto()
	for _indice: int in range(3):
		var punto := ColorRect.new()
		punto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		punto.color = color_del_punto
		_texto.add_child(punto)
		_puntos.append(punto)

	set_process(false)
	_al_cambiar_la_carga(DetectorDeModoDeEntrada.cargando())


func _enter_tree() -> void:
	DetectorDeModoDeEntrada.suscribir_carga(_al_cambiar_la_carga)
	if _texto != null:
		_al_cambiar_la_carga(DetectorDeModoDeEntrada.cargando())


func _exit_tree() -> void:
	DetectorDeModoDeEntrada.desuscribir_carga(_al_cambiar_la_carga)


func texto() -> String:
	return _texto.text if _texto != null else TEXTO


func configurar_fondo(transparente: bool, area: Rect2 = Rect2()) -> void:
	_fondo_transparente = transparente
	_area_libre = area if transparente else Rect2()
	if _fondo != null:
		_fondo.color = COLOR_DEL_FONDO_TRANSPARENTE if _fondo_transparente else COLOR_DEL_FONDO
	if visible:
		_acomodar()
		_latir()


func mostrar() -> void:
	_tiempo_del_latido = 0.0
	_clave_del_latido = []
	_pantalla_anterior = Vector2.ZERO
	_area_anterior = Rect2()
	if _fondo != null:
		_fondo.color = COLOR_DEL_FONDO_TRANSPARENTE if _fondo_transparente else COLOR_DEL_FONDO
		_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_acomodar()
	visible = true
	set_process(true)
	_latir()


func ocultar() -> void:
	visible = false
	if _texto != null:
		_texto.autowrap_mode = TextServer.AUTOWRAP_OFF
	if _fondo != null:
		_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func _al_cambiar_la_carga(activa: bool) -> void:
	if activa:
		mostrar()
	else:
		ocultar()


func _process(delta: float) -> void:
	_tiempo_del_latido += delta
	if _fondo != null and not DetectorDeModoDeEntrada.hay_entrada_apoyada():
		_fondo.mouse_filter = Control.MOUSE_FILTER_STOP
	var pantalla := get_viewport().get_visible_rect().size
	if pantalla != _pantalla_anterior or _area_libre != _area_anterior:
		_acomodar()
	_latir()


func _acomodar() -> void:
	if not is_inside_tree() or _texto == null:
		return
	var pantalla := get_viewport().get_visible_rect().size
	_pantalla_anterior = pantalla
	_area_anterior = _area_libre
	var letra := roundi(
		clampf(minf(pantalla.x, pantalla.y) * PROPORCION_DE_LETRA, LETRA_MINIMA, LETRA_MAXIMA)
	)
	_texto.add_theme_font_size_override(&"font_size", letra)
	var destino := Rect2(
		Vector2(MARGEN_HORIZONTAL, 0.0),
		Vector2(maxf(0.0, pantalla.x - 2.0 * MARGEN_HORIZONTAL), pantalla.y)
	)
	if _fondo_transparente and _area_libre.has_area():
		destino = _area_libre
	_texto.autowrap_mode = TextServer.AUTOWRAP_OFF
	_texto.position = destino.position
	_texto.size = destino.size
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_clave_del_latido = []


func _latir() -> void:
	if _texto == null or _puntos.is_empty():
		return
	var letra := _texto.get_theme_font_size(&"font_size")
	var fuente := _texto.get_theme_font(&"font")
	var interlineado := _texto.get_theme_constant(&"line_spacing")
	var clave: Array = [_texto.text, _texto.size, fuente, letra, interlineado]
	if clave != _clave_del_latido:
		var lado := letra * PantallaDeCarga.LADO_DEL_PUNTO
		var ancho_puntos := (_puntos.size() - 1) * lado * 1.6 + lado
		var parrafo := TextParagraph.new()
		parrafo.alignment = HORIZONTAL_ALIGNMENT_CENTER
		parrafo.break_flags = (
			TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		)
		parrafo.width = _texto.size.x if _texto.size.x > 0.0 else -1.0
		parrafo.add_string(_texto.text, fuente, letra)
		var renglones := parrafo.get_line_count()
		if renglones == 0:
			return
		var ultimo := renglones - 1
		var alto_texto := 0.0
		for indice: int in renglones:
			if indice > 0:
				alto_texto += interlineado
			alto_texto += parrafo.get_line_size(indice).y
		var y_ultimo := (_texto.size.y - alto_texto) / 2.0
		for indice: int in ultimo:
			y_ultimo += parrafo.get_line_size(indice).y + interlineado
		var tamano_ultimo := parrafo.get_line_size(ultimo)
		var fin_del_ultimo := (_texto.size.x + tamano_ultimo.x) / 2.0
		var base := y_ultimo + parrafo.get_line_ascent(ultimo) - lado
		var inicio := Vector2(fin_del_ultimo + lado * 0.6, base - lado / 2.0)
		if inicio.x + ancho_puntos > _texto.size.x:
			inicio = Vector2(
				maxf(0.0, (_texto.size.x - ancho_puntos) / 2.0),
				y_ultimo + tamano_ultimo.y + lado * 0.4
			)
		_clave_del_latido = clave
		_inicio_del_latido = inicio
		_lado_del_latido = lado
	PantallaDeCarga.hacer_latir(_puntos, _inicio_del_latido, _lado_del_latido, _tiempo_del_latido)


static func _color_del_punto() -> Color:
	var relleno := TEMA.get_stylebox(&"fill", &"BarraDeCarga") as StyleBoxFlat
	return relleno.bg_color if relleno != null else COLOR_DEL_PUNTO_RESPALDO
