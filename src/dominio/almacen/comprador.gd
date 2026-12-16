## Quién viene a la ventanilla: cómo se llama, qué pide y con cuánto paga.
##
## Un comprador no hace nada, **es** — igual que `Producto`. Cuánto marca la caja, si hay stock y
## cómo se despacha son de `Atencion`; acá no hay una sola cuenta.
##
## **El pedido es una `Venta` del inventario y se guarda por referencia**, no copiado: con
## una copia, `Inventario.cobrar()` descontaría contra un pedido y la pantalla mostraría otro,
## los dos con las mismas líneas hasta que alguien agregue una — y ahí se separan sin un solo
## error.
##
## **Lo que paga es un `int`**, como todo el dinero del juego: un `float` dejaría diferencias de
## un centavo que el jugador no puede ver y que ninguna aserción de igualdad caza. Puede no
## coincidir con el total, y ésa es la mitad del spec que no es una tarea: es el único lugar
## donde el juego puede mentir en vivo.
class_name Comprador
extends RefCounted

## Cuándo llega y cuándo se va, en segundos desde la apertura. Con `llega_tras`, es el más tardío
## posible: la agenda lo reemplaza por el que resulta de cuándo se retira el otro.
var horario := Vector2(-1.0, -1.0)
## Si no es `null`, este comprador llega `demora_de_llegada` segundos después de que el otro se
## retira y se queda `permanencia` segundos.
var llega_tras: Comprador = null
var demora_de_llegada := 0.0
var permanencia := 0.0
var personaje: int = DialogosDeCompradores.Personaje.NINGUNO
## Sin guion propio es `null`, y la atención usa la apertura y la despedida predeterminadas.
var dialogos: DialogosDeCompradores = null
## Las pistas que la noche deja anotar. Decide qué entradas condicionadas de su guion dice.
var pistas_activas: PackedStringArray = PackedStringArray()
## Memoria compartida del turno para diálogos y reacciones dinámicas en la ventanilla.
var memoria: MemoriaDelLocal = null

var _nombre: String
var _pedido: Venta
var _paga: int


func tiene_horario() -> bool:
	return horario.x >= 0.0


## Los argumentos van con prefijo para no sombrear los campos que asignan.
func _init(un_nombre: String, un_pedido: Venta, lo_que_paga: int) -> void:
	_nombre = un_nombre
	_pedido = un_pedido
	_paga = lo_que_paga


func nombre() -> String:
	return _nombre


func pedido() -> Venta:
	return _pedido


func paga() -> int:
	return _paga
