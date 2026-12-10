## La pregunta de conflicto: al iniciar sesión, la partida del dispositivo y la de la nube existen
## las dos. Muestra la jornada de cada una y el jugador elige cuál conservar. No decide nada.
##
## No se cierra con Esc: hasta que el jugador elija, ninguna de las dos partidas se pisa.
class_name PreguntaDeConflicto
extends CanvasLayer

## `true` conserva la del dispositivo y la sube; `false` conserva la de la nube y la baja.
signal elegida(conservar_la_local: bool)

const TEMA := preload("res://assets/ui/manada/tema.tres")
const TEXTO_DE_LA_PREGUNTA := "Hay una partida acá y otra en la nube. ¿Cuál querés conservar?"
const TEXTO_DE_LA_LOCAL := "ESTE DISPOSITIVO · JORNADA %d"
const TEXTO_DE_LA_NUBE := "LA NUBE · JORNADA %d"

var _pregunta: Label
var _local: Button
var _nube: Button


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	visible = false


func _ready() -> void:
	var raiz := Control.new()
	raiz.theme = TEMA
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(raiz)
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.85)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(centro)
	var columna := VBoxContainer.new()
	columna.custom_minimum_size.x = 900.0
	columna.add_theme_constant_override("separation", 28)
	centro.add_child(columna)
	_pregunta = Label.new()
	_pregunta.theme_type_variation = &"TextoDelMenu"
	_pregunta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pregunta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pregunta.text = TEXTO_DE_LA_PREGUNTA
	columna.add_child(_pregunta)
	_local = _boton(columna, true)
	_nube = _boton(columna, false)


## Muestra la jornada de cada partida y espera la elección.
func preguntar(jornada_local: int, jornada_de_la_nube: int) -> void:
	_local.text = TEXTO_DE_LA_LOCAL % jornada_local
	_nube.text = TEXTO_DE_LA_NUBE % jornada_de_la_nube
	visible = true
	_local.grab_focus(true)


func cerrar() -> void:
	visible = false


## Va después de las demás pantallas en el árbol, así que escucha antes: Esc no cierra lo de abajo.
func _unhandled_input(evento: InputEvent) -> void:
	if visible and evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()


func _boton(columna: VBoxContainer, conservar_la_local: bool) -> Button:
	var boton := Button.new()
	boton.theme_type_variation = &"BotonDelMenu"
	boton.pressed.connect(_al_elegir.bind(conservar_la_local))
	columna.add_child(boton)
	return boton


func _al_elegir(conservar_la_local: bool) -> void:
	cerrar()
	elegida.emit(conservar_la_local)
