extends Node3D

## Detalles ambientales sin efecto sobre el reloj ni el azar de la partida.
const VIDRIO := preload("res://src/escenas/puestos/vidrio_del_local.tres")

# La distancia a la playa crece hacia ambos extremos de la ruta.
const CURVAS := Vector2(0.024, 0.012)
const CENTRO_RUTA := -14.8
const EXTREMO := 35.0

var _tiempo := 0.0
var _proximo_auto := 0.0
var _inicio_de_contraluz := 0.0
var _hay_luz := true
var _estacion: ShaderMaterial
var _pavimento: ShaderMaterial
var _estacionado: MeshInstance3D
var _tubo: StandardMaterial3D
var _energia: float

@onready var _banquina: MeshInstance3D = $Playa/Banquina
@onready var _contraluz := _banquina.material_override as ShaderMaterial
@onready var _sedan: MeshInstance3D = $Playa/Sedan
@onready var _carroceria := _sedan.get_active_material(0) as ShaderMaterial
@onready var _cono: Node3D = $Playa/Cono
@onready var _persiana: Node3D = $"../Ventanal/Persiana4"
@onready var _motor: AudioStreamPlayer3D = $Compresor
@onready var _lluvia: AudioStreamPlayer3D = $LluviaVidrio
@onready var _auto: AudioStreamPlayer3D = $PasoRuta


func _ready() -> void:
	set_process(false)


func preparar(exterior: Node3D, silla: MeshInstance3D) -> void:
	$Playa.reparent(exterior)
	_auto.finished.connect(_terminar_paso)
	_estacion = (
		(exterior.get_node("Estacion") as MeshInstance3D).material_override as ShaderMaterial
	)
	_pavimento = (
		(exterior.get_node("Pavimento") as MeshInstance3D).material_override as ShaderMaterial
	)
	_estacionado = exterior.get_node("Auto") as MeshInstance3D
	var tapizado := silla.get_active_material(0).duplicate() as StandardMaterial3D
	tapizado.albedo_color = Color("985342")
	silla.set_surface_override_material(0, tapizado)
	# Aislar el tubo antes de que el corte guarde las energías de cada material.
	var malla: MeshInstance3D = $"../Mostrador/TuboCafe2/Tubo2"
	_tubo = malla.get_active_material(0).duplicate() as StandardMaterial3D
	_energia = _tubo.emission_energy_multiplier
	malla.material_override = _tubo


func abrir_jornada(jornada: int) -> void:
	_tiempo = 0.0
	_proximo_auto = 11.0 + jornada % 5 * 3.0
	_inicio_de_contraluz = 32.0 + 7.0 * (jornada % 4)
	_banquina.hide()
	# Se reconstruyen las huellas aunque la partida empiece en una noche avanzada.
	var transcurridas := jornada - ReglasDeLaPartida.PRIMERA_JORNADA
	$Almanaque/Dia.text = str(17 + transcurridas)
	$Remito/Numero.text = "Nº  %06d" % (3148 + transcurridas)
	$OtraTaza.visible = transcurridas >= 2
	$Filtracion.scale = Vector3.ONE * (0.76 + 0.09 * transcurridas)
	_cono.position.x = 1.25 if jornada % 3 != 2 else 6.7
	_estacionado.visible = jornada % 4 != 3
	_pavimento.set_shader_parameter("hay_auto", _estacionado.visible)
	_pavimento.set_shader_parameter("posicion_cono", _cono.position)
	_pavimento.set_shader_parameter("curvas", CURVAS)
	_pavimento.set_shader_parameter("centro_ruta", CENTRO_RUTA)
	_terminar_paso()
	_encender_marquesina(0.0)
	_auto.stop()
	_lluvia.play()
	set_process(true)


func cambiar_luz(hay_luz: bool) -> void:
	_hay_luz = hay_luz
	if not hay_luz:
		_motor.stop()


func _terminar_paso() -> void:
	_sedan.hide()
	_pavimento.set_shader_parameter("auto_en_ruta", false)


func _ubicar_auto(avance: float) -> void:
	# Reducir la velocidad en Z al doblar compensa el recorrido sobre X.
	var tramo := clampf(avance * 2.0 - 1.0, -1.0, 1.0)
	var z := EXTREMO * asinh(1.8 * tramo) / asinh(1.8)
	# La salida más abierta deja ver las luces traseras más allá del auto estacionado.
	z += 6.0 * pow(maxf(tramo, 0.0), 2.0)
	var curva := CURVAS.x if z < 0.0 else CURVAS.y
	var rumbo := Vector2(-2.0 * curva * z, 1.0).normalized()
	_sedan.position = Vector3(CENTRO_RUTA - curva * z * z, 0.796, z)
	var faroles := 1.0 - smoothstep(0.79, 1.0, absf(tramo))
	_carroceria.set_shader_parameter("rumbo", rumbo)
	_carroceria.set_shader_parameter("carroceria", 1.0 - smoothstep(0.49, 0.88, absf(tramo)))
	_carroceria.set_shader_parameter("faroles", faroles)
	_pavimento.set_shader_parameter("rumbo", rumbo)
	_pavimento.set_shader_parameter("faroles", faroles)
	_auto.global_position = _sedan.global_position
	_sedan.show()
	_pavimento.set_shader_parameter("posicion_auto", _sedan.global_position)
	_pavimento.set_shader_parameter("auto_en_ruta", true)


func _encender_marquesina(intensidad: float) -> void:
	_estacion.set_shader_parameter("encendido_lejano", intensidad)
	_pavimento.set_shader_parameter("encendido_lejano", intensidad)


func _process(delta: float) -> void:
	_tiempo += delta
	if _tiempo - delta < 6.0:
		_encender_marquesina(smoothstep(4.8, 6.0, _tiempo))
	var viento := sin(_tiempo * 0.23) * 0.32 + sin(_tiempo * 0.075) * 0.18
	_persiana.rotation.x = 0.019 + maxf(viento, 0.0) * 0.012 * sin(_tiempo * 2.8)
	VIDRIO.set_shader_parameter("intensidad_lluvia", 0.85 + viento)
	_pavimento.set_shader_parameter("lluvia", 0.85 + viento)
	_lluvia.volume_db = -19.0 + 10.0 * viento
	# Una sola aparición por turno. La banquina tiene luz propia incluso durante el corte.
	var desde := _tiempo - _inicio_de_contraluz
	if desde >= 0.0 and desde < 8.0:
		_banquina.show()
		var luz := smoothstep(0.0, 1.3, desde) * (1.0 - smoothstep(5.8, 8.0, desde))
		_contraluz.set_shader_parameter("luz", luz)
	elif _banquina.visible:
		_banquina.hide()
	if _tiempo >= _proximo_auto:
		_auto.play()
		_proximo_auto += 74.0 + 16.0 * sin(_tiempo)
	if _auto.playing:
		# La luz recorre la ruta al ritmo del audio, aun si se pausa la partida.
		var segundos := _auto.get_playback_position() + AudioServer.get_time_since_last_mix()
		var avance := segundos / _auto.stream.get_length()
		_ubicar_auto(avance)
	if _hay_luz:
		_actualizar_electricidad(delta)


func _actualizar_electricidad(delta: float) -> void:
	var ciclo := fmod(_tiempo, 39.0)
	if ciclo < 26.0:
		if not _motor.playing:
			_motor.volume_db = -45.0
			_motor.play()
		_motor.volume_db = move_toward(_motor.volume_db, -15.0, delta * 27.0)
	elif _motor.playing:
		_motor.volume_db -= delta * 33.0
		if _motor.volume_db < -48.0:
			_motor.stop()
	if _tubo.emission_energy_multiplier > 0.0:
		var caida := smoothstep(0.0, 0.22, absf(fmod(_tiempo, 23.0) - 8.0))
		_tubo.emission_energy_multiplier = _energia * (0.94 + 0.06 * caida)


func _exit_tree() -> void:
	if is_processing():
		VIDRIO.set_shader_parameter("intensidad_lluvia", 1.0)
