## Qué opciones muestra el menú de inicio, en qué orden, y cuáles se pueden elegir.
class_name MenuDeInicio
extends RefCounted

enum Opcion { NUEVO_JUEGO, CONTINUAR, CONFIGURACIONES, LOGROS, SALIR, SESION }
enum Aviso { NINGUNO, SINCRONIZANDO, PENDIENTES }

const TEXTO_DE_INICIAR_SESION := "INICIAR SESIÓN"
const TEXTO_DE_CERRAR_SESION := "CERRAR SESIÓN"

const HABILITADAS: Array[Opcion] = [
	Opcion.CONFIGURACIONES, Opcion.LOGROS, Opcion.SALIR, Opcion.SESION
]

## Lo que dice la opción de sesión. La escena lo asigna cuando la cuenta cambia.
var hay_sesion: bool = false
## Mientras la nube se compara con el dispositivo, empezar o seguir una partida la pisaría.
var sincronizando: bool = false
## Cambia cuando la nube baja o borra la partida del dispositivo.
var hay_guardado: bool
## Lo local cambió y la nube todavía no lo sabe.
var hay_cambios_pendientes: bool = false

var _es_web: bool


## En la web no se ofrece salir: la página no puede cerrar su pestaña.
func _init(es_web: bool, hay_guardado: bool = false) -> void:
	_es_web = es_web
	self.hay_guardado = hay_guardado


func opciones() -> Array[Opcion]:
	var todas: Array[Opcion] = [
		Opcion.CONTINUAR,
		Opcion.NUEVO_JUEGO,
		Opcion.LOGROS,
	]
	# Sólo la web tiene cuenta, y su página no puede cerrar la pestaña.
	if _es_web:
		todas.append(Opcion.SESION)
	todas.append(Opcion.CONFIGURACIONES)
	if not _es_web:
		todas.append(Opcion.SALIR)
	return todas


func texto_de_la_sesion() -> String:
	return TEXTO_DE_CERRAR_SESION if hay_sesion else TEXTO_DE_INICIAR_SESION


## Qué aviso corresponde mostrar abajo a la izquierda del menú.
func aviso() -> Aviso:
	if sincronizando:
		return Aviso.SINCRONIZANDO
	if hay_sesion and hay_cambios_pendientes:
		return Aviso.PENDIENTES
	return Aviso.NINGUNO


## El aviso chico de que hay cambios sin subir. Sin cuenta no hay a dónde subirlos.
func muestra_el_aviso() -> bool:
	return hay_sesion and hay_cambios_pendientes


func habilitada(opcion: Opcion) -> bool:
	if opcion == Opcion.CONTINUAR:
		return hay_guardado and not sincronizando
	if opcion == Opcion.NUEVO_JUEGO:
		return not sincronizando
	return HABILITADAS.has(opcion)
