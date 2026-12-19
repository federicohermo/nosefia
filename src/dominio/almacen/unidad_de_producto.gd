## Una unidad reservada del depósito que se puede llevar y examinar.
class_name UnidadDeProducto
extends ObjetoDelAlmacen

const SEGUNDOS_CALIENTE_PARA_CORTARSE := 150.0

var producto: Producto
## Si salió directo de una caja del depósito (temperatura ambiente) en vez de la heladera/góndola.
var del_deposito: bool = false
## Temperatura física real de esta unidad (4°C si salió de heladera andando, 24°C ambiente).
var temperatura: float = 24.0
## Acumulador de segundos por encima de 20°C para productos perecederos (Mayonchis).
var _segundos_caliente: float = 0.0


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
		if MemoriaDelLocal.PRODUCTOS_FRIOS.has(producto.id):
			temperatura = (
				MemoriaDelLocal.TEMPERATURA_AMBIENTE
				if de_deposito
				else MemoriaDelLocal.TEMPERATURA_FRIA
			)
		else:
			temperatura = MemoriaDelLocal.TEMPERATURA_AMBIENTE


func es_de_heladera() -> bool:
	return producto != null and MemoriaDelLocal.PRODUCTOS_FRIOS.has(producto.id)


## Evoluciona la temperatura individual de esta unidad. Devuelve `true` si acaba de echarse a perder
## (ej. Mayonchis que pasó demasiado tiempo caliente fuera de heladera o en la heladera rota).
func avanzar_temperatura(segundos: float, objetivo: float, ritmo: float) -> bool:
	if segundos <= 0.0 or not es_de_heladera():
		return false
	temperatura = move_toward(temperatura, objetivo, ritmo * segundos)
	if temperatura < MemoriaDelLocal.UMBRAL_TIBIO:
		del_deposito = false
	if producto.id == Producto.Id.MAYONCHIS and not vencido:
		if temperatura >= 20.0:
			_segundos_caliente += segundos
			if _segundos_caliente >= SEGUNDOS_CALIENTE_PARA_CORTARSE:
				vencido = true
				return true
		elif temperatura < MemoriaDelLocal.UMBRAL_TIBIO:
			_segundos_caliente = maxf(0.0, _segundos_caliente - segundos * 0.5)
	return false


## Cada unidad dice el texto de su producto, más su estado físico real (frío/tibio/cortado).
func texto_al_examinar() -> String:
	if producto == null:
		return ""
	var base: String = SubtitulosAlExaminar.de_producto(producto.id)
	var notas: Array[String] = []
	if es_de_heladera():
		if temperatura < 9.0:
			notas.append("Está bien frío.")
		elif temperatura < MemoriaDelLocal.UMBRAL_TIBIO:
			notas.append("Está fresco todavía.")
		elif temperatura < 19.0:
			notas.append("Está tibio.")
		else:
			notas.append("Está caliente, a temperatura ambiente.")
	if vencido:
		notas.append("Tiene mal aspecto… está vencido.")
	if notas.is_empty():
		return base
	return "%s (%s)" % [base, " ".join(notas)]
