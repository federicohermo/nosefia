## La pantalla «Cargando»: dibuja el progreso que le pasan y qué se está cargando.
class_name PantallaDeCarga
extends Control

enum Presentacion { INICIAL, ENTRE_NOCHES }

## En la web los puntos los dibuja `html/head_include`, pegados a la palabra.
const TEXTO_EN_LA_WEB := "CARGANDO"
const TEXTO := "CARGANDO..."
const LEYENDO := "Leyendo el local: %d %%"
const PREPARANDO := "Preparando el local: %d de %d"
const COMPILANDO := "Compilando sombreadores: quedan %d"
const ENTRANDO := "Entrando al local"
## El lado de cada punto, en proporción a la letra.
const LADO_DEL_PUNTO := 0.2
const DURACION_DEL_LATIDO := 0.9
const DESFASE_DEL_PUNTO := 0.15
const TAMANO_DE_LA_BARRA_VERTICAL := Vector2(972, 44)
const SEPARACION_VERTICAL := 36

@export var presentacion: Presentacion = Presentacion.INICIAL
@export var _marco: Control
@export var _centro: Control
@export var _barra: ProgressBar
@export var _texto: Label
@export var _detalle: Label
@export var _fondo: Control
@export var _adornos: Array[Control]
## El logo llena el alto que el vertical le sobra a la carga del arranque.
@export var _marca: Control

var _en_la_web := OS.has_feature("web")
var _ubicacion_de_los_puntos := ""
var _ubicacion_de_la_barra := ""
var _progreso_web := -1.0
var _puntos: Array[ColorRect] = []
var _tiempo_del_latido := 0.0


func _notification(que: int) -> void:
	if que == NOTIFICATION_RESIZED:
		_acomodar()


func _ready() -> void:
	visible = false
	_texto.text = TEXTO_EN_LA_WEB if _en_la_web else TEXTO
	_detalle.text = ""
	if presentacion == Presentacion.ENTRE_NOCHES:
		_fondo.hide()
		for adorno: Control in _adornos:
			adorno.hide()
		_detalle.hide()
		if not _en_la_web:
			_texto.visible_characters = TEXTO_EN_LA_WEB.length()
			var relleno: StyleBoxFlat = _barra.get_theme_stylebox("fill")
			for indice: int in range(3):
				var punto := ColorRect.new()
				punto.mouse_filter = Control.MOUSE_FILTER_IGNORE
				punto.color = relleno.bg_color
				_texto.add_child(punto)
				_puntos.append(punto)
	LienzoDeManada.admitir_diseno_tactil(_marco)
	get_viewport().size_changed.connect(_acomodar)
	_acomodar()
	set_process(false)


func mostrar() -> void:
	_barra.value = _barra.min_value
	_progreso_web = 0.0
	_ubicacion_de_los_puntos = ""
	_ubicacion_de_la_barra = ""
	visible = true
	_tiempo_del_latido = 0.0
	if _en_la_web:
		JavaScriptBridge.eval("window.pintarBarraCarga?.(0,true)")
	_latir(true)
	set_process(_en_la_web or not _puntos.is_empty())


func ocultar() -> void:
	visible = false
	_latir(false)
	set_process(false)


func _exit_tree() -> void:
	_latir(false)


func pintar(progreso: float) -> void:
	_barra.value = maxf(_barra.value, progreso)
	if (
		_en_la_web
		and (
			absf(_barra.value - _progreso_web) >= 0.002
			or (_barra.value >= _barra.max_value and _progreso_web < _barra.max_value)
		)
	):
		_progreso_web = _barra.value
		JavaScriptBridge.eval("window.pintarBarraCarga?.(%.4f,false)" % _progreso_web)


func progreso() -> float:
	return _barra.value


func contar_lectura(progreso: float) -> void:
	_detalle.text = LEYENDO % roundi(progreso * 100.0)


func contar_preparacion(hechos: int, total: int) -> void:
	_detalle.text = PREPARANDO % [hechos, total]


func contar_compilacion(quedan: int) -> void:
	_detalle.text = COMPILANDO % quedan


func contar_entrada() -> void:
	_detalle.text = ENTRANDO


## Mientras compila, el motor puede trabar la imagen, y la barra se traba con él.
## Los puntos de `html/head_include` los anima el navegador aparte, y siguen latiendo.
func _latir(prendido: bool) -> void:
	if _en_la_web:
		JavaScriptBridge.eval(
			"document.body.classList.toggle('cargando', %s)" % ("true" if prendido else "false")
		)


## En vertical la barra se agranda y el detalle se parte en renglones en vez de recortarse.
## En apaisado táctil el marco ancla sus barras arriba y abajo y centra marca y progreso adentro.
func _acomodar() -> void:
	var apaisado := LienzoDelTelefono.es_apaisada_tactil(size)
	MarcoDeMenu.ajustar(_marco, size, not apaisado)
	var vertical := LienzoDelTelefono.con_diseno_tactil(size)
	_marca.visible = vertical and presentacion == Presentacion.INICIAL
	if vertical:
		_centro.add_theme_constant_override(&"separation", SEPARACION_VERTICAL)
	else:
		_centro.remove_theme_constant_override(&"separation")
	_detalle.autowrap_mode = (
		TextServer.AUTOWRAP_WORD_SMART if vertical else TextServer.AUTOWRAP_OFF
	)
	_detalle.clip_text = not vertical
	var letra := LienzoDelTelefono.LETRA_DESTACADA
	var ancho_barra := minf(
		TAMANO_DE_LA_BARRA_VERTICAL.x,
		maxf(240.0, _marco.size.x - 2.0 * LienzoDelTelefono.MARGEN_DEL_CONTENIDO)
	)
	LienzoDeManada.agrandar_al_tacto(
		_barra, size, Vector2(ancho_barra, TAMANO_DE_LA_BARRA_VERTICAL.y), letra
	)
	LienzoDeManada.agrandar_al_tacto(_texto, size, Vector2.ZERO, letra)
	LienzoDeManada.agrandar_al_tacto(
		_detalle, size, Vector2.ZERO, LienzoDelTelefono.LETRA_DE_LECTURA
	)
	if apaisado:
		_disponer_en_apaisado()
	_posicionar_puntos_de_carga()


func _posicionar_puntos_de_carga() -> void:
	var sup := _marco.get_node("BarraSuperior") as Control
	var pts_izq := _marco.get_node("PuntosIzquierda") as Control
	var pts_der := _marco.get_node("PuntosDerecha") as Control
	var escala_y := sup.size.y / CabeceraConSolapa.ALTO
	pts_izq.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	pts_izq.position = Vector2(sup.position.x + 42.0 * escala_y, sup.position.y - 1.0 * escala_y)
	pts_izq.size = Vector2(350.0, 56.0) * escala_y
	pts_der.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	pts_der.position = Vector2(
		sup.position.x + sup.size.x - 173.0 * escala_y, sup.position.y + 81.0 * escala_y
	)
	pts_der.size = Vector2(157.0, 22.0) * escala_y
	sup.queue_redraw()


func _disponer_en_apaisado() -> void:
	var barra_superior := _marco.get_node("BarraSuperior") as Control
	var barra_inferior := _marco.get_node("BarraInferior") as Control
	barra_inferior.anchor_top = 1.0
	barra_inferior.anchor_bottom = 1.0
	barra_inferior.offset_top = -76.0
	barra_inferior.offset_bottom = 0.0
	barra_inferior.queue_redraw()
	var tope := barra_superior.offset_bottom + 8.0
	var piso := _marco.size.y - 84.0
	var disponible := piso - tope
	var factor := clampf(minf(_marco.size.x / 1920.0, disponible / 900.0), 1.0, 2.0)
	var ancho_max := maxf(240.0, _marco.size.x - 2.0 * LienzoDelTelefono.MARGEN_DEL_CONTENIDO)
	var ancho_barra := minf(TAMANO_DE_LA_BARRA_VERTICAL.x * factor, ancho_max)
	_barra.custom_minimum_size = Vector2(ancho_barra, TAMANO_DE_LA_BARRA_VERTICAL.y * factor)
	_texto.add_theme_font_size_override(
		&"font_size", roundi(LienzoDelTelefono.LETRA_DESTACADA * factor)
	)
	_detalle.add_theme_font_size_override(
		&"font_size", roundi(LienzoDelTelefono.LETRA_DE_LECTURA * factor)
	)
	var separacion := roundi(SEPARACION_VERTICAL * factor)
	_centro.add_theme_constant_override(&"separation", separacion)
	_centro.update_minimum_size()
	var alto_centro := _centro.get_combined_minimum_size().y
	if _marca.visible:
		var alto_marca := clampf(
			(disponible - alto_centro - float(separacion)) * 0.55, 160.0, 480.0 * factor
		)
		var total := alto_marca + float(separacion) + alto_centro
		var y := tope + maxf(0.0, (disponible - total) / 2.0)
		_marca.offset_top = y
		_marca.offset_bottom = y + alto_marca
		_centro.offset_top = y + alto_marca + float(separacion)
		_centro.offset_bottom = _centro.offset_top + alto_centro
	else:
		var y := tope + maxf(0.0, (disponible - alto_centro) / 2.0)
		_centro.offset_top = y
		_centro.offset_bottom = y + alto_centro


## Los puntos en fila desde `inicio`, cada uno latiendo un poco después del anterior.
static func hacer_latir(
	puntos: Array[ColorRect], inicio: Vector2, lado: float, tiempo: float
) -> void:
	for indice: int in puntos.size():
		var punto := puntos[indice]
		punto.size = Vector2.ONE * lado
		punto.pivot_offset = punto.size / 2.0
		punto.position = inicio + Vector2.RIGHT * indice * lado * 1.6
		var propio := maxf(0.0, tiempo - indice * DESFASE_DEL_PUNTO)
		var pulso := (1.0 - cos(TAU * propio / DURACION_DEL_LATIDO)) / 2.0
		punto.scale = Vector2.ONE * lerpf(0.5, 1.0, pulso)
		punto.modulate.a = lerpf(0.3, 1.0, pulso)


## Los puntos van donde termina la palabra. El navegador los ubica en píxeles de la página, y el
## lienzo puede medir otra cosa: la proporción la saca la página.
func _process(delta: float) -> void:
	var letra := _texto.get_theme_font_size("font_size")
	var fuente := _texto.get_theme_font("font")
	var ancho := fuente.get_string_size(_texto.text, 0, -1, letra).x
	var lado_propio := letra * LADO_DEL_PUNTO
	var renglon := (_texto.size.y - fuente.get_height(letra)) / 2.0
	var base := renglon + fuente.get_ascent(letra) - lado_propio
	if not _en_la_web:
		var palabra := fuente.get_string_size(TEXTO_EN_LA_WEB, 0, -1, letra).x
		var inicio := Vector2(
			(_texto.size.x - ancho) / 2.0 + palabra + lado_propio * 0.6, base - lado_propio / 2.0
		)
		_tiempo_del_latido += delta
		hacer_latir(_puntos, inicio, lado_propio, _tiempo_del_latido)
		return
	var lienzo := _texto.get_global_transform_with_canvas()
	var final := lienzo * Vector2((_texto.size.x + ancho) / 2.0 + lado_propio * 0.6, base)
	var lado := lado_propio * lienzo.get_scale().y
	var ubicacion := "%d,%d,%d" % [final.x, final.y, lado]
	if ubicacion != _ubicacion_de_los_puntos:
		_ubicacion_de_los_puntos = ubicacion
		JavaScriptBridge.eval("window.ubicarLatido?.(%s)" % ubicacion)
	var lienzo_barra := _barra.get_global_transform_with_canvas()
	var desde := lienzo_barra * Vector2.ZERO
	var hasta := lienzo_barra * _barra.size
	var rect_barra := (
		"%.1f,%.1f,%.1f,%.1f" % [desde.x, desde.y, hasta.x - desde.x, hasta.y - desde.y]
	)
	if rect_barra != _ubicacion_de_la_barra:
		_ubicacion_de_la_barra = rect_barra
		JavaScriptBridge.eval("window.ubicarBarraCarga?.(%s)" % rect_barra)
