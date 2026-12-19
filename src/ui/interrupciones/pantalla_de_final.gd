## La pantalla del final de la partida: su encabezado, su título, el mensaje del final y dos
## botones, uno para comenzar de nuevo y otro para volver al menú. Dibuja el final que le piden y
## avisa el gesto; no decide cuál es: lo decide `Partida`.
##
## Se dibuja sobre la persiana ya baja de la devolución.
class_name PantallaDeFinal
extends CanvasLayer

signal volver_al_menu_pedido
signal nueva_partida_pedida

const ENCABEZADOS: Dictionary[FinalConPantalla.Cual, String] = {
	FinalConPantalla.Cual.DESPEDIDO: "/ FIN DEL JUEGO",
	FinalConPantalla.Cual.EMPLEADO_ESTRESADO: "/ FINAL 1",
	FinalConPantalla.Cual.LOCURA_PARANOICA: "/ FINAL 2",
	FinalConPantalla.Cual.JEFE_SABOTEADOR: "/ FINAL 4",
	FinalConPantalla.Cual.JEFE_INCOMPETENTE: "/ FINAL 5",
}
const TITULOS: Dictionary[FinalConPantalla.Cual, String] = {
	FinalConPantalla.Cual.DESPEDIDO: "DESPEDIDO",
	FinalConPantalla.Cual.EMPLEADO_ESTRESADO: "EMPLEADO EXPLOTADO",
	FinalConPantalla.Cual.LOCURA_PARANOICA: "LOCURA PARANOICA",
	FinalConPantalla.Cual.JEFE_SABOTEADOR: "JEFE SABOTEADOR",
	FinalConPantalla.Cual.JEFE_INCOMPETENTE: "JEFE INCOMPETENTE",
}
const TEXTO_DE_NUEVA_PARTIDA := "COMENZAR NUEVA PARTIDA"
const TEXTO_DE_VOLVER := MenuDePausa.TEXTO_DE_VOLVER_AL_MENU

@export var _barra_superior: Control
@export var _barra_inferior: Control
@export var _marco: Control
@export var _encabezado: Label
@export var _titulo: Label
@export var _mensaje: Label
@export var _boton_de_nueva_partida: Button
@export var _boton_de_volver: Button

var _pedido := false
var _azar := RandomNumberGenerator.new()
## La letra de cada control en apaisado, que es la que trae la escena.
var _letras_apaisadas: Dictionary[Control, int] = {}


func _ready() -> void:
	visible = false
	_azar.randomize()
	_boton_de_nueva_partida.text = TEXTO_DE_NUEVA_PARTIDA
	_boton_de_volver.text = TEXTO_DE_VOLVER
	_boton_de_nueva_partida.pressed.connect(_pedir.bind(nueva_partida_pedida))
	_boton_de_volver.pressed.connect(_pedir.bind(volver_al_menu_pedido))
	for control: Control in [_encabezado, _mensaje, _boton_de_nueva_partida, _boton_de_volver]:
		_letras_apaisadas[control] = control.get_theme_font_size("font_size")
	LienzoDeManada.admitir_diseno_tactil(_marco)
	get_viewport().size_changed.connect(_ajustar_al_viewport)
	_ajustar_al_viewport()


## Un final sin pantalla no se dibuja: quien la abre ya lo decidió, y acá no se improvisa uno.
func mostrar(final: FinalConPantalla.Cual) -> void:
	if not ENCABEZADOS.has(final):
		push_error("Este final no tiene pantalla")
		return
	_encabezado.text = ENCABEZADOS[final]
	_titulo.text = TITULOS[final]
	_mensaje.text = FinalConPantalla.mensaje(final, _azar)
	_pedido = false
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func encabezado() -> String:
	return _encabezado.text


func titulo() -> String:
	return _titulo.text


func mensaje() -> String:
	return _mensaje.text


func boton_de_nueva_partida() -> Button:
	return _boton_de_nueva_partida


func boton_de_volver() -> Button:
	return _boton_de_volver


## Se sale una sola vez: pulsar dos veces, o un botón y después el otro, no pide una segunda salida.
func _pedir(salida: Signal) -> void:
	if _pedido:
		return
	_pedido = true
	salida.emit()


func _ajustar_al_viewport() -> void:
	var disponible := get_viewport().get_visible_rect().size
	LienzoDeManada.ajustar(_marco, disponible)
	var vertical := LienzoDelTelefono.con_diseno_tactil(disponible)
	var contenido := _encabezado.get_parent() as Control
	contenido.anchor_top = 0.0 if vertical else 0.5
	contenido.anchor_bottom = 1.0 if vertical else 0.5
	var medio := 496.0 if vertical else 520.0
	if LienzoDelTelefono.es_apaisada_tactil(disponible):
		medio = LienzoDelTelefono.carril_de_lectura(_marco.size.x).y / 2.0
	contenido.offset_left = -medio
	contenido.offset_right = medio
	contenido.offset_top = -272.0
	if vertical:
		# Con 320 puntos de lado corto el bloque, bajo la barra, no entra con los 412 del vertical.
		var bajo_la_barra := 264.0 + 70.3 + LienzoDelTelefono.SEPARACION
		var desde := bajo_la_barra if LienzoDelTelefono.es_apaisada_tactil(disponible) else 412.0
		contenido.offset_top = maxf(desde, LienzoDelTelefono.libre(_marco, disponible).position.y)
	contenido.offset_bottom = -LienzoDelTelefono.AIRE if vertical else 296.0
	# En vertical el aire se reparte arriba y abajo del bloque: el título queda en el medio de lo
	# que dejan libre la barra y los botones.
	for etiqueta: Label in [_encabezado, _mensaje]:
		etiqueta.size_flags_vertical = (Control.SIZE_EXPAND_FILL if vertical else Control.SIZE_FILL)
	_encabezado.vertical_alignment = (
		VERTICAL_ALIGNMENT_BOTTOM if vertical else VERTICAL_ALIGNMENT_CENTER
	)
	_mensaje.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	for etiqueta: Label in [_encabezado, _titulo, _mensaje]:
		etiqueta.horizontal_alignment = (
			HORIZONTAL_ALIGNMENT_LEFT if vertical else HORIZONTAL_ALIGNMENT_CENTER
		)
	_barra_superior.offset_top = 264.0 if vertical else 46.0
	_barra_superior.offset_bottom = _barra_superior.offset_top + 70.3
	_barra_inferior.visible = not vertical
	contenido.grow_vertical = (
		Control.GROW_DIRECTION_BOTH if vertical else Control.GROW_DIRECTION_END
	)
	# En apaisado táctil el alto no alcanza para los dos botones apilados.
	var acciones := _boton_de_volver.get_parent() as BoxContainer
	acciones.vertical = not LienzoDelTelefono.es_apaisada_tactil(disponible)
	for boton: Button in [_boton_de_nueva_partida, _boton_de_volver]:
		LienzoDeManada.agrandar_al_tacto(
			boton,
			disponible,
			Vector2(0, LienzoDelTelefono.LADO_TOCABLE),
			LienzoDelTelefono.LETRA_DE_LECTURA
		)
	for control: Control in _letras_apaisadas:
		var letra := _letras_apaisadas[control]
		if vertical:
			letra = LienzoDelTelefono.LETRA_DE_LECTURA
		control.add_theme_font_size_override("font_size", letra)
