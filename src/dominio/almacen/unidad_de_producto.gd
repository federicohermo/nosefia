## Una unidad reservada del depósito que se puede llevar y examinar.
class_name UnidadDeProducto
extends ObjetoDelAlmacen

var producto: Producto
## Si salió directo de una caja del depósito (temperatura ambiente) en vez de la heladera/góndola.
var del_deposito: bool = false


## `vencida` la marca como la declaran las jornadas que traen productos vencidos.
func _init(un_producto: Producto = null, vencida: bool = false, de_deposito: bool = false) -> void:
	producto = un_producto
	vencido = vencida
	del_deposito = de_deposito
	if producto != null:
		id = StringName("producto_%d" % producto.id)
		nombre = producto.nombre
		sonoridad = Catalogo.sonoridad_de(producto.id)
		admite_encima = Catalogo.admite_encima(producto.id)


## Cada unidad dice el texto de su producto, no su nombre del catálogo.
func texto_al_examinar() -> String:
	if producto == null:
		return ""
	return SubtitulosAlExaminar.de_producto(producto.id)
