class_name MemoriaDelLocal
extends RefCounted
## Memoria viva compartida entre el local 3D, los compradores de la ventanilla y la investigación.
##
## Respeta las voces y guiones originales de Tin, Tía, Fede, Mía y Cami, sumando reacciones a:
## temperatura, productos vencidos, limpieza/Poético, puerta del depósito, WiFi, fiado y tickets.

const LILA: String = "#c9a0ff"
const DESCRIPCIONES_PISTAS: Dictionary = {
	"MEM_PELDANO":
	"Cami confirmó que los empleados no duran por las actitudes raras de Enrique Peldaño.",
	"MEM_CAJAS":
	"Fede comentó que las cajas del depósito vienen cambiadas y el local anda a medias.",
	"MEM_BREBAJE":
	"Mía confesó que alguien del pueblo le pasó el tip de mezclar Poético con Pura-Cola.",
	"MEM_TIA":
	"Tía conoce a los empleados anteriores y no se inmuta ante lo que pasa en el depósito.",
	"MEM_TIA_VENCIDO": "Tía vio que el producto estaba vencido y se lo llevó igual sin inmutarse.",
	"MEM_TICKET": "Tin avisó que Enrique Peldaño controla hasta el último ticket de la caja.",
	"MEM_HELADERA":
	"Cami se quejó de las bebidas calientes y comentó que Peldaño nunca arregla las heladeras.",
	"MEM_DEPOSITO":
	"Con la puerta del depósito abierta, se notó que atrás pasa algo que los anteriores conocían.",
}
## Exactamente los cuatro productos ubicados dentro de `heladeranueva` y `heladeranueva_001`.
const PRODUCTOS_FRIOS: Array[Producto.Id] = [
	Producto.Id.PURA_COLA,
	Producto.Id.CINDOLOR,
	Producto.Id.OAAAA,
	Producto.Id.MAYONCHIS,
]
const TEMPERATURA_FRIA: float = 4.0
const TEMPERATURA_AMBIENTE: float = 24.0
const UMBRAL_TIBIO: float = 13.0

var heladera_abierta: bool = false
var temperatura_heladera: float = TEMPERATURA_FRIA
var luz_cortada: bool = false
var wifi_cortado: bool = false
var puerta_deposito_abierta: bool = false
var local_sucio: bool = false
var poetico_usado: bool = false
var ultimo_vencido: String = ""
var ultimo_atendido: String = ""
var quejas_temperatura: int = 0
var ultima_queja_temperatura: String = ""
var rumor_vencidos: bool = false
var fiado_de_la_noche: int = 0
var quejas_temp_de_la_noche: int = 0
var regalos_de_la_noche: int = 0
var rumor_vencidos_de_la_noche: bool = false
var consumos_propios_de_la_noche: int = 0
var roturas_de_la_noche: int = 0
var derrame_sin_limpiar_de_la_noche: bool = false
var vencidos_expuestos: bool = false
var tiempo_real_de_noche: float = 0.0
## `Producto.Id -> tiempo_real_de_noche` hasta el cual la última unidad repuesta tibia aún se está enfriando.
var enfriando_en_heladera: Dictionary = {}
var vencido_colado_a: Dictionary = {}
var regalos_dados: Dictionary = {}
var fiados_por_personaje: Dictionary = {}
var fiados_cobrados: Dictionary = {}
var total_fiado: int = 0
var confianza: Dictionary = {}
var indicios_descubiertos: Dictionary = {}
var pistas_rescatadas: Dictionary = {}
var indicios_pendientes: Array[String] = []


func abrir_nueva_noche() -> void:
	heladera_abierta = false
	temperatura_heladera = TEMPERATURA_FRIA
	luz_cortada = false
	wifi_cortado = false
	puerta_deposito_abierta = false
	local_sucio = false
	vencidos_expuestos = false
	tiempo_real_de_noche = 0.0
	enfriando_en_heladera.clear()


func registrar_heladera(abierta: bool) -> void:
	heladera_abierta = abierta


## Recibe segundos REALES transcurridos: abrir la heladera un instante para sacar una bebida no la
## calienta; dejarla abierta ~25s reales (o quedarse sin luz) sí la lleva por encima de 13°C.
func avanzar_temperatura(segundos_reales: float) -> void:
	if segundos_reales <= 0.0:
		return
	tiempo_real_de_noche += segundos_reales
	var pierde_frio: bool = heladera_abierta or luz_cortada
	var objetivo: float = TEMPERATURA_AMBIENTE if pierde_frio else TEMPERATURA_FRIA
	var ritmo: float = 0.36 if pierde_frio else 0.75
	temperatura_heladera = move_toward(temperatura_heladera, objetivo, ritmo * segundos_reales)


## Registra una unidad tibia recién repuesta en un estante de heladera: tarda ~12s reales en enfriar.
func registrar_reposicion_fria(producto_id: Producto.Id, temp_unidad: float) -> void:
	if not PRODUCTOS_FRIOS.has(producto_id):
		return
	if temp_unidad >= UMBRAL_TIBIO:
		enfriando_en_heladera[producto_id] = tiempo_real_de_noche + 12.0


## Temperatura real que tiene una unidad al agarrarla del estante de la heladera.
func temperatura_al_agarrar(producto_id: Producto.Id) -> float:
	if not PRODUCTOS_FRIOS.has(producto_id):
		return TEMPERATURA_AMBIENTE
	var hasta: float = float(enfriando_en_heladera.get(producto_id, 0.0))
	if tiempo_real_de_noche < hasta:
		var progreso: float = clampf((hasta - tiempo_real_de_noche) / 12.0, 0.0, 1.0)
		return maxf(temperatura_heladera, lerpf(TEMPERATURA_FRIA, TEMPERATURA_AMBIENTE, progreso))
	return temperatura_heladera


func registrar_vencidos_expuestos(hay_vencidos: bool) -> void:
	vencidos_expuestos = hay_vencidos


func registrar_consumo_propio(producto_id: Producto.Id) -> void:
	consumos_propios_de_la_noche += 1
	var prod: Producto = Catalogo.de(producto_id)
	var nombre_p: String = prod.nombre if prod != null else "mercadería"
	_anotar_indicio(
		"consumo_propio_%d" % producto_id,
		"Te consumiste un %s del stock durante el turno para aguantar la noche." % nombre_p
	)


func registrar_rotura(producto_id: Producto.Id) -> void:
	roturas_de_la_noche += 1
	var prod: Producto = Catalogo.de(producto_id)
	var nombre_p: String = prod.nombre if prod != null else "un envase"
	_anotar_indicio(
		"rotura_%d" % roturas_de_la_noche,
		"Se te rompió %s en el local y quedó el derrame en el piso." % nombre_p
	)


func esta_tibio(producto_id: Producto.Id) -> bool:
	return PRODUCTOS_FRIOS.has(producto_id) and temperatura_heladera >= UMBRAL_TIBIO


func registrar_luz(hay_luz: bool) -> void:
	luz_cortada = not hay_luz


func registrar_wifi(hay_wifi: bool) -> void:
	wifi_cortado = not hay_wifi


func registrar_puerta_deposito(abierta: bool) -> void:
	puerta_deposito_abierta = abierta


func registrar_local_sucio(sucio: bool) -> void:
	local_sucio = sucio


func registrar_poetico_usado() -> void:
	poetico_usado = true
	_anotar_indicio(
		"poetico_limpieza",
		"Usaste Poético para teñir el balde: Yasmín tenía razón, acá faltan insumos básicos."
	)


func registrar_vencido(nombre: String) -> void:
	ultimo_vencido = nombre


func registrar_compra(nombre: String) -> void:
	ultimo_atendido = nombre


func registrar_fiado(comprador: Comprador) -> void:
	var p: int = comprador.personaje
	var monto: int = comprador.pedido().total()
	fiados_por_personaje[p] = int(fiados_por_personaje.get(p, 0)) + monto
	total_fiado += monto
	fiado_de_la_noche += monto
	confianza[p] = clampf(float(confianza.get(p, 0.35)) + 0.35, 0.0, 1.0)
	ultimo_atendido = comprador.nombre()
	_anotar_indicio(
		"fiado_%d" % p,
		(
			"Le fiaste a %s ($%d sin ticket). El rumor de que acá se fía ya salió a la calle."
			% [comprador.nombre(), monto]
		)
	)


func registrar_pista_rescatada(identidad: String) -> String:
	if not DESCRIPCIONES_PISTAS.has(identidad):
		return ""
	if pistas_rescatadas.has(identidad):
		return ""
	pistas_rescatadas[identidad] = true
	var texto: String = String(DESCRIPCIONES_PISTAS[identidad])
	_anotar_indicio(identidad, texto)
	return texto


func tomar_indicios_pendientes() -> Array[String]:
	var salida: Array[String] = indicios_pendientes.duplicate()
	indicios_pendientes.clear()
	return salida


## Modifica la paciencia de la ventana de atención según la suciedad del local o el olor a Poético.
func ajuste_de_paciencia(personaje: int) -> float:
	if personaje == DialogosDeCompradores.Personaje.MIA and poetico_usado:
		return 30.0
	if (
		local_sucio
		and (
			personaje
			in [DialogosDeCompradores.Personaje.CAMI, DialogosDeCompradores.Personaje.FEDE]
		)
	):
		return -25.0
	return 0.0


## Un producto frío llega caliente según su propia temperatura física (de depósito, mostrador o heladera tibia).
func esta_caliente(unidad: UnidadDeProducto) -> bool:
	if unidad == null or unidad.producto == null:
		return false
	if not PRODUCTOS_FRIOS.has(unidad.producto.id):
		return false
	return unidad.temperatura >= UMBRAL_TIBIO


## Reacción cuando un cliente recibe un producto frío que está caliente: lo rechaza en su voz.
func reaccion_por_temperatura(personaje: int, unidad: UnidadDeProducto) -> String:
	if not esta_caliente(unidad):
		return ""
	quejas_temperatura += 1
	quejas_temp_de_la_noche += 1
	confianza[personaje] = maxf(0.0, float(confianza.get(personaje, 0.35)) - 0.15)
	var nombre_p: String = unidad.producto.nombre
	var del_dep: bool = unidad.del_deposito
	var temp_ent: int = int(roundf(unidad.temperatura))
	match personaje:
		DialogosDeCompradores.Personaje.TIN:
			ultima_queja_temperatura = "Tin rechazó %s porque estaba caliente." % nombre_p
			if del_dep:
				return (
					(
						"Eee pará, wacho… este %s está caliente, ¿lo sacaste recién del depósito? "
						+ "Traeme uno de la heladera, de onda."
					)
					% nombre_p
				)
			return (
				(
					"Eee pará, wacho… este %s está re caliente (%d°C), una cagada loco. "
					+ "Cerrá la heladera y traémelo frío, de onda."
				)
				% [nombre_p, temp_ent]
			)
		DialogosDeCompradores.Personaje.FEDE:
			ultima_queja_temperatura = "Fede rechazó %s porque estaba tibio." % nombre_p
			if del_dep:
				return (
					(
						"No, compañero… este %s está a temperatura ambiente, ¿salió del depósito? "
						+ "Sacame uno frío de la heladera, por favor."
					)
					% nombre_p
				)
			return (
				(
					"No, compañero… así tibio no me lo llevo. Busco tranquilidad y placer, "
					+ "¿vos entendés? Enfriame ese %s."
				)
				% nombre_p
			)
		DialogosDeCompradores.Personaje.CAMI:
			ultima_queja_temperatura = "Cami rechazó %s porque estaba caliente." % nombre_p
			if del_dep:
				return (
					(
						"¡Ay no, bebé! Este %s está re caliente, ¿me lo trajiste directo del depósito?! "
						+ "Dame uno frío de la heladera, porfa jajajaj."
					)
					% nombre_p
				)
			_anotar_indicio(
				"cami_heladera",
				(
					"Cami rechazó %s caliente y dijo que Peldaño nunca arregla las heladeras."
					% nombre_p
				)
			)
			return (
				("¡Ay no, bebé! Caliente no me llevo este %s ni loca jajajaj… seguro %s.")
				% [nombre_p, _enlace_pista("MEM_HELADERA", "Peldaño ni arregla las heladeras")]
			)
		DialogosDeCompradores.Personaje.MIA:
			ultima_queja_temperatura = "Mía rechazó %s tibio." % nombre_p
			return "no… %s tibio no pega igual… traémelo frío de la heladera… zzzzz…" % nombre_p
		DialogosDeCompradores.Personaje.TIA:
			ultima_queja_temperatura = "Tía rechazó %s caliente." % nombre_p
			return "…… Está caliente. No."
	return "No lo quiero caliente, traeme %s frío." % nombre_p


## Evalúa un producto vencido entregado en la ventanilla. Devuelve `{"aceptar": bool, "texto": String}`.
func evaluar_producto_vencido(personaje: int, producto: Producto) -> Dictionary:
	var nombre_p: String = producto.nombre
	match personaje:
		DialogosDeCompradores.Personaje.CAMI:
			confianza[personaje] = maxf(0.0, float(confianza.get(personaje, 0.35)) - 0.3)
			rumor_vencidos = true
			rumor_vencidos_de_la_noche = true
			return {
				"aceptar": false,
				"texto":
				(
					(
						"¡Ay pará, amor! ¿Me estás queriendo encajar un %s vencido?! "
						+ "Mirá que yo me fijo en todo, ¿eh? ¡Qué horror!"
					)
					% nombre_p
				),
			}
		DialogosDeCompradores.Personaje.FEDE:
			confianza[personaje] = maxf(0.0, float(confianza.get(personaje, 0.35)) - 0.25)
			rumor_vencidos = true
			rumor_vencidos_de_la_noche = true
			return {
				"aceptar": false,
				"texto":
				(
					(
						"Eh, muchacho… este %s está vencido. Ni el Chiqui Tapia te recomienda eso. "
						+ "Dame uno bueno, por favor."
					)
					% nombre_p
				),
			}
		DialogosDeCompradores.Personaje.TIN:
			vencido_colado_a[personaje] = nombre_p
			return {
				"aceptar": true,
				"texto": "Joyaaa, gracias amigou… ni miré la fecha pero confío en vos.",
			}
		DialogosDeCompradores.Personaje.MIA:
			vencido_colado_a[personaje] = nombre_p
			return {
				"aceptar": true,
				"texto": "zzzz… gracias… si está pasado capaz pega más fuerte…",
			}
		DialogosDeCompradores.Personaje.TIA:
			_anotar_indicio(
				"tia_vencido",
				"Tía notó que %s estaba vencido y se lo llevó igual sin inmutarse." % nombre_p
			)
			return {
				"aceptar": true,
				"texto":
				"…… Está vencido. …… %s." % _enlace_pista("MEM_TIA_VENCIDO", "Igual me lo llevo"),
			}
	return {"aceptar": false, "texto": "Esto está vencido."}


## Evalúa un ticket que no coincide con el pedido: Tin lo rechaza; con confianza alta otros hacen vista gorda.
func evaluar_ticket_incompleto(personaje: int) -> Dictionary:
	var conf: float = float(confianza.get(personaje, 0.35))
	match personaje:
		DialogosDeCompradores.Personaje.TIN:
			return {
				"aceptar": false,
				"texto":
				(
					"Pará, pará, wacho… acá en el ticket faltan cosas. "
					+ "Si caigo así mi vieja cree que me compré birra con su plata."
				),
			}
		DialogosDeCompradores.Personaje.CAMI:
			if conf >= 0.45:
				return {
					"aceptar": true,
					"texto":
					"¡Jajajaj te comiste algo en el ticket, amor! No pasa nada, yo no vi nada. ¡Besitos!",
				}
			return {
				"aceptar": false,
				"texto":
				"Ay bebé, este ticket está mal impreso… hacémelo bien que después Peldaño te mata.",
			}
		DialogosDeCompradores.Personaje.FEDE:
			if conf >= 0.45:
				return {
					"aceptar": true,
					"texto":
					"Falta algo en el ticket, compañero, pero entre nosotros queda así. ¡Hasta pronto!",
				}
			return {
				"aceptar": false,
				"texto":
				"Compañero, este ticket no coincide con lo que llevo. Revisalo, por favor.",
			}
		DialogosDeCompradores.Personaje.MIA:
			if poetico_usado or conf >= 0.35:
				return {
					"aceptar": true,
					"texto": "zzzz… sí, dame el papelito así como está… gracias…",
				}
			return {"aceptar": false, "texto": "mm… creo que este ticket no es el mío…"}
		DialogosDeCompradores.Personaje.TIA:
			return {"aceptar": false, "texto": "…… Este ticket no es."}
	return {"aceptar": false, "texto": "Este ticket no coincide."}


## Si este personaje acepta este producto como regalo o yapa fuera de pedido.
func acepta_como_regalo(personaje: int, producto_id: Producto.Id) -> bool:
	if Catalogo.es_yapa_chica(producto_id):
		return true
	match personaje:
		DialogosDeCompradores.Personaje.TIN:
			return (
				producto_id
				in [
					Producto.Id.MALBARDO,
					Producto.Id.PURA_COLA,
					Producto.Id.FERNET_GOD,
					Producto.Id.TERMINATOR,
				]
			)
		DialogosDeCompradores.Personaje.CAMI:
			return (
				producto_id
				in [
					Producto.Id.OAAAA,
					Producto.Id.CINDOLOR,
					Producto.Id.PEPITO,
					Producto.Id.OREMOS,
					Producto.Id.PETISAS,
					Producto.Id.MACUMBAS,
				]
			)
		DialogosDeCompradores.Personaje.FEDE:
			return (
				producto_id
				in [
					Producto.Id.MALBARDO,
					Producto.Id.FERNET_GOD,
					Producto.Id.TERMINATOR,
					Producto.Id.DURONGA,
					Producto.Id.DUREXTRA,
				]
			)
		DialogosDeCompradores.Personaje.MIA:
			return (
				producto_id
				in [
					Producto.Id.MALBARDO,
					Producto.Id.ACTRONCITO,
					Producto.Id.TERMINATOR,
					Producto.Id.FERNET_GOD,
					Producto.Id.POETICO,
				]
			)
		DialogosDeCompradores.Personaje.TIA:
			return producto_id in [Producto.Id.POETICO, Producto.Id.MALBARDO]
	return false


## Evalúa si el cliente acepta cambiar un producto pedido por otra marca del mismo rubro.
func evaluar_sustitucion(personaje: int, pedido_prod: Producto, ofrecido: Producto) -> Dictionary:
	var n_ped: String = pedido_prod.nombre
	var n_ofr: String = ofrecido.nombre
	var conf: float = float(confianza.get(personaje, 0.35))
	match personaje:
		DialogosDeCompradores.Personaje.TIN:
			confianza[personaje] = clampf(conf + 0.05, 0.0, 1.0)
			return {
				"aceptar": true,
				"texto":
				(
					"Bueno dale, %s en vez de %s es casi lo mismo, wacho. Cobrame ese nomás."
					% [n_ofr, n_ped]
				),
			}
		DialogosDeCompradores.Personaje.MIA:
			if pedido_prod.id == Producto.Id.POETICO:
				return {
					"aceptar": false,
					"texto": "no… tiene que ser Poético sí o sí… otro no me sirve…",
				}
			return {
				"aceptar": true,
				"texto": "mm… %s en vez de %s… ya fue, dame ese… zzzzz…" % [n_ofr, n_ped],
			}
		DialogosDeCompradores.Personaje.CAMI:
			if pedido_prod.id == Producto.Id.OAAAA:
				return {
					"aceptar": false,
					"texto": "¡Nooo bebé, el Oaaaa no me lo cambies por nada! Traeme Oaaaa, porfa.",
				}
			if (
				Catalogo.categoria_de(ofrecido.id)
				in [Catalogo.Categoria.DULCE, Catalogo.Categoria.CEREAL]
			):
				return {
					"aceptar": true,
					"texto":
					(
						"Bueno amor, si no te queda %s me llevo %s… total es dulce igual jajajaj."
						% [n_ped, n_ofr]
					),
				}
			return {
				"aceptar": false,
				"texto": "¡Ay no, bebé! Yo te pedí %s, no %s jajajaj." % [n_ped, n_ofr],
			}
		DialogosDeCompradores.Personaje.FEDE:
			if conf >= 0.4 or ofrecido.precio >= pedido_prod.precio:
				return {
					"aceptar": true,
					"texto":
					(
						"No es %s, compañero, pero este %s también acompaña el placer. Me lo llevo."
						% [n_ped, n_ofr]
					),
				}
			return {
				"aceptar": false,
				"texto":
				(
					"No, compañero… pedí %s, no %s. Busco calidad y tranquilidad, ¿vos entendés?"
					% [n_ped, n_ofr]
				),
			}
		DialogosDeCompradores.Personaje.TIA:
			if (
				Catalogo.categoria_de(ofrecido.id)
				in [
					Catalogo.Categoria.ALMACEN_COCINA,
					Catalogo.Categoria.DULCE,
					Catalogo.Categoria.SNACK_SALADO,
				]
			):
				return {"aceptar": true, "texto": "…… Bueno. Da igual."}
			return {"aceptar": false, "texto": "…… No es lo que pedí."}
	return {"aceptar": false, "texto": "No te pedí %s." % n_ofr}


## Reacción del cliente en ventanilla cuando escucha romperse una botella o envase adentro.
func reaccion_a_ruido_rotura(personaje: int, es_vidrio: bool) -> String:
	match personaje:
		DialogosDeCompradores.Personaje.TIN:
			return (
				"¡Eee wacho! ¿Se rompió una botella ahí adentro?! Qué quilombo loco."
				if es_vidrio
				else "Eee… ¿qué se cayó ahí atrás, wacho?"
			)
		DialogosDeCompradores.Personaje.CAMI:
			return (
				"¡Ay, qué ruido a vidrio! ¿Estás bien, bebé?! ¡Mirá si te cortás!"
				if es_vidrio
				else "¡Ay! ¿Qué tiraste ahí adentro, amor?!"
			)
		DialogosDeCompradores.Personaje.FEDE:
			return (
				"Compañero… decime que ese ruido a vidrio no fue el Fernet God."
				if es_vidrio
				else "Tranquilo, compañero, no te apures que se te caen las cosas."
			)
		DialogosDeCompradores.Personaje.MIA:
			return "uh… qué ruido… me despertaste… zzzzz…"
		DialogosDeCompradores.Personaje.TIA:
			return "…… ¿Rompiste algo?"
	return ""


## Construye el diálogo de apertura preservando las voces reales y los guiones dinámicos del equipo.
## Inserta las líneas reactivas DESPUÉS del saludo inicial para no duplicar saludos.
func dialogo_inicial(comprador: Comprador) -> Dialogo:
	var p: int = comprador.personaje
	var pedido: Venta = comprador.pedido()
	var base: PackedStringArray = _lineas_base_con_personalidad(comprador, pedido)
	var reactivas := PackedStringArray()

	var reclamo_pasado: String = _linea_por_deuda_y_vencido_previo(p)
	if reclamo_pasado != "":
		reactivas.append(reclamo_pasado)

	var reaccion_local: String = _linea_por_estado_del_local(p)
	if reaccion_local != "":
		reactivas.append(reaccion_local)

	var rumor: String = _linea_por_historia_y_pistas(p)
	if rumor != "":
		reactivas.append(rumor)

	if reactivas.is_empty():
		return Dialogo.new(base)

	var lineas := PackedStringArray()
	if base.size() >= 2:
		lineas.append(base[0])
		lineas.append_array(reactivas)
		for i: int in range(1, base.size()):
			lineas.append(base[i])
	else:
		lineas.append_array(reactivas)
		lineas.append_array(base)

	return Dialogo.new(lineas)


func dialogo_despedida(comprador: Comprador) -> Dialogo:
	var p: int = comprador.personaje
	var lineas := PackedStringArray()
	match p:
		DialogosDeCompradores.Personaje.TIN:
			if regalos_dados.has(p):
				lineas.append("¡Gracias amigou! Sos lo más, en serio. Nos vemos la próxima.")
			else:
				lineas.append("¡Gracias, che! Sos lo más, en serio.")
		DialogosDeCompradores.Personaje.TIA:
			if luz_cortada or poetico_usado or puerta_deposito_abierta:
				lineas.append("…… %s. Volveré." % _enlace_pista("MEM_TIA", "Nada cambia acá atrás"))
				_anotar_indicio(
					"tia_despedida_rara",
					"Tía comentó que nada cambia atrás antes de irse. Conoce a los empleados anteriores."
				)
			else:
				lineas.append("Hasta luego…. Volveré.")
		DialogosDeCompradores.Personaje.FEDE:
			lineas.append(
				(
					"¡Gracias, compañero! Como siempre digo, este es el mejor negocio de la zona. "
					+ "Cuando quieras podés venir a casa y los probamos juntos."
				)
			)
		DialogosDeCompradores.Personaje.MIA:
			lineas.append("Zzzzzz.zzzzz.zzzzz")
			lineas.append("Perdón, me quedé dormida... ¿En dónde estaba?")
			if _pedido_tiene(comprador.pedido(), Producto.Id.POETICO):
				lineas.append("Ah sí, gracias… creo que esto va a ser suficiente para dormir…")
			else:
				lineas.append("Ah sí, gracias… espero que esto me ayude a dormir mejor…")
		DialogosDeCompradores.Personaje.CAMI:
			if float(confianza.get(p, 0.0)) > 0.45:
				(
					lineas
					. append(
						(
							"¡Gracias, hermoso! Acordate lo de %s… hablale a Naty… digo, ¡Yasmín! Jajajaj. ¡Besitos!"
							% _enlace_pista("MEM_PELDANO", "Enrique Peldaño")
						)
					)
				)
			else:
				lineas.append(
					(
						"¡Gracias, bebé! Otro día que tenga más tiempo te cuento todos los chismes "
						+ "que tenés que saber, ¿dale? ¡Chau chau!"
					)
				)
		_:
			lineas.append(DialogosDeCompradores.DESPEDIDA)
	return Dialogo.new(lineas)


func dialogo_fiado(comprador: Comprador) -> Dialogo:
	var p: int = comprador.personaje
	var lineas := PackedStringArray()
	match p:
		DialogosDeCompradores.Personaje.TIN:
			lineas.append(
				(
					"¡Pará, wacho, en serio me lo dejás fiado?! Joyaaa, sos lo más, amigou. "
					+ "Ojo con %s si revisa la caja." % _enlace_pista("MEM_TICKET", "Peldaño")
				)
			)
		DialogosDeCompradores.Personaje.TIA:
			lineas.append("…… El cartel dice que no se fía. …… Volveré.")
		DialogosDeCompradores.Personaje.FEDE:
			lineas.append(
				(
					"¡Un gesto enorme, compañero! El Chiqui Tapia estaría orgulloso. "
					+ (
						"Entre nos, %s."
						% _enlace_pista("MEM_CAJAS", "las cajas de atrás siempre vienen cambiadas")
					)
				)
			)
		DialogosDeCompradores.Personaje.MIA:
			lineas.append("zzzz… gracias por fiarme… nadie me fía por acá… perdón…")
		DialogosDeCompradores.Personaje.CAMI:
			lineas.append(
				(
					"¡Ay, belleza tropical, me salvaste! Vos tenés otra energía, ¿viste? "
					+ (
						"Nada que ver con %s. ¡Te debo una, besitos!"
						% _enlace_pista("MEM_PELDANO", "las actitudes raras de Peldaño")
					)
				)
			)
		_:
			lineas.append("Gracias por fiarme, te lo traigo la próxima.")
	return Dialogo.new(lineas)


## Evalúa un producto entregado fuera de pedido (yapa chica, puchos, alcohol, vencido o regalo).
## Devuelve `{"aceptar": bool, "texto": String, "paciencia": float}`.
func evaluar_producto_extra(personaje: int, unidad: UnidadDeProducto) -> Dictionary:
	var producto_id: Producto.Id = unidad.producto.id
	var nombre_p: String = unidad.producto.nombre
	if unidad.vencido:
		if personaje == DialogosDeCompradores.Personaje.TIA:
			_sumar_confianza(personaje, 0.1, producto_id)
			_anotar_indicio(
				"tia_vencido_regalo",
				"Le diste un %s vencido de yapa a Tía y se lo guardó igual." % nombre_p
			)
			return {
				"aceptar": true,
				"texto": "…… Está vencido. Me sirve igual.",
				"paciencia": 25.0,
			}
		confianza[personaje] = maxf(0.0, float(confianza.get(personaje, 0.35)) - 0.2)
		rumor_vencidos = true
		rumor_vencidos_de_la_noche = true
		return {
			"aceptar": false,
			"texto": "¿Me estás queriendo regalar un %s vencido?! Tiralo a la basura." % nombre_p,
			"paciencia": 0.0,
		}
	if personaje == DialogosDeCompradores.Personaje.CAMI and producto_id == Producto.Id.MALBARDO:
		return {
			"aceptar": false,
			"texto": "¡Puaj bebé, yo no fumo! Guardate el Malbardo que me deja olor en el pelo.",
			"paciencia": 0.0,
		}
	var texto_especial: String = reaccion_a_producto_extra(personaje, producto_id)
	if texto_especial != "":
		var bonus_pac: float = 90.0 if producto_id == Producto.Id.MALBARDO else 65.0
		return {"aceptar": true, "texto": texto_especial, "paciencia": bonus_pac}
	if Catalogo.es_yapa_chica(producto_id):
		_sumar_confianza(personaje, 0.12, producto_id)
		var linea_yapa: String = "Gracias por la yapa, te espero."
		match personaje:
			DialogosDeCompradores.Personaje.TIN:
				linea_yapa = (
					"Eee, un %s de yapa! Qué genio sos wacho, te espero tranquilo." % nombre_p
				)
			DialogosDeCompradores.Personaje.CAMI:
				linea_yapa = (
					"¡Ay qué tierno bebé, un %s por la espera! Tranqui, te re banco jajajaj."
					% nombre_p
				)
			DialogosDeCompradores.Personaje.FEDE:
				linea_yapa = (
					"Qué buen gesto, compañero… un %s de cortesía. Tomate tu tiempo." % nombre_p
				)
			DialogosDeCompradores.Personaje.MIA:
				linea_yapa = "uhhh… %s de yapa… gracias… me quedo un toque más… zzzzz…" % nombre_p
			DialogosDeCompradores.Personaje.TIA:
				linea_yapa = "…… Gracias."
		return {"aceptar": true, "texto": linea_yapa, "paciencia": 45.0}
	return {"aceptar": false, "texto": "", "paciencia": 0.0}


func reaccion_a_producto_extra(personaje: int, producto_id: Producto.Id) -> String:
	match personaje:
		DialogosDeCompradores.Personaje.TIN:
			if producto_id == Producto.Id.MALBARDO:
				_sumar_confianza(personaje, 0.35, producto_id)
				_anotar_indicio(
					"tin_malbardo",
					"Tin te avisó tras convidarle Malbardo: Peldaño revisa hasta el último ticket de la caja."
				)
				return (
					"¡Nooo, wacho! ¿Un Malbardo de onda?! Te juro que era un chiste, hermano, "
					+ (
						"sos lo más. Te tiro una: %s, no te regales."
						% _enlace_pista("MEM_TICKET", "Peldaño revisa cada ticket")
					)
				)
			if (
				producto_id
				in [Producto.Id.PURA_COLA, Producto.Id.FERNET_GOD, Producto.Id.TERMINATOR]
			):
				_sumar_confianza(personaje, 0.25, producto_id)
				return (
					"Jaja, me lo escondo porque si lo ve mi vieja me mata… ¡gracias amigou! "
					+ (
						"Igual ojo: %s."
						% _enlace_pista("MEM_TICKET", "Peldaño controla hasta el último peso")
					)
				)
		DialogosDeCompradores.Personaje.CAMI:
			if (
				producto_id
				in [
					Producto.Id.OAAAA,
					Producto.Id.CINDOLOR,
					Producto.Id.PEPITO,
					Producto.Id.OREMOS,
					Producto.Id.PETISAS,
					Producto.Id.MACUMBAS,
				]
			):
				_sumar_confianza(personaje, 0.4, producto_id)
				_anotar_indicio(
					"cami_dulce_peldano",
					"Cami se soltó tras darle algo dulce: los empleados no duran nada por las actitudes raras de Enrique Peldaño."
				)
				return (
					"¡Ay amor, me leíste la mente! Qué te puedo decir, me gusta lo dulce jajajaj. "
					+ (
						"Te tiro un chisme de onda: acá los empleados no duran nada por %s."
						% _enlace_pista("MEM_PELDANO", "las actitudes extrañas de Peldaño")
					)
				)
		DialogosDeCompradores.Personaje.FEDE:
			if producto_id == Producto.Id.MALBARDO:
				_sumar_confianza(personaje, 0.3, producto_id)
				_anotar_indicio(
					"fede_malbardo",
					"Fede aceptó un Malbardo y soltó que las cajas del depósito siempre vienen cambiadas."
				)
				return (
					"Un pucho de cortesía… vos entendés de hospitalidad, compañero. Entre nos: %s."
					% _enlace_pista("MEM_CAJAS", "las cajas del fondo siempre vienen cambiadas")
				)
			if (
				producto_id
				in [
					Producto.Id.FERNET_GOD,
					Producto.Id.TERMINATOR,
					Producto.Id.DURONGA,
					Producto.Id.DUREXTRA,
				]
			):
				_sumar_confianza(personaje, 0.35, producto_id)
				_anotar_indicio(
					"fede_cajas",
					"Fede te comentó en confianza que la mercadería del depósito siempre viene cambiada o a medias."
				)
				return (
					"¡Guau, compañero! Sabés exactamente lo que busco para un momento de tranquilidad "
					+ (
						"y placer. Entre nos: %s."
						% _enlace_pista("MEM_CAJAS", "las cajas del fondo siempre vienen cambiadas")
					)
				)
		DialogosDeCompradores.Personaje.MIA:
			if producto_id == Producto.Id.MALBARDO:
				_sumar_confianza(personaje, 0.25, producto_id)
				return "uh… un pucho… gracias… te espero acá tranquila… zzzzz…"
			if (
				producto_id
				in [
					Producto.Id.ACTRONCITO,
					Producto.Id.TERMINATOR,
					Producto.Id.FERNET_GOD,
					Producto.Id.POETICO,
				]
			):
				_sumar_confianza(personaje, 0.35, producto_id)
				_anotar_indicio(
					"mia_brebaje",
					"Mía admitió que alguien del pueblo le pasó el tip de mezclar Poético con Pura-Cola para el insomnio."
				)
				return (
					"zzzz… ¿me das esto? gracias… necesito algo más potente… alguien me dijo que %s…"
					% _enlace_pista(
						"MEM_BREBAJE", "mezclar Poético con Pura-Cola sirve para dormir"
					)
				)
		DialogosDeCompradores.Personaje.TIA:
			if producto_id == Producto.Id.MALBARDO:
				_sumar_confianza(personaje, 0.25, producto_id)
				_anotar_indicio(
					"tia_malbardo",
					"Tía aceptó un Malbardo y mencionó que el empleado anterior fumaba en el depósito."
				)
				return (
					"…… Gracias. %s también dejaba colillas atrás."
					% _enlace_pista("MEM_TIA", "El de antes")
				)
			if producto_id == Producto.Id.POETICO:
				_sumar_confianza(personaje, 0.3, producto_id)
				_anotar_indicio(
					"tia_poetico",
					"Tía reconoció el olor de Poético: dijo que el empleado anterior también lo usaba de noche."
				)
				return (
					"…… Ese olor. %s también usaba eso." % _enlace_pista("MEM_TIA", "El de antes")
				)
	return ""


func a_diccionario() -> Dictionary:
	return {
		"poetico_usado": poetico_usado,
		"ultimo_vencido": ultimo_vencido,
		"ultimo_atendido": ultimo_atendido,
		"regalos_dados": regalos_dados.duplicate(true),
		"fiados_por_personaje": fiados_por_personaje.duplicate(true),
		"fiados_cobrados": fiados_cobrados.duplicate(true),
		"total_fiado": total_fiado,
		"quejas_temperatura": quejas_temperatura,
		"temperatura_heladera": temperatura_heladera,
		"rumor_vencidos": rumor_vencidos,
		"vencido_colado_a": vencido_colado_a.duplicate(true),
		"confianza": confianza.duplicate(true),
		"indicios_descubiertos": indicios_descubiertos.duplicate(true),
		"pistas_rescatadas": pistas_rescatadas.duplicate(true),
	}


func cargar_diccionario(datos: Dictionary) -> void:
	if datos.is_empty():
		return
	poetico_usado = bool(datos.get("poetico_usado", false))
	ultimo_vencido = String(datos.get("ultimo_vencido", ""))
	ultimo_atendido = String(datos.get("ultimo_atendido", ""))
	rumor_vencidos = bool(datos.get("rumor_vencidos", false))
	total_fiado = int(datos.get("total_fiado", 0))
	quejas_temperatura = int(datos.get("quejas_temperatura", 0))
	temperatura_heladera = float(datos.get("temperatura_heladera", TEMPERATURA_FRIA))
	for clave: String in [
		"regalos_dados",
		"fiados_por_personaje",
		"fiados_cobrados",
		"vencido_colado_a",
		"confianza",
		"indicios_descubiertos",
		"pistas_rescatadas",
	]:
		if datos.get(clave) is Dictionary:
			set(clave, (datos[clave] as Dictionary).duplicate(true))


func _linea_por_deuda_y_vencido_previo(personaje: int) -> String:
	if vencido_colado_a.has(personaje):
		var prod_v: String = String(vencido_colado_a[personaje])
		vencido_colado_a.erase(personaje)
		confianza[personaje] = maxf(0.0, float(confianza.get(personaje, 0.35)) - 0.35)
		if personaje == DialogosDeCompradores.Personaje.TIN:
			return (
				(
					"Che, wacho… la otra vez me diste un %s vencido y mi vieja me cagó a pedos mal. "
					+ "Una cagada, loco… hoy fijate bien, ¿dale?"
				)
				% prod_v
			)
		return "che… el %s de la otra vez estaba re vencido… casi no me despierto…" % prod_v

	var deuda: int = int(fiados_por_personaje.get(personaje, 0))
	if deuda <= 0:
		return ""
	var conf: float = float(confianza.get(personaje, 0.35))
	if conf >= 0.5:
		fiados_por_personaje[personaje] = 0
		fiados_cobrados[personaje] = int(fiados_cobrados.get(personaje, 0)) + deuda
		total_fiado = maxi(0, total_fiado - deuda)
		match personaje:
			DialogosDeCompradores.Personaje.TIN:
				return (
					(
						"Antes de que me olvide: acá te traje los $%d de la otra vez, gracias por hacerme la segunda. "
						+ "Escuché a Yasmín decir que %s."
					)
					% [deuda, _enlace_pista("MEM_PELDANO", "Peldaño está cada vez más raro")]
				)
			DialogosDeCompradores.Personaje.CAMI:
				return (
					(
						"Primero que nada, tomá los $%d que me fiaste la otra vez, bebé. "
						+ "Y te aviso que %s."
					)
					% [
						deuda,
						_enlace_pista(
							"MEM_DEPOSITO", "atrás en el depósito guardan cosas rarísimas"
						),
					]
				)
			DialogosDeCompradores.Personaje.FEDE:
				return (
					(
						"Antes que nada, acá tiene los $%d del otro día, palabra de caballero. "
						+ "Ojo que %s."
					)
					% [deuda, _enlace_pista("MEM_CAJAS", "las cajas del fondo no cierran")]
				)
			_:
				return "…… Te traje los $%d." % deuda
	# Confianza baja: se hace el boludo con la deuda.
	match personaje:
		DialogosDeCompradores.Personaje.TIN:
			return "Eee… ¿yo te debía $%d? Pará, pará… la próxima te los traigo, amigou…" % deuda
		DialogosDeCompradores.Personaje.CAMI:
			return "Ay, amor, me re colgué con la plata de la otra vez jajajaj… te la traigo mañana, ¿sí?"
		_:
			return "Me olvidé la plata de la otra vez… después arreglamos."


func _linea_por_estado_del_local(personaje: int) -> String:
	if luz_cortada:
		match personaje:
			DialogosDeCompradores.Personaje.TIA:
				_anotar_indicio(
					"tia_oscuridad",
					"Con la luz cortada, Tía ni se inmutó y miró directo hacia el depósito."
				)
				return "…… Sin luz se escucha mejor %s." % _enlace_pista("MEM_TIA", "lo de atrás")
			DialogosDeCompradores.Personaje.CAMI:
				return "¡Ay, amor! ¿Otra vez sin luz? Este local se cae a pedazos y Peldaño ni aparece."
			DialogosDeCompradores.Personaje.TIN:
				return "Eee… ¿se cortó la luz, wacho? Medio turbio el local así, ¿no?"
			_:
				return "Qué oscuro está acá adentro… ¿se cortó la luz?"
	if puerta_deposito_abierta:
		if personaje == DialogosDeCompradores.Personaje.CAMI:
			_anotar_indicio(
				"cami_deposito",
				"Cami espió por la puerta del depósito abierta y comentó que al empleado anterior tampoco le gustaba entrar ahí."
			)
			return (
				"¡Che, tenés la puerta del depósito abierta! Mirá que %s, ¿eh?"
				% _enlace_pista("MEM_DEPOSITO", "al chico de antes le daba cosa entrar ahí")
			)
		if personaje == DialogosDeCompradores.Personaje.TIA:
			_anotar_indicio(
				"tia_deposito",
				"Con la puerta del depósito abierta, Tía se quedó mirando el fondo y dijo que todavía está igual."
			)
			return "…… Dejaste abierto atrás. …… %s." % _enlace_pista("MEM_DEPOSITO", "Sigue igual")
	if wifi_cortado and personaje == DialogosDeCompradores.Personaje.CAMI:
		return "¡Ay, no me carga nada el celu acá afuera! ¿Peldaño ni paga el WiFi? Qué gede."
	if heladera_abierta:
		match personaje:
			DialogosDeCompradores.Personaje.CAMI:
				return "¡Che, bebé, dejaste la heladera abierta! Se escapa todo el frío hasta acá."
			DialogosDeCompradores.Personaje.FEDE:
				return "Compañero, dejaste la heladera abierta… mirá que lo tibio arruina el placer."
			_:
				return "Eee… ¿quedó abierta la heladera? Sale un aire tibio de adentro."
	if (
		local_sucio
		and (
			personaje
			in [DialogosDeCompradores.Personaje.CAMI, DialogosDeCompradores.Personaje.FEDE]
		)
	):
		if personaje == DialogosDeCompradores.Personaje.CAMI:
			return "Uf, qué baranda sale de ahí adentro, amor… metele pata que me tengo que ir."
		return "Está medio sucio el salón hoy, compañero… apurémonos si podés."
	if poetico_usado:
		if personaje == DialogosDeCompradores.Personaje.MIA:
			return "mmm… ese olor dulce a Poético… qué tranquilo está acá… zzzz…"
		if personaje == DialogosDeCompradores.Personaje.CAMI:
			return "¡Qué perfume fuerte a Poético! ¿Otra vez sin jabón? Yasmín siempre se queja de eso."
	if vencidos_expuestos:
		if personaje == DialogosDeCompradores.Personaje.CAMI:
			return "¡Che, amor! Desde acá veo paquetes re viejos en la góndola… revisá los vencidos."
		if personaje == DialogosDeCompradores.Personaje.FEDE:
			return "Compañero, vi mercadería medio vencida en la góndola… sacala antes de que alguien se queje."
	return ""


func _linea_por_historia_y_pistas(personaje: int) -> String:
	if rumor_vencidos and personaje == DialogosDeCompradores.Personaje.CAMI:
		rumor_vencidos = false
		return "¡Ojo, eh! Ya anda el chisme de que acá venden vencido… te voy a mirar la fecha jajaj."
	if ultima_queja_temperatura != "":
		var queja: String = ultima_queja_temperatura
		ultima_queja_temperatura = ""
		if personaje == DialogosDeCompradores.Personaje.CAMI:
			return "¡Recién me crucé un escándalo por las heladeras! (%s) ¡Cerralas, amor!" % queja
		if personaje == DialogosDeCompradores.Personaje.FEDE:
			return "Ojalá hoy anden bien las heladeras, compañero… me dijeron que recién salió algo tibio."
	if total_fiado > 0 and not fiados_por_personaje.has(personaje):
		if personaje == DialogosDeCompradores.Personaje.CAMI:
			return "¡Che! Ya corre el chisme por el pueblo de que en el turno noche a veces fiás, jajajaj."
		if personaje == DialogosDeCompradores.Personaje.TIN:
			return "Che wacho, me contaron que de noche a veces hacés la gauchada de fiar…"
	if pistas_rescatadas.has("MEM_PELDANO") and personaje == DialogosDeCompradores.Personaje.FEDE:
		return "Veo que ya te enteraste cómo es Peldaño… por eso yo nunca pregunto de más, muchacho."
	if pistas_rescatadas.has("MEM_BREBAJE") and personaje == DialogosDeCompradores.Personaje.TIA:
		return "…… Mía sigue buscando con qué dormir. …… Cuidado con lo que le das."
	if ultimo_vencido != "":
		var nombre_v: String = ultimo_vencido
		ultimo_vencido = ""
		if personaje == DialogosDeCompradores.Personaje.CAMI:
			return (
				"¡Recién me crucé a %s re caliente afuera! ¿Qué pasó, belleza tropical?" % nombre_v
			)
		return "Recién vi irse a %s medio caliente de la ventanilla…" % nombre_v
	return ""


## Usa el guion real de los compañeros cuando trae marcadores dinámicos (`{pedido}` / `{producto1}`),
## y cuando el guion original tenía IDs fijos conserva sus muletillas exactas con el pedido sorteado.
func _lineas_base_con_personalidad(comprador: Comprador, pedido: Venta) -> PackedStringArray:
	var p: int = comprador.personaje
	if comprador.dialogos != null and comprador.dialogos.tiene_guion(p):
		var crudo: PackedStringArray = comprador.dialogos._entradas_de(p, false)
		var tiene_placeholder: bool = false
		for l: String in crudo:
			if l.find("{pedido}") != -1 or l.find("{producto1}") != -1:
				tiene_placeholder = true
				break
		if tiene_placeholder:
			var dlg: Dialogo = comprador.dialogos.inicial(p, pedido, comprador.pistas_activas)
			var res := PackedStringArray()
			while not dlg.terminado():
				res.append(dlg.entrada_actual())
				dlg.avanzar()
			return res

	var texto_pedido: String = _enumerar_pedido(pedido)
	var lineas := PackedStringArray()
	match p:
		DialogosDeCompradores.Personaje.TIN:
			(
				lineas
				. append(
					"Hola... ¿cómo andás?... Mmm, eee... me parece que hoy me toca cocinar en lo de mi vieja, ¿viste?"
				)
			)
			if _pedido_tiene(pedido, Producto.Id.MALBARDO):
				(
					lineas
					. append(
						(
							"¿No me pasás %s, de onda? Uh, ¿no te sobra un puchito? Jaja es un chiste, hermano... dame todo."
							% texto_pedido
						)
					)
				)
			else:
				(
					lineas
					. append(
						(
							"Me caga a pedos si me olvido… ¿me pasás %s, de onda? Y no te olvides el ticket por mi vieja."
							% texto_pedido
						)
					)
				)
		DialogosDeCompradores.Personaje.TIA:
			lineas.append("……")
			lineas.append("………….")
			lineas.append("Dame %s…" % texto_pedido)
		DialogosDeCompradores.Personaje.FEDE:
			(
				lineas
				. append(
					"Hola, ¿qué tal? Qué tarde se hizo… salí tardísimo del trabajo y no tuve un buen día."
				)
			)
			lineas.append(
				(
					"Por eso busco un momento de tranquilidad y placer, ¿vos entendés? Quiero %s."
					% texto_pedido
				)
			)
		DialogosDeCompradores.Personaje.MIA:
			lineas.append("hola.. llevo meses sin dormir, necesito encontrar algo más potente..")
			if (
				_pedido_tiene(pedido, Producto.Id.POETICO)
				or _pedido_tiene(pedido, Producto.Id.PURA_COLA)
			):
				lineas.append(
					(
						"encontré un tip que dice que si mezclo %s puedo llegar a dormirme… zzzzz…"
						% _enlace_pista("MEM_BREBAJE", "Poético con Pura-Cola")
					)
				)
			lineas.append("perdón… ¿me darías %s?" % texto_pedido)
		DialogosDeCompradores.Personaje.CAMI:
			lineas.append("¡Hola holaaaaaa! ¿Cómo andás, belleza tropical?")
			(
				lineas
				. append(
					(
						"Te la hago corta porque dejé unos fideos en la hornalla y tengo miedo de que el gato "
						+ "se prenda fuego jajajaj. ¿Me das %s, porfa?" % texto_pedido
					)
				)
			)
		_:
			lineas.append("Buenas noches. Quiero %s." % texto_pedido)
	return lineas


func _enlace_pista(id_pista: String, texto: String) -> String:
	return "[url=%s][color=%s]%s[/color][/url]" % [id_pista, LILA, texto]


func _enumerar_pedido(pedido: Venta) -> String:
	var partes: PackedStringArray = []
	for prod: Producto in pedido.productos():
		var cant: int = pedido.unidades_de(prod)
		if cant <= 0:
			continue
		var nombre := "[color=#e4f850]%s[/color]" % prod.nombre
		if cant > 1:
			partes.append("%d %s" % [cant, nombre])
		else:
			partes.append(nombre)
	if partes.size() < 2:
		return "".join(partes)
	return ", ".join(partes.slice(0, -1)) + " y " + partes[-1]


func _pedido_tiene(pedido: Venta, id_prod: Producto.Id) -> bool:
	for prod: Producto in pedido.productos():
		if prod.id == id_prod and pedido.unidades_de(prod) > 0:
			return true
	return false


func _sumar_confianza(personaje: int, delta: float, producto_id: Producto.Id) -> void:
	confianza[personaje] = clampf(float(confianza.get(personaje, 0.35)) + delta, 0.0, 1.0)
	regalos_dados[personaje] = producto_id
	regalos_de_la_noche += 1


## Mensajes que Enrique Peldaño manda al cierre según las desviaciones reales de esta noche.
func consumir_reproches_del_jefe() -> Array[String]:
	var reproches: Array[String] = []
	if fiado_de_la_noche > 0:
		reproches.append(
			(
				(
					"Ah, y me llegó el rumor de que anduviste fiando sin ticket anoche ($%d). "
					+ "El cartel no está de adorno: NO SE FÍA. Que no se vuelva a repetir."
				)
				% fiado_de_la_noche
			)
		)
	if quejas_temp_de_la_noche > 0:
		(
			reproches
			. append(
				(
					"También me comentaron que quisiste entregar bebidas calientes. "
					+ "Lo del depósito va a la heladera, no directo a la ventanilla. Qué tan difícil es?"
				)
			)
		)
	if regalos_de_la_noche > 0:
		(
			reproches
			. append(
				(
					"Me faltan unidades que no figuran en ningún ticket. "
					+ "Si estás regalando mercadería para caerle bien a los vecinos, acá no hacemos caridad."
				)
			)
		)
	if rumor_vencidos_de_la_noche:
		reproches.append(
			(
				"Un cliente se quejó de que le quisiste encajar un producto vencido. "
				+ "Si eso se corre por el pueblo me arruinás el negocio."
			)
		)
	if consumos_propios_de_la_noche > 0:
		reproches.append(
			(
				(
					"Vi envases vacíos detrás del mostrador (%d unidad/es menos en el inventario). "
					+ "Si tenés hambre o sueño traete vianda de tu casa, no te comas mi mercadería."
				)
				% consumos_propios_de_la_noche
			)
		)
	if roturas_de_la_noche > 0:
		if derrame_sin_limpiar_de_la_noche:
			(
				reproches
				. append(
					(
						(
							"Además rompiste mercadería (%d rotura/s) y dejaste los vidrios y el fernet "
							+ "tirados en el piso. Tuvo que limpiarlo Yasmín a la mañana antes de abrir."
						)
						% roturas_de_la_noche
					)
				)
			)
		else:
			(
				reproches
				. append(
					(
						(
							"Además me figura mercadería rota (%d rotura/s). "
							+ "Al menos limpiaste el piso, pero las botellas salen plata, tratalas con cuidado."
						)
						% roturas_de_la_noche
					)
				)
			)
	fiado_de_la_noche = 0
	quejas_temp_de_la_noche = 0
	regalos_de_la_noche = 0
	rumor_vencidos_de_la_noche = false
	consumos_propios_de_la_noche = 0
	roturas_de_la_noche = 0
	derrame_sin_limpiar_de_la_noche = false
	return reproches


func _anotar_indicio(clave: String, texto: String) -> void:
	if indicios_descubiertos.has(clave):
		return
	indicios_descubiertos[clave] = texto
	indicios_pendientes.append(texto)
