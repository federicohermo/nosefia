## Qué quiere decir un dedo que se apoyó, recorrió un trecho y se levantó.
class_name GestoDeDeslizamiento
extends RefCounted


## 1 si el dedo fue hacia la izquierda —lo que sigue—, -1 si fue hacia la derecha —lo anterior— y
## 0 si no es un deslizamiento. Sólo cuenta un gesto más horizontal que vertical que llega a
## `minimo`.
static func sentido(recorrido: Vector2, minimo: float) -> int:
	if absf(recorrido.x) < minimo or absf(recorrido.x) <= absf(recorrido.y):
		return 0
	return 1 if recorrido.x < 0.0 else -1
