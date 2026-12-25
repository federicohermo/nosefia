## Los controles del modo táctil del local: el joystick que nace bajo el pulgar, los botones de
## acción, la pausa o la salida, el botón del celular y el deslizar que gira la vista.
##
## **No decide ninguna regla**: cada botón entrega la misma acción que el mouse, y quien ya la
## atiende contesta. Van a las esquinas del área segura y no a las del lienzo centrado, así que no
## usan el marco de Manada: una unidad de este marco es un punto de una pantalla de 430 de alto.
##
## Siguen la guía de Apple para controles táctiles: la pausa y el celular arriba, los botones de
## acción al alcance del pulgar derecho en su esquina, y el resto de la pantalla libre para mover
## con el pulgar izquierdo y mirar con el derecho.
class_name ControlesTactiles
extends CanvasLayer

## El recorrido del dedo que gira la vista, en píxeles del lienzo.
signal mirada_deslizada(recorrido: Vector2)

const LADO_CORTO_DEL_DISENO := 430.0
## Tope de escala: en pantallas con lado corto mayor a 507 pt los controles no pasan de 1,30× su
## tamaño en un celular de 390×844.
const UNIDAD_MAXIMA := 1.30 * 390.0 / 430.0

const LADO_DEL_JOYSTICK := 160.0
const LADO_DE_LA_PERILLA := 64.0
const LADO_DE_LA_SALIDA := 56.0
const LADO_DEL_BOTON := 80.0
const LADO_DE_INTERACTUAR := 108.0

## Las posiciones del diseño: cada una desde su esquina de la pantalla.
const ESQUINA_DE_LA_SALIDA := Vector2(22, 18)
const ESQUINA_DEL_CELULAR := Vector2(22, 16)
## Lo que separa a los avisos del botón del celular.
const AIRE_BAJO_EL_CELULAR := 8.0
## En apaisado, lo más ancho que va un aviso a la izquierda del celular. El que no entra se corta
## en renglones.
const ANCHO_DE_LOS_AVISOS := 200.0
const ESQUINA_DE_AGARRAR := Vector2(40, 146)
const ESQUINA_DE_AGACHARSE := Vector2(154, 134)
const ESQUINA_DE_EXAMINAR := Vector2(162, 16)
const ESQUINA_DE_INTERACTUAR := Vector2(24, 20)

## Lo que el subtítulo deja libre: a los lados y abajo en apaisado, y todo abajo en vertical.
const LIBRE_EN_APAISADO := Vector3(228, 254, 24)
## Lo menos que se deja de ancho a la lectura en apaisado: si las manos no dejan tanto, el lado sin
## botones fijos se aprovecha.
const ANCHO_DE_LECTURA_EN_APAISADO := 300.0
const LIBRE_EN_VERTICAL := Vector3(16, 16, 300)

## Cuánto sobresale de su borde el botón apretado, para que el dedo no lo tape.
const REALCE := 14.0
const FONDO_APRETADO := Color(1.0, 1.0, 1.0, 0.35)
## El resplandor del botón apretado: sale por fuera del realce, a la vista aunque el dedo lo cubra.
const BRILLO := Color(1.0, 1.0, 1.0, 0.55)
const ALCANCE_DEL_BRILLO := 22
const FONDO := Color(0.0, 0.0, 0.0, 0.45)
const FONDO_DEL_JOYSTICK := Color(0.0, 0.0, 0.0, 0.35)
const BORDE := Color.WHITE
const BORDE_CALIDO := Color("e6e8e3")

const ICONO_PAUSA := preload("res://assets/ui/manada/tactil/pausa.svg")
const ICONO_CERRAR := preload("res://assets/ui/manada/tactil/cerrar.svg")
const ICONO_CAJA := preload("res://assets/ui/manada/tactil/caja.svg")
const ICONO_PRODUCTO := preload("res://assets/ui/manada/tactil/producto.svg")
const ICONO_MANO := preload("res://assets/ui/manada/tactil/mano.svg")
const ICONO_OJO := preload("res://assets/ui/manada/tactil/ojo.svg")
const ICONO_TICKET := preload("res://assets/ui/manada/tactil/ticket.svg")
const ICONO_PUERTA := preload("res://assets/ui/manada/tactil/puerta.svg")
const ICONO_ENTREGAR := preload("res://assets/ui/manada/tactil/entregar.svg")
const ICONO_BALDE := preload("res://assets/ui/manada/tactil/balde.svg")
const ICONO_GLOBO := preload("res://assets/ui/manada/tactil/globo.svg")
const ICONO_BOLSA := preload("res://assets/ui/manada/tactil/bolsa.svg")
const ICONO_LECTOR := preload("res://assets/ui/manada/tactil/lector.svg")
const ICONO_MOPA := preload("res://assets/ui/manada/tactil/mopa.svg")
const ICONO_VOLVER := preload("res://assets/ui/manada/tactil/volver.svg")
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
const DESLIZAR := &"Deslizar"

const BOTONES := {
	AGARRAR: BotonesTactiles.Boton.AGARRAR,
	INTERACTUAR: BotonesTactiles.Boton.INTERACTUAR,
	EXAMINAR: BotonesTactiles.Boton.EXAMINAR,
}
## El dibujo de cada ícono de acción.
const ICONOS := {
	BotonesTactiles.Icono.CAJA: ICONO_CAJA,
	BotonesTactiles.Icono.PRODUCTO: ICONO_PRODUCTO,
	BotonesTactiles.Icono.TICKET: ICONO_TICKET,
	BotonesTactiles.Icono.BOLSA: ICONO_BOLSA,
	BotonesTactiles.Icono.BALDE: ICONO_BALDE,
	BotonesTactiles.Icono.MOPA: ICONO_MOPA,
	BotonesTactiles.Icono.PUERTA: ICONO_PUERTA,
	BotonesTactiles.Icono.LECTOR: ICONO_LECTOR,
	BotonesTactiles.Icono.GLOBO: ICONO_GLOBO,
	BotonesTactiles.Icono.ENTREGAR: ICONO_ENTREGAR,
	BotonesTactiles.Icono.MANO: ICONO_MANO,
	BotonesTactiles.Icono.OJO: ICONO_OJO,
	BotonesTactiles.Icono.VOLVER: ICONO_VOLVER,
}

## En vertical el abanico no entra a lo ancho: un bloque de dos por dos en la esquina, con
## Agacharse sobre Interactuar.
const ESQUINAS_EN_VERTICAL := {
	AGARRAR: Vector2(132, 136),
	AGACHARSE: Vector2(30, 136),
	EXAMINAR: Vector2(132, 34),
	INTERACTUAR: Vector2(16, 20),
}

@export var _pausa: ControlDePausa
@export var _celular: PantallaDelCelular
@export var _hud: Hud
@export var _avisos: PilaDeNotificaciones

## Los nodos se crean en `_ready`: creados acá, una escena que no entra al árbol los deja sueltos.
var _marco: Control
var _controles: Dictionary[StringName, Control] = {}
var _iconos: Dictionary[StringName, TextureRect] = {}
## El brillo de cada botón apretado: un panel detrás del ícono que se apaga al soltar.
var _halos: Dictionary[StringName, Panel] = {}
var _brillos: Dictionary[StringName, FundidoDeControl] = {}
## Cuáles de los controles se ofrecen ahora, y cuánto se ven mientras entran o salen. Lo que se
## está yendo sigue dibujándose, pero ya no recibe toques.
var _ofrecidos: Dictionary[StringName, bool] = {}
var _fundidos: Dictionary[StringName, FundidoDeControl] = {}
var _vibrar: Callable = _vibrar_en_el_navegador
## Evalúa código en el navegador. Los tests lo reemplazan.
var _evaluar_js: Callable = _evaluar_en_el_navegador
var _perilla: Panel
## La perilla del joystick de la pantalla tal como está, `x` a la derecha e `y` adelante.
var _paso_tactil := Vector2.ZERO
var _deslizar: HBoxContainer
var _partida := Partida.nueva()

## Cada dedo apoyado y el control en el que empezó.
var _dedos: Dictionary[int, StringName] = {}
## Dónde está cada dedo apoyado, en píxeles de la pantalla.
var _posiciones: Dictionary[int, Vector2] = {}
## La acción que cada dedo tiene apretada.
var _apretadas: Dictionary[int, StringName] = {}
## Las acciones que aprieta el joystick: sólo se sueltan éstas, no las del teclado.
var _empujadas: Dictionary[StringName, bool] = {}
var _lineas: Array[ReferenciaDeControles.Linea] = []
var _en_la_mano := ReferenciaDeControles.Familia.NINGUNA
var _en_la_mira := ReferenciaDeControles.Familia.NINGUNA
var _suspendido := func() -> bool: return false
## Si algo cubre el local entero: la persiana de la noche o las instrucciones del jefe.
var _cubierta := func() -> bool: return false
## Se actualiza en cada cuadro: mientras dura, los controles se vacían y vuelven con el fundido.
var _tapado := false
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
	var unidad := unidad_de(pantalla)
	var esquina := LienzoDeManada.area_segura(pantalla).position + ESQUINA_DE_LA_SALIDA * unidad
	return Rect2(esquina, Vector2.ONE * LADO_DE_LA_SALIDA * unidad)


## El botón del celular, en píxeles de `pantalla`.
static func zona_del_celular(pantalla: Vector2) -> Rect2:
	var unidad := unidad_de(pantalla)
	var lado := PantallaDelCelular.LADO_DEL_BOTON * unidad
	var segura := LienzoDeManada.area_segura(pantalla)
	return Rect2(
		segura.end.x - ESQUINA_DEL_CELULAR.x * unidad - lado,
		segura.position.y + ESQUINA_DEL_CELULAR.y * unidad,
		lado,
		lado
	)


## La franja de arriba en una pantalla de `pantalla` píxeles: de borde a borde, hasta el pie de la
## salida y del celular apretados. Ningún texto ni puesto va debajo.
static func franja_de_arriba(pantalla: Vector2) -> Rect2:
	var segura := LienzoDeManada.area_segura(pantalla)
	var pie := segura.position.y + _alto_de_la_franja() * unidad_de(pantalla)
	return Rect2(0.0, 0.0, pantalla.x, pie)


## La franja de arriba de los puestos y del celular. En vertical llega también al pie de la pila de
## avisos, que baja desde el celular: ningún aviso tapa su encabezado.
static func franja_con_los_avisos(pantalla: Vector2) -> Rect2:
	var franja := franja_de_arriba(pantalla)
	if pantalla.x < pantalla.y:
		franja.end.y = maxf(franja.end.y, PilaDeNotificaciones.pie_en(pantalla))
	return franja


## Dónde van los avisos en apaisado, en píxeles de `pantalla`: en la franja de arriba, a la
## izquierda del celular y sin llegar a la salida.
static func zona_de_los_avisos(pantalla: Vector2) -> Rect2:
	var unidad := unidad_de(pantalla)
	var celular := zona_del_celular(pantalla)
	var derecha := celular.position.x - AIRE_BAJO_EL_CELULAR * unidad
	var izquierda := maxf(
		zona_de_la_salida(pantalla).end.x + AIRE_BAJO_EL_CELULAR * unidad,
		derecha - ANCHO_DE_LOS_AVISOS * unidad
	)
	return Rect2(izquierda, celular.position.y, derecha - izquierda, celular.size.y)


## Dónde va el centro de DESLIZAR en un área segura `segura`, medida en puntos del diseño. Del
## lado de mirar y fuera del alcance de los avisos, que bajan desde el celular, y de los diálogos,
## que suben desde el pie de la zona libre. En vertical, por encima del abanico; en apaisado, en la
## mitad derecha de la zona libre, entre el pie de los avisos y el techo del diálogo más largo.
static func centro_de_la_indicacion(segura: Rect2, vertical: bool, tamano: Vector2) -> Vector2:
	if vertical:
		return Vector2(segura.end.x - segura.size.x * 0.25, segura.end.y - 274.0)
	var libre := LIBRE_EN_APAISADO
	var arriba := segura.position.y + _alto_de_la_franja()
	var zona := Rect2(
		segura.position.x + libre.x,
		arriba,
		segura.size.x - libre.x - libre.y,
		segura.end.y - libre.z - arriba
	)
	var centro := zona.position + zona.size * Vector2(0.7, 0.35)
	# En una tablet angosta el cartel puede llegar hasta Agacharse.
	var techo := segura.end - ESQUINA_DE_AGACHARSE - Vector2.ONE * LADO_DEL_BOTON
	if centro.x + tamano.x / 2.0 > techo.x:
		centro.y = minf(centro.y, techo.y - tamano.y / 2.0 - REALCE)
	return centro


static func _alto_de_la_franja() -> float:
	return (
		maxf(
			ESQUINA_DE_LA_SALIDA.y + LADO_DE_LA_SALIDA,
			ESQUINA_DEL_CELULAR.y + PantallaDelCelular.LADO_DEL_BOTON
		)
		+ REALCE
	)


## Lo que dejan libre la franja de arriba y los botones de acción, adentro del área segura, en
## píxeles de `pantalla`.
static func zona_libre(pantalla: Vector2) -> Rect2:
	var libre := LIBRE_EN_VERTICAL if pantalla.x < pantalla.y else LIBRE_EN_APAISADO
	var unidad := unidad_de(pantalla)
	libre *= unidad
	var segura := LienzoDeManada.area_segura(pantalla)
	var arriba := franja_de_arriba(pantalla).end.y
	var derecha := segura.end.x - libre.y
	var izquierda := segura.position.x + libre.x
	if pantalla.x >= pantalla.y:
		var margen := segura.position.x + LIBRE_EN_VERTICAL.x * unidad
		izquierda = maxf(margen, minf(izquierda, derecha - ANCHO_DE_LECTURA_EN_APAISADO * unidad))
	return Rect2(izquierda, arriba, derecha - izquierda, segura.end.y - libre.z - arriba)


## La esquina de cada botón de acción, desde la de abajo a la derecha.
static func esquinas_de_los_botones(vertical: bool) -> Dictionary:
	if vertical:
		return ESQUINAS_EN_VERTICAL
	return {
		AGARRAR: ESQUINA_DE_AGARRAR,
		AGACHARSE: ESQUINA_DE_AGACHARSE,
		EXAMINAR: ESQUINA_DE_EXAMINAR,
		INTERACTUAR: ESQUINA_DE_INTERACTUAR,
	}


## Los píxeles de un punto del diseño de los controles en una pantalla de `pantalla` píxeles.
## El tope `UNIDAD_MAXIMA` está en puntos lógicos y se escala por `AreaSegura.pixeles_por_punto`
## para no achicar los controles en celulares con alta densidad de pantalla.
static func unidad_de(pantalla: Vector2) -> float:
	var densidad := AreaSegura.pixeles_por_punto(pantalla)
	if densidad <= 0.0:
		densidad = 1.0
	return minf(minf(pantalla.x, pantalla.y) / LADO_CORTO_DEL_DISENO, UNIDAD_MAXIMA * densidad)


## Con la pantalla cubierta no se ve ningún control, como en la pausa.
func cubrir_con(cubierta: Callable) -> void:
	_cubierta = cubierta


func seguir_al_jugador(suspendido: Callable, examinando: Callable) -> void:
	_suspendido = suspendido
	_examinando = examinando


func camina_con_el_joystick() -> bool:
	return JOYSTICK in _dedos.values()


## Sólo la perilla de la pantalla: antes de la zona muerta de las acciones y sin sumar el teclado ni
## el mando. Con ella la vista gira en proporción a lo que el pulgar inclina.
func paso_tactil() -> Vector2:
	return _paso_tactil


func pintar_referencia(
	lineas: Array[ReferenciaDeControles.Linea],
	mano: ReferenciaDeControles.Familia,
	mira: ReferenciaDeControles.Familia
) -> void:
	_lineas = lineas.duplicate()
	_en_la_mano = mano
	_en_la_mira = mira


## La partida recuerda si la vista ya se giró deslizando.
func seguir_la_partida(partida: Partida) -> void:
	_partida = partida


func _process(delta: float) -> void:
	_soltar_el_agache_tocado()
	var activo := DetectorDeModoDeEntrada.tactil_en_pantalla()
	if activo != _activo:
		_cambiar_de_modo(activo)
	if (
		not _dedos.is_empty()
		and (not DetectorDeModoDeEntrada.tactil_activo() or (not _activo and get_tree().paused))
	):
		_olvidar_los_dedos()
	if not _activo:
		return
	var pantalla := get_viewport().get_visible_rect().size
	if pantalla != _pantalla:
		_acomodar(pantalla)
	_pintar()
	_avanzar_los_fundidos(delta)


func _notification(que: int) -> void:
	if que in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_olvidar_los_dedos()


func _input(evento: InputEvent) -> void:
	if not DetectorDeModoDeEntrada.tactil_activo():
		return
	if evento is InputEventScreenTouch:
		var toque := evento as InputEventScreenTouch
		if toque.pressed and not toque.canceled:
			_posiciones[toque.index] = toque.position
			_apoyar(toque.index, toque.position / _marco.scale)
		else:
			_posiciones.erase(toque.index)
			_levantar(toque.index)
	elif evento is InputEventScreenDrag:
		var arrastre := evento as InputEventScreenDrag
		# El motor web mide `relative` desde el último dedo que se movió, no desde éste.
		var recorrido: Vector2 = (
			arrastre.position - _posiciones.get(arrastre.index, arrastre.position)
		)
		_posiciones[arrastre.index] = arrastre.position
		_arrastrar(arrastre.index, arrastre.position / _marco.scale, recorrido)
	elif evento is InputEventMouse and evento.device == InputEvent.DEVICE_ID_EMULATION:
		_quedarse_con_la_copia(evento as InputEventMouse)


## La copia de mouse de un toque sobre un control no llega a la interfaz ni al puesto de atrás:
## la ventanilla la leería como un clic. Lo demás sigue: así responden las pantallas al dedo.
func _quedarse_con_la_copia(copia: InputEventMouse) -> void:
	var boton := copia as InputEventMouseButton
	if boton != null and boton.pressed:
		var punto := boton.position / _marco.scale
		_la_copia_es_de_un_control = (
			_control_en(punto) != &"" or (_en_juego and not _en_la_mitad_derecha(punto))
		)
	if _la_copia_es_de_un_control:
		get_viewport().set_input_as_handled()


func _apoyar(dedo: int, punto: Vector2) -> void:
	var control := _control_en(punto)
	if control != &"":
		_dedos[dedo] = control
		_tocar(dedo, control)
	elif _en_la_mitad_derecha(punto):
		_dedos[dedo] = MIRADA
	elif _en_juego and JOYSTICK not in _dedos.values():
		_dedos[dedo] = JOYSTICK
		_sacar_el_joystick(punto)


func _en_la_mitad_derecha(punto: Vector2) -> bool:
	return punto.x * _marco.scale.x > get_viewport().get_visible_rect().size.x / 2.0


func _sacar_el_joystick(punto: Vector2) -> void:
	var joystick := _controles[JOYSTICK]
	joystick.position = punto - joystick.size / 2.0
	_inclinar(punto)


func _arrastrar(dedo: int, punto: Vector2, recorrido: Vector2) -> void:
	var control: StringName = _dedos.get(dedo, &"")
	if control == JOYSTICK:
		_inclinar(punto)
	elif control == MIRADA and not get_tree().paused:
		var pantalla := get_viewport().get_visible_rect().size
		var lado_corto := minf(pantalla.x, pantalla.y)
		mirada_deslizada.emit(recorrido * LienzoDeManada.TAMANO_DEL_DISENO.y / lado_corto)
		if _en_juego and recorrido != Vector2.ZERO:
			_partida.vista_deslizada = true


func _levantar(dedo: int) -> void:
	if _dedos.get(dedo, &"") == JOYSTICK:
		_soltar_el_joystick()
	_dedos.erase(dedo)
	if _apretadas.has(dedo):
		_entregar(_apretadas[dedo], false)
		_apretadas.erase(dedo)


## El botón visible que hay en `punto`, o vacío. La salida es cuadrada; los demás, redondos.
func _control_en(punto: Vector2) -> StringName:
	for nombre: StringName in _controles:
		var control := _controles[nombre]
		if nombre == JOYSTICK or not _se_toca(nombre):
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
	# El brillo se enciende acá y no al leer los dedos: un toque que entra y sale en un solo cuadro
	# tiene que brillar igual.
	_brillos[control].llenar()
	_vibrar.call(ReglasDelJugador.VIBRACION_AL_APRETAR_MS)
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
	_paso_tactil = Vector2(inclinacion.x, -inclinacion.y)
	var recorrido := (LADO_DEL_JOYSTICK - LADO_DE_LA_PERILLA) / 2.0
	_perilla.position = (
		(Vector2.ONE * LADO_DEL_JOYSTICK - _perilla.size) / 2.0 + inclinacion * recorrido
	)


func _soltar_el_joystick() -> void:
	for accion: StringName in _empujadas.keys():
		_empujar(accion, 0.0)
	_poner_la_perilla(Vector2.ZERO)


## El dedo que está sobre un botón lo conserva: el botón se ve apretado hasta que se levanta.
func _soltar_todo() -> void:
	for dedo: int in _apretadas:
		_entregar(_apretadas[dedo], false)
	_apretadas.clear()
	for dedo: int in _dedos.keys():
		if _dedos[dedo] in [JOYSTICK, MIRADA]:
			_dedos.erase(dedo)
	_soltar_el_joystick()


## Sin foco o fuera del modo táctil, el levantar del dedo puede no llegar.
func _olvidar_los_dedos() -> void:
	_soltar_todo()
	_dedos.clear()
	_posiciones.clear()


func _cambiar_de_modo(activo: bool) -> void:
	_activo = activo
	_marco.visible = activo
	if activo:
		return
	_olvidar_los_dedos()
	_pantalla = Vector2.ZERO
	_celular.oculto_en_pausa = false
	_celular.zona_del_boton = Rect2()
	_hud.volver_a_lo_ancho()
	_avisos.subir()


func _pintar() -> void:
	var en_pausa := get_tree().paused
	var en_juego := not en_pausa and not bool(_suspendido.call())
	if _en_juego and not en_juego:
		_soltar_todo()
	_en_juego = en_juego
	# En pausa no queda nada sobre el menú, que ya tiene cómo reanudar. Bajo la persiana o las
	# instrucciones tampoco: el marco se dibuja encima de las dos.
	_tapado = bool(_cubierta.call())
	var sin_controles := en_pausa or _tapado
	_marco.visible = not sin_controles
	_celular.oculto_en_pausa = sin_controles
	_ofrecidos[AGACHARSE] = en_juego
	_ofrecidos[DESLIZAR] = en_juego and not _partida.vista_deslizada
	_ofrecidos[JOYSTICK] = JOYSTICK in _dedos.values()
	var examinando := bool(_examinando.call()) and not en_pausa
	var esperan_agarrar := not en_pausa and _ofrecido(BotonesTactiles.METODO_OFRECE_AGARRAR)
	for nombre: StringName in BOTONES:
		var esperado := nombre == AGARRAR and esperan_agarrar
		var ofrece := esperado or BotonesTactiles.ofrece(BOTONES[nombre], _lineas)
		_ofrecidos[nombre] = esperado or ((en_juego or examinando) and ofrece)
		var icono := BotonesTactiles.icono(BOTONES[nombre], _lineas, _en_la_mano, _en_la_mira)
		_poner_el_icono(nombre, ICONOS[icono])
	var de_esc := _pausa.accion_de_esc()
	_ofrecidos[SALIDA] = de_esc != Pausa.Accion.NADA
	var pausa := de_esc == Pausa.Accion.PAUSAR and not _sale_con_el_clic(de_esc)
	_poner_el_icono(SALIDA, ICONO_PAUSA if pausa else ICONO_CERRAR)
	_ofrecidos[CELULAR] = _celular.recordatorio_a_la_vista


## Cada control entra o sale de a poco. El brillo de un botón sigue al dedo y se apaga al soltarlo.
func _avanzar_los_fundidos(delta: float) -> void:
	for nombre: StringName in _fundidos:
		var fundido := _fundidos[nombre]
		if _tapado:
			fundido.vaciar()
			continue
		var ofrecido: bool = _ofrecidos.get(nombre, false)
		fundido.avanzar(delta, ofrecido)
		var nodo := _nodo_de(nombre)
		nodo.visible = ofrecido or fundido.esta_visible()
		nodo.modulate.a = fundido.opacidad()
	var tocados := _dedos.values()
	for nombre: StringName in _brillos:
		var brillo := _brillos[nombre]
		brillo.avanzar(delta, nombre in tocados)
		_halos[nombre].visible = brillo.esta_visible()
		_halos[nombre].modulate.a = brillo.opacidad()


func _nodo_de(nombre: StringName) -> Control:
	return _deslizar if nombre == DESLIZAR else _controles[nombre]


## Un control recibe toques mientras se ofrece, no mientras se está yendo.
func _se_toca(nombre: StringName) -> bool:
	return _marco.is_visible_in_tree() and _ofrecidos.get(nombre, false)


## Donde el navegador no vibra, no pasa nada. `navigator.vibrate` no existe en todos.
func _vibrar_en_el_navegador(milisegundos: int) -> void:
	_evaluar_js.call("try { navigator.vibrate?.(%d); } catch (e) {}" % milisegundos)


## Fuera de la web no hay navegador donde evaluar.
func _evaluar_en_el_navegador(codigo: String) -> Variant:
	return JavaScriptBridge.eval(codigo) if OS.has_feature("web") else null


## En la ventanilla Esc pausa, y la salida es la del clic derecho.
func _sale_con_el_clic(de_esc: Pausa.Accion) -> bool:
	return de_esc == Pausa.Accion.PAUSAR and _ofrecido(BotonesTactiles.METODO_OFRECE_SALIDA)


func _ofrecido(metodo: StringName) -> bool:
	for nodo in get_tree().get_nodes_in_group(BotonesTactiles.GRUPO_CON_SALIDA):
		if nodo.call(metodo):
			return true
	return false


## El marco cubre la pantalla entera, para que el dedo apoye en cualquier lado; los botones van
## a las esquinas de `segura`, el área segura en unidades del marco.
func _acomodar(pantalla: Vector2) -> void:
	_pantalla = pantalla
	var unidad := unidad_de(pantalla)
	_marco.scale = Vector2.ONE * unidad
	_marco.size = pantalla / unidad
	var area := LienzoDeManada.area_segura(pantalla)
	var segura := Rect2(area.position / unidad, area.size / unidad)
	var vertical := pantalla.x < pantalla.y
	_controles[SALIDA].position = segura.position + ESQUINA_DE_LA_SALIDA
	var celular := _controles[CELULAR]
	celular.position = Vector2(
		segura.end.x - ESQUINA_DEL_CELULAR.x - celular.size.x,
		segura.position.y + ESQUINA_DEL_CELULAR.y
	)
	var esquinas := esquinas_de_los_botones(vertical)
	for nombre: StringName in esquinas:
		var control := _controles[nombre]
		control.position = segura.end - (esquinas[nombre] as Vector2) - control.size
	_acomodar_la_indicacion(vertical, segura)
	_celular.zona_del_boton = Rect2(celular.position * unidad, celular.size * unidad)
	_avisos.bajar((celular.position.y + celular.size.y + AIRE_BAJO_EL_CELULAR) * unidad)
	_hud.dejar_libres_los_controles(zona_libre(pantalla), pantalla, unidad)


func _acomodar_la_indicacion(vertical: bool, segura: Rect2) -> void:
	_deslizar.reset_size()
	_deslizar.position = (
		centro_de_la_indicacion(segura, vertical, _deslizar.size) - _deslizar.size / 2.0
	)


func _armar() -> void:
	_marco = Control.new()
	_marco.name = "Marco"
	_marco.visible = false
	_marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marco.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_marco)
	_armar_la_indicacion()
	_armar_el_joystick()
	var salida := _caja(SALIDA, LADO_DE_LA_SALIDA, _estilo(FONDO, BORDE, 2, 0.0))
	_armar_el_icono(SALIDA, salida, ICONO_PAUSA)
	_preparar_el_realce(SALIDA, 0.0)
	# El celular lo dibuja su pantalla, con su aviso: acá sólo está la zona que se toca.
	_caja(CELULAR, PantallaDelCelular.LADO_DEL_BOTON, StyleBoxEmpty.new())
	_preparar_el_realce(CELULAR, PantallaDelCelular.LADO_DEL_BOTON / 2.0)
	_armar_el_boton(AGARRAR, LADO_DEL_BOTON, ICONO_CAJA, BORDE)
	_armar_el_boton(INTERACTUAR, LADO_DE_INTERACTUAR, ICONO_MANO, BORDE_CALIDO)
	_armar_el_boton(EXAMINAR, LADO_DEL_BOTON, ICONO_OJO, BORDE)
	_armar_el_boton(AGACHARSE, LADO_DEL_BOTON, ICONO_AGACHARSE, BORDE)


func _armar_el_boton(nombre: StringName, lado: float, icono: Texture2D, borde: Color) -> void:
	var boton := _caja(nombre, lado, _estilo(FONDO, borde, 3, lado / 2.0))
	_armar_el_icono(nombre, boton, icono)
	_preparar_el_realce(nombre, lado / 2.0)


## El brillo es un panel propio detrás del ícono, con el realce y un resplandor que sale de él.
func _preparar_el_realce(nombre: StringName, radio: float) -> void:
	var redondeo := 0.0 if radio == 0.0 else radio + REALCE
	var apretada := _estilo(FONDO_APRETADO, BORDE, 3, redondeo)
	apretada.set_expand_margin_all(REALCE)
	apretada.shadow_color = BRILLO
	apretada.shadow_size = ALCANCE_DEL_BRILLO
	var caja := _controles[nombre]
	var halo := _panel(caja.size.x, apretada)
	halo.name = "Brillo"
	halo.visible = false
	caja.add_child(halo)
	caja.move_child(halo, 0)
	_halos[nombre] = halo
	_brillos[nombre] = FundidoDeControl.new(0.0, ReglasDelJugador.DURACION_DEL_BRILLO)


func _armar_el_joystick() -> void:
	var radio := LADO_DEL_JOYSTICK / 2.0
	var aro := _caja(
		JOYSTICK, LADO_DEL_JOYSTICK, _estilo(FONDO_DEL_JOYSTICK, BORDE_CALIDO, 3, radio)
	)
	_perilla = _panel(LADO_DE_LA_PERILLA, _estilo(BORDE, BORDE, 0, LADO_DE_LA_PERILLA / 2.0))
	_perilla.name = "Perilla"
	aro.add_child(_perilla)
	_poner_la_perilla(Vector2.ZERO)
	aro.visible = false


func _armar_la_indicacion() -> void:
	_deslizar = HBoxContainer.new()
	_deslizar.name = DESLIZAR
	_fundidos[DESLIZAR] = _un_fundido()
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


static func _un_fundido() -> FundidoDeControl:
	return FundidoDeControl.new(
		ReglasDelJugador.DURACION_DEL_FUNDIDO, ReglasDelJugador.DURACION_DEL_FUNDIDO
	)


func _caja(nombre: StringName, lado: float, estilo: StyleBox) -> Panel:
	var panel := _panel(lado, estilo)
	_agregar(nombre, panel, lado)
	return panel


func _agregar(nombre: StringName, control: Control, lado: float) -> void:
	_fundidos[nombre] = _un_fundido()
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


static func _panel(lado: float, estilo: StyleBox) -> Panel:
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
