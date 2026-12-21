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
const PartesDeManija := preload("res://src/escenas/objetos/partes_de_manija.gd")

## Margen delante del plano cercano de la cámara para evitar cortes por redondeo.
const MARGEN_DELANTE_DE_CAMARA := 0.005
const TOLERANCIA_DE_ALCANCE := 0.001

## Alcance del útil vertical en cámara, ceñido a PuntoDeCarga (0.30, -0.30, -0.618).
const LIMITE_LATERAL_MIN := -0.15
const LIMITE_LATERAL_MAX := 0.50
const LIMITE_ALTURA_MIN := -0.58
const LIMITE_ALTURA_MAX := -0.05
const LIMITE_PROFUNDIDAD_MAX := -0.72
const MARGEN_DE_PROFUNDIDAD_CON_NEAR := 0.05

## Radios crecientes para salir de un obstáculo por el camino más corto en espacio de cámara.
const RADIOS_DE_EVASION: Array[float] = [0.04, 0.08, 0.14, 0.22, 0.32, 0.44, 0.58, 0.74, 0.92]
const RADIO_DE_EVASION_CONTINUO := 0.22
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
const HOLGURA_SUELO_DEL_BALDE := 0.015
const HOLGURA_SUELO_DEL_CONJUNTO := 0.035
const MARGEN_COLISION_DEL_CONJUNTO := 0.008
const RADIOS_DE_SEPARACION_DEL_BALDE: Array[float] = [0.04, 0.08, 0.14, 0.20, 0.28, 0.38]
const GIROS_DE_ACOMODO_EN_LUGAR: Array[float] = [
	PI * 0.5, -PI * 0.5, PI * 0.25, -PI * 0.25, PI * 0.75, -PI * 0.75, PI
]
const GIROS_DE_SEPARACION: Array[float] = [0.0, PI * 0.5, -PI * 0.5]
const RADIO_APOYO_DEL_BALDE := 0.18
const PASOS_BISECCION_SEPARACION := 6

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
var _malla_medida: Mesh
var _transform_malla_medida := Transform3D.IDENTITY
var _angulo_malla_medida := NAN
var _puntos_fijos := PackedVector3Array()
var _vertices_manija := PackedVector3Array()
var _puntos_envolvente := PackedVector3Array()
var _malla_guardada_medida: Mesh
var _transform_malla_guardada := Transform3D.IDENTITY
var _puntos_envolvente_guardada := PackedVector3Array()
var _util_guardado: ObjetoAgarrable
var _formas_propias: Array[CollisionShape3D] = []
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
	var arrastre := (
		ReglasDeLosObjetos.ARRASTRE_DE_LA_CAJA
		if datos.se_apoya_derecho
		else ReglasDeLosObjetos.ARRASTRE_DE_LO_SUELTO
	)
	if _util_guardado != null and not freeze and is_inside_tree():
		var paso_h := Vector3(desplazamiento.x, 0.0, desplazamiento.z) * arrastre
		var acotado := _acotar_paso_del_contenido(global_transform, paso_h)
		desplazamiento = Vector3(acotado.x / arrastre, desplazamiento.y, acotado.z / arrastre)
	_correrse(desplazamiento, arrastre)


func volver_a_su_lugar() -> void:
	_contenido_oculto = false
	_contenedor = null
	_reiniciar_vaiven()
	sacar_util()
	super()


## Acopla otro útil adentro sin reparentarlo: el árbol y los `NodePath` del `.tscn` no cambian,
## y la sincronización directa sigue funcionando cuando `Agarre` reparenta al balde.
## Con `solo_probar = true` verifica si existe una pose libre sin mutar el balde ni el útil.
func guardar_util(util: ObjetoAgarrable, solo_probar: bool = false) -> bool:
	if util == null or util == self or (_util_guardado != null and _util_guardado != util):
		return false
	if _util_guardado == util:
		return true
	var formas := _formas_activas_de(util)
	var lado_elegido := _elegir_lado_de_la_mopa()
	var pose := {}
	if is_inside_tree() and not _esta_en_mano():
		pose = _buscar_pose_para_guardar(util, formas, lado_elegido)
		if pose.is_empty():
			return false
		lado_elegido = float(pose["lado"])
	if solo_probar:
		return true
	if not pose.is_empty():
		_aplicar_pose_en_el_piso(pose["transform"] as Transform3D)
	_acoplar_util(util, formas, lado_elegido)
	return true


func _formas_activas_de(util: ObjetoAgarrable) -> Array[CollisionShape3D]:
	var formas: Array[CollisionShape3D] = []
	for forma: CollisionShape3D in util.find_children("*", "CollisionShape3D", false, false):
		if not forma.disabled and forma.shape != null:
			formas.append(forma)
	return formas


func _transform_forma_guardada(util: ObjetoAgarrable, forma: CollisionShape3D) -> Transform3D:
	if "_tamanos_originales" in util:
		var originales: Dictionary = util.get("_tamanos_originales")
		if originales.has(forma):
			return originales[forma] as Transform3D
	return forma.transform


func _aplicar_pose_en_el_piso(transform_destino: Transform3D) -> void:
	if global_transform.is_equal_approx(transform_destino):
		return
	global_transform = transform_destino
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	PhysicsServer3D.body_set_state(
		get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, global_transform
	)
	PhysicsServer3D.body_set_state(
		get_rid(), PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, Vector3.ZERO
	)
	PhysicsServer3D.body_set_state(
		get_rid(), PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, Vector3.ZERO
	)
	reset_physics_interpolation()


func _acoplar_util(
	util: ObjetoAgarrable, formas: Array[CollisionShape3D], lado_elegido: float
) -> void:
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
	_formas_guardadas = formas
	_rids_guardados = [util.get_rid()]
	_fibras_guardadas = util.get("malla") as FibrasDeLaMopa
	_actualizar_mallas_conjunto()
	_lado_de_la_mopa = lado_elegido
	_alinear_manija_al_contenido()
	_reiniciar_vaiven()
	_fibras_sincronizadas = false
	_sincronizar_interpolacion_del_util()
	set_notify_transform(true)
	_actualizar_proceso()
	_sincronizar_transform_del_util()
	_sincronizar_fibras_del_util(true)
	util.reset_physics_interpolation()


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
	_malla_guardada_medida = null
	_transform_malla_guardada = Transform3D.IDENTITY
	_puntos_envolvente_guardada = PackedVector3Array()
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


func _base_de_la_mopa_en_balde(lado: float = _lado_de_la_mopa) -> Vector3:
	return Vector3(
		BASE_DE_LA_MOPA_EN_BALDE.x,
		BASE_DE_LA_MOPA_EN_BALDE.y,
		absf(BASE_DE_LA_MOPA_EN_BALDE.z) * lado
	)


func _pose_de_la_mopa(vaiven: Vector2 = _vaiven, lado: float = _lado_de_la_mopa) -> Transform3D:
	var inclinacion := absf(INCLINACION_REPOSO_X) * lado
	var giro := Basis(Vector3.BACK, vaiven.y) * Basis(Vector3.RIGHT, inclinacion + vaiven.x)
	return Transform3D(giro, _base_de_la_mopa_en_balde(lado) - giro * BASE_DE_LA_MOPA_EN_MOPA)


func _excluidos_para(util: ObjetoAgarrable) -> Array[RID]:
	var excluidos: Array[RID] = [get_rid()]
	if util != null:
		excluidos.append(util.get_rid())
	var obs: Variant = malla.get("observador") if malla != null and "observador" in malla else null
	if obs is CollisionObject3D and is_instance_valid(obs):
		excluidos.append((obs as CollisionObject3D).get_rid())
	elif util != null:
		var fibras := util.get("malla") as FibrasDeLaMopa
		if fibras != null and is_instance_valid(fibras.observador):
			excluidos.append(fibras.observador.get_rid())
	return excluidos


func _excluidos_del_conjunto() -> Array[RID]:
	return _excluidos_para(_util_guardado)


func _mascara_de_solidos() -> int:
	return collision_mask if collision_mask != 0 else _mascara_de_origen


func _consulta_de_forma_en(
	forma: CollisionShape3D,
	transform_mundial: Transform3D,
	excluidos: Array[RID],
	margen: float = MARGEN_COLISION_DEL_CONJUNTO,
	holgura_suelo: float = HOLGURA_SUELO_DEL_CONJUNTO
) -> PhysicsShapeQueryParameters3D:
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = forma.shape
	consulta.transform = transform_mundial
	consulta.transform.origin += Vector3.UP * holgura_suelo
	consulta.margin = margen
	consulta.collision_mask = _mascara_de_solidos()
	consulta.exclude = excluidos
	return consulta


func _conjunto_libre_en(
	espacio: PhysicsDirectSpaceState3D,
	transform_balde: Transform3D,
	util: ObjetoAgarrable,
	formas: Array[CollisionShape3D],
	lado: float,
	vaiven: Vector2,
	incluir_balde: bool,
	excluidos: Array[RID]
) -> bool:
	if incluir_balde:
		for forma: CollisionShape3D in _formas_propias:
			var consulta := _consulta_de_forma_en(
				forma,
				transform_balde * forma.transform,
				excluidos,
				MARGEN_COLISION_DEL_CONJUNTO,
				HOLGURA_SUELO_DEL_BALDE
			)
			if not espacio.intersect_shape(consulta, 1).is_empty():
				return false
	var pose_mopa := transform_balde * _pose_de_la_mopa(vaiven, lado)
	for forma: CollisionShape3D in formas:
		var consulta := _consulta_de_forma_en(
			forma, pose_mopa * _transform_forma_guardada(util, forma), excluidos
		)
		if not espacio.intersect_shape(consulta, 1).is_empty():
			return false
	return true


func _contenido_libre_en(
	transform_balde: Transform3D,
	lado: float,
	vaiven: Vector2,
	incluir_balde: bool = false,
	espacio: PhysicsDirectSpaceState3D = null
) -> bool:
	if _util_guardado == null or not is_inside_tree():
		return true
	var mundo := espacio if espacio != null else get_world_3d().direct_space_state
	return _conjunto_libre_en(
		mundo,
		transform_balde,
		_util_guardado,
		_formas_guardadas,
		lado,
		vaiven,
		incluir_balde,
		_excluidos_del_conjunto()
	)


func _poses_libres_en(
	transform_balde: Transform3D, vaiven: Vector2, espacio: PhysicsDirectSpaceState3D = null
) -> bool:
	if not _contenido_libre_en(transform_balde, _lado_de_la_mopa, Vector2.ZERO, false, espacio):
		return false
	if vaiven.is_zero_approx():
		return true
	return _contenido_libre_en(transform_balde, _lado_de_la_mopa, vaiven, false, espacio)


func _fraccion_libre_del_contenido(
	espacio: PhysicsDirectSpaceState3D,
	pose_mopa: Transform3D,
	movimiento: Vector3,
	excluidos: Array[RID]
) -> float:
	var segura := 1.0
	for forma: CollisionShape3D in _formas_guardadas:
		var consulta := _consulta_de_forma_en(forma, pose_mopa * forma.transform, excluidos)
		consulta.motion = movimiento
		var res := espacio.cast_motion(consulta)
		segura = minf(segura, res[0])
		if segura <= 0.0:
			return 0.0
	return segura


func _fraccion_libre_del_paso(
	espacio: PhysicsDirectSpaceState3D,
	transform_balde: Transform3D,
	movimiento: Vector3,
	vaiven: Vector2,
	excluidos: Array[RID]
) -> float:
	var segura := _fraccion_libre_del_contenido(
		espacio,
		transform_balde * _pose_de_la_mopa(Vector2.ZERO, _lado_de_la_mopa),
		movimiento,
		excluidos
	)
	if segura > 0.0 and not vaiven.is_zero_approx():
		segura = minf(
			segura,
			_fraccion_libre_del_contenido(
				espacio,
				transform_balde * _pose_de_la_mopa(vaiven, _lado_de_la_mopa),
				movimiento,
				excluidos
			)
		)
	if segura <= 0.0:
		return 0.0
	var destino := Transform3D(transform_balde.basis, transform_balde.origin + movimiento * segura)
	if _poses_libres_en(destino, vaiven, espacio):
		return segura
	if not _poses_libres_en(transform_balde, vaiven, espacio):
		return 0.0
	var lo := 0.0
	var hi := segura
	for _i in PASOS_BISECCION_SEPARACION:
		var medio := (lo + hi) * 0.5
		var prueba := Transform3D(
			transform_balde.basis, transform_balde.origin + movimiento * medio
		)
		if _poses_libres_en(prueba, vaiven, espacio):
			lo = medio
		else:
			hi = medio
	return lo


func _deslizar_contra_solido(
	espacio: PhysicsDirectSpaceState3D,
	transform_balde: Transform3D,
	movimiento: Vector3,
	vaiven: Vector2,
	excluidos: Array[RID]
) -> Vector3:
	var resultado := movimiento
	var sonda := movimiento.normalized() * 0.02
	var poses: Array[Transform3D] = [
		transform_balde * _pose_de_la_mopa(Vector2.ZERO, _lado_de_la_mopa)
	]
	if not vaiven.is_zero_approx():
		poses.append(transform_balde * _pose_de_la_mopa(vaiven, _lado_de_la_mopa))
	for pose_mopa: Transform3D in poses:
		for forma: CollisionShape3D in _formas_guardadas:
			var consulta := _consulta_de_forma_en(forma, pose_mopa * forma.transform, excluidos)
			consulta.transform.origin += sonda
			var info := espacio.get_rest_info(consulta)
			if info.is_empty():
				continue
			var normal: Vector3 = info.get("normal", Vector3.ZERO)
			normal.y = 0.0
			if normal.length_squared() < 0.01:
				continue
			normal = normal.normalized()
			var hacia_pared := resultado.dot(normal)
			if hacia_pared < 0.0:
				resultado -= normal * hacia_pared
	resultado.y = 0.0
	return resultado


func _paso_desde_bloqueo(
	mundo: PhysicsDirectSpaceState3D,
	transform_balde: Transform3D,
	paso_h: Vector3,
	vaiven: Vector2,
	excluidos: Array[RID]
) -> Vector3:
	var destino := Transform3D(transform_balde.basis, transform_balde.origin + paso_h)
	if _poses_libres_en(destino, vaiven, mundo):
		return paso_h
	var deslize := _deslizar_contra_solido(mundo, transform_balde, paso_h, vaiven, excluidos)
	if deslize.length_squared() <= 1e-10:
		return Vector3.ZERO
	var destino_deslize := Transform3D(transform_balde.basis, transform_balde.origin + deslize)
	if _poses_libres_en(destino_deslize, vaiven, mundo):
		return deslize
	return deslize * _fraccion_libre_del_paso(mundo, transform_balde, deslize, vaiven, excluidos)


func _acotar_paso_del_contenido(
	transform_balde: Transform3D,
	paso_h: Vector3,
	vaiven: Vector2 = _vaiven,
	espacio: PhysicsDirectSpaceState3D = null
) -> Vector3:
	paso_h.y = 0.0
	if (
		_util_guardado == null
		or _formas_guardadas.is_empty()
		or not is_inside_tree()
		or paso_h.length_squared() < 1e-10
	):
		return paso_h
	var mundo := espacio if espacio != null else get_world_3d().direct_space_state
	var excluidos := _excluidos_del_conjunto()
	var fraccion := _fraccion_libre_del_paso(mundo, transform_balde, paso_h, vaiven, excluidos)
	if fraccion >= 0.999:
		return paso_h
	if fraccion <= 0.001:
		return _paso_desde_bloqueo(mundo, transform_balde, paso_h, vaiven, excluidos)
	var avance := paso_h * fraccion
	var restante := paso_h - avance
	var en_contacto := Transform3D(transform_balde.basis, transform_balde.origin + avance)
	var deslize := _deslizar_contra_solido(mundo, en_contacto, restante, vaiven, excluidos)
	if deslize.length_squared() > 1e-10:
		avance += (
			deslize * _fraccion_libre_del_paso(mundo, en_contacto, deslize, vaiven, excluidos)
		)
	return avance


func _acotar_vaiven_contra_solidos() -> void:
	if _contenido_libre_en(global_transform, _lado_de_la_mopa, _vaiven):
		return
	var libre := _vaiven_previo
	if not _contenido_libre_en(global_transform, _lado_de_la_mopa, libre):
		libre = Vector2.ZERO
		if not _contenido_libre_en(global_transform, _lado_de_la_mopa, libre):
			_vaiven = Vector2.ZERO
			_vel_vaiven = Vector2.ZERO
			return
	var bloqueado := _vaiven
	for _i in PASOS_BISECCION:
		var medio := (libre + bloqueado) * 0.5
		if _contenido_libre_en(global_transform, _lado_de_la_mopa, medio):
			libre = medio
		else:
			bloqueado = medio
	_vaiven = libre
	_vel_vaiven = Vector2.ZERO


func _buscar_pose_para_guardar(
	util: ObjetoAgarrable, formas: Array[CollisionShape3D], lado_preferido: float
) -> Dictionary:
	var espacio := get_world_3d().direct_space_state
	var lado_opuesto := -lado_preferido
	var excluidos := _excluidos_para(util)
	for lado: float in [lado_preferido, lado_opuesto]:
		if _conjunto_libre_en(
			espacio, global_transform, util, formas, lado, Vector2.ZERO, true, excluidos
		):
			return {"transform": global_transform, "lado": lado}
	for angulo: float in GIROS_DE_ACOMODO_EN_LUGAR:
		var girado := Transform3D(global_basis.rotated(Vector3.UP, angulo), global_position)
		for lado: float in [lado_preferido, lado_opuesto]:
			if _conjunto_libre_en(
				espacio, girado, util, formas, lado, Vector2.ZERO, true, excluidos
			):
				return {"transform": girado, "lado": lado}
	return _buscar_separacion_en_el_piso(espacio, util, formas, lado_preferido, excluidos)


func _buscar_separacion_en_el_piso(
	espacio: PhysicsDirectSpaceState3D,
	util: ObjetoAgarrable,
	formas: Array[CollisionShape3D],
	lado_preferido: float,
	excluidos: Array[RID]
) -> Dictionary:
	var lado_opuesto := -lado_preferido
	var direcciones := _direcciones_de_separacion(espacio, util, formas, lado_preferido, excluidos)
	for radio: float in RADIOS_DE_SEPARACION_DEL_BALDE:
		var mejor_dist_sq := INF
		var mejor_pose := {}
		for dir: Vector3 in direcciones:
			var destino := global_position + dir * radio
			if not _destino_de_separacion_valido(espacio, destino, excluidos):
				continue
			for angulo: float in GIROS_DE_SEPARACION:
				var base := (
					global_basis
					if is_zero_approx(angulo)
					else global_basis.rotated(Vector3.UP, angulo)
				)
				var candidato := Transform3D(base, destino)
				for lado: float in [lado_preferido, lado_opuesto]:
					if not _conjunto_libre_en(
						espacio, candidato, util, formas, lado, Vector2.ZERO, true, excluidos
					):
						continue
					var borde := _biseccionar_separacion(
						espacio, base, dir, radio, util, formas, lado, excluidos
					)
					var dist_sq := borde.distance_squared_to(global_position)
					if dist_sq < mejor_dist_sq:
						mejor_dist_sq = dist_sq
						mejor_pose = {"transform": Transform3D(base, borde), "lado": lado}
		if mejor_dist_sq < INF:
			return mejor_pose
	return {}


func _direcciones_de_separacion(
	espacio: PhysicsDirectSpaceState3D,
	util: ObjetoAgarrable,
	formas: Array[CollisionShape3D],
	lado: float,
	excluidos: Array[RID]
) -> Array[Vector3]:
	var direcciones: Array[Vector3] = []
	for signo: float in [lado, -lado]:
		var pose_mopa := global_transform * _pose_de_la_mopa(Vector2.ZERO, signo)
		for forma: CollisionShape3D in formas:
			var consulta := _consulta_de_forma_en(
				forma, pose_mopa * _transform_forma_guardada(util, forma), excluidos
			)
			var info := espacio.get_rest_info(consulta)
			if info.is_empty():
				continue
			var normal: Vector3 = info.get("normal", Vector3.ZERO)
			normal.y = 0.0
			if normal.length_squared() > 0.01:
				direcciones.append(normal.normalized())
	var frente := Vector3(global_basis.z.x, 0.0, global_basis.z.z)
	if frente.length_squared() < 0.0001:
		frente = Vector3.BACK
	frente = frente.normalized()
	for paso: int in 16:
		direcciones.append(frente.rotated(Vector3.UP, paso * TAU / 16.0))
	return direcciones


func _destino_de_separacion_valido(
	espacio: PhysicsDirectSpaceState3D, destino: Vector3, excluidos: Array[RID]
) -> bool:
	var rayo_paso := PhysicsRayQueryParameters3D.create(
		global_position, destino, _mascara_de_solidos(), excluidos
	)
	if not espacio.intersect_ray(rayo_paso).is_empty():
		return false
	return _superficie_sostiene_al_balde(espacio, destino, excluidos)


func _superficie_sostiene_al_balde(
	espacio: PhysicsDirectSpaceState3D, destino: Vector3, excluidos: Array[RID]
) -> bool:
	var puntos: Array[Vector3] = [
		Vector3.ZERO,
		Vector3(RADIO_APOYO_DEL_BALDE, 0.0, 0.0),
		Vector3(-RADIO_APOYO_DEL_BALDE, 0.0, 0.0),
		Vector3(0.0, 0.0, RADIO_APOYO_DEL_BALDE),
		Vector3(0.0, 0.0, -RADIO_APOYO_DEL_BALDE),
	]
	for desplazamiento: Vector3 in puntos:
		var origen := destino + desplazamiento
		var rayo := PhysicsRayQueryParameters3D.create(
			origen, origen + Vector3.DOWN * 0.22, _mascara_de_solidos(), excluidos
		)
		var suelo := espacio.intersect_ray(rayo)
		if suelo.is_empty() or (suelo["normal"] as Vector3).y < 0.7:
			return false
	return true


func _biseccionar_separacion(
	espacio: PhysicsDirectSpaceState3D,
	base: Basis,
	dir: Vector3,
	radio_libre: float,
	util: ObjetoAgarrable,
	formas: Array[CollisionShape3D],
	lado: float,
	excluidos: Array[RID]
) -> Vector3:
	var lo := 0.0
	var hi := radio_libre
	for _i in PASOS_BISECCION_SEPARACION:
		var medio := (lo + hi) * 0.5
		var destino := global_position + dir * medio
		if (
			_destino_de_separacion_valido(espacio, destino, excluidos)
			and _conjunto_libre_en(
				espacio,
				Transform3D(base, destino),
				util,
				formas,
				lado,
				Vector2.ZERO,
				true,
				excluidos
			)
		):
			hi = medio
		else:
			lo = medio
	return global_position + dir * hi


func _alinear_manija_al_contenido() -> void:
	if malla == null or not ("_reposo" in malla) or _util_guardado == null:
		return
	var reposo := float(malla.get("REPOSO"))
	var objetivo := -_lado_de_la_mopa * reposo
	if is_equal_approx(float(malla.get("_reposo")), objetivo):
		return
	malla.set("_reposo", objetivo)
	if not _esta_en_mano():
		malla.set("_desde", objetivo)
		malla.set("_hasta", objetivo)
		malla.set("_angulo", objetivo)
		malla.set("_tiempo", float(malla.get("DURACION")))
		if malla.has_method("_pintar"):
			malla.call("_pintar")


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


## Indica si el útil sigue dentro de la caja de alcance en espacio de cámara.
func esta_al_alcance(camara: Camera3D) -> bool:
	var d_near := distancia_minima_de_camara(camara, _base_vertical(camara))
	return _esta_en_alcance_de_camara(camara.to_local(global_position), camara.near, d_near)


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
	var p_reposo_seguro := _acotar_en_camara(p_reposo, d_near)
	var es_inicial := not _tiene_pose_en_mano
	var anterior := global_transform
	var p_actual := _pose_en_camara if es_inicial else camara.to_local(anterior.origin)
	var p_base := _acotar_en_camara(p_actual, d_near)
	var p_cand := (
		p_reposo_seguro
		if es_inicial or delta < 0.0
		else _acotar_en_camara(RetornoDeLaMano.acercar(p_base, p_reposo_seguro, delta), d_near)
	)
	if _pose_cabe(camara, cabe, vertical, p_cand, d_near):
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
	var p_prev_seguro := _acotar_en_camara(p_actual, d_near)
	if not es_inicial and delta >= 0.0:
		if _pose_cabe(camara, cabe, vertical, p_prev_seguro, d_near):
			var limite := _biseccionar_pose(camara, cabe, vertical, p_prev_seguro, p_cand, d_near)
			return [_deslizar_hacia_reposo(camara, cabe, vertical, limite, p_cand, d_near)]
		return _buscar_pose_libre_cercana(
			camara,
			cabe,
			vertical,
			p_prev_seguro,
			d_near,
			RADIO_DE_EVASION_CONTINUO,
			p_reposo_seguro
		)
	if not es_inicial and _esta_en_alcance_de_camara(p_actual, camara.near, d_near):
		var desde_prev := _buscar_pose_libre_cercana(
			camara, cabe, vertical, p_prev_seguro, d_near, INF, p_reposo_seguro
		)
		if not desde_prev.is_empty():
			return desde_prev
	return _buscar_pose_libre_cercana(
		camara, cabe, vertical, p_reposo_seguro, d_near, INF, p_reposo_seguro
	)


func _base_vertical(camara: Camera3D) -> Basis:
	var derecha := camara.global_basis.x
	derecha.y = 0.0
	if derecha.length_squared() < 0.000001:
		return global_basis.orthonormalized()
	derecha = derecha.normalized()
	return Basis(derecha, Vector3.UP, derecha.cross(Vector3.UP))


func distancia_minima_de_camara(camara: Camera3D, vertical: Basis) -> float:
	var max_z := _max_z_conjunto_en_camara(camara, vertical)
	if max_z == -INF:
		return camara.near + MARGEN_DELANTE_DE_CAMARA
	return camara.near + max_z + MARGEN_DELANTE_DE_CAMARA


func _max_z_conjunto_en_camara(camara: Camera3D, base_util: Basis) -> float:
	var max_z := -INF
	if malla != null and malla.mesh != null:
		max_z = _max_z_malla_en_camara(camara, base_util)
	if _util_guardado != null:
		var local_a_cam := camara.global_basis.inverse() * base_util
		var eje_z_local := Vector3(local_a_cam.x.z, local_a_cam.y.z, local_a_cam.z.z)
		var pose_mopa := _pose_de_la_mopa(_vaiven)
		for parte: MeshInstance3D in _mallas_conjunto:
			if parte == null or parte.mesh == null or parte == malla:
				continue
			var envolvente := _envolvente_guardada(parte)
			if not envolvente.is_empty():
				for punto: Vector3 in envolvente:
					max_z = maxf(max_z, eje_z_local.dot(pose_mopa * punto))
			else:
				var offset := pose_mopa * parte.transform
				var limites := parte.get_aabb()
				for indice in 8:
					var punto_local := offset * limites.get_endpoint(indice)
					max_z = maxf(max_z, eje_z_local.dot(punto_local))
	return max_z


func _envolvente_guardada(parte: MeshInstance3D) -> PackedVector3Array:
	if (
		parte.mesh == _malla_guardada_medida
		and parte.transform.is_equal_approx(_transform_malla_guardada)
		and not _puntos_envolvente_guardada.is_empty()
	):
		return _puntos_envolvente_guardada
	_malla_guardada_medida = parte.mesh
	_transform_malla_guardada = parte.transform
	_puntos_envolvente_guardada = _puntos_convexos_de(parte.mesh, parte.transform)
	return _puntos_envolvente_guardada


func _max_z_malla_en_camara(camara: Camera3D, base_util: Basis) -> float:
	if malla == null or malla.mesh == null:
		return 0.0
	_actualizar_envolvente_de_malla()
	var local_a_cam := camara.global_basis.inverse() * base_util
	var eje_z_local := Vector3(local_a_cam.x.z, local_a_cam.y.z, local_a_cam.z.z)
	if not _puntos_envolvente.is_empty():
		var max_z := -INF
		for punto: Vector3 in _puntos_envolvente:
			max_z = maxf(max_z, eje_z_local.dot(punto))
		return max_z
	var limites := malla.get_aabb()
	var max_z_aabb := -INF
	for indice in 8:
		var punto_local := malla.transform * limites.get_endpoint(indice)
		max_z_aabb = maxf(max_z_aabb, eje_z_local.dot(punto_local))
	return max_z_aabb


func _actualizar_envolvente_de_malla() -> void:
	if malla == null or malla.mesh == null:
		_malla_medida = null
		_angulo_malla_medida = NAN
		_puntos_fijos = PackedVector3Array()
		_vertices_manija = PackedVector3Array()
		_puntos_envolvente = PackedVector3Array()
		return
	var tiene_manija := "_angulo" in malla
	var angulo_actual: float = float(malla.get("_angulo")) if tiene_manija else 0.0
	var malla_igual := (
		malla.mesh == _malla_medida
		and malla.transform.is_equal_approx(_transform_malla_medida)
		and not _puntos_envolvente.is_empty()
	)
	if malla_igual and (not tiene_manija or is_equal_approx(angulo_actual, _angulo_malla_medida)):
		return
	if not malla_igual:
		_malla_medida = malla.mesh
		_transform_malla_medida = malla.transform
		_extraer_envolvente_base(tiene_manija)
	_angulo_malla_medida = angulo_actual
	_reconstruir_envolvente(tiene_manija, angulo_actual)


func _extraer_envolvente_base(tiene_manija: bool) -> void:
	_puntos_fijos = PackedVector3Array()
	_vertices_manija = PackedVector3Array()
	if not tiene_manija:
		_puntos_fijos = _puntos_convexos_de(malla.mesh, malla.transform)
		return
	var origen := malla.mesh
	if not _tiene_marcas_de_manija(origen):
		var copia := origen.duplicate(true) as Mesh
		var preparada := PartesDeManija.preparar(copia)
		if preparada != null:
			origen = preparada
	_extraer_fijos_y_manija(origen)


func _puntos_convexos_de(origen: Mesh, transform_parte: Transform3D) -> PackedVector3Array:
	var puntos := PackedVector3Array()
	var convexa := origen.create_convex_shape(true, false)
	if convexa != null and not convexa.points.is_empty():
		puntos.resize(convexa.points.size())
		for i in convexa.points.size():
			puntos[i] = transform_parte * convexa.points[i]
	return puntos


func _tiene_marcas_de_manija(origen: Mesh) -> bool:
	for superficie in origen.get_surface_count():
		var material := origen.surface_get_material(superficie)
		if material == null or material.resource_name not in PartesDeManija.MATERIALES:
			continue
		var arrays := origen.surface_get_arrays(superficie)
		if arrays[Mesh.ARRAY_TEX_UV2] == null:
			continue
		var uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		for marca: Vector2 in uv2:
			if marca.x >= 0.5:
				return true
	return false


func _extraer_fijos_y_manija(origen: Mesh) -> void:
	var fijos_tri := PackedVector3Array()
	var vistos_manija: Dictionary[Vector3, bool] = {}
	var manija := PackedVector3Array()
	for superficie in origen.get_surface_count():
		var arrays := origen.surface_get_arrays(superficie)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var material := origen.surface_get_material(superficie)
		var es_de_manija := (
			material != null
			and material.resource_name in PartesDeManija.MATERIALES
			and arrays[Mesh.ARRAY_TEX_UV2] != null
		)
		var uv2: PackedVector2Array = (
			arrays[Mesh.ARRAY_TEX_UV2] if es_de_manija else PackedVector2Array()
		)
		if es_de_manija:
			for i in vertices.size():
				if uv2[i].x >= 0.5 and not vistos_manija.has(vertices[i]):
					vistos_manija[vertices[i]] = true
					manija.append(vertices[i])
		var indices := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] != null:
			indices = arrays[Mesh.ARRAY_INDEX]
		var total := indices.size() if not indices.is_empty() else vertices.size()
		for k in range(0, total - 2, 3):
			var i0 := indices[k] if not indices.is_empty() else k
			var i1 := indices[k + 1] if not indices.is_empty() else k + 1
			var i2 := indices[k + 2] if not indices.is_empty() else k + 2
			if es_de_manija and (uv2[i0].x >= 0.5 or uv2[i1].x >= 0.5 or uv2[i2].x >= 0.5):
				continue
			fijos_tri.append(vertices[i0])
			fijos_tri.append(vertices[i1])
			fijos_tri.append(vertices[i2])
	_vertices_manija = manija
	if not fijos_tri.is_empty():
		var malla_fija := ArrayMesh.new()
		var datos_fijos := []
		datos_fijos.resize(Mesh.ARRAY_MAX)
		datos_fijos[Mesh.ARRAY_VERTEX] = fijos_tri
		malla_fija.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos_fijos)
		_puntos_fijos = _puntos_convexos_de(malla_fija, malla.transform)
	if _puntos_fijos.is_empty():
		_puntos_fijos = _puntos_convexos_de(origen, malla.transform)


func _reconstruir_envolvente(tiene_manija: bool, angulo: float) -> void:
	if not tiene_manija or _vertices_manija.is_empty():
		_puntos_envolvente = _puntos_fijos
		return
	var base := _puntos_fijos.size()
	var puntos := _puntos_fijos.duplicate()
	puntos.resize(base + _vertices_manija.size())
	for i in _vertices_manija.size():
		puntos[base + i] = malla.transform * _girar_vertice_de_manija(_vertices_manija[i], angulo)
	_puntos_envolvente = puntos


static func _girar_vertice_de_manija(vertice: Vector3, angulo: float) -> Vector3:
	var bisagra := Vector3(0.0, 0.134, 0.0)
	var seno := sin(angulo)
	var coseno := cos(angulo)
	var paso := sin(2.0 * angulo)
	var apertura := absf(seno) * 0.003 + 0.04 * paso * paso
	var altura := absf(seno) * 0.015
	var tx := clampf((absf(vertice.x) - 0.06) / 0.08, 0.0, 1.0)
	var ty := clampf((vertice.y - 0.1445) / 0.0105, 0.0, 1.0)
	var ta := clampf((vertice.y - 0.18) / 0.07, 0.0, 1.0)
	var wx := smoothstep(0.0, 1.0, tx)
	var wy := smoothstep(0.0, 1.0, ty)
	var wa := smoothstep(0.0, 1.0, ta)
	var p := Vector3(
		vertice.x + signf(vertice.x) * apertura * wx * wy, vertice.y + altura * wa, vertice.z
	)
	var rel := p - bisagra
	return Vector3(
		bisagra.x + rel.x,
		bisagra.y + coseno * rel.y - seno * rel.z,
		bisagra.z + seno * rel.y + coseno * rel.z
	)


func _pose_cabe(
	camara: Camera3D, cabe: Callable, vertical: Basis, pose_cam: Vector3, d_near: float
) -> bool:
	if not _esta_en_alcance_de_camara(pose_cam, camara.near, d_near):
		return false
	var candidato := Transform3D(vertical, camara.to_global(pose_cam))
	if not _cabe_en_transform(camara, candidato):
		return false
	global_transform = candidato
	_sincronizar_transform_del_util()
	return cabe.call(self)


func _biseccionar_pose(
	camara: Camera3D,
	cabe: Callable,
	vertical: Basis,
	libre: Vector3,
	bloqueado: Vector3,
	d_near: float
) -> Vector3:
	var lo := libre
	var hi := bloqueado
	for _i in PASOS_BISECCION:
		var medio := (lo + hi) * 0.5
		if _pose_cabe(camara, cabe, vertical, medio, d_near):
			lo = medio
		else:
			hi = medio
	return lo


func _deslizar_hacia_reposo(
	camara: Camera3D, cabe: Callable, vertical: Basis, base: Vector3, meta: Vector3, d_near: float
) -> Vector3:
	var actual := base
	for eje in 3:
		if is_equal_approx(actual[eje], meta[eje]):
			continue
		var intento := actual
		intento[eje] = meta[eje]
		if _pose_cabe(camara, cabe, vertical, intento, d_near):
			actual = intento
		else:
			actual = _biseccionar_pose(camara, cabe, vertical, actual, intento, d_near)
	return actual


func _buscar_pose_libre_cercana(
	camara: Camera3D,
	cabe: Callable,
	vertical: Basis,
	origen: Vector3,
	d_near: float,
	radio_maximo: float = INF,
	p_reposo_seguro: Vector3 = Vector3.INF
) -> Array[Vector3]:
	var z_min_preferido := (
		minf(origen.z, p_reposo_seguro.z) if p_reposo_seguro.is_finite() else -INF
	)
	var preferida := _buscar_pose_en_radios(
		camara, cabe, vertical, origen, d_near, radio_maximo, p_reposo_seguro, z_min_preferido
	)
	if not preferida.is_empty():
		return preferida
	if is_finite(z_min_preferido):
		return _buscar_pose_en_radios(
			camara, cabe, vertical, origen, d_near, radio_maximo, p_reposo_seguro, -INF
		)
	return []


func _buscar_pose_en_radios(
	camara: Camera3D,
	cabe: Callable,
	vertical: Basis,
	origen: Vector3,
	d_near: float,
	radio_maximo: float,
	p_reposo_seguro: Vector3,
	z_min_permitido: float
) -> Array[Vector3]:
	var exigir_limpia := is_finite(z_min_permitido) and p_reposo_seguro.is_finite()
	var mejor_costo := INF
	var mejor := Vector3.ZERO
	for radio: float in RADIOS_DE_EVASION:
		if radio > radio_maximo:
			break
		for cand: Vector3 in _candidatos_de_evasion(origen, p_reposo_seguro, d_near, radio):
			if (
				cand.z < z_min_permitido - TOLERANCIA_DE_ALCANCE
				or cand.is_equal_approx(origen)
				or cand.distance_to(origen) > radio_maximo
				or not _pose_cabe(camara, cabe, vertical, cand, d_near)
			):
				continue
			var borde := _biseccionar_pose(camara, cabe, vertical, cand, origen, d_near)
			if borde.z < z_min_permitido - TOLERANCIA_DE_ALCANCE:
				continue
			var costo := _costo_pose_de_evasion(borde, origen, p_reposo_seguro)
			if costo < mejor_costo:
				mejor_costo = costo
				mejor = borde
		if (
			mejor_costo < INF
			and (not exigir_limpia or _es_pose_de_evasion_limpia(mejor, origen, p_reposo_seguro))
		):
			return [mejor]
	if mejor_costo < INF:
		return [mejor]
	return []


static func _candidatos_de_evasion(
	origen: Vector3, p_reposo_seguro: Vector3, d_near: float, radio: float
) -> Array[Vector3]:
	var candidatos: Array[Vector3] = []
	if p_reposo_seguro.is_finite():
		var metas: Array[Vector3] = [
			p_reposo_seguro,
			Vector3(p_reposo_seguro.x, p_reposo_seguro.y, -d_near),
			Vector3(0.0, p_reposo_seguro.y, -d_near),
		]
		for meta: Vector3 in metas:
			candidatos.append(_acotar_en_camara(origen.move_toward(meta, radio), d_near))
	for dir: Vector3 in _direcciones():
		candidatos.append(_acotar_en_camara(origen + dir * radio, d_near))
	return candidatos


static func _costo_pose_de_evasion(
	borde: Vector3, origen: Vector3, p_reposo_seguro: Vector3
) -> float:
	var costo := borde.distance_squared_to(origen)
	if not p_reposo_seguro.is_finite():
		return costo
	if borde.z < origen.z:
		costo += (origen.z - borde.z) * 0.35
	if borde.z < p_reposo_seguro.z:
		costo += (p_reposo_seguro.z - borde.z) * 0.80
	if borde.x < p_reposo_seguro.x:
		var desv_izq := p_reposo_seguro.x - borde.x
		costo += desv_izq * desv_izq * 0.25
	if borde.x < 0.0:
		costo += (-borde.x) * 0.45
	if borde.y > p_reposo_seguro.y:
		costo += (borde.y - p_reposo_seguro.y) * 0.35
	var dx := borde.x - p_reposo_seguro.x
	var dy := borde.y - p_reposo_seguro.y
	costo += (dx * dx + dy * dy) * 0.08
	return costo


static func _es_pose_de_evasion_limpia(
	pose: Vector3, origen: Vector3, p_reposo_seguro: Vector3
) -> bool:
	return (
		pose.z >= origen.z - TOLERANCIA_DE_ALCANCE
		and pose.z >= p_reposo_seguro.z - TOLERANCIA_DE_ALCANCE
		and pose.x >= -TOLERANCIA_DE_ALCANCE
		and pose.y <= p_reposo_seguro.y + 0.05
	)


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


static func _profundidad_maxima_de_camara(d_near: float) -> float:
	return minf(LIMITE_PROFUNDIDAD_MAX, -d_near - MARGEN_DE_PROFUNDIDAD_CON_NEAR)


static func _acotar_en_camara(punto: Vector3, d_near: float) -> Vector3:
	return Vector3(
		clampf(punto.x, LIMITE_LATERAL_MIN, LIMITE_LATERAL_MAX),
		clampf(punto.y, LIMITE_ALTURA_MIN, LIMITE_ALTURA_MAX),
		clampf(punto.z, _profundidad_maxima_de_camara(d_near), -d_near)
	)


static func _esta_en_alcance_de_camara(
	pose_cam: Vector3, cerca: float, d_near: float = 0.0
) -> bool:
	var profundidad_max := _profundidad_maxima_de_camara(maxf(cerca, d_near))
	return (
		pose_cam.x >= LIMITE_LATERAL_MIN - TOLERANCIA_DE_ALCANCE
		and pose_cam.x <= LIMITE_LATERAL_MAX + TOLERANCIA_DE_ALCANCE
		and pose_cam.y >= LIMITE_ALTURA_MIN - TOLERANCIA_DE_ALCANCE
		and pose_cam.y <= LIMITE_ALTURA_MAX + TOLERANCIA_DE_ALCANCE
		and pose_cam.z >= profundidad_max - TOLERANCIA_DE_ALCANCE
		and pose_cam.z <= -cerca + TOLERANCIA_DE_ALCANCE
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
	var max_z := _max_z_conjunto_en_camara(camara, base_global.basis)
	var origen_z := camara.to_local(base_global.origin).z
	if max_z == -INF:
		return origen_z < -camara.near
	return origen_z + max_z < -camara.near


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
	_formas_propias.clear()
	for forma: CollisionShape3D in find_children("*", "CollisionShape3D", false, false):
		if not forma.disabled and forma.shape != null:
			_formas_propias.append(forma)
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
	if not freeze and estado.step > 0.0:
		var espacio := estado.get_space_state()
		var vel_h := Vector3(estado.linear_velocity.x, 0.0, estado.linear_velocity.z)
		if vel_h.length_squared() > 1e-6:
			var paso := vel_h * estado.step
			var acotado := _acotar_paso_del_contenido(estado.transform, paso, _vaiven, espacio)
			if not acotado.is_equal_approx(paso):
				estado.linear_velocity.x = acotado.x / estado.step
				estado.linear_velocity.z = acotado.z / estado.step
		if absf(estado.angular_velocity.y) > 0.001:
			var siguiente := Transform3D(
				estado.transform.basis.rotated(Vector3.UP, estado.angular_velocity.y * estado.step),
				estado.transform.origin
			)
			if not _poses_libres_en(siguiente, _vaiven, espacio):
				estado.angular_velocity.y = 0.0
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
	if not _esta_en_mano() and not _vaiven.is_equal_approx(_vaiven_previo):
		_acotar_vaiven_contra_solidos()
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
