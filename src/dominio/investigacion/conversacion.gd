## Una conversación de los chats: con quién es y qué se dijo.
##
## **Es el guión y es inmutable.** Qué está leído NO vive acá: vive en `Bandeja`, que nunca se
## guarda. Está medido que dos `load()` del mismo `.tres` devuelven **la misma instancia**, así
## que una marca de leído adentro del recurso sobreviviría a la partida entera — el jugador
## empezaría la noche dos con todo leído, sin un solo error.
##
## Es un `Resource` y no un `RefCounted` porque cada conversación se escribe a mano en un `.tres`
## de esta carpeta: agregar contenido investigativo es poner un archivo, sin tocar código.
##
## El `load()` de `de()` no rompe la pureza de la capa: se ejerce headless, sin escena y sin
## frame, que es la propiedad de la que cuelga todo lo demás. Lo que sí está prohibido acá —y lo
## verifica el gate— es **escribir** al disco.
class_name Conversacion
extends Resource

## Identidades admitidas por la bandeja. Sólo las que tienen guion documentado se registran
## en ARCHIVOS: declarar una identidad no autoriza a inventarle mensajes.
enum Interlocutor {
	JEFE,
	PROVEEDOR,
	DESCONOCIDO,
	YASMIN,
	NOTAS,
	EL_SEBA,
	SUKO_YANEZ,
	LUCAS_ORTEGA,
	FLAVIO_BALBIN,
	MYRIAM_MELANO
}

const CARPETA := "res://src/dominio/investigacion/"

## Guiones documentados en Notion. La primera jornada sólo tiene el chat de Enrique; el del
## proveedor llega en la jornada 6, sin mensajes previos. Desconocido se retiró porque sus textos
## no provenían del diseño.
const ARCHIVOS := {
	Interlocutor.JEFE: "conversacion_con_el_jefe.tres",
	Interlocutor.PROVEEDOR: "conversacion_con_el_proveedor.tres",
	Interlocutor.YASMIN: "conversacion_con_yasmin.tres",
	Interlocutor.NOTAS: "conversacion_de_notas.tres",
}

static var _cache: Dictionary[Interlocutor, Conversacion] = {}

@export var imagen: Texture2D = null

@export var interlocutor: Interlocutor = Interlocutor.JEFE

## Cómo lo lee el jugador en la lista. Va en el recurso y no en la pantalla: los nombres son
## contenido, y escritos en `ui/` se cambiarían en dos lados.
@export var nombre: String = ""
@export var rol: String = ""

@export var mensajes: Array[Mensaje] = []

## Se lista en el menú aunque todavía no tenga ningún mensaje: es el chat donde el jugador escribe
## primero.
@export var abre_sin_mensajes: bool = false

## Ofrece «Hacer pedido»: el chat del proveedor, donde el jugador escribe la lista de lo que falta.
@export var ofrece_pedido: bool = false
@export var jornada_de_menu: int = 1


## La conversación de ese interlocutor, o `null`.
##
## Un valor del enum sin archivo devuelve `null` en vez de indexar y reventar, y es la misma forma
## que `Catalogo.de()`: con `null` el rojo lo produce una aserción, mientras que un error del
## motor gdUnit4 lo cuenta como *error* y deja el archivo diciendo `PASSED`.
##
## Se usa `load()` y no `preload()` justamente por eso: un `preload` de un archivo que falta es un
## error de parseo, y una suite que no parsea **se descarta en silencio** con exit code 0.
static func de(quien: Interlocutor) -> Conversacion:
	if not ARCHIVOS.has(quien):
		return null
	if not _cache.has(quien):
		_cache[quien] = load(CARPETA + ARCHIVOS[quien]) as Conversacion
	return _cache[quien]


## Todas las conversaciones documentadas, en el orden del catálogo.
##
## Saltea la que falta para no meter un `null` en la lista que después recorre la pantalla: así la
## ausencia se lee como una conversación que no está y el conteo del test se pone en rojo
## afirmando, en vez de romperse al desreferenciar.
static func desde_disco() -> Array[Conversacion]:
	var todas: Array[Conversacion] = []
	for quien: Interlocutor in ARCHIVOS:
		var una := de(quien)
		if una == null:
			continue
		todas.append(una)
	return todas
