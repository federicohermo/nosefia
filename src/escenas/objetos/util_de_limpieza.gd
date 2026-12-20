## Un útil de limpieza —la mopa, el balde o un jabón—: se levanta como cualquier objeto del
## almacén, y se dibuja con la malla del modelo que lo trae.
##
## La geometría se toma, por su nombre, del nodo del `.glb` que la dibujaba fija en el cuartito.
## La mopa y el balde añaden anclajes de fibras y datos del asa a copias temporales; no hay un
## asset duplicado que pueda quedar viejo al cambiar el modelo. El `transform` sí está escrito
## en la escena, y un caso afirma que coincide con el del modelo.
##
## Es cáscara: qué tiene el balde y de qué está mojada la mopa lo sabe `PisoDelLocal`. Acá vive la
## carga que se ve —el agua del balde, la punta mojada de la mopa—, y quien la pinta es el puesto
## de limpieza, con el color que contesta el dominio.
extends ObjetoAgarrable

const MODELO := preload("res://assets/models/SEPT_JUEGOS_PROTOTIPO.glb")
const SuperficieLiquida := preload("res://src/escenas/objetos/superficie_liquida.gd")
const FibrasDeLaMopa := preload("res://src/escenas/objetos/fibras_de_la_mopa.gd")
const Gotas := preload("res://src/escenas/objetos/gotas_del_balde.gd")

## Margen delante del plano cercano de la cámara para evitar cortes por redondeo.
const MARGEN_DELANTE_DE_CAMARA := 0.005

## Alcance cómodo del útil vertical en espacio de cámara.
const LIMITE_LATERAL_MIN := -0.65
const LIMITE_LATERAL_MAX := 0.65
const LIMITE_ALTURA_MIN := -0.95
const LIMITE_ALTURA_MAX := 0.20
const LIMITE_PROFUNDIDAD_MAX := -1.25

## Radios crecientes para salir de un obstáculo por el camino más corto en espacio de cámara.
const RADIOS_DE_EVASION: Array[float] = [0.04, 0.08, 0.14, 0.22, 0.32, 0.44, 0.58, 0.74, 0.92]
const RADIO_DE_EVASION_CONTINUO := 0.18
const PASOS_BISECCION := 5
## Pivote de la base de la mopa en su propio espacio (punta inferior de fibras = -0.851822)
## y dentro del balde (fondo interior = -0.1381, fondo exterior = -0.1560).
## Con la cabeza articulada paralela al fondo del balde, y = -0.142 asienta las fibras contra
## el fondo (el shader aplasta las puntas en y = -0.136, +2.1 mm sobre -0.1381 y +20 mm sobre
## -0.1560; sin clamp las fibras llegan a -0.1442 en reposo y -0.1462 en vaivén extremo).
## El collarín azul rígido (min_y = -0.788) queda en -0.0804..-0.0824 (+56 mm sobre -0.1381).
const BASE_DE_LA_MOPA_EN_MOPA := Vector3(0.0, -0.851822, 0.0)
const BASE_DE_LA_MOPA_EN_BALDE := Vector3(0.0, -0.142, -0.040)

## Inclinación de reposo alrededor de X (-12° hacia -Z, o +12° hacia +Z según _lado_de_la_mopa):
## aleja el palo del plano z = 0 de la manija levantada (agarre blanco en z = [-0.0139, +0.0139]).
const INCLINACION_REPOSO_X := -0.209440

## Límites seguros del vaivén en radianes (total |X| = [8°, 16°], Z = [-5°, +5°]):
## con articulación las fibras quedan aplastadas en y = -0.136 y r <= 0.145, palo en borde
## r <= 0.157 (interior 0.1778) y en altura del agarre blanco |z| >= 0.082 (agarre <= 0.0139).
const VAIVEN_X_MIN := -0.069813
const VAIVEN_X_MAX := 0.069813
const VAIVEN_Z_MAX := 0.087266

## Punto superior de referencia en espacio local del balde para capturar aceleración lineal y giro.
const PUNTO_DE_VAIVEN_EN_BALDE := Vector3(0.0, 0.90, -0.20)
const RIGIDEZ_VAIVEN := 38.0
const AMORTIGUACION_VAIVEN := 5.2
const RESPUESTA_ACEL_VAIVEN := 0.014
const ACELERACION_MAX_VAIVEN := 18.0
const PASO_VAIVEN := 1.0 / 120.0
const SALTO_REINICIO_VAIVEN := 0.5
const TOLERANCIA_VAIVEN_FIBRAS := 0.0005

static var _direcciones_de_evasion: Array[Vector3] = []

## El nodo del modelo que lo dibujaba fijo: su malla es la de este útil.
@export var nodo_del_modelo: StringName

@export var malla: MeshInstance3D
@export var escala_apoyada := 1.0
@export var examen: Examen

## Superficie del balde o anclaje de la punta para mojar y gotear. El color de la mopa
## lo dibujan sus fibras articuladas; los jabones no llevan carga.
@export var carga: MeshInstance3D

## Lo que se marca al enfocarlo: la malla, y no la carga, que queda adentro del balde.
@export var mallas: Array[MeshInstance3D] = []

## Cómo suena ahora. El balde suena distinto con agua y vacío, y los datos son un recurso que
## comparten todos los baldes: lo que cambia con el estado vive en cada instancia.
var sonoridad_vigente: EntradaSonora.Sonoridad = EntradaSonora.Sonoridad.NINGUNA

## Si el balde tiene agua. Lo escribe el puesto de limpieza con lo que contesta el dominio.
var con_agua := false
var contacto_del_movimiento: PhysicsBody3D
var _bajada: Tween
var _tamanos_originales: Dictionary[Node3D, Transform3D] = {}
var _gotas: Gotas
var _pintura_de_gotas: StandardMaterial3D
var _resguardado := false
var _tiene_pose_en_mano := false
var _pose_en_camara := Vector3.ZERO
var _util_guardado: ObjetoAgarrable
var _formas_guardadas: Array[CollisionShape3D] = []
var _rids_guardados: Array[RID] = []
var _fibras_guardadas: FibrasDeLaMopa
var _mallas_conjunto: Array[MeshInstance3D] = []
var _contenido_oculto := false
var _contenedor: ObjetoAgarrable
var _modo_congelado_guardado: RigidBody3D.FreezeMode = RigidBody3D.FREEZE_MODE_STATIC
var _vaiven := Vector2.ZERO
var _vaiven_previo := Vector2.ZERO
var _vel_vaiven := Vector2.ZERO
var _acel_vaiven := Vector2.ZERO
var _pos_previa_vaiven := Vector3.ZERO
var _vel_previa_vaiven := Vector3.ZERO
var _vaiven_muestreado := false
var _lado_de_la_mopa := -1.0
var _fibras_sincronizadas := false
var _vaiven_de_fibras := Vector2.ZERO
var _lado_de_fibras := 0.0
var _resetear_interpolacion_pendiente := false


## El jugador lo empuja al caminar contra él. El balde pesa lo que una caja.
func empujar(desplazamiento: Vector3) -> void:
	if _contenedor != null and is_instance_valid(_contenedor):
		_contenedor.call("empujar", desplazamiento)
		return
	_correrse(
		desplazamiento,
		(
			ReglasDeLosObjetos.ARRASTRE_DE_LA_CAJA
			if datos.se_apoya_derecho
			else ReglasDeLosObjetos.ARRASTRE_DE_LO_SUELTO
		)
	)


func volver_a_su_lugar() -> void:
	_contenido_oculto = false
	_contenedor = null
	_reiniciar_vaiven()
	sacar_util()
	super()


## Acopla otro útil adentro sin reparentarlo: el árbol y los `NodePath` del `.tscn` no cambian,
## y la sincronización directa sigue funcionando cuando `Agarre` reparenta al balde.
func guardar_util(util: ObjetoAgarrable) -> bool:
	if util == null or util == self:
		return false
	if _util_guardado == util:
		return true
	if _util_guardado != null:
		return false
	if util._padre_de_origen != null and util.get_parent() != util._padre_de_origen:
		util.reparent(util._padre_de_origen)
	_modo_congelado_guardado = util.freeze_mode
	util.top_level = false
	util.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	util.freeze = true
	util.linear_velocity = Vector3.ZERO
	util.angular_velocity = Vector3.ZERO
	util.collision_mask = util._mascara_de_origen
	util.collision_layer = 0 if _contenido_oculto else util._capa_de_origen
	if util.has_method("_actualizar_tamano"):
		util.call("_actualizar_tamano")
	if util.oclusion != null:
		util.oclusion.visible = false
	if "_contenedor" in util:
		util.set("_contenedor", self)
	add_collision_exception_with(util)
	util.add_collision_exception_with(self)
	_util_guardado = util
	_formas_guardadas.clear()
	for forma: CollisionShape3D in util.find_children("*", "CollisionShape3D", false, false):
		if not forma.disabled and forma.shape != null:
			_formas_guardadas.append(forma)
	_rids_guardados = [util.get_rid()]
	_fibras_guardadas = util.get("malla") as FibrasDeLaMopa
	_actualizar_mallas_conjunto()
	_lado_de_la_mopa = _elegir_lado_de_la_mopa()
	_reiniciar_vaiven()
	_fibras_sincronizadas = false
	_sincronizar_interpolacion_del_util()
	set_notify_transform(true)
	_actualizar_proceso()
	_sincronizar_transform_del_util()
	_sincronizar_fibras_del_util(true)
	util.reset_physics_interpolation()
	return true


## Desacopla el útil guardado. Al sacarlo con la mano no restaura capa/máscara porque `Agarre`
## ya las suspendió al tomarlo.
func sacar_util(restaurar_colision: bool = true) -> ObjetoAgarrable:
	var util := _util_guardado
	if util == null:
		return null
	_util_guardado = null
	_formas_guardadas.clear()
	_rids_guardados.clear()
	_fibras_guardadas = null
	_fibras_sincronizadas = false
	_lado_de_la_mopa = -1.0
	_actualizar_mallas_conjunto()
	_reiniciar_vaiven()
	_actualizar_proceso()
	if not _se_lleva_vertical():
		set_notify_transform(false)
	util.freeze_mode = _modo_congelado_guardado
	util.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	if "_contenedor" in util and util.get("_contenedor") == self:
		util.set("_contenedor", null)
	var fibras := util.get("malla") as FibrasDeLaMopa
	if fibras != null:
		fibras.liberar()
	remove_collision_exception_with(util)
	util.remove_collision_exception_with(self)
	if util.oclusion != null:
		util.oclusion.visible = true
	if restaurar_colision:
		_contenido_oculto = false
		util.collision_layer = util._capa_de_origen
		util.collision_mask = util._mascara_de_origen
	util.reset_physics_interpolation()
	return util


func lleva_a(nodo: Node) -> bool:
	return nodo != null and _util_guardado == nodo


## Signo en Z hacia el que se inclina el útil guardado (-1.0 o +1.0), o 0.0 si el balde va vacío.
func lado_del_contenido() -> float:
	return _lado_de_la_mopa if _util_guardado != null else 0.0


func formas_del_contenido() -> Array[CollisionShape3D]:
	if _util_guardado == null:
		return []
	_sincronizar_transform_del_util()
	return _formas_guardadas


func rids_del_contenido() -> Array[RID]:
	if _util_guardado == null:
		return []
	return _rids_guardados


func sincronizar_contenido() -> void:
	_sincronizar_transform_del_util()


func ocultar_colision_del_contenido() -> void:
	_contenido_oculto = true
	_mantener_vertical()
	_resetear_interpolacion_pendiente = false
	if is_inside_tree():
		reset_physics_interpolation()
	if _util_guardado != null:
		_util_guardado.collision_layer = 0
		_reiniciar_vaiven()
		_sincronizar_interpolacion_del_util()
		_sincronizar_transform_del_util()
		_sincronizar_fibras_del_util(true)
		_util_guardado.reset_physics_interpolation()


func restaurar_colision_del_contenido() -> void:
	_contenido_oculto = false
	_resetear_interpolacion_pendiente = false
	if is_inside_tree():
		reset_physics_interpolation()
	if _util_guardado != null:
		_util_guardado.collision_layer = _util_guardado._capa_de_origen
		_reiniciar_vaiven()
		_sincronizar_interpolacion_del_util()
		_sincronizar_transform_del_util()
		_sincronizar_fibras_del_util(true)
		_util_guardado.reset_physics_interpolation()


func _elegir_lado_de_la_mopa() -> float:
	if malla != null and "_angulo" in malla and float(malla.get("_angulo")) < 0.0:
		return 1.0
	return -1.0


func _base_de_la_mopa_en_balde() -> Vector3:
	return Vector3(
		BASE_DE_LA_MOPA_EN_BALDE.x,
		BASE_DE_LA_MOPA_EN_BALDE.y,
		absf(BASE_DE_LA_MOPA_EN_BALDE.z) * _lado_de_la_mopa
	)


func _pose_de_la_mopa(vaiven: Vector2 = _vaiven) -> Transform3D:
	var inclinacion := absf(INCLINACION_REPOSO_X) * _lado_de_la_mopa
	var giro := Basis(Vector3.BACK, vaiven.y) * Basis(Vector3.RIGHT, inclinacion + vaiven.x)
	return Transform3D(giro, _base_de_la_mopa_en_balde() - giro * BASE_DE_LA_MOPA_EN_MOPA)


func _reiniciar_vaiven() -> void:
	_vaiven = Vector2.ZERO
	_vaiven_previo = Vector2.ZERO
	_vel_vaiven = Vector2.ZERO
	_acel_vaiven = Vector2.ZERO
	_pos_previa_vaiven = Vector3.ZERO
	_vel_previa_vaiven = Vector3.ZERO
	_vaiven_muestreado = false


func _avanzar_vaiven(delta: float) -> void:
	if delta <= 0.0 or not is_inside_tree():
		return
	var paso := minf(delta, 0.1)
	var punto_local := Vector3(
		PUNTO_DE_VAIVEN_EN_BALDE.x,
		PUNTO_DE_VAIVEN_EN_BALDE.y,
		absf(PUNTO_DE_VAIVEN_EN_BALDE.z) * _lado_de_la_mopa
	)
	var punto := to_global(punto_local)
	var distancia := punto - _pos_previa_vaiven
	if not _vaiven_muestreado or distancia.length() > SALTO_REINICIO_VAIVEN:
		_reiniciar_vaiven()
		_vaiven_muestreado = true
		_pos_previa_vaiven = punto
		return
	var velocidad := distancia / paso
	var aceleracion := global_basis.inverse() * ((velocidad - _vel_previa_vaiven) / paso)
	_pos_previa_vaiven = punto
	_vel_previa_vaiven = velocidad
	_acel_vaiven = _acel_vaiven.lerp(
		Vector2(aceleracion.x, aceleracion.z).limit_length(ACELERACION_MAX_VAIVEN),
		1.0 - exp(-paso / 0.06)
	)
	var objetivo := Vector2(
		clampf(-_acel_vaiven.y * RESPUESTA_ACEL_VAIVEN, VAIVEN_X_MIN, VAIVEN_X_MAX),
		clampf(_acel_vaiven.x * RESPUESTA_ACEL_VAIVEN, -VAIVEN_Z_MAX, VAIVEN_Z_MAX)
	)
	var restante := paso
	while restante > 0.0:
		var subpaso := minf(PASO_VAIVEN, restante)
		_vel_vaiven += (
			((objetivo - _vaiven) * RIGIDEZ_VAIVEN - _vel_vaiven * AMORTIGUACION_VAIVEN) * subpaso
		)
		_vaiven += _vel_vaiven * subpaso
		if _vaiven.x < VAIVEN_X_MIN or _vaiven.x > VAIVEN_X_MAX:
			_vaiven.x = clampf(_vaiven.x, VAIVEN_X_MIN, VAIVEN_X_MAX)
			_vel_vaiven.x = 0.0
		if _vaiven.y < -VAIVEN_Z_MAX or _vaiven.y > VAIVEN_Z_MAX:
			_vaiven.y = clampf(_vaiven.y, -VAIVEN_Z_MAX, VAIVEN_Z_MAX)
			_vel_vaiven.y = 0.0
		restante -= subpaso


func _actualizar_proceso() -> void:
	var activo := _util_guardado != null
	process_physics_priority = 2 if activo else 0
	process_priority = 10 if activo else 0
	set_physics_process(activo)
	set_process(activo or _se_lleva_vertical())
	_actualizar_escucha_fisica(activo)


func _actualizar_escucha_fisica(activo: bool) -> void:
	if not is_inside_tree():
		return
	var arbol := get_tree()
	if arbol == null:
		return
	var conectado := arbol.physics_frame.is_connected(_al_iniciar_cuadro_fisico)
	if activo and not conectado:
		arbol.physics_frame.connect(_al_iniciar_cuadro_fisico)
	elif not activo and conectado:
		arbol.physics_frame.disconnect(_al_iniciar_cuadro_fisico)


func _al_iniciar_cuadro_fisico() -> void:
	if _util_guardado == null or not _esta_en_mano():
		return
	_consumir_reset_de_interpolacion()
	_sincronizar_transform_del_util()


func _consumir_reset_de_interpolacion() -> void:
	if not _resetear_interpolacion_pendiente or not is_inside_tree():
		return
	_resetear_interpolacion_pendiente = false
	reset_physics_interpolation()
	if _util_guardado != null:
		_util_guardado.reset_physics_interpolation()


func _esta_en_mano() -> bool:
	return (freeze and not top_level) or (is_inside_tree() and not is_physics_interpolated())


func _sincronizar_interpolacion_del_util() -> void:
	if _util_guardado == null:
		return
	var modo := (
		Node.PHYSICS_INTERPOLATION_MODE_OFF
		if _esta_en_mano()
		else Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	)
	if _util_guardado.physics_interpolation_mode != modo:
		_util_guardado.physics_interpolation_mode = modo
		_util_guardado.reset_physics_interpolation()


func _util_esta_en_destino() -> bool:
	if _util_guardado == null or not is_inside_tree() or not _util_guardado.is_inside_tree():
		return true
	return _util_guardado.global_transform.is_equal_approx(
		global_transform * _pose_de_la_mopa(_vaiven)
	)


func _vaiven_dibujado() -> Vector2:
	return _vaiven_previo.lerp(_vaiven, Engine.get_physics_interpolation_fraction())


func _sincronizar_transform_del_util() -> void:
	if _util_guardado == null or not is_inside_tree() or not _util_guardado.is_inside_tree():
		return
	var destino := global_transform * _pose_de_la_mopa(_vaiven)
	if not _util_guardado.global_transform.is_equal_approx(destino):
		_util_guardado.global_transform = destino


func _sincronizar_pose_dibujada_del_util() -> void:
	if _util_guardado == null or not is_inside_tree() or not _util_guardado.is_inside_tree():
		return
	var vaiven_visual := _vaiven_dibujado()
	var balde_visual := get_global_transform_interpolated()
	var destino := balde_visual * _pose_de_la_mopa(vaiven_visual)
	if not _util_guardado.global_transform.is_equal_approx(destino):
		_util_guardado.global_transform = destino
	_sincronizar_fibras_en_pose(balde_visual, vaiven_visual)


func _sincronizar_fibras_del_util(forzar: bool = false) -> void:
	if _fibras_guardadas == null or not is_inside_tree():
		return
	_sincronizar_transform_del_util()
	_sincronizar_fibras_en_pose(global_transform, _vaiven, forzar)


func _sincronizar_fibras_en_pose(
	transform_balde: Transform3D, vaiven: Vector2, forzar: bool = false
) -> void:
	if _fibras_guardadas == null or not is_inside_tree():
		return
	if (
		not forzar
		and _fibras_sincronizadas
		and _lado_de_fibras == _lado_de_la_mopa
		and vaiven.distance_to(_vaiven_de_fibras) < TOLERANCIA_VAIVEN_FIBRAS
	):
		return
	_fibras_guardadas.limitar_en_pose(self, transform_balde, 1.0)
	_vaiven_de_fibras = vaiven
	_lado_de_fibras = _lado_de_la_mopa
	_fibras_sincronizadas = true


func _actualizar_mallas_conjunto() -> void:
	_mallas_conjunto.clear()
	if malla != null:
		_mallas_conjunto.append(malla)
	if _util_guardado != null and "malla" in _util_guardado:
		var otra := _util_guardado.get("malla") as MeshInstance3D
		if otra != null:
			_mallas_conjunto.append(otra)


## Recupera la pose de transporte antes de comprobar si el paso vuelve a estar libre.
func restaurar_pose_en_mano() -> void:
	if not _resguardado and not _tiene_pose_en_mano:
		return
	_resguardado = false
	_tiene_pose_en_mano = false
	_pose_en_camara = Vector3.ZERO
	transform = Transform3D(orientacion_en_mano, Vector3.ZERO)
	_mantener_vertical()
	_sincronizar_transform_del_util()


## Acomoda de manera continua el útil vertical delante de la cámara sin atravesar sólidos.
## Con `delta < 0.0` resuelve sin inercia; con `delta >= 0.0` vuelve suavizado hacia el reposo.
func resguardar_en_mano(camara: Camera3D, cabe: Callable, delta: float = -1.0) -> bool:
	if _bajada != null and _bajada.is_running():
		return false
	var ancla := get_parent() as Node3D
	if ancla == null:
		return false
	var vertical := _base_vertical(camara)
	var d_near := distancia_minima_de_camara(camara, vertical)
	var p_reposo := camara.to_local(ancla.global_position)
	var p_reposo_seguro := Vector3(p_reposo.x, p_reposo.y, minf(p_reposo.z, -d_near))
	var es_inicial := not _tiene_pose_en_mano
	var anterior := global_transform
	var p_actual := _pose_en_camara if es_inicial else camara.to_local(anterior.origin)
	var p_cand := (
		p_reposo_seguro
		if es_inicial or delta < 0.0
		else RetornoDeLaMano.acercar(p_actual, p_reposo_seguro, delta)
	)
	p_cand.z = minf(p_cand.z, -d_near)
	if _pose_cabe(camara, cabe, vertical, p_cand):
		_aplicar_pose_en_mano(camara, vertical, p_cand, p_reposo, es_inicial)
		return true
	var alternativa := _pose_libre_alternativa(
		camara, cabe, vertical, p_actual, p_cand, p_reposo_seguro, d_near, es_inicial, delta
	)
	if not alternativa.is_empty():
		_aplicar_pose_en_mano(camara, vertical, alternativa[0], p_reposo, es_inicial)
		return true
	global_transform = anterior
	_sincronizar_transform_del_util()
	return false


func _pose_libre_alternativa(
	camara: Camera3D,
	cabe: Callable,
	vertical: Basis,
	p_actual: Vector3,
	p_cand: Vector3,
	p_reposo_seguro: Vector3,
	d_near: float,
	es_inicial: bool,
	delta: float
) -> Array[Vector3]:
	if not es_inicial and delta >= 0.0:
		var p_prev_seguro := Vector3(p_actual.x, p_actual.y, minf(p_actual.z, -d_near))
		if _pose_cabe(camara, cabe, vertical, p_prev_seguro):
			var limite := _biseccionar_pose(camara, cabe, vertical, p_prev_seguro, p_cand)
			return [_deslizar_hacia_reposo(camara, cabe, vertical, limite, p_cand)]
		var hallado := _buscar_pose_libre_cercana(
			camara, cabe, vertical, p_prev_seguro, d_near, RADIO_DE_EVASION_CONTINUO
		)
		if not hallado.is_empty():
			return hallado
		return []
	return _buscar_pose_libre_cercana(camara, cabe, vertical, p_reposo_seguro, d_near)


func _base_vertical(camara: Camera3D) -> Basis:
	var derecha := camara.global_basis.x
	derecha.y = 0.0
	if derecha.length_squared() < 0.000001:
		return global_basis.orthonormalized()
	derecha = derecha.normalized()
	return Basis(derecha, Vector3.UP, derecha.cross(Vector3.UP))


func distancia_minima_de_camara(camara: Camera3D, vertical: Basis) -> float:
	var inv_camara := camara.global_basis.inverse()
	var max_z := -INF
	var pose_mopa := _pose_de_la_mopa(_vaiven) if _util_guardado != null else Transform3D.IDENTITY
	for parte: MeshInstance3D in _mallas_conjunto:
		if parte == null or parte.mesh == null:
			continue
		var offset := (
			pose_mopa * parte.transform
			if _util_guardado != null and parte != malla
			else parte.transform
		)
		var limites := parte.get_aabb()
		for indice in 8:
			var punto_local := offset * limites.get_endpoint(indice)
			max_z = maxf(max_z, (inv_camara * (vertical * punto_local)).z)
	if max_z == -INF:
		return camara.near + MARGEN_DELANTE_DE_CAMARA
	return camara.near + max_z + MARGEN_DELANTE_DE_CAMARA


func _pose_cabe(camara: Camera3D, cabe: Callable, vertical: Basis, pose_cam: Vector3) -> bool:
	var candidato := Transform3D(vertical, camara.to_global(pose_cam))
	if not _cabe_en_transform(camara, candidato):
		return false
	global_transform = candidato
	_sincronizar_transform_del_util()
	return cabe.call(self)


func _biseccionar_pose(
	camara: Camera3D, cabe: Callable, vertical: Basis, libre: Vector3, bloqueado: Vector3
) -> Vector3:
	var lo := libre
	var hi := bloqueado
	for _i in PASOS_BISECCION:
		var medio := (lo + hi) * 0.5
		if _pose_cabe(camara, cabe, vertical, medio):
			lo = medio
		else:
			hi = medio
	return lo


func _deslizar_hacia_reposo(
	camara: Camera3D, cabe: Callable, vertical: Basis, base: Vector3, meta: Vector3
) -> Vector3:
	var actual := base
	for eje in 3:
		if is_equal_approx(actual[eje], meta[eje]):
			continue
		var intento := actual
		intento[eje] = meta[eje]
		if _pose_cabe(camara, cabe, vertical, intento):
			actual = intento
		else:
			actual = _biseccionar_pose(camara, cabe, vertical, actual, intento)
	return actual


func _buscar_pose_libre_cercana(
	camara: Camera3D,
	cabe: Callable,
	vertical: Basis,
	origen: Vector3,
	d_near: float,
	radio_maximo: float = INF
) -> Array[Vector3]:
	var direcciones := _direcciones()
	for radio: float in RADIOS_DE_EVASION:
		if radio > radio_maximo:
			break
		var mejor_dist_sq := INF
		var mejor := Vector3.ZERO
		for dir: Vector3 in direcciones:
			var cand := _acotar_en_camara(origen + dir * radio, d_near)
			if (
				cand.is_equal_approx(origen)
				or cand.distance_to(origen) > radio_maximo
				or not _pose_cabe(camara, cabe, vertical, cand)
			):
				continue
			var borde := _biseccionar_pose(camara, cabe, vertical, cand, origen)
			var dist_sq := borde.distance_squared_to(origen)
			if dist_sq < mejor_dist_sq:
				mejor_dist_sq = dist_sq
				mejor = borde
		if mejor_dist_sq < INF:
			return [mejor]
	return []


func _aplicar_pose_en_mano(
	camara: Camera3D, vertical: Basis, pose_cam: Vector3, p_reposo: Vector3, es_inicial: bool
) -> void:
	global_transform = Transform3D(vertical, camara.to_global(pose_cam))
	_pose_en_camara = pose_cam
	_tiene_pose_en_mano = true
	_resguardado = pose_cam.distance_squared_to(p_reposo) > 0.000001
	_sincronizar_transform_del_util()
	if es_inicial:
		_resetear_interpolacion_pendiente = false
		reset_physics_interpolation()
		if _util_guardado != null:
			_util_guardado.reset_physics_interpolation()


static func _acotar_en_camara(punto: Vector3, d_near: float) -> Vector3:
	return Vector3(
		clampf(punto.x, LIMITE_LATERAL_MIN, LIMITE_LATERAL_MAX),
		clampf(punto.y, LIMITE_ALTURA_MIN, LIMITE_ALTURA_MAX),
		clampf(punto.z, LIMITE_PROFUNDIDAD_MAX, -d_near)
	)


static func _direcciones() -> Array[Vector3]:
	if not _direcciones_de_evasion.is_empty():
		return _direcciones_de_evasion
	# Primero los 6 ejes, luego diagonales de arista y esquina: favorece desplazamientos simples.
	for rango: int in [1, 2, 3]:
		for sx: int in [-1, 0, 1]:
			for sy: int in [-1, 0, 1]:
				for sz: int in [-1, 0, 1]:
					if absi(sx) + absi(sy) + absi(sz) == rango:
						_direcciones_de_evasion.append(Vector3(sx, sy, sz).normalized())
	return _direcciones_de_evasion


func _cabe_en_transform(camara: Camera3D, base_global: Transform3D) -> bool:
	var inv_camara := camara.global_transform.affine_inverse()
	var pose_mopa := _pose_de_la_mopa(_vaiven) if _util_guardado != null else Transform3D.IDENTITY
	var limite_z := -camara.near
	for parte: MeshInstance3D in _mallas_conjunto:
		if parte == null or parte.mesh == null:
			continue
		var local := (
			pose_mopa * parte.transform
			if _util_guardado != null and parte != malla
			else parte.transform
		)
		var en_camara := inv_camara * base_global * local
		var limites := parte.get_aabb()
		for indice in 8:
			if (en_camara * limites.get_endpoint(indice)).z >= limite_z:
				return false
	return true


## El origen solo no basta: el borde del balde o el extremo del mango pueden cruzar el ojo.
func cabe_delante_de_la_camara(camara: Camera3D) -> bool:
	return _cabe_en_transform(camara, global_transform)


func _ready() -> void:
	super()
	if datos.se_apoya_derecho:
		# Suelto no se vuelca: tumbado, el agua no se ve y la mopa no se moja en él.
		axis_lock_angular_x = true
		axis_lock_angular_z = true
	if datos.id == ReglasDeLaLimpieza.ID_DEL_BALDE:
		sonoridad_vigente = EntradaSonora.sonoridad_del_balde(false)
	malla.mesh = malla_del_modelo(nodo_del_modelo)
	_actualizar_mallas_conjunto()
	if datos.id == ReglasDeLaLimpieza.ID_DE_LA_MOPA:
		# Un volumen rígido no acompaña la cabeza al apoyarse. La humedad ya tiñe las fibras;
		# conservar este nodo como anclaje mantiene la mojada, el goteo y el color de la carga.
		carga.mesh = null
		_gotas = Gotas.new()
		_pintura_de_gotas = StandardMaterial3D.new()
		_pintura_de_gotas.cull_mode = BaseMaterial3D.CULL_DISABLED
		_pintura_de_gotas.roughness = 0.3
		add_child(_gotas)
		_gotas.preparar(_pintura_de_gotas)
	if escala_apoyada != 1.0:
		for parte: Node3D in [malla, carga, get_node("Forma")]:
			_tamanos_originales[parte] = parte.transform
		_actualizar_tamano()
	_actualizar_proceso()
	if _se_lleva_vertical():
		set_notify_transform(true)


func _mallas_de_contacto() -> Array[MeshInstance3D]:
	return [malla]


## El balde y los bidones acompañan la mira sin inclinarse con ella.
func _se_lleva_vertical() -> bool:
	return datos.se_apoya_derecho or ReglasDeLaLimpieza.JABONES.has(datos.id)


func _integrate_forces(estado: PhysicsDirectBodyState3D) -> void:
	super(estado)
	if _util_guardado == null or not is_inside_tree() or not _util_guardado.is_inside_tree():
		return
	var destino := estado.transform * _pose_de_la_mopa(_vaiven)
	if not _util_guardado.global_transform.is_equal_approx(destino):
		PhysicsServer3D.body_set_state(
			_util_guardado.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, destino
		)
		_util_guardado.global_transform = destino


func _physics_process(delta: float) -> void:
	if _util_guardado == null:
		return
	_consumir_reset_de_interpolacion()
	_sincronizar_interpolacion_del_util()
	if (
		not _esta_en_mano()
		and sleeping
		and _vaiven.is_zero_approx()
		and _vel_vaiven.is_zero_approx()
		and _util_esta_en_destino()
	):
		return
	_vaiven_previo = _vaiven
	_avanzar_vaiven(delta)
	_sincronizar_transform_del_util()
	_sincronizar_fibras_del_util()


func _process(_delta: float) -> void:
	_mantener_vertical()
	_consumir_reset_de_interpolacion()
	if _util_guardado == null or not _esta_en_mano():
		return
	_sincronizar_interpolacion_del_util()
	_sincronizar_pose_dibujada_del_util()


## Conserva el punto de carga y el giro horizontal, sin heredar el cabeceo de la vista.
func _mantener_vertical() -> void:
	if not is_inside_tree() or datos == null or not _se_lleva_vertical():
		return
	if not freeze or top_level:
		return
	if examen != null and examen.esta_examinando():
		return
	var ancla := get_parent() as Node3D
	if ancla == null:
		return
	var derecha := ancla.global_basis.x
	derecha.y = 0.0
	if derecha.length_squared() < 0.000001:
		return
	derecha = derecha.normalized()
	var vertical := Basis(derecha, Vector3.UP, derecha.cross(Vector3.UP))
	# Evita volver a notificar un transform que ya corregimos.
	if not global_basis.is_equal_approx(vertical):
		global_basis = vertical


## El movimiento pertenece al util: el ancla sigue el brazo del jugador en cada cuadro.
func mostrar_la_mojada(
	balde: Node3D,
	punto_mundo: Vector3 = Vector3.INF,
	orientacion_de_destino: Basis = Basis.IDENTITY
) -> void:
	if not freeze or top_level:
		return
	_resguardado = false
	if _bajada != null:
		_bajada.kill()
	contacto_del_movimiento = balde as PhysicsBody3D
	if punto_mundo.is_finite():
		(malla as FibrasDeLaMopa).liberar()
	transform = Transform3D(orientacion_en_mano, Vector3.ZERO)
	_bajada = create_tween()
	_bajada.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var mover := _mover_la_mopa.bind(balde, punto_mundo, orientacion_de_destino)
	var duracion := ReglasDeLaLimpieza.DURACION_DE_LA_MOJADA
	_bajada.tween_method(mover, 0.0, 1.0, duracion * 0.4)
	_bajada.tween_interval(duracion * 0.2)
	_bajada.tween_method(mover, 1.0, 0.0, duracion * 0.4)


## La cabeza salva el borde del recipiente y entra desde arriba, sin mover la cámara.
func _mover_la_mopa(
	progreso: float,
	balde: Node3D,
	punto_mundo: Vector3 = Vector3.INF,
	orientacion_de_destino: Basis = Basis.IDENTITY
) -> void:
	if not is_instance_valid(balde) or not freeze or top_level:
		return
	var reposo := Transform3D(orientacion_en_mano, Vector3.ZERO)
	var destino_explicito := punto_mundo.is_finite()
	if progreso <= 0.0:
		transform = reposo
		contacto_del_movimiento = null
		if destino_explicito:
			(malla as FibrasDeLaMopa).liberar()
		else:
			(malla as FibrasDeLaMopa).limitar_en(balde, 0.0)
		return
	contacto_del_movimiento = balde as PhysicsBody3D
	var ancla := get_parent() as Node3D
	var inicio := ancla.global_transform * reposo
	var destino := (
		orientacion_de_destino.orthonormalized()
		if destino_explicito
		else balde.global_basis.orthonormalized()
	)
	var orientacion := inicio.basis.orthonormalized().slerp(destino, progreso)
	var desde := inicio * carga.position
	var hasta := punto_mundo if destino_explicito else balde.to_global(Vector3(0.0, 0.07, 0.0))
	# El punto del inodoro queda bajo el asiento; el arco lo salva antes de bajar a la taza.
	var borde := hasta.y + 0.24 if destino_explicito else balde.to_global(Vector3(0.0, 0.18, 0.0)).y
	var control := hasta
	control.y = maxf(desde.y, borde) + 0.35
	# La tangente final es vertical: primero salva el borde, luego baja por la abertura.
	var cabeza := desde.lerp(control, progreso).lerp(control.lerp(hasta, progreso), progreso)
	global_transform = Transform3D(orientacion, cabeza - orientacion * carga.position)
	if destino_explicito:
		(malla as FibrasDeLaMopa).enjuagar_en(contacto_del_movimiento)
	else:
		(malla as FibrasDeLaMopa).limitar_en(balde, progreso)


## Agarre quita y vuelve a colgar el nodo tanto al soltar como al cambiar de mano.
## La orientacion mundial de ese instante la conserva Agarre antes de quitarlo.
func _notification(que: int) -> void:
	if que == NOTIFICATION_ENTER_TREE:
		_actualizar_escucha_fisica(_util_guardado != null)
	if que == NOTIFICATION_EXIT_TREE:
		_actualizar_escucha_fisica(false)
	if que == NOTIFICATION_UNPARENTED:
		_resguardado = false
		_tiene_pose_en_mano = false
		_pose_en_camara = Vector3.ZERO
	if que == NOTIFICATION_PARENTED:
		_resetear_interpolacion_pendiente = true
		_actualizar_tamano.call_deferred()
		if _util_guardado != null:
			_reiniciar_vaiven()
			_sincronizar_interpolacion_del_util()
			_sincronizar_transform_del_util()
	if que == NOTIFICATION_TRANSFORM_CHANGED:
		_mantener_vertical()
		if _util_guardado != null and _esta_en_mano() and Engine.is_in_physics_frame():
			_sincronizar_transform_del_util()
	if que == NOTIFICATION_UNPARENTED and _bajada != null:
		_bajada.kill()
		_bajada = null
		contacto_del_movimiento = null
		(malla as FibrasDeLaMopa).liberar()


## Agranda lo apoyado desde su base, sin cambiar el tamaño que ocupa en la mano.
func _actualizar_tamano() -> void:
	if _tamanos_originales.is_empty() or not is_inside_tree():
		return
	var escala := 1.0 if freeze and not top_level else escala_apoyada
	var base := malla.mesh.get_aabb().position.y
	var ajuste := Transform3D(
		Basis.IDENTITY.scaled(Vector3.ONE * escala), Vector3.UP * base * (1.0 - escala)
	)
	for parte: Node3D in _tamanos_originales:
		parte.transform = ajuste * _tamanos_originales[parte]


## Muestra la carga del color que se le pasa, o la esconde. Cuál y de qué color lo decide el
## dominio: acá sólo se pinta.
func mostrar_la_carga(cargada: bool, color: Color, cantidad: float = 1.0) -> void:
	if carga is SuperficieLiquida:
		(carga as SuperficieLiquida).presentar(cargada)
		(carga as SuperficieLiquida).pintar(color)
	else:
		carga.visible = cargada
		(carga.material_override as StandardMaterial3D).albedo_color = (
			color if cantidad >= 1.0 else Color(0.72, 0.70, 0.62).lerp(color, cantidad)
		)
		if malla is FibrasDeLaMopa:
			(malla as FibrasDeLaMopa).mostrar_la_carga(cargada, color, cantidad)


func mostrar_goteo(cargada: bool, color: Color) -> void:
	if _gotas == null or not cargada or not is_visible_in_tree():
		return
	if not _pintura_de_gotas.albedo_color.is_equal_approx(color):
		_pintura_de_gotas.albedo_color = color
	_gotas.emitir(carga.global_position + Vector3.DOWN * 0.025, Vector3.DOWN * 0.2, 1)


func color_de_la_carga() -> Color:
	if carga is SuperficieLiquida:
		return (carga as SuperficieLiquida).color_de_la_superficie()
	return (carga.material_override as StandardMaterial3D).albedo_color


## La malla del nodo del modelo que se llama así, o `null`.
##
## Se lee del `SceneState` y no instanciando el modelo: son doscientos nodos para quedarse con uno.
static func malla_del_modelo(nombre: StringName) -> Mesh:
	var estado := MODELO.get_state()
	for nodo: int in estado.get_node_count():
		if estado.get_node_name(nodo) != nombre:
			continue
		for propiedad: int in estado.get_node_property_count(nodo):
			if estado.get_node_property_name(nodo, propiedad) == &"mesh":
				return estado.get_node_property_value(nodo, propiedad)
	return null
