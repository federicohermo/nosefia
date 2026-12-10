## El único lugar que le habla a la red: un pedido HTTP y su respuesta. Los tests lo reemplazan
## por un doble, y ninguno toca la red.
##
## Tiene que estar en el árbol para pedir: cada pedido es un `HTTPRequest` hijo suyo.
class_name TransporteDeLaNube
extends Node

## En segundos. Un pedido que no contesta no deja colgado el menú ni el cierre de la jornada. El
## envío del correo, y una sincronización mientras la web carga el almacén, tardan.
const TIEMPO_MAXIMO := 15.0
## Los métodos que usa el traductor, para el aviso de una falla.
const NOMBRES_DE_METODO: Dictionary[int, String] = {
	HTTPClient.METHOD_GET: "GET",
	HTTPClient.METHOD_POST: "POST",
}
## Lo que de una respuesta de error se muestra: dice qué pasó y no lleva credenciales.
const CAMPOS_DEL_ERROR: Array[String] = ["code", "error_code", "msg", "message"]


## Nunca falla: lo que no llegó vuelve como una respuesta sin código. Cada falla deja un aviso en
## la consola, que en la web es la del navegador.
func pedir(
	metodo: HTTPClient.Method, url: String, cabeceras: PackedStringArray, cuerpo: String = ""
) -> RespuestaDeLaNube:
	var pedido := pedido_nuevo()
	add_child(pedido)
	if pedido.request(url, cabeceras, metodo, cuerpo) != OK:
		pedido.queue_free()
		push_warning(aviso_de_falla(metodo, url, HTTPRequest.RESULT_REQUEST_FAILED))
		return RespuestaDeLaNube.fallida()
	var resultado: Array = await pedido.request_completed
	pedido.queue_free()
	var llego: bool = resultado[0] == HTTPRequest.RESULT_SUCCESS
	var crudo: PackedByteArray = resultado[3]
	var texto := crudo.get_string_from_utf8()
	if not llego or resultado[1] >= 400:
		push_warning(aviso_de_falla(metodo, url, resultado[0], resultado[1], texto))
	if not llego:
		return RespuestaDeLaNube.fallida()
	return RespuestaDeLaNube.con(resultado[1], texto)


## El `HTTPRequest` de un pedido, ya configurado. Quien lo pide lo agrega al árbol.
func pedido_nuevo() -> HTTPRequest:
	var pedido := HTTPRequest.new()
	pedido.timeout = TIEMPO_MAXIMO
	# En la web el navegador ya entrega el cuerpo descomprimido, y la nube deja leer
	# `Content-Encoding`: con esto prendido, el motor lo descomprime de nuevo y el pedido falla.
	pedido.accept_gzip = false
	return pedido


## Qué se pidió y qué pasó. Sin cabeceras, sin la consulta de la url y sin el resto del cuerpo:
## ahí van la clave y los tokens.
static func aviso_de_falla(
	metodo: HTTPClient.Method, url: String, resultado: int, codigo: int = 0, cuerpo: String = ""
) -> String:
	var aviso := (
		"[nube] falló %s %s: resultado %d, HTTP %d"
		% [NOMBRES_DE_METODO.get(metodo, str(metodo)), url.get_slice("?", 0), resultado, codigo]
	)
	var lector := JSON.new()
	if lector.parse(cuerpo) != OK or lector.data is not Dictionary:
		return aviso
	var datos: Dictionary = lector.data
	for campo: String in CAMPOS_DEL_ERROR:
		if datos.has(campo):
			aviso += ", %s: %s" % [campo, datos[campo]]
	return aviso
