## La pantalla del turno: los controles que sirven ahora y el subtítulo de lo que se mira o
## examina.
##
## **Recibe todo ya decidido y lo pinta.** No conoce al nodo que le manda los números: se
## conecta por señal desde la escena.
##
## **La hora no está acá, y ésa es la decisión.** El GDD la pone en el reloj de mesa del local,
## no en la pantalla: un número siempre visible afloja la tensión, porque saber cuánto queda
## sale gratis. Con la hora afuera, enterarse cuesta caminar. Lo que quedó de eso vive en el
## dominio y en el nodo que lo pinta.
##
## Lo único propio de esta capa son las palabras. El veredicto del cierre **no** se dibuja acá:
## es de la pantalla de fin de jornada, y tenerlo en los dos lados sería la misma banda traducida
## a palabras en dos archivos que no llevan test obligatorio.
##
## **El subtítulo llega escrito.** Qué dice cada cosa lo arma `dominio/`, y cuánto se ve lo
## decide `Subtitulo`, que es donde tienen test; acá se le pasa el tiempo y se pinta. Va con el
## tema de Manada y sin fuente ni color propios: el contorno que lo deja leer sobre el blanco del
## estante es de su variación en el tema.
##
## **Lo que dice un comprador al recibir, recordar o rechazar usa la misma línea** y se ve con el
## diseño del diálogo de comprador: lo nuevo reemplaza a lo que se ve, sea de quien sea.
class_name Hud
extends CanvasLayer

## La letra del modo táctil, en puntos del diseño de los controles.
const LETRA_TACTIL_DEL_SUBTITULO := 20.0
const LETRA_TACTIL_DEL_COMPRADOR := 20.0
## La letra base del diálogo de la ventanilla en su lienzo de diseño.
const LETRA_DEL_DIALOGO := 44

@export var _subtitulo: Label

## La referencia de controles, una línea por renglón.
@export var _controles: Label

## El diseño del diálogo de comprador, con su texto: se muestra en lugar del `Label` del subtítulo.
@export var _comprador: Control
@export var _texto_del_comprador: RichTextLabel

var foco_presente: bool = false

var _linea := Subtitulo.new()

var _es_de_un_comprador: bool = false
var _tactil: bool = false

## Los márgenes del subtítulo y del diálogo sin controles en pantalla, como los trae la escena.
var _margenes_del_subtitulo := Vector4.ZERO
var _margenes_del_comprador := Vector4.ZERO
var _anclas_del_comprador := Vector2.ZERO

@onready var _mira: ColorRect = $Mira


func _ready() -> void:
	_margenes_del_subtitulo = _margenes_de(_subtitulo)
	_margenes_del_comprador = _margenes_de(_comprador)
	_anclas_del_comprador = Vector2(_comprador.anchor_left, _comprador.anchor_right)
	get_viewport().size_changed.connect(_ajustar_la_letra_del_comprador)
	_ajustar_la_letra_del_comprador()
	var mitad := IndicacionDelFoco.TAMANO_DE_MIRA / 2.0
	_mira.offset_left = -mitad
	_mira.offset_top = -mitad
	_mira.offset_right = mitad
	_mira.offset_bottom = mitad
	ocultar_foco()
	_pintar_el_subtitulo()
	set_process(not _linea.texto().is_empty())


## El pensamiento corre con el cuadro. Con la pausa abierta el árbol no procesa, y el tiempo
## del pensamiento queda donde estaba.
func _process(delta: float) -> void:
	if DetectorDeModoDeEntrada.tactil_en_pantalla() != _tactil:
		_ajustar_la_letra_del_comprador()
	_linea.avanzar(delta)
	_pintar_el_subtitulo()
	if _linea.texto().is_empty():
		set_process(false)


func mostrar_foco(_objetivo: Node3D, _distancia: float) -> void:
	foco_presente = true
	_mira.color = IndicacionDelFoco.COLOR


func ocultar_foco() -> void:
	foco_presente = false
	_mira.color = IndicacionDelFoco.COLOR_SIN_FOCO


## Un pensamiento: se ve un rato y se desvanece. Un texto vacío no cambia la línea.
func pensar(texto: String) -> void:
	_linea.pensar(texto)
	_es_de_un_comprador = _es_de_un_comprador and texto.is_empty()
	_pintar_el_subtitulo()
	if not texto.is_empty():
		set_process(true)


## Lo que dice un comprador: se ve como un pensamiento, con el diseño del diálogo de comprador. Un
## texto vacío no cambia la línea.
func decir_comprador(texto: String) -> void:
	_linea.decir_comprador(texto)
	_es_de_un_comprador = _es_de_un_comprador or not texto.is_empty()
	if not texto.is_empty():
		_ajustar_la_letra_del_comprador()
	_pintar_el_subtitulo()
	if not texto.is_empty():
		set_process(true)


## Cuánto se alejó el jugador del lugar del pensamiento: lejos, se va antes.
func alejarse(metros: float) -> void:
	_linea.alejarse(metros)
	_pintar_el_subtitulo()


## El texto del examen: queda fijo hasta `vaciar_subtitulo()`.
func mostrar_subtitulo(texto: String) -> void:
	_linea.fijar(texto)
	_es_de_un_comprador = false
	_pintar_el_subtitulo()
	set_process(false)


## Pinta las líneas de la referencia con el control que cada gesto tiene asignado ahora. Qué
## líneas valen llega decidido; la que no tiene un control con nombre no se pinta.
func pintar_referencia(lineas: Array[ReferenciaDeControles.Linea]) -> void:
	var textos := PackedStringArray()
	for linea in lineas:
		var texto := ReferenciaDeControles.texto(
			linea, nombre_del_control(ReferenciaDeControles.accion(linea))
		)
		if not texto.is_empty():
			textos.append(texto)
	mostrar_referencia(textos)


## Pinta las líneas tal como llegan, una por renglón. Una lista vacía no dice nada.
func mostrar_referencia(lineas: PackedStringArray) -> void:
	_controles.text = "\n".join(lineas)


## La escala del lienzo físico del diálogo de la ventanilla en `pantalla`.
static func escala_del_dialogo(pantalla: Vector2) -> float:
	if LienzoDelTelefono.con_diseno_tactil(pantalla):
		return LienzoDelTelefono.escala_en(pantalla)
	var segura := LienzoDeManada.area_segura(pantalla)
	var diseno := LienzoDeManada.TAMANO_DEL_DISENO
	return minf(segura.size.x / diseno.x, segura.size.y / diseno.y)


## La letra del diálogo de la ventanilla en unidades de su lienzo.
static func letra_del_dialogo(
	pantalla: Vector2, escala: float, base: int = LETRA_DEL_DIALOGO
) -> int:
	if escala <= 0.0:
		return base
	if (
		DetectorDeModoDeEntrada.tactil_en_pantalla()
		or LienzoDelTelefono.con_diseno_tactil(pantalla)
	):
		var en_pantalla := LETRA_TACTIL_DEL_COMPRADOR * ControlesTactiles.unidad_de(pantalla)
		return maxi(base, ceili(en_pantalla / escala))
	return base


## La letra del diálogo de la ventanilla en píxeles de pantalla.
static func letra_del_dialogo_en_pantalla(pantalla: Vector2, base: int = LETRA_DEL_DIALOGO) -> int:
	var escala := escala_del_dialogo(pantalla)
	if escala <= 0.0:
		return base
	return roundi(letra_del_dialogo(pantalla, escala, base) * escala)


func _ajustar_la_letra_del_comprador() -> void:
	_tactil = DetectorDeModoDeEntrada.tactil_en_pantalla()
	var pantalla := get_viewport().get_visible_rect().size
	_texto_del_comprador.add_theme_font_size_override(
		&"normal_font_size", letra_del_dialogo_en_pantalla(pantalla)
	)


## Modo táctil: la referencia nombra teclas y no se pinta, y el subtítulo y el diálogo van en la
## `zona` que dejan libre los controles de una `pantalla`. El subtítulo crece hacia arriba hasta el
## borde de la zona. La letra del subtítulo se mide como los controles: `unidad` son los píxeles
## de un punto de su diseño. La del comprador sigue la del diálogo de la ventanilla.
func dejar_libres_los_controles(zona: Rect2, pantalla: Vector2, unidad: float) -> void:
	var izquierda := zona.position.x
	var derecha := pantalla.x - zona.end.x
	var abajo := pantalla.y - zona.end.y
	_controles.visible = false
	_subtitulo.add_theme_font_size_override(
		&"font_size", roundi(LETRA_TACTIL_DEL_SUBTITULO * unidad)
	)
	_poner_margenes(_subtitulo, Vector4(izquierda, zona.position.y - pantalla.y, -derecha, -abajo))
	_comprador.anchor_left = 0.0
	_comprador.anchor_right = 1.0
	_poner_margenes(_comprador, Vector4(izquierda, -abajo, -derecha, -abajo))
	_ajustar_la_letra_del_comprador()


func volver_a_lo_ancho() -> void:
	_controles.visible = true
	_subtitulo.remove_theme_font_size_override(&"font_size")
	_poner_margenes(_subtitulo, _margenes_del_subtitulo)
	_comprador.anchor_left = _anclas_del_comprador.x
	_comprador.anchor_right = _anclas_del_comprador.y
	_poner_margenes(_comprador, _margenes_del_comprador)
	_ajustar_la_letra_del_comprador()


static func _margenes_de(control: Control) -> Vector4:
	return Vector4(
		control.offset_left, control.offset_top, control.offset_right, control.offset_bottom
	)


static func _poner_margenes(control: Control, margenes: Vector4) -> void:
	control.offset_left = margenes.x
	control.offset_top = margenes.y
	control.offset_right = margenes.z
	control.offset_bottom = margenes.w


## El nombre del control asignado al gesto: el primero de teclado o de mouse que tenga nombre. Un
## joystick no se lee. Sin ninguno, vacío.
static func nombre_del_control(accion: StringName) -> String:
	if not InputMap.has_action(accion):
		return ""
	for evento in InputMap.action_get_events(accion):
		var nombre := _nombre_del_evento(evento)
		if not nombre.is_empty():
			return nombre
	return ""


static func _nombre_del_evento(evento: InputEvent) -> String:
	var boton := evento as InputEventMouseButton
	if boton != null:
		if boton.button_index <= 0:
			return ""
		var nombre: String = AsignacionDeControles.NOMBRES_DE_LOS_BOTONES.get(
			boton.button_index, ""
		)
		return nombre
	var tecla := evento as InputEventKey
	if tecla == null:
		return ""
	# La asignación de fábrica guarda la tecla física. Traducirla con la distribución del teclado
	# es del servidor de pantalla, que en headless no la soporta: se lee la tecla como está.
	var codigo := tecla.keycode
	if codigo == KEY_NONE:
		codigo = tecla.key_label
	if codigo == KEY_NONE:
		codigo = tecla.physical_keycode
	return OS.get_keycode_string(codigo)


## Con la pausa abierta no se ve nada del turno: el subtítulo o el diálogo del comprador
## quedarían encima del juego, junto a los botones de la pausa. Al reanudar vuelven como estaban.
func pausar(en_pausa: bool) -> void:
	visible = not en_pausa


## Si la línea muestra algo ahora mismo, incluido un texto que se desvanece.
func hay_subtitulo() -> bool:
	return not _linea.texto().is_empty()


## Borra la línea en el acto. La llaman el fin del examen, la ventanilla y la jornada que se abre.
func vaciar_subtitulo() -> void:
	_linea.soltar()
	_es_de_un_comprador = false
	_pintar_el_subtitulo()
	set_process(false)


func _pintar_el_subtitulo() -> void:
	var del_comprador := _es_de_un_comprador and not _linea.texto().is_empty()
	_subtitulo.text = "" if del_comprador else _linea.texto()
	_subtitulo.modulate.a = _linea.opacidad()
	_comprador.visible = del_comprador
	_texto_del_comprador.text = _linea.texto() if del_comprador else ""
	_comprador.modulate.a = _linea.opacidad()
