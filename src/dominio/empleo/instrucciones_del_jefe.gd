class_name InstruccionesDelJefe
extends RefCounted

var _cantidad: int
var _paso_actual: int = 1
var _terminadas: bool = false


class Paso:
	extends RefCounted

	var fotos: Array[Mensaje] = []
	var textos: Array[Mensaje] = []


func _init(cantidad: int) -> void:
	_cantidad = cantidad


## Las jornadas de introducción y la primera completa abren con instrucciones; en las demás, la
## noche sale directa.
static func de_la_jornada(
	mensajes: Array[Mensaje], jornada: int, condiciones: Array[StringName] = []
) -> Array[Mensaje]:
	var propios: Array[Mensaje] = []
	if (
		jornada < ReglasDeLaPartida.PRIMERA_JORNADA
		or jornada > ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA
	):
		return propios
	for mensaje in mensajes:
		if (
			mensaje.jornada == jornada
			and mensaje.momento == Mensaje.Momento.APERTURA
			and mensaje.vale_para(condiciones)
		):
			propios.append(mensaje)
	return propios


static func pasos_de(mensajes: Array[Mensaje]) -> Array[Paso]:
	var pasos: Array[Paso] = []
	var indice := 0
	while indice < mensajes.size():
		var paso := Paso.new()
		var mensaje := mensajes[indice]
		if mensaje.foto != null and mensaje.texto.is_empty():
			while (
				indice < mensajes.size()
				and mensajes[indice].foto != null
				and mensajes[indice].texto.is_empty()
			):
				paso.fotos.append(mensajes[indice])
				indice += 1
			if indice < mensajes.size():
				paso.textos.append(mensajes[indice])
		else:
			paso.textos.append(mensaje)
		pasos.append(paso)
		indice += 1
	return pasos


func paso_actual() -> int:
	return _paso_actual


func avanzar() -> void:
	if _terminadas:
		return
	if en_el_ultimo():
		_terminadas = true
	else:
		_paso_actual += 1


func volver() -> bool:
	if _terminadas or not se_puede_volver():
		return false
	_paso_actual -= 1
	return true


func se_puede_volver() -> bool:
	return _paso_actual > 1


func en_el_ultimo() -> bool:
	return _paso_actual == _cantidad


## Qué hace un dedo que recorrió `recorrido` sobre el texto: 1 avanza, -1 vuelve y 0 nada. Sólo
## cuenta un gesto más horizontal que vertical que llega a `minimo`. Desde la última pantalla no
## avanza: el pedido empieza con «OK».
func sentido_del_gesto(recorrido: Vector2, minimo: float) -> int:
	if absf(recorrido.x) < minimo or absf(recorrido.x) <= absf(recorrido.y):
		return 0
	if recorrido.x < 0.0:
		return 0 if en_el_ultimo() else 1
	return -1 if se_puede_volver() else 0


func terminadas() -> bool:
	return _terminadas
