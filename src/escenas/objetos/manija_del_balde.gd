## El arco y el agarre giran sobre sus bisagras; el borde y las pestañas quedan fijos.
extends MeshInstance3D

const Partes := preload("res://src/escenas/objetos/partes_de_manija.gd")
const PINTURA := preload("res://src/escenas/puestos/producto_de_la_gondola.gdshader")
const CONTORNO_DEL_UTIL := preload("res://src/escenas/objetos/contorno_del_util.gdshader")
const CONTORNO := preload("res://src/sistemas/marco/contorno.gdshader")
const REPOSO := PI / 2.0
const DURACION := 0.25

@export var observador: Node3D

var _balde: RigidBody3D
var _suspendido := false
var _angulo := REPOSO
var _reposo := REPOSO
var _desde := REPOSO
var _hasta := REPOSO
var _tiempo := DURACION
var _pinturas: Array[ShaderMaterial] = []
var _contornos: Array[ShaderMaterial] = []
var _segundos_pases: Dictionary[Material, ShaderMaterial] = {}


func _ready() -> void:
	_balde = get_parent() as RigidBody3D
	set_process(false)
	_preparar.call_deferred()


func _preparar() -> void:
	if mesh == null or _balde == null:
		return
	mesh = Partes.preparar(mesh)
	if mesh == null:
		return
	# El asa recostada queda por fuera de los límites de la pose importada.
	extra_cull_margin = 0.07
	for superficie in mesh.get_surface_count():
		var original := mesh.surface_get_material(superficie) as StandardMaterial3D
		if original == null:
			continue
		var borde := ShaderMaterial.new()
		var pintura: Material
		if original.resource_name in ["util_asa_grafito", "util_borde_crema"]:
			var animada := ShaderMaterial.new()
			animada.shader = PINTURA
			animada.set_shader_parameter("deformacion", 2)
			animada.set_shader_parameter("color", original.albedo_color)
			animada.set_shader_parameter("textura", original.albedo_texture)
			animada.set_shader_parameter("rugosidad", original.roughness)
			animada.set_shader_parameter("metalico", original.metallic)
			_pinturas.append(animada)
			pintura = animada
			borde.shader = CONTORNO_DEL_UTIL
			borde.set_shader_parameter("deformacion", 2)
			_contornos.append(borde)
		else:
			# El cuerpo usa el mismo shader sin girar: así también se oscurece cerca del piso.
			var fija := ShaderMaterial.new()
			fija.shader = PINTURA
			fija.set_shader_parameter("deformacion", 0)
			fija.set_shader_parameter("color", original.albedo_color)
			fija.set_shader_parameter("textura", original.albedo_texture)
			fija.set_shader_parameter("rugosidad", original.roughness)
			fija.set_shader_parameter("metalico", original.metallic)
			pintura = fija
			borde.shader = CONTORNO
		_segundos_pases[pintura] = borde
		set_surface_override_material(superficie, pintura)
	_pintar()
	set_process(true)


func _process(delta: float) -> void:
	var anterior := _angulo
	# Agarre termina de escribir estos flags después de reparentar, también durante el examen.
	var suspendido := _balde.freeze and not _balde.top_level
	if suspendido != _suspendido:
		_suspendido = suspendido
		_desde = _angulo
		if not suspendido:
			var lado_contenido := _lado_del_contenido()
			if lado_contenido != 0.0:
				_reposo = -lado_contenido * REPOSO
			elif is_instance_valid(observador):
				var lado := to_local(observador.global_position).z
				if absf(lado) > 0.001:
					_reposo = -signf(lado) * REPOSO
		_hasta = 0.0 if suspendido else _reposo
		_tiempo = 0.0
	# Conserva el ángulo al interrumpir el gesto; caminar no vuelve a elegir el lado de caída.
	_tiempo = minf(_tiempo + maxf(delta, 0.0), DURACION)
	_angulo = lerpf(_desde, _hasta, smoothstep(0.0, 1.0, _tiempo / DURACION))
	if _angulo != anterior:
		_pintar()


func _pintar() -> void:
	for pintura: ShaderMaterial in _pinturas + _contornos:
		pintura.set_shader_parameter("angulo", _angulo)


func _lado_del_contenido() -> float:
	if _balde != null and _balde.has_method("lado_del_contenido"):
		return float(_balde.call("lado_del_contenido"))
	return 0.0


func mostrar_contorno(material: ShaderMaterial) -> void:
	for pintura: Material in _segundos_pases:
		var borde := _segundos_pases[pintura]
		pintura.next_pass = borde if material != null else null
		if material != null:
			borde.set_shader_parameter("color", material.get_shader_parameter("color"))
			borde.set_shader_parameter("grosor", material.get_shader_parameter("grosor"))
