## Aplica unas `Preferencias` al motor: el volumen de los cuatro buses, el brillo, la letra de la
## interfaz, la tecla o el botón de cada acción y el modo de entrada. Escribe cada cambio al disco
## en el momento.
##
## **El `InputMap` es de todo el proceso.** Las asignaciones reemplazan sólo las teclas, los
## botones del mouse y los botones de joystick de cada acción reasignable: los ejes del joystick,
## START y las demás acciones quedan como en `project.godot`.
##
## **El volumen y la letra son de todo el proceso**: los buses del `AudioServer` y el tema de
## Manada, que el motor carga una sola vez. El brillo, en cambio, es de cada pantalla: se
## multiplica el color de cada raíz que usa el tema, y las que entran al árbol después lo toman
## al entrar. El local en 3D no usa el tema: su brillo es el ajuste de su entorno, multiplicado
## sobre el de hoy.
##
## La letra se escala sobre los tamaños de hoy y no sobre los de la escala anterior: los de hoy
## se anotan la primera vez que se toca el tema, y cada escala sale de ellos.
class_name AjusteDePreferencias
extends Node

const TEMA := preload("res://assets/ui/manada/tema.tres")
const TAMANOS_PROPIOS := &"tamanos_antes_de_las_preferencias"
const BRILLO_PROPIO := &"brillo_antes_de_las_preferencias"
const SIN_ENTRADA := Vector2i(-1, -1)
const PROPIEDADES_DE_LETRA: Array[StringName] = [
	&"font_size",
	&"normal_font_size",
	&"bold_font_size",
	&"italics_font_size",
	&"bold_italics_font_size",
	&"mono_font_size",
]

## Los buses que regula cada barra de volumen.
const BUSES: Dictionary[Preferencias.Campo, Array] = {
	Preferencias.Campo.EFECTOS:
	[EntradaSonora.BUS_DE_AMBIENTE, EntradaSonora.BUS_DE_EFECTOS, EntradaSonora.BUS_DE_INTERFAZ],
	Preferencias.Campo.MUSICA: [EntradaSonora.BUS_DE_MUSICA],
}

## Los tamaños de letra de hoy, por `tipo/nombre`. Son del tema, que es uno solo en el proceso.
static var _tamanos_de_hoy: Dictionary[String, int] = {}
static var _letra_de_hoy: int = -1

var archivo := ArchivoDePreferencias.new()

var _actuales := Preferencias.new()
## Si ya se recorrió el árbol una vez: las primeras preferencias se aplican a todo, aunque sean
## las del defecto.
var _recorrido := false
var _escalando := false
var _detector := DetectorDeModoDeEntrada.new()


func _init() -> void:
	add_child(_detector)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## El brillo de lo que entra después: una pantalla que se instancia a mitad de la noche.
func _enter_tree() -> void:
	get_tree().node_added.connect(_al_entrar_un_nodo)


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_al_entrar_un_nodo)


## Lee lo guardado y lo aplica. Es lo primero que hace cada escena que abre el juego.
func cargar_y_aplicar() -> Preferencias:
	aplicar(archivo.cargar())
	return actuales()


## Aplica y escribe: cada cambio llega al disco en el momento, sin esperar a cerrar la pantalla.
func cambiar(preferencias: Preferencias) -> bool:
	aplicar(preferencias)
	return archivo.escribir(preferencias)


## La letra queda pendiente mientras se mueve su barra: la pantalla no cambia bajo el cursor.
## Se guarda el valor elegido junto con las otras preferencias, y se aplica al confirmar.
func previsualizar(preferencias: Preferencias) -> bool:
	var inmediatas := preferencias.copia()
	inmediatas.poner(Preferencias.Campo.TEXTOS, _actuales.valor(Preferencias.Campo.TEXTOS))
	aplicar(inmediatas)
	return archivo.escribir(preferencias)


## La entrada de un evento, como `Vector2i(tipo, código)`, o `SIN_ENTRADA` si no es una tecla ni un
## botón del mouse o del joystick. La tecla se lee por su código físico, igual que `project.godot`.
static func entrada_de(evento: InputEvent) -> Vector2i:
	var tecla := evento as InputEventKey
	if tecla != null:
		var codigo: int = tecla.physical_keycode
		if codigo == KEY_NONE:
			codigo = tecla.keycode
		return Vector2i(AsignacionDeControles.TipoDeEntrada.TECLA, codigo)
	var boton := evento as InputEventMouseButton
	if boton != null:
		return Vector2i(AsignacionDeControles.TipoDeEntrada.BOTON_DEL_MOUSE, boton.button_index)
	var del_joystick := evento as InputEventJoypadButton
	if del_joystick != null:
		return Vector2i(
			AsignacionDeControles.TipoDeEntrada.BOTON_DEL_JOYSTICK, del_joystick.button_index
		)
	var eje := evento as InputEventJoypadMotion
	if eje != null and eje.axis == JOY_AXIS_TRIGGER_RIGHT and eje.axis_value > 0.0:
		return Vector2i(AsignacionDeControles.TipoDeEntrada.GATILLO_DEL_JOYSTICK, eje.axis)
	return SIN_ENTRADA


## Si la asignación maneja esa entrada en esa acción. Un botón de joystick sólo lo maneja una de las
## acciones de botón: START, en la pausa, no lo reemplaza ninguna asignación. El gatillo derecho,
## sólo Correr.
static func es_de_la_asignacion(accion: StringName, entrada: Vector2i) -> bool:
	if entrada == SIN_ENTRADA:
		return false
	if entrada.x == AsignacionDeControles.TipoDeEntrada.GATILLO_DEL_JOYSTICK:
		return accion == AsignacionDeControles.CORRER
	return (
		entrada.x != AsignacionDeControles.TipoDeEntrada.BOTON_DEL_JOYSTICK
		or accion in AsignacionDeControles.ACCIONES_CON_BOTON
	)


## Reemplaza en el `InputMap` las teclas y los botones de cada acción asignada. Si ya son las
## pedidas, y en el mismo orden, no toca nada: el HUD nombra la primera.
func aplicar_controles(asignacion: AsignacionDeControles) -> void:
	for accion: StringName in AsignacionDeControles.ACCIONES:
		if not InputMap.has_action(accion):
			continue
		var pedidas: Array[Vector2i] = []
		for guardada: Dictionary in asignacion.entradas():
			var entrada := Vector2i(guardada["tipo"], guardada["codigo"])
			if guardada["accion"] == accion and entrada != AsignacionDeControles.VACIA:
				pedidas.append(entrada)
		var propios: Array[InputEvent] = []
		var tienen: Array[Vector2i] = []
		for evento: InputEvent in InputMap.action_get_events(accion):
			var entrada := entrada_de(evento)
			if es_de_la_asignacion(accion, entrada):
				propios.append(evento)
				tienen.append(entrada)
		if tienen == pedidas:
			continue
		for evento: InputEvent in propios:
			InputMap.action_erase_event(accion, evento)
		for entrada: Vector2i in pedidas:
			InputMap.action_add_event(accion, _evento_de(entrada))


## Recorrer el árbol cuesta cientos de milisegundos en un celular, así que sólo se recorre lo que
## cambió: el brillo, o la letra. Lo que entra al árbol después lo toma al entrar.
func aplicar(preferencias: Preferencias) -> void:
	var con_brillo := _cambio(preferencias, Preferencias.Campo.BRILLO)
	var con_letra := _cambio(preferencias, Preferencias.Campo.TEXTOS)
	_actuales = preferencias.copia()
	aplicar_controles(preferencias.controles())
	_detector.preferir(preferencias.modo_de_entrada())
	for campo: Preferencias.Campo in BUSES:
		for bus: String in BUSES[campo]:
			var indice := AudioServer.get_bus_index(bus)
			AudioServer.set_bus_volume_db(indice, preferencias.decibelios(campo))
			AudioServer.set_bus_mute(indice, preferencias.en_silencio(campo))
	_escalar_la_letra(preferencias.valor(Preferencias.Campo.TEXTOS))
	if is_inside_tree():
		_iluminar(get_tree().root, con_brillo, con_letra)
		_recorrido = true


## Si el campo cambió respecto de lo aplicado, o si todavía no se aplicó nada al árbol.
func _cambio(preferencias: Preferencias, campo: Preferencias.Campo) -> bool:
	return not _recorrido or preferencias.valor(campo) != _actuales.valor(campo)


func actuales() -> Preferencias:
	return _actuales.copia()


static func _evento_de(entrada: Vector2i) -> InputEvent:
	if entrada.x == AsignacionDeControles.TipoDeEntrada.TECLA:
		var tecla := InputEventKey.new()
		tecla.physical_keycode = entrada.y as Key
		return tecla
	if entrada.x == AsignacionDeControles.TipoDeEntrada.BOTON_DEL_JOYSTICK:
		var del_joystick := InputEventJoypadButton.new()
		del_joystick.button_index = entrada.y as JoyButton
		# Todos los joysticks, como los eventos de `project.godot`.
		del_joystick.device = -1
		return del_joystick
	if entrada.x == AsignacionDeControles.TipoDeEntrada.GATILLO_DEL_JOYSTICK:
		var gatillo := InputEventJoypadMotion.new()
		gatillo.axis = entrada.y as JoyAxis
		gatillo.axis_value = 1.0
		gatillo.device = -1
		return gatillo
	var boton := InputEventMouseButton.new()
	boton.button_index = entrada.y as MouseButton
	return boton


func _al_entrar_un_nodo(nodo: Node) -> void:
	_iluminar_uno(nodo, true, true)


func _iluminar(raiz: Node, con_brillo: bool, con_letra: bool) -> void:
	if not con_brillo and not con_letra:
		return
	_iluminar_uno(raiz, con_brillo, con_letra)
	for hijo: Node in raiz.find_children("*", "Control", true, false):
		_iluminar_uno(hijo, con_brillo, con_letra)
	if con_brillo:
		for entorno: Node in raiz.find_children("*", "WorldEnvironment", true, false):
			_iluminar_uno(entorno, con_brillo, con_letra)


func _iluminar_uno(nodo: Node, con_brillo: bool, con_letra: bool) -> void:
	if nodo is WorldEnvironment:
		if con_brillo:
			_iluminar_el_local(nodo as WorldEnvironment)
		return
	var control := nodo as Control
	if control == null:
		return
	if con_letra:
		var al_cambiar := _escalar_la_letra_propia.bind(control)
		if not control.theme_changed.is_connected(al_cambiar):
			control.theme_changed.connect(al_cambiar)
		_escalar_la_letra_propia(control)
	if con_brillo and control.theme == TEMA:
		var brillo := _actuales.valor(Preferencias.Campo.BRILLO) / 100.0
		control.modulate = Color(brillo, brillo, brillo, control.modulate.a)


## El brillo de hoy se anota la primera vez, en el entorno: cada brillo sale de él y no se acumula.
func _iluminar_el_local(entorno: WorldEnvironment) -> void:
	var ambiente := entorno.environment
	if ambiente == null:
		return
	if not ambiente.has_meta(BRILLO_PROPIO):
		var de_hoy := ambiente.adjustment_brightness if ambiente.adjustment_enabled else 1.0
		ambiente.set_meta(BRILLO_PROPIO, de_hoy)
	var brillo := _actuales.valor(Preferencias.Campo.BRILLO) / 100.0
	ambiente.adjustment_enabled = true
	ambiente.adjustment_brightness = ambiente.get_meta(BRILLO_PROPIO) * brillo


## Los tamaños propios ganan al tema: el celular y la computadora los necesitan también.
## Se conserva cada tamaño original y se detectan los cambios que hace la pantalla después.
## Consulta sólo las propiedades de letra de Godot en lugar de `get_property_list()`, que en un
## árbol con cientos de controles cuesta cientos de milisegundos al abrir o cambiar el tema.
func _escalar_la_letra_propia(control: Control) -> void:
	if _escalando:
		return
	var escala := _actuales.valor(Preferencias.Campo.TEXTOS)
	var sin_escala := is_equal_approx(escala, 1.0)
	if sin_escala and not control.has_meta(TAMANOS_PROPIOS):
		return
	if not _usa_el_tema(control):
		return
	_escalando = true
	var tamanos: Dictionary = control.get_meta(TAMANOS_PROPIOS, {})
	for nombre: StringName in PROPIEDADES_DE_LETRA:
		if not control.has_theme_font_size_override(nombre):
			tamanos.erase(nombre)
			continue
		var actual := control.get_theme_font_size(nombre)
		var guardado: Array = tamanos.get(nombre, [actual, actual])
		if actual != guardado[1]:
			guardado[0] = actual
		var escalado := roundi(guardado[0] * escala)
		tamanos[nombre] = [guardado[0], escalado]
		if actual != escalado:
			control.add_theme_font_size_override(nombre, escalado)
	if sin_escala or tamanos.is_empty():
		if control.has_meta(TAMANOS_PROPIOS):
			control.remove_meta(TAMANOS_PROPIOS)
	else:
		control.set_meta(TAMANOS_PROPIOS, tamanos)
	_escalando = false


func _usa_el_tema(control: Control) -> bool:
	var actual := control
	while actual != null:
		if actual.theme != null:
			return actual.theme == TEMA
		actual = actual.get_parent_control()
	return false


## El redondeo al entero más cercano es provisorio: lo deja abierto `OQ-CFG-002`.
##
## La letra por defecto se lee con su método y no como propiedad: sobre una constante, el
## compilador pliega `TEMA.default_font_size` al valor del archivo, y nunca ve la escala.
func _escalar_la_letra(escala: float) -> void:
	_anotar_los_tamanos_de_hoy()
	var letra := roundi(_letra_de_hoy * escala)
	var cambio := false
	TEMA.set_block_signals(true)
	if TEMA.get_default_font_size() != letra:
		TEMA.set_default_font_size(letra)
		cambio = true
	for clave: String in _tamanos_de_hoy:
		var partes := clave.split("/")
		var tamano := roundi(_tamanos_de_hoy[clave] * escala)
		if TEMA.get_font_size(partes[1], partes[0]) != tamano:
			TEMA.set_font_size(partes[1], partes[0], tamano)
			cambio = true
	TEMA.set_block_signals(false)
	if cambio:
		TEMA.emit_changed()


static func _anotar_los_tamanos_de_hoy() -> void:
	if _letra_de_hoy >= 0:
		return
	_letra_de_hoy = TEMA.get_default_font_size()
	for tipo: StringName in TEMA.get_font_size_type_list():
		for nombre: StringName in TEMA.get_font_size_list(tipo):
			_tamanos_de_hoy["%s/%s" % [tipo, nombre]] = TEMA.get_font_size(nombre, tipo)
