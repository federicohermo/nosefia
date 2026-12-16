class_name MemoriaDelLocal
extends RefCounted
## Memoria viva compartida entre el local 3D, los compradores de la ventanilla y la investigación.
##
## Persiste entre noches en `Partida`: recuerda hechos físicos del local, fiados, regalos fuera
## de pedido y pistas clickeables en lila rescatadas de los diálogos.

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
	"MEM_TICKET": "Tin avisó que Enrique Peldaño controla hasta el último ticket de la caja.",
	"MEM_HELADERA":
	"Cami se quejó de las bebidas calientes y comentó que Peldaño nunca arregla las heladeras.",
}
const PRODUCTOS_FRIOS: Array[Producto.Id] = [
	Producto.Id.PURA_COLA,
	Producto.Id.FERNET_GOD,
	Producto.Id.TERMINATOR,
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
var poetico_usado: bool = false
var ultimo_vencido: String = ""
var ultimo_atendido: String = ""
var quejas_temperatura: int = 0
var ultima_queja_temperatura: String = ""
var regalos_dados: Dictionary = {}
var fiados_por_personaje: Dictionary = {}
var total_fiado: int = 0
var confianza: Dictionary = {}
var indicios_descubiertos: Dictionary = {}
var pistas_rescatadas: Dictionary = {}
var indicios_pendientes: Array[String] = []


func registrar_heladera(abierta: bool) -> void:
	heladera_abierta = abierta
	if abierta and temperatura_heladera < UMBRAL_TIBIO:
		# Si el jugador abre la heladera, sube rápido hacia tibio para que se note en el turno.
		temperatura_heladera = minf(TEMPERATURA_AMBIENTE, temperatura_heladera + 5.0)


func avanzar_temperatura(segundos: float) -> void:
	if segundos <= 0.0:
		return
	var pierde_frio: bool = heladera_abierta or luz_cortada
	var objetivo: float = TEMPERATURA_AMBIENTE if pierde_frio else TEMPERATURA_FRIA
	var ritmo: float = 0.08 if pierde_frio else 0.05
	temperatura_heladera = move_toward(temperatura_heladera, objetivo, ritmo * segundos)


func esta_tibio(producto_id: Producto.Id) -> bool:
	return PRODUCTOS_FRIOS.has(producto_id) and temperatura_heladera >= UMBRAL_TIBIO


## Reacción del cliente al recibir un producto pedido que debería estar frío pero llegó caliente.
func reaccion_por_temperatura(personaje: int, producto: Producto) -> String:
	if not esta_tibio(producto.id):
		return ""
	quejas_temperatura += 1
	confianza[personaje] = maxf(0.0, float(confianza.get(personaje, 0.35)) - 0.15)
	var nombre_p: String = producto.nombre
	var temp_ent: int = int(roundf(temperatura_heladera))
	match personaje:
		DialogosDeCompradores.Personaje.TIN:
			ultima_queja_temperatura = "Tin se quejó de que %s estaba caliente." % nombre_p
			return (
				(
					"Che, este %s está re caliente (%d°C)… ¿dejaste la heladera abierta? "
					+ "Igual me lo llevo porque sino mi vieja me mata."
				)
				% [nombre_p, temp_ent]
			)
		DialogosDeCompradores.Personaje.FEDE:
			ultima_queja_temperatura = "Fede se quejó de que %s estaba tibio." % nombre_p
			return (
				(
					"Compañero, este %s está tibio… así no hay tranquilidad ni placer. "
					+ "Cuidá el frío de las heladeras."
				)
				% nombre_p
			)
		DialogosDeCompradores.Personaje.CAMI:
			ultima_queja_temperatura = "Cami se quejó de que %s estaba caliente." % nombre_p
			_anotar_indicio(
				"cami_heladera",
				(
					"Cami se quejó de que %s estaba caliente y dijo que Peldaño nunca arregla las heladeras."
					% nombre_p
				)
			)
			return (
				"¡Ay no, amor! Este %s está re caliente… seguro %s."
				% [nombre_p, _enlace_pista("MEM_HELADERA", "Peldaño ni arregla las heladeras")]
			)
		DialogosDeCompradores.Personaje.MIA:
			ultima_queja_temperatura = "Mía notó %s tibio pero no le importó." % nombre_p
			return "Mmm… %s está tibio… igual para mezclar me sirve… zzzz…" % nombre_p
		DialogosDeCompradores.Personaje.TIA:
			ultima_queja_temperatura = "Tía notó %s caliente." % nombre_p
			return "…… Está caliente."
	return "Che, este %s está caliente." % nombre_p


func registrar_luz(hay_luz: bool) -> void:
	luz_cortada = not hay_luz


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
	confianza[p] = clampf(float(confianza.get(p, 0.0)) + 0.35, 0.0, 1.0)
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


func dialogo_inicial(comprador: Comprador) -> Dialogo:
	var p: int = comprador.personaje
	var pedido: Venta = comprador.pedido()
	var lineas := PackedStringArray()

	var reaccion_local: String = _linea_por_estado_del_local(p)
	if reaccion_local != "":
		lineas.append(reaccion_local)

	var rumor: String = _linea_por_historia_y_pistas(p)
	if rumor != "":
		lineas.append(rumor)

	for linea_pedido: String in _lineas_de_pedido(p, pedido):
		lineas.append(linea_pedido)

	return Dialogo.new(lineas)


func dialogo_despedida(comprador: Comprador) -> Dialogo:
	var p: int = comprador.personaje
	var lineas := PackedStringArray()
	match p:
		DialogosDeCompradores.Personaje.TIN:
			if regalos_dados.has(p):
				lineas.append("¡Sos un crack, hermano! En serio, gracias por la buena onda.")
			else:
				lineas.append("¡Gracias, che! Menos mal que me diste el ticket por mi vieja.")
		DialogosDeCompradores.Personaje.TIA:
			if luz_cortada or poetico_usado:
				lineas.append("…… %s. Volveré." % _enlace_pista("MEM_TIA", "Nada cambia acá atrás"))
				_anotar_indicio(
					"tia_despedida_rara",
					"Tía comentó que nada cambia atrás antes de irse. Conoce a los empleados anteriores."
				)
			else:
				lineas.append("Hasta luego… Volveré.")
		DialogosDeCompradores.Personaje.FEDE:
			(
				lineas
				. append(
					"¡Gracias, compañero! Este sigue siendo el mejor negocio de la zona, con o sin Peldaño."
				)
			)
		DialogosDeCompradores.Personaje.MIA:
			if _pedido_tiene(comprador.pedido(), Producto.Id.POETICO):
				lineas.append("zzzzz… gracias… ojalá esta mezcla por fin me haga dormir…")
			else:
				lineas.append("zzzzz… perdón… gracias, nos vemos…")
		DialogosDeCompradores.Personaje.CAMI:
			if float(confianza.get(p, 0.0)) > 0.0:
				lineas.append(
					(
						"¡Gracias, amor! Acordate lo de %s… cuidate y hablale a Yasmín. ¡Besitos!"
						% _enlace_pista("MEM_PELDANO", "Enrique Peldaño")
					)
				)
			else:
				lineas.append(
					"¡Gracias, bebé! Otro día te cuento todos los chismes del pueblo. ¡Chau!"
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
					"¡Nooo, en serio me lo fiás sin ticket?! Sos un ángel, hermano. "
					+ "Ojo con %s si revisa la caja." % _enlace_pista("MEM_TICKET", "Peldaño")
				)
			)
		DialogosDeCompradores.Personaje.TIA:
			lineas.append("…… No se fía, dice el cartel. Pero vos fiás. Volveré.")
		DialogosDeCompradores.Personaje.FEDE:
			lineas.append(
				(
					"¡Un gesto enorme, compañero! Después te lo devuelvo. Entre nos, %s."
					% _enlace_pista("MEM_CAJAS", "las cajas de atrás siempre vienen cambiadas")
				)
			)
		DialogosDeCompradores.Personaje.MIA:
			lineas.append("zzzz… gracias por fiarme… nadie me fía por acá…")
		DialogosDeCompradores.Personaje.CAMI:
			lineas.append(
				(
					"¡Ay, amor, me salvaste! Vos sí sos distinto… no como %s. ¡Te debo una!"
					% _enlace_pista("MEM_PELDANO", "las actitudes raras de Peldaño")
				)
			)
		_:
			lineas.append("Gracias por fiarme, te lo traigo la próxima.")
	return Dialogo.new(lineas)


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
					"¡Pará! ¿Un Malbardo de onda? Sos un genio, hermano. "
					+ (
						"Te tiro un dato: %s, no te regales."
						% _enlace_pista("MEM_TICKET", "Peldaño revisa cada ticket")
					)
				)
			if producto_id in [Producto.Id.PURA_COLA, Producto.Id.FERNET_GOD]:
				_sumar_confianza(personaje, 0.2, producto_id)
				return "Jaja, me lo llevo escondido porque mi vieja me mata… ¡gracias por la onda!"
		DialogosDeCompradores.Personaje.CAMI:
			if (
				producto_id
				in [
					Producto.Id.OAAAA,
					Producto.Id.CINDOLOR,
					Producto.Id.PEPITO,
					Producto.Id.OREMOS,
					Producto.Id.FLIM_POF,
				]
			):
				_sumar_confianza(personaje, 0.4, producto_id)
				_anotar_indicio(
					"cami_dulce_peldano",
					"Cami se soltó tras darle algo dulce: los empleados no duran nada por las actitudes raras de Enrique Peldaño."
				)
				return (
					"¡Ay amor, me leíste la mente con algo dulce! Ya que sos tan divino te cuento: "
					+ (
						"acá los empleados no duran nada por %s."
						% _enlace_pista("MEM_PELDANO", "las actitudes extrañas de Peldaño")
					)
				)
		DialogosDeCompradores.Personaje.FEDE:
			if producto_id in [Producto.Id.FERNET_GOD, Producto.Id.DURONGA, Producto.Id.DUREXTRA]:
				_sumar_confianza(personaje, 0.35, producto_id)
				_anotar_indicio(
					"fede_cajas",
					"Fede te comentó en confianza que la mercadería del depósito siempre viene cambiada o a medias."
				)
				return (
					"¡Eh, compañero! Sabés exactamente lo que busco después de un día así. "
					+ (
						"Entre nos: %s."
						% _enlace_pista("MEM_CAJAS", "las cajas del fondo siempre vienen cambiadas")
					)
				)
		DialogosDeCompradores.Personaje.MIA:
			if producto_id in [Producto.Id.ACTRONCITO, Producto.Id.TERMINATOR, Producto.Id.POETICO]:
				_sumar_confianza(personaje, 0.35, producto_id)
				_anotar_indicio(
					"mia_brebaje",
					"Mía admitió que alguien del pueblo le pasó el tip de mezclar Poético con Pura-Cola para el insomnio."
				)
				return (
					"zzzz… ¿me das esto? Gracias… alguien de acá me dijo que %s…"
					% _enlace_pista(
						"MEM_BREBAJE", "mezclar Poético con Pura-Cola sirve para dormir"
					)
				)
		DialogosDeCompradores.Personaje.TIA:
			if producto_id == Producto.Id.POETICO:
				_sumar_confianza(personaje, 0.3, producto_id)
				_anotar_indicio(
					"tia_poetico",
					"Tía reconoció el olor de Poético: dijo que el empleado anterior también lo usaba de noche."
				)
				return (
					"…… Ese olor. %s también usaba eso de noche…"
					% _enlace_pista("MEM_TIA", "El chico que estaba antes que vos")
				)
	return ""


func a_diccionario() -> Dictionary:
	return {
		"poetico_usado": poetico_usado,
		"ultimo_vencido": ultimo_vencido,
		"ultimo_atendido": ultimo_atendido,
		"regalos_dados": regalos_dados.duplicate(true),
		"fiados_por_personaje": fiados_por_personaje.duplicate(true),
		"total_fiado": total_fiado,
		"quejas_temperatura": quejas_temperatura,
		"temperatura_heladera": temperatura_heladera,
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
	if datos.get("regalos_dados") is Dictionary:
		regalos_dados = (datos["regalos_dados"] as Dictionary).duplicate(true)
	if datos.get("fiados_por_personaje") is Dictionary:
		fiados_por_personaje = (datos["fiados_por_personaje"] as Dictionary).duplicate(true)
	total_fiado = int(datos.get("total_fiado", 0))
	quejas_temperatura = int(datos.get("quejas_temperatura", 0))
	temperatura_heladera = float(datos.get("temperatura_heladera", TEMPERATURA_FRIA))
	if datos.get("confianza") is Dictionary:
		confianza = (datos["confianza"] as Dictionary).duplicate(true)
	if datos.get("indicios_descubiertos") is Dictionary:
		indicios_descubiertos = (datos["indicios_descubiertos"] as Dictionary).duplicate(true)
	if datos.get("pistas_rescatadas") is Dictionary:
		pistas_rescatadas = (datos["pistas_rescatadas"] as Dictionary).duplicate(true)


func _linea_por_estado_del_local(personaje: int) -> String:
	if luz_cortada:
		match personaje:
			DialogosDeCompradores.Personaje.TIA:
				_anotar_indicio(
					"tia_oscuridad",
					"Con la luz cortada, Tía ni se inmutó y miró directo hacia el depósito."
				)
				return (
					"…… Qué tranquilo está sin luz. %s."
					% _enlace_pista("MEM_TIA", "Se escucha mejor lo de atrás")
				)
			DialogosDeCompradores.Personaje.CAMI:
				return "¡Ay, amor! ¿Otra vez sin luz? Este lugar se cae a pedazos y Peldaño ni aparece."
			DialogosDeCompradores.Personaje.TIN:
				return "Eee… ¿se cortó la luz, che? Medio turbio el local así, ¿no?"
			_:
				return "Qué oscuro está acá adentro… ¿se cortó la luz?"
	if heladera_abierta:
		match personaje:
			DialogosDeCompradores.Personaje.CAMI:
				return "¡Che, dejaste la heladera abierta! Se escapa todo el frío hasta la ventanilla."
			DialogosDeCompradores.Personaje.FEDE:
				return "Compañero, dejaste la heladera abierta… mirá que las bebidas calientes no van."
			_:
				return "¿Está abierta la heladera? Siento olor medio raro saliendo de adentro."
	if poetico_usado:
		match personaje:
			DialogosDeCompradores.Personaje.MIA:
				return "Mmm… ese olor a Poético… me da un sueño tremendo…"
			DialogosDeCompradores.Personaje.CAMI:
				return "¡Qué perfume fuerte a Poético! ¿Otra vez se quedaron sin jabón? Yasmín siempre se queja."
	return ""


func _linea_por_historia_y_pistas(personaje: int) -> String:
	if int(fiados_por_personaje.get(personaje, 0)) > 0:
		if personaje == DialogosDeCompradores.Personaje.TIN:
			return "¡Eh, crack! Todavía te debo lo de la otra vez, no me olvidé."
		if personaje == DialogosDeCompradores.Personaje.CAMI:
			return "¡Hola, amor! Sos un sol por haberme fiado, casi nadie hace eso acá."
		return "Gracias todavía por haberme fiado la última vez…"
	if total_fiado > 0 and not fiados_por_personaje.has(personaje):
		if personaje == DialogosDeCompradores.Personaje.CAMI:
			return "¡Che! Ya corre el chisme por el pueblo de que en el turno noche a veces fiás, jajaja."
		if personaje == DialogosDeCompradores.Personaje.TIN:
			return "Me contaron que acá de noche a veces hacés la gauchada de fiar…"
	if pistas_rescatadas.has("MEM_PELDANO") and personaje == DialogosDeCompradores.Personaje.FEDE:
		return "Veo que ya te enteraste cómo es Peldaño… por eso yo nunca pregunto de más."
	if pistas_rescatadas.has("MEM_BREBAJE") and personaje == DialogosDeCompradores.Personaje.TIA:
		return "…… Mía sigue buscando con qué dormir. No le des cualquier cosa."
	if ultima_queja_temperatura != "":
		var queja: String = ultima_queja_temperatura
		ultima_queja_temperatura = ""
		if personaje == DialogosDeCompradores.Personaje.CAMI:
			return (
				"¡Me enteré que recién entregaste algo caliente! (%s) ¡Cerrá esa heladera, amor!"
				% queja
			)
		if personaje == DialogosDeCompradores.Personaje.FEDE:
			return "Ojalá hoy anden bien las heladeras, compañero… me dijeron que recién salió algo tibio."
	if ultimo_vencido != "":
		var nombre_v: String = ultimo_vencido
		ultimo_vencido = ""
		if personaje == DialogosDeCompradores.Personaje.CAMI:
			return "¡Recién me crucé a %s re caliente afuera! ¿Qué pasó, amor?" % nombre_v
		return "Recién vi irse a %s medio apurado de la ventanilla…" % nombre_v
	if not regalos_dados.is_empty() and not regalos_dados.has(personaje):
		if personaje == DialogosDeCompradores.Personaje.TIN:
			return "Che, me contaron que hoy andás re copado convidando cosas…"
	return ""


func _lineas_de_pedido(personaje: int, pedido: Venta) -> PackedStringArray:
	var texto_pedido: String = _enumerar_pedido(pedido)
	var lineas := PackedStringArray()
	match personaje:
		DialogosDeCompradores.Personaje.TIN:
			if _pedido_tiene(pedido, Producto.Id.MALBARDO):
				(
					lineas
					. append(
						(
							"Hola, wacho… hoy me mandó mi vieja, ¿me pasás %s? Ah, y no te olvides el ticket que sino cree que me compré birra."
							% texto_pedido
						)
					)
				)
			else:
				lineas.append(
					"¡Hola, che! Mi vieja me caga a pedos si me olvido: necesito %s." % texto_pedido
				)
		DialogosDeCompradores.Personaje.TIA:
			lineas.append("……")
			lineas.append("Dame %s…" % texto_pedido)
		DialogosDeCompradores.Personaje.FEDE:
			if (
				_pedido_tiene(pedido, Producto.Id.DURONGA)
				or _pedido_tiene(pedido, Producto.Id.DUREXTRA)
			):
				(
					lineas
					. append(
						(
							"Buenas noches, compañero. Salí tardísimo del laburo y busco tranquilidad y placer: dame %s."
							% texto_pedido
						)
					)
				)
			else:
				lineas.append(
					(
						"Qué tarde se hizo… menos mal que seguís abierto. Pasame %s, por favor."
						% texto_pedido
					)
				)
		DialogosDeCompradores.Personaje.MIA:
			if (
				_pedido_tiene(pedido, Producto.Id.POETICO)
				or _pedido_tiene(pedido, Producto.Id.PURA_COLA)
			):
				lineas.append(
					(
						"Hola… llevo meses sin dormir… encontré un tip con %s. Dame %s…"
						% [_enlace_pista("MEM_BREBAJE", "Poético y Pura-Cola"), texto_pedido]
					)
				)
			else:
				lineas.append("Hola… zzzzz… perdón, me dormí parada. ¿Me das %s?" % texto_pedido)
		DialogosDeCompradores.Personaje.CAMI:
			(
				lineas
				. append(
					(
						"¡Hola, amor! Me tengo que ir rajando antes de que se me quemen los fideos. Dame %s, porfa."
						% texto_pedido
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
	confianza[personaje] = clampf(float(confianza.get(personaje, 0.0)) + delta, 0.0, 1.0)
	regalos_dados[personaje] = producto_id


func _anotar_indicio(clave: String, texto: String) -> void:
	if indicios_descubiertos.has(clave):
		return
	indicios_descubiertos[clave] = texto
	indicios_pendientes.append(texto)
