## Qué hace el juego con la partida cuando hay una cuenta: subirla, bajarla, borrar una de las dos
## copias o preguntar. Decide por el estado de los dos lados; no habla con la red ni toca el disco.
##
## La nube tiene tres estados y no dos: «sin fila» y «fila sin partida» deciden distinto al abrir.
class_name SincronizacionDeLaNube
extends RefCounted

enum Accion { NADA, SUBIR, BAJAR, BORRAR_LA_NUBE, BORRAR_LO_LOCAL, PREGUNTAR }

enum EstadoDeLaNube { SIN_FILA, FILA_SIN_PARTIDA, FILA_CON_PARTIDA }


## Qué hacer en el momento de iniciar sesión. Con la misma partida en los dos lados no hay nada que
## preguntar.
static func al_iniciar_sesion(
	hay_partida_local: bool, nube: EstadoDeLaNube, misma_partida_en_ambos: bool = false
) -> Accion:
	var nube_con_partida := nube == EstadoDeLaNube.FILA_CON_PARTIDA
	if hay_partida_local:
		if not nube_con_partida:
			return Accion.SUBIR
		return Accion.NADA if misma_partida_en_ambos else Accion.PREGUNTAR
	return Accion.BAJAR if nube_con_partida else Accion.NADA


## Qué hacer cuando el juego abre con la sesión ya iniciada. Con cambios pendientes manda el
## dispositivo: la nube todavía no sabe lo que pasó acá.
static func al_abrir(hay_pendiente: bool, hay_partida_local: bool, nube: EstadoDeLaNube) -> Accion:
	var nube_con_partida := nube == EstadoDeLaNube.FILA_CON_PARTIDA
	if hay_pendiente:
		if hay_partida_local:
			return Accion.SUBIR
		return Accion.BORRAR_LA_NUBE if nube_con_partida else Accion.NADA
	if hay_partida_local:
		match nube:
			EstadoDeLaNube.SIN_FILA:
				return Accion.SUBIR
			EstadoDeLaNube.FILA_SIN_PARTIDA:
				return Accion.BORRAR_LO_LOCAL
		return Accion.BAJAR
	return Accion.BAJAR if nube_con_partida else Accion.NADA


## Dos partidas son la misma cuando coincide todo lo que guardan, sin mirar cuándo se escribieron.
## Sanear completa lo que falta con su defecto y descarta lo que la partida no guarda.
static func misma_partida(local: Dictionary, nube: Dictionary) -> bool:
	if local.is_empty() or nube.is_empty():
		return false
	return PartidaSerializada.sanear(local) == PartidaSerializada.sanear(nube)
