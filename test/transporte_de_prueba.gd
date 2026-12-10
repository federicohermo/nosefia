## Una nube de mentira: contesta lo que el test le cargó y anota cada pedido.
## Ningún test toca la red.
##
## Sin una respuesta cargada para el pedido, contesta que no llegó, como un tiempo agotado.
extends TransporteDeLaNube

signal soltado

## Con `retiene`, cada pedido queda en vuelo hasta que el test llama a `soltar`.
var retiene := false
## Cada pedido que llegó: método, url, cuerpo y cabeceras.
var pedidos: Array[Dictionary] = []

var _respuestas: Array[Dictionary] = []


## La primera respuesta cargada cuyo método y cuyo fragmento de url coinciden es la que sale.
func responder(
	metodo: HTTPClient.Method, fragmento: String, codigo: int, cuerpo: String = ""
) -> void:
	_respuestas.append(
		{
			"metodo": metodo,
			"fragmento": fragmento,
			"respuesta": RespuestaDeLaNube.con(codigo, cuerpo)
		}
	)


func pedir(
	metodo: HTTPClient.Method, url: String, cabeceras: PackedStringArray, cuerpo: String = ""
) -> RespuestaDeLaNube:
	pedidos.append({"metodo": metodo, "url": url, "cuerpo": cuerpo, "cabeceras": cabeceras})
	if retiene:
		await soltado
	for cargada: Dictionary in _respuestas:
		if cargada["metodo"] == metodo and url.contains(cargada["fragmento"]):
			return cargada["respuesta"]
	return RespuestaDeLaNube.fallida()


func soltar() -> void:
	retiene = false
	soltado.emit()


## La nube cambió de humor: lo cargado antes deja de contestar.
func olvidar_las_respuestas() -> void:
	_respuestas.clear()


func cantidad(metodo: HTTPClient.Method, fragmento: String) -> int:
	var total := 0
	for pedido: Dictionary in pedidos:
		if pedido["metodo"] == metodo and (pedido["url"] as String).contains(fragmento):
			total += 1
	return total


## El cuerpo del `n`-ésimo pedido que coincide, ya leído.
func cuerpo_de(metodo: HTTPClient.Method, fragmento: String, n: int = 0) -> Dictionary:
	var vistos := 0
	for pedido: Dictionary in pedidos:
		if pedido["metodo"] == metodo and (pedido["url"] as String).contains(fragmento):
			if vistos == n:
				var leido: Variant = JSON.parse_string(pedido["cuerpo"])
				return leido if leido is Dictionary else {}
			vistos += 1
	return {}
