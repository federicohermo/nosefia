## La opacidad de un control táctil que entra, sale o brilla: sube hacia 1 mientras se lo ofrece y
## baja hacia 0 cuando no, a un ritmo por sentido.
class_name FundidoDeControl
extends RefCounted

var _segundos_de_entrada: float
var _segundos_de_salida: float
var _opacidad := 0.0


## Una duración nula es el salto: entra o sale en el mismo cuadro.
func _init(segundos_de_entrada: float, segundos_de_salida: float) -> void:
	_segundos_de_entrada = segundos_de_entrada
	_segundos_de_salida = segundos_de_salida


func avanzar(segundos: float, hacia_visible: bool) -> void:
	var duracion := _segundos_de_entrada if hacia_visible else _segundos_de_salida
	var paso := 1.0 if duracion <= 0.0 else segundos / duracion
	_opacidad = clampf(_opacidad + (paso if hacia_visible else -paso), 0.0, 1.0)


## Un toque que entra y sale en el mismo cuadro tiene que dejar su brillo igual.
func llenar() -> void:
	_opacidad = 1.0


## Lo que se tapó entero vuelve a entrar desde la transparencia.
func vaciar() -> void:
	_opacidad = 0.0


func opacidad() -> float:
	return _opacidad


## Se dibuja mientras no es del todo transparente, aunque ya no se lo ofrezca.
func esta_visible() -> bool:
	return _opacidad > 0.0
