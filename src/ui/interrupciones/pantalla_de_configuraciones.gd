## Configuraciones: una barra por preferencia, con su − y su +, el idioma, los controles y el
## modo de entrada.
## Dibuja lo que contesta `Preferencias` y avisa cada gesto que cambió un valor. No escribe ni
## aplica nada: eso lo cablea quien la abre.
##
## Corre también con el árbol en pausa: se abre desde el menú de pausa. Esc la cierra; en la
## pausa lo atiende primero el control de la pausa, que la cierra sin reanudar. Con la pantalla de
## controles abierta, Esc cierra primero ésa.
class_name PantallaDeConfiguraciones
extends CanvasLayer

## Una vez por gesto que cambia un valor, con una copia: quien la recibe puede guardarla.
signal preferencias_cambiadas(preferencias: Preferencias)
signal preferencias_confirmadas(preferencias: Preferencias)
## Una asignación de controles cambió algo. Va aparte de `preferencias_cambiadas`: ésa recalcula
## el volumen, el brillo y las letras de lo ya dibujado, y reasignar no toca nada de eso. Sí
## invalida la copia del almacén, que dibuja el esquema en su pantalla de controles.
signal controles_cambiados(preferencias: Preferencias)
signal cerrada

const TEXTO_DEL_TITULO := "/ CONFIGURACIONES:"
const TEXTO_DE_MENOS := "−"
const TEXTO_DE_MAS := "+"
const TEXTO_ANTERIOR := "<"
const TEXTO_SIGUIENTE := ">"
const TEXTO_DE_LENGUAJE := "LENGUAJE"
const TEXTO_DE_VOLVER := "VOLVER"
const TEXTO_DE_CONTROLES := "CONTROLES"
const TEXTO_DE_AJUSTAR := "AJUSTAR"
const TEXTO_DE_ENTRADA := "ENTRADA"
const MODOS_DE_ENTRADA: Dictionary[ModoDeEntrada.Modo, String] = {
	ModoDeEntrada.Modo.AUTOMATICO: "AUTOMÁTICO",
	ModoDeEntrada.Modo.TACTIL: "TÁCTIL",
	ModoDeEntrada.Modo.TECLADO_Y_MOUSE: "TECLADO Y MOUSE",
}
const IDIOMAS: Array[String] = ["ESPAÑOL"]
const TEXTOS: Dictionary[Preferencias.Campo, String] = {
	Preferencias.Campo.EFECTOS: "EFECTOS",
	Preferencias.Campo.MUSICA: "MÚSICA",
	Preferencias.Campo.BRILLO: "BRILLO",
	Preferencias.Campo.SENSIBILIDAD: "SENSIBILIDAD",
	Preferencias.Campo.TEXTOS: "TEXTOS",
}

## Medidas del lienzo de 1920 × 1080: el nombre de cada fila y el ancho de cada botón. El alto,
## la letra y los márgenes son los de los botones del menú de inicio.
const ANCHO_DEL_NOMBRE := 420.0
const ANCHO_DEL_BOTON := 72.0
## Cuánto hay que inclinar un eje del joystick para que cuente como una entrada: en reposo no.
const INCLINACION_QUE_CUENTA := 0.5

@export var _marco: Control
@export var _titulo: Label
@export var _filas: VBoxContainer
@export var _volver: Button
@export var _controles: PantallaDeControles

var _preferencias := Preferencias.new()
var _barras: Dictionary[Preferencias.Campo, HSlider] = {}
var _primer_boton: Control
var _ajustar_controles: Button
var _modo_de_entrada: Label
var _con_el_joystick: bool = false


func _ready() -> void:
	visible = false
	_titulo.text = TEXTO_DEL_TITULO
	_volver.text = TEXTO_DE_VOLVER
	_volver.pressed.connect(cerrar)
	for campo: Preferencias.Campo in Preferencias.CAMPOS:
		_filas.add_child(_fila_de(campo))
	_filas.add_child(_fila_del_lenguaje())
	_filas.add_child(_fila_de_los_controles())
	_filas.add_child(_fila_de_la_entrada())
	_controles.controles_cambiados.connect(_al_cambiar_los_controles)
	_controles.cerrada.connect(_al_cerrar_los_controles)
	get_viewport().size_changed.connect(_ajustar_al_viewport)
	_ajustar_al_viewport()


## Los valores que muestra al abrirse. Quien la abre los leyó del disco.
func preparar(preferencias: Preferencias) -> void:
	_preferencias = preferencias.copia()
	_controles.preparar(_preferencias.controles())
	_pintar()


func abrir() -> void:
	_pintar()
	visible = true
	_primer_boton.grab_focus(true)


## Con los controles abiertos, cierra ésos y vuelve acá: Esc y la pausa dan un paso atrás.
func cerrar() -> void:
	if not visible:
		return
	if _controles.visible:
		_controles.retroceder()
		return
	visible = false
	preferencias_confirmadas.emit(_preferencias.copia())
	cerrada.emit()


func filas() -> Array[HBoxContainer]:
	var todas: Array[HBoxContainer] = []
	for fila: HBoxContainer in _filas.get_children():
		todas.append(fila)
	return todas


func marco() -> Control:
	return _marco


## Anota el último dispositivo que usó el jugador: el joystick con un botón o un eje inclinado, el
## teclado y el mouse con una tecla, un clic o un movimiento. Con él se abre la pantalla de
## controles, en la pestaña que corresponde.
func anotar_el_dispositivo(evento: InputEvent) -> void:
	if evento is InputEventJoypadButton:
		_con_el_joystick = true
	elif evento is InputEventJoypadMotion:
		var eje := evento as InputEventJoypadMotion
		if absf(eje.axis_value) >= INCLINACION_QUE_CUENTA:
			_con_el_joystick = true
	elif (
		evento is InputEventKey
		or evento is InputEventMouseButton
		or evento is InputEventMouseMotion
	):
		_con_el_joystick = false


func _input(evento: InputEvent) -> void:
	anotar_el_dispositivo(evento)


func _unhandled_input(evento: InputEvent) -> void:
	if visible and ControlDePausa.es_volver(evento):
		get_viewport().set_input_as_handled()
		cerrar()


func _fila_de(campo: Preferencias.Campo) -> HBoxContainer:
	var fila := _fila_con_nombre(TEXTOS[campo])
	var menos := _boton(TEXTO_DE_MENOS)
	var barra := HSlider.new()
	var mas := _boton(TEXTO_DE_MAS)
	barra.min_value = Preferencias.minimo(campo)
	barra.max_value = Preferencias.maximo(campo)
	barra.step = Preferencias.paso(campo)
	barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# Las piezas de la barra son de píxeles: filtradas, las puntas se ven borroneadas.
	barra.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	menos.pressed.connect(_restar.bind(campo))
	mas.pressed.connect(_sumar.bind(campo))
	barra.value_changed.connect(_arrastrar.bind(campo))
	_barras[campo] = barra
	fila.add_child(menos)
	fila.add_child(barra)
	fila.add_child(mas)
	# Con el joystick se elige la barra: la izquierda y la derecha mueven un paso. Los botones − y +
	# siguen siendo del clic.
	menos.focus_mode = Control.FOCUS_NONE
	mas.focus_mode = Control.FOCUS_NONE
	if _primer_boton == null:
		_primer_boton = barra
	return fila


## Con un solo idioma no hay a cuál pasar, y las flechas quedan deshabilitadas.
func _fila_del_lenguaje() -> HBoxContainer:
	var anterior := _boton(TEXTO_ANTERIOR)
	var siguiente := _boton(TEXTO_SIGUIENTE)
	anterior.disabled = IDIOMAS.size() < 2
	siguiente.disabled = anterior.disabled
	var idioma := Label.new()
	idioma.text = IDIOMAS[0]
	return _fila_con_flechas(TEXTO_DE_LENGUAJE, anterior, idioma, siguiente)


## El texto del modo lo pone `_pintar`: cambia con las preferencias.
func _fila_de_la_entrada() -> HBoxContainer:
	var anterior := _boton(TEXTO_ANTERIOR)
	var siguiente := _boton(TEXTO_SIGUIENTE)
	anterior.pressed.connect(_cambiar_la_entrada.bind(-1))
	siguiente.pressed.connect(_cambiar_la_entrada.bind(1))
	_modo_de_entrada = Label.new()
	return _fila_con_flechas(TEXTO_DE_ENTRADA, anterior, _modo_de_entrada, siguiente)


## Un valor entre un < y un >, como las barras entre su − y su +.
func _fila_con_flechas(
	texto: String, anterior: Button, valor: Label, siguiente: Button
) -> HBoxContainer:
	var fila := _fila_con_nombre(texto)
	valor.theme_type_variation = &"TextoDelMenu"
	valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	valor.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	valor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sin_costados(anterior)
	_sin_costados(siguiente)
	fila.add_child(anterior)
	fila.add_child(valor)
	fila.add_child(siguiente)
	return fila


func _fila_de_los_controles() -> HBoxContainer:
	var fila := _fila_con_nombre(TEXTO_DE_CONTROLES)
	_ajustar_controles = _boton(TEXTO_DE_AJUSTAR)
	_ajustar_controles.custom_minimum_size.x = 0.0
	_ajustar_controles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ajustar_controles.pressed.connect(_abrir_los_controles)
	_sin_costados(_ajustar_controles)
	fila.add_child(_ajustar_controles)
	return fila


## Los controles reemplazan a Configuraciones mientras están abiertos, sobre la misma vista de
## fondo. La capa va encima de ésta: una capa hija no hereda el orden de la madre.
func _abrir_los_controles() -> void:
	_marco.hide()
	_controles.layer = layer + 1
	_controles.abrir(_con_el_joystick)


func _al_cerrar_los_controles() -> void:
	_marco.show()
	_ajustar_controles.grab_focus(true)


func _al_cambiar_los_controles(asignacion: AsignacionDeControles) -> void:
	_preferencias.poner_controles(asignacion)
	controles_cambiados.emit(_preferencias.copia())


## En una fila sin + ni −, la izquierda y la derecha no hacen nada: tampoco llevan el foco a otra
## fila.
static func _sin_costados(control: Control) -> void:
	control.focus_neighbor_left = NodePath(".")
	control.focus_neighbor_right = NodePath(".")


func _fila_con_nombre(texto: String) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.theme_type_variation = &"FilaDeConfiguraciones"
	var nombre := Label.new()
	nombre.text = texto
	nombre.theme_type_variation = &"TextoDelMenu"
	nombre.custom_minimum_size.x = ANCHO_DEL_NOMBRE
	nombre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fila.add_child(nombre)
	return fila


func _boton(texto: String) -> Button:
	var boton := Button.new()
	boton.text = texto
	boton.custom_minimum_size.x = ANCHO_DEL_BOTON
	boton.theme_type_variation = &"BotonDelMenu"
	return boton


func _sumar(campo: Preferencias.Campo) -> void:
	_avisar_si(_preferencias.sumar(campo))


func _restar(campo: Preferencias.Campo) -> void:
	_avisar_si(_preferencias.restar(campo))


func _cambiar_la_entrada(pasos: int) -> void:
	var modo := ModoDeEntrada.siguiente(_preferencias.modo_de_entrada(), pasos)
	_preferencias.poner_modo_de_entrada(modo)
	_avisar_si(true)


## La barra cae en el paso más cercano: el que contesta el dominio, no el que dejó el mouse.
func _arrastrar(arrastrado: float, campo: Preferencias.Campo) -> void:
	var antes := _preferencias.valor(campo)
	var ahora := _preferencias.poner(campo, arrastrado)
	_barras[campo].set_value_no_signal(ahora)
	_avisar_si(not is_equal_approx(antes, ahora))


func _avisar_si(cambio: bool) -> void:
	_pintar()
	if cambio:
		preferencias_cambiadas.emit(_preferencias.copia())


func _pintar() -> void:
	for campo: Preferencias.Campo in _barras:
		_barras[campo].set_value_no_signal(_preferencias.valor(campo))
	_modo_de_entrada.text = MODOS_DE_ENTRADA[_preferencias.modo_de_entrada()]


func _ajustar_al_viewport() -> void:
	LienzoDeManada.ajustar(_marco, get_viewport().get_visible_rect().size)
