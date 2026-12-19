## La cámara que sigue a la forma de su pantalla. Cambia el campo vertical, que es el que leen
## quienes encuadran algo con esta cámara.
class_name CamaraSegunLaPantalla
extends Camera3D

var _de_la_escena: float


func _ready() -> void:
	_de_la_escena = fov
	get_viewport().size_changed.connect(_ajustar)
	_ajustar()


func _ajustar() -> void:
	fov = CampoDeVision.vertical(_de_la_escena, get_viewport().get_visible_rect().size)
