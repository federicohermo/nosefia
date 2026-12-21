## El recuadro de la reflexión de cierre, a la derecha del celular: el encabezado de la noche y
## un texto para seguir leyendo, o una hipótesis para elegir.
##
## Qué se muestra y qué acepta cada pedido lo decide `ReflexionDeCierre`; acá se pinta lo que
## ella dice y se piden los gestos, sin tocarla. Con la pausa en pantalla los botones no
## responden: el árbol está detenido.
##
## En apaisado la composición es la de Figma, «J2 - PISTAS + HIPÓTESIS», sobre el lienzo de
## 1920 × 1080. En vertical las mismas partes van en una columna sobre el de 1080 × 1920.
class_name PantallaDeHipotesis
extends CanvasLayer

signal continuacion_pedida(identidad: String)
signal anterior_pedido
signal siguiente_pedido
signal eleccion_pedida(identidad: String)

const TEXTO_DE_CONTINUAR := "Continuar"
const TEXTO_DE_ANTERIOR := "Anterior"
const TEXTO_DE_SIGUIENTE := "Siguiente"
const TEXTO_DE_ELEGIR := "Elegir"
const TEMA := preload("res://assets/ui/manada/tema.tres")
const TINTA := Color("f0f4d1")
const FONDO := Color(0.0, 0.0, 0.0, 0.47)
## En vertical el recuadro queda encima del celular: con el fondo de siempre se leen los dos.
const FONDO_EN_VERTICAL := Color(0.0, 0.0, 0.0, 0.88)
const BOTON := Color("e7eeae")
const BOTON_SECUNDARIO := Color("cbd0a0")
const TAMANO_DEL_TEXTO := 30
## En apaisado el texto deja abajo el mismo margen que a la derecha contra el marco.
const MARGEN_DE_ABAJO := 23.0
## Dónde va cada parte y con qué letra, en apaisado. El texto crece hacia abajo desde su lugar y,
## si falta aire, la tarjeta crece para conservar `MARGEN_DE_ABAJO`.
const APAISADO := {
	&"encabezado": Rect2(751.0, 130.0, 1063.0, 200.0),
	&"recuadro": Rect2(751.0, 346.0, 1063.0, 427.0),
	&"marco": Rect2(838.0, 385.0, 808.0, 326.0),
	&"flecha": Vector2(861.0, 441.0),
	&"titulo": Rect2(903.0, 437.0, 720.0, 44.0),
	&"texto": Rect2(903.0, 499.0, 720.0, 200.0),
	&"puntos": Vector2(1672.0, 694.0),
	&"anterior": Rect2(1389.0, 748.0, 188.0, 45.0),
	&"siguiente": Rect2(1596.0, 748.0, 188.0, 45.0),
	&"accion": Rect2(1389.0, 811.0, 257.0, 62.0),
	&"letra_del_encabezado": 40,
	&"letra_del_titulo": 36,
	&"letra_del_texto": TAMANO_DEL_TEXTO,
	&"letra_de_navegar": 30,
	&"letra_de_la_accion": 41,
	&"borde_del_marco": 2,
}
const Lectura := preload("res://src/ui/interrupciones/lectura_con_arrastre.gd")
const MARGEN := 44.0
const INICIO_DE_LECTURA := 254.0

var _ventana: Lectura
var _hoja: Control
var _vertical := false
var _notas: Button
var _navegable := false
var _lienzo: Control
var _recuadro: Panel
var _marco: Panel
var _encabezado: Label
var _flecha: Line2D
var _titulo: Label
var _texto: Label
var _puntos: HBoxContainer
var _anterior: Button
var _siguiente: Button
var _accion: Button
var _identidad: String = ""
var _elige: bool = false


func _ready() -> void:
	visible = false
	_lienzo = Control.new()
	_lienzo.name = "Lienzo"
	_lienzo.theme = TEMA
	_lienzo.size = LienzoDeManada.TAMANO_DEL_DISENO
	_lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lienzo)
	_recuadro = _panel("Recuadro", FONDO, null)
	var marco := StyleBoxFlat.new()
	marco.draw_center = false
	marco.border_color = TINTA
	_marco = _panel("Marco", Color.TRANSPARENT, marco)
	_encabezado = _etiqueta("Encabezado", TINTA)
	_encabezado.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_flecha = Line2D.new()
	_flecha.name = "Flecha"
	_flecha.points = PackedVector2Array([Vector2(0, 0), Vector2(14, 13.5), Vector2(0, 27)])
	_flecha.width = 2.5
	_flecha.default_color = TINTA
	_lienzo.add_child(_flecha)
	_titulo = _etiqueta("Titulo", TINTA)
	_texto = _etiqueta("Texto", Color.WHITE)
	_puntos = HBoxContainer.new()
	_puntos.name = "Puntos"
	_puntos.add_theme_constant_override("separation", 14)
	_puntos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lienzo.add_child(_puntos)
	_anterior = _boton("Anterior", TEXTO_DE_ANTERIOR, BOTON_SECUNDARIO, APAISADO[&"anterior"])
	_anterior.pressed.connect(anterior_pedido.emit)
	_siguiente = _boton("Siguiente", TEXTO_DE_SIGUIENTE, BOTON, APAISADO[&"siguiente"])
	_siguiente.pressed.connect(siguiente_pedido.emit)
	_accion = _boton("Accion", TEXTO_DE_CONTINUAR, BOTON, APAISADO[&"accion"])
	_accion.pressed.connect(_al_pulsar_la_accion)
	_ventana = Lectura.new()
	_hoja = Control.new()
	_lienzo.add_child(_ventana)
	_ventana.add_child(_hoja)
	_hoja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ventana.hoja = _hoja
	_ventana.fondo = FONDO_EN_VERTICAL
	_lienzo.move_child(_ventana, _recuadro.get_index() + 1)
	for pieza: CanvasItem in [_marco, _encabezado, _flecha, _titulo, _texto, _puntos]:
		pieza.reparent(_hoja, false)
	_notas = _boton("Notas", "Ver notas", BOTON_SECUNDARIO, Rect2(0, 0, 0, 45))
	_notas.pressed.connect(func() -> void: _ver_notas(_ventana.visible))
	LienzoDeManada.admitir_diseno_tactil(_lienzo)
	get_viewport().size_changed.connect(_ajustar)
	_ajustar()


## Pinta la etapa de la reflexión. Durante la espera deja a la vista la elección, o el último
## texto, sin responder.
func mostrar(reflexion: ReflexionDeCierre) -> void:
	visible = true
	_encabezado.text = reflexion.encabezado()
	var etapa := reflexion.etapa()
	var opcion := reflexion.mostrada()
	var con_opcion := opcion != null
	_elige = con_opcion
	_titulo.visible = con_opcion
	_flecha.visible = con_opcion
	_titulo.text = opcion.titulo if con_opcion else ""
	_texto.text = opcion.texto if con_opcion else reflexion.texto_actual()
	_ventana.volver_al_inicio()
	_identidad = opcion.identidad if con_opcion else reflexion.identidad_del_texto()
	var opciones := reflexion.opciones()
	_navegable = etapa == ReflexionDeCierre.Etapa.ELEGIR and opciones.size() > 1
	_ver_notas(false)
	_pintar_puntos(opciones.find(opcion) if _navegable else -1, opciones.size())
	_accion.text = TEXTO_DE_ELEGIR if _elige else TEXTO_DE_CONTINUAR
	_accion.disabled = not (
		etapa in [ReflexionDeCierre.Etapa.TEXTOS, ReflexionDeCierre.Etapa.ELEGIR]
	)
	_crecer_con(_texto.text)
	if not _accion.disabled:
		_accion.grab_focus(true)


func ocultar() -> void:
	visible = false
	_identidad = ""


## Los botones a la vista, para los casos de escena: Anterior, Siguiente y la acción.
func botones() -> Array[Button]:
	var visibles: Array[Button] = []
	for boton: Button in [_anterior, _siguiente, _notas, _accion]:
		if visible and boton.visible:
			visibles.append(boton)
	return visibles


func texto() -> String:
	return _texto.text


func _al_pulsar_la_accion() -> void:
	if _elige:
		eleccion_pedida.emit(_identidad)
	else:
		continuacion_pedida.emit(_identidad)


func _pintar_puntos(mostrada: int, cuantas: int) -> void:
	for punto: Node in _puntos.get_children():
		punto.queue_free()
	if mostrada < 0:
		return
	for indice: int in cuantas:
		var punto := StyleBoxFlat.new()
		punto.set_corner_radius_all(9)
		punto.border_color = TINTA
		punto.set_border_width_all(2)
		punto.bg_color = TINTA if indice == mostrada else Color.TRANSPARENT
		var circulo := _panel("Punto", Color.TRANSPARENT, punto)
		circulo.custom_minimum_size = Vector2(17, 17)
		circulo.reparent(_puntos, false)


## La letra no cambia: la tarjeta crece hacia abajo lo que el texto pide, conservando
## `MARGEN_DE_ABAJO` desde el último renglón, y lo que está debajo baja con ella. Sin una opción
## a la vista, el texto ocupa el lugar del título.
func _crecer_con(contenido: String) -> void:
	if _vertical:
		_disponer_la_lectura()
		return
	var lugar: Rect2 = APAISADO[&"texto"]
	var titulo: Rect2 = APAISADO[&"titulo"]
	var marco: Rect2 = APAISADO[&"marco"]
	var recuadro: Rect2 = APAISADO[&"recuadro"]
	var letra: int = APAISADO[&"letra_del_texto"]
	var tipografia := _texto.get_theme_font("font")
	var separacion := _texto.get_theme_constant("line_spacing")
	var medida := tipografia.get_multiline_string_size(
		contenido,
		HORIZONTAL_ALIGNMENT_LEFT,
		lugar.size.x,
		letra,
		-1,
		TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	)
	var lineas := roundi(medida.y / tipografia.get_height(letra))
	var arriba := lugar.position.y if _elige else titulo.position.y
	var alto_del_texto := maxf(0.0, medida.y + maxi(0, lineas - 1) * separacion)
	var alto := maxf(lugar.size.y, alto_del_texto)
	_ubicar(_texto, Rect2(lugar.position.x, arriba, lugar.size.x, alto))
	var crece := maxf(0.0, arriba + alto_del_texto + MARGEN_DE_ABAJO - marco.end.y)
	_marco.size.y = marco.size.y + crece
	_recuadro.size.y = recuadro.size.y + crece
	var puntos: Vector2 = APAISADO[&"puntos"]
	_puntos.position = puntos + Vector2(0.0, crece)
	for par: Array in [[_anterior, &"anterior"], [_siguiente, &"siguiente"], [_accion, &"accion"]]:
		var boton: Button = par[0]
		var sitio: Rect2 = APAISADO[par[1]]
		boton.position.y = sitio.position.y + crece


## Girar no toca lo que se muestra: sólo lo acomoda, así que la opción a la vista sigue.
func _ajustar() -> void:
	var disponible := get_viewport().get_visible_rect().size
	var vertical := LienzoDelTelefono.con_diseno_tactil(disponible)
	LienzoDeManada.ajustar(_lienzo, disponible)
	_vertical = vertical
	_ventana.volver_al_inicio()
	_ventana.clip_contents = vertical
	_ventana.mouse_filter = Control.MOUSE_FILTER_STOP if vertical else Control.MOUSE_FILTER_IGNORE
	_notas.visible = vertical
	if not vertical:
		_ver_notas(false)
		_notas.remove_theme_font_size_override("font_size")
		_ubicar(_notas, Rect2())
		_ventana.position = Vector2.ZERO
		_ventana.size = _lienzo.size
		_hoja.size = _lienzo.size
	var fondo := _recuadro.get_theme_stylebox("panel") as StyleBoxFlat
	fondo.bg_color = FONDO_EN_VERTICAL if vertical else FONDO
	if vertical:
		_disponer_la_lectura()
		return
	_ubicar(_recuadro, APAISADO[&"recuadro"])
	_ubicar(_marco, APAISADO[&"marco"])
	var borde := _marco.get_theme_stylebox("panel") as StyleBoxFlat
	var grosor: int = APAISADO[&"borde_del_marco"]
	borde.set_border_width_all(grosor)
	_letra(_encabezado, &"letra_del_encabezado")
	_ubicar(_encabezado, APAISADO[&"encabezado"])
	_flecha.position = APAISADO[&"flecha"]
	_letra(_titulo, &"letra_del_titulo")
	_ubicar(_titulo, APAISADO[&"titulo"])
	_letra(_texto, &"letra_del_texto")
	_letra(_anterior, &"letra_de_navegar")
	_ubicar(_anterior, APAISADO[&"anterior"])
	_letra(_siguiente, &"letra_de_navegar")
	_ubicar(_siguiente, APAISADO[&"siguiente"])
	_letra(_accion, &"letra_de_la_accion")
	_ubicar(_accion, APAISADO[&"accion"])
	_crecer_con(_texto.text)


func _ver_notas(abiertas: bool) -> void:
	_ventana.visible = not abiertas
	_recuadro.visible = not abiertas
	_accion.visible = not abiertas
	_siguiente.visible = _navegable and not abiertas
	_anterior.visible = _siguiente.visible
	_notas.text = "Volver" if abiertas else "Ver notas"


func _disponer_la_lectura() -> void:
	var carril := LienzoDelTelefono.carril_de_lectura(_lienzo.size.x, MARGEN)
	var izquierda := carril.x
	var ancho := carril.y
	var accion_y := _lienzo.size.y - LienzoDelTelefono.AIRE - 144.0
	var navegacion_y := accion_y - 164.0
	var fin := navegacion_y if _anterior.visible else accion_y
	_ubicar(
		_recuadro,
		Rect2(0, INICIO_DE_LECTURA - 20, _lienzo.size.x, _lienzo.size.y - INICIO_DE_LECTURA + 20)
	)
	var borde := _marco.get_theme_stylebox("panel") as StyleBoxFlat
	borde.set_border_width_all(4)
	_encabezado.add_theme_font_size_override("font_size", 56)
	_ubicar(_encabezado, Rect2(0, 0, ancho, 0))
	var arriba := _encabezado.size.y + 56.0
	var y := arriba + 32.0
	_flecha.position = Vector2(20.0, y + 16.0)
	_titulo.add_theme_font_size_override("font_size", 56)
	_ubicar(_titulo, Rect2(54.0, y, ancho - 86.0, 0))
	if _elige:
		y += _titulo.size.y + 24.0
	_texto.add_theme_font_size_override("font_size", 48)
	_ubicar(_texto, Rect2(32.0, y, ancho - 64.0, 0))
	var abajo := _texto.get_rect().end.y + 32.0
	_ubicar(_marco, Rect2(0, arriba, ancho, abajo - arriba))
	_puntos.position = Vector2((ancho - _puntos.get_combined_minimum_size().x) / 2, abajo + 24)
	_hoja.size = Vector2(ancho, abajo + (64 if _puntos.get_child_count() else 0))
	# La lectura se apoya sobre los botones, como un diálogo: el aire queda arriba.
	var alto := fin - INICIO_DE_LECTURA - 32.0
	var a_la_vista := minf(alto, _hoja.size.y)
	_ubicar(_ventana, Rect2(izquierda, INICIO_DE_LECTURA + alto - a_la_vista, ancho, a_la_vista))
	var mitad := (ancho - 24.0) / 2
	_ubicar(_anterior, Rect2(izquierda, navegacion_y, mitad, 140))
	_ubicar(_siguiente, Rect2(izquierda + mitad + 24.0, navegacion_y, mitad, 140))
	_ubicar(_notas, Rect2(izquierda, accion_y, mitad, 144))
	_ubicar(_accion, Rect2(izquierda + mitad + 24, accion_y, mitad, 144))
	for boton: Button in [_accion, _anterior, _siguiente, _notas]:
		boton.add_theme_font_size_override("font_size", 52)


func _letra(control: Control, cual: StringName) -> void:
	var tamano: int = APAISADO[cual]
	control.add_theme_font_size_override("font_size", tamano)


## El ancho va primero: el alto mínimo de un texto partido sale de su ancho.
func _ubicar(control: Control, lugar: Rect2) -> void:
	control.position = lugar.position
	control.size = Vector2(lugar.size.x, 0.0)
	control.update_minimum_size()
	control.size = lugar.size


func _panel(nombre: String, color: Color, estilo: StyleBoxFlat) -> Panel:
	var panel := Panel.new()
	panel.name = nombre
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if estilo == null:
		estilo = StyleBoxFlat.new()
		estilo.bg_color = color
	panel.add_theme_stylebox_override("panel", estilo)
	_lienzo.add_child(panel)
	return panel


func _etiqueta(nombre: String, color: Color) -> Label:
	var etiqueta := Label.new()
	etiqueta.name = nombre
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	etiqueta.add_theme_color_override("font_color", color)
	_lienzo.add_child(etiqueta)
	return etiqueta


func _boton(nombre: String, texto_del_boton: String, color: Color, lugar: Rect2) -> Button:
	var boton := Button.new()
	boton.name = nombre
	boton.text = texto_del_boton
	for estado: String in [
		"font_color", "font_hover_color", "font_pressed_color", "font_focus_color"
	]:
		boton.add_theme_color_override(estado, Color("1a1a1a"))
	for estado: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var fondo := StyleBoxFlat.new()
		fondo.bg_color = color.lightened(0.15) if estado in ["hover", "focus"] else color
		fondo.set_corner_radius_all(roundi(lugar.size.y / 4.0))
		fondo.shadow_color = Color(0, 0, 0, 0.25)
		fondo.shadow_size = 8
		fondo.shadow_offset = Vector2(0, lugar.size.y / 2.0)
		boton.add_theme_stylebox_override(estado, fondo)
	_lienzo.add_child(boton)
	return boton
