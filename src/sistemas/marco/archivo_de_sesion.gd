## El archivo de la sesión: quién es el jugador en la nube y qué falta sincronizar. Vive aparte del
## guardado, de los logros y de las preferencias, y cerrar la sesión lo borra entero.
##
## Una marca de pendiente que sobrevive a cerrar la pestaña es la que hace que el cambio llegue.
class_name ArchivoDeSesion
extends RefCounted

## En la web, `user://` es el almacenamiento del navegador: sobrevive a recargar la página.
const RUTA_DEL_USUARIO := "user://sesion.datos"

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
## elija. Al abrir de nuevo, la decisión se repite sin pisar nada.
const CLAVE_DE_LO_SIN_RESOLVER := "sin_resolver"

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
}

## La corrida de tests la apunta a otra carpeta, igual que `Guardado`: las escenas arman su
## traductor solas, y la sesión del usuario no puede decidir un test ni ser pisada por uno.
static var ruta_por_defecto: String = RUTA_DEL_USUARIO

var ruta: String = ruta_por_defecto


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
	return saneado


## Devuelve si la escritura llegó al disco. Una que falla no interrumpe a nadie.
func escribir(datos: Dictionary) -> bool:
	var archivo := FileAccess.open(ruta, FileAccess.WRITE)
	if archivo == null:
		return false
	return archivo.store_string(var_to_str(sanear(datos)))


## Nunca falla: sin archivo, o con uno que no se puede leer, no hay sesión.
func cargar() -> Dictionary:
	if not FileAccess.file_exists(ruta):
		return sanear({})
	var crudo: Variant = str_to_var(FileAccess.get_file_as_string(ruta))
	if crudo is not Dictionary:
		return sanear({})
	return sanear(crudo)


func borrar() -> void:
	if FileAccess.file_exists(ruta):
		DirAccess.remove_absolute(ruta)
