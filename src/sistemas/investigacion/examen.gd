## Acerca a la cara lo que se lleva, deja girarlo, y avisa qué reveló.
##
## Va en `investigacion/` porque es el lado de la tensión que consume tiempo del turno y no
## cumple ninguna obligatoria: cada segundo mirando una lata es un segundo que no se repuso nada.
## Ése es el criterio de la carpeta, y es el mismo que deja a `Agarre` en `marco/`.
##
## **No conoce al jugador.** Que examinar clave la cámara y la caminata es real y necesario —sin
## eso, mirar un objeto lo rota Y gira la cámara al mismo tiempo, y no da rojo en ningún lado—,
## pero suspender es cosa de quien tiene al jugador adelante: acá sale `examen_iniciado` y la
## cáscara lo traduce a `suspender()`. Al revés, este sistema tendría que nombrar un nodo de
## `escenas/` y el gate de capas lo cazaría.
class_name Examen
extends Node

signal examen_iniciado(nodo: Node3D)
signal examen_terminado
signal objeto_revelado(datos: ObjetoDelAlmacen, es_nuevo: bool)
## La E con las manos vacías sobre algo con texto: el subtítulo de lo que se mira, sin examen.
signal pensamiento_pedido(texto: String)

## Capa visual exclusiva de lo examinado (capa 19). La cámara principal la excluye y la cámara
## del examen dibuja únicamente esta capa por encima del mundo.
const CAPA_VISUAL := 1 << 18

## `Agarre` es de la misma capa, y entra por `@export` en vez de buscarse con `get_node()` hacia
## arriba: una escena que se reacomoda rompería la ruta sin que nada avise hasta correrla.
@export var agarre: Agarre
@export var punto_de_examen: Node3D

## Los radianes por píxel del arrastre. Arranca en la de fábrica, y la cambia configuraciones
## junto con la de la mirada: los dos giros usan el mismo factor.
var sensibilidad: float = ReglasDelJugador.SENSIBILIDAD_DEL_MOUSE

var _hallazgos := Hallazgos.new()
var _examinando: Node3D = null
var _escala_de_mundo := Vector3.ONE
var _capas_originales: Dictionary = {}


func hallazgos() -> Hallazgos:
	return _hallazgos


func esta_examinando() -> bool:
	return _examinando != null


## Arranca el examen y devuelve si arrancó.
##
## Lo que se lleva le gana a lo enfocado. Con las manos vacías no hay examen: sólo lo no
## levantable revela, y lo que se mira se piensa con el texto que resolvió la cáscara, que es
## la que sabe qué se mira. Pensarlo no lo registra: el subtítulo no es la revelación.
func iniciar(enfocado: ObjetoDelAlmacen = null, texto_del_enfocado: String = "") -> bool:
	if _examinando != null or agarre == null:
		return false
	var datos := agarre.manos().sostenido()
	if datos == null:
		if enfocado != null and not enfocado.es_levantable():
			objeto_revelado.emit(enfocado, _hallazgos.registrar(enfocado))
		if not texto_del_enfocado.is_empty():
			pensamiento_pedido.emit(texto_del_enfocado)
		return false
	# Un punto sin cablear es un `.tscn` mal armado y no «no hay nada que examinar», y por eso
	# corta acá en vez de caer al pensamiento: sin el corte, la E con una lata en la mano revelaba
	# la puerta que se estaba mirando —lo contrario del orden que este método decide— y lo hacía
	# sin un solo error. Es el gemelo del punto de carga en `Agarre`.
	if punto_de_examen == null:
		push_error("Examen sin punto de examen cableado: revisar jugador.tscn")
		return false
	var nodo := agarre.mover_lo_sostenido(punto_de_examen)
	if nodo == null:
		return false
	# Una distancia fija dejaba la caja grande con las esquinas afuera del cuadro, y al girarla
	# le metía una esquina adentro de la cámara.
	var distancia := ReglasDeLosObjetos.distancia_de_examen(_radio(nodo))
	punto_de_examen.position = (
		Vector3.FORWARD * distancia
		+ Vector3.UP * distancia * ReglasDeLosObjetos.ELEVACION_DEL_EXAMEN
	)
	_examinando = nodo
	_escala_de_mundo = nodo.scale
	nodo.scale = _escala_de_mundo * datos.escala_de_examen
	_mover_a_capa_de_examen(nodo)
	examen_iniciado.emit(nodo)
	objeto_revelado.emit(datos, _hallazgos.registrar(datos))
	return true


## Devuelve el objeto a la mano y avisa que se terminó. Con nada en examen no hace nada:
## no puede emitir un aviso vacío.
func terminar() -> void:
	if _examinando == null:
		return
	_restaurar_capas_originales()
	_examinando.scale = _escala_de_mundo
	_examinando = null
	if agarre != null:
		agarre.devolver_a_la_mano()
	examen_terminado.emit()


## Devuelve si el examen se comió el clic de agarrar.
##
## Mientras hay algo pegado a la cara, el clic es para girarlo arrastrando: no agarra, no suelta,
## no coloca y no cierra. Soltar desde ahí lo dejaría caer contra la cámara, y este sistema se
## quedaría girando algo que se cayó al piso. Que la escena pregunte esto antes de pasarle el
## clic a `Agarre` es ruteo; qué hace el clic lo decide acá, que es donde está el estado.
func atajar_el_clic() -> bool:
	return _examinando != null


## La misma tecla abre y cierra, y ese `if` sobre el estado del examen vive acá: en la escena
## sería una regla del juego sin test, y los dos gates darían verde sobre ella.
func alternar(enfocado: ObjetoDelAlmacen = null, texto_del_enfocado: String = "") -> void:
	if _examinando == null:
		iniciar(enfocado, texto_del_enfocado)
	else:
		terminar()


## Gira lo examinado con las teclas de movimiento. Cuánto, lo dice el dominio.
func girar(entrada: Vector2, segundos: float) -> void:
	var giro := ReglasDeLosObjetos.giro_del_examen(entrada, segundos)
	_rotar(-giro.x, giro.y)


## Gira lo examinado con el mouse, sólo mientras se arrastra con el clic apretado.
##
## Reusa la sensibilidad de la mirada en vez de declarar una propia: es la misma unidad —radianes
## por píxel— y el mismo gesto, y dos números para lo mismo se separan el día que alguien ajuste
## uno solo.
func arrastrar(relativo: Vector2, con_el_clic: bool) -> void:
	if not con_el_clic:
		return
	var giro := relativo * sensibilidad
	_rotar(giro.x, giro.y)


## Gira lo examinado con el joystick derecho, en proporción a su inclinación y a la velocidad a
## fondo del giro de la vista: `x` a la derecha e `y` hacia abajo, como el arrastre del mouse.
func girar_con_el_joystick(inclinacion: Vector2, segundos: float) -> void:
	var giro := inclinacion * ReglasDelJugador.GIRO_DEL_JOYSTICK * segundos
	_rotar(giro.x, giro.y)


## Sin nada en examen no hace nada: el mouse y las teclas se usan todo el tiempo, también
## caminando.
func _rotar(sobre_el_vertical: float, sobre_el_horizontal: float) -> void:
	if _examinando == null:
		return
	# El giro va en el espacio del jugador y no en el del objeto —`rotate_y` y no
	# `rotate_object_local`—: si fuera local, después del primer giro el eje vertical del objeto
	# ya no es el vertical de la pantalla y el giro deja de hacer lo que se ve.
	_examinando.rotate_y(sobre_el_vertical)
	_examinando.rotate_x(sobre_el_horizontal)


## El radio de la esfera que envuelve lo que se ve del nodo, alrededor de su origen: es el punto
## sobre el que `_rotar()` lo gira.
##
## Se compone la transformación local de cada malla hasta el nodo, y no la global: fuera del
## árbol de escena la global devuelve la identidad, y el test mediría una caja sin escala.
static func _radio(nodo: Node3D) -> float:
	var radio := 0.0
	for visual: VisualInstance3D in nodo.find_children("*", "VisualInstance3D", true, false):
		var hasta_el_nodo := Transform3D.IDENTITY
		var actual: Node = visual
		var pertenece := true
		while actual != nodo and actual is Node3D:
			# Las gotas tienen coordenadas mundiales, aunque cuelguen del recipiente.
			if (actual as Node3D).top_level or not (actual as Node3D).visible:
				pertenece = false
				break
			hasta_el_nodo = (actual as Node3D).transform * hasta_el_nodo
			actual = actual.get_parent()
		if not pertenece:
			continue
		var limites := visual.get_aabb()
		for indice in 8:
			radio = maxf(radio, (hasta_el_nodo * limites.get_endpoint(indice)).length())
	return radio


func _mover_a_capa_de_examen(nodo: Node3D) -> void:
	_capas_originales.clear()
	for visual: VisualInstance3D in _visuales_propios(nodo):
		_capas_originales[visual] = visual.layers
		visual.layers = CAPA_VISUAL


func _restaurar_capas_originales() -> void:
	for visual: Variant in _capas_originales:
		if is_instance_valid(visual):
			(visual as VisualInstance3D).layers = _capas_originales[visual]
	_capas_originales.clear()


static func _visuales_propios(nodo: Node3D) -> Array[VisualInstance3D]:
	var propios: Array[VisualInstance3D] = []
	if nodo is VisualInstance3D:
		propios.append(nodo as VisualInstance3D)
	for visual: VisualInstance3D in nodo.find_children("*", "VisualInstance3D", true, false):
		var actual: Node = visual
		var pertenece := true
		while actual != nodo and actual is Node3D:
			# Las gotas tienen coordenadas mundiales y no deben viajar a la capa de examen.
			if (actual as Node3D).top_level:
				pertenece = false
				break
			actual = actual.get_parent()
		if pertenece:
			propios.append(visual)
	return propios
