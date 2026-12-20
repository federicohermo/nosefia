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

## Radios crecientes para salir de un obstáculo por el camino más corto en espacio de cámara.
const RADIOS_DE_EVASION: Array[float] = [0.04, 0.08, 0.14, 0.22, 0.32, 0.44, 0.58, 0.74, 0.92]
const RADIO_DE_EVASION_CONTINUO := 0.22
const PASOS_BISECCION := 5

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


## El jugador lo empuja al caminar contra él. El balde pesa lo que una caja.
func empujar(desplazamiento: Vector3) -> void:
	_correrse(
		desplazamiento,
		(
			ReglasDeLosObjetos.ARRASTRE_DE_LA_CAJA
			if datos.se_apoya_derecho
			else ReglasDeLosObjetos.ARRASTRE_DE_LO_SUELTO
		)
	)


## Recupera la pose de transporte antes de comprobar si el paso vuelve a estar libre.
func restaurar_pose_en_mano() -> void:
	if not _resguardado and not _tiene_pose_en_mano:
		return
	_resguardado = false
	_tiene_pose_en_mano = false
	_pose_en_camara = Vector3.ZERO
	transform = Transform3D(orientacion_en_mano, Vector3.ZERO)
	_mantener_vertical()


## Indica si el útil sigue dentro de la caja de alcance en espacio de cámara.
func esta_al_alcance(camara: Camera3D) -> bool:
	return _esta_en_alcance_de_camara(camara.to_local(global_position), camara.near)


## Acomoda de manera continua el útil vertical delante de la cámara sin atravesar sólidos.
## Con `delta < 0.0` resuelve sin inercia; con `delta >= 0.0` vuelve suavizado hacia el reposo.
func resguardar_en_mano(camara: Camera3D, cabe: Callable, delta: float = -1.0) -> bool:
	if _bajada != null and _bajada.is_running():
		return false
	var ancla := get_parent() as Node3D
	if ancla == null:
		return false
	var vertical := _base_vertical(camara)
	var d_near := _distancia_minima_de_camara(camara, vertical)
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
		if _pose_cabe(camara, cabe, vertical, p_prev_seguro):
			var limite := _biseccionar_pose(camara, cabe, vertical, p_prev_seguro, p_cand)
			return [_deslizar_hacia_reposo(camara, cabe, vertical, limite, p_cand)]
		return _buscar_pose_libre_cercana(
			camara,
			cabe,
			vertical,
			p_prev_seguro,
			d_near,
			RADIO_DE_EVASION_CONTINUO,
			p_reposo_seguro
		)
	if not es_inicial and _esta_en_alcance_de_camara(p_actual, camara.near):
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


func _distancia_minima_de_camara(camara: Camera3D, vertical: Basis) -> float:
	if malla == null or malla.mesh == null:
		return camara.near + MARGEN_DELANTE_DE_CAMARA
	return camara.near + _max_z_malla_en_camara(camara, vertical) + MARGEN_DELANTE_DE_CAMARA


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
		_puntos_fijos = _puntos_convexos_de(malla.mesh)
		return
	var origen := malla.mesh
	if not _tiene_marcas_de_manija(origen):
		var copia := origen.duplicate(true) as Mesh
		var preparada := PartesDeManija.preparar(copia)
		if preparada != null:
			origen = preparada
	_extraer_fijos_y_manija(origen)


func _puntos_convexos_de(origen: Mesh) -> PackedVector3Array:
	var puntos := PackedVector3Array()
	var convexa := origen.create_convex_shape(true, false)
	if convexa != null and not convexa.points.is_empty():
		puntos.resize(convexa.points.size())
		for i in convexa.points.size():
			puntos[i] = malla.transform * convexa.points[i]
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
		_puntos_fijos = _puntos_convexos_de(malla_fija)
	if _puntos_fijos.is_empty():
		_puntos_fijos = _puntos_convexos_de(origen)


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


func _pose_cabe(camara: Camera3D, cabe: Callable, vertical: Basis, pose_cam: Vector3) -> bool:
	if not _esta_en_alcance_de_camara(pose_cam, camara.near):
		return false
	global_transform = Transform3D(vertical, camara.to_global(pose_cam))
	return cabe_delante_de_la_camara(camara) and cabe.call(self)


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
				or not _pose_cabe(camara, cabe, vertical, cand)
			):
				continue
			var borde := _biseccionar_pose(camara, cabe, vertical, cand, origen)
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
	if es_inicial:
		reset_physics_interpolation()


static func _acotar_en_camara(punto: Vector3, d_near: float) -> Vector3:
	return Vector3(
		clampf(punto.x, LIMITE_LATERAL_MIN, LIMITE_LATERAL_MAX),
		clampf(punto.y, LIMITE_ALTURA_MIN, LIMITE_ALTURA_MAX),
		clampf(punto.z, LIMITE_PROFUNDIDAD_MAX, -d_near)
	)


static func _esta_en_alcance_de_camara(pose_cam: Vector3, cerca: float) -> bool:
	return (
		pose_cam.x >= LIMITE_LATERAL_MIN - TOLERANCIA_DE_ALCANCE
		and pose_cam.x <= LIMITE_LATERAL_MAX + TOLERANCIA_DE_ALCANCE
		and pose_cam.y >= LIMITE_ALTURA_MIN - TOLERANCIA_DE_ALCANCE
		and pose_cam.y <= LIMITE_ALTURA_MAX + TOLERANCIA_DE_ALCANCE
		and pose_cam.z >= LIMITE_PROFUNDIDAD_MAX - TOLERANCIA_DE_ALCANCE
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


## El origen solo no basta: el borde del balde o el extremo del mango pueden cruzar el ojo.
func cabe_delante_de_la_camara(camara: Camera3D) -> bool:
	if malla == null or malla.mesh == null:
		return camara.to_local(global_position).z < -camara.near
	var origen_z := camara.to_local(global_position).z
	return origen_z + _max_z_malla_en_camara(camara, global_basis) < -camara.near


func _ready() -> void:
	super()
	if datos.se_apoya_derecho:
		# Suelto no se vuelca: tumbado, el agua no se ve y la mopa no se moja en él.
		axis_lock_angular_x = true
		axis_lock_angular_z = true
	if datos.id == ReglasDeLaLimpieza.ID_DEL_BALDE:
		sonoridad_vigente = EntradaSonora.sonoridad_del_balde(false)
	malla.mesh = malla_del_modelo(nodo_del_modelo)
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
	set_process(_se_lleva_vertical())
	if _se_lleva_vertical():
		set_notify_transform(true)


func _mallas_de_contacto() -> Array[MeshInstance3D]:
	return [malla]


## El balde y los bidones acompañan la mira sin inclinarse con ella.
func _se_lleva_vertical() -> bool:
	return datos.se_apoya_derecho or ReglasDeLaLimpieza.JABONES.has(datos.id)


func _process(_delta: float) -> void:
	_mantener_vertical()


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
	if que == NOTIFICATION_UNPARENTED:
		_resguardado = false
		_tiene_pose_en_mano = false
		_pose_en_camara = Vector3.ZERO
	if que == NOTIFICATION_PARENTED:
		_actualizar_tamano.call_deferred()
	if que == NOTIFICATION_TRANSFORM_CHANGED:
		_mantener_vertical()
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
