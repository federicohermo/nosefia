## Habla con la nube y publica en señales, en pasado, lo que pasó. Traduce, no decide: qué hacer con
## la partida lo contesta `SincronizacionDeLaNube`, y qué es un logro, `Logros`.
##
## Recibe el transporte por parámetro: un test le pasa un doble y ninguno toca la red. Sin sesión,
## o fuera de la web, no hace ningún pedido. Un pedido que falla deja el cambio marcado como
## pendiente y nunca interrumpe la jornada.
class_name TraductorDeLaNube
extends Node

signal codigo_enviado
signal sesion_iniciada(email: String)
signal sesion_rechazada
signal sesion_cerrada
signal cuenta_borrada
signal sincronizado
signal sincronizacion_fallida
## Los dos lados tienen partida: la escena le pregunta al jugador y contesta con
## `resolver_el_conflicto`.
signal conflicto_planteado(jornada_local: int, jornada_de_la_nube: int)

## En segundos: se renueva el acceso un poco antes de que venza.
const MARGEN_DE_RENOVACION := 60


## Lo que la nube tiene de este jugador, ya leído.
class Lectura:
	extends RefCounted
	enum Partida { LEGIBLE, DE_OTRA_VERSION, ILEGIBLE }

	var estado := SincronizacionDeLaNube.EstadoDeLaNube.SIN_FILA
	var partida := Partida.LEGIBLE
	var datos_de_la_partida: Dictionary = {}
	var logros := Logros.new()


## La última acción que decidió una sincronización. Los tests y la escena la leen al recibir
## `sincronizado`.
var ultima_accion := SincronizacionDeLaNube.Accion.NADA
var _transporte: TransporteDeLaNube
var _sesion: ArchivoDeSesion
var _guardado: Guardado
var _archivo_de_logros: ArchivoDeLogros
var _activa: bool = false
var _ahora: Callable = Time.get_unix_time_from_system
var _cola: Array[Callable] = []
var _corriendo: bool = false
var _fallo: bool = false


## `activa`: sólo la web tiene cuenta, y el arranque de prueba de la URL no sincroniza nada.
func preparar(
	transporte: TransporteDeLaNube,
	sesion: ArchivoDeSesion,
	guardado: Guardado,
	archivo_de_logros: ArchivoDeLogros,
	activa: bool,
) -> void:
	_transporte = transporte
	_sesion = sesion
	_guardado = guardado
	_archivo_de_logros = archivo_de_logros
	_activa = activa


func hay_sesion() -> bool:
	return _activa and ArchivoDeSesion.hay_sesion(_sesion.cargar())


func email() -> String:
	var datos := _sesion.cargar()
	return datos[ArchivoDeSesion.CLAVE_DEL_EMAIL]


func hay_pendiente() -> bool:
	return hay_sesion() and _sesion.cargar()[ArchivoDeSesion.CLAVE_DEL_PENDIENTE]


## Pide el código de un solo uso. No hay contraseña.
func pedir_el_codigo(correo: String) -> void:
	if not _activa:
		return
	var cuerpo := JSON.stringify({"email": correo, "create_user": true})
	var respuesta := await _pedir(HTTPClient.METHOD_POST, "/auth/v1/otp", cuerpo)
	if respuesta.exitosa():
		codigo_enviado.emit()
	else:
		sesion_rechazada.emit()


## Con el código bueno hay sesión y se decide qué lado vale. Con uno equivocado o vencido el
## jugador queda sin sesión y lo local no cambia.
func iniciar_sesion(correo: String, codigo: String) -> void:
	if not _activa:
		return
	var cuerpo := JSON.stringify({"type": "email", "email": correo, "token": codigo})
	var respuesta := await _pedir(HTTPClient.METHOD_POST, "/auth/v1/verify", cuerpo)
	var datos := _sesion_de(respuesta)
	if datos.is_empty():
		sesion_rechazada.emit()
		return
	datos[ArchivoDeSesion.CLAVE_DEL_EMAIL] = correo
	datos[ArchivoDeSesion.CLAVE_DE_LO_SIN_RESOLVER] = true
	_sesion.escribir(datos)
	sesion_iniciada.emit(correo)
	await _decidir_al_iniciar_sesion()


## La partida y los logros quedan en el dispositivo y la nube conserva su copia.
func cerrar_sesion() -> void:
	if not _activa:
		return
	_sesion.borrar()
	sesion_cerrada.emit()


## Borra de la nube el email, la partida y los logros, y deja lo del dispositivo.
func borrar_la_cuenta() -> void:
	if not hay_sesion():
		return
	var respuesta := await _pedir_con_acceso(
		HTTPClient.METHOD_POST, "/rest/v1/rpc/" + ConfiguracionDeLaNube.FUNCION_DE_BORRADO, "{}"
	)
	if not respuesta.exitosa():
		sincronizacion_fallida.emit()
		return
	_sesion.borrar()
	cuenta_borrada.emit()


## Con la sesión ya iniciada: baja, sube o borra lo que decide `SincronizacionDeLaNube.al_abrir`.
## Una decisión de inicio de sesión que quedó sin resolver se repite en vez de decidir de nuevo.
func al_abrir_el_juego() -> void:
	if not hay_sesion():
		return
	if _sesion.cargar()[ArchivoDeSesion.CLAVE_DE_LO_SIN_RESOLVER]:
		await _decidir_al_iniciar_sesion()
		return
	var lectura := await _leer_la_nube()
	if lectura == null or not await _unir_los_logros(lectura):
		sincronizacion_fallida.emit()
		return
	var accion := _permitida(
		SincronizacionDeLaNube.al_abrir(hay_pendiente(), _hay_partida_local(), lectura.estado),
		lectura
	)
	await _terminar(accion, lectura)


## La respuesta a la pregunta de conflicto: la partida local pisa la de la nube, o al revés.
func resolver_el_conflicto(conservar_la_local: bool) -> void:
	if not hay_sesion():
		return
	var lectura := await _leer_la_nube()
	if lectura == null:
		sincronizacion_fallida.emit()
		return
	var accion := SincronizacionDeLaNube.Accion.SUBIR
	if not conservar_la_local:
		accion = SincronizacionDeLaNube.Accion.BAJAR
	await _terminar(_permitida(accion, lectura), lectura)


## Con sesión, cada cierre que guarda sube la partida.
func subir_la_partida(datos: Dictionary) -> void:
	_encolar(func() -> bool: return await _escribir_la_fila({"partida": var_to_str(datos)}))


## Con sesión, todo borrado de la partida local borra también la de la nube.
func borrar_la_partida() -> void:
	_encolar(func() -> bool: return await _escribir_la_fila({"partida": null}))


## Con sesión, cada logro, pista o final nuevo sube. Se une con lo que la nube ya tiene: otro
## dispositivo pudo ganar algo mientras tanto.
func subir_los_logros(logros: Logros) -> void:
	_encolar(func() -> bool: return await _subir_los_logros(logros))


func _decidir_al_iniciar_sesion() -> void:
	var lectura := await _leer_la_nube()
	if lectura == null or not await _unir_los_logros(lectura):
		sincronizacion_fallida.emit()
		return
	var accion := _permitida(
		SincronizacionDeLaNube.al_iniciar_sesion(_hay_partida_local(), lectura.estado), lectura
	)
	await _terminar(accion, lectura)


## Ejecuta la acción y, si salió bien, deja la sesión sin nada pendiente. Preguntar no termina nada:
## la decisión sigue sin resolver hasta que el jugador elige.
func _terminar(accion: SincronizacionDeLaNube.Accion, lectura: Lectura) -> void:
	ultima_accion = accion
	var bajada_ilegible := (
		lectura.estado == SincronizacionDeLaNube.EstadoDeLaNube.FILA_CON_PARTIDA
		and lectura.partida == Lectura.Partida.ILEGIBLE
		and _baja(accion)
	)
	if bajada_ilegible or not await _ejecutar(accion, lectura):
		sincronizacion_fallida.emit()
		return
	if accion == SincronizacionDeLaNube.Accion.PREGUNTAR:
		return
	_marcar(false, false)
	sincronizado.emit()


func _ejecutar(accion: SincronizacionDeLaNube.Accion, lectura: Lectura) -> bool:
	match accion:
		SincronizacionDeLaNube.Accion.SUBIR:
			return await _escribir_la_fila({"partida": var_to_str(_guardado.cargar())})
		SincronizacionDeLaNube.Accion.BAJAR:
			return _guardado.escribir(lectura.datos_de_la_partida)
		SincronizacionDeLaNube.Accion.BORRAR_LA_NUBE:
			return await _escribir_la_fila({"partida": null})
		SincronizacionDeLaNube.Accion.BORRAR_LO_LOCAL:
			_guardado.borrar()
		SincronizacionDeLaNube.Accion.PREGUNTAR:
			conflicto_planteado.emit(
				_jornada_de(_guardado.cargar()), _jornada_de(lectura.datos_de_la_partida)
			)
	return true


## Una partida de una build más nueva no se carga ni se borra, de ningún lado. Una ilegible cuenta
## como una bajada fallida y la local queda como está.
func _permitida(
	accion: SincronizacionDeLaNube.Accion, lectura: Lectura
) -> SincronizacionDeLaNube.Accion:
	var nube_con_partida := lectura.estado == SincronizacionDeLaNube.EstadoDeLaNube.FILA_CON_PARTIDA
	if nube_con_partida and lectura.partida == Lectura.Partida.DE_OTRA_VERSION:
		return SincronizacionDeLaNube.Accion.NADA
	# Una partida local de una versión futura queda en disco: bajar la pisaría.
	if accion == SincronizacionDeLaNube.Accion.BAJAR and _local_de_otra_version():
		return SincronizacionDeLaNube.Accion.NADA
	return accion


func _baja(accion: SincronizacionDeLaNube.Accion) -> bool:
	return (
		accion == SincronizacionDeLaNube.Accion.BAJAR
		or accion == SincronizacionDeLaNube.Accion.PREGUNTAR
	)


func _hay_partida_local() -> bool:
	return not _guardado.cargar().is_empty()


func _local_de_otra_version() -> bool:
	return FileAccess.file_exists(_guardado.ruta) and not _hay_partida_local()


func _jornada_de(datos: Dictionary) -> int:
	return datos.get(PartidaSerializada.clave(PartidaSerializada.Campo.JORNADA), 0)


## Une los logros del dispositivo con los de la nube, y deja la unión en los dos lados.
func _unir_los_logros(lectura: Lectura) -> bool:
	var locales := _archivo_de_logros.cargar()
	var unidos := locales.unir(lectura.logros)
	if unidos.cantidad() > locales.cantidad():
		_archivo_de_logros.escribir(unidos)
	if unidos.cantidad() > lectura.logros.cantidad():
		return await _escribir_la_fila({"logros": unidos.datos()})
	return true


func _subir_los_logros(logros: Logros) -> bool:
	var lectura := await _leer_la_nube()
	if lectura == null:
		return false
	return await _escribir_la_fila({"logros": logros.unir(lectura.logros).datos()})


## Una fila por jugador: se escribe sólo lo que cambia y el resto queda como está.
func _escribir_la_fila(campos: Dictionary) -> bool:
	var datos := _sesion.cargar()
	var fila := {
		"jugador_id": datos[ArchivoDeSesion.CLAVE_DEL_JUGADOR],
		"actualizada": Time.get_datetime_string_from_unix_time(int(_ahora.call())) + "Z",
	}
	fila.merge(campos)
	var ruta := "/rest/v1/%s?on_conflict=jugador_id" % ConfiguracionDeLaNube.TABLA
	var respuesta := await _pedir_con_acceso(
		HTTPClient.METHOD_POST,
		ruta,
		JSON.stringify(fila),
		["Prefer: resolution=merge-duplicates,return=minimal"]
	)
	return respuesta.exitosa()


## `null` si la nube no contestó bien. Una fila sin partida y una sin fila son cosas distintas.
func _leer_la_nube() -> Lectura:
	var jugador: String = _sesion.cargar()[ArchivoDeSesion.CLAVE_DEL_JUGADOR]
	var ruta := (
		"/rest/v1/%s?select=partida,logros&jugador_id=eq.%s"
		% [ConfiguracionDeLaNube.TABLA, jugador]
	)
	var respuesta := await _pedir_con_acceso(HTTPClient.METHOD_GET, ruta)
	var filas: Variant = respuesta.datos()
	if filas is not Array:
		return null
	var lectura := Lectura.new()
	if (filas as Array).is_empty():
		return lectura
	if (filas as Array)[0] is not Dictionary:
		return null
	var fila: Dictionary = (filas as Array)[0]
	var logros: Variant = fila.get("logros")
	if logros is Dictionary:
		lectura.logros = Logros.desde(logros)
	var texto: Variant = fila.get("partida")
	if texto is String:
		lectura.estado = SincronizacionDeLaNube.EstadoDeLaNube.FILA_CON_PARTIDA
		_leer_la_partida(lectura, texto)
	else:
		lectura.estado = SincronizacionDeLaNube.EstadoDeLaNube.FILA_SIN_PARTIDA
	return lectura


func _leer_la_partida(lectura: Lectura, texto: String) -> void:
	var crudo: Variant = str_to_var(texto)
	if crudo is not Dictionary:
		lectura.partida = Lectura.Partida.ILEGIBLE
	elif not PartidaSerializada.legible(crudo):
		lectura.partida = Lectura.Partida.DE_OTRA_VERSION
	else:
		lectura.partida = Lectura.Partida.LEGIBLE
		lectura.datos_de_la_partida = PartidaSerializada.sanear(crudo)


## Los cambios se hacen de a uno: cada uno marca pendiente al encolarse, y la marca se limpia
## cuando la cola se vacía sin que ninguno haya fallado.
func _encolar(operacion: Callable) -> void:
	if not hay_sesion():
		return
	_marcar(true, null)
	_cola.append(operacion)
	if not _corriendo:
		_correr()


func _correr() -> void:
	_corriendo = true
	_fallo = false
	while not _cola.is_empty():
		var operacion: Callable = _cola.pop_front()
		if not await operacion.call():
			_fallo = true
	_corriendo = false
	if _fallo:
		sincronizacion_fallida.emit()
		return
	_marcar(false, null)
	sincronizado.emit()


## `sin_resolver` en `null` deja la marca como está. Sin sesión no escribe nada: el archivo es el
## de la sesión, y cerrarla lo borró.
func _marcar(pendiente: bool, sin_resolver: Variant) -> void:
	if not hay_sesion():
		return
	var datos := _sesion.cargar()
	datos[ArchivoDeSesion.CLAVE_DEL_PENDIENTE] = pendiente
	if sin_resolver is bool:
		datos[ArchivoDeSesion.CLAVE_DE_LO_SIN_RESOLVER] = sin_resolver
	_sesion.escribir(datos)


## Un pedido con la sesión del jugador, renovada si hace falta. Sin acceso no hay pedido.
func _pedir_con_acceso(
	metodo: HTTPClient.Method, ruta: String, cuerpo: String = "", extra: Array[String] = []
) -> RespuestaDeLaNube:
	var acceso := await _acceso()
	if acceso.is_empty():
		return RespuestaDeLaNube.fallida()
	var cabeceras := PackedStringArray(["Authorization: Bearer " + acceso])
	cabeceras.append_array(PackedStringArray(extra))
	return await _pedir(metodo, ruta, cuerpo, cabeceras)


func _pedir(
	metodo: HTTPClient.Method,
	ruta: String,
	cuerpo: String = "",
	extra: PackedStringArray = PackedStringArray()
) -> RespuestaDeLaNube:
	var cabeceras := PackedStringArray(
		["apikey: " + ConfiguracionDeLaNube.CLAVE_PUBLICA, "Content-Type: application/json"]
	)
	cabeceras.append_array(extra)
	return await _transporte.pedir(
		metodo, ConfiguracionDeLaNube.URL_DEL_PROYECTO + ruta, cabeceras, cuerpo
	)


## El acceso vigente. Si venció, se renueva; si no se puede renovar, el jugador queda sin sesión y
## lo local no cambia.
func _acceso() -> String:
	var datos := _sesion.cargar()
	var vencimiento: int = datos[ArchivoDeSesion.CLAVE_DEL_VENCIMIENTO]
	if vencimiento - int(_ahora.call()) > MARGEN_DE_RENOVACION:
		return datos[ArchivoDeSesion.CLAVE_DEL_ACCESO]
	var cuerpo := JSON.stringify({"refresh_token": datos[ArchivoDeSesion.CLAVE_DE_LA_RENOVACION]})
	var respuesta := await _pedir(
		HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=refresh_token", cuerpo
	)
	var renovada := _sesion_de(respuesta)
	if renovada.is_empty():
		_sesion.borrar()
		sesion_cerrada.emit()
		return ""
	renovada[ArchivoDeSesion.CLAVE_DEL_EMAIL] = datos[ArchivoDeSesion.CLAVE_DEL_EMAIL]
	renovada[ArchivoDeSesion.CLAVE_DEL_PENDIENTE] = datos[ArchivoDeSesion.CLAVE_DEL_PENDIENTE]
	renovada[ArchivoDeSesion.CLAVE_DE_LO_SIN_RESOLVER] = datos[
		ArchivoDeSesion.CLAVE_DE_LO_SIN_RESOLVER
	]
	_sesion.escribir(renovada)
	return renovada[ArchivoDeSesion.CLAVE_DEL_ACCESO]


## Lo que el archivo de sesión guarda de la respuesta de la nube, o vacío si no trae una sesión.
func _sesion_de(respuesta: RespuestaDeLaNube) -> Dictionary:
	var crudo: Variant = respuesta.datos()
	if crudo is not Dictionary:
		return {}
	var acceso: Variant = crudo.get("access_token")
	var renovacion: Variant = crudo.get("refresh_token")
	var duracion: Variant = crudo.get("expires_in")
	var usuario: Variant = crudo.get("user")
	if acceso is not String or renovacion is not String or usuario is not Dictionary:
		return {}
	var jugador: Variant = (usuario as Dictionary).get("id")
	if jugador is not String or not (duracion is float or duracion is int):
		return {}
	return (
		ArchivoDeSesion
		. sanear(
			{
				ArchivoDeSesion.CLAVE_DEL_JUGADOR: jugador,
				ArchivoDeSesion.CLAVE_DEL_ACCESO: acceso,
				ArchivoDeSesion.CLAVE_DE_LA_RENOVACION: renovacion,
				ArchivoDeSesion.CLAVE_DEL_VENCIMIENTO: int(_ahora.call()) + int(duracion),
			}
		)
	)
