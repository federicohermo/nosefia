## Vencimiento de la sesión por inactividad: 24 horas (86400 s) según el reloj del dispositivo,
## aunque la pestaña siga abierta. Cada caso inyecta su reloj y usa almacenamiento aislado.
extends GdUnitTestSuite

const GET := HTTPClient.METHOD_GET
const POST := HTTPClient.METHOD_POST
const TABLA := ConfiguracionDeLaNube.TABLA
const VERIFICAR := "/auth/v1/verify"
const RENOVAR := "/auth/v1/token"
const CORREO := "jugador@correo.com"
const CODIGO := "12345678"
const INICIO := 1700000000
const UN_DIA := 86400
const SESION_BUENA := (
	'{"access_token": "acceso-nuevo", "refresh_token": "renovacion-nueva", "expires_in": 3600,'
	+ ' "user": {"id": "jugador-1", "email": "jugador@correo.com"}}'
)
const Menu := preload("res://src/escenas/menu_de_inicio.gd")
const PantallaDeLogrosEscena := preload("res://src/ui/interrupciones/pantalla_de_logros.tscn")

var _carpeta: String = ""
var _ahora_actual: int = INICIO
var _pestana: PestanaContadora
var _transporte: TransporteFalso
var _guardado: Guardado
var _logros: ArchivoDeLogros
var _preferencias: ArchivoDePreferencias
var _traductor: TraductorDeLaNube
var _cerradas: int = 0
var _conflictos: Array[Vector2i] = []


## Almacenamiento de pestaña en memoria que cuenta lecturas y escrituras para comprobar el throttle
## y que la nube desactivada no toca la marca de última actividad.
class PestanaContadora:
	extends ArchivoDeSesion.AlmacenDeLaPestana

	var lecturas: int = 0
	var escrituras: int = 0

	func leer() -> String:
		lecturas += 1
		return super()

	func escribir(texto: String) -> bool:
		escrituras += 1
		return super(texto)


class TransporteFalso:
	extends TransporteDeLaNube

	var pedidos: Array[Dictionary] = []
	var _respuestas: Array[Dictionary] = []

	func responder(
		metodo: HTTPClient.Method, fragmento: String, codigo: int, cuerpo: String = ""
	) -> void:
		(
			_respuestas
			. append(
				{
					"metodo": metodo,
					"fragmento": fragmento,
					"respuesta": RespuestaDeLaNube.con(codigo, cuerpo),
				}
			)
		)

	func pedir(
		metodo: HTTPClient.Method, url: String, _cabeceras: PackedStringArray, cuerpo: String = ""
	) -> RespuestaDeLaNube:
		pedidos.append({"metodo": metodo, "url": url, "cuerpo": cuerpo})
		for cargada: Dictionary in _respuestas:
			if cargada["metodo"] == metodo and url.contains(cargada["fragmento"]):
				return cargada["respuesta"]
		return RespuestaDeLaNube.fallida()


class MenuSinCarga:
	extends Menu

	func _ready() -> void:
		pass

	func _process(_delta: float) -> void:
		pass

	func _acomodar() -> void:
		pass


func before_test() -> void:
	_ahora_actual = INICIO
	_cerradas = 0
	_conflictos = []
	_carpeta = create_temp_dir("nube_vencimiento")
	for archivo: String in DirAccess.get_files_at(_carpeta):
		DirAccess.remove_absolute(_carpeta.path_join(archivo))
	_guardado = Guardado.new()
	_guardado.ruta = _carpeta.path_join("partida.guardado")
	_logros = ArchivoDeLogros.new()
	_logros.ruta = _carpeta.path_join("logros.datos")
	_preferencias = ArchivoDePreferencias.new()
	_preferencias.ruta = _carpeta.path_join("preferencias.datos")
	_preferencias.escribir(Preferencias.new())
	_pestana = PestanaContadora.new()
	_transporte = auto_free(TransporteFalso.new())
	_traductor = _armar(_pestana)


func _armar(pestana: ArchivoDeSesion.AlmacenDeLaPestana, activa: bool = true) -> TraductorDeLaNube:
	var traductor: TraductorDeLaNube = auto_free(TraductorDeLaNube.new())
	traductor._ahora = func() -> float: return float(_ahora_actual)
	traductor.preparar(transporte_actual(), _sesion(pestana), _guardado, _logros, activa)
	traductor.sesion_cerrada.connect(func() -> void: _cerradas += 1)
	traductor.conflicto_planteado.connect(
		func(local: int, nube: int) -> void: _conflictos.append(Vector2i(local, nube))
	)
	return traductor


func transporte_actual() -> TransporteFalso:
	return _transporte


func _sesion(pestana: ArchivoDeSesion.AlmacenDeLaPestana) -> ArchivoDeSesion:
	var sesion := ArchivoDeSesion.new(pestana)
	sesion.ruta = _carpeta.path_join("sesion.datos")
	return sesion


func _escribir_sesion(
	ultima_actividad: int = INICIO,
	pendiente: bool = false,
	logros_pendientes: bool = false,
	sin_resolver: bool = false,
	vencimiento: int = INICIO + 200000
) -> void:
	var datos := ArchivoDeSesion.sanear({})
	datos[ArchivoDeSesion.CLAVE_DEL_EMAIL] = CORREO
	datos[ArchivoDeSesion.CLAVE_DEL_JUGADOR] = "jugador-1"
	datos[ArchivoDeSesion.CLAVE_DEL_ACCESO] = "acceso"
	datos[ArchivoDeSesion.CLAVE_DE_LA_RENOVACION] = "renovacion"
	datos[ArchivoDeSesion.CLAVE_DEL_VENCIMIENTO] = vencimiento
	datos[ArchivoDeSesion.CLAVE_DEL_PENDIENTE] = pendiente
	datos[ArchivoDeSesion.CLAVE_DE_LOS_LOGROS_PENDIENTES] = logros_pendientes
	datos[ArchivoDeSesion.CLAVE_DE_LO_SIN_RESOLVER] = sin_resolver
	datos[ArchivoDeSesion.CLAVE_DE_ULTIMA_ACTIVIDAD] = ultima_actividad
	_sesion(_pestana).escribir(datos)


func _partida(jornada: int) -> Dictionary:
	return PartidaSerializada.sanear(
		{PartidaSerializada.clave(PartidaSerializada.Campo.JORNADA): jornada}
	)


func _fila(partida: Dictionary) -> String:
	return JSON.stringify(
		[{"partida": var_to_str(partida), "logros": {}, "actualizada": "2026-01-01T00:00:00Z"}]
	)


func _logros_con(logro: Logros.Logro) -> Logros:
	var logros := Logros.new()
	logros.desbloquear(logro)
	return logros


func _ultima_guardada() -> int:
	return _sesion(_pestana).cargar()[ArchivoDeSesion.CLAVE_DE_ULTIMA_ACTIVIDAD]


func test_constante_de_inactividad_son_24_horas() -> void:  # AC-CLD-033
	assert_int(TraductorDeLaNube.INACTIVIDAD_MAXIMA).is_equal(UN_DIA)


func test_sesion_vigente_un_segundo_antes_de_24_horas() -> void:  # AC-CLD-033
	_escribir_sesion(INICIO)
	_ahora_actual = INICIO + UN_DIA - 1
	assert_bool(_traductor.hay_sesion()).is_true()
	_traductor.revisar_vencimiento()
	assert_int(_cerradas).is_equal(0)
	assert_bool(_traductor.hay_sesion()).is_true()


func test_sesion_vence_en_el_corte_exacto_de_24_horas_con_cero_pedidos() -> void:  # AC-CLD-033
	_guardado.escribir(_partida(3))
	_logros.escribir(_logros_con(Logros.Logro.REBELDE))
	var preferencias := FileAccess.get_file_as_string(_preferencias.ruta)
	_escribir_sesion(INICIO, true, true, true)
	_ahora_actual = INICIO + UN_DIA
	var recargado := _armar(_pestana)
	await recargado.al_abrir_el_juego()
	assert_bool(recargado.hay_sesion()).is_false()
	assert_str(recargado.email()).is_empty()
	assert_bool(recargado.hay_pendiente()).is_false()
	var leido := _sesion(_pestana).cargar()
	assert_bool(leido[ArchivoDeSesion.CLAVE_DEL_PENDIENTE]).is_false()
	assert_bool(leido[ArchivoDeSesion.CLAVE_DE_LOS_LOGROS_PENDIENTES]).is_false()
	assert_bool(leido[ArchivoDeSesion.CLAVE_DE_LO_SIN_RESOLVER]).is_false()
	assert_int(_cerradas).is_equal(1)
	assert_array(_transporte.pedidos).is_empty()
	assert_dict(_guardado.cargar()).is_equal(_partida(3))
	assert_bool(_logros.cargar().desbloqueado(Logros.Logro.REBELDE)).is_true()
	assert_str(FileAccess.get_file_as_string(_preferencias.ruta)).is_equal(preferencias)
	_transporte.responder(POST, VERIFICAR, 200, SESION_BUENA)
	_transporte.responder(GET, TABLA, 200, _fila(_partida(5)))
	_transporte.responder(POST, TABLA, 201)
	await recargado.iniciar_sesion(CORREO, CODIGO)
	assert_array(_conflictos).is_equal([Vector2i(3, 5)])


func test_actividad_a_las_20_horas_reinicia_el_reloj_24_horas_mas() -> void:  # AC-CLD-034
	_escribir_sesion(INICIO)
	_ahora_actual = INICIO + 72000
	_traductor.registrar_actividad()
	assert_int(_ultima_guardada()).is_equal(INICIO + 72000)
	_ahora_actual = INICIO + 72000 + 72000
	assert_bool(_traductor.hay_sesion()).is_true()
	assert_str(_traductor.email()).is_equal(CORREO)
	_ahora_actual = INICIO + 72000 + UN_DIA - 1
	assert_bool(_traductor.hay_sesion()).is_true()
	_ahora_actual = INICIO + 72000 + UN_DIA
	assert_bool(_traductor.hay_sesion()).is_false()
	assert_array(_transporte.pedidos).is_empty()


func test_actividad_continua_respeta_el_intervalo_minimo_de_60_segundos() -> void:  # AC-CLD-034
	_escribir_sesion(INICIO)
	_pestana.escrituras = 0
	for segundo: int in [1, 10, 30, 59]:
		_ahora_actual = INICIO + segundo
		_traductor.registrar_actividad()
	assert_int(_pestana.escrituras).is_equal(0)
	_ahora_actual = INICIO + 60
	_traductor.registrar_actividad()
	assert_int(_pestana.escrituras).is_equal(1)
	assert_int(_ultima_guardada()).is_equal(INICIO + 60)
	for segundo: int in [61, 90, 119]:
		_ahora_actual = INICIO + segundo
		_traductor.registrar_actividad()
	assert_int(_pestana.escrituras).is_equal(1)
	_ahora_actual = INICIO + 120
	_traductor.registrar_actividad()
	assert_int(_pestana.escrituras).is_equal(2)
	assert_int(_ultima_guardada()).is_equal(INICIO + 120)


func test_guardar_jornada_y_ganar_logro_reinician_el_reloj() -> void:  # AC-CLD-034
	_escribir_sesion(INICIO)
	_transporte.responder(GET, TABLA, 200, "[]")
	_transporte.responder(POST, TABLA, 201)
	_ahora_actual = INICIO + 10
	_traductor.subir_la_partida(_partida(2))
	assert_int(_ultima_guardada()).is_equal(INICIO + 10)
	_ahora_actual = INICIO + 25
	_traductor.subir_los_logros(_logros_con(Logros.Logro.REBELDE))
	assert_int(_ultima_guardada()).is_equal(INICIO + 25)
	_ahora_actual = INICIO + 25 + UN_DIA - 1
	assert_bool(_traductor.hay_sesion()).is_true()


func test_iniciar_sesion_y_sincronizar_registran_ultima_actividad() -> void:  # AC-CLD-034
	_transporte.responder(POST, VERIFICAR, 200, SESION_BUENA)
	_transporte.responder(GET, TABLA, 200, "[]")
	_transporte.responder(POST, TABLA, 201)
	await _traductor.iniciar_sesion(CORREO, CODIGO)
	assert_int(_ultima_guardada()).is_equal(INICIO)
	_ahora_actual = INICIO + 3600
	await _traductor.al_abrir_el_juego()
	assert_int(_ultima_guardada()).is_equal(INICIO + 3600)
	_ahora_actual = INICIO + 3600 + UN_DIA - 1
	assert_bool(_traductor.hay_sesion()).is_true()


func test_actividad_o_guardado_tras_vencer_no_reactiva_ni_interrumpe() -> void:  # AC-CLD-034
	_escribir_sesion(INICIO)
	_ahora_actual = INICIO + UN_DIA
	_traductor.registrar_actividad()
	assert_bool(_traductor.hay_sesion()).is_false()
	assert_int(_cerradas).is_equal(1)
	_ahora_actual = INICIO
	_escribir_sesion(INICIO)
	_guardado.escribir(_partida(4))
	_ahora_actual = INICIO + UN_DIA
	_traductor.subir_la_partida(_guardado.cargar())
	assert_bool(_traductor.hay_sesion()).is_false()
	assert_int(_cerradas).is_equal(2)
	assert_array(_transporte.pedidos).is_empty()
	assert_dict(_guardado.cargar()).is_equal(_partida(4))


func test_revisar_vencimiento_con_el_menu_abierto_cierra_y_cambia_el_boton() -> void:  # AC-CLD-035
	_guardado.escribir(_partida(3))
	_escribir_sesion(INICIO, true, false, false)
	var menu: MenuSinCarga = auto_free(MenuSinCarga.new())
	var logica := MenuDeInicio.new(true, true)
	logica.hay_sesion = true
	logica.hay_cambios_pendientes = true
	var boton := Button.new()
	var aviso := Label.new()
	var logros_pantalla := PantallaDeLogrosEscena.instantiate()
	menu.add_child(boton)
	menu.add_child(aviso)
	menu.add_child(logros_pantalla)
	menu.set("_nube", _traductor)
	menu.set("_menu", logica)
	menu.set("_guardado", _guardado)
	menu.set("_aviso", aviso)
	menu.set("_logros_pantalla", logros_pantalla)
	var botones: Dictionary[MenuDeInicio.Opcion, Button] = {MenuDeInicio.Opcion.SESION: boton}
	menu.set("_botones", botones)
	_traductor.sesion_cerrada.connect(menu.call.bind("_al_cambiar_la_cuenta"))
	menu.call("_pintar_los_botones")
	assert_str(boton.text).is_equal(MenuDeInicio.TEXTO_DE_CERRAR_SESION)
	assert_bool(aviso.visible).is_true()
	_ahora_actual = INICIO + UN_DIA
	menu.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	assert_bool(_traductor.hay_sesion()).is_false()
	assert_int(_cerradas).is_equal(1)
	assert_str(boton.text).is_equal(MenuDeInicio.TEXTO_DE_INICIAR_SESION)
	assert_bool(aviso.visible).is_false()
	assert_array(_transporte.pedidos).is_empty()
	assert_dict(_guardado.cargar()).is_equal(_partida(3))


func test_sesion_sin_ultima_actividad_se_inicializa_al_primer_uso() -> void:  # AC-CLD-036
	_escribir_sesion(0)
	assert_bool(_traductor.hay_sesion()).is_true()
	assert_int(_ultima_guardada()).is_equal(INICIO)
	_ahora_actual = INICIO + UN_DIA - 1
	assert_bool(_traductor.hay_sesion()).is_true()
	_ahora_actual = INICIO + UN_DIA
	assert_bool(_traductor.hay_sesion()).is_false()


func test_reloj_atrasado_no_vence_la_sesion() -> void:  # AC-CLD-036
	_escribir_sesion(INICIO)
	_ahora_actual = INICIO - 7200
	assert_bool(_traductor.hay_sesion()).is_true()
	_traductor.revisar_vencimiento()
	assert_int(_cerradas).is_equal(0)
	assert_int(_ultima_guardada()).is_equal(INICIO)


func test_nube_desactivada_no_lee_ni_escribe_ultima_actividad() -> void:  # AC-CLD-036
	_escribir_sesion(INICIO)
	var inactivo := _armar(_pestana, false)
	_pestana.lecturas = 0
	_pestana.escrituras = 0
	assert_bool(inactivo.hay_sesion()).is_false()
	assert_str(inactivo.email()).is_empty()
	assert_bool(inactivo.hay_pendiente()).is_false()
	inactivo.registrar_actividad()
	inactivo.registrar_actividad(true)
	inactivo.revisar_vencimiento()
	await inactivo.al_abrir_el_juego()
	assert_int(_pestana.lecturas).is_equal(0)
	assert_int(_pestana.escrituras).is_equal(0)
	assert_array(_transporte.pedidos).is_empty()


func test_renovacion_actualiza_ultima_actividad() -> void:  # AC-CLD-034
	_escribir_sesion(INICIO, false, false, false, INICIO - 10)
	_ahora_actual = INICIO + 100
	_transporte.responder(POST, RENOVAR, 200, SESION_BUENA)
	_transporte.responder(GET, TABLA, 200, "[]")
	await _traductor.al_abrir_el_juego()
	assert_bool(_traductor.hay_sesion()).is_true()
	assert_int(_ultima_guardada()).is_equal(INICIO + 100)


func test_es_gesto_de_entrada_filtra_ruido_y_ecos() -> void:  # AC-CLD-034
	var tecla := InputEventKey.new()
	tecla.pressed = true
	tecla.echo = false
	assert_bool(TraductorDeLaNube.es_gesto_de_entrada(tecla)).is_true()
	tecla.echo = true
	assert_bool(TraductorDeLaNube.es_gesto_de_entrada(tecla)).is_false()
	tecla.pressed = false
	tecla.echo = false
	assert_bool(TraductorDeLaNube.es_gesto_de_entrada(tecla)).is_false()
	var movimiento := InputEventMouseMotion.new()
	movimiento.relative = Vector2.ZERO
	assert_bool(TraductorDeLaNube.es_gesto_de_entrada(movimiento)).is_false()
	movimiento.relative = Vector2(2.0, 0.0)
	assert_bool(TraductorDeLaNube.es_gesto_de_entrada(movimiento)).is_true()
	var palanca := InputEventJoypadMotion.new()
	palanca.axis_value = 0.1
	assert_bool(TraductorDeLaNube.es_gesto_de_entrada(palanca)).is_false()
	palanca.axis_value = 0.5
	assert_bool(TraductorDeLaNube.es_gesto_de_entrada(palanca)).is_true()
	var clic := InputEventMouseButton.new()
	clic.pressed = true
	assert_bool(TraductorDeLaNube.es_gesto_de_entrada(clic)).is_true()


func test_sin_sesion_eventos_seguidos_hacen_una_sola_lectura() -> void:  # AC-CLD-034
	_pestana.lecturas = 0
	_pestana.escrituras = 0
	for segundo: int in [0, 1, 10, 30, 59]:
		_ahora_actual = INICIO + segundo
		_traductor.registrar_actividad()
	assert_int(_pestana.lecturas).is_equal(1)
	assert_int(_pestana.escrituras).is_equal(0)
	_ahora_actual = INICIO + 60
	_traductor.registrar_actividad()
	assert_int(_pestana.lecturas).is_equal(2)
	assert_int(_pestana.escrituras).is_equal(0)


func test_reloj_atrasado_no_relee_ni_escribe_en_cada_evento() -> void:  # AC-CLD-036
	_escribir_sesion(INICIO)
	_pestana.lecturas = 0
	_pestana.escrituras = 0
	for segundo: int in [0, 1, 10, 30, 59]:
		_ahora_actual = INICIO - 7200 + segundo
		_traductor.registrar_actividad()
	assert_int(_pestana.lecturas).is_equal(1)
	assert_int(_pestana.escrituras).is_equal(0)
	_ahora_actual = INICIO - 7200 + 20
	_traductor.registrar_actividad()
	assert_int(_pestana.lecturas).is_equal(1)
	_ahora_actual = INICIO - 7200 + 60
	_traductor.registrar_actividad()
	assert_int(_pestana.lecturas).is_equal(2)
	assert_int(_pestana.escrituras).is_equal(0)
	_ahora_actual = INICIO - 7400
	_traductor.registrar_actividad()
	assert_int(_pestana.lecturas).is_equal(3)
	_ahora_actual = INICIO - 7400 + 10
	_traductor.registrar_actividad()
	assert_int(_pestana.lecturas).is_equal(3)
	assert_int(_pestana.escrituras).is_equal(0)
	assert_bool(_traductor.hay_sesion()).is_true()
	assert_int(_ultima_guardada()).is_equal(INICIO)


func test_iniciar_sesion_tras_chequeo_sin_sesion_sincroniza_throttle() -> void:  # AC-CLD-034
	_traductor.registrar_actividad()
	_ahora_actual = INICIO + 10
	_transporte.responder(POST, VERIFICAR, 200, SESION_BUENA)
	_transporte.responder(GET, TABLA, 200, "[]")
	_transporte.responder(POST, TABLA, 201)
	await _traductor.iniciar_sesion(CORREO, CODIGO)
	assert_int(_ultima_guardada()).is_equal(INICIO + 10)
	_pestana.lecturas = 0
	_pestana.escrituras = 0
	for segundo: int in [20, 60, 69]:
		_ahora_actual = INICIO + segundo
		_traductor.registrar_actividad()
	assert_int(_pestana.lecturas).is_equal(0)
	assert_int(_pestana.escrituras).is_equal(0)
	_ahora_actual = INICIO + 70
	_traductor.registrar_actividad()
	assert_int(_pestana.escrituras).is_equal(1)
	assert_int(_ultima_guardada()).is_equal(INICIO + 70)
