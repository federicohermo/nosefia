## Lo que un comprador se lleva por la ventanilla: qué productos, cuántas unidades de cada uno y
## cuánto suma todo.
##
## No descuenta nada ni sabe si hay stock: eso lo decide `Inventario.cobrar()`. Acá sólo se
## junta el pedido.
class_name Venta
extends RefCounted

## Las líneas se acumulan por `producto.id` y nunca por instancia, por el mismo motivo que en el
## inventario: dos llamadas al catálogo dan objetos distintos del mismo producto.
var _unidades_por_id: Dictionary = {}

## En el orden en que entraron a la venta, que es el orden en que se lee el pedido.
var _productos: Array[Producto] = []


## Sobre un producto que ya está en la venta **acumula**. Una línea por llamada haría que el
## mismo producto apareciera dos veces en el pedido: un bug de pantalla nacido acá.
##
## Una cantidad que no es positiva se ignora en silencio, como los segundos negativos de
## `Turno.consumir()`: el dominio no tiene con quién hablar. No es prolijidad — sin el corte, un
## `agregar(p, -3)` pasa el control de vendibles de `Inventario.cobrar()` y el cobro termina
## **sumando** tres unidades al depósito. Una pantalla que implemente «sacar una
## unidad del pedido» como un `agregar` negativo fabricaría mercadería. Y un `agregar(p, 0)`
## dejaría una línea vacía en el pedido.
func agregar(producto: Producto, cuantas: int) -> void:
	if cuantas <= 0:
		return
	if not _unidades_por_id.has(producto.id):
		_unidades_por_id[producto.id] = 0
		_productos.append(producto)
	_unidades_por_id[producto.id] += cuantas


func unidades_de(producto: Producto) -> int:
	var cuantas: int = _unidades_por_id.get(producto.id, 0)
	return cuantas


## Devuelve los productos y no el diccionario para que `Inventario` pueda recorrer la venta sin
## conocer su representación, y para que la pantalla liste el pedido sin destriparla. La copia
## es para que quien la recorra no pueda agregarle una línea por la puerta de atrás.
func productos() -> Array[Producto]:
	return _productos.duplicate()


func total() -> int:
	var suma := 0
	for producto in _productos:
		suma += producto.precio * unidades_de(producto)
	return suma


## Reemplaza una unidad de `original` por una de `reemplazo` (sustitución acordada en ventanilla).
func sustituir(original: Producto, reemplazo: Producto) -> bool:
	if original == null or reemplazo == null or original.id == reemplazo.id:
		return false
	var actuales: int = _unidades_por_id.get(original.id, 0)
	if actuales <= 0:
		return false
	if actuales == 1:
		_unidades_por_id.erase(original.id)
		for i: int in range(_productos.size()):
			if _productos[i].id == original.id:
				_productos.remove_at(i)
				break
	else:
		_unidades_por_id[original.id] = actuales - 1
	agregar(reemplazo, 1)
	return true
