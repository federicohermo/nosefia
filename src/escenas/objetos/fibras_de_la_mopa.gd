## Las raíces quedan fijas; las puntas siguen un resorte amortiguado en espacio local.
## Es una aproximación visual por grupos de fibras, sin modificar las reglas de limpieza.
extends MeshInstance3D

const PINTURA := preload("res://src/escenas/puestos/producto_de_la_gondola.gdshader")
const CONTORNO_DEL_UTIL := preload("res://src/escenas/objetos/contorno_del_util.gdshader")
const CONTORNO := preload("res://src/sistemas/marco/contorno.gdshader")
const Raices := preload("res://src/escenas/objetos/raices_de_fibras.gd")
const PASO := 1.0 / 120.0
const PIVOTE_DE_ARTICULACION := Vector3(0.0, -0.752, 0.0)

@export var observador: PhysicsBody3D

var _pinturas: Array[ShaderMaterial] = []
var _desvio := Vector2.ZERO
var _rapidez := Vector2.ZERO
var _aceleracion := Vector2.ZERO
var _posicion_previa := Vector3.ZERO
var _velocidad_previa := Vector3.ZERO
var _padre_previo: Node
var _muestreada := false
var _caida := Vector3.ZERO
var _inmersion := 0.0
var _balde: Node3D
var _apoyo_ignorado: PhysicsBody3D
var _rigidas: Array[ShaderMaterial] = []
var _articulacion := Basis.IDENTITY
var _contornos_fibra: Array[ShaderMaterial] = []
var _contornos_rigidos: Array[ShaderMaterial] = []
var _todos_articulados: Array[ShaderMaterial] = []
var _todos_fibra: Array[ShaderMaterial] = []
var _segundos_pases: Dictionary[Material, ShaderMaterial] = {}
var _articulacion_aplicada := Basis.IDENTITY
var _articulacion_sincronizada := false
var _centro_balde := Vector3.ZERO
var _vertical_balde := Vector3.UP
var _inmersion_aplicada := 0.0
var _contencion_sincronizada := false
var _desvio_aplicado := Vector2.ZERO
var _caida_aplicada := Vector3.ZERO
var _suelo_aplicado := -1000.0
var _fibras_pintadas := false


func _ready() -> void:
	set_physics_process(false)
	_preparar.call_deferred()


func _preparar() -> void:
	if mesh == null:
		return
	mesh = Raices.preparar(mesh)
	if mesh == null:
		return
	for superficie: int in mesh.get_surface_count():
		var original := mesh.surface_get_material(superficie) as StandardMaterial3D
		if original == null:
			continue
		var pintura := ShaderMaterial.new()
		var contorno := ShaderMaterial.new()
		if original.resource_name.begins_with("util_fibra"):
			pintura.shader = PINTURA
			pintura.set_shader_parameter("deformacion", 3)
			pintura.set_shader_parameter("color", original.albedo_color)
			pintura.set_shader_parameter("textura", original.albedo_texture)
			_pinturas.append(pintura)
			contorno.shader = CONTORNO_DEL_UTIL
			contorno.set_shader_parameter("deformacion", 0)
			_contornos_fibra.append(contorno)
		elif original.resource_name in ["util_plastico_azul", "util_asa_grafito"]:
			pintura.shader = PINTURA
			pintura.set_shader_parameter("deformacion", 1)
			pintura.set_shader_parameter("color", original.albedo_color)
			pintura.set_shader_parameter("textura", original.albedo_texture)
			pintura.set_shader_parameter("rugosidad", original.roughness)
			pintura.set_shader_parameter("metalico", original.metallic)
			_rigidas.append(pintura)
			contorno.shader = CONTORNO_DEL_UTIL
			contorno.set_shader_parameter("deformacion", 1)
			_contornos_rigidos.append(contorno)
		else:
			# El mango metálico comparte el shader rígido sin articulación para recibir la
			# oclusión de contacto sin sumar programas nuevos.
			pintura.shader = PINTURA
			pintura.set_shader_parameter("deformacion", 0)
			pintura.set_shader_parameter("color", original.albedo_color)
			pintura.set_shader_parameter("textura", original.albedo_texture)
			pintura.set_shader_parameter("rugosidad", original.roughness)
			pintura.set_shader_parameter("metalico", original.metallic)
			contorno.shader = CONTORNO
		_segundos_pases[pintura] = contorno
		set_surface_override_material(superficie, pintura)
	_todos_fibra.assign(_pinturas)
	_todos_fibra.append_array(_contornos_fibra)
	_todos_articulados.assign(_rigidas)
	_todos_articulados.append_array(_contornos_rigidos)
	_todos_articulados.append_array(_todos_fibra)
	_articulacion_sincronizada = false
	_contencion_sincronizada = false
	_fibras_pintadas = false
	if _inmersion > 0.0 and is_instance_valid(_balde):
		_aplicar_articulacion(true)
		_aplicar_contencion(_centro_balde, _vertical_balde, _inmersion, true)
	set_physics_process(not _pinturas.is_empty())


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not is_visible_in_tree():
		_muestreada = false
		return
	var paso := minf(delta, 0.1)
	if _inmersion >= 1.0:
		_caida = Vector3.ZERO
		_desvio = Vector2.ZERO
		_rapidez = Vector2.ZERO
		_aceleracion = Vector2.ZERO
		_muestreada = false
		_pintar(paso)
		return
	var gravedad_local := (
		_articulacion.inverse() * global_basis.orthonormalized().inverse() * Vector3.DOWN
	)
	_caida = _caida.lerp((gravedad_local - Vector3.DOWN) * 0.08, 1.0 - exp(-paso / 0.15))
	var punto := to_global(Vector3(0.0, -0.78, 0.0))
	var padre := get_parent().get_parent()
	var distancia := punto - _posicion_previa
	if not _muestreada or distancia.length() > 0.75 or padre != _padre_previo:
		_muestreada = true
		_padre_previo = padre
		_posicion_previa = punto
		_velocidad_previa = Vector3.ZERO
		_desvio = Vector2.ZERO
		_rapidez = Vector2.ZERO
		_aceleracion = Vector2.ZERO
		_pintar(paso)
		return
	var velocidad := distancia / paso
	var aceleracion := (
		_articulacion.inverse() * global_basis.inverse() * ((velocidad - _velocidad_previa) / paso)
	)
	_posicion_previa = punto
	_velocidad_previa = velocidad
	_aceleracion = _acel_siguiente(_aceleracion, aceleracion, paso)
	var gravedad := gravedad_local
	var objetivo := Vector2(gravedad.x, gravedad.z) * 0.045 - _aceleracion * 0.008
	objetivo = objetivo.limit_length(0.065)
	var restante := paso
	while restante > 0.0:
		var subpaso := minf(PASO, restante)
		_rapidez += ((objetivo - _desvio) * 55.0 - _rapidez * 4.5) * subpaso
		_desvio = (_desvio + _rapidez * subpaso).limit_length(0.075)
		restante -= subpaso
	_pintar(paso)


func _acel_siguiente(previa: Vector2, actual: Vector3, paso: float) -> Vector2:
	return previa.lerp(Vector2(actual.x, actual.z).limit_length(24.0), 1.0 - exp(-paso / 0.06))


func _pintar(paso: float) -> void:
	var suelo := -1000.0
	if _inmersion > 0.0 and is_instance_valid(_balde):
		# El shader ignora `suelo_y` mientras `inmersion > 0.0`: evitamos el raycast de física.
		var vertical_balde := (global_basis.inverse() * _balde.global_basis.y).normalized()
		_articulacion = Basis.IDENTITY.slerp(
			Basis(Quaternion(Vector3.UP, vertical_balde)), _inmersion
		)
	else:
		var cabeza := to_global(Vector3(0.0, -0.83, 0.0))
		# El rayo nace a la altura del mango, nunca por encima de la mopa: con la cabeza hacia
		# arriba, lo que tiene encima no es su apoyo.
		var subida := 0.25 * maxf(global_basis.y.normalized().y, 0.0)
		var consulta := PhysicsRayQueryParameters3D.create(
			cabeza + Vector3.UP * subida, cabeza + Vector3.DOWN * 0.8, 9
		)
		var excluidos: Array[RID] = [(get_parent() as CollisionObject3D).get_rid()]
		if is_instance_valid(observador):
			# La cápsula que la lleva no es el piso sobre el que se flexionan las fibras.
			excluidos.append(observador.get_rid())
		if is_instance_valid(_apoyo_ignorado):
			excluidos.append(_apoyo_ignorado.get_rid())
		consulta.exclude = excluidos
		var apoyo := get_world_3d().direct_space_state.intersect_ray(consulta)
		suelo = -1000.0 if apoyo.is_empty() else (apoyo.position as Vector3).y
		var cuerpo := get_parent() as RigidBody3D
		if cuerpo.freeze:
			_articulacion = Basis.IDENTITY
		else:
			var altura := to_global(PIVOTE_DE_ARTICULACION).y - suelo
			var vertical := (global_basis.inverse() * Vector3.UP).normalized()
			var giro := Basis(Quaternion(Vector3.UP, vertical))
			var contacto := 1.0 - smoothstep(0.18, 0.35, altura)
			var destino := Basis.IDENTITY.slerp(giro, contacto)
			_articulacion = _articulacion.slerp(destino, 1.0 - exp(-paso / 0.1))
	_aplicar_articulacion()
	var suelta := 1.0 - _inmersion
	_enviar_deformacion(_desvio * suelta, _caida * suelta, suelo)


func _enviar_deformacion(flexion: Vector2, caida: Vector3, suelo: float) -> void:
	var cambio := (
		not _fibras_pintadas
		or not flexion.is_equal_approx(_desvio_aplicado)
		or not caida.is_equal_approx(_caida_aplicada)
		or not is_equal_approx(suelo, _suelo_aplicado)
	)
	if cambio:
		for pintura: ShaderMaterial in _todos_fibra:
			pintura.set_shader_parameter("flexion", flexion)
			pintura.set_shader_parameter("caida", caida)
			pintura.set_shader_parameter("suelo_y", suelo)
		_desvio_aplicado = flexion
		_caida_aplicada = caida
		_suelo_aplicado = suelo
		_fibras_pintadas = true


func _aplicar_articulacion(forzar: bool = false) -> void:
	if _todos_articulados.is_empty():
		return
	if (
		not forzar
		and _articulacion_sincronizada
		and _articulacion.is_equal_approx(_articulacion_aplicada)
	):
		return
	var pose := Transform3D(
		_articulacion, PIVOTE_DE_ARTICULACION - _articulacion * PIVOTE_DE_ARTICULACION
	)
	for pintura: ShaderMaterial in _todos_articulados:
		pintura.set_shader_parameter("articulacion", pose)
	_articulacion_aplicada = _articulacion
	_articulacion_sincronizada = true


func _aplicar_contencion(
	centro: Vector3, vertical: Vector3, inmersion: float, forzar: bool = false
) -> void:
	var cambio := (
		forzar
		or not _contencion_sincronizada
		or not is_equal_approx(inmersion, _inmersion_aplicada)
		or not centro.is_equal_approx(_centro_balde)
		or not vertical.is_equal_approx(_vertical_balde)
	)
	_centro_balde = centro
	_vertical_balde = vertical
	if not cambio or _todos_fibra.is_empty():
		return
	for pintura: ShaderMaterial in _todos_fibra:
		pintura.set_shader_parameter("centro_balde", centro)
		pintura.set_shader_parameter("vertical_balde", vertical)
		pintura.set_shader_parameter("inmersion", inmersion)
	_inmersion_aplicada = inmersion
	_contencion_sincronizada = true


func limitar_en(balde: Node3D, progreso: float) -> void:
	limitar_en_pose(balde, balde.global_transform, progreso)


func limitar_en_pose(balde: Node3D, transform_balde: Transform3D, progreso: float) -> void:
	_apoyo_ignorado = null
	_inmersion = smoothstep(0.55, 0.85, progreso)
	_balde = balde if _inmersion > 0.0 else null
	var centro := to_local(transform_balde * Vector3(0.0, 0.07, 0.0))
	var vertical := (global_basis.inverse() * transform_balde.basis.y).normalized()
	if _inmersion > 0.0:
		_articulacion = Basis.IDENTITY.slerp(Basis(Quaternion(Vector3.UP, vertical)), _inmersion)
		if _inmersion >= 1.0:
			_desvio = Vector2.ZERO
			_rapidez = Vector2.ZERO
			_caida = Vector3.ZERO
			_aceleracion = Vector2.ZERO
			_muestreada = false
			_enviar_deformacion(Vector2.ZERO, Vector3.ZERO, -1000.0)
	elif (get_parent() as RigidBody3D).freeze:
		_articulacion = Basis.IDENTITY
	_aplicar_articulacion()
	_aplicar_contencion(centro, vertical, _inmersion)


func liberar() -> void:
	_apoyo_ignorado = null
	_balde = null
	_inmersion = 0.0
	if (get_parent() as RigidBody3D).freeze:
		_articulacion = Basis.IDENTITY
		_aplicar_articulacion()
	if (not _contencion_sincronizada or _inmersion_aplicada != 0.0) and not _todos_fibra.is_empty():
		for pintura: ShaderMaterial in _todos_fibra:
			pintura.set_shader_parameter("inmersion", 0.0)
		_inmersion_aplicada = 0.0
		_contencion_sincronizada = true


## El asiento rodea la cabeza sumergida: no debe levantar sus fibras como un piso.
func enjuagar_en(recipiente: PhysicsBody3D) -> void:
	liberar()
	_apoyo_ignorado = recipiente


func mostrar_contorno(material: ShaderMaterial) -> void:
	for pintura: Material in _segundos_pases:
		var contorno := _segundos_pases[pintura]
		pintura.next_pass = contorno if material != null else null
		if material != null:
			contorno.set_shader_parameter("color", material.get_shader_parameter("color"))
			contorno.set_shader_parameter("grosor", material.get_shader_parameter("grosor"))


## El agua tiñe las mismas fibras que se flexionan, sin envolverlas en una superficie rígida.
func mostrar_la_carga(cargada: bool, color: Color, cantidad: float = 1.0) -> void:
	for pintura: ShaderMaterial in _pinturas:
		pintura.set_shader_parameter("humedad", 0.65 * cantidad if cargada else 0.0)
		pintura.set_shader_parameter("color_del_agua", color)
