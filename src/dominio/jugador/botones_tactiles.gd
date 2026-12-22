## Qué gesto del mouse hace cada botón de acción del modo táctil: Agarrar/Soltar es el clic
## izquierdo, Interactuar el derecho y Examinar examina. Lo que el gesto hace, o si no hace nada,
## lo sigue contestando quien ya atiende al mouse.
class_name BotonesTactiles
extends RefCounted

enum Boton { AGARRAR, INTERACTUAR, EXAMINAR }
## Lo que dibuja un botón: la acción que ofrece.
enum Icono {
	CAJA, PRODUCTO, TICKET, BOLSA, BALDE, MOPA, PUERTA, LECTOR, GLOBO, ENTREGAR, MANO, OJO, VOLVER
}

## El contrato de una interfaz que suspende el control y atiende los botones ella: el nodo entra al
## grupo y contesta con un método si la X de salida la cierra con el clic derecho, sin pasar por
## Esc, y con el otro si espera Agarrar/Soltar.
const GRUPO_CON_SALIDA := &"con_salida_tactil"
const METODO_OFRECE_SALIDA := &"ofrece_salida"
const METODO_OFRECE_AGARRAR := &"ofrece_agarrar"

## El ícono de cada familia. Las que no tienen un dibujo propio comparten la mano.
const ICONOS: Dictionary[ReferenciaDeControles.Familia, Icono] = {
	ReferenciaDeControles.Familia.NINGUNA: Icono.MANO,
	ReferenciaDeControles.Familia.OTRO: Icono.MANO,
	ReferenciaDeControles.Familia.APARATO: Icono.MANO,
	ReferenciaDeControles.Familia.BALDE: Icono.BALDE,
	ReferenciaDeControles.Familia.MOPA: Icono.MOPA,
	ReferenciaDeControles.Familia.CAJA: Icono.CAJA,
	ReferenciaDeControles.Familia.PRODUCTO: Icono.PRODUCTO,
	ReferenciaDeControles.Familia.PAPEL: Icono.TICKET,
	ReferenciaDeControles.Familia.BOLSA: Icono.BOLSA,
	ReferenciaDeControles.Familia.PERSONA: Icono.GLOBO,
	ReferenciaDeControles.Familia.PUERTA: Icono.PUERTA,
	ReferenciaDeControles.Familia.LECTOR: Icono.LECTOR,
}

## Las líneas cuyo objeto es lo que se lleva, y las que tratan de un producto.
const USAN_LA_MANO: Array[ReferenciaDeControles.Linea] = [
	ReferenciaDeControles.Linea.DEJAR,
	ReferenciaDeControles.Linea.LLENAR,
	ReferenciaDeControles.Linea.VACIAR,
	ReferenciaDeControles.Linea.MOJAR,
	ReferenciaDeControles.Linea.MOJAR_PRIMARIO,
	ReferenciaDeControles.Linea.METER,
	ReferenciaDeControles.Linea.LIMPIAR,
]
const USAN_UN_PRODUCTO: Array[ReferenciaDeControles.Linea] = [
	ReferenciaDeControles.Linea.SACAR_PRODUCTO,
	ReferenciaDeControles.Linea.METER_PRODUCTO,
]
## Lo fijo que se acciona: el clic es sobre eso aunque la mano lleve algo.
const SE_ACCIONAN: Array[ReferenciaDeControles.Familia] = [
	ReferenciaDeControles.Familia.APARATO,
	ReferenciaDeControles.Familia.PUERTA,
	ReferenciaDeControles.Familia.LECTOR,
]


static func accion(boton: Boton) -> StringName:
	var acciones: Dictionary[Boton, StringName] = {
		Boton.AGARRAR: ReglasDeLosObjetos.ACCION_AGARRAR,
		Boton.INTERACTUAR: ReglasDelJugador.ACCION_USAR,
		Boton.EXAMINAR: ReglasDeLosObjetos.ACCION_EXAMINAR,
	}
	return acciones[boton]


## Un botón ofrece algo si la referencia nombra un gesto suyo. Sin esa línea no se ve.
static func ofrece(boton: Boton, lineas: Array[ReferenciaDeControles.Linea]) -> bool:
	for linea in lineas:
		if ReferenciaDeControles.accion(linea) == accion(boton):
			return true
	return false


## El ícono dice el objeto de la acción y no su verbo. `mano` es la familia de lo que se lleva y
## `mira` la de lo que se mira. Sin línea de su gesto, el botón habla de lo mirado.
static func icono(
	boton: Boton,
	lineas: Array[ReferenciaDeControles.Linea],
	mano: ReferenciaDeControles.Familia = ReferenciaDeControles.Familia.NINGUNA,
	mira: ReferenciaDeControles.Familia = ReferenciaDeControles.Familia.NINGUNA
) -> Icono:
	if boton == Boton.EXAMINAR:
		return Icono.VOLVER if ReferenciaDeControles.Linea.VOLVER in lineas else Icono.OJO
	var linea := _linea_de(boton, lineas)
	if linea == ReferenciaDeControles.Linea.ENTREGAR:
		return Icono.ENTREGAR
	return ICONOS[_familia_de_la_accion(linea, mano, mira)]


static func _linea_de(
	boton: Boton, lineas: Array[ReferenciaDeControles.Linea]
) -> ReferenciaDeControles.Linea:
	for linea in lineas:
		if ReferenciaDeControles.accion(linea) == accion(boton):
			return linea
	return ReferenciaDeControles.Linea.NINGUNA


## De qué lado está el objeto que la acción usa. Tirar usa lo de la mano, salvo que el clic sea
## sobre algo fijo que se acciona con la mano llena o vacía.
static func _familia_de_la_accion(
	linea: ReferenciaDeControles.Linea,
	mano: ReferenciaDeControles.Familia,
	mira: ReferenciaDeControles.Familia
) -> ReferenciaDeControles.Familia:
	if linea in USAN_LA_MANO:
		return mano
	if linea in USAN_UN_PRODUCTO:
		return ReferenciaDeControles.Familia.PRODUCTO
	var tira := linea == ReferenciaDeControles.Linea.INTERACTUAR_PRIMARIO
	if tira and mano != ReferenciaDeControles.Familia.NINGUNA and mira not in SE_ACCIONAN:
		return mano
	return mira
