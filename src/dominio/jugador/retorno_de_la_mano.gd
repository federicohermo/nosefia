## Cuánto de lo que contesta el brazo se aplica en un cuadro.
##
## El `SpringArm3D` del jugador contesta a qué distancia hay lugar para lo que se lleva, y esa
## respuesta salta de golpe: pasar por la esquina de un mueble la manda al mínimo y la devuelve
## al máximo en dos cuadros. Seguirla al pie se ve como una ráfaga. Acá se decide cuánto se
## recorre por vez.
##
## **La ida y la vuelta no son simétricas, y es deliberado.** Meter la mano contra el cuerpo es
## instantáneo, porque suavizarlo dejaría lo que se lleva adentro de la madera justo el rato que
## dura el suavizado — que es el problema que el brazo existe para tapar. Lo que se suaviza es
## sacarla, donde no hay nada que atravesar.
##
## Es estático y no guarda estado: el largo de cada mano vive en quien la mueve. Guardarlo acá
## obligaría a una instancia por brazo y a acordarse de limpiarla.
class_name RetornoDeLaMano
extends RefCounted

## Cuánto tarda la vuelta en recorrer dos tercios de lo que le falta, en segundos.
const TIEMPO_DE_VUELTA := 0.12


## El largo del brazo para el cuadro que viene.
##
## `delta` entra como parámetro y no se lee del motor, que es lo que hace que esto se pueda
## probar sin levantar una escena. Y entra en la exponencial en vez de multiplicar un paso fijo:
## sin eso la mano volvería al doble de velocidad a 120 cuadros por segundo que a 60.
static func siguiente(actual: float, libre: float, delta: float) -> float:
	# Un `0.0` no es «no hay lugar»: es que el brazo todavía no barrió. Está medido de los dos
	# lados —el barrido solapado se descarta y devuelve el largo entero, y el brazo contesta
	# cero hasta el primer cuadro de física—, así que el cero sólo puede ser eso.
	if libre <= 0.0:
		return actual
	if libre <= actual:
		return libre
	return lerpf(actual, libre, peso(delta))


## Variante para la caja donde `0.0` es un largo válido y `delta < 0.0` coloca de inmediato.
static func siguiente_acotado(actual: float, libre: float, delta: float) -> float:
	var objetivo := maxf(libre, 0.0)
	if delta < 0.0 or objetivo <= actual:
		return objetivo
	return lerpf(actual, objetivo, peso(delta))


## Factor de interpolación exponencial independiente del `delta`.
static func peso(delta: float, tiempo: float = TIEMPO_DE_VUELTA) -> float:
	if delta < 0.0 or tiempo <= 0.0:
		return 1.0
	if delta == 0.0:
		return 0.0
	return 1.0 - exp(-delta / tiempo)


## Acerca una posición hacia su destino con suavizado exponencial independiente del `delta`.
static func acercar(
	actual: Vector3, destino: Vector3, delta: float, tiempo: float = TIEMPO_DE_VUELTA
) -> Vector3:
	return actual.lerp(destino, peso(delta, tiempo))
