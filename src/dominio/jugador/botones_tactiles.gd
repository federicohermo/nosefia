## Qué gesto del mouse hace cada botón de acción del modo táctil: Agarrar/Soltar es el clic
## izquierdo, Interactuar el derecho y Examinar examina. Lo que el gesto hace, o si no hace nada,
## lo sigue contestando quien ya atiende al mouse.
class_name BotonesTactiles
extends RefCounted

enum Boton { AGARRAR, INTERACTUAR, EXAMINAR }
## Lo que dibuja un botón: la acción que ofrece.
enum Icono { CAJA, SOLTAR, METER, PUERTA, ENTREGAR, BALDE, GLOBO, MANO, SACAR, MOPA, OJO, VOLVER }

## El contrato de una interfaz que suspende el control y atiende los botones ella: el nodo entra al
## grupo y contesta con un método si la X de salida la cierra con el clic derecho, sin pasar por
## Esc, y con el otro si espera Agarrar/Soltar.
const GRUPO_CON_SALIDA := &"con_salida_tactil"
const METODO_OFRECE_SALIDA := &"ofrece_salida"
const METODO_OFRECE_AGARRAR := &"ofrece_agarrar"

## El ícono de cada línea que tiene uno propio. Con las demás, el botón muestra el de base.
const ICONOS: Dictionary[ReferenciaDeControles.Linea, Icono] = {
	ReferenciaDeControles.Linea.AGARRAR: Icono.CAJA,
	ReferenciaDeControles.Linea.DEJAR: Icono.SOLTAR,
	ReferenciaDeControles.Linea.METER_PRODUCTO: Icono.METER,
	ReferenciaDeControles.Linea.ABRIR: Icono.PUERTA,
	ReferenciaDeControles.Linea.CERRAR: Icono.PUERTA,
	ReferenciaDeControles.Linea.ENTREGAR: Icono.ENTREGAR,
	ReferenciaDeControles.Linea.LLENAR: Icono.BALDE,
	ReferenciaDeControles.Linea.VACIAR: Icono.BALDE,
	ReferenciaDeControles.Linea.VERTIR: Icono.BALDE,
	ReferenciaDeControles.Linea.MOJAR: Icono.BALDE,
	ReferenciaDeControles.Linea.HABLAR: Icono.GLOBO,
	ReferenciaDeControles.Linea.INTERACTUAR: Icono.MANO,
	ReferenciaDeControles.Linea.SACAR_PRODUCTO: Icono.SACAR,
	ReferenciaDeControles.Linea.LIMPIAR: Icono.MOPA,
	ReferenciaDeControles.Linea.EXAMINAR: Icono.OJO,
	ReferenciaDeControles.Linea.EXAMINAR_LA_MANO: Icono.OJO,
	ReferenciaDeControles.Linea.VOLVER: Icono.VOLVER,
}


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


## Con algo en la mano la referencia ofrece examinarlo, en cualquier mira.
static func con_algo_en_la_mano(lineas: Array[ReferenciaDeControles.Linea]) -> bool:
	return ReferenciaDeControles.Linea.EXAMINAR_LA_MANO in lineas


## El ícono de `boton` con estas líneas: el de la línea de su gesto. Sin una línea con ícono
## propio, el de base, que en Agarrar/Soltar depende de si hay algo en la mano.
static func icono(boton: Boton, lineas: Array[ReferenciaDeControles.Linea]) -> Icono:
	for linea in lineas:
		if ReferenciaDeControles.accion(linea) == accion(boton) and linea in ICONOS:
			return ICONOS[linea]
	match boton:
		Boton.AGARRAR:
			return Icono.SOLTAR if con_algo_en_la_mano(lineas) else Icono.CAJA
		Boton.INTERACTUAR:
			return Icono.MANO
		_:
			return Icono.OJO
