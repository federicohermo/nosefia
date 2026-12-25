# gdlint:ignore=max-public-methods
## La cáscara del jugador: traduce el motor al dominio y de vuelta.
extends CharacterBody3D

## Se llaman por lo que pasó y no por lo que hay que hacer. Son el punto donde se cuelga
## agarrar y examinar: quien las emite no sabe quién las escucha.
signal objetivo_enfocado(objetivo: Node3D, distancia: float)
signal objetivo_perdido
signal uso_pedido(objetivo: Node3D)
signal uso_sobre_superficie_pedido(punto: Vector3, normal: Vector3, cuerpo: PhysicsBody3D)
signal consumo_pedido

## Las líneas de la referencia de controles, cuando cambian. Se arman una vez por paso de física
## con la mano y la mira de ese momento: un cambio de los dos en el mismo cuadro no publica una
## combinación intermedia.
signal referencia_cambiada(
	lineas: Array[ReferenciaDeControles.Linea],
	mano: ReferenciaDeControles.Familia,
	mira: ReferenciaDeControles.Familia
)

## Cuando la cadencia dice que toca un paso. No se emite por cuadro: ver `CadenciaDePasos`.
signal paso_dado

## Cuántos choques se piden por consulta al medir lo soltado contra el cuerpo. El motor corta ahí.
const TOPE_DE_CHOQUES := 32

## Cuánto se aparta lo soltado de lo que frenó el barrido, en metros, para caer sin rozarlo.
const HOLGURA_DE_LA_CAIDA := 0.01

## Resolución de la búsqueda del volumen libre para un útil largo junto a una pared.
const PASOS_DEL_UTIL_EN_LA_MANO := 64

## Tramo máximo frente al torso que se explora cuando la esquina de la caja (0.431 m) solapa
## una pared lateral o trasera al girar a 45° con la cápsula (0.40 m). Es menor que el ancho de
## cualquier pared y evita saltar al otro lado de un tabique.
const MARGEN_ESQUINA_DE_LA_CAJA := 0.08
const PASOS_DE_LA_CAJA := 8
const PASOS_CORRECCION_DE_LA_CAJA := 8
const HOLGURA_DE_LA_CAJA := 0.002
const PASO_GRILLA_CANCELACION := 0.35
const RADIO_MAX_GRILLA_CANCELACION := 6.0
const TOPE_CELDAS_CANCELACION := 1500
const ESCALON_MAX_CANCELACION := 0.45
const DISTANCIAS_DE_MIRA_CANCELACION: Array[float] = [0.65, 0.90, 1.15, 1.45]
const DIRECCIONES_DE_CARAS: Array[Vector3] = [
	Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK
]

## La capa 3: los envases que hay en las góndolas. Sólo las manos y la caja la miran; el cuerpo del
## jugador y lo soltado no, porque dónde se apoya y dónde cae lo sigue decidiendo el metal.
const CAPA_DE_LA_MERCADERIA := 4

## El método con que lo fijo dice su texto al examinarlo: no tiene `datos` que lo digan.
const METODO_TEXTO_AL_EXAMINAR := &"texto_al_examinar"
## Los puestos traducen sus hechos a un contexto de gestos sin ejecutar la interacción.
const METODO_CONTEXTO := &"contexto_de_interaccion"

## Para leer qué enfoca la mira: una caja del depósito y un casillero de la góndola. Son cáscara
## y no declaran `class_name`.
const NotaDelLocal := preload("res://src/escenas/objetos/nota_pegada.gd")
const CajaDelDeposito := preload("res://src/escenas/objetos/caja_de_productos.gd")
const Casillero := preload("res://src/escenas/puestos/zona_de_reposicion.gd")
const ManchaEnElPiso := preload("res://src/escenas/objetos/mancha_en_el_piso.gd")
const ContenedorDelLocal := preload("res://src/escenas/puestos/contenedor_de_basura.gd")
const TapaDelContenedorLocal := preload("res://src/escenas/puestos/tapa_del_contenedor.gd")

## Los dos sistemas de agarrar, por `@export` y no por `@onready`: un `@onready` se resuelve
## recién al entrar la escena al árbol, y entonces `id_en_la_mano()` se caería sobre un jugador
## apenas instanciado — que es como lo instancia todo test de esta escena. Tampoco son autoloads:
## está medido que `gate_de_capas.py` no ve uno nombrado por su nombre global, o sea que esa
## puerta cruzaría capas sin dejar rastro.
@export var agarre: Agarre
@export var examen: Examen
## Los controles del modo táctil. Sin ellos se juega igual con teclado, mouse o joystick.
@export var _controles_tactiles: ControlesTactiles

## Lo que un puesto cuenta de lo que se mira, antes de lo que el objeto dice de sí: la caja del
## depósito dice cuántas tiene, y eso lo sabe el puesto de esta noche. Lo cablea la escena; sin
## él, cada cosa dice sólo su propio texto.
var texto_contado: Callable

## Reserva comercial de las tres góndolas, separada de sus apoyos físicos precisos.
var muebles_con_reserva: Array[PhysicsBody3D] = []

## Se arma en la declaración y no en `_ready()` a propósito: así un test puede instanciar la
## escena sin entrarla al árbol y el control ya existe. Entrar la escena al árbol haría correr
## `_ready()`, que toca el cursor y conecta sistemas — dos cosas que en headless no significan nada.
var _mirada := Mirada.new(
	ReglasDelJugador.SENSIBILIDAD_DEL_MOUSE,
	ReglasDelJugador.PITCH_MINIMO,
	ReglasDelJugador.PITCH_MAXIMO
)
var _control := ControlDelJugador.new(_mirada, ReglasDelJugador.VELOCIDAD_DE_CAMINATA)

var _cadencia := CadenciaDePasos.new()

## Los cuerpos que ya recibieron su patada y siguen pisados: una patada por cada entrada al área.
var _pateados: Array[Node3D] = []

# Adaptadores del motor: permiten medir solicitudes sin capturar el cursor del runner.
var _en_web := OS.has_feature("web")
var _leer_cursor: Callable = func() -> Input.MouseMode: return Input.mouse_mode
var _escribir_cursor: Callable = func(modo: Input.MouseMode) -> void: Input.mouse_mode = modo

## Quienes atienden cada objetivo declaran sus gestos sin ejecutarlos.
var _consultas_de_interaccion: Array[Callable] = []
var _uso_primario := false

## La pausa detiene el árbol, y con él este nodo: la declara el cableado.
var _en_pausa := false

## Lo último publicado: sólo se vuelve a publicar si cambia.
var _referencia: Array[ReferenciaDeControles.Linea] = []
## Las familias de la mano y de la mira publicadas junto con las líneas.
var _familias := Vector2i.ZERO
## Lo que se atiende mientras el control está suspendido; la mira no lo ve.
var _atendiendo := ReferenciaDeControles.Familia.NINGUNA

## Lo que la mira tiene adelante ahora mismo. Se guarda el nodo y no el `id` porque agarrar
## necesita el `Node3D`; el dominio sigue viendo sólo el `int` que le pasa `_leer_la_mira()`.
var _enfocado: Node3D = null

## Cuánto mide ahora el brazo de cada mano. Es estado del dibujo y no del juego: el brazo del
## motor contesta el lugar libre de golpe, y cuánto de ese salto se recorre por cuadro lo decide
## `RetornoDeLaMano`.
var _largo_de_carga := 0.0
var _largo_de_producto := 0.0
var _largo_de_la_caja := 0.0
var _desplazamiento_de_la_caja := Vector3.ZERO
var _frente_ocupado := false
var _caja_largo_valido := 0.0
var _caja_offset_valido := Vector3.ZERO
var _caja_yaw_valido := 0.0
var _caja_posicion_valida := Vector3.ZERO
var _tiene_pose_valida_de_la_caja := false
var _util_en_mano: RigidBody3D = null
var _util_pose_valida := Transform3D.IDENTITY
var _util_yaw_valido := 0.0
var _util_pitch_valido := 0.0
var _util_posicion_valida := Vector3.ZERO
var _tiene_pose_valida_del_util := false
var _nodo_previo_al_agarre: Node3D = null
var _pose_previa_al_agarre := Transform3D.IDENTITY

## Lo que el barrido de la caja no ve: lo mismo que excluyen los brazos, que no lo devuelven.
var _excluidos: Array[RID] = []

## Si el giro dibujado todavía va atrás de la mirada. Mientras tanto se lo reescribe cada cuadro,
## y sólo entonces: un test que apunta la cámara a mano no la pierde en el cuadro siguiente.
var _girando_el_dibujo := false

## La vista encuadrada se mantiene en el mundo aunque el giro dibujado alcance al control.
var _asomado := false
var _vista_asomada := Transform3D.IDENTITY
var _camara_en_reposo := Transform3D.IDENTITY

## La última altura que se escribió en la cámara. Con la vista quieta no se la vuelve a escribir.
var _altura_escrita := ReglasDelJugador.ALTURA_DE_LA_CAMARA

## Al volver no se dibuja de nuevo el giro atrasado: sólo se espera que alcance al efectivo.
var _retomando_la_vista := false
var _vista_de_salida := false

## El yaw va acá y no al cuerpo, que es la receta de Godot para mirar con el mouse: el cuerpo se
## dibuja interpolado entre dos pasos de física, y este nodo no. Así la caminata sale pareja y el
## giro no espera al paso siguiente. Su interpolación apagada está en el `.tscn`.
@onready var _giro: Node3D = $Giro
@onready var _camara: Camera3D = $Giro/Camara
@onready var _campo: Area3D = $Giro/Camara/CampoDeInteraccion

## Los dos brazos que miden cuánto lugar hay para lo que se lleva.
@onready var _brazo_de_carga: SpringArm3D = $Giro/Camara/BrazoDeCarga
@onready var _brazo_de_producto: SpringArm3D = $Giro/Camara/BrazoDeProducto

## El brazo de la caja gira con el yaw y no con la cámara: pegado al pitch taparía la mira.
@onready var _brazo_de_la_caja: SpringArm3D = $Giro/BrazoDeCaja
@onready var _punto_de_la_caja: Node3D = $Giro/PuntoDeCaja

## La caja ocupa lugar: mientras se la lleva, el jugador no puede acercarse a una pared más de lo
## que la caja mide. La forma es hija del cuerpo y no del giro, porque sólo así choca.
@onready var _forma_de_la_caja: CollisionShape3D = $FormaDeLaCaja

## El cuerpo del jugador: lo soltado que queda metido en él cae al lado.
@onready var _forma_del_cuerpo: CollisionShape3D = $Cuerpo

## Lo que pisa el jugador: las unidades del piso entran acá sin chocar con él, y se patean.
@onready var _pies: Area3D = $Pies

## La capa transparente que dibuja lo examinado por encima del mundo y debajo del HUD.
@onready var _contenedor_de_examen: SubViewportContainer = $CapaDeExamen/ContenedorDeExamen
@onready var _vista_de_examen: SubViewport = $CapaDeExamen/ContenedorDeExamen/VistaDeExamen
@onready
var _camara_de_examen: Camera3D = $CapaDeExamen/ContenedorDeExamen/VistaDeExamen/CamaraDeExamen


func _ready() -> void:
	_aplicar_el_modo_del_cursor()
	_aplicar_la_rotacion()
	# Los brazos barren desde el hombro, que está adentro de la propia cápsula. Está medido que
	# un barrido que arranca solapado se descarta entero: sin esta exclusión el brazo nunca
	# acorta y lo que se lleva en la mano vuelve a meterse en la madera.
	# Y barren antes de que el cuerpo los lea: con la misma prioridad el padre va primero y lee el
	# largo del paso anterior.
	_excluidos.append(get_rid())
	for brazo: SpringArm3D in find_children("*", "SpringArm3D", true, false):
		brazo.add_excluded_object(get_rid())
		brazo.process_physics_priority = process_physics_priority - 1
		# Lo que se lleva se acerca a la cámara en vez de quedar entre los envases. La máscara se
		# suma acá y no en la escena: el barrido de la caja y las consultas de forma de los útiles
		# leen la de su brazo, y así las tres manos miran lo mismo.
		brazo.collision_mask |= CAPA_DE_LA_MERCADERIA
	# Estirados desde el primer cuadro: arrancar en cero haría que las manos salgan del hombro
	# a la vista del jugador cada vez que empieza una jornada.
	_largo_de_carga = _brazo_de_carga.spring_length
	_largo_de_producto = _brazo_de_producto.spring_length
	_largo_de_la_caja = _brazo_de_la_caja.spring_length
	# Examinar clava la cámara y la caminata. Se cablea acá y no adentro de `Examen` porque
	# `sistemas/` no puede nombrar un nodo de `escenas/`: allá se emite lo que pasó, acá se
	# traduce a lo que hay que hacer.
	_vista_de_examen.msaa_3d = get_viewport().msaa_3d
	examen.examen_iniciado.connect(_al_empezar_a_examinar)
	examen.examen_terminado.connect(_al_terminar_de_examinar)
	agarre.objeto_agarrado.connect(_al_agarrar)
	agarre.objeto_soltado.connect(_devolver_al_mundo)
	if _controles_tactiles != null:
		referencia_cambiada.connect(_controles_tactiles.pintar_referencia)
		_controles_tactiles.mirada_deslizada.connect(_al_deslizar_la_mirada)
		_controles_tactiles.seguir_al_jugador(suspendido, examen.esta_examinando)


## Deja de chocar con el detalle de un mueble: el cuerpo y los brazos chocan con su contorno.
##
## **El detalle es caro de rozar.** La colisión de una góndola es su malla entera, con cada
## chapa, labio y agujero del panel. La cápsula que camina pegada al lateral de una cabecera
## prueba contacto contra cientos de triángulos en cada paso: está medido en 5,4 ms por paso en
## escritorio contra 0,7 con una caja, y en la web el cuadro llegaba a 80 ms. El detalle sigue
## ahí para lo que sí lo necesita: los productos que caen y los rayos de la mira.
## La sensibilidad de configuraciones: la vista y el examen giran con el mismo factor.
func ajustar_sensibilidad(radianes_por_pixel: float) -> void:
	_mirada.cambiar_sensibilidad(radianes_por_pixel)
	examen.sensibilidad = radianes_por_pixel


func ajustar_energia(multiplicador: float) -> void:
	_control.multiplicador_de_energia = multiplicador


func ignorar_el_detalle(cuerpo: PhysicsBody3D) -> void:
	add_collision_exception_with(cuerpo)
	_excluidos.append(cuerpo.get_rid())
	for brazo: SpringArm3D in find_children("*", "SpringArm3D", true, false):
		brazo.add_excluded_object(cuerpo.get_rid())


func _unhandled_input(evento: InputEvent) -> void:
	# En modo táctil un mouse es la copia de un toque: la interfaz ya lo atendió, y sobre el local
	# no toma el cursor, no agarra, no usa y no gira. Lo examinado sí se gira arrastrando.
	var tactil := DetectorDeModoDeEntrada.tactil_activo()
	# El giro se descarta con el cursor suelto porque en `MOUSE_MODE_VISIBLE` el motor sigue
	# entregando el `relative` del mouse: sin este filtro, mover el mouse hasta el botón de la
	# pausa gira la cámara todo el camino.
	#
	# El mismo `relative` va a `Examen` cuando el cursor NO está tomado, que es lo que pasa
	# mientras se examina algo —examinar suspende—. No hay un `if` sobre el examen acá:
	# `arrastrar()` decide con el estado del examen y del clic.
	if evento is InputEventMouseMotion:
		var movimiento := evento as InputEventMouseMotion
		if (
			not tactil
			and _el_cursor_esta_tomado()
			and (not _en_web or _leer_cursor.call() == Input.MOUSE_MODE_CAPTURED)
		):
			_control.girar(movimiento.relative)
			_aplicar_la_rotacion()
		else:
			var con_el_clic := movimiento.button_mask & MOUSE_BUTTON_MASK_LEFT != 0
			examen.arrastrar(movimiento.relative, con_el_clic)
		return
	if tactil and evento is InputEventMouseButton:
		return
	if (
		_en_web
		and evento is InputEventMouseButton
		and evento.is_pressed()
		and _control.clic_es_para_tomar_el_cursor(_leer_cursor.call() == Input.MOUSE_MODE_CAPTURED)
	):
		get_viewport().set_input_as_handled()
		_aplicar_el_modo_del_cursor(true)
		return
	if evento.is_action_pressed(ReglasDeLosObjetos.ACCION_AGARRAR):
		# Quién se come el clic lo contesta `Examen`, que es el que sabe si hay algo pegado a la
		# cara. Acá sólo se lo pasa al que quedó: esto es ruteo, no una regla del juego.
		if not examen.atajar_el_clic() and not _control.esta_suspendido():
			_despachar_gesto(true)
	elif evento.is_action_pressed(ReglasDelJugador.ACCION_USAR):
		if not _control.esta_suspendido():
			_despachar_gesto(false)
	elif evento.is_action_pressed(ReglasDeLosObjetos.ACCION_EXAMINAR):
		# Con otra pantalla encima, la E no abre un examen: al cerrarlo reanudaría al jugador.
		if examen.esta_examinando() or not _control.esta_suspendido():
			examen.alternar(_datos_de(_enfocado), texto_al_examinar_de(_enfocado))
	# Q se resuelve en la raíz; puede suspender después de este callback.
	if (
		evento.is_pressed()
		and not evento.is_echo()
		and not evento.is_action_pressed(Celular.ACCION)
	):
		tomar_el_cursor_desde_entrada()


func _despachar_gesto(primario: bool) -> void:
	var sostenido: ObjetoDelAlmacen = null if agarre == null else agarre.manos().sostenido()
	var contexto := _contexto_sobre(_enfocado, sostenido)
	var ruta := ReferenciaDeControles.ruta(
		primario, contexto, _control.esta_suspendido() or _en_pausa
	)
	var acciones: Dictionary[ReferenciaDeControles.Ruta, Callable] = {
		ReferenciaDeControles.Ruta.GENERICA: _interactuar,
		ReferenciaDeControles.Ruta.PEDIR_USO: _pedir_uso,
		ReferenciaDeControles.Ruta.ACCIONAR:
		func() -> void: _enfocado.call(ReglasDeLosObjetos.METODO_ACCIONAR),
		ReferenciaDeControles.Ruta.INTERACTUAR:
		func() -> void: _enfocado.call(ReglasDeLosObjetos.METODO_INTERACTUAR),
		ReferenciaDeControles.Ruta.USAR:
		func() -> void: _enfocado.call(ReglasDeLosObjetos.METODO_USAR),
		ReferenciaDeControles.Ruta.IGNORAR: func() -> void: pass,
	}
	_uso_primario = primario
	acciones[ruta].call()


func uso_es_primario() -> bool:
	return _uso_primario


func _pedir_uso() -> void:
	if _enfocado == null:
		var sostenido: ObjetoDelAlmacen = null if agarre == null else agarre.manos().sostenido()
		if (
			sostenido is UnidadDeProducto
			and (sostenido as UnidadDeProducto).producto != null
			and Catalogo.es_consumible((sostenido as UnidadDeProducto).producto.id)
		):
			consumo_pedido.emit()
			return
		_usar_la_superficie_mirada()
	else:
		uso_pedido.emit(_enfocado)


func _usar_la_superficie_mirada() -> void:
	if _camara == null or not is_inside_tree():
		return
	var ojo := _camara.global_position
	var consulta := PhysicsRayQueryParameters3D.create(
		ojo, ReglasDelJugador.fin_de_la_mira(ojo, -_camara.global_basis.z), _campo.collision_mask
	)
	consulta.exclude = [get_rid()]
	var golpe := get_world_3d().direct_space_state.intersect_ray(consulta)
	if not golpe.is_empty() and golpe.collider is PhysicsBody3D:
		uso_sobre_superficie_pedido.emit(golpe.position, golpe.normal, golpe.collider)


## **El clic se lo gasta quien hace algo con él, y sólo ése.** Tener `interactuar()` es la
## declaración de que el clic izquierdo es suyo: los puestos lo resuelven por señal y contestan
## `null` —el estante coloca—, y soltar además sería un segundo efecto del
## mismo clic; las cajas contestan sus datos, y eso es lo que se agarra.
##
## **Lo que está en el grupo pero no tiene el método no se gasta nada**, y ésa es la diferencia
## que antes no existía: el corte miraba si había algo enfocado, así que la mancha del piso
## —que no declara un uso con cualquier objeto ni contesta nada acá— se comía el clic.
## Llevando una caja y con la mira sobre un charco, soltar no hacía nada, sin un solo aviso.
func _interactuar() -> void:
	var datos: ObjetoDelAlmacen = null
	if _enfocado != null and _enfocado.has_method(ReglasDeLosObjetos.METODO_INTERACTUAR):
		datos = _enfocado.call(ReglasDeLosObjetos.METODO_INTERACTUAR)
		if datos == null:
			return
	elif _enfocado != null and _enfocado.has_method(ReglasDeLosObjetos.METODO_ACCIONAR):
		# Lo fijo se abre con el mismo clic y no suelta lo que se lleva.
		_enfocado.call(ReglasDeLosObjetos.METODO_ACCIONAR)
		return
	if agarre.manos().sostenido() == null and _enfocado is RigidBody3D:
		var cuerpo := _enfocado as RigidBody3D
		if _es_candidato_a_cancelacion(cuerpo) and not _puede_devolver_sin_riesgo(cuerpo):
			_nodo_previo_al_agarre = null
			return
		_nodo_previo_al_agarre = cuerpo
		_pose_previa_al_agarre = cuerpo.global_transform
	else:
		_nodo_previo_al_agarre = null
	agarre.alternar(datos, _enfocado)


func _physics_process(delta: float) -> void:
	# El dominio decide el modo. La física libera en ambos motores; en web la captura espera
	# un callback de entrada activo. Nativo escribe sólo si el modo cambió.
	_aplicar_el_modo_del_cursor()
	if _vista_de_salida:
		return

	if not is_on_floor():
		velocity += get_gravity() * delta

	var horizontal := velocidad_pedida()
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	var antes := global_position
	move_and_slide()
	_contar_el_paso(global_position - antes)
	_empujar_lo_que_estorba()
	_patear_lo_que_pisa(horizontal)

	if _frente_ocupado:
		_acomodar_la_caja(delta)
	_acomodar_las_manos(delta)
	_leer_la_mira()
	_publicar_la_referencia()


## La velocidad que se le pide al cuerpo. El cuerpo en la mano dice si es una caja grande o un balde
## con agua, y el dominio decide si eso frena al correr.
func velocidad_pedida() -> Vector3:
	var cuerpo := agarre.cuerpo_sostenido()
	var balde_con_agua: bool = (
		cuerpo != null and cuerpo.get(ReglasDeLosObjetos.PROPIEDAD_CON_AGUA) == true
	)
	var caja_grande: bool = (
		cuerpo != null
		and cuerpo.has_method(ReglasDeLosObjetos.METODO_ES_GRANDE)
		and cuerpo.call(ReglasDeLosObjetos.METODO_ES_GRANDE) == true
	)
	return _control.velocidad(
		_entrada_al_caminar(),
		Input.is_action_pressed(ReglasDelJugador.ACCION_CORRER),
		id_en_la_mano(),
		balde_con_agua,
		caja_grande
	)


## Lee la acción y escribe la altura que el dominio contesta, sólo cuando cambia: un test que
## apunta la cámara a mano no la pierde. Encuadrado en una ventanilla la cámara está en el mundo y
## no se toca.
func _acomodar_la_vista(delta: float) -> void:
	var altura := _control.altura_de_la_vista(
		Input.is_action_pressed(ReglasDelJugador.ACCION_AGACHARSE), delta
	)
	if not _asomado and altura != _altura_escrita:
		_camara.position.y = altura
		_altura_escrita = altura


## Cuenta lo que el cuerpo se movió de verdad sobre el piso: contra una pared, nada. Lo vertical
## no es caminar.
func _contar_el_paso(recorrido: Vector3) -> void:
	if _cadencia.avanzar(Vector2(recorrido.x, recorrido.z).length()):
		paso_dado.emit()


func _process(delta: float) -> void:
	if _vista_de_salida:
		return
	# Lo examinado cuelga de la cámara, que no se interpola: girarlo en el paso de física lo
	# dibujaría a saltos.
	examen.girar(_entrada(), delta)
	_mirar_con_el_joystick(delta)
	_seguir_el_paso(delta)
	_acomodar_la_vista(delta)
	_control.avanzar_el_dibujo(delta)
	var atrasado := _control.giro_atrasado()
	if atrasado or _girando_el_dibujo or _retomando_la_vista:
		_aplicar_la_rotacion()
	_girando_el_dibujo = atrasado
	_retomando_la_vista = _retomando_la_vista and atrasado
	if _asomado:
		_camara.global_transform = _vista_asomada
	if examen.esta_examinando():
		_sincronizar_camara_de_examen()


## El dedo en la mitad derecha gira como el mouse: con la sensibilidad vigente y sumándose a él.
func _al_deslizar_la_mirada(recorrido: Vector2) -> void:
	_control.girar(recorrido)
	_aplicar_la_rotacion()


## Con el joystick de la pantalla, la vista sigue al paso. Cuánto gira lo decide el dominio.
func _seguir_el_paso(delta: float) -> void:
	if _controles_tactiles == null:
		return
	var paso := _controles_tactiles.paso_tactil()
	if paso.is_zero_approx():
		return
	_control.girar_al_paso(paso, delta)
	_aplicar_la_rotacion()


## Con el joystick de la pantalla el paso va en curva: hacia adelante de la vista, que gira hacia
## el lado de la perilla. Con teclado, mouse o mando, el paso es el de la entrada.
func _entrada_al_caminar() -> Vector2:
	var entrada := _entrada()
	if _controles_tactiles != null and _controles_tactiles.camina_con_el_joystick():
		return ReglasDelJugador.paso_en_curva(entrada)
	return entrada


## `Input.get_vector` ya devuelve `x` a la derecha e `y` adelante, que es la convención con la
## que `Caminata` y el giro del examen están escritos. El orden de los cuatro argumentos es
## (negativo_x, positivo_x, negativo_y, positivo_y).
func _entrada() -> Vector2:
	return Input.get_vector(
		ReglasDelJugador.ACCION_IZQUIERDA,
		ReglasDelJugador.ACCION_DERECHA,
		ReglasDelJugador.ACCION_ATRAS,
		ReglasDelJugador.ACCION_ADELANTE
	)


## El joystick derecho gira la vista, o lo examinado cuando el cursor está suelto: el mismo reparto
## que el mouse. La inclinación ya sale con la zona muerta de las acciones, y cuánto gira lo decide
## el dominio. En la `y` positiva se mira hacia abajo, como el delta del mouse.
func _mirar_con_el_joystick(delta: float) -> void:
	var inclinacion := Input.get_vector(
		ReglasDelJugador.ACCION_MIRAR_IZQUIERDA,
		ReglasDelJugador.ACCION_MIRAR_DERECHA,
		ReglasDelJugador.ACCION_MIRAR_ARRIBA,
		ReglasDelJugador.ACCION_MIRAR_ABAJO
	)
	if inclinacion == Vector2.ZERO:
		return
	if _el_cursor_esta_tomado():
		_control.girar_con_el_joystick(inclinacion, delta)
		_aplicar_la_rotacion()
	else:
		examen.girar_con_el_joystick(inclinacion, delta)


## Le pasa a lo chocado el paso que no se pudo dar, para que se corra en vez de tapar el paso.
##
## Quién puede recibirlo lo dice el nombre de un método, igual que interactuar: acá no se nombra
## ninguna escena. Cuánto se corre lo decide quien recibe, con el número del dominio.
func _empujar_lo_que_estorba() -> void:
	for indice in get_slide_collision_count():
		var choque := get_slide_collision(indice)
		var estorbo := choque.get_collider() as Node
		if estorbo != null and estorbo.has_method(ReglasDeLosObjetos.METODO_EMPUJAR):
			estorbo.call(ReglasDeLosObjetos.METODO_EMPUJAR, choque.get_remainder())


## A cada cuerpo que entra al área de los pies le pide al dominio su patada y se la da.
##
## Se lee el área en cada paso y no la señal de entrada: la señal sale mientras el motor vacía sus
## consultas, y ahí no se puede cambiar un cuerpo. Qué se patea y hacia dónde lo decide el dominio;
## el que no se patea devuelve cero y no se anota, para que lo pise de nuevo cuando camine.
func _patear_lo_que_pisa(horizontal: Vector3) -> void:
	var pisados: Array[Node3D] = []
	for cuerpo in _pies.get_overlapping_bodies():
		var unidad := cuerpo as RigidBody3D
		if unidad == null or unidad.freeze:
			continue
		if unidad in _pateados:
			pisados.append(unidad)
			continue
		var impulso := Patada.impulso(
			horizontal, unidad.global_position - global_position, _datos_de(unidad)
		)
		if not impulso.is_zero_approx():
			unidad.apply_central_impulse(impulso * unidad.mass)
			pisados.append(unidad)
	_pateados = pisados


## Corre las dos manos sobre el eje de su brazo, hasta donde haya lugar.
##
## El brazo no mueve a nadie: los puntos cuelgan de la cámara y no de él, así que la única
## escritura sobre ellos es ésta. Colgarlos del brazo sería más corto, pero entonces el motor
## les escribiría la posición entera cada cuadro y el suavizado no tendría dónde entrar.
func _acomodar_las_manos(delta: float) -> void:
	var cuerpo := _cuerpo_en_mano_de_carga()
	if _es_util_vertical(cuerpo):
		_largo_de_carga = _brazo_de_carga.spring_length
		agarre.punto_de_carga.position = (
			_brazo_de_carga.transform * Vector3(0.0, 0.0, _largo_de_carga)
		)
	else:
		_largo_de_carga = _acomodar(_brazo_de_carga, agarre.punto_de_carga, _largo_de_carga, delta)
	if cuerpo != null:
		_acomodar_cuerpo_de_carga(cuerpo, delta)
	_largo_de_producto = _acomodar(
		_brazo_de_producto, agarre.punto_de_producto, _largo_de_producto, delta
	)
	_acomodar_el_producto()


## El bidón cuelga de un nodo intermedio en `punto_de_carga`, que queda vacío al soltarlo.
func _cuerpo_en_mano_de_carga() -> RigidBody3D:
	if agarre == null or agarre.punto_de_carga == null:
		return null
	var carga := agarre.punto_de_carga
	for indice in carga.get_child_count():
		var hijo := carga.get_child(indice)
		if hijo is RigidBody3D and _datos_de(hijo) != null:
			return hijo as RigidBody3D
		if hijo.get_child_count() == 0:
			continue
		for subindice in hijo.get_child_count():
			var nieto := hijo.get_child(subindice)
			if nieto is RigidBody3D and _datos_de(nieto) != null:
				return nieto as RigidBody3D
		for nodo: RigidBody3D in hijo.find_children("*", "RigidBody3D", true, false):
			if _datos_de(nodo) != null:
				return nodo
	return null


func _es_util_vertical(cuerpo: RigidBody3D) -> bool:
	if cuerpo == null:
		return false
	var datos := _datos_de(cuerpo)
	return datos != null and not datos.es_largo and cuerpo.has_method("resguardar_en_mano")


func _util_vertical_en_mano() -> RigidBody3D:
	var cuerpo := _cuerpo_en_mano_de_carga()
	return cuerpo if _es_util_vertical(cuerpo) else null


func _tiene_util_vertical_en_mano() -> bool:
	return _util_vertical_en_mano() != null


func _al_agarrar(nodo: Node3D) -> void:
	if nodo != _nodo_previo_al_agarre:
		_nodo_previo_al_agarre = null
	if _brazo_de_carga != null:
		_largo_de_carga = _brazo_de_carga.spring_length
		if agarre != null and agarre.punto_de_carga != null:
			agarre.punto_de_carga.position = (
				_brazo_de_carga.transform * Vector3(0.0, 0.0, _largo_de_carga)
			)
	if _brazo_de_producto != null:
		_largo_de_producto = _brazo_de_producto.spring_length
	_limpiar_pose_valida_del_util()


## El uso ya habilitó el contacto con su recipiente. Descarta el retroceso previo contra él.
func preparar_el_uso_en_la_mano() -> void:
	_largo_de_carga = _brazo_de_carga.get_hit_length()
	agarre.punto_de_carga.position = (_brazo_de_carga.transform * Vector3(0, 0, _largo_de_carga))
	_acomodar_lo_largo()


## Mueve un punto sobre el eje de su brazo y devuelve el largo que quedó.
func _acomodar(brazo: SpringArm3D, punto: Node3D, largo: float, delta: float) -> float:
	if brazo == null or punto == null:
		return largo
	var siguiente := RetornoDeLaMano.siguiente(largo, brazo.get_hit_length(), delta)
	punto.position = brazo.transform * Vector3(0.0, 0.0, siguiente)
	return siguiente


## La esfera del brazo protege la mano. La forma del objeto protege su extremo y sus costados,
## incluida la posición transitoria de la mopa al mojarla.
func _acomodar_lo_largo(delta: float = -1.0) -> void:
	var cuerpo := _cuerpo_en_mano_de_carga()
	if cuerpo != null:
		_acomodar_cuerpo_de_carga(cuerpo, delta)


func _acomodar_cuerpo_de_carga(nodo: RigidBody3D, delta: float = -1.0) -> void:
	if _es_util_vertical(nodo):
		if nodo != _util_en_mano:
			_limpiar_pose_valida_del_util()
			_util_en_mano = nodo
		if nodo.call("resguardar_en_mano", _camara, _cabe_el_util, delta) and _util_cabe_todo(nodo):
			_guardar_pose_valida_del_util(nodo)
			return
		if _resguardar_pose_valida_del_util(nodo):
			return
		_resolver_o_cancelar_util_bloqueado(nodo)
		return
	var retroceso := _retroceso_libre(nodo)
	if retroceso == 0.0:
		return
	_largo_de_carga -= retroceso
	agarre.punto_de_carga.position = _brazo_de_carga.transform * Vector3(0, 0, _largo_de_carga)


func _limpiar_pose_valida_del_util() -> void:
	_util_en_mano = null
	_tiene_pose_valida_del_util = false


func _guardar_pose_valida_del_util(cuerpo: RigidBody3D) -> void:
	_util_en_mano = cuerpo
	_util_pose_valida = cuerpo.global_transform
	_util_yaw_valido = _giro.rotation.y
	_util_pitch_valido = _camara.rotation.x
	_util_posicion_valida = global_position
	_tiene_pose_valida_del_util = true


func _util_cabe_todo(cuerpo: RigidBody3D) -> bool:
	return (
		cuerpo.has_method("cabe_delante_de_la_camara")
		and cuerpo.call("cabe_delante_de_la_camara", _camara)
		and _util_en_alcance_en_camara(cuerpo)
		and _cabe_el_util(cuerpo)
	)


func _util_en_alcance_en_camara(cuerpo: RigidBody3D) -> bool:
	if not cuerpo.has_method("esta_al_alcance"):
		return true
	return bool(cuerpo.call("esta_al_alcance", _camara))


func _base_vertical_de_camara(cuerpo: RigidBody3D) -> Basis:
	var derecha := _camara.global_basis.x
	derecha.y = 0.0
	if derecha.length_squared() < 0.000001:
		return cuerpo.global_basis.orthonormalized()
	derecha = derecha.normalized()
	return Basis(derecha, Vector3.UP, derecha.cross(Vector3.UP))


func _resguardar_pose_valida_del_util(cuerpo: RigidBody3D) -> bool:
	if _tiene_pose_valida_del_util and cuerpo == _util_en_mano:
		cuerpo.global_transform = _util_pose_valida
		if _util_cabe_todo(cuerpo):
			_guardar_pose_valida_del_util(cuerpo)
			return true
		if _limitar_vista_para_el_util(cuerpo):
			_guardar_pose_valida_del_util(cuerpo)
			return true
	if _retroceder_util_valido(cuerpo):
		_guardar_pose_valida_del_util(cuerpo)
		return true
	if (
		cuerpo.has_method("resguardar_en_mano")
		and cuerpo.call("resguardar_en_mano", _camara, _cabe_el_util, -1.0)
		and _util_cabe_todo(cuerpo)
	):
		_guardar_pose_valida_del_util(cuerpo)
		return true
	return false


func _resolver_o_cancelar_util_bloqueado(cuerpo: RigidBody3D) -> void:
	var yaw_actual := _giro.rotation.y
	var pos_actual := global_position
	var atras := _giro.global_basis.z
	atras.y = 0.0
	if atras.length_squared() > 0.000001:
		atras = atras.normalized()
		for dist: float in [0.05, 0.10, 0.15, 0.20, 0.25, 0.30, 0.40]:
			if _mover_y_probar_util(cuerpo, pos_actual + atras * dist, yaw_actual):
				return
	for paso in range(1, 13):
		var delta_yaw := deg_to_rad(15.0 * paso)
		if _mover_y_probar_util(cuerpo, pos_actual, yaw_actual + delta_yaw):
			return
		if paso < 12 and _mover_y_probar_util(cuerpo, pos_actual, yaw_actual - delta_yaw):
			return
	global_position = pos_actual
	_giro.rotation.y = yaw_actual
	_cancelar_agarre_actual()


func _cancelar_agarre_actual() -> void:
	_frente_ocupado = false
	_limpiar_pose_valida_de_la_caja()
	_limpiar_pose_valida_del_util()
	_desplazamiento_de_la_caja = Vector3.ZERO
	if _forma_de_la_caja != null:
		_forma_de_la_caja.disabled = true
	if _brazo_de_la_caja != null:
		_largo_de_la_caja = _brazo_de_la_caja.spring_length
	if agarre == null or agarre.manos().sostenido() == null:
		return
	var nodo := agarre.entregar()
	if nodo == null:
		return
	_devolver_objeto_cancelado(nodo)


func _devolver_objeto_cancelado(nodo: Node3D) -> void:
	var tiene_pose_previa := _nodo_previo_al_agarre == nodo
	var pose_previa := _pose_previa_al_agarre
	_nodo_previo_al_agarre = null
	if not (nodo is RigidBody3D):
		if nodo.has_method("volver_a_su_lugar"):
			nodo.call("volver_a_su_lugar")
		nodo.reset_physics_interpolation()
		return
	var cuerpo := nodo as RigidBody3D
	var padre_origen := cuerpo.get("_padre_de_origen") as Node
	if padre_origen == null:
		padre_origen = get_parent()
	var capa := int(cuerpo.get("_capa_de_origen")) if "_capa_de_origen" in cuerpo else 1
	var mascara := _mascara_de_cancelacion(cuerpo)
	var congelado_origen := (
		bool(cuerpo.get("_congelado_de_origen")) if "_congelado_de_origen" in cuerpo else true
	)
	var visible_origen := (
		bool(cuerpo.get("_visible_de_origen")) if "_visible_de_origen" in cuerpo else true
	)
	var origen: Transform3D = (
		cuerpo.call("lugar_de_origen")
		if cuerpo.has_method("lugar_de_origen")
		else cuerpo.global_transform
	)
	cuerpo.freeze = true
	cuerpo.linear_velocity = Vector3.ZERO
	cuerpo.angular_velocity = Vector3.ZERO
	cuerpo.collision_layer = 0
	cuerpo.collision_mask = 0
	cuerpo.top_level = false
	if padre_origen != null and cuerpo.get_parent() != padre_origen:
		cuerpo.reparent(padre_origen, false)
	var ubicacion_valida := _ubicar_objeto_cancelado(
		cuerpo, origen, mascara, tiene_pose_previa, pose_previa
	)
	if not ubicacion_valida:
		push_error(
			"No se encontró apoyo libre para devolver %s tras cancelar el agarre" % cuerpo.name
		)
		cuerpo.global_transform = pose_previa if tiene_pose_previa else origen
		cuerpo.collision_layer = 0
		cuerpo.collision_mask = 0
		cuerpo.visible = visible_origen
		cuerpo.freeze = true
		if "_contenido_oculto" in cuerpo:
			cuerpo.set("_contenido_oculto", false)
		cuerpo.reset_physics_interpolation()
		return
	cuerpo.collision_layer = capa
	cuerpo.collision_mask = mascara
	cuerpo.visible = visible_origen
	if cuerpo is CajaDelDeposito:
		cuerpo.call("quedarse_quieta")
	else:
		cuerpo.freeze = congelado_origen
	if cuerpo.has_method("restaurar_colision_del_contenido"):
		cuerpo.call("restaurar_colision_del_contenido")
	cuerpo.reset_physics_interpolation()


func _es_candidato_a_cancelacion(cuerpo: RigidBody3D) -> bool:
	if cuerpo is CajaDelDeposito:
		return true
	var datos := _datos_de(cuerpo)
	return (
		datos != null
		and not datos.es_largo
		and (ReglasDeLaLimpieza.JABONES.has(datos.id) or cuerpo.has_method("resguardar_en_mano"))
	)


func _mascara_de_cancelacion(cuerpo: RigidBody3D) -> int:
	if "_mascara_de_origen" in cuerpo:
		return int(cuerpo.get("_mascara_de_origen"))
	return (
		cuerpo.collision_mask
		if cuerpo.collision_mask > 0
		else ReglasDeLosObjetos.MASCARA_DEL_PRODUCTO
	)


func _puede_devolver_sin_riesgo(cuerpo: RigidBody3D) -> bool:
	if not is_inside_tree():
		return true
	var antes := cuerpo.global_transform
	var mascara := _mascara_de_cancelacion(cuerpo)
	var origen: Transform3D = (
		cuerpo.call("lugar_de_origen") if cuerpo.has_method("lugar_de_origen") else antes
	)
	var estado_bfs := _nuevo_estado_alcanzable()
	var valida := (
		_pose_de_cancelacion_valida(cuerpo, antes, mascara, estado_bfs, true)
		or _pose_de_cancelacion_valida(cuerpo, origen, mascara, estado_bfs, true)
		or _buscar_pose_libre_para_cancelar(cuerpo, origen, mascara, true, antes, estado_bfs, true)
	)
	cuerpo.global_transform = antes
	_sincronizar_contenido(cuerpo)
	return valida


func _ubicar_objeto_cancelado(
	cuerpo: RigidBody3D,
	origen: Transform3D,
	mascara: int,
	tiene_pose_previa: bool,
	pose_previa: Transform3D
) -> bool:
	var estado_bfs := _nuevo_estado_alcanzable()
	for exigir_admite: bool in [true, false]:
		if (
			(
				tiene_pose_previa
				and _pose_de_cancelacion_valida(
					cuerpo, pose_previa, mascara, estado_bfs, exigir_admite
				)
			)
			or _pose_de_cancelacion_valida(cuerpo, origen, mascara, estado_bfs, exigir_admite)
			or _buscar_pose_libre_para_cancelar(
				cuerpo, origen, mascara, tiene_pose_previa, pose_previa, estado_bfs, exigir_admite
			)
		):
			return true
	return false


func _pose_de_cancelacion_valida(
	cuerpo: RigidBody3D,
	pose: Transform3D,
	mascara: int,
	estado_bfs: Dictionary,
	exigir_admite: bool
) -> bool:
	var antes := cuerpo.global_transform
	cuerpo.global_transform = pose
	var formas := _formas_de(cuerpo)
	if formas.is_empty():
		cuerpo.global_transform = antes
		_sincronizar_contenido(cuerpo)
		return false
	var limites := _limites_de(cuerpo, formas)
	var base_centro := (
		cuerpo.global_position
		+ Vector3(limites.get_center().x, limites.position.y, limites.get_center().z)
	)
	var espacio := get_world_3d().direct_space_state
	var rayo := PhysicsRayQueryParameters3D.create(
		base_centro + Vector3.UP * (ReglasDeLosObjetos.ROCE + 0.01),
		base_centro + Vector3.DOWN * (ReglasDeLosObjetos.ROCE + 0.05),
		mascara,
		_rids_del_conjunto(cuerpo, [get_rid()])
	)
	var apoyo := espacio.intersect_ray(rayo)
	if apoyo.is_empty() or not _soporta_cancelacion(apoyo, exigir_admite):
		cuerpo.global_transform = antes
		_sincronizar_contenido(cuerpo)
		return false
	cuerpo.global_position.y += (apoyo["position"].y + ReglasDeLosObjetos.ROCE) - base_centro.y
	if not _volumen_libre_para_cancelar(cuerpo, formas, mascara):
		cuerpo.global_transform = antes
		_sincronizar_contenido(cuerpo)
		return false
	var formas_propias := _formas_de(cuerpo, false)
	var limites_mira := (
		_limites_de(cuerpo, formas_propias) if not formas_propias.is_empty() else limites
	)
	if not _hay_puesto_de_mira_alcanzable(
		cuerpo, limites_mira, mascara, apoyo["position"], estado_bfs
	):
		cuerpo.global_transform = antes
		_sincronizar_contenido(cuerpo)
		return false
	return true


func _soporta_cancelacion(apoyo: Dictionary, exigir_admite: bool) -> bool:
	var normal_y: float = apoyo["normal"].y
	if exigir_admite:
		return ReglasDeLosObjetos.admite_lo_soltado(normal_y, _datos_de(apoyo["collider"]))
	return ReglasDeLosObjetos.se_puede_apoyar_en(normal_y)


func _volumen_libre_para_cancelar(
	cuerpo: RigidBody3D, formas: Array[CollisionShape3D], mascara: int
) -> bool:
	_sincronizar_contenido(cuerpo)
	var espacio := get_world_3d().direct_space_state
	var excluidos := _rids_del_conjunto(cuerpo)
	var mascara_consulta := mascara | ReglasDeLosObjetos.CAPA_DEL_CONTORNO
	for forma: CollisionShape3D in formas:
		var consulta := PhysicsShapeQueryParameters3D.new()
		consulta.shape = forma.shape
		consulta.transform = forma.global_transform
		consulta.collision_mask = mascara_consulta
		consulta.exclude = excluidos
		if not espacio.intersect_shape(consulta, 1).is_empty() or _ocupa_una_reserva(forma):
			return false
	return true


func _buscar_pose_libre_para_cancelar(
	cuerpo: RigidBody3D,
	origen: Transform3D,
	mascara: int,
	tiene_pose_previa: bool,
	pose_previa: Transform3D,
	estado_bfs: Dictionary,
	exigir_admite: bool
) -> bool:
	var formas := _formas_de(cuerpo)
	if formas.is_empty():
		return false
	var antes := cuerpo.global_transform
	cuerpo.global_basis = _derecho(origen.basis)
	var limites := _limites_de(cuerpo, formas)
	if _buscar_en_grilla_alcanzable(cuerpo, formas, limites, mascara, estado_bfs, exigir_admite):
		return true
	var centros_locales: Array[Vector3] = [global_position]
	if tiene_pose_previa:
		centros_locales.append(pose_previa.origin)
	var lados := maxi(ReglasDeLosObjetos.LADOS_ALREDEDOR, 12)
	if _probar_anillos_locales(
		cuerpo, formas, limites, centros_locales, lados, 8, mascara, estado_bfs, exigir_admite
	):
		return true
	cuerpo.global_transform = antes
	return false


func _nuevo_estado_alcanzable() -> Dictionary:
	return {
		"inicio_listo": false,
		"tiene_inicio": false,
		"inicio": Vector3.ZERO,
		"bfs_listo": false,
		"ok": false,
		"celdas": {},
		"lista": [],
	}


func _asegurar_inicio_alcanzable(
	estado_bfs: Dictionary,
	espacio: PhysicsDirectSpaceState3D,
	mascara: int,
	rids_excluidos: Array[RID]
) -> bool:
	if bool(estado_bfs["inicio_listo"]):
		return bool(estado_bfs["tiene_inicio"])
	estado_bfs["inicio_listo"] = true
	var excluidos: Array[RID] = rids_excluidos.duplicate()
	excluidos.append(get_rid())
	var inicios := _primer_inicio_bfs_libre(
		espacio, global_position, mascara, excluidos, rids_excluidos
	)
	if inicios.is_empty():
		return false
	estado_bfs["tiene_inicio"] = true
	estado_bfs["inicio"] = inicios[0]
	return true


func _asegurar_bfs_alcanzable(
	estado_bfs: Dictionary,
	espacio: PhysicsDirectSpaceState3D,
	mascara: int,
	rids_excluidos: Array[RID]
) -> bool:
	if bool(estado_bfs["bfs_listo"]):
		return bool(estado_bfs["ok"])
	estado_bfs["bfs_listo"] = true
	if not _asegurar_inicio_alcanzable(estado_bfs, espacio, mascara, rids_excluidos):
		return false
	var inicio: Vector3 = estado_bfs["inicio"]
	var excluidos: Array[RID] = rids_excluidos.duplicate()
	excluidos.append(get_rid())
	var cola: Array[Vector3] = [inicio]
	var cola_celdas: Array[Vector2i] = [Vector2i.ZERO]
	var celdas_pos: Dictionary[Vector2i, Vector3] = {Vector2i.ZERO: inicio}
	var vecinos: Array[Vector2i] = [
		Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)
	]
	var radio_sq := RADIO_MAX_GRILLA_CANCELACION * RADIO_MAX_GRILLA_CANCELACION
	var indice := 0
	while indice < cola.size():
		var actual: Vector3 = cola[indice]
		var celda: Vector2i = cola_celdas[indice]
		indice += 1
		for paso: Vector2i in vecinos:
			var vecina := celda + paso
			if celdas_pos.has(vecina) or celdas_pos.size() >= TOPE_CELDAS_CANCELACION:
				continue
			var dx := vecina.x * PASO_GRILLA_CANCELACION
			var dz := vecina.y * PASO_GRILLA_CANCELACION
			if dx * dx + dz * dz > radio_sq:
				continue
			var prueba := Vector3(inicio.x + dx, actual.y, inicio.z + dz)
			var piso_vec := _piso_caminable_en(espacio, prueba, 0.6, 1.2, mascara, excluidos)
			if piso_vec.is_empty():
				continue
			var pos_vec: Vector3 = piso_vec["position"]
			if absf(pos_vec.y - actual.y) > ESCALON_MAX_CANCELACION:
				continue
			if not _capsula_libre_para_cancelar(pos_vec, rids_excluidos):
				continue
			if not _paso_capsula_libre(espacio, actual, pos_vec, rids_excluidos):
				continue
			celdas_pos[vecina] = pos_vec
			cola.append(pos_vec)
			cola_celdas.append(vecina)
	estado_bfs["celdas"] = celdas_pos
	estado_bfs["lista"] = cola
	estado_bfs["ok"] = true
	return true


func _pie_conectado_a_alcanzables(
	espacio: PhysicsDirectSpaceState3D,
	pie: Vector3,
	estado_bfs: Dictionary,
	rids_excluidos: Array[RID]
) -> bool:
	if not bool(estado_bfs["ok"]):
		return false
	var inicio: Vector3 = estado_bfs["inicio"]
	var celdas_pos: Dictionary = estado_bfs["celdas"]
	var cx := roundi((pie.x - inicio.x) / PASO_GRILLA_CANCELACION)
	var cz := roundi((pie.z - inicio.z) / PASO_GRILLA_CANCELACION)
	for ox: int in [-1, 0, 1]:
		for oz: int in [-1, 0, 1]:
			var clave := Vector2i(cx + ox, cz + oz)
			if not celdas_pos.has(clave):
				continue
			var pos_celda: Vector3 = celdas_pos[clave]
			if absf(pie.y - pos_celda.y) > ESCALON_MAX_CANCELACION:
				continue
			if _paso_capsula_libre(espacio, pos_celda, pie, rids_excluidos):
				return true
	return false


func _probar_anillos_locales(
	cuerpo: RigidBody3D,
	formas: Array[CollisionShape3D],
	limites: AABB,
	centros: Array[Vector3],
	lados: int,
	anillos: int,
	mascara: int,
	estado_bfs: Dictionary,
	exigir_admite: bool
) -> bool:
	var espacio := get_world_3d().direct_space_state
	var radio_base := (
		Vector2(limites.size.x, limites.size.z).length() * 0.5 + ReglasDeLosObjetos.ROCE
	)
	var paso_radio := maxf(maxf(limites.size.x, limites.size.z) * 0.5, 0.25)
	var excluidos := _rids_del_conjunto(cuerpo, [get_rid()])
	for centro: Vector3 in centros:
		for anillo in range(1, anillos + 1):
			var radio := radio_base + paso_radio * (anillo - 1)
			var lugares := LugaresDelPiso.alrededor(
				espacio,
				centro,
				frente(),
				radio,
				limites.size.y,
				ReglasDeLosObjetos.CAIDA_HASTA_EL_PISO,
				lados,
				mascara,
				excluidos
			)
			for punto: Vector3 in lugares:
				if _intentar_apoyo_accesible(
					cuerpo, formas, limites, punto, mascara, excluidos, estado_bfs, exigir_admite
				):
					return true
	return false


func _buscar_en_grilla_alcanzable(
	cuerpo: RigidBody3D,
	formas: Array[CollisionShape3D],
	limites: AABB,
	mascara: int,
	estado_bfs: Dictionary,
	exigir_admite: bool
) -> bool:
	var espacio := get_world_3d().direct_space_state
	var rids_cuerpo := _rids_del_conjunto(cuerpo)
	if not _asegurar_bfs_alcanzable(estado_bfs, espacio, mascara, rids_cuerpo):
		return false
	var excluidos := _rids_del_conjunto(cuerpo, [get_rid()])
	var inicio: Vector3 = estado_bfs["inicio"]
	var lista: Array = estado_bfs["lista"]
	var margen_inicio := 0.45 + Vector2(limites.size.x, limites.size.z).length() * 0.5
	var margen_sq := margen_inicio * margen_inicio
	for apartar_inicio: bool in [true, false]:
		for actual: Vector3 in lista:
			var dist_sq := Vector2(actual.x - inicio.x, actual.z - inicio.z).length_squared()
			if apartar_inicio and dist_sq < margen_sq:
				continue
			if _intentar_apoyo_accesible(
				cuerpo, formas, limites, actual, mascara, excluidos, estado_bfs, exigir_admite
			):
				return true
	return false


func _primer_inicio_bfs_libre(
	espacio: PhysicsDirectSpaceState3D,
	semilla: Vector3,
	mascara: int,
	excluidos: Array[RID],
	rids_excluidos: Array[RID]
) -> Array[Vector3]:
	var piso := _piso_caminable_en(espacio, semilla, 0.6, 1.2, mascara, excluidos)
	if (
		not piso.is_empty()
		and not (piso["collider"] is RigidBody3D)
		and _capsula_libre_para_cancelar(piso["position"], rids_excluidos)
		and _paso_capsula_libre(espacio, semilla, piso["position"], rids_excluidos)
	):
		return [piso["position"]]
	if not _capsula_libre_para_cancelar(semilla, rids_excluidos):
		return []
	for distancia: float in [0.65, 1.0, 1.4]:
		for lado in 8:
			var angulo := TAU * lado / 8.0
			var prueba := Vector3(
				semilla.x + cos(angulo) * distancia, semilla.y, semilla.z + sin(angulo) * distancia
			)
			var paso := _piso_caminable_en(espacio, prueba, 0.6, 1.2, mascara, excluidos)
			if paso.is_empty() or paso["collider"] is RigidBody3D:
				continue
			var pie: Vector3 = paso["position"]
			if absf(pie.y - semilla.y) > ESCALON_MAX_CANCELACION:
				continue
			if not _capsula_libre_para_cancelar(pie, rids_excluidos):
				continue
			if _paso_capsula_libre(espacio, semilla, pie, rids_excluidos):
				return [pie]
	return []


func _intentar_apoyo_accesible(
	cuerpo: RigidBody3D,
	formas: Array[CollisionShape3D],
	limites: AABB,
	punto: Vector3,
	mascara: int,
	excluidos: Array[RID],
	estado_bfs: Dictionary,
	exigir_admite: bool
) -> bool:
	var espacio := get_world_3d().direct_space_state
	var golpe := _apoyo_en(espacio, punto, mascara, excluidos, exigir_admite)
	if golpe.is_empty():
		return false
	var centro_limites := limites.get_center()
	cuerpo.global_position = (
		punto
		+ Vector3(
			-centro_limites.x,
			golpe["position"].y - punto.y + ReglasDeLosObjetos.ROCE - limites.position.y,
			-centro_limites.z
		)
	)
	if not _volumen_libre_para_cancelar(cuerpo, formas, mascara):
		return false
	var formas_propias := _formas_de(cuerpo, false)
	var limites_mira := (
		_limites_de(cuerpo, formas_propias) if not formas_propias.is_empty() else limites
	)
	return _hay_puesto_de_mira_alcanzable(
		cuerpo, limites_mira, mascara, golpe["position"], estado_bfs
	)


func _hay_puesto_de_mira_alcanzable(
	cuerpo: RigidBody3D, limites: AABB, mascara: int, referencia: Vector3, estado_bfs: Dictionary
) -> bool:
	var espacio := get_world_3d().direct_space_state
	var rids_cuerpo := _rids_del_conjunto(cuerpo)
	if not _asegurar_inicio_alcanzable(estado_bfs, espacio, mascara, rids_cuerpo):
		return false
	var excluidos := _rids_del_conjunto(cuerpo, [get_rid()])
	var inicio: Vector3 = estado_bfs["inicio"]
	if (
		_paso_capsula_libre(espacio, global_position, inicio, rids_cuerpo)
		and _mira_despejada_desde(espacio, inicio, cuerpo, limites, excluidos)
	):
		return true
	var centro := cuerpo.global_position + limites.get_center()
	for distancia: float in DISTANCIAS_DE_MIRA_CANCELACION:
		for lado in 8:
			var angulo := TAU * lado / 8.0
			var prueba := Vector3(
				centro.x + cos(angulo) * distancia, referencia.y, centro.z + sin(angulo) * distancia
			)
			var piso := _piso_caminable_en(espacio, prueba, 0.8, 1.5, mascara, excluidos)
			if piso.is_empty():
				continue
			var pie: Vector3 = piso["position"]
			if not _capsula_libre_para_cancelar(pie, rids_cuerpo):
				continue
			if not _mira_despejada_desde(espacio, pie, cuerpo, limites, excluidos):
				continue
			if not _asegurar_bfs_alcanzable(estado_bfs, espacio, mascara, rids_cuerpo):
				return false
			if _pie_conectado_a_alcanzables(espacio, pie, estado_bfs, rids_cuerpo):
				return true
	return false


func _mira_despejada_desde(
	espacio: PhysicsDirectSpaceState3D,
	pie: Vector3,
	cuerpo: RigidBody3D,
	limites: AABB,
	excluidos: Array[RID]
) -> bool:
	var centro := cuerpo.global_position + limites.get_center()
	var puntos: Array[Vector3] = [
		centro,
		centro + Vector3(0.0, limites.size.y * 0.4, 0.0),
		centro + Vector3(limites.size.x * 0.4, 0.0, 0.0),
		centro + Vector3(-limites.size.x * 0.4, 0.0, 0.0),
		centro + Vector3(0.0, 0.0, limites.size.z * 0.4),
		centro + Vector3(0.0, 0.0, -limites.size.z * 0.4),
	]
	var mascara_mira := _campo.collision_mask if _campo != null else 1
	for altura: float in [ReglasDelJugador.ALTURA_DE_LA_CAMARA, ReglasDelJugador.ALTURA_AGACHADO]:
		var ojo := pie + Vector3.UP * altura
		for punto: Vector3 in puntos:
			if ReglasDelJugador.proximidad(ojo, punto) > ReglasDelJugador.ALCANCE_DE_LA_MIRA:
				continue
			var excl := excluidos.duplicate()
			var consulta := PhysicsRayQueryParameters3D.create(ojo, punto, mascara_mira, excl)
			var golpe := espacio.intersect_ray(consulta)
			while golpe.get("collider") is ManchaEnElPiso:
				excl.append((golpe["collider"] as CollisionObject3D).get_rid())
				consulta.exclude = excl
				golpe = espacio.intersect_ray(consulta)
			if golpe.is_empty():
				return true
	return false


func _piso_caminable_en(
	espacio: PhysicsDirectSpaceState3D,
	punto: Vector3,
	arriba: float,
	abajo: float,
	mascara: int,
	excluidos: Array[RID]
) -> Dictionary:
	var consulta := PhysicsRayQueryParameters3D.create(
		punto + Vector3.UP * arriba, punto + Vector3.DOWN * abajo, mascara, excluidos
	)
	var golpe := espacio.intersect_ray(consulta)
	if golpe.is_empty() or not ReglasDeLosObjetos.se_puede_apoyar_en(golpe["normal"].y):
		return {}
	return golpe


func _capsula_libre_para_cancelar(pie: Vector3, rids_excluidos: Array[RID]) -> bool:
	if _forma_del_cuerpo == null or _forma_del_cuerpo.shape == null:
		return false
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = _forma_del_cuerpo.shape
	consulta.transform = Transform3D(
		Basis.IDENTITY, pie + _forma_del_cuerpo.position + Vector3.UP * 0.02
	)
	consulta.collision_mask = collision_mask
	var excluidos: Array[RID] = rids_excluidos.duplicate()
	excluidos.append(get_rid())
	consulta.exclude = excluidos
	return get_world_3d().direct_space_state.intersect_shape(consulta, 1).is_empty()


func _paso_capsula_libre(
	espacio: PhysicsDirectSpaceState3D, desde: Vector3, hasta: Vector3, rids_excluidos: Array[RID]
) -> bool:
	if _forma_del_cuerpo == null or _forma_del_cuerpo.shape == null:
		return false
	var desplazamiento := hasta - desde
	if desplazamiento.length_squared() < 0.000001:
		return true
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = _forma_del_cuerpo.shape
	consulta.transform = Transform3D(
		Basis.IDENTITY, desde + _forma_del_cuerpo.position + Vector3.UP * 0.04
	)
	consulta.motion = desplazamiento
	consulta.collision_mask = collision_mask
	var excluidos: Array[RID] = rids_excluidos.duplicate()
	excluidos.append(get_rid())
	consulta.exclude = excluidos
	return espacio.cast_motion(consulta)[0] >= 0.999


func _apoyo_en(
	espacio: PhysicsDirectSpaceState3D,
	punto: Vector3,
	mascara: int,
	excluidos: Array[RID],
	exigir_admite: bool = true
) -> Dictionary:
	var consulta := PhysicsRayQueryParameters3D.create(
		punto + Vector3.UP * (ReglasDeLosObjetos.ROCE + 0.02),
		punto - Vector3.UP * (ReglasDeLosObjetos.ROCE + 0.02),
		mascara,
		excluidos
	)
	var apoyo := espacio.intersect_ray(consulta)
	if apoyo.is_empty() or not _soporta_cancelacion(apoyo, exigir_admite):
		return {}
	return apoyo


func _acomodar_util_en_vista_actual(delta: float = -1.0) -> bool:
	var util := _util_vertical_en_mano()
	if util == null:
		return true
	if _util_cabe_todo(util):
		_guardar_pose_valida_del_util(util)
		return true
	if util.call("resguardar_en_mano", _camara, _cabe_el_util, delta) and _util_cabe_todo(util):
		_guardar_pose_valida_del_util(util)
		return true
	if (
		delta >= 0.0
		and util.call("resguardar_en_mano", _camara, _cabe_el_util, -1.0)
		and _util_cabe_todo(util)
	):
		_guardar_pose_valida_del_util(util)
		return true
	if _retroceder_util_valido(util) and _util_cabe_todo(util):
		_guardar_pose_valida_del_util(util)
		return true
	return false


func _mover_y_probar_util(cuerpo: RigidBody3D, pos: Vector3, yaw: float) -> bool:
	var pos_antes := global_position
	var yaw_antes := _giro.rotation.y
	var desplazamiento := pos - pos_antes
	if not desplazamiento.is_zero_approx() and test_move(global_transform, desplazamiento):
		return false
	global_position = pos
	_giro.rotation.y = yaw
	if (
		_caja_libre_en_vista_actual()
		and (
			_retroceder_util_valido(cuerpo)
			or (
				cuerpo.has_method("resguardar_en_mano")
				and cuerpo.call("resguardar_en_mano", _camara, _cabe_el_util, -1.0)
			)
		)
		and _util_cabe_todo(cuerpo)
	):
		_ajustar_caja_en_vista_actual()
		_control.orientar(yaw)
		_guardar_pose_valida_del_util(cuerpo)
		return true
	global_position = pos_antes
	_giro.rotation.y = yaw_antes
	return false


func _retroceder_util_valido(cuerpo: RigidBody3D) -> bool:
	var punto_antes := agarre.punto_de_carga.position
	var largo_antes := _largo_de_carga
	var util_antes := cuerpo.global_transform
	var vertical := _base_vertical_de_camara(cuerpo)
	var largo_min := _largo_minimo_delante_de_la_camara(cuerpo, vertical)
	var largo_inicio := maxf(largo_antes, largo_min)
	for paso in PASOS_DEL_UTIL_EN_LA_MANO + 1:
		var largo := lerpf(largo_inicio, largo_min, float(paso) / PASOS_DEL_UTIL_EN_LA_MANO)
		agarre.punto_de_carga.position = _brazo_de_carga.transform * Vector3(0.0, 0.0, largo)
		cuerpo.global_transform = Transform3D(vertical, agarre.punto_de_carga.global_position)
		if _util_cabe_todo(cuerpo):
			_largo_de_carga = largo
			return true
	agarre.punto_de_carga.position = punto_antes
	_largo_de_carga = largo_antes
	cuerpo.global_transform = util_antes
	return false


func _limitar_vista_para_el_util(cuerpo: RigidBody3D) -> bool:
	var yaw_actual := _giro.rotation.y
	var pitch_actual := _camara.rotation.x
	var pos_actual := global_position
	var util_antes := cuerpo.global_transform
	if _intentar_limitar_vista(
		cuerpo,
		_util_yaw_valido,
		_util_pitch_valido,
		pos_actual,
		yaw_actual,
		pitch_actual,
		pos_actual
	):
		return true
	if _intentar_limitar_vista(
		cuerpo,
		_util_yaw_valido,
		_util_pitch_valido,
		_util_posicion_valida,
		yaw_actual,
		pitch_actual,
		pos_actual
	):
		return true
	_aplicar_vista_temporal(yaw_actual, pitch_actual, pos_actual)
	cuerpo.global_transform = util_antes
	return false


func _intentar_limitar_vista(
	cuerpo: RigidBody3D,
	yaw_ok: float,
	pitch_ok: float,
	pos_ok: Vector3,
	yaw_meta: float,
	pitch_meta: float,
	pos_meta: Vector3
) -> bool:
	_aplicar_vista_temporal(yaw_ok, pitch_ok, pos_ok)
	cuerpo.global_transform = _util_pose_valida
	if not _util_cabe_todo(cuerpo) or not _caja_libre_en_vista_actual():
		return false
	var lo := 0.0
	var hi := 1.0
	for _i in PASOS_DE_LA_CAJA:
		var medio := (lo + hi) * 0.5
		_aplicar_vista_temporal(
			lerp_angle(yaw_ok, yaw_meta, medio),
			lerpf(pitch_ok, pitch_meta, medio),
			pos_ok.lerp(pos_meta, medio)
		)
		cuerpo.global_transform = _util_pose_valida
		if _util_cabe_todo(cuerpo) and _caja_libre_en_vista_actual():
			lo = medio
		else:
			hi = medio
	var yaw := lerp_angle(yaw_ok, yaw_meta, lo)
	var pitch := lerpf(pitch_ok, pitch_meta, lo)
	var pos := pos_ok.lerp(pos_meta, lo)
	_aplicar_vista_temporal(yaw, pitch, pos)
	cuerpo.global_transform = _util_pose_valida
	if not _util_cabe_todo(cuerpo) or not _caja_libre_en_vista_actual():
		return false
	_ajustar_caja_en_vista_actual()
	_control.orientar(yaw)
	_mirada.girar_en_radianes(Vector2(0.0, -pitch))
	return true


func _aplicar_vista_temporal(yaw: float, pitch: float, pos: Vector3) -> void:
	global_position = pos
	_giro.rotation.y = yaw
	_camara.rotation.x = pitch


func _largo_minimo_delante_de_la_camara(cuerpo: RigidBody3D, base: Basis) -> float:
	var dir_z := _brazo_de_carga.basis.z.z
	if dir_z >= -0.001:
		return _largo_de_carga
	var z_necesario := 0.0
	if cuerpo.has_method("distancia_minima_de_camara"):
		z_necesario = -float(cuerpo.call("distancia_minima_de_camara", _camara, base))
	else:
		var malla := cuerpo.get_node_or_null("Malla") as MeshInstance3D
		if malla == null or malla.mesh == null:
			return 0.0
		var limites := malla.get_aabb()
		var inv_camara := _camara.global_basis.inverse()
		var max_z := -INF
		for indice in 8:
			var punto_local := malla.transform * limites.get_endpoint(indice)
			max_z = maxf(max_z, (inv_camara * (base * punto_local)).z)
		z_necesario = -_camara.near - max_z - 0.005
	return clampf(
		(z_necesario - _brazo_de_carga.position.z) / dir_z, 0.0, _brazo_de_carga.spring_length
	)


## La esfera del brazo no cubre un envase grande: el producto retrocede por su brazo lo que haga
## falta para que su forma entera quede libre, contra el metal y contra la mercadería.
func _acomodar_el_producto() -> void:
	if agarre.punto_de_producto == null or agarre.punto_de_producto.get_child_count() == 0:
		return
	for nodo in agarre.punto_de_producto.get_children():
		var cuerpo := nodo as RigidBody3D
		if cuerpo == null:
			continue
		var retroceso := _retroceso_libre(cuerpo, _brazo_de_producto)
		if retroceso > 0.0:
			_largo_de_producto -= retroceso
			agarre.punto_de_producto.position = (
				_brazo_de_producto.transform * Vector3(0, 0, _largo_de_producto)
			)
			agarre.punto_de_producto.reset_physics_interpolation()
		return


func _cabe_el_util(cuerpo: RigidBody3D) -> bool:
	var excluidos := _rids_del_conjunto(cuerpo, _excluidos)
	if "contacto_del_movimiento" in cuerpo:
		var recipiente: PhysicsBody3D = cuerpo.get("contacto_del_movimiento")
		if is_instance_valid(recipiente):
			excluidos.append(recipiente.get_rid())
	var rayo := PhysicsRayQueryParameters3D.create(
		_camara.global_position, cuerpo.global_position, _brazo_de_carga.collision_mask, excluidos
	)
	if not get_world_3d().direct_space_state.intersect_ray(rayo).is_empty():
		return false
	var consultas: Array[PhysicsShapeQueryParameters3D] = []
	for forma: CollisionShape3D in _formas_de(cuerpo):
		var consulta := _consulta_de(forma, cuerpo)
		consulta.margin = HOLGURA_DE_LA_CAIDA
		consulta.collision_mask = _brazo_de_carga.collision_mask
		consulta.exclude = excluidos
		consultas.append(consulta)
	return _libres(consultas, Vector3.ZERO)


## Cuánto tiene que retroceder el cuerpo por el eje de un brazo para no atravesar un objeto. No
## mueve nada: cero es que ya está libre, o que no hay lugar libre en todo su largo. Sin brazo, el
## de carga.
func _retroceso_libre(cuerpo: RigidBody3D, brazo: SpringArm3D = null) -> float:
	if brazo == null:
		brazo = _brazo_de_carga
	var espacio := get_world_3d().direct_space_state
	var consultas: Array[PhysicsShapeQueryParameters3D] = []
	var largo := 0.0
	for forma in _formas_de(cuerpo):
		var consulta := _consulta_de(forma, cuerpo)
		consulta.margin = HOLGURA_DE_LA_CAIDA
		consulta.collision_mask = brazo.collision_mask
		# Sin la malla de detalle de los muebles, igual que los brazos: probar una forma contra sus
		# cientos de triángulos en cada cuadro es el costo que ignorar el detalle evita.
		var excluidos := _rids_del_conjunto(cuerpo, _excluidos)
		# Sólo el recipiente de la mojada admite contacto durante ese gesto.
		if "contacto_del_movimiento" in cuerpo:
			var recipiente: PhysicsBody3D = cuerpo.get("contacto_del_movimiento")
			if is_instance_valid(recipiente):
				excluidos.append(recipiente.get_rid())
		consulta.exclude = excluidos
		consultas.append(consulta)
		var limites := consulta.transform * LimitesDeForma.de(forma.shape)
		largo = maxf(largo, limites.size.length())
	if _libres(consultas, Vector3.ZERO):
		return 0.0
	# Un objeto chico puede quedar hundido más que su propio largo: entre los envases el brazo
	# llega a la mitad de la mercadería, y la mano puede volver hasta el hombro.
	largo = maxf(largo, brazo.spring_length)
	var eje := brazo.global_basis.z.normalized()
	for paso in range(1, PASOS_DEL_UTIL_EN_LA_MANO + 1):
		var retroceso := largo * paso / PASOS_DEL_UTIL_EN_LA_MANO
		if not _libres(consultas, -eje * retroceso):
			continue
		# Desde un inicio libre, el barrido mide el borde exacto: los pasos no se dibujan.
		var avance := 1.0
		for consulta in consultas:
			consulta.transform.origin -= eje * retroceso
			consulta.motion = eje * retroceso
			avance = minf(avance, espacio.cast_motion(consulta)[0])
		return retroceso * (1.0 - avance)
	return 0.0


## Si todas las consultas quedan libres corridas en `corrimiento`. Las deja como estaban.
func _libres(consultas: Array[PhysicsShapeQueryParameters3D], corrimiento: Vector3) -> bool:
	var espacio := get_world_3d().direct_space_state
	for consulta in consultas:
		consulta.transform.origin += corrimiento
		var choca := not espacio.intersect_shape(consulta, 1).is_empty()
		consulta.transform.origin -= corrimiento
		if choca:
			return false
	return true


## Le da o le saca al cuerpo el volumen de la caja que lleva. Es lo que la vuelve un objeto de
## verdad: con ella en la mano el jugador choca donde chocaría la caja.
func ocupar_el_frente(ocupado: bool) -> void:
	# Primero se la acomoda y después se enciende: encender el volumen donde no entra —que es lo
	# que pasa sacando una caja de un estante pegado a él— empuja al jugador.
	if not ocupado:
		_frente_ocupado = false
		_limpiar_pose_valida_de_la_caja()
		_forma_de_la_caja.disabled = true
		_desplazamiento_de_la_caja = Vector3.ZERO
		if _brazo_de_la_caja != null:
			_largo_de_la_caja = _brazo_de_la_caja.spring_length
		_acomodar_la_caja(-1.0)
		return
	_frente_ocupado = true
	_limpiar_pose_valida_de_la_caja()
	_desplazamiento_de_la_caja = Vector3.ZERO
	_acomodar_la_caja(-1.0)
	if (
		_tiene_pose_valida_de_la_caja
		and _caja_libre_en(_punto_de_la_caja.position)
		and _acomodar_util_en_vista_actual(-1.0)
	):
		_forma_de_la_caja.disabled = false
		return
	if _buscar_vista_valida_de_la_caja():
		_forma_de_la_caja.disabled = false
		return
	_cancelar_agarre_actual()


## Corre la caja sobre el eje de su brazo, hasta donde haya lugar.
##
## Con `delta >= 0.0` (física), retrae de inmediato ante un sólido y vuelve hacia afuera suavizado
## con `RetornoDeLaMano`. Con `delta < 0.0` (al agarrar o desde tests), coloca en el lugar libre
## en el acto para no encender `FormaDeLaCaja` adentro de un mueble.
func _acomodar_la_caja(delta: float = -1.0) -> void:
	var brazo := _brazo_de_la_caja
	var solucion := _resolver_ubicacion_de_la_caja()
	var libre_largo: float = solucion[0]
	var libre_offset: Vector3 = solucion[1]
	var es_libre: bool = solucion[2]
	if es_libre:
		var nuevo_largo := RetornoDeLaMano.siguiente_acotado(_largo_de_la_caja, libre_largo, delta)
		var nuevo_offset := (
			libre_offset
			if delta < 0.0
			else RetornoDeLaMano.acercar(_desplazamiento_de_la_caja, libre_offset, delta)
		)
		var lugar := brazo.transform * Vector3(0.0, 0.0, nuevo_largo) + nuevo_offset
		var libre := _caja_libre_en(lugar)
		if not libre and (nuevo_largo != libre_largo or nuevo_offset != libre_offset):
			nuevo_largo = libre_largo
			nuevo_offset = libre_offset
			lugar = brazo.transform * Vector3(0.0, 0.0, nuevo_largo) + nuevo_offset
			libre = _caja_libre_en(lugar)
		if libre:
			_aplicar_pose_de_la_caja(nuevo_largo, nuevo_offset, delta)
			_guardar_pose_valida_de_la_caja(nuevo_largo, nuevo_offset)
			if _frente_ocupado:
				_forma_de_la_caja.disabled = false
			return
	if not _frente_ocupado:
		return
	if _resguardar_pose_valida_de_la_caja(delta):
		_forma_de_la_caja.disabled = false
		return
	_forma_de_la_caja.disabled = true


func _limpiar_pose_valida_de_la_caja() -> void:
	_tiene_pose_valida_de_la_caja = false


func _guardar_pose_valida_de_la_caja(largo: float, offset: Vector3) -> void:
	_caja_largo_valido = largo
	_caja_offset_valido = offset
	_caja_yaw_valido = _giro.rotation.y
	_caja_posicion_valida = global_position
	_tiene_pose_valida_de_la_caja = true


func _aplicar_pose_de_la_caja(largo: float, offset: Vector3, delta: float) -> void:
	var lugar := _brazo_de_la_caja.transform * Vector3(0.0, 0.0, largo) + offset
	_largo_de_la_caja = largo
	_desplazamiento_de_la_caja = offset
	_punto_de_la_caja.position = lugar
	# El cuerpo no gira: la forma se gira con el yaw a mano.
	_forma_de_la_caja.transform = _giro.transform * Transform3D(Basis.IDENTITY, lugar)
	if delta < 0.0:
		_punto_de_la_caja.reset_physics_interpolation()


func _caja_libre_en_vista_actual() -> bool:
	if not _frente_ocupado:
		return true
	if _tiene_pose_valida_de_la_caja:
		var lugar_ok := (
			_brazo_de_la_caja.transform * Vector3(0.0, 0.0, _caja_largo_valido)
			+ _caja_offset_valido
		)
		if _caja_libre_en(lugar_ok):
			return true
	var solucion := _resolver_ubicacion_de_la_caja()
	if not solucion[2]:
		return false
	var largo: float = solucion[0]
	var offset: Vector3 = solucion[1]
	var lugar := _brazo_de_la_caja.transform * Vector3(0.0, 0.0, largo) + offset
	return _caja_libre_en(lugar)


func _ajustar_caja_en_vista_actual() -> bool:
	if not _frente_ocupado:
		return true
	var solucion := _resolver_ubicacion_de_la_caja()
	if solucion[2]:
		var largo: float = solucion[0]
		var offset: Vector3 = solucion[1]
		var lugar := _brazo_de_la_caja.transform * Vector3(0.0, 0.0, largo) + offset
		if _caja_libre_en(lugar):
			_aplicar_pose_de_la_caja(largo, offset, -1.0)
			_guardar_pose_valida_de_la_caja(largo, offset)
			_forma_de_la_caja.disabled = false
			return true
	if _tiene_pose_valida_de_la_caja:
		var lugar_ok := (
			_brazo_de_la_caja.transform * Vector3(0.0, 0.0, _caja_largo_valido)
			+ _caja_offset_valido
		)
		if _caja_libre_en(lugar_ok):
			_aplicar_pose_de_la_caja(_caja_largo_valido, _caja_offset_valido, -1.0)
			_guardar_pose_valida_de_la_caja(_caja_largo_valido, _caja_offset_valido)
			_forma_de_la_caja.disabled = false
			return true
	return false


func _resguardar_pose_valida_de_la_caja(delta: float = -1.0) -> bool:
	if not _tiene_pose_valida_de_la_caja:
		return false
	var lugar_ok := (
		_brazo_de_la_caja.transform * Vector3(0.0, 0.0, _caja_largo_valido) + _caja_offset_valido
	)
	var yaw_actual := _giro.rotation.y
	var pos_actual := global_position
	if _caja_libre_en(lugar_ok):
		_aplicar_pose_de_la_caja(_caja_largo_valido, _caja_offset_valido, -1.0)
		_guardar_pose_valida_de_la_caja(_caja_largo_valido, _caja_offset_valido)
		return true
	if _intentar_limitar_vista_de_la_caja(
		_caja_yaw_valido, pos_actual, yaw_actual, pos_actual, lugar_ok, delta
	):
		return true
	if _intentar_limitar_vista_de_la_caja(
		_caja_yaw_valido, _caja_posicion_valida, yaw_actual, pos_actual, lugar_ok, delta
	):
		return true
	global_position = pos_actual
	_giro.rotation.y = yaw_actual
	return false


func _intentar_limitar_vista_de_la_caja(
	yaw_ok: float,
	pos_ok: Vector3,
	yaw_meta: float,
	pos_meta: Vector3,
	lugar: Vector3,
	delta: float = -1.0
) -> bool:
	global_position = pos_ok
	_giro.rotation.y = yaw_ok
	if not _caja_libre_en(lugar):
		return false
	var lo := 0.0
	var hi := 1.0
	for _i in PASOS_DE_LA_CAJA:
		var medio := (lo + hi) * 0.5
		global_position = pos_ok.lerp(pos_meta, medio)
		_giro.rotation.y = lerp_angle(yaw_ok, yaw_meta, medio)
		if _caja_libre_en(lugar):
			lo = medio
		else:
			hi = medio
	var yaw := lerp_angle(yaw_ok, yaw_meta, lo)
	var pos := pos_ok.lerp(pos_meta, lo)
	global_position = pos
	_giro.rotation.y = yaw
	if not _caja_libre_en(lugar):
		return false
	if not _acomodar_util_en_vista_actual(delta):
		global_position = pos_ok
		_giro.rotation.y = yaw_ok
		if not _caja_libre_en(lugar) or not _acomodar_util_en_vista_actual(delta):
			return false
		yaw = yaw_ok
		pos = pos_ok
	_control.orientar(yaw)
	_aplicar_pose_de_la_caja(_caja_largo_valido, _caja_offset_valido, -1.0)
	_guardar_pose_valida_de_la_caja(_caja_largo_valido, _caja_offset_valido)
	return true


func _buscar_vista_valida_de_la_caja() -> bool:
	var yaw_actual := _giro.rotation.y
	for paso in range(1, 37):
		var delta_yaw := deg_to_rad(5.0 * paso)
		for signo: float in [1.0, -1.0]:
			if paso == 36 and signo < 0.0:
				continue
			var yaw := yaw_actual + signo * delta_yaw
			_giro.rotation.y = yaw
			var solucion := _resolver_ubicacion_de_la_caja()
			if not solucion[2]:
				continue
			var largo: float = solucion[0]
			var offset: Vector3 = solucion[1]
			var lugar := _brazo_de_la_caja.transform * Vector3(0.0, 0.0, largo) + offset
			if not _caja_libre_en(lugar):
				continue
			if not _acomodar_util_en_vista_actual(-1.0):
				continue
			_control.orientar(yaw)
			_aplicar_pose_de_la_caja(largo, offset, -1.0)
			_guardar_pose_valida_de_la_caja(largo, offset)
			return true
	_giro.rotation.y = yaw_actual
	return false


## Barre la forma de la caja desde el cuerpo comprobando primero solapamiento inicial.
## Si arranca solapada por la semidiagonal a 45° (0.431 m contra la cápsula de 0.40 m), explora
## un margen corto frente al torso y, si no hay lugar en el eje, la separa de la pared.
func _resolver_ubicacion_de_la_caja() -> Array:
	# Barre acá y no lee el brazo: su barrido es de antes de `move_and_slide()`, y con ese largo la
	# forma quedaba adentro de la pared y rebotaba el cuerpo.
	var brazo := _brazo_de_la_caja
	var largo_max := 0.0 if _tiene_util_vertical_en_mano() else brazo.spring_length
	var espacio := get_world_3d().direct_space_state
	var eje := brazo.global_basis.z
	var barrido := PhysicsShapeQueryParameters3D.new()
	barrido.shape = brazo.shape
	barrido.transform = brazo.global_transform
	barrido.collision_mask = brazo.collision_mask
	barrido.exclude = _excluidos
	barrido.motion = Vector3.ZERO
	if espacio.intersect_shape(barrido, 1).is_empty():
		if largo_max <= 0.0:
			return [0.0, Vector3.ZERO, true]
		barrido.motion = eje * largo_max
		return [largo_max * espacio.cast_motion(barrido)[0], Vector3.ZERO, true]
	if largo_max > 0.0:
		var tope := minf(MARGEN_ESQUINA_DE_LA_CAJA, largo_max)
		for paso in range(1, PASOS_DE_LA_CAJA + 1):
			var inicio := tope * paso / PASOS_DE_LA_CAJA
			barrido.transform.origin = brazo.global_position + eje * inicio
			barrido.motion = Vector3.ZERO
			if not espacio.intersect_shape(barrido, 1).is_empty():
				continue
			var restante := largo_max - inicio
			barrido.motion = eje * restante
			return [inicio + restante * espacio.cast_motion(barrido)[0], Vector3.ZERO, true]
	return _separar_caja_de_la_pared(barrido, espacio)


func _separar_caja_de_la_pared(
	barrido: PhysicsShapeQueryParameters3D, espacio: PhysicsDirectSpaceState3D
) -> Array:
	var base_origen := _brazo_de_la_caja.global_position
	var origen := base_origen
	barrido.motion = Vector3.ZERO
	for _iter in PASOS_CORRECCION_DE_LA_CAJA:
		barrido.transform.origin = origen
		if espacio.intersect_shape(barrido, 1).is_empty():
			return [0.0, _giro.global_basis.inverse() * (origen - base_origen), true]
		var puntos := espacio.collide_shape(barrido, TOPE_DE_CHOQUES)
		var mayor_len_sq := 0.0
		var empuje := Vector3.ZERO
		for indice in range(0, puntos.size() - 1, 2):
			var sep := puntos[indice + 1] - puntos[indice]
			var len_sq := sep.length_squared()
			if len_sq > mayor_len_sq:
				mayor_len_sq = len_sq
				empuje = sep
		if mayor_len_sq <= 0.0000001:
			break
		var dist := sqrt(mayor_len_sq)
		origen += empuje / dist * (dist + HOLGURA_DE_LA_CAJA)
	return [0.0, _giro.global_basis.inverse() * (origen - base_origen), false]


func _caja_libre_en(lugar: Vector3) -> bool:
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = _brazo_de_la_caja.shape
	consulta.transform = _giro.global_transform * Transform3D(Basis.IDENTITY, lugar)
	consulta.collision_mask = _brazo_de_la_caja.collision_mask
	consulta.exclude = _excluidos
	return get_world_3d().direct_space_state.intersect_shape(consulta, 1).is_empty()


## Desde dónde y hacia dónde mira. La pide `reposicion_manual.gd` para saber dónde quiere el
## jugador apoyar la caja; el nodo de la cámara es privado y su ruta no se cruza desde afuera.
func mira() -> Transform3D:
	return _camara.global_transform


## Hacia adónde mira el jugador en el piso, sin el pitch. El cuerpo no gira: el yaw es del giro.
func frente() -> Vector3:
	return -_giro.global_basis.z


## La única puerta por la que otra escena puede decir «el jugador no controla»: el
## `ControlDelJugador` es de `dominio/` y su instancia vive privada acá. La piden por separado
## examinar un objeto y abrir la computadora, y sin ellas los dos
## degradan en silencio —el mouse sigue girando la cámara, el jugador sigue caminando—.
func suspendido() -> bool:
	return _control.esta_suspendido()


func suspender() -> void:
	# El aviso sale una sola vez, acá: mientras dura la suspensión `observar()` devuelve `false`,
	# así que si no se emitiera en este momento no se emitiría nunca y quien escucha se quedaría
	# creyendo que el jugador sigue enfocando algo durante toda la atención.
	var habia_objetivo := _control.objetivo() != Foco.SIN_OBJETIVO
	_control.suspender()
	if habia_objetivo:
		objetivo_perdido.emit()
	_publicar_la_referencia()


func reanudar() -> void:
	if not _vista_de_salida:
		_control.reanudar()


func orientar_la_salida(pose: PoseDeLaVista) -> void:
	_vista_de_salida = true
	velocity = Vector3.ZERO
	suspender()
	global_position += pose.posicion - _camara.global_position
	_giro.global_basis = Basis(Vector3.UP, pose.orientacion.x)
	_camara.rotation.x = pose.orientacion.y


## Recibe objetivo y mano, y contesta el contexto puro compartido por despacho y referencia.
func consultar_interaccion_con(consulta: Callable) -> void:
	_consultas_de_interaccion.append(consulta)


## La pausa vacía la referencia, y reanudar la vuelve a armar en el acto: el árbol detenido no
## corre la física que la publica.
func declarar_la_pausa(pausada: bool) -> void:
	_en_pausa = pausada
	_publicar_la_referencia()


## Quien atiende al jugador con el control suspendido declara aquí a quién; `NINGUNA` al soltarlo.
func declarar_la_atencion(familia: ReferenciaDeControles.Familia) -> void:
	_atendiendo = familia
	_publicar_la_referencia()


## Arma la referencia con la mano y la mira de este momento, y la publica si cambió. Qué líneas
## valen lo decide `ReferenciaDeControles`; acá se traduce lo enfocado a su clase.
func _publicar_la_referencia() -> void:
	var suspendido := _control.esta_suspendido() or _en_pausa
	var sostenido: ObjetoDelAlmacen = null
	var mira := ReferenciaDeControles.Mira.NADA
	var contexto := ReferenciaDeControles.Contexto.new()
	if not suspendido:
		if agarre != null:
			sostenido = agarre.manos().sostenido()
		mira = _mira_sobre(_enfocado)
		contexto = _contexto_sobre(_enfocado, sostenido)
	var examinando := examen.esta_examinando() and not _en_pausa
	var lineas := ReferenciaDeControles.lineas(
		sostenido != null, mira, contexto, suspendido, examinando
	)
	var mano := ReferenciaDeControles.familia_de(sostenido)
	var familias := Vector2i(mano, _familia_de_la_mira(contexto, suspendido))
	if lineas == _referencia and familias == _familias:
		return
	_referencia = lineas
	_familias = familias
	referencia_cambiada.emit(lineas, mano, familias.y)


## Lo fijo lo declara quien lo atiende; lo levantable se conoce por sus datos.
func _familia_de_la_mira(
	contexto: ReferenciaDeControles.Contexto, suspendido: bool
) -> ReferenciaDeControles.Familia:
	if _en_pausa:
		return ReferenciaDeControles.Familia.NINGUNA
	if suspendido:
		return _atendiendo
	if contexto.familia != ReferenciaDeControles.Familia.NINGUNA:
		return contexto.familia
	if _enfocado is Casillero:
		return ReferenciaDeControles.Familia.PRODUCTO
	return ReferenciaDeControles.familia_de(_datos_de(_enfocado))


func _mira_sobre(cuerpo: Node3D) -> ReferenciaDeControles.Mira:
	if cuerpo == null:
		return ReferenciaDeControles.Mira.NADA
	if cuerpo is CajaDelDeposito:
		return ReferenciaDeControles.Mira.CAJA
	if cuerpo is Casillero:
		if (cuerpo as Casillero).papel == Casillero.Papel.AGARRAR:
			return ReferenciaDeControles.Mira.LEVANTABLE
		return ReferenciaDeControles.Mira.FIJO
	var datos := _datos_de(cuerpo)
	if datos != null and datos.es_levantable():
		return ReferenciaDeControles.Mira.LEVANTABLE
	return ReferenciaDeControles.Mira.FIJO


## Cada puesto traduce sólo sus objetivos; lo fijo conserva su acción directa.
func _contexto_sobre(cuerpo: Node3D, sostenido: ObjetoDelAlmacen) -> ReferenciaDeControles.Contexto:
	if cuerpo == null:
		var vacio := ReferenciaDeControles.Contexto.new()
		if (
			sostenido is UnidadDeProducto
			and (sostenido as UnidadDeProducto).producto != null
			and Catalogo.es_consumible((sostenido as UnidadDeProducto).producto.id)
		):
			vacio.secundario = ReferenciaDeControles.Linea.CONSUMIR
		return vacio
	if cuerpo.has_method(METODO_CONTEXTO):
		return cuerpo.call(METODO_CONTEXTO, sostenido)
	for consulta in _consultas_de_interaccion:
		var contexto: ReferenciaDeControles.Contexto = consulta.call(cuerpo, sostenido)
		if contexto != null:
			return contexto
	if cuerpo.has_method(ReglasDeLosObjetos.METODO_ACCIONAR):
		return ReferenciaDeControles.contexto_de_lo_fijo(false, cuerpo is NotaDelLocal)
	var contexto := ReferenciaDeControles.Contexto.new()
	if cuerpo.has_method(ReglasDeLosObjetos.METODO_USAR):
		contexto.ruta_secundaria = ReferenciaDeControles.Ruta.USAR
		contexto.secundario = ReferenciaDeControles.Linea.INTERACTUAR
	return contexto


## Pone al jugador en `lugar`, quieto y con la vista horizontal hacia donde mira `lugar`.
func ubicar(lugar: Transform3D) -> void:
	_vista_de_salida = false
	global_position = lugar.origin
	velocity = Vector3.ZERO
	_control.orientar(lugar.basis.get_euler().y)
	_control.ponerse_de_pie()
	_aplicar_la_rotacion()
	reset_physics_interpolation()


## Qué `id` del dominio se está llevando en la mano, o `SIN_ID`.
##
## La única puerta por la que otra escena pregunta qué lleva el jugador — la pide el puesto de
## limpieza para saber qué útil hay en la mano, que es lo que decide qué hace cada uso:
## `PisoDelLocal` busca este `id` en su tabla de usos, y una mano con otra cosa no hace nada.
## Devuelve el `id` y nunca el nodo: un nodo cruzaría la dirección de las capas al revés.
func id_en_la_mano() -> StringName:
	var datos := agarre.manos().sostenido()
	if datos == null:
		return ObjetoDelAlmacen.SIN_ID
	return datos.id


## El yaw va al giro y el pitch a la cámara. Son los dibujados: con un mouse rápido, los mismos que
## los de la mirada. El dominio devuelve dos ángulos y no sabe a qué nodo van.
func _aplicar_la_rotacion() -> void:
	# Un jugador instanciado sin entrar al árbol recibe eventos igual, y todavía no tiene cámara.
	if _camara == null:
		return
	_giro.rotation.y = _control.yaw() if _retomando_la_vista else _control.yaw_dibujado()
	if not _asomado:
		_camara.rotation.x = _control.pitch() if _retomando_la_vista else _control.pitch_dibujado()


## `dominio/` decide SI el cursor tiene que estar tomado. El motor decide cuándo puede pedirlo.
func _el_cursor_esta_tomado() -> bool:
	return _control.quiere_el_cursor_tomado()


## Sólo desde un callback presionado activo, después de resolver la acción que puede suspender.
## La liberación sigue en física: ControlDePausa distingue esa escritura propia de Esc.
func tomar_el_cursor_desde_entrada() -> void:
	if _el_cursor_esta_tomado():
		_aplicar_el_modo_del_cursor(true)


func _aplicar_el_modo_del_cursor(desde_entrada: bool = false) -> void:
	var tomado := _el_cursor_esta_tomado() and not DetectorDeModoDeEntrada.tactil_activo()
	var modo := Input.MOUSE_MODE_CAPTURED if tomado else Input.MOUSE_MODE_VISIBLE
	if _leer_cursor.call() == modo:
		return
	if _en_web and tomado and not desde_entrada:
		return
	_escribir_cursor.call(modo)


## La identidad sigue siendo la del cuerpo; cambiar el punto visible no reemite el foco.
func _leer_la_mira() -> void:
	var excluido := Foco.SIN_OBJETIVO
	if agarre != null and agarre.punto_de_carga != null:
		var en_carga := agarre.punto_de_carga.get_child_count()
		if en_carga > 0:
			excluido = agarre.punto_de_carga.get_child(en_carga - 1).get_instance_id()
	if examen != null and examen.punto_de_examen != null:
		var en_examen := examen.punto_de_examen.get_child_count()
		if en_examen > 0:
			excluido = examen.punto_de_examen.get_child(en_examen - 1).get_instance_id()
	var elegibles_por_id: Dictionary[int, Node3D] = {}
	for cuerpo: Node3D in _campo.get_overlapping_bodies():
		if cuerpo == self or not cuerpo.is_in_group(ReglasDelJugador.GRUPO_INTERACTUABLE):
			continue
		var id_cuerpo := cuerpo.get_instance_id()
		if id_cuerpo == excluido:
			continue
		elegibles_por_id[id_cuerpo] = cuerpo
	if elegibles_por_id.is_empty():
		_aplicar_foco(null, Foco.SIN_OBJETIVO, 0.0)
		return
	var ojo := _camara.global_position
	var adelante := -_camara.global_basis.z
	var espacio := get_world_3d().direct_space_state
	var directo := _buscar_en_rayo_central(espacio, ojo, adelante, elegibles_por_id)
	if not directo.is_empty():
		var cuerpo_directo: Node3D = directo["cuerpo"]
		_aplicar_foco(cuerpo_directo, cuerpo_directo.get_instance_id(), directo["distancia"])
		return
	var actual := _control.objetivo()
	var candidatos: Array[CampoDeInteraccion.Candidato] = []
	var distancias: Dictionary[int, float] = {}
	for id_cuerpo: int in elegibles_por_id:
		var cuerpo := elegibles_por_id[id_cuerpo]
		var es_producto := _es_producto_de_mira(cuerpo)
		var limite := _desvio_limite_de(id_cuerpo, es_producto, actual)
		var candidato := _medir_puntos_de_candidato(cuerpo, limite, false, es_producto)
		if candidato.visible:
			candidatos.append(candidato)
			distancias[candidato.id] = candidato.distancia
	var id := CampoDeInteraccion.elegir(candidatos, excluido, actual)
	_aplicar_foco(elegibles_por_id.get(id), id, distancias.get(id, 0.0))


func _aplicar_foco(cuerpo: Node3D, id: int, distancia: float) -> void:
	_enfocado = cuerpo
	if not _control.observar(id, distancia, _enfocado != null):
		return
	if _control.objetivo() == Foco.SIN_OBJETIVO:
		objetivo_perdido.emit()
	else:
		objetivo_enfocado.emit(_enfocado, distancia)


## Lanza el rayo central una sola vez. Un impacto elegible tiene desvío 0 y menor distancia a lo
## largo de la vista, así que gana en `CampoDeInteraccion.elegir()` sin escanear otros cuerpos.
func _buscar_en_rayo_central(
	espacio: PhysicsDirectSpaceState3D,
	ojo: Vector3,
	adelante: Vector3,
	elegibles_por_id: Dictionary[int, Node3D]
) -> Dictionary:
	var consulta := PhysicsRayQueryParameters3D.create(
		ojo, ReglasDelJugador.fin_de_la_mira(ojo, adelante)
	)
	var excluidos: Array[RID] = [get_rid()]
	consulta.collision_mask = _campo.collision_mask
	consulta.exclude = excluidos
	var golpe := _lanzar_rayo(espacio, consulta)
	while not golpe.is_empty():
		var colision := golpe.get("collider") as Node3D
		if colision != null:
			var id_colision := colision.get_instance_id()
			if elegibles_por_id.has(id_colision):
				var impacto: Vector3 = golpe["position"]
				var distancia := ReglasDelJugador.proximidad(ojo, impacto)
				if distancia > ReglasDelJugador.ALCANCE_DE_LA_MIRA:
					break
				if (
					not colision.has_method("admite_foco_en")
					or bool(colision.call("admite_foco_en", impacto, ojo))
				):
					return {"cuerpo": colision, "distancia": distancia}
		# Una mancha no elegible no tapa lo que quedó detrás sobre la misma línea de vista.
		if colision is ManchaEnElPiso:
			excluidos.append((colision as CollisionObject3D).get_rid())
			consulta.exclude = excluidos
			golpe = _lanzar_rayo(espacio, consulta)
			continue
		break
	return {}


func _es_producto_de_mira(cuerpo: Node3D) -> bool:
	return "casillero" in cuerpo or _datos_de(cuerpo) is UnidadDeProducto


## Refleja el cono efectivo de `CampoDeInteraccion.elegir()`, incluida la histéresis del foco
## actual, para descartar puntos fuera de cono antes de consultar a la física.
func _desvio_limite_de(id_cuerpo: int, es_producto: bool, actual: int) -> float:
	var desvio_maximo := (
		ReglasDelJugador.DESVIO_MAXIMO_DE_PRODUCTOS
		if es_producto
		else ReglasDelJugador.DESVIO_MAXIMO_DE_LA_MIRA
	)
	if id_cuerpo == actual:
		return desvio_maximo / ReglasDelJugador.PERMANENCIA_DEL_FOCO
	return desvio_maximo


func _lanzar_rayo(
	espacio: PhysicsDirectSpaceState3D, consulta: PhysicsRayQueryParameters3D
) -> Dictionary:
	return espacio.intersect_ray(consulta)


## Los bounds orientan los rayos. Sólo un impacto real sobre el cuerpo da un punto visible.
func _medir_candidato(cuerpo: Node3D, desvio_limite: float = INF) -> CampoDeInteraccion.Candidato:
	return _medir_puntos_de_candidato(cuerpo, desvio_limite, true, _es_producto_de_mira(cuerpo))


func _medir_puntos_de_candidato(
	cuerpo: Node3D, desvio_limite: float, incluir_rayo_central: bool, es_producto: bool
) -> CampoDeInteraccion.Candidato:
	var ojo := _camara.global_position
	var adelante := -_camara.global_basis.z
	var puntos: Array[Vector3] = []
	if incluir_rayo_central:
		puntos.append(ReglasDelJugador.fin_de_la_mira(ojo, adelante))
	# La persona requiere la mira sobre alfa real: un rayo auxiliar no rescata transparencia.
	if not cuerpo.has_method("admite_foco_en"):
		for indice in cuerpo.get_child_count():
			var forma := cuerpo.get_child(indice) as CollisionShape3D
			if forma == null or forma.disabled or forma.shape == null:
				continue
			var limites := forma.global_transform * LimitesDeForma.de(forma.shape)
			var centro := limites.get_center()
			var eje := ojo + adelante * (centro - ojo).dot(adelante)
			puntos.append(eje.clamp(limites.position, limites.end))
			puntos.append(centro)
			for direccion: Vector3 in DIRECCIONES_DE_CARAS:
				puntos.append(centro + direccion * limites.size / 2)
	if puntos.is_empty():
		return CampoDeInteraccion.Candidato.new(cuerpo.get_instance_id(), INF, INF, true, false)
	var espacio: PhysicsDirectSpaceState3D = null
	var consulta: PhysicsRayQueryParameters3D = null
	var excluidos_base: Array[RID] = []
	var mejor: CampoDeInteraccion.Candidato = null
	for punto in puntos:
		var direccion := ojo.direction_to(punto)
		if direccion.is_zero_approx():
			continue
		var angulo := adelante.angle_to(direccion)
		if angulo > desvio_limite:
			continue
		if mejor != null and angulo >= mejor.desvio:
			continue
		if consulta == null:
			espacio = get_world_3d().direct_space_state
			excluidos_base = [get_rid()]
			consulta = PhysicsRayQueryParameters3D.new()
			consulta.from = ojo
			# Con la máscara del campo y no con todas: el contorno de un mueble lo envuelve, y un
			# rayo que lo mirara pegaría siempre ahí antes que en el mueble.
			consulta.collision_mask = _campo.collision_mask
		consulta.to = ReglasDelJugador.fin_de_la_mira(ojo, direccion)
		consulta.exclude = excluidos_base
		var golpe := _lanzar_rayo(espacio, consulta)
		# Una mancha es una superficie: no tapa lo que quedó tirado encima de ella.
		if golpe.get("collider") is ManchaEnElPiso and golpe.get("collider") != cuerpo:
			var excluidos := excluidos_base.duplicate()
			while golpe.get("collider") is ManchaEnElPiso and golpe.get("collider") != cuerpo:
				excluidos.append((golpe["collider"] as CollisionObject3D).get_rid())
				consulta.exclude = excluidos
				golpe = _lanzar_rayo(espacio, consulta)
		if golpe.get("collider") != cuerpo:
			continue
		var impacto: Vector3 = golpe.position
		if cuerpo.has_method("admite_foco_en") and not cuerpo.call("admite_foco_en", impacto, ojo):
			continue
		var candidato := CampoDeInteraccion.Candidato.new(
			cuerpo.get_instance_id(),
			ReglasDelJugador.proximidad(ojo, impacto),
			adelante.angle_to(impacto - ojo),
			true,
			true
		)
		candidato.es_producto = es_producto
		# El rayo de la mira va primero: si pega, no hay desvío menor. Si no, gana el punto más
		# cercano a la mira y no el primero que pegue, que saltaba de un punto a otro al mover el
		# cursor y hacía titilar el foco en el borde.
		if mejor == null or candidato.desvio < mejor.desvio:
			mejor = candidato
		if mejor.desvio < 0.001:
			break
	if mejor != null:
		return mejor
	return CampoDeInteraccion.Candidato.new(cuerpo.get_instance_id(), INF, INF, true, false)


## Lo que la mira enfoca ahora, o `null`.
func enfocado() -> Node3D:
	return _enfocado


## Los datos de un cuerpo del almacén, o `null` si no es un objeto. Se leen sin llamar a
## `interactuar()`, que activa cajas y puestos.
func _datos_de(cuerpo: Object) -> ObjetoDelAlmacen:
	if cuerpo != null and ReglasDeLosObjetos.PROPIEDAD_DATOS in cuerpo:
		return cuerpo.get(ReglasDeLosObjetos.PROPIEDAD_DATOS) as ObjetoDelAlmacen
	return null


## Lo que dice `nodo` al examinarlo, con la mano vacía o en la mano. Es ruteo: el texto lo
## contesta el puesto que lo cuenta, lo fijo con su método, o lo levantable con sus `datos`.
func texto_al_examinar_de(nodo: Node3D) -> String:
	if nodo == null:
		return ""
	if texto_contado.is_valid():
		var contado: String = texto_contado.call(nodo)
		if not contado.is_empty():
			return contado
	if nodo.has_method(METODO_TEXTO_AL_EXAMINAR):
		return nodo.call(METODO_TEXTO_AL_EXAMINAR)
	var datos := _datos_de(nodo)
	return datos.texto_al_examinar() if datos != null else ""


## Traduce «empezó un examen» a «el jugador no controla» y enciende la capa visual del examen.
func _al_empezar_a_examinar(_nodo: Node3D) -> void:
	if _contenedor_de_examen != null and _vista_de_examen != null:
		_sincronizar_camara_de_examen()
		_contenedor_de_examen.visible = true
		_vista_de_examen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	suspender()


func _al_terminar_de_examinar() -> void:
	if _contenedor_de_examen != null:
		_contenedor_de_examen.visible = false
	if _vista_de_examen != null:
		_vista_de_examen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	reanudar()
	if _vista_de_salida or not is_inside_tree() or agarre == null:
		return
	if _forma_de_la_caja != null and (_frente_ocupado or not _forma_de_la_caja.disabled):
		_acomodar_la_caja(-1.0)
	if agarre.punto_de_carga != null:
		_acomodar_lo_largo(-1.0)


func _sincronizar_camara_de_examen() -> void:
	if _camara_de_examen == null or _camara == null:
		return
	_camara_de_examen.global_transform = _camara.global_transform
	_camara_de_examen.fov = _camara.fov
	_camara_de_examen.near = _camara.near
	_camara_de_examen.far = _camara.far
	_camara_de_examen.projection = _camara.projection
	_camara_de_examen.size = _camara.size
	_camara_de_examen.keep_aspect = _camara.keep_aspect


## Lo soltado vuelve a colgar del mundo y no del punto de soltado, que se mueve con la cámara.
## Es cableado —quién es «el mundo» sólo lo sabe la escena— y por eso `Agarre` deja el objeto en
## el punto y avisa, en vez de salir a buscar dónde ponerlo.
func _devolver_al_mundo(nodo: Node3D) -> void:
	if nodo == _nodo_previo_al_agarre:
		_nodo_previo_al_agarre = null
	if nodo == _util_en_mano:
		_limpiar_pose_valida_del_util()
	var mundo := get_parent()
	if nodo == null or mundo == null or not nodo.is_inside_tree():
		return
	# Sale de donde se lo veía, que es hasta un paso de física atrás. Se mide en el punto del que
	# cuelga: soltarlo lo deja `top_level` y ya no hereda el dibujo del cuerpo. El reset evita que
	# se dibuje cruzando el local desde donde se lo agarró.
	var ancla := nodo.get_parent() as Node3D
	var atras := Vector3.ZERO
	if ancla != null:
		atras = ancla.get_global_transform_interpolated().origin - ancla.global_position
	# El dibujo va como mucho un paso atrás. El doble ya es un salto del cuerpo, no un atraso.
	var un_paso := velocity.length() / Engine.physics_ticks_per_second
	if atras.length() > 2.0 * un_paso:
		atras = Vector3.ZERO
	nodo.reparent(mundo, true)
	var datos := _datos_de(nodo)
	if nodo is RigidBody3D and datos != null and datos.se_apoya_derecho:
		nodo.global_basis = _derecho(nodo.global_basis)
		if ancla == agarre.punto_de_soltado and _apoyar_derecho_sobre_lo_mirado(nodo):
			nodo.reset_physics_interpolation()
			return
		if _dejar_al_lado(nodo):
			nodo.reset_physics_interpolation()
			return
		_ajustar_la_caida(nodo)
		nodo.reset_physics_interpolation()
		return
	# Sólo lo soltado al frente: vaciar las manos lo deja a los pies aunque se mire el piso.
	if nodo is RigidBody3D and ancla == agarre.punto_de_soltado and _apoyar_sobre_lo_mirado(nodo):
		nodo.reset_physics_interpolation()
		return
	nodo.global_position += atras
	nodo.reset_physics_interpolation()
	if nodo is RigidBody3D:
		_ajustar_la_caida(nodo)


## Apoya lo soltado sobre el punto que la mira toca, y devuelve si pudo. Qué superficie lo admite
## lo decide el dominio; acá se mide la superficie y si ahí entra.
func _apoyar_sobre_lo_mirado(cuerpo: RigidBody3D) -> bool:
	var golpe := _golpe_de_la_mira(cuerpo)
	if golpe.is_empty():
		return false
	var formas := _formas_de(cuerpo)
	if formas.is_empty():
		return false
	var base := _limites_de(cuerpo, formas).position.y
	var antes := cuerpo.global_position
	# Un roce por encima: apoyado justo, la consulta de abajo contestaría que choca con el piso.
	cuerpo.global_position = golpe["position"] + Vector3.UP * (ReglasDeLosObjetos.ROCE - base)
	if not _entra_entero(cuerpo, formas):
		cuerpo.global_position = antes
		return false
	return true


## Mide lugares cercanos sobre el mismo apoyo, con el volumen ya derecho.
func _apoyar_derecho_sobre_lo_mirado(cuerpo: RigidBody3D) -> bool:
	var golpe := _golpe_de_la_mira(cuerpo)
	if golpe.is_empty():
		return false
	var formas := _formas_de(cuerpo)
	if formas.is_empty():
		return false
	var limites := _limites_de(cuerpo, formas)
	var espacio := get_world_3d().direct_space_state
	var consulta := PhysicsRayQueryParameters3D.new()
	consulta.collision_mask = cuerpo.collision_mask
	consulta.exclude = _rids_del_conjunto(cuerpo, [get_rid()])
	var antes := cuerpo.global_position
	var punto: Vector3 = golpe["position"]
	# El piso tiene malla y volumen superpuestos: se identifica el apoyo con el mismo rayo
	# vertical que se usa alrededor, en vez de comparar dos maneras distintas de medirlo.
	consulta.from = punto + Vector3.UP * ReglasDeLosObjetos.ROCE
	consulta.to = punto - Vector3.UP * ReglasDeLosObjetos.ROCE
	var apoyo_apuntado := espacio.intersect_ray(consulta)
	if apoyo_apuntado.is_empty():
		return false
	var ancho := maxf(limites.size.x, limites.size.z)
	var centro := limites.get_center()
	for anillo in ReglasDeLosObjetos.LADOS_ALREDEDOR + 1:
		for lado in 1 if anillo == 0 else ReglasDeLosObjetos.LADOS_ALREDEDOR:
			var vuelta := Basis(Vector3.UP, TAU * lado / ReglasDeLosObjetos.LADOS_ALREDEDOR)
			var candidato := (
				punto + vuelta * Vector3.RIGHT * ancho * anillo / ReglasDeLosObjetos.LADOS_ALREDEDOR
			)
			consulta.from = candidato + Vector3.UP * ReglasDeLosObjetos.ROCE
			consulta.to = candidato - Vector3.UP * ReglasDeLosObjetos.ROCE
			var apoyo := espacio.intersect_ray(consulta)
			# Dos cajas pueden tener tapas a la misma altura: la altura sola no conserva el apoyo.
			if (
				apoyo.is_empty()
				or apoyo["rid"] != apoyo_apuntado["rid"]
				or absf(apoyo["position"].y - punto.y) > ReglasDeLosObjetos.ROCE
			):
				continue
			if not ReglasDeLosObjetos.admite_lo_soltado(
				apoyo["normal"].y, _datos_de(apoyo["collider"])
			):
				continue
			cuerpo.global_position = (
				candidato
				+ Vector3(-centro.x, ReglasDeLosObjetos.ROCE - limites.position.y, -centro.z)
			)
			if _entra_entero(cuerpo, formas):
				return true
	cuerpo.global_position = antes
	_sincronizar_contenido(cuerpo)
	return false


## El punto fijo puede quedar detrás de la madera. Se barre el volumen desde el jugador.
##
## **Y lo que queda metido en el cuerpo cae derecho al piso, al lado del jugador**, como la caja.
## El barrido no cuenta el cuerpo, que es de donde sale: lo que tiene más fondo que el lugar entre
## el cuerpo y una pared quedaba encimado con él, y la física lo sacaba a los empujones. Medido el
## 2026-09-30 mirando 40° abajo: un bidón a 0,7-1,0 m de una pared quedaba 5 cm adentro de ella, y
## a 0,5 m un balde saltaba 28 cm y la mopa salía despedida 42 cm de costado.
func _ajustar_la_caida(cuerpo: RigidBody3D) -> void:
	var inicio := _camara.global_position
	var recorrido := cuerpo.global_position - inicio
	var iniciales := _inicios_del_barrido(cuerpo, inicio, recorrido)
	if iniciales.is_empty():
		_dejar_al_lado(cuerpo)
		cuerpo.reset_physics_interpolation()
		return
	inicio = iniciales[0]
	recorrido = cuerpo.global_position - inicio
	var avance := 1.0
	var espacio := get_world_3d().direct_space_state
	for forma in _formas_de(cuerpo):
		var consulta := _consulta_de(forma, cuerpo, -recorrido)
		# Jolt genera contactos antes de tocar la pared. Soltar dentro de esa banda hacía
		# girar la unidad durante la caída, aunque su volumen todavía estuviera afuera.
		consulta.margin += ProjectSettings.get_setting(
			"physics/jolt_physics_3d/simulation/speculative_contact_distance", 0.0
		)
		consulta.motion = recorrido
		avance = minf(avance, espacio.cast_motion(consulta)[0])
	cuerpo.global_position = inicio + recorrido * avance
	# La holgura se conserva después del barrido, por fuera de la banda de contactos.
	if avance < 1.0:
		cuerpo.global_position -= recorrido.normalized() * HOLGURA_DE_LA_CAIDA
	# Si al lado tampoco entra, queda donde lo dejó el barrido: lo que ya no tiene lugar lo resuelve
	# la red de seguridad.
	if _metido_en_el_cuerpo(cuerpo) and _dejar_al_lado(cuerpo):
		cuerpo.reset_physics_interpolation()


## Una cabeza muy adelantada puede empezar el barrido ya dentro de la pared.
## cast_motion no resuelve solapes iniciales. Se comienza con la punta del volumen
## en la camara, solo si ese inicio completo esta libre, incluidos los solidos detras.
func _inicios_del_barrido(
	cuerpo: RigidBody3D, inicio: Vector3, recorrido: Vector3
) -> Array[Vector3]:
	var datos := _datos_de(cuerpo)
	if datos == null or not datos.es_largo:
		return [inicio]
	var formas := _formas_de(cuerpo)
	var espacio := get_world_3d().direct_space_state
	var toca := false
	var retroceso := 0.0
	var direccion := recorrido.normalized()
	for forma in formas:
		var consulta := _consulta_de(forma, cuerpo, -recorrido)
		toca = toca or not espacio.intersect_shape(consulta, 1).is_empty()
		var limites := (
			Transform3D(cuerpo.global_basis) * forma.transform * LimitesDeForma.de(forma.shape)
		)
		var punta := limites.position
		for eje in 3:
			if direccion[eje] > 0.0:
				punta[eje] += limites.size[eje]
		retroceso = maxf(retroceso, punta.dot(direccion))
	if not toca:
		return [inicio]
	var libre := inicio - direccion * (retroceso + ReglasDeLosObjetos.ROCE)
	for forma in formas:
		var consulta := _consulta_de(forma, cuerpo, libre - cuerpo.global_position)
		if not espacio.intersect_shape(consulta, 1).is_empty():
			return []
	return [libre]


## Si lo soltado quedó metido en el cuerpo del jugador más que un roce.
##
## Se mide con las formas de lo soltado contra el cuerpo solo: lo demás que tocan se excluye, y
## lo que queda es cuánto se superponen los dos. Tocarlo no cuenta: la física no tiene nada que
## sacar. Se pregunta desde lo soltado y no desde la cápsula: recién vuelto al mundo, el motor no
## lo encuentra donde quedó. Medido el 2026-09-30: preguntando desde la cápsula no aparecía.
func _metido_en_el_cuerpo(cuerpo: RigidBody3D) -> bool:
	# Llevando una caja, su volumen es parte del cuerpo, y lo que se suelta es ella: se mediría
	# metida en sí misma. A la caja la acomoda la reposición, que corre después.
	if not _forma_de_la_caja.disabled:
		return false
	var espacio := get_world_3d().direct_space_state
	for forma in _formas_de(cuerpo):
		var consulta := PhysicsShapeQueryParameters3D.new()
		consulta.shape = forma.shape
		consulta.transform = forma.global_transform
		consulta.collision_mask = collision_layer
		var otros := _rids_del_conjunto(cuerpo)
		var lo_toca := false
		for choque in espacio.intersect_shape(consulta, TOPE_DE_CHOQUES):
			if choque["rid"] == get_rid():
				lo_toca = true
			else:
				otros.append(choque["rid"])
		if not lo_toca:
			continue
		consulta.exclude = otros
		var puntos := espacio.collide_shape(consulta, TOPE_DE_CHOQUES)
		for indice in range(0, puntos.size() - 1, 2):
			if puntos[indice].distance_to(puntos[indice + 1]) > ReglasDeLosObjetos.ROCE:
				return true
	return false


## Lo deja derecho en el piso, al lado del jugador, en el primer lugar donde entra entero, y
## devuelve si lo encontró. Se prueba de adelante hacia los costados, como la caja.
##
## Derecho como la caja: la mira lo inclina, y un bidón inclinado apoyado en el piso se vuelca. Con
## el mismo rumbo, eso sí: lo que ya venía derecho cae sin girar.
func _dejar_al_lado(cuerpo: RigidBody3D) -> bool:
	var formas := _formas_de(cuerpo)
	if formas.is_empty():
		return false
	var antes := cuerpo.global_transform
	cuerpo.global_basis = _derecho(cuerpo.global_basis)
	var limites := _limites_de(cuerpo, formas)
	var capsula := _forma_del_cuerpo.shape as CapsuleShape3D
	var ancho := Vector2(limites.size.x, limites.size.z).length() / 2.0
	var lugares := LugaresDelPiso.alrededor(
		get_world_3d().direct_space_state,
		global_position,
		frente(),
		capsula.radius + ancho + ReglasDeLosObjetos.ROCE,
		limites.size.y,
		ReglasDeLosObjetos.CAIDA_HASTA_EL_PISO,
		ReglasDeLosObjetos.LADOS_ALREDEDOR,
		cuerpo.collision_mask,
		_rids_del_conjunto(cuerpo, [get_rid()])
	)
	var centro := limites.get_center()
	for punto in lugares:
		# Un roce por encima del piso, como al apoyarlo sobre lo mirado.
		cuerpo.global_position = (
			punto + Vector3(-centro.x, ReglasDeLosObjetos.ROCE - limites.position.y, -centro.z)
		)
		if _entra_entero(cuerpo, formas):
			return true
	cuerpo.global_transform = antes
	return false


## Si lo soltado entra entero donde está, cuerpo del jugador incluido. El hueco comercial
## conserva su reserva lógica aunque los contornos físicos dejen ese aire libre.
func _entra_entero(cuerpo: RigidBody3D, formas: Array[CollisionShape3D]) -> bool:
	_sincronizar_contenido(cuerpo)
	var espacio := get_world_3d().direct_space_state
	var excluidos := _rids_del_conjunto(cuerpo)
	for forma in formas:
		var lugar := PhysicsShapeQueryParameters3D.new()
		lugar.shape = forma.shape
		lugar.transform = forma.global_transform
		lugar.collision_mask = cuerpo.collision_mask | ReglasDeLosObjetos.CAPA_DEL_CONTORNO
		lugar.exclude = excluidos
		if not espacio.intersect_shape(lugar, 1).is_empty() or _ocupa_una_reserva(forma):
			return false
	return true


## La forma completa conserva orientación y escala al consultar la reserva del mueble. La reserva
## es la de cada pieza del mueble: la caja que las envuelve a todas incluye el piso que queda entre
## ellas.
func _ocupa_una_reserva(forma: CollisionShape3D) -> bool:
	var volumen := LimitesDeForma.de(forma.shape)
	for cuerpo: PhysicsBody3D in muebles_con_reserva:
		var malla := cuerpo.get_parent() as MeshInstance3D
		if malla == null or malla.mesh == null:
			continue
		for pieza: AABB in PiezasDeUnMueble.de_la_malla(malla.mesh):
			if ReservaDeLaGondola.se_superponen(
				volumen, forma.global_transform, pieza, malla.global_transform
			):
				return true
	return false


## La misma orientación sin la inclinación: el rumbo en el piso, y arriba para arriba. Si el
## costado quedó vertical —lo soltado venía acostado—, el rumbo sale del frente.
static func _derecho(base: Basis) -> Basis:
	var costado := Vector3(base.x.x, 0.0, base.x.z)
	if costado.length_squared() < 0.0001:
		var frente := Vector3(base.z.x, 0.0, base.z.z)
		if frente.length_squared() < 0.0001:
			return Basis.IDENTITY
		costado = Vector3.UP.cross(frente)
	costado = costado.normalized()
	return Basis(costado, Vector3.UP, costado.cross(Vector3.UP))


## Las formas con las que el cuerpo choca: las apagadas no cuentan. Incluye el contenido guardado
## salvo que se pida validar sólo el cuerpo propio (como el foco de la mira).
static func _formas_de(
	cuerpo: RigidBody3D, incluir_contenido: bool = true
) -> Array[CollisionShape3D]:
	var formas: Array[CollisionShape3D] = []
	for forma: CollisionShape3D in cuerpo.find_children("*", "CollisionShape3D", false, false):
		if not forma.disabled and forma.shape != null:
			formas.append(forma)
	if incluir_contenido and cuerpo.has_method("formas_del_contenido"):
		for extra: CollisionShape3D in cuerpo.call("formas_del_contenido"):
			if extra != null and not extra.disabled and extra.shape != null:
				formas.append(extra)
	return formas


static func _rids_del_conjunto(cuerpo: RigidBody3D, base: Array[RID] = []) -> Array[RID]:
	var excluidos: Array[RID] = base.duplicate()
	excluidos.append(cuerpo.get_rid())
	if cuerpo.has_method("rids_del_contenido"):
		for rid: RID in cuerpo.call("rids_del_contenido"):
			excluidos.append(rid)
	return excluidos


static func _sincronizar_contenido(cuerpo: RigidBody3D) -> void:
	if cuerpo.has_method("sincronizar_contenido"):
		cuerpo.call("sincronizar_contenido")


## Dónde toca la mira una superficie que admite lo soltado. Vacío si no toca nada o no lo admite.
func _golpe_de_la_mira(cuerpo: RigidBody3D) -> Dictionary:
	var ojo := _camara.global_position
	var consulta := PhysicsRayQueryParameters3D.create(
		ojo, ReglasDelJugador.fin_de_la_mira(ojo, -_camara.global_basis.z), cuerpo.collision_mask
	)
	consulta.exclude = _rids_del_conjunto(cuerpo, [get_rid()])
	var golpe := get_world_3d().direct_space_state.intersect_ray(consulta)
	if (
		golpe.is_empty()
		or golpe["collider"] is ContenedorDelLocal
		or golpe["collider"] is TapaDelContenedorLocal
		or not ReglasDeLosObjetos.admite_lo_soltado(golpe["normal"].y, _datos_de(golpe["collider"]))
	):
		return {}
	return golpe


## La consulta de una forma de lo soltado corrida en `corrimiento`, contra lo que choca el cuerpo
## y sin el jugador ni el cuerpo mismo.
func _consulta_de(
	forma: CollisionShape3D, cuerpo: RigidBody3D, corrimiento := Vector3.ZERO
) -> PhysicsShapeQueryParameters3D:
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = forma.shape
	consulta.transform = forma.global_transform
	consulta.transform.origin += corrimiento
	consulta.margin = safe_margin
	consulta.collision_mask = cuerpo.collision_mask
	consulta.exclude = _rids_del_conjunto(cuerpo, [get_rid()])
	return consulta


## Los límites de las formas en el mundo, con la orientación del cuerpo y sin su posición.
static func _limites_de(cuerpo: RigidBody3D, formas: Array[CollisionShape3D]) -> AABB:
	var limites := AABB()
	for indice in formas.size():
		var forma := formas[indice]
		var suyos := (
			Transform3D(cuerpo.global_basis) * forma.transform * LimitesDeForma.de(forma.shape)
			if forma.get_parent() == cuerpo
			else (
				Transform3D(Basis.IDENTITY, -cuerpo.global_position)
				* forma.global_transform
				* LimitesDeForma.de(forma.shape)
			)
		)
		limites = suyos if indice == 0 else limites.merge(suyos)
	return limites


func asomarse(marco: Transform3D, tamano: Vector2, profundidad: float) -> void:
	var pantalla := get_viewport().get_visible_rect().size
	var distancia := EncuadreDeLaVentanilla.distancia(
		tamano, profundidad, _camara.fov, pantalla.x / pantalla.y
	)
	if distancia <= 0.0:
		return
	if not _asomado:
		_camara_en_reposo = _camara.transform
	_asomado = true
	var elevacion := EncuadreDeLaVentanilla.elevacion(tamano, profundidad, distancia)
	_vista_asomada = Transform3D(
		marco.basis, marco.origin + marco.basis.z * distancia + marco.basis.y * elevacion
	)
	_camara.global_transform = _vista_asomada


func dejar_de_asomarse() -> void:
	if not _asomado:
		return
	_asomado = false
	_camara.transform = _camara_en_reposo
	_retomando_la_vista = _control.giro_atrasado()
	_aplicar_la_rotacion()
