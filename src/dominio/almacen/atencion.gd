## Atender a un comprador: cuánto marca la caja, cuánto pagó, qué no se puede vender y cómo se
## despacha.
##
## **La caja no vuelve a sumar.** El total sale de `Venta.total()`, que ya es donde vive esa
## cuenta: una segunda suma acá daría el mismo resultado hasta el día que el catálogo cambie, y
## ahí las dos ventanas dirían distinto sin un solo error. Por eso este archivo no nombra el dato
## con el que se sumaría, y hay un caso que lo verifica sobre el texto.
##
## **La diferencia tiene signo**: `paga() - total_de_la_caja()`. Un `abs()` en el camino dejaría
## al comprador que paga de menos indistinguible del que paga de más, que es exactamente la cosa
## que este spec vino a poner delante del jugador.
##
## **En las jornadas posteriores se puede despachar sin vender**: un pedido puede superar los
## vendibles, y exigir la venta dejaría a ese comprador sin forma de irse.
##
## Es la mitad de atender que se ejerce sin levantar una escena: acá no hay un solo `Node`.
class_name Atencion
extends RefCounted

## Cómo terminó un intento de cobro. Es un conjunto cerrado y por eso es un `enum`: un `String`
## suelto dejaría a la pantalla con un cartel que no se muestra nunca.
enum Resultado { COBRADA, SIN_STOCK, YA_DESPACHADA }

## Los textos que se leen en la ventanilla viven acá y no en el panel, por el mismo motivo que
## los de `DevolucionDelJefe`: en `ui/` una regla nace sin test y ningún gate lo dice.
const TEXTO_DE_LA_LINEA := "%d × %s"
const TEXTO_DEL_TOTAL := "Total: $%d"
const TEXTO_DE_LO_QUE_PAGA := "Paga: $%d"
const TEXTO_DE_LA_DIFERENCIA := "Diferencia: %+d"
const TEXTO_DE_LOS_FALTANTES := "No hay para vender: %s"

var _comprador: Comprador
var _inventario: Inventario
var _despachada: bool = false
var _vendida: bool = false
var _recepcion: RecepcionDeCompra = null
var _dialogo: Dialogo = null
var _presentado: bool = false
var _inicial_terminada: bool = false
## Lo que dijo el comprador al recibir, recordar o rechazar: sale como subtítulo, no abre la
## ventanilla y no retiene el clic siguiente. Sólo la inicial y la despedida son conversación.
var _de_entrega: bool = false
## El texto de entrega que todavía no se mostró.
var _aviso: String = ""
## Segundo clic con manos vacías cuando sólo falta el ticket: fía sin ticket.
var _aviso_fiado_dado: bool = false


func conversacion_iniciada() -> bool:
	return _presentado


func contexto_de_interaccion(objeto: ObjetoDelAlmacen) -> ReferenciaDeControles.Contexto:
	if not fisica() or _despachada:
		return ReferenciaDeControles.contexto_primario(
			ReferenciaDeControles.Linea.NINGUNA, ReferenciaDeControles.Ruta.IGNORAR
		)
	return ReferenciaDeControles.contexto_de_atencion(true, _inicial_terminada, objeto != null)


func interactuar(objeto: ObjetoDelAlmacen) -> RecepcionDeCompra.Resultado:
	if not fisica() or _despachada:
		return RecepcionDeCompra.Resultado.BLOQUEADA
	if _dialogo != null and not _dialogo.terminado() and not _de_entrega:
		_dialogo.avanzar()
		if _dialogo.terminado():
			_inicial_terminada = true
			_despachada = _vendida
		return RecepcionDeCompra.Resultado.DIALOGO
	if not _presentado:
		_presentado = true
		_decir(_inicial(), false)
		_inicial_terminada = _dialogo.terminado()
		return RecepcionDeCompra.Resultado.DIALOGO
	if objeto == null:
		if _comprador.memoria != null and _solo_falta_ticket():
			if not _aviso_fiado_dado:
				_aviso_fiado_dado = true
				_decir(
					(
						DialogosDeCompradores
						. una(
							"¿Me das el ticket? … O volvé a tocarme sin nada si me lo dejás fiado por hoy."
						)
					),
					true
				)
				return RecepcionDeCompra.Resultado.DIALOGO
			_vendida = _inventario.vender_unidades(_recepcion.unidades())
			_comprador.memoria.registrar_fiado(_comprador)
			_decir(_comprador.memoria.dialogo_fiado(_comprador), false)
			_despachada = _vendida and _dialogo.terminado()
			return RecepcionDeCompra.Resultado.COMPLETA
		_decir(_recordatorio(), true)
		return RecepcionDeCompra.Resultado.DIALOGO
	if objeto is UnidadDeProducto and _comprador.memoria != null:
		var unidad_ent := objeto as UnidadDeProducto
		var sust_cand: Producto = (
			null
			if _recepcion.pendientes(unidad_ent.producto) > 0
			else _recepcion.buscar_pendiente_sustituible(unidad_ent.producto)
		)
		var es_relevante: bool = (
			_recepcion.pendientes(unidad_ent.producto) > 0
			or sust_cand != null
			or _comprador.memoria.acepta_como_regalo(_comprador.personaje, unidad_ent.producto.id)
		)
		if es_relevante and _comprador.memoria.esta_caliente(unidad_ent):
			var rechazo_temp: String = _comprador.memoria.reaccion_por_temperatura(
				_comprador.personaje, unidad_ent
			)
			_decir(DialogosDeCompradores.una(rechazo_temp), true)
			return RecepcionDeCompra.Resultado.RECHAZADA
	var nota_vencido: String = ""
	var nota_sustitucion: String = ""
	if (
		objeto is UnidadDeProducto
		and _comprador.memoria != null
		and _inventario.esta_afuera(objeto as UnidadDeProducto)
	):
		var unidad_u := objeto as UnidadDeProducto
		var es_directo: bool = _recepcion.pendientes(unidad_u.producto) > 0
		var original_sust: Producto = (
			null if es_directo else _recepcion.buscar_pendiente_sustituible(unidad_u.producto)
		)
		if unidad_u.vencido and (es_directo or original_sust != null):
			var eval_v: Dictionary = _comprador.memoria.evaluar_producto_vencido(
				_comprador.personaje, unidad_u.producto
			)
			if not bool(eval_v.get("aceptar", false)):
				_decir(DialogosDeCompradores.una(String(eval_v["texto"])), true)
				return RecepcionDeCompra.Resultado.RECHAZADA
			nota_vencido = String(eval_v["texto"])
		if original_sust != null:
			var eval_s: Dictionary = _comprador.memoria.evaluar_sustitucion(
				_comprador.personaje, original_sust, unidad_u.producto
			)
			if not bool(eval_s.get("aceptar", false)):
				_decir(DialogosDeCompradores.una(String(eval_s["texto"])), true)
				return RecepcionDeCompra.Resultado.RECHAZADA
			_comprador.pedido().sustituir(original_sust, unidad_u.producto)
			nota_sustitucion = String(eval_s["texto"])
	var resultado := RecepcionDeCompra.Resultado.RECHAZADA
	if not objeto is UnidadDeProducto or _inventario.esta_afuera(objeto as UnidadDeProducto):
		resultado = _recepcion.recibir(objeto, _inicial_terminada)
	if resultado == RecepcionDeCompra.Resultado.RECHAZADA:
		if objeto is Ticket and _solo_falta_ticket() and _comprador.memoria != null:
			var eval_t: Dictionary = _comprador.memoria.evaluar_ticket_incompleto(
				_comprador.personaje
			)
			if bool(eval_t.get("aceptar", false)):
				_vendida = _inventario.vender_unidades(_recepcion.unidades())
				_decir(DialogosDeCompradores.una(String(eval_t["texto"])), false)
				_despachada = _vendida and _dialogo.terminado()
				return RecepcionDeCompra.Resultado.COMPLETA
			_decir(DialogosDeCompradores.una(String(eval_t["texto"])), true)
			return RecepcionDeCompra.Resultado.RECHAZADA
		if objeto is UnidadDeProducto and not _ya_entregado(objeto) and _comprador.memoria != null:
			var unidad_reg := objeto as UnidadDeProducto
			var res_extra: Dictionary = _comprador.memoria.evaluar_producto_extra(
				_comprador.personaje, unidad_reg
			)
			var texto_extra: String = String(res_extra.get("texto", ""))
			if bool(res_extra.get("aceptar", false)):
				_inventario.desechar(unidad_reg)
				var extra_pac: float = float(res_extra.get("paciencia", 0.0))
				if extra_pac > 0.0:
					_comprador.horario.y += extra_pac
					if _comprador.permanencia > 0.0:
						_comprador.permanencia += extra_pac
				_decir(DialogosDeCompradores.una(texto_extra), true)
				return RecepcionDeCompra.Resultado.ACEPTADA
			if texto_extra != "":
				_decir(DialogosDeCompradores.una(texto_extra), true)
				return RecepcionDeCompra.Resultado.RECHAZADA
		_decir(
			(
				DialogosDeCompradores.una(DialogosDeCompradores.YA_ENTREGADO)
				if _ya_entregado(objeto)
				else _recordatorio(true)
			),
			true
		)
	elif resultado == RecepcionDeCompra.Resultado.ACEPTADA:
		if nota_vencido != "":
			_decir(DialogosDeCompradores.una(nota_vencido), true)
		elif nota_sustitucion != "":
			_decir(DialogosDeCompradores.una(nota_sustitucion), true)
		else:
			_decir(
				DialogosDeCompradores.agradecimiento(
					_comprador.pedido(), _recepcion, _comprador.personaje
				),
				true
			)
	elif resultado == RecepcionDeCompra.Resultado.COMPLETA:
		_vendida = _inventario.vender_unidades(_recepcion.unidades())
		_decir(_despedida(), false)
		_despachada = _vendida and _dialogo.terminado()
	return resultado


func _decir(dialogo: Dialogo, de_entrega: bool) -> void:
	_dialogo = dialogo
	_de_entrega = de_entrega
	_aviso = dialogo.entrada_actual() if de_entrega else ""


func _solo_falta_ticket() -> bool:
	if _recepcion == null:
		return false
	for prod: Producto in _comprador.pedido().productos():
		if _recepcion.pendientes(prod) > 0:
			return false
	return true


func _inicial() -> Dialogo:
	if _comprador.memoria != null:
		return _comprador.memoria.dialogo_inicial(_comprador)
	if _comprador.dialogos == null:
		return DialogosDeCompradores.apertura_predeterminada(_comprador.pedido())
	return _comprador.dialogos.inicial(
		_comprador.personaje, _comprador.pedido(), _comprador.pistas_activas
	)


func _despedida() -> Dialogo:
	if _comprador.memoria != null:
		return _comprador.memoria.dialogo_despedida(_comprador)
	if _comprador.dialogos == null:
		return DialogosDeCompradores.despedida_predeterminada()
	return _comprador.dialogos.despedida(_comprador.personaje, _comprador.pedido())


func _recordatorio(rechazo: bool = false) -> Dialogo:
	return DialogosDeCompradores.recordatorio(
		_comprador.pedido(), _recepcion, rechazo, _comprador.personaje
	)


## Esa misma unidad, o un producto del pedido que ya llegó entero.
func _ya_entregado(objeto: ObjetoDelAlmacen) -> bool:
	var unidad := objeto as UnidadDeProducto
	if unidad == null:
		return false
	return (
		_recepcion.unidades().has(unidad)
		or (
			_comprador.pedido().unidades_de(unidad.producto) > 0
			and _recepcion.pendientes(unidad.producto) <= 0
		)
	)


func dialogo() -> Dialogo:
	return _dialogo


## Si la ventanilla tiene que estar abierta: sólo mientras habla la inicial o la despedida.
func abre_la_ventanilla() -> bool:
	return _dialogo != null and not _de_entrega and not _dialogo.terminado()


## El texto de entrega que falta mostrar, o vacío. Se entrega una sola vez.
func tomar_aviso() -> String:
	var aviso := _aviso
	_aviso = ""
	return aviso


func puede_abandonar() -> bool:
	return _dialogo == null or _de_entrega or _dialogo.puede_abandonar()


func vencer() -> void:
	if not _vendida:
		_despachada = true
		_dialogo = null


func fisica() -> bool:
	return _recepcion != null


func _init(comprador: Comprador, inventario: Inventario) -> void:
	_comprador = comprador
	_inventario = inventario
	if comprador.tiene_horario():
		_recepcion = RecepcionDeCompra.new(comprador.pedido())


func comprador() -> Comprador:
	return _comprador


## Lo que marca la caja por este pedido.
func total_de_la_caja() -> int:
	return _comprador.pedido().total()


## Lo que sobra o lo que falta, con signo: positivo si pagó de más, negativo si pagó de menos.
func diferencia() -> int:
	return _comprador.paga() - total_de_la_caja()


## Los productos del pedido que superan sus vendibles, en el orden del pedido.
##
## Mira `Inventario.vendibles()` y no la góndola: es la misma frontera que usa
## `Inventario.cobrar()`, y por eso esta lista explica exactamente por qué ese cobro va a fallar.
func faltantes_del_pedido() -> Array[Producto]:
	var faltan: Array[Producto] = []
	var pedido := _comprador.pedido()
	for producto in pedido.productos():
		if pedido.unidades_de(producto) > _inventario.vendibles(producto):
			faltan.append(producto)
	return faltan


func despachada() -> bool:
	return _despachada


## Si se le vendió de verdad. Lo usa la cuenta de la caja: al que se despachó sin vender no se le
## cobró nada, así que su diferencia no es plata que falte.
func vendida() -> bool:
	return _vendida


## Cobra el pedido y despacha, o dice por qué no pudo.
##
## Descuenta por `Inventario.cobrar()`, que es **todo o nada**: si una línea supera sus
## vendibles no se mueve una sola unidad. Descontar lo que se pueda dejaría un estado que el
## jugador no puede distinguir de una venta completa.
func cobrar() -> Resultado:
	if _despachada or fisica():
		return Resultado.YA_DESPACHADA
	if not _inventario.cobrar(_comprador.pedido()):
		return Resultado.SIN_STOCK
	_despachada = true
	_vendida = true
	return Resultado.COBRADA


## Lo despacha sin cobrarle nada, y devuelve `true` **sólo si lo despachó ahora**.
##
## No toca el inventario: el comprador se va con las manos vacías y la caja no registra nada. Es
## lo que hace que la obligatoria se pueda cumplir con un pedido que supera los vendibles.
func despachar_sin_vender() -> bool:
	if _despachada or fisica():
		return false
	_despachada = true
	return true


## Lo que se lee en la ventanilla: el pedido, el total, lo que puso y la diferencia.
##
## Las líneas no llevan cuánto sale cada cosa a propósito: el número que importa es el total, y
## repartirlo por renglón le daría al jugador la cuenta hecha justo donde el juego puede mentir.
func renglones() -> Array[String]:
	var lineas: Array[String] = []
	var pedido := _comprador.pedido()
	for producto in pedido.productos():
		lineas.append(TEXTO_DE_LA_LINEA % [pedido.unidades_de(producto), producto.nombre])
	lineas.append(TEXTO_DEL_TOTAL % total_de_la_caja())
	lineas.append(TEXTO_DE_LO_QUE_PAGA % _comprador.paga())
	lineas.append(TEXTO_DE_LA_DIFERENCIA % diferencia())
	return lineas


## El cartel de lo que no se puede vender, o vacío si está todo.
##
## Vacío y no un `null`: quien lo pinta no tiene que distinguir dos formas de la misma respuesta.
func aviso() -> String:
	var faltan := faltantes_del_pedido()
	if faltan.is_empty():
		return ""
	var nombres: Array[String] = []
	for producto in faltan:
		nombres.append(producto.nombre)
	return TEXTO_DE_LOS_FALTANTES % ", ".join(nombres)
