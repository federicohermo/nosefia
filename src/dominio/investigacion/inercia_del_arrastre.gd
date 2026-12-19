## La inercia del arrastre del celular: con qué velocidad suelta el dedo y cómo se frena.
##
## Las distancias van en las unidades del teléfono, y el tiempo entra como parámetro.
class_name InerciaDelArrastre
extends RefCounted

const VELOCIDAD_MAXIMA := 2000.0
## Con la velocidad máxima, el contenido queda quieto en 0,4 segundos.
const FRENADO := 5000.0
## Lo que el dedo recorrió en este último rato es la velocidad con la que suelta: un dedo que se
## quedó quieto antes de levantarse no deja nada.
const VENTANA := 0.1

## El instante en `x` y el desplazamiento en `y`.
var _recorrido: Array[Vector2] = []
var _velocidad := 0.0


func anotar(desplazamiento: float, instante: float) -> void:
	_recorrido.append(Vector2(instante, desplazamiento))


func soltar(instante: float) -> void:
	var total := 0.0
	for muestra: Vector2 in _recorrido:
		if instante - muestra.x < VENTANA:
			total += muestra.y
	_recorrido.clear()
	_velocidad = clampf(total / VENTANA, -VELOCIDAD_MAXIMA, VELOCIDAD_MAXIMA)


## Cuánto se mueve el contenido en estos `segundos`.
func avanzar(segundos: float) -> float:
	var paso := minf(segundos, absf(_velocidad) / FRENADO)
	var despues := move_toward(_velocidad, 0.0, FRENADO * paso)
	var recorrido := (_velocidad + despues) / 2.0 * paso
	_velocidad = despues
	return recorrido


func en_curso() -> bool:
	return not is_zero_approx(_velocidad)


func detener() -> void:
	_velocidad = 0.0
	_recorrido.clear()
