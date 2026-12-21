## Cuándo se juega con el dedo: lo elige el jugador, o lo decide el último dispositivo que usó.
class_name ModoDeEntrada
extends RefCounted

enum Modo { AUTOMATICO, TACTIL, TECLADO_Y_MOUSE }

## En el orden en que se eligen.
const MODOS: Array[Modo] = [Modo.AUTOMATICO, Modo.TACTIL, Modo.TECLADO_Y_MOUSE]

## Lo que viaja al archivo. Es texto y no el número del `enum`: reordenarlo no puede cambiar qué
## modo se lee.
const CLAVES: Dictionary[Modo, String] = {
	Modo.AUTOMATICO: "automatico",
	Modo.TACTIL: "tactil",
	Modo.TECLADO_Y_MOUSE: "teclado_y_mouse",
}


static func tactil_activo(preferido: Modo, ultimo_toque_es_mas_reciente: bool) -> bool:
	if preferido == Modo.AUTOMATICO:
		return ultimo_toque_es_mas_reciente
	return preferido == Modo.TACTIL


## El modo que está `pasos` lugares más adelante, o más atrás si son negativos. Da la vuelta.
static func siguiente(modo: Modo, pasos: int) -> Modo:
	return MODOS[posmod(MODOS.find(modo) + pasos, MODOS.size())]


static func clave(modo: Modo) -> String:
	return CLAVES[modo]


## El modo de una clave leída del archivo. Lo que no es una de las tres es automático.
static func desde(leido: Variant) -> Modo:
	if typeof(leido) == TYPE_STRING:
		for modo: Modo in MODOS:
			if CLAVES[modo] == leido:
				return modo
	return Modo.AUTOMATICO
