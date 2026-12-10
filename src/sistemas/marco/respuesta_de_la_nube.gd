## Lo que contestó la nube a un pedido: el código HTTP y el cuerpo. Un pedido que no llegó, un
## tiempo agotado y una respuesta ilegible valen lo mismo: no salió bien.
class_name RespuestaDeLaNube
extends RefCounted

## 0 es que nunca hubo respuesta: sin red, sin tiempo o sin pedido.
var codigo: int = 0
var cuerpo: String = ""


static func fallida() -> RespuestaDeLaNube:
	return RespuestaDeLaNube.new()


static func con(codigo_http: int, texto: String) -> RespuestaDeLaNube:
	var respuesta := RespuestaDeLaNube.new()
	respuesta.codigo = codigo_http
	respuesta.cuerpo = texto
	return respuesta


func exitosa() -> bool:
	return codigo >= 200 and codigo < 300


## La nube contestó que no acepta el pedido. Sin red, un error suyo o un límite de envíos no lo
## son: el mismo pedido puede salir bien más tarde.
func rechazada() -> bool:
	return codigo >= 400 and codigo < 500 and codigo != 429


## El cuerpo ya leído, o `null` si no se puede leer o la respuesta no salió bien.
func datos() -> Variant:
	if not exitosa():
		return null
	# `parse_string` imprime un error del motor con un texto ilegible; `parse` lo calla.
	var lector := JSON.new()
	if lector.parse(cuerpo) != OK:
		return null
	return lector.data
