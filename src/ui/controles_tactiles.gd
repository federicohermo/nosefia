## Los controles del modo táctil del local: el joystick, los botones de acción, la pausa o la
## salida, el botón del celular y el deslizar que gira la vista.
##
## **No decide ninguna regla**: cada botón entrega la misma acción que el mouse, y quien ya la
## atiende contesta. Van a las esquinas de la pantalla y no a las del lienzo centrado, así que no
## usan el marco de Manada: una unidad de este marco es un punto de una pantalla de 430 de alto.
class_name ControlesTactiles
extends CanvasLayer

## El recorrido del dedo que gira la vista, en píxeles del lienzo.
signal mirada_deslizada(recorrido: Vector2)

const LADO_CORTO_DEL_DISENO := 430.0

## Debajo de los avisos, que van sobre toda interfaz. En pausa sube sobre el menú, para que la X se
## vea; ahí sólo queda la X.
const CAPA_DEL_LOCAL := 4
const CAPA_SOBRE_LA_PAUSA := 7

const LADO_DEL_JOYSTICK := 160.0
const LADO_DE_LA_PERILLA := 64.0
const LADO_DE_LA_SALIDA := 56.0
const LADO_DEL_CELULAR := 72.0
const LADO_DEL_BOTON := 80.0
const LADO_DE_INTERACTUAR := 108.0

## Las posiciones del diseño: cada una desde su esquina de la pantalla.
const ESQUINA_DE_LA_SALIDA := Vector2(22, 18)
const ESQUINA_DEL_CELULAR := Vector2(22, 16)
## Lo que separa a los avisos del botón del celular.
const AIRE_BAJO_EL_CELULAR := 8.0
const ESQUINA_DEL_JOYSTICK := Vector2(56, 30)
## En vertical el joystick se corre al borde: en su lugar pisa a Examinar.
const ESQUINA_DEL_JOYSTICK_EN_VERTICAL := Vector2(16, 30)
const ESQUINA_DE_AGARRAR := Vector2(40, 146)
const ESQUINA_DE_AGACHARSE := Vector2(154, 134)
const ESQUINA_DE_EXAMINAR := Vector2(162, 16)
const ESQUINA_DE_INTERACTUAR := Vector2(24, 20)

## Lo que el subtítulo deja libre: a los lados y abajo en apaisado, y todo abajo en vertical.
const LIBRE_EN_APAISADO := Vector3(228, 254, 24)
const LIBRE_EN_VERTICAL := Vector3(16, 16, 300)

const ATENUADO := 0.4
const FONDO := Color(0.0, 0.0, 0.0, 0.45)
const FONDO_DEL_JOYSTICK := Color(0.0, 0.0, 0.0, 0.35)
const BORDE := Color.WHITE
const BORDE_CALIDO := Color("e6e8e3")
const COLOR_DEL_DIVISOR := Color(1.0, 1.0, 1.0, 0.3)

const ICONO_PAUSA := preload("res://assets/ui/manada/tactil/pausa.svg")
const ICONO_CERRAR := preload("res://assets/ui/manada/tactil/cerrar.svg")
const ICONO_CAJA := preload("res://assets/ui/manada/tactil/caja.svg")
const ICONO_SOLTAR := preload("res://assets/ui/manada/tactil/soltar.svg")
const ICONO_MANO := preload("res://assets/ui/manada/tactil/mano.svg")
const ICONO_OJO := preload("res://assets/ui/manada/tactil/ojo.svg")
const ICONO_AGACHARSE := preload("res://assets/ui/manada/tactil/agacharse.svg")
const FLECHA_IZQUIERDA := preload("res://assets/ui/manada/tactil/flecha_izquierda.svg")
const FLECHA_DERECHA := preload("res://assets/ui/manada/tactil/flecha_derecha.svg")
const FUENTE := preload("res://assets/ui/manada/unscii-16.ttf")

const TEXTO_DE_DESLIZAR := "DESLIZAR"

## Los controles en los que un dedo puede empezar, además de la mirada.
const JOYSTICK := &"Joystick"
const SALIDA := &"Salida"
const CELULAR := &"Celular"
const AGARRAR := &"Agarrar"
const INTERACTUAR := &"Interactuar"
const EXAMINAR := &"Examinar"
const AGACHARSE := &"Agacharse"
const MIRADA := &"Mirada"

const BOTONES := {
	AGARRAR: BotonesTactiles.Boton.AGARRAR,
	INTERACTUAR: BotonesTactiles.Boton.INTERACTUAR,
	EXAMINAR: BotonesTactiles.Boton.EXAMINAR,
}

@export var _pausa: ControlDePausa
@export var _celular: PantallaDelCelular
@export var _hud: Hud
@export var _avisos: PilaDeNotificaciones

## Los nodos se crean en `_ready`: creados acá, una escena que no entra al árbol los deja sueltos.
var _marco: Control
var _controles: Dictionary[StringName, Control] = {}
var _iconos: Dictionary[StringName, TextureRect] = {}
var _perilla: Panel
var _divisor: Control
var _deslizar: HBoxContainer

## Cada dedo apoyado y el control en el que empezó.
var _dedos: Dictionary[int, StringName] = {}
## La acción que cada dedo tiene apretada.
var _apretadas: Dictionary[int, StringName] = {}
## Las acciones que aprieta el joystick: sólo se sueltan éstas, no las del teclado.
var _empujadas: Dictionary[StringName, bool] = {}
var _lineas: Array[ReferenciaDeControles.Linea] = []
var _suspendido := func() -> bool: return false
var _examinando := func() -> bool: return false
var _activo := false
var _en_juego := false
var _pantalla := Vector2.ZERO
var _cuadro_del_agache := -1
var _la_copia_es_de_un_control := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_armar()


## Dónde queda la salida en una pantalla de `pantalla` píxeles.
static func zona_de_la_salida(pantalla: Vector2) -> Rect2:
	var unidad := _unidad(pantalla)
	return Rect2(ESQUINA_DE_LA_SALIDA * unidad, Vector2.ONE * LADO_DE_LA_SALIDA * unidad)


static func _unidad(pantalla: Vector2) -> float:
	return minf(pantalla.x, pantalla.y) / LADO_CORTO_DEL_DISENO


func seguir_al_jugador(suspendido: Callable, examinando: Callable) -> void:
	_suspendido = suspendido
	_examinando = examinando


func pintar_referencia(lineas: Array[ReferenciaDeControles.Linea]) -> void:
	_lineas = lineas.duplicate()


func _process(_delta: float) -> void:
	_soltar_el_agache_tocado()
	var activo := DetectorDeModoDeEntrada.tactil_activo()
	if activo != _activo:
		_cambiar_de_modo(activo)
	if not _activo:
		return
	var pantalla := get_viewport().get_visible_rect().size
	if pantalla != _pantalla:
		_acomodar(pantalla)
	_pintar()


func _notification(que: int) -> void:
	if que in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_soltar_todo()


func _input(evento: InputEvent) -> void:
	if not DetectorDeModoDeEntrada.tactil_activo():
		return
	if evento is InputEventScreenTouch:
		var toque := evento as InputEventScreenTouch
		if toque.pressed and not toque.canceled:
			_apoyar(toque.index, toque.position / _marco.scale)
		else:
			_levantar(toque.index)
	elif evento is InputEventScreenDrag:
		var arrastre := evento as InputEventScreenDrag
		_arrastrar(arrastre.index, arrastre.position / _marco.scale, arrastre.relative)
	elif evento is InputEventMouse and evento.device == InputEvent.DEVICE_ID_EMULATION:
		_quedarse_con_la_copia(evento as InputEventMouse)


## La copia de mouse de un toque sobre un control no llega a la interfaz ni al puesto de atrás:
## la ventanilla la leería como un clic. Lo demás sigue: así responden las pantallas al dedo.
func _quedarse_con_la_copia(copia: InputEventMouse) -> void:
	var boton := copia as InputEventMouseButton
	if boton != null and boton.pressed:
		_la_copia_es_de_un_control = _control_en(boton.position / _marco.scale) != &""
	if _la_copia_es_de_un_control:
		get_viewport().set_input_as_handled()


func _apoyar(dedo: int, punto: Vector2) -> void:
	var control := _control_en(punto)
	if control == JOYSTICK:
		if JOYSTICK in _dedos.values():
			return
		_dedos[dedo] = control
		_inclinar(punto)
	elif control != &"":
		_dedos[dedo] = control
		_tocar(dedo, control)
	elif punto.x * _marco.scale.x > get_viewport().get_visible_rect().size.x / 2.0:
		_dedos[dedo] = MIRADA


func _arrastrar(dedo: int, punto: Vector2, recorrido: Vector2) -> void:
	var control: StringName = _dedos.get(dedo, &"")
	if control == JOYSTICK:
		_inclinar(punto)
	elif control == MIRADA and not get_tree().paused:
		var pantalla := get_viewport().get_visible_rect().size
		var lado_corto := minf(pantalla.x, pantalla.y)
		mirada_deslizada.emit(recorrido * LienzoDeManada.TAMANO_DEL_DISENO.y / lado_corto)


func _levantar(dedo: int) -> void:
	if _dedos.get(dedo, &"") == JOYSTICK:
		_soltar_el_joystick()
	_dedos.erase(dedo)
	if _apretadas.has(dedo):
		_entregar(_apretadas[dedo], false)
		_apretadas.erase(dedo)


## El control visible que hay en `punto`, o vacío. La salida es cuadrada; los demás, redondos.
func _control_en(punto: Vector2) -> StringName:
	for nombre: StringName in _controles:
		var control := _controles[nombre]
		if not control.is_visible_in_tree():
			continue
		var adentro := (
			Rect2(control.position, control.size).has_point(punto)
			if nombre == SALIDA
			else punto.distance_to(control.position + control.size / 2.0) <= control.size.x / 2.0
		)
		if adentro:
			return nombre
	return &""


func _tocar(dedo: int, control: StringName) -> void:
	if control == AGACHARSE:
		# Por sondeo y no por evento: el agache se lee una vez por cuadro, y un toque entero
		# puede entrar en uno solo.
		Input.action_press(ReglasDelJugador.ACCION_AGACHARSE)
		_cuadro_del_agache = Engine.get_process_frames()
	elif control == CELULAR:
		_apretar(dedo, Celular.ACCION)
	elif control == SALIDA:
		if _sale_con_el_clic(_pausa.accion_de_esc()):
			_apretar(dedo, ReglasDelJugador.ACCION_USAR)
		else:
			_pausa.pedir_esc()
	else:
		_apretar(dedo, BotonesTactiles.accion(BOTONES[control]))


func _apretar(dedo: int, accion: StringName) -> void:
	_apretadas[dedo] = accion
	_entregar(accion, true)


func _entregar(accion: StringName, apretada: bool) -> void:
	var evento := InputEventAction.new()
	evento.action = accion
	evento.pressed = apretada
	Input.parse_input_event(evento)


func _soltar_el_agache_tocado() -> void:
	if _cuadro_del_agache >= 0 and Engine.get_process_frames() > _cuadro_del_agache:
		Input.action_release(ReglasDelJugador.ACCION_AGACHARSE)
		_cuadro_del_agache = -1


func _inclinar(punto: Vector2) -> void:
	var joystick := _controles[JOYSTICK]
	var centro := joystick.position + joystick.size / 2.0
	var inclinacion := ((punto - centro) / (LADO_DEL_JOYSTICK / 2.0)).limit_length()
	_poner_la_perilla(inclinacion)
	_empujar(ReglasDelJugador.ACCION_IZQUIERDA, -inclinacion.x)
	_empujar(ReglasDelJugador.ACCION_DERECHA, inclinacion.x)
	_empujar(ReglasDelJugador.ACCION_ADELANTE, -inclinacion.y)
	_empujar(ReglasDelJugador.ACCION_ATRAS, inclinacion.y)
	var corre := ReglasDelJugador.correr_por_inclinacion(
		inclinacion.length(), ReglasDelJugador.INCLINACION_PARA_CORRER
	)
	_empujar(ReglasDelJugador.ACCION_CORRER, 1.0 if corre else 0.0)


func _empujar(accion: StringName, fuerza: float) -> void:
	if fuerza > 0.0:
		Input.action_press(accion, fuerza)
		_empujadas[accion] = true
	elif _empujadas.erase(accion):
		Input.action_release(accion)


## El centro de la perilla queda a lo sumo a su radio del borde: no sale del aro.
func _poner_la_perilla(inclinacion: Vector2) -> void:
	var recorrido := (LADO_DEL_JOYSTICK - LADO_DE_LA_PERILLA) / 2.0
	_perilla.position = (
		(Vector2.ONE * LADO_DEL_JOYSTICK - _perilla.size) / 2.0 + inclinacion * recorrido
	)


func _soltar_el_joystick() -> void:
	for accion: StringName in _empujadas.keys():
		_empujar(accion, 0.0)
	_poner_la_perilla(Vector2.ZERO)


func _soltar_todo() -> void:
	for dedo: int in _apretadas:
		_entregar(_apretadas[dedo], false)
	_apretadas.clear()
	_dedos.clear()
	_soltar_el_joystick()


func _cambiar_de_modo(activo: bool) -> void:
	_activo = activo
	_marco.visible = activo
	if activo:
		return
	_soltar_todo()
	_pantalla = Vector2.ZERO
	_celular.zona_del_boton = Rect2()
	_hud.volver_a_lo_ancho()
	_avisos.subir()


func _pintar() -> void:
	var en_pausa := get_tree().paused
	var en_juego := not en_pausa and not bool(_suspendido.call())
	if _en_juego and not en_juego:
		_soltar_todo()
	_en_juego = en_juego
	layer = CAPA_SOBRE_LA_PAUSA if en_pausa else CAPA_DEL_LOCAL
	for nombre: StringName in [JOYSTICK, AGARRAR, INTERACTUAR, AGACHARSE]:
		_controles[nombre].visible = en_juego
	_divisor.visible = en_juego
	_deslizar.visible = en_juego
	_controles[EXAMINAR].visible = en_juego or (bool(_examinando.call()) and not en_pausa)
	var esperan_agarrar := not en_pausa and _ofrecido(BotonesTactiles.METODO_OFRECE_AGARRAR)
	_controles[AGARRAR].visible = en_juego or esperan_agarrar
	for nombre: StringName in BOTONES:
		var ofrece := (
			BotonesTactiles.ofrece(BOTONES[nombre], _lineas)
			or (nombre == AGARRAR and esperan_agarrar)
		)
		_controles[nombre].modulate.a = 1.0 if ofrece else ATENUADO
	var con_algo := BotonesTactiles.con_algo_en_la_mano(_lineas)
	_poner_el_icono(AGARRAR, ICONO_SOLTAR if con_algo else ICONO_CAJA)
	var de_esc := _pausa.accion_de_esc()
	_controles[SALIDA].visible = de_esc != Pausa.Accion.NADA
	var pausa := de_esc == Pausa.Accion.PAUSAR and not _sale_con_el_clic(de_esc)
	_poner_el_icono(SALIDA, ICONO_PAUSA if pausa else ICONO_CERRAR)
	# En pausa el recordatorio queda debajo del menú: su zona no le tiene que sacar toques.
	_controles[CELULAR].visible = _celular.recordatorio_a_la_vista and not en_pausa


## En la ventanilla Esc pausa, y la salida es la del clic derecho.
func _sale_con_el_clic(de_esc: Pausa.Accion) -> bool:
	return de_esc == Pausa.Accion.PAUSAR and _ofrecido(BotonesTactiles.METODO_OFRECE_SALIDA)


func _ofrecido(metodo: StringName) -> bool:
	for nodo in get_tree().get_nodes_in_group(BotonesTactiles.GRUPO_CON_SALIDA):
		if nodo.call(metodo):
			return true
	return false


func _acomodar(pantalla: Vector2) -> void:
	_pantalla = pantalla
	var unidad := _unidad(pantalla)
	_marco.scale = Vector2.ONE * unidad
	_marco.size = pantalla / unidad
	var lienzo := _marco.size
	var vertical := lienzo.x < lienzo.y
	_controles[SALIDA].position = ESQUINA_DE_LA_SALIDA
	var celular := _controles[CELULAR]
	celular.position = Vector2(
		lienzo.x - ESQUINA_DEL_CELULAR.x - celular.size.x, ESQUINA_DEL_CELULAR.y
	)
	var joystick := ESQUINA_DEL_JOYSTICK_EN_VERTICAL if vertical else ESQUINA_DEL_JOYSTICK
	_controles[JOYSTICK].position = Vector2(joystick.x, lienzo.y - joystick.y - LADO_DEL_JOYSTICK)
	var esquinas := {
		AGARRAR: ESQUINA_DE_AGARRAR,
		AGACHARSE: ESQUINA_DE_AGACHARSE,
		EXAMINAR: ESQUINA_DE_EXAMINAR,
		INTERACTUAR: ESQUINA_DE_INTERACTUAR,
	}
	for nombre: StringName in esquinas:
		var control := _controles[nombre]
		control.position = lienzo - (esquinas[nombre] as Vector2) - control.size
	_acomodar_la_zona_de_deslizar(vertical)
	_celular.zona_del_boton = Rect2(celular.position * unidad, celular.size * unidad)
	_avisos.bajar((celular.position.y + celular.size.y + AIRE_BAJO_EL_CELULAR) * unidad)
	var libre := (LIBRE_EN_VERTICAL if vertical else LIBRE_EN_APAISADO) * unidad
	_hud.dejar_libres_los_controles(libre.x, libre.y, libre.z, unidad)


## El divisor y la indicación: en vertical, por encima del abanico.
func _acomodar_la_zona_de_deslizar(vertical: bool) -> void:
	var lienzo := _marco.size
	_divisor.position = Vector2(lienzo.x / 2.0 - 1.0, lienzo.y - (420.0 if vertical else 325.0))
	_divisor.size = Vector2(2.0, 180.0 if vertical else 300.0)
	_divisor.queue_redraw()
	_deslizar.reset_size()
	var centro := (
		Vector2(lienzo.x * 0.75, lienzo.y - 274.0)
		if vertical
		else Vector2(lienzo.x / 2.0 + 206.0, lienzo.y / 2.0 - 81.0)
	)
	_deslizar.position = centro - _deslizar.size / 2.0


func _armar() -> void:
	_marco = Control.new()
	_marco.name = "Marco"
	_marco.visible = false
	_marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marco.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_marco)
	_armar_la_zona_de_deslizar()
	_armar_el_joystick()
	var salida := _caja(SALIDA, LADO_DE_LA_SALIDA, _estilo(FONDO, BORDE, 2, 0.0))
	_armar_el_icono(SALIDA, salida, ICONO_PAUSA)
	# El celular lo dibuja su pantalla, con su aviso: acá sólo está la zona que se toca.
	_agregar(CELULAR, Control.new(), LADO_DEL_CELULAR)
	_armar_el_boton(AGARRAR, LADO_DEL_BOTON, ICONO_CAJA, BORDE)
	_armar_el_boton(INTERACTUAR, LADO_DE_INTERACTUAR, ICONO_MANO, BORDE_CALIDO)
	_armar_el_boton(EXAMINAR, LADO_DEL_BOTON, ICONO_OJO, BORDE)
	_armar_el_boton(AGACHARSE, LADO_DEL_BOTON, ICONO_AGACHARSE, BORDE)


func _armar_el_boton(nombre: StringName, lado: float, icono: Texture2D, borde: Color) -> void:
	var boton := _caja(nombre, lado, _estilo(FONDO, borde, 3, lado / 2.0))
	_armar_el_icono(nombre, boton, icono)


func _armar_el_joystick() -> void:
	var radio := LADO_DEL_JOYSTICK / 2.0
	var aro := _caja(
		JOYSTICK, LADO_DEL_JOYSTICK, _estilo(FONDO_DEL_JOYSTICK, BORDE_CALIDO, 3, radio)
	)
	_perilla = _panel(LADO_DE_LA_PERILLA, _estilo(BORDE, BORDE, 0, LADO_DE_LA_PERILLA / 2.0))
	_perilla.name = "Perilla"
	aro.add_child(_perilla)
	_poner_la_perilla(Vector2.ZERO)


func _armar_la_zona_de_deslizar() -> void:
	_divisor = Control.new()
	_divisor.name = "Divisor"
	_divisor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_divisor.draw.connect(
		func() -> void:
			_divisor.draw_dashed_line(
				Vector2(1, 0), Vector2(1, _divisor.size.y), COLOR_DEL_DIVISOR, 2.0, 5.0
			)
	)
	_marco.add_child(_divisor)
	_deslizar = HBoxContainer.new()
	_deslizar.name = "Deslizar"
	_deslizar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deslizar.add_theme_constant_override(&"separation", 8)
	var texto := Label.new()
	texto.text = TEXTO_DE_DESLIZAR
	texto.add_theme_font_override(&"font", FUENTE)
	texto.add_theme_font_size_override(&"font_size", 22)
	_deslizar.add_child(_imagen(FLECHA_IZQUIERDA))
	_deslizar.add_child(texto)
	_deslizar.add_child(_imagen(FLECHA_DERECHA))
	_marco.add_child(_deslizar)


func _caja(nombre: StringName, lado: float, estilo: StyleBoxFlat) -> Panel:
	var panel := _panel(lado, estilo)
	_agregar(nombre, panel, lado)
	return panel


func _agregar(nombre: StringName, control: Control, lado: float) -> void:
	control.name = nombre
	control.size = Vector2.ONE * lado
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marco.add_child(control)
	_controles[nombre] = control


func _armar_el_icono(nombre: StringName, caja: Control, textura: Texture2D) -> void:
	var icono := _imagen(textura)
	icono.name = "Icono"
	caja.add_child(icono)
	_iconos[nombre] = icono
	_poner_el_icono(nombre, textura)


func _poner_el_icono(nombre: StringName, textura: Texture2D) -> void:
	var icono := _iconos[nombre]
	icono.texture = textura
	icono.size = textura.get_size()
	icono.position = (_controles[nombre].size - icono.size) / 2.0


static func _panel(lado: float, estilo: StyleBoxFlat) -> Panel:
	var panel := Panel.new()
	panel.size = Vector2.ONE * lado
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override(&"panel", estilo)
	return panel


static func _imagen(textura: Texture2D) -> TextureRect:
	var imagen := TextureRect.new()
	imagen.texture = textura
	imagen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	imagen.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	return imagen


static func _estilo(fondo: Color, borde: Color, ancho: int, radio: float) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fondo
	estilo.border_color = borde
	estilo.set_border_width_all(ancho)
	estilo.set_corner_radius_all(roundi(radio))
	return estilo
