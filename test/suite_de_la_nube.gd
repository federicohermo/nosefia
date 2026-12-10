## Lo que comparten las suites del traductor de la nube: una nube de mentira, y el dispositivo
## armado en una carpeta temporal. Ningún caso toca la red.
extends GdUnitTestSuite

const TransporteDePrueba := preload("res://test/transporte_de_prueba.gd")
const GET := HTTPClient.METHOD_GET
const POST := HTTPClient.METHOD_POST
const TABLA := "guardado_en_la_nube"
const JUGADOR := "jugador-1"
const CORREO := "jugador@correo.com"
const SESION_BUENA := (
	'{"access_token": "acceso-nuevo", "refresh_token": "renovacion-nueva", "expires_in": 3600,'
	+ ' "user": {"id": "jugador-1", "email": "jugador@correo.com"}}'
)

var _transporte: TransporteDePrueba
var _guardado: Guardado
var _logros: ArchivoDeLogros
var _sesion: ArchivoDeSesion
var _traductor: TraductorDeLaNube
var _fallos: int = 0
var _sincronizados: int = 0
var _rechazos: int = 0
var _codigos: int = 0
var _iniciadas: int = 0
var _cerradas: int = 0
var _conflictos: Array[Vector2i] = []


func before_test() -> void:
	_fallos = 0
	_sincronizados = 0
	_rechazos = 0
	_codigos = 0
	_iniciadas = 0
	_cerradas = 0
	_conflictos = []
	var carpeta := create_temp_dir("nube")
	_guardado = Guardado.new()
	_guardado.ruta = carpeta.path_join("partida.guardado")
	_logros = ArchivoDeLogros.new()
	_logros.ruta = carpeta.path_join("logros.datos")
	_sesion = ArchivoDeSesion.new()
	_sesion.ruta = carpeta.path_join("sesion.datos")
	# La carpeta temporal dura toda la suite: lo que dejó el caso anterior no puede decidir éste.
	for archivo: String in [_guardado.ruta, _logros.ruta, _sesion.ruta]:
		if FileAccess.file_exists(archivo):
			DirAccess.remove_absolute(archivo)
	_transporte = auto_free(TransporteDePrueba.new())
	_traductor = _armar(true)


func _armar(activa: bool) -> TraductorDeLaNube:
	var traductor: TraductorDeLaNube = auto_free(TraductorDeLaNube.new())
	traductor.preparar(_transporte, _sesion, _guardado, _logros, activa)
	traductor.sincronizacion_fallida.connect(func() -> void: _fallos += 1)
	traductor.sincronizado.connect(func() -> void: _sincronizados += 1)
	traductor.sesion_cerrada.connect(func() -> void: _cerradas += 1)
	traductor.sesion_rechazada.connect(func() -> void: _rechazos += 1)
	traductor.codigo_enviado.connect(func() -> void: _codigos += 1)
	traductor.sesion_iniciada.connect(func(_email: String) -> void: _iniciadas += 1)
	traductor.conflicto_planteado.connect(
		func(local: int, nube: int) -> void: _conflictos.append(Vector2i(local, nube))
	)
	return traductor


func _iniciar_la_sesion(vencida: bool = false) -> void:
	var datos := ArchivoDeSesion.sanear({})
	datos[ArchivoDeSesion.CLAVE_DEL_EMAIL] = CORREO
	datos[ArchivoDeSesion.CLAVE_DEL_JUGADOR] = JUGADOR
	datos[ArchivoDeSesion.CLAVE_DEL_ACCESO] = "acceso"
	datos[ArchivoDeSesion.CLAVE_DE_LA_RENOVACION] = "renovacion"
	if not vencida:
		datos[ArchivoDeSesion.CLAVE_DEL_VENCIMIENTO] = (
			int(Time.get_unix_time_from_system()) + 100000
		)
	_sesion.escribir(datos)


func _guardar_local(jornada: int) -> void:
	_guardado.escribir(
		PartidaSerializada.sanear(
			{PartidaSerializada.clave(PartidaSerializada.Campo.JORNADA): jornada}
		)
	)


func _jornada_local() -> int:
	return _guardado.cargar().get(PartidaSerializada.clave(PartidaSerializada.Campo.JORNADA), 0)


func _fila_con_partida(jornada: int, logros: Dictionary = {}) -> String:
	var partida := PartidaSerializada.sanear(
		{PartidaSerializada.clave(PartidaSerializada.Campo.JORNADA): jornada}
	)
	return JSON.stringify([{"partida": var_to_str(partida), "logros": logros}])


func _la_nube_dice(cuerpo: String) -> void:
	_transporte.responder(GET, TABLA, 200, cuerpo)


func _la_nube_acepta() -> void:
	_transporte.responder(POST, TABLA, 201)


func _pendiente() -> bool:
	return _sesion.cargar()[ArchivoDeSesion.CLAVE_DEL_PENDIENTE]


func _partida_subida(n: int = 0) -> int:
	var cuerpo: Dictionary = _transporte.cuerpo_de(POST, TABLA, n)
	var texto: Variant = cuerpo.get("partida")
	if texto is not String:
		return -1
	var datos: Dictionary = str_to_var(texto)
	return datos[PartidaSerializada.clave(PartidaSerializada.Campo.JORNADA)]
