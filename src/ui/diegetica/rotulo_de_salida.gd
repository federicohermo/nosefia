## El texto de salida de una pantalla según el modo de entrada. En modo táctil se esconde: se sale
## con la X de arriba a la izquierda.
class_name RotuloDeSalida
extends Node

var _rotulo: Label
var _tactil: bool = false


static func poner_en(rotulo: Label) -> void:
	var cambio := RotuloDeSalida.new()
	cambio._rotulo = rotulo
	rotulo.add_child(cambio)


func _process(_delta: float) -> void:
	var tactil := DetectorDeModoDeEntrada.tactil_en_pantalla()
	if tactil != _tactil:
		_tactil = tactil
		_rotulo.visible = not tactil
