## El único lugar que le habla a la red: un pedido HTTP y su respuesta. Los tests lo reemplazan
## por un doble, y ninguno toca la red.
##
## Tiene que estar en el árbol para pedir: cada pedido es un `HTTPRequest` hijo suyo.
class_name TransporteDeLaNube
extends Node

## En segundos. Un pedido que no contesta no deja colgado el menú ni el cierre de la jornada.
const TIEMPO_MAXIMO := 8.0


## Nunca falla: lo que no llegó vuelve como una respuesta sin código.
func pedir(
	metodo: HTTPClient.Method, url: String, cabeceras: PackedStringArray, cuerpo: String = ""
) -> RespuestaDeLaNube:
	var pedido := HTTPRequest.new()
	pedido.timeout = TIEMPO_MAXIMO
	add_child(pedido)
	if pedido.request(url, cabeceras, metodo, cuerpo) != OK:
		pedido.queue_free()
		return RespuestaDeLaNube.fallida()
	var resultado: Array = await pedido.request_completed
	pedido.queue_free()
	if resultado[0] != HTTPRequest.RESULT_SUCCESS:
		return RespuestaDeLaNube.fallida()
	var crudo: PackedByteArray = resultado[3]
	return RespuestaDeLaNube.con(resultado[1], crudo.get_string_from_utf8())
