## Qué diseño le toca a una pantalla. Es la única decisión: lee la orientación y, si la pantalla
## no es vertical, si el juego está en modo táctil. Ninguna pantalla decide el suyo.
##
## El vertical y el apaisado táctil son el **diseño táctil**: comparten el diseño y la escala, que
## mide en puntos de la pantalla.
class_name DisenoDeLaPantalla
extends RefCounted

enum Diseno { VERTICAL, APAISADO_TACTIL, APAISADO_DE_ESCRITORIO }


## Una pantalla cuadrada cuenta como apaisada. Una que no mide nada, también.
static func de(pantalla: Vector2, tactil: bool) -> Diseno:
	if pantalla.x > 0.0 and pantalla.x < pantalla.y:
		return Diseno.VERTICAL
	if pantalla.x > 0.0 and pantalla.y > 0.0 and tactil:
		return Diseno.APAISADO_TACTIL
	return Diseno.APAISADO_DE_ESCRITORIO


static func es_tactil(diseno: Diseno) -> bool:
	return diseno != Diseno.APAISADO_DE_ESCRITORIO
