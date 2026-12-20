## El orden circular de unas secciones numeradas desde 0: después de la última vuelve la primera, y
## antes de la primera está la última.
class_name RuedaDeSecciones
extends RefCounted


static func siguiente(actual: int, cantidad: int) -> int:
	return posmod(actual + 1, cantidad)


static func anterior(actual: int, cantidad: int) -> int:
	return posmod(actual - 1, cantidad)
