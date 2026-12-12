## Qué gesto del mouse hace cada botón de acción del modo táctil: la caja es el clic izquierdo, la
## mano el derecho y el ojo examina. Lo que el gesto hace, o si no hace nada, lo sigue contestando
## quien ya atiende al mouse.
class_name BotonesTactiles
extends RefCounted

enum Boton { AGARRAR, INTERACTUAR, EXAMINAR }

## El contrato de una interfaz que la X de salida cierra con el clic derecho, sin pasar por Esc:
## el nodo entra al grupo y contesta con ese método si ahora se puede salir.
const GRUPO_CON_SALIDA := &"con_salida_tactil"
const METODO_OFRECE_SALIDA := &"ofrece_salida"


static func accion(boton: Boton) -> StringName:
	var acciones: Dictionary[Boton, StringName] = {
		Boton.AGARRAR: ReglasDeLosObjetos.ACCION_AGARRAR,
		Boton.INTERACTUAR: ReglasDelJugador.ACCION_USAR,
		Boton.EXAMINAR: ReglasDeLosObjetos.ACCION_EXAMINAR,
	}
	return acciones[boton]


## Un botón ofrece algo si la referencia nombra un gesto suyo. Sin esa línea se ve atenuado.
static func ofrece(boton: Boton, lineas: Array[ReferenciaDeControles.Linea]) -> bool:
	for linea in lineas:
		if ReferenciaDeControles.accion(linea) == accion(boton):
			return true
	return false


## Con algo en la mano la referencia ofrece examinarlo, en cualquier mira.
static func con_algo_en_la_mano(lineas: Array[ReferenciaDeControles.Linea]) -> bool:
	return ReferenciaDeControles.Linea.EXAMINAR_LA_MANO in lineas
