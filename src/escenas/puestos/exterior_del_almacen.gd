@tool
extends Node3D

const FOTO := preload("res://assets/environments/estacion_panoramica_gemini.jpg")
const FONDO := preload("res://assets/environments/estacion_fondo_sin_objetos.png")
const MARQUESINA_SIN_LAMPARA := preload("res://assets/environments/canopy_without_lamp.png")
const PROYECCION := preload("res://src/escenas/puestos/exterior_fotografico.gdshader")
const PAVIMENTO := preload("res://src/escenas/puestos/pavimento_del_exterior.gdshader")
const VEREDA := preload("res://src/escenas/puestos/vereda_del_exterior.gdshader")
const FONDO_RUTA := -56.0
const FIN_PLAYA := -10.5
const BORDE_SUR := 78.0
const BORDE_NORTE := -66.0
const ALTURA_DEL_UMBRAL := 0.10223747
const ALTURA_DEL_SUELO := ALTURA_DEL_UMBRAL - 0.12
const ORIGEN := Vector3(-1.4, 1.8, -1.3)
# El jugador está en el local: la isla cercana queda a unos cinco metros del ventanal.
const FOCAL := Vector2(0.20769, 0.42)
const HORIZONTE := 0.49
const BORDE_SUPERIOR_DEL_CIELO := -1.0
const ESTACION: Array[Vector2] = [
	Vector2(0.360, 0.393),
	Vector2(0.552, 0.260),
	Vector2(0.655, 0.369),
	Vector2(0.655, 0.384),
	Vector2(0.5844, 0.3945),
	Vector2(0.5844, 0.5538),
	Vector2(0.5948, 0.5542),
	Vector2(0.5968, 0.5590),
	Vector2(0.5964, 0.5973),
	Vector2(0.6103, 0.5950),
	Vector2(0.6103, 0.6064),
	Vector2(0.5836, 0.6162),
	Vector2(0.5136, 0.5990),
	Vector2(0.5136, 0.5896),
	Vector2(0.523, 0.588),
	Vector2(0.526, 0.554),
	Vector2(0.544, 0.554),
	Vector2(0.544, 0.581),
	Vector2(0.543, 0.478),
	Vector2(0.548, 0.464),
	Vector2(0.5630, 0.463),
	Vector2(0.5630, 0.399),
	Vector2(0.505, 0.414),
	Vector2(0.438, 0.418),
	Vector2(0.438, 0.483),
	Vector2(0.449, 0.485),
	Vector2(0.451, 0.537),
	Vector2(0.464, 0.536),
	Vector2(0.467, 0.552),
	Vector2(0.467, 0.565),
	Vector2(0.4741, 0.5630),
	Vector2(0.4741, 0.5699),
	Vector2(0.4311, 0.5747),
	Vector2(0.4045, 0.5697),
	Vector2(0.4045, 0.5617),
	Vector2(0.4105, 0.5617),
	Vector2(0.424, 0.560),
	Vector2(0.4240, 0.486),
	Vector2(0.4240, 0.419),
	Vector2(0.360, 0.409),
]


func _ready() -> void:
	if get_child_count() > 0:
		return
	var suelo := _material(PAVIMENTO, FONDO)
	# Las sombras se centran entre los apoyos reales, no sobre el plano vertical de la foto.
	suelo.set_shader_parameter(
		"surtidor_cercano", (_pie(Vector2(0.5136, 0.5990)) + _pie(Vector2(0.6103, 0.6064))) * 0.5
	)
	suelo.set_shader_parameter(
		"surtidor_lejano", (_pie(Vector2(0.4045, 0.5697)) + _pie(Vector2(0.4741, 0.5699))) * 0.5
	)
	var apoyo_auto := Vector3(-12.02, ALTURA_DEL_SUELO, 8.56)
	suelo.set_shader_parameter("auto_estacionado", apoyo_auto)
	suelo.set_shader_parameter("escala_auto", 1.0)
	for limites: Rect2 in [
		Rect2(-18, -24, 13.30, 39),
		Rect2(-4.70, -8.25, 2.22, 23.25),
		Rect2(-4.70, -24, 2.22, 8.40),
		Rect2(14.5, -24, 7.5, 39),
		Rect2(-2.48, 6.28, 16.98, 8.72),
		Rect2(-2.48, -24, 16.98, 7.5),
	]:
		var esquina := Vector3(limites.position.x, ALTURA_DEL_SUELO, limites.position.y)
		var pavimento := _malla(
			"Pavimento",
			PackedVector3Array(
				[
					esquina,
					esquina + Vector3(limites.size.x, 0, 0),
					esquina + Vector3(limites.size.x, 0, limites.size.y),
					esquina + Vector3(0, 0, limites.size.y),
				]
			),
			PackedInt32Array([0, 2, 1, 0, 3, 2]),
			suelo
		)
		pavimento.create_trimesh_collision()
		var cuerpo := pavimento.get_child(0) as StaticBody3D
		var forma := cuerpo.get_child(0) as CollisionShape3D
		# El dibujo usa ambas caras: el soporte conserva sus triángulos y recibe desde arriba.
		(forma.shape as ConcavePolygonShape3D).backface_collision = true
	var fondo := _material(PROYECCION, FONDO)
	# Prolongación visual tras la playa, fuera del espacio transitable.
	for limites: Rect2 in [
		Rect2(FONDO_RUTA, BORDE_NORTE, -18.0 - FONDO_RUTA, BORDE_SUR - BORDE_NORTE),
		Rect2(-18, 15, 18 + FIN_PLAYA, BORDE_SUR - 15),
		Rect2(-18, BORDE_NORTE, 18 + FIN_PLAYA, -24 - BORDE_NORTE),
	]:
		var inicio := Vector3(limites.position.x, ALTURA_DEL_SUELO, limites.position.y)
		var ancho := Vector3.RIGHT * limites.size.x
		var largo := Vector3.BACK * limites.size.y
		_malla(
			"Ruta",
			PackedVector3Array([inicio, inicio + ancho, inicio + ancho + largo, inicio + largo]),
			PackedInt32Array([0, 2, 1, 0, 3, 2]),
			suelo
		)
	var foto := _material(PROYECCION)
	_tarjeta(
		"Estacion",
		PackedVector2Array(ESTACION),
		Vector2(0.449, 0.574),
		Vector2(0.567, 0.612),
		foto,
		PackedVector2Array(
			[
				Vector2(0.6103, 0.6064),
				Vector2(0.5836, 0.6162),
				Vector2(0.5136, 0.5990),
				Vector2(0.4741, 0.5699),
				Vector2(0.4311, 0.5747),
				Vector2(0.4045, 0.5697),
			]
		),
		PackedVector2Array(
			[
				Vector2(0.6103, 0.5950),
				Vector2(0.5136, 0.5896),
				Vector2(0.4741, 0.5630),
				Vector2(0.4045, 0.5617),
				Vector2(0.4105, 0.5617),
			]
		)
	)
	var material_auto := _material(PROYECCION)
	material_auto.set_shader_parameter("usar_uv_malla", true)
	var auto := _auto_con_relieve(
		PackedVector2Array(
			[
				Vector2(0.30504, 0.53481),
				Vector2(0.31029, 0.52987),
				Vector2(0.31724, 0.52951),
				Vector2(0.32176, 0.51452),
				Vector2(0.33261, 0.51398),
				Vector2(0.33939, 0.51379),
				Vector2(0.35095, 0.51562),
				Vector2(0.35258, 0.52037),
				Vector2(0.35556, 0.52878),
				Vector2(0.35782, 0.52987),
				Vector2(0.36017, 0.53262),
				Vector2(0.36089, 0.53517),
				Vector2(0.36098, 0.54720),
				Vector2(0.35909, 0.54820),
				Vector2(0.35540, 0.54940),
				Vector2(0.35480, 0.55350),
				Vector2(0.35380, 0.55580),
				Vector2(0.35240, 0.55720),
				Vector2(0.35120, 0.55760),
				Vector2(0.35000, 0.55740),
				Vector2(0.34880, 0.55560),
				Vector2(0.34790, 0.55250),
				Vector2(0.34740, 0.54980),
				Vector2(0.34100, 0.54980),
				Vector2(0.33140, 0.54980),
				Vector2(0.32980, 0.55320),
				Vector2(0.32860, 0.55600),
				Vector2(0.32720, 0.55760),
				Vector2(0.32580, 0.55820),
				Vector2(0.32450, 0.55820),
				Vector2(0.32300, 0.55620),
				Vector2(0.32200, 0.55340),
				Vector2(0.32140, 0.55020),
				Vector2(0.31350, 0.55040),
				Vector2(0.30730, 0.55060),
				Vector2(0.30685, 0.54724),
				Vector2(0.30550, 0.54541),
			]
		),
		PackedVector2Array(
			[
				Vector2(0.35120, 0.55760),
				Vector2(0.35000, 0.55740),
				Vector2(0.32580, 0.55820),
				Vector2(0.32450, 0.55820),
			]
		),
		material_auto
	)
	# El relieve se construye en metros reales (4,35 x 1,72 x 1,48 m) apoyado directo en el asfalto.
	auto.scale = Vector3.ONE
	auto.position = Vector3.ZERO
	_tarjeta(
		"Poste",
		PackedVector2Array(
			[
				Vector2(0.151, 0.172),
				Vector2(0.164, 0.172),
				Vector2(0.166, 0.193),
				Vector2(0.206, 0.190),
				Vector2(0.207, 0.209),
				Vector2(0.165, 0.214),
				Vector2(0.165, 0.640),
				Vector2(0.149, 0.640),
			]
		),
		Vector2(0.15, 0.64),
		Vector2(0.20, 0.64),
		foto
	)

	_vereda()
	_borde_verde()
	_estacionamiento()
	_periferia(fondo)


func _material(shader: Shader, imagen: Texture2D = FOTO) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("fotografia", imagen)
	material.set_shader_parameter("origen", ORIGEN)
	material.set_shader_parameter("focal", FOCAL)
	material.set_shader_parameter("horizonte", HORIZONTE)
	if shader == PROYECCION:
		material.set_shader_parameter("fundir_apoyo", imagen == FOTO)
		material.set_shader_parameter("altura_del_suelo", ALTURA_DEL_SUELO)
		material.set_shader_parameter("fundir_cielo", imagen == FONDO)
		material.set_shader_parameter("fundir_suelo", imagen == FONDO)
		material.set_shader_parameter("fondo_continuo", imagen == FONDO)
		if imagen == FOTO:
			material.set_shader_parameter("quitar_lampara", true)
			material.set_shader_parameter("marquesina_sin_lampara", MARQUESINA_SIN_LAMPARA)
	return material


func _rayo(uv: Vector2) -> Vector3:
	return Vector3(-1, (HORIZONTE - uv.y) / FOCAL.y, -(uv.x - 0.5) / FOCAL.x)


func _pie(uv: Vector2) -> Vector3:
	var rayo := _rayo(uv)
	return ORIGEN + rayo * ((ALTURA_DEL_SUELO - ORIGEN.y) / rayo.y)


func _tarjeta(
	nombre: String,
	contorno: PackedVector2Array,
	pie_a: Vector2,
	pie_b: Vector2,
	material: ShaderMaterial,
	apoyos: PackedVector2Array = PackedVector2Array(),
	bordes_elevados: PackedVector2Array = PackedVector2Array()
) -> MeshInstance3D:
	# Los pies definen el plano. Cambiar el jugador no cambia la cámara de la fotografía.
	var a := _pie(pie_a)
	var b := _pie(pie_b)
	var normal := (b - a).cross(Vector3.UP).normalized()
	var puntos := PackedVector3Array()
	for uv: Vector2 in contorno:
		var rayo := _rayo(uv)
		var punto := ORIGEN + rayo * ((a - ORIGEN).dot(normal) / rayo.dot(normal))
		var altura := maxf(punto.y, ALTURA_DEL_SUELO)
		if apoyos.has(uv):
			altura = ALTURA_DEL_SUELO
		elif bordes_elevados.has(uv):
			altura = ALTURA_DEL_SUELO + 0.17
		if altura != punto.y:
			# Desplazar sobre el rayo conserva la silueta; cambiar sólo Y aplastaba el recorte.
			punto = ORIGEN + rayo * ((altura - ORIGEN.y) / rayo.y)
		puntos.append(punto)
	var indices := Geometry2D.triangulate_polygon(contorno)
	if not apoyos.is_empty():
		_levantar_frentes(puntos, indices)
	return _malla(nombre, puntos, indices, material)


## Una esquina con tres apoyos consecutivos puede quedar triangulada sobre el asfalto.
## Cambiar la diagonal hacia el vértice superior conserva la silueta y los tres apoyos.
func _levantar_frentes(puntos: PackedVector3Array, indices: PackedInt32Array) -> void:
	for i: int in range(0, indices.size(), 3):
		var a := indices[i]
		var b := indices[i + 1]
		var c := indices[i + 2]
		if maxf(puntos[a].y, maxf(puntos[b].y, puntos[c].y)) > ALTURA_DEL_SUELO + 0.0001:
			continue
		for j: int in range(0, indices.size(), 3):
			var vecino := indices.slice(j, j + 3)
			if i == j or a not in vecino or c not in vecino:
				continue
			var alto := vecino[(vecino.find(a) + 2) % 3]
			indices[i + 2] = alto
			indices[j + vecino.find(a)] = b
			break


## Construye el auto estacionado como una cáscara 2.5D limpia (4,35 x 1,72 x 1,60 m)
## texturada directamente con la foto original, logrando paralaje limpio sin deformar la chapa.
func _auto_con_relieve(
	contorno: PackedVector2Array, apoyos: PackedVector2Array, material: ShaderMaterial
) -> MeshInstance3D:
	var uvs := PackedVector2Array(contorno)
	# Vértices interiores sobre las aristas reales: esquina frontal, cintura, techo y bajos.
	var interiores := PackedVector2Array(
		[
			Vector2(0.3190, 0.5495),
			Vector2(0.3190, 0.5410),
			Vector2(0.3190, 0.5335),
			Vector2(0.3120, 0.5420),
			Vector2(0.3120, 0.5345),
			Vector2(0.3235, 0.5220),
			Vector2(0.3280, 0.5290),
			Vector2(0.3360, 0.5290),
			Vector2(0.3460, 0.5290),
			Vector2(0.3545, 0.5290),
			Vector2(0.3340, 0.5150),
			Vector2(0.3400, 0.5150),
			Vector2(0.3485, 0.5160),
			Vector2(0.3255, 0.5410),
			Vector2(0.3345, 0.5410),
			Vector2(0.3435, 0.5410),
			Vector2(0.3520, 0.5410),
		]
	)
	for p: Vector2 in interiores:
		uvs.append(p)
	var todos := Geometry2D.triangulate_delaunay(uvs)
	var indices := PackedInt32Array()
	for i: int in range(0, todos.size(), 3):
		var ia := todos[i]
		var ib := todos[i + 1]
		var ic := todos[i + 2]
		var centroide := (uvs[ia] + uvs[ib] + uvs[ic]) / 3.0
		if not Geometry2D.is_point_in_polygon(centroide, contorno):
			continue
		indices.append(ia)
		indices.append(ib)
		indices.append(ic)

	# Sistema local en metros reales: esquina delantera izquierda en 3/4 frente (-70°).
	var angulo := deg_to_rad(-70.0)
	var normal_lado := Vector3(cos(angulo), 0.0, sin(angulo))
	var normal_frente := Vector3(-sin(angulo), 0.0, cos(angulo))
	var dir_largo := -normal_frente
	var dir_ancho := -normal_lado
	var esquina := Vector3(-9.75, ALTURA_DEL_SUELO + 0.006, 8.45)
	var largo_total := 4.35
	var ancho_total := 1.72
	var alto_total := 1.60

	var puntos := PackedVector3Array()
	for uv: Vector2 in uvs:
		var y := (
			0.0
			if apoyos.has(uv)
			else clampf((0.5582 - uv.y) / (0.5582 - 0.5140), 0.0, 1.0) * alto_total
		)
		var u_arista := 0.3190
		var s_l_arista := 0.0
		var s_f_arista := 0.0
		if uv.y < 0.5335:
			if uv.y >= 0.5290:
				var t_capot := clampf((0.5335 - uv.y) / (0.5335 - 0.5290), 0.0, 1.0)
				u_arista = lerpf(0.3190, 0.3280, t_capot)
				s_l_arista = 0.98 * t_capot
			else:
				var t_vidrio := clampf((0.5290 - uv.y) / (0.5290 - 0.5140), 0.0, 1.0)
				u_arista = lerpf(0.3280, 0.3340, t_vidrio)
				s_l_arista = 0.98 + 0.62 * t_vidrio
				s_f_arista = 0.22 * t_vidrio
		var s_l := s_l_arista
		var s_f := s_f_arista
		if uv.x < u_arista:
			var t_f := clampf((u_arista - uv.x) / 0.0138, 0.0, 1.08)
			s_f = s_f_arista + t_f * (ancho_total - 2.0 * s_f_arista)
		else:
			var t_l := clampf((uv.x - u_arista) / maxf(0.3610 - u_arista, 0.001), 0.0, 1.0)
			s_l = s_l_arista + t_l * (largo_total - s_l_arista)
		puntos.append(esquina + dir_largo * s_l + dir_ancho * s_f + Vector3.UP * y)
	return _malla("Auto", puntos, indices, material, uvs)


func _malla(
	nombre: String,
	puntos: PackedVector3Array,
	indices: PackedInt32Array,
	material: ShaderMaterial,
	uvs: PackedVector2Array = PackedVector2Array()
) -> MeshInstance3D:
	var datos: Array = []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = puntos
	datos[Mesh.ARRAY_INDEX] = indices
	if not uvs.is_empty():
		datos[Mesh.ARRAY_TEX_UV] = uvs
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	var instancia := MeshInstance3D.new()
	instancia.name = nombre
	instancia.mesh = malla
	instancia.material_override = material
	instancia.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	instancia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instancia, true)
	return instancia


func _periferia(material: ShaderMaterial) -> void:
	# Todas las paredes comparten la proyección mundial; sus encuentros no cortan el fondo.
	var izquierda := Vector3(FIN_PLAYA, ALTURA_DEL_SUELO, 14.0)
	var derecha := Vector3(FIN_PLAYA, ALTURA_DEL_SUELO, -24.0)
	# Los encuentros superiores quedan por encima de las nubes, en el cielo ya uniforme.
	var altura := (
		ALTURA_DEL_SUELO
		+ (ORIGEN.y - ALTURA_DEL_SUELO) * (0.54 - BORDE_SUPERIOR_DEL_CIELO) / (0.54 - HORIZONTE)
	)
	var fondo_izq := Vector3(FONDO_RUTA, ALTURA_DEL_SUELO, BORDE_SUR)
	var fondo_der := Vector3(FONDO_RUTA, ALTURA_DEL_SUELO, BORDE_NORTE)
	var alto := Vector3.UP * (altura - ALTURA_DEL_SUELO)
	var caras := PackedInt32Array([0, 1, 2, 0, 2, 3])
	_malla(
		"Fondo",
		PackedVector3Array([fondo_izq, fondo_der, fondo_der + alto, fondo_izq + alto]),
		caras,
		material
	)
	var planos: Array[PackedVector3Array] = [
		PackedVector3Array([izquierda, fondo_izq, fondo_izq + alto, izquierda + alto]),
		PackedVector3Array([derecha, fondo_der, fondo_der + alto, derecha + alto]),
		PackedVector3Array([izquierda + alto, derecha + alto, fondo_der + alto, fondo_izq + alto]),
		PackedVector3Array(
			[
				izquierda,
				Vector3(22, ALTURA_DEL_SUELO, izquierda.z),
				Vector3(22, altura, izquierda.z),
				Vector3(izquierda.x, altura, izquierda.z),
			]
		),
		PackedVector3Array(
			[
				Vector3(22, ALTURA_DEL_SUELO, derecha.z),
				derecha,
				Vector3(derecha.x, altura, derecha.z),
				Vector3(22, altura, derecha.z),
			]
		),
		PackedVector3Array(
			[
				Vector3(22, ALTURA_DEL_SUELO, izquierda.z),
				Vector3(22, ALTURA_DEL_SUELO, derecha.z),
				Vector3(22, altura, derecha.z),
				Vector3(22, altura, izquierda.z),
			]
		),
		# Cerrar arriba con la misma proyección evita ver el límite al mirar por el ventanal.
		PackedVector3Array(
			[
				Vector3(izquierda.x, altura, izquierda.z),
				Vector3(22, altura, izquierda.z),
				Vector3(22, altura, derecha.z),
				Vector3(derecha.x, altura, derecha.z),
			]
		),
	]
	for puntos: PackedVector3Array in planos:
		_malla("Periferia", puntos, PackedInt32Array([0, 1, 2, 0, 2, 3]), material)


func _vereda() -> void:
	var material := _material(VEREDA)
	material.set_shader_parameter("altura_superior", ALTURA_DEL_UMBRAL)
	for limites: Rect2 in [
		Rect2(-3.40, -8.25, 0.92, 15.45),
		Rect2(-5.62, -16.50, 0.92, 8.25),
		Rect2(-5.62, -8.25, 2.22, 0.92),
		Rect2(-2.48, 6.28, 16.98, 0.92),
		Rect2(14.5, -17.40, 0.90, 24.60),
		Rect2(-2.48, -17.40, 16.98, 0.90),
	]:
		_bloque("Vereda", limites, ALTURA_DEL_UMBRAL, material)


func _borde_verde() -> void:
	var material := _material(VEREDA)
	material.set_shader_parameter("es_vegetacion", true)
	material.set_shader_parameter("altura_superior", ALTURA_DEL_SUELO + 0.06)
	for limites: Rect2 in [
		Rect2(FIN_PLAYA, 13, 22 - FIN_PLAYA, 1),
		Rect2(FIN_PLAYA, -24, 22 - FIN_PLAYA, 1),
		Rect2(21, -23, 1, 36),
	]:
		_bloque("BordeVerde", limites, ALTURA_DEL_SUELO + 0.06, material)


func _bloque(nombre: String, limites: Rect2, altura: float, material: ShaderMaterial) -> void:
	var esquina := Vector3(limites.position.x, altura, limites.position.y)
	var puntos := PackedVector3Array(
		[
			esquina,
			esquina + Vector3(limites.size.x, 0, 0),
			esquina + Vector3(limites.size.x, 0, limites.size.y),
			esquina + Vector3(0, 0, limites.size.y),
		]
	)
	for i: int in 4:
		puntos.append(Vector3(puntos[i].x, ALTURA_DEL_SUELO, puntos[i].z))
	# La cara vertical del cordón hace visible el desnivel; la vereda sigue al nivel del local.
	_malla(
		nombre,
		puntos,
		PackedInt32Array(
			[
				0,
				2,
				1,
				0,
				3,
				2,
				0,
				1,
				5,
				0,
				5,
				4,
				1,
				2,
				6,
				1,
				6,
				5,
				2,
				3,
				7,
				2,
				7,
				6,
				3,
				0,
				4,
				3,
				4,
				7,
			]
		),
		material
	)


func _estacionamiento() -> void:
	var material := _material(VEREDA)
	material.set_shader_parameter("es_pintura", true)
	for inicio: float in [-0.5, 10.0]:
		for limites: Rect2 in [
			Rect2(inicio, 8.3, 0.06, 3.8),
			Rect2(inicio + 2.8, 8.3, 0.06, 3.8),
			Rect2(inicio, 8.3, 2.86, 0.06),
		]:
			_bloque("MarcaDeEstacionamiento", limites, ALTURA_DEL_SUELO + 0.002, material)
