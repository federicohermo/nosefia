## La sesión: quién es el jugador en la nube y qué falta sincronizar. Vive aparte del guardado, de
## los logros y de las preferencias, y cerrar la sesión la borra entera.
##
## En la web vive en el almacenamiento de la pestaña: sobrevive a recargar la página y se pierde al
## cerrar la pestaña o el navegador, con sus marcas. Fuera de la web no hay cuenta, y la sesión es
## el archivo de `ruta`.
class_name ArchivoDeSesion
extends RefCounted

## Fuera de la web, la sesión. En la web, lo que dejó una versión anterior en el almacenamiento
## permanente: no inicia sesión y se borra.
const RUTA_DEL_USUARIO := "user://sesion.datos"
const CLAVE_DE_LA_PESTANA := "nosefia.sesion"

const CLAVE_DEL_EMAIL := "email"
const CLAVE_DEL_JUGADOR := "jugador"
const CLAVE_DEL_ACCESO := "acceso"
const CLAVE_DE_LA_RENOVACION := "renovacion"
## En segundos desde 1970: cuándo vence el acceso.
const CLAVE_DEL_VENCIMIENTO := "vencimiento"
## La partida cambió y la nube todavía no lo sabe.
const CLAVE_DEL_PENDIENTE := "pendiente"
## Lo mismo para los logros. Va aparte: subirlos no pone al día la partida.
const CLAVE_DE_LOS_LOGROS_PENDIENTES := "logros_pendientes"
## Iniciar sesión no terminó de decidir qué lado vale: falta que la nube conteste o que el jugador
## elija. Al recargar la página, la decisión se repite sin pisar nada.
const CLAVE_DE_LO_SIN_RESOLVER := "sin_resolver"
## En segundos desde 1970: cuándo se registró actividad por última vez.
const CLAVE_DE_ULTIMA_ACTIVIDAD := "ultima_actividad"

## El tipo de cada campo es el de su defecto.
const DEFECTOS: Dictionary[String, Variant] = {
	CLAVE_DEL_EMAIL: "",
	CLAVE_DEL_JUGADOR: "",
	CLAVE_DEL_ACCESO: "",
	CLAVE_DE_LA_RENOVACION: "",
	CLAVE_DEL_VENCIMIENTO: 0,
	CLAVE_DEL_PENDIENTE: false,
	CLAVE_DE_LOS_LOGROS_PENDIENTES: false,
	CLAVE_DE_LO_SIN_RESOLVER: false,
	CLAVE_DE_ULTIMA_ACTIVIDAD: 0,
}

## La corrida de tests la apunta a otra carpeta, igual que `Guardado`: las escenas arman su
## traductor solas, y la sesión del usuario no puede decidir un test ni ser pisada por uno.
static var ruta_por_defecto: String = RUTA_DEL_USUARIO

var ruta: String = ruta_por_defecto
var _almacen: AlmacenDeLaPestana = null


## Lo que dura lo que dura la pestaña. Esta base lo guarda en memoria.
class AlmacenDeLaPestana:
	extends RefCounted

	var _texto: String = ""

	## Vacío si no hay nada guardado.
	func leer() -> String:
		return _texto

	## Devuelve si quedó guardado.
	func escribir(texto: String) -> bool:
		_texto = texto
		return true

	func borrar() -> void:
		_texto = ""


## El almacenamiento de la pestaña del navegador. Un navegador que lo bloquea lanza un error al
## tocarlo: cada pedido lo atrapa, y entonces se lee vacío y no se escribe.
class AlmacenDelNavegador:
	extends AlmacenDeLaPestana

	const LECTURA := (
		'(() => { try { return window.sessionStorage.getItem(%s) || ""; }'
		+ ' catch (_e) { return ""; } })()'
	)
	const ESCRITURA := (
		"(() => { try { window.sessionStorage.setItem(%s, %s); return 1; }"
		+ " catch (_e) { return 0; } })()"
	)
	const BORRADO := "(() => { try { window.sessionStorage.removeItem(%s); } catch (_e) {} })()"

	static func script_de_lectura() -> String:
		return LECTURA % JSON.stringify(CLAVE_DE_LA_PESTANA)

	## El texto viaja como un literal de JSON, que también es uno de JavaScript.
	static func script_de_escritura(texto: String) -> String:
		return ESCRITURA % [JSON.stringify(CLAVE_DE_LA_PESTANA), JSON.stringify(texto)]

	static func script_de_borrado() -> String:
		return BORRADO % JSON.stringify(CLAVE_DE_LA_PESTANA)

	func leer() -> String:
		var leido: Variant = JavaScriptBridge.eval(script_de_lectura())
		return leido if leido is String else ""

	func escribir(texto: String) -> bool:
		# `eval` devuelve un booleano como número, y compararlo con `true` corta la función.
		return JavaScriptBridge.eval(script_de_escritura(texto)) == 1

	func borrar() -> void:
		JavaScriptBridge.eval(script_de_borrado())


## `almacen` es la pestaña donde vive la sesión. Sin uno, en la web es la del navegador y fuera de
## la web es el archivo de `ruta`.
func _init(almacen: AlmacenDeLaPestana = null) -> void:
	if almacen != null:
		_almacen = almacen
	elif OS.has_feature("web"):
		_almacen = AlmacenDelNavegador.new()


## Una sesión es el acceso y la renovación juntos: con uno solo no se puede hablar con la nube.
static func hay_sesion(datos: Dictionary) -> bool:
	var acceso: String = datos[CLAVE_DEL_ACCESO]
	var renovacion: String = datos[CLAVE_DE_LA_RENOVACION]
	var jugador: String = datos[CLAVE_DEL_JUGADOR]
	return not acceso.is_empty() and not renovacion.is_empty() and not jugador.is_empty()


## Completa lo que falta y reemplaza lo mal tipado con su defecto.
static func sanear(crudo: Dictionary) -> Dictionary:
	var saneado := {}
	for clave: String in DEFECTOS:
		var valor: Variant = crudo.get(clave)
		var defecto: Variant = DEFECTOS[clave]
		saneado[clave] = valor if typeof(valor) == typeof(defecto) else defecto
	saneado[CLAVE_DE_ULTIMA_ACTIVIDAD] = maxi(0, saneado[CLAVE_DE_ULTIMA_ACTIVIDAD])
	return saneado


## Devuelve si la escritura quedó guardada. Una que falla no interrumpe a nadie.
func escribir(datos: Dictionary) -> bool:
	var texto := var_to_str(sanear(datos))
	if _almacen != null:
		_borrar_el_archivo()
		return _almacen.escribir(texto)
	var archivo := FileAccess.open(ruta, FileAccess.WRITE)
	if archivo == null:
		return false
	return archivo.store_string(texto)


## Nunca falla: sin sesión guardada, o con una que no se puede leer, no hay sesión.
func cargar() -> Dictionary:
	if _almacen != null:
		_borrar_el_archivo()
		return _leida(_almacen.leer())
	if not FileAccess.file_exists(ruta):
		return sanear({})
	return _leida(FileAccess.get_file_as_string(ruta))


func borrar() -> void:
	_borrar_el_archivo()
	if _almacen != null:
		_almacen.borrar()


func _borrar_el_archivo() -> void:
	if FileAccess.file_exists(ruta):
		DirAccess.remove_absolute(ruta)


func _leida(texto: String) -> Dictionary:
	if texto.is_empty():
		return sanear({})
	var crudo: Variant = str_to_var(texto)
	if crudo is not Dictionary:
		return sanear({})
	return sanear(crudo)
