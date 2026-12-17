## La devolución de Enrique al cerrar una noche: los mensajes que manda por chat, ya elegidos, y
## qué puede elegir el jugador cuando terminan de llegar.
##
## **Los textos de la tabla viven sólo acá**, y las condiciones también: una fila elegida en la
## pantalla nacería sin test. Ningún texto muestra P, medios ni apercibimientos.
##
## P se cuenta en medios —P = 2 es cuatro medios— para no comparar decimales.
class_name DevolucionDelJefe
extends RefCounted

enum Opcion { CONTINUAR, VOLVER_AL_MENU, VER_EL_FINAL }

const ReglasDelCierre := preload("res://src/dominio/almacen/reglas_del_cierre.gd")

## La ficha fija un segundo entre cada mensaje.
const SEGUNDOS_ENTRE_MENSAJES := 1.0

## Con la persiana ya baja y antes de que el celular suba.
const SEGUNDOS_DE_ESPERA_DEL_CELULAR := 0.5

## El minuto del día en que sale el primer mensaje de la devolución de cada jornada, según la
## ficha del jefe. Cada mensaje siguiente suma un minuto.
const PRIMER_MINUTO: Dictionary[int, int] = {
	3: 8 * Marcador.MINUTOS_POR_HORA + 26,
	4: 8 * Marcador.MINUTOS_POR_HORA + 38,
	5: 9 * Marcador.MINUTOS_POR_HORA + 5,
	6: 8 * Marcador.MINUTOS_POR_HORA + 42,
	7: 9 * Marcador.MINUTOS_POR_HORA + 11,
}

## Cuántos medios hay en un punto de la tabla.
const MEDIOS_POR_PUNTO := Reglas.MEDIOS_POR_APERCIBIMIENTO

const SALUDOS: Array[String] = ["Buen día!", "Buenas", "Hola", "Buenos días...", "Che"]

const TAREAS: Dictionary[Tarea.Tipo, Array] = {
	Tarea.Tipo.CAJA:
	[
		"Me llegó un comentario de un vecino que no fue correctamente atendido anoche.",
		"Ya es la segunda vez que escucho a un cliente quejarse de la atención nocturna del local.",
		(
			"Sigo recibiendo quejas de compradores. Eso no puede pasar. Entendés que "
			+ "la venta de productos es nuestra principal fuente de ingresos?"
		),
		"De qué me sirve tenerte de empleado si ni siquiera atendés bien a los clientes?",
	],
	Tarea.Tipo.REGISTRAR:
	[
		"El registro de la computadora no parece concordar con los ingresos de ayer.",
		"Otra vez te olvidaste de anotar los productos vendidos.",
		(
			"El registro de ventas está mal otra vez. Entendés que después tengo que "
			+ "estar haciendo cálculos revisando qué productos faltan para entender "
			+ "qué vendiste?"
		),
		(
			"No puede ser que no puedas hacer algo tan simple como anotar bien unos "
			+ "numeritos en una computadora."
		),
	],
	Tarea.Tipo.REPONER:
	[
		(
			"Faltó reponer algunas unidades en las góndolas. Como te dije, un único "
			+ "producto ausente puede hacer la diferencia."
		),
		(
			"No podés dejarle a tu compañera la tarea de completar los huecos en las "
			+ "góndolas. A veces hay que ponerse las pilas."
		),
		(
			"De nuevo quedaron algunas góndolas incompletas. Si te pido que queden "
			+ "llenas, es que queden llenas. No con algún que otro huequito. LLENAS."
		),
		(
			"Te lo puedo llegar a entender en las otras tareas, pero no es posible "
			+ "que no puedas hacer bien la reposición."
		),
	],
	Tarea.Tipo.LIMPIAR:
	[
		"Quedaron algunos rincones sucios en el local.",
		"Otra vez el local quedó sucio.",
		"No puede ser que siga quedando mugre en el local al momento de irte.",
		"De casualidad limpiás tu casa vos? Sabés cómo se usa una mopa?",
	],
}

## Los tres textos de la Tarea 5 de los vencidos, según dónde quedó lo que no se desechó.
const VENCIDO_EN_EL_LOCAL := (
	"Una señora me hizo un escándalo por un producto vencido que nos compró. "
	+ "Te das cuenta de que tu falta de atención nos afecta a todos?"
)
const VENCIDO_POR_LA_VENTANA := (
	"Se suponía que tiraras los productos vencidos " + "al contenedor, NO POR LA VENTANA."
)
const VENCIDO_EN_EL_LOCAL_Y_POR_LA_VENTANA := (
	VENCIDO_EN_EL_LOCAL
	+ " Y se suponía que tiraras los productos vencidos "
	+ "al contenedor, NO POR LA VENTANA."
)

const QUEJAS_SIN_RESOLVER := (
	"Te encargué ocuparte de las quejas y ahora recibo " + "quejas sobre la gestión de las quejas."
)

## La Tarea 5 sale de la jornada: sólo las que declaran una particular tienen texto.
const PARTICULARES: Dictionary[int, String] = {
	ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA:
	(
		"Cuando te pedí que ordenaras las cajas en las estanterías del depósito, "
		+ "lo que quería decir es que pongas TODAS y cada una de las CAJAS de "
		+ "cartón con productos ARRIBA de las ESTANTERÍAS del DEPÓSITO. Ahí se "
		+ "entendió?"
	),
	ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA + 1:
	"De verdad era tan difícil tirar tres bolsas de basura?",
	ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA + 2: VENCIDO_EN_EL_LOCAL,
	ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA + 3: PEDIDO_SIN_HACER,
	ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA + 4: QUEJAS_SIN_RESOLVER,
}

## La variante de la Tarea 5 cuando una bolsa quedó afuera: reemplaza a la de `PARTICULARES`.
const PARTICULARES_CON_BOLSA_AFUERA: Dictionary[int, String] = {
	ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA + 1:
	(
		"La basura se supone que la tirás en el contenedor, no por la ventana… "
		+ "Te imaginás ir a comprar y tener BASURA A TUS PIES?"
	),
}

## Los dos textos de la Tarea 5 del pedido al proveedor: el que no se hizo bien con wifi, y el que
## se hizo con wifi pero equivocado.
const PEDIDO_SIN_HACER := (
	"Era muy importante que le hicieras ese pedido al proveedor anoche. Nos quedamos cortos de "
	+ "productos durante el día. Encima tuve que hacer el pedido yo y fumarme el carácter de "
	+ "mierda del flaco ese. Muchas gracias..."
)
const PEDIDO_EQUIVOCADO := (
	"El pedido que le hiciste al proveedor no estaba bien… Tuve que ir personalmente a corregir "
	+ "tu error y fumarme el carácter de mierda del flaco ese. Muchas gracias..."
)

## La fila de la ficha que termina la prueba: Enrique no dice nada más (BR-EMP-043).
const DESPIDO_DE_LA_PRUEBA := (
	"No, no, no. Flaco, no te puedo tomar como empleado si trabajás a medias. Un par de "
	+ "errores los puedo dejar pasar, pero si se repite todos los días...\n\nHasta acá "
	+ "llegó mi paciencia. Suerte consiguiendo otro trabajo."
)

const POETICO := (
	"Che, si usás un producto del local para la limpieza, me tenés que avisar. No podés "
	+ "hacer esas cosas sin consultarme. Espero que quede claro."
)
const POETICO_EN_EL_DESPIDO := (
	"Si usás un producto del local para la limpieza, me tenés que avisar. No podés hacer "
	+ "esas cosas sin consultarme."
)

## Los textos de los Retos; `retos()` los ordena como la ficha.
const PAPEL_1 := (
	"El baño se tapó. Por si no lo leíste, hay un cartelito muy claro "
	+ "diciendo que no se puede tirar papel en el inodoro."
)
const PAPEL_2 := (
	"Se tapó el baño de nuevo. Pensé que el cartelito y mi mensaje iban a "
	+ "ser suficientes, pero veo que te lo voy a tener que repetir. El papel "
	+ "se tira EN EL TACHO."
)
const PAPEL_MAS := "Dejá de tirar papel en el inodoro. Ya no sé cómo pedírtelo."
const PAPEL_MAS_DESPEDIDO := (
	"Una vez más tapaste el baño. Increíble. Yo que vos iría al neurólogo. O "
	+ "al gastroenterólogo, una de dos."
)
const BASURA_POR_JORNADA: Dictionary[int, String] = {
	ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA + 1:
	(
		'Por si no lo sabías, la "basura" que te pedí que tiraras no incluye '
		+ "productos ni elementos del local. Estamos de acuerdo?"
	),
	ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA + 2:
	(
		"Cuando te pedí que tiraras algunos productos, no me refería a objetos "
		+ "útiles y en buen estado!"
	),
}
const BASURA: Array[String] = [
	"Puede ser que hayas estado tirando cosas a la basura?",
	"El contenedor de basura es para BASURA solamente.",
	"Una vez más tuve que sacar cosas de la basura. Te parece gracioso?",
]
const AFUERA: Array[String] = [
	"Puedo saber por qué hay propiedad del local al pie de la ventana? Del lado de AFUERA?",
	(
		"Ya es la segunda vez que encuentro algo “mágicamente” depositado del "
		+ "otro lado de la ventanilla. Más te vale que no haya sido obra tuya."
	),
	(
		"En serio, si sigue apareciendo propiedad del local en la vereda, voy a "
		+ "tener que poner una reja en la ventanilla."
	),
	"BASTA DE TIRAR COSAS POR LA VENTANILLA!",
	"A esta altura del partido, ya estoy considerando tirarte a VOS por la ventanilla.",
]
const DESORDEN: Array[String] = [
	"Más allá de cumplir con los quehaceres, el orden también es importante.",
	"Dejá las cosas donde corresponde. Es una estación de servicio, no un pelotero.",
	(
		"Me parece que no está quedando claro el temita de dejar todo ordenado. "
		+ "En el corcho hay una nota que seguro te va a servir. Pegale una leída, "
		+ "dale?"
	),
	"Y si esta vez dejás ordenado? Sería mucho pedir?",
]
const DESORDEN_SIN_REMEDIO := (
	"Realmente me sorprende cómo alguien puede tener tan poca conciencia de "
	+ "lo que es el orden."
)

## Las filas del Reto 5 con menos de cuatro puntos: n = 1, n = 2 y n >= 3.
const HELADERAS: Array[String] = [
	(
		"Las heladeras tienen que quedar cerradas para que los productos no pierdan la "
		+ "cadena de frío ¿no tenés una en tu casa?"
	),
	"Cerrame todas las puertitas de las heladeras antes de irte ¿querés?",
	(
		"Dejate de joder con las heladeras. Siempre las dejás abiertas. No es un detalle menor. "
		+ "Es algo básico…"
	),
]
const HELADERAS_Y_PARA_COLMO := "Y para colmo me dejás abiertas las heladeras."

## Lo que cierra el Reto 4, por las clases de desorden de la noche: una máscara con un bit por
## clase, en el orden de la ficha.
const _SUELTAS := 1 << ReglasDelCierre.Clase.UNIDAD_SUELTA
const _CAJAS := 1 << ReglasDelCierre.Clase.CAJA
const _UTILES := 1 << ReglasDelCierre.Clase.UTIL_DE_LIMPIEZA
const DESORDEN_POR_CLASES: Dictionary[int, String] = {
	_SUELTAS: "No pueden quedar productos tirados por ahí.",
	_CAJAS: "Las cajas tienen que quedar en el depósito.",
	_UTILES: "Los productos de limpieza van en el cuartito que les corresponde.",
	_SUELTAS | _CAJAS:
	"No pueden quedar productos tirados por ahí y las cajas tienen que quedar en el depósito.",
	_SUELTAS | _UTILES:
	(
		"No pueden quedar productos tirados por ahí y los productos de limpieza van en el "
		+ "cuartito que les corresponde."
	),
	_CAJAS | _UTILES:
	(
		"Las cajas tienen que quedar en el depósito y los productos de limpieza van en el "
		+ "cuartito que les corresponde."
	),
	_SUELTAS | _CAJAS | _UTILES:
	(
		"No pueden quedar productos tirados por ahí, las cajas tienen que quedar en el "
		+ "depósito y los productos de limpieza van en el cuartito que les corresponde."
	),
}

const CIERRE_DEL_DESPIDO := (
	"Es absurdo que tenga que estar persiguiéndote con estas cosas tan "
	+ "básicas. No puedo dejar que un desastre como vos siga perjudicando la "
	+ "reputación de mi local. Que ni se te ocurra volver a aparecer por acá, "
	+ "entendiste?"
)
## Por medios máximos, en la última: la primera fila cuyo tope alcanza a los medios gana.
const CIERRES_DE_LA_ULTIMA: Array[Array] = [
	[
		0,
		(
			"La verdad es que estoy impresionado. No hizo falta corregirte ni una "
			+ "sola cosa en las cinco noches. Un trabajo excepcional. Va a ser un "
			+ "placer tenerte trabajando acá."
		)
	],
	[
		2,
		(
			"Bueno, más allá de alguna que otra cosita que te mencioné, no tengo "
			+ "nada para corregirte. Un trabajo bien hecho. Felicitaciones, el puesto "
			+ "es tuyo."
		)
	],
	[
		4,
		(
			"Mirá, hubo un par de veces que la pifiaste, pero como soy generoso, te "
			+ "voy a dar el puesto igual. No aflojes. Desde ahora, espero que des lo "
			+ "mejor de vos."
		)
	],
	[
		6,
		(
			"Honestamente, solo puedo concluir que no sos el empleado ideal, pero "
			+ "tampoco sos un inútil. Decidí darte el puesto. No me hagas cambiar de "
			+ "opinión, ok?"
		)
	],
	[
		7,
		(
			"Me parece que quedan muchas cosas para pulir, pero ya te vas a curtir "
			+ "con el tiempo. No voy a negar que conocí peores empleados, así que te "
			+ "voy a dar una oportunidad. El puesto es tuyo, pero te voy a tener "
			+ "cortito para sacarte bien, está claro?"
		)
	],
]
## Una fila por jornada, de la primera completa a la anterior a la última.
const CIERRES_IMPECABLES: Dictionary[int, String] = {
	ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA:
	"Seguiste todas mis instrucciones al pie de la letra. Excelente. Seguí así.",
	ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA + 1: "Nuevamente, todo en orden. Seguí así!",
	ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA + 2:
	"Sin comentarios por mi parte. Dale para adelante.",
	ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA + 3:
	"La jornada cerró cuadrada, como de costumbre. Excelente trabajo.",
}
const MEJORA_BAJA := "Ahora sí le vas agarrando la mano! Muy bien. Seguí así."
const MEJORA_BAJA_SOSTENIDA := "Sin nada para comentar. Adelante con eso."
const MEJORA_ALTA := "Esta vez sí cumpliste con todo. Bien. Continuá por este camino."
const MEJORA_ALTA_SOSTENIDA := "Sin comentarios."
## Por medios, con R = 0. P = 2 distingue si hubo llamados en la partida.
const ADVERTENCIAS: Dictionary[int, String] = {
	1:
	(
		"Te lo dejo pasar esta vez, pero tené en cuenta que hay ciertas normas "
		+ "básicas que tenés que cumplir además de hacer bien tus tareas."
	),
	2: "Que no se repita, ok?",
	3:
	(
		"No duermas con tus responsabilidades y prestá atención a no meter la "
		+ "pata con pavadas. Focalizate."
	),
	5:
	(
		"Puedo perdonar que te mandes alguna, pero tampoco la pavada. Estate "
		+ "atento a tus tareas y no boludees."
	),
	6: "En serio, mi paciencia tiene un límite...",
	7:
	(
		"Hay un límite en lo que te puedo dejar pasar. Un error más y te podés "
		+ "ir despidiendo de tu puesto."
	),
}
const ADVERTENCIA_SIN_LLAMADOS := (
	"Acordate de chequear que todas las tareas estén cerradas antes de irte, " + "dale?"
)
const ADVERTENCIA_CON_LLAMADOS := (
	"Acordate de hacer bien tu trabajo y respetar las normas básicas de " + "convivencia, dale?"
)

const ULTIMA_JORNADA := (
	ReglasDeLaPartida.PRIMERA_JORNADA + ReglasDeLaPartida.JORNADAS_DE_LA_PARTIDA - 1
)
const MEDIOS_DEL_DESPIDO := Reglas.APERCIBIMIENTOS_HASTA_EL_DESPIDO * MEDIOS_POR_PUNTO

var _mensajes: Array[String] = []
var _jornada: int = 0
var _opciones: Array[Opcion] = []


## Lo que la noche cerrada dejó además de sus tareas y sus llamados. Recién creado, no pasó nada.
class Hechos:
	extends RefCounted
	var uso_de_poetico := false
	var bolsa_afuera := false
	var desorden: Array[ReglasDelCierre.Clase] = []
	var vencido_en_el_local := false
	var vencido_afuera := false
	var pedido_equivocado := false


## La partida ya cerró esa noche: sus cuentas incluyen la noche, y sus obligatorias y llamados
## son los de la noche cerrada. Las jornadas de introducción cierran sin mensajes.
func _init(jornada: int, partida: Partida) -> void:
	_jornada = jornada
	_opciones.append(_opcion_de(partida))
	# El despido de la prueba no abre la jornada siguiente: la partida sigue en la prueba.
	if partida.terminada() and partida.jornada() < ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA:
		_mensajes = [DESPIDO_DE_LA_PRUEBA]
		return
	if not por_el_celular():
		return
	var sin_cumplir: Array[Tarea.Tipo] = []
	for tarea: Tarea in partida.obligatorias():
		if not tarea.completada():
			sin_cumplir.append(tarea.tipo())
	var hechos := Hechos.new()
	hechos.uso_de_poetico = partida.uso_de_poetico_en(jornada)
	hechos.bolsa_afuera = partida.bolsa_afuera
	hechos.desorden = partida.clases_de_desorden
	hechos.vencido_en_el_local = partida.vencido_en_el_local
	hechos.vencido_afuera = partida.vencido_afuera
	hechos.pedido_equivocado = partida.pedido_equivocado
	_mensajes = DevolucionDelJefe.armar(
		jornada, partida.medios(), partida.antecedentes(), sin_cumplir, partida.llamados(), hechos
	)
	var reproches_vivos: Array[String] = partida.memoria.consumir_reproches_del_jefe()
	if not reproches_vivos.is_empty():
		var cierre_final: String = _mensajes.pop_back() if _mensajes.size() > 1 else ""
		_mensajes.append_array(reproches_vivos)
		if cierre_final != "":
			_mensajes.append(cierre_final)


## Al terminar la partida la única salida lleva a la pantalla de final si el final la tiene, y si no
## vuelve al menú.
static func _opcion_de(partida: Partida) -> Opcion:
	if not partida.terminada():
		return Opcion.CONTINUAR
	if FinalConPantalla.de(partida) != FinalConPantalla.Cual.NINGUNO:
		return Opcion.VER_EL_FINAL
	return Opcion.VOLVER_AL_MENU


## Las noches de prueba cierran sin celular: sigue la pantalla de inicio de la noche siguiente.
func por_el_celular() -> bool:
	return _jornada >= ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA


func mensajes() -> Array[String]:
	return _mensajes.duplicate()


func opciones() -> Array[Opcion]:
	return _opciones.duplicate()


## Una función y no una constante: `Partida` arma la devolución, y una constante que nombra a
## `Partida` cerraría un ciclo de carga entre las dos.
static func retos() -> Array[Partida.Llamado]:
	return [
		Partida.Llamado.PAPEL_EN_EL_INODORO,
		Partida.Llamado.OBJETO_TIRADO,
		Partida.Llamado.OBJETO_AFUERA,
		Partida.Llamado.LOCAL_DESORDENADO,
		Partida.Llamado.HELADERAS_ABIERTAS,
	]


## Sin jornada explícita sigue siendo un texto legado: no se reconstruye su fecha.
static func mensaje(texto: String, jornada: int = 0, orden: int = 0) -> Mensaje:
	var nuevo := Mensaje.new()
	nuevo.texto = texto
	nuevo.de_quien = "Enrique Peldaño"
	nuevo.jornada = jornada
	nuevo.orden = orden
	nuevo.momento = Mensaje.Momento.CIERRE if jornada > 0 else Mensaje.Momento.SIN_FECHA
	if jornada > 0:
		nuevo.identidad = "DEVOLUCION_J%d_%d" % [jornada, orden]
		nuevo.hora = _hora_de_la_devolucion(jornada, orden)
	return nuevo


@warning_ignore("integer_division")
static func _hora_de_la_devolucion(jornada: int, orden: int) -> String:
	if not PRIMER_MINUTO.has(jornada):
		return ""
	var minuto := PRIMER_MINUTO[jornada] + orden
	return "%d:%02d" % [minuto / Marcador.MINUTOS_POR_HORA, minuto % Marcador.MINUTOS_POR_HORA]


func mensajes_fechados() -> Array[Mensaje]:
	var fechados: Array[Mensaje] = []
	for indice: int in _mensajes.size():
		fechados.append(mensaje(_mensajes[indice], _jornada, indice))
	return fechados


## Cuántos mensajes están a la vista después de `transcurrido` segundos: el primero en cero.
static func a_la_vista(transcurrido: float, total: int) -> int:
	return mini(total, 1 + floori(maxf(0.0, transcurrido) / SEGUNDOS_ENTRE_MENSAJES))


## Si el celular ya puede subir, `espera` segundos después de que la persiana terminó de bajar.
static func celular_a_la_vista(espera: float) -> bool:
	return espera >= SEGUNDOS_DE_ESPERA_DEL_CELULAR


## La tabla entera, con los hechos ya contados: la noche cerrada, los medios después de anotarla,
## las cuentas que la incluyen, lo que quedó sin cumplir y los llamados de esa noche.
static func armar(
	jornada: int,
	medios: int,
	antecedentes: Antecedentes,
	sin_cumplir: Array[Tarea.Tipo],
	llamados: Array[Partida.Llamado],
	hechos: Hechos = Hechos.new()
) -> Array[String]:
	var mensajes: Array[String] = [_saludo(medios)]
	for tipo: Tarea.Tipo in Antecedentes.FIJAS:
		if sin_cumplir.has(tipo):
			var textos: Array = TAREAS[tipo]
			mensajes.append(textos[clampi(antecedentes.fallas(tipo), 1, textos.size()) - 1])
	if hechos.uso_de_poetico:
		mensajes.append(POETICO_EN_EL_DESPIDO if medios >= MEDIOS_DEL_DESPIDO else POETICO)
	if PARTICULARES.has(jornada) and _alguna_particular(sin_cumplir):
		mensajes.append(_particular(jornada, hechos))
	for motivo: Partida.Llamado in retos():
		if llamados.has(motivo):
			var n := antecedentes.llamados(motivo)
			mensajes.append(_reto(motivo, n, jornada, medios, hechos.desorden))
	mensajes.append(_cierre(jornada, medios, antecedentes))
	return mensajes


@warning_ignore("integer_division")
static func _saludo(medios: int) -> String:
	return SALUDOS[mini(medios / MEDIOS_POR_PUNTO, SALUDOS.size() - 1)]


static func _particular(jornada: int, hechos: Hechos) -> String:
	if hechos.pedido_equivocado and Apertura.pide(jornada, Tarea.Tipo.PEDIR_AL_PROVEEDOR):
		return PEDIDO_EQUIVOCADO
	if hechos.bolsa_afuera and PARTICULARES_CON_BOLSA_AFUERA.has(jornada):
		return PARTICULARES_CON_BOLSA_AFUERA[jornada]
	if hechos.vencido_afuera and Apertura.pide(jornada, Tarea.Tipo.DESECHAR_VENCIDOS):
		if hechos.vencido_en_el_local:
			return VENCIDO_EN_EL_LOCAL_Y_POR_LA_VENTANA
		return VENCIDO_POR_LA_VENTANA
	return PARTICULARES[jornada]


static func _alguna_particular(sin_cumplir: Array[Tarea.Tipo]) -> bool:
	for tipo: Tarea.Tipo in sin_cumplir:
		if not Antecedentes.FIJAS.has(tipo):
			return true
	return false


static func _reto(
	motivo: Partida.Llamado,
	n: int,
	jornada: int,
	medios: int,
	desorden: Array[ReglasDelCierre.Clase]
) -> String:
	var despedido := medios >= MEDIOS_DEL_DESPIDO
	match motivo:
		Partida.Llamado.PAPEL_EN_EL_INODORO:
			if n <= 2:
				return PAPEL_1 if n <= 1 else PAPEL_2
			return PAPEL_MAS_DESPEDIDO if despedido else PAPEL_MAS
		Partida.Llamado.OBJETO_TIRADO:
			return BASURA_POR_JORNADA.get(jornada, BASURA[clampi(n, 1, BASURA.size()) - 1])
		Partida.Llamado.OBJETO_AFUERA:
			return AFUERA[clampi(n, 1, AFUERA.size()) - 1]
		Partida.Llamado.HELADERAS_ABIERTAS:
			var escalado := HELADERAS[clampi(n, 1, HELADERAS.size()) - 1]
			return HELADERAS_Y_PARA_COLMO if despedido else escalado
	return _reto_del_desorden(n, despedido, desorden)


static func _reto_del_desorden(
	n: int, despedido: bool, desorden: Array[ReglasDelCierre.Clase]
) -> String:
	var texto := DESORDEN[0]
	if n >= 5 or (n >= 2 and despedido):
		texto = DESORDEN_SIN_REMEDIO
	elif n >= 2:
		texto = DESORDEN[n - 1]
	var clases := 0
	for clase: ReglasDelCierre.Clase in desorden:
		clases |= 1 << clase
	if clases == 0:
		return texto
	return texto + " " + DESORDEN_POR_CLASES[clases]


static func _cierre(jornada: int, medios: int, antecedentes: Antecedentes) -> String:
	if medios >= MEDIOS_DEL_DESPIDO:
		return CIERRE_DEL_DESPIDO
	if jornada == ULTIMA_JORNADA:
		for fila: Array in CIERRES_DE_LA_ULTIMA:
			if medios <= fila[0]:
				return fila[1]
	if medios == 0:
		return CIERRES_IMPECABLES[jornada]
	var noches := antecedentes.noches_sin_sumar()
	if noches >= 1:
		var mejoras: Array[String] = [MEJORA_ALTA, MEJORA_ALTA_SOSTENIDA]
		if medios < 2 * MEDIOS_POR_PUNTO:
			mejoras = [MEJORA_BAJA, MEJORA_BAJA_SOSTENIDA]
		return mejoras[mini(noches, mejoras.size()) - 1]
	if medios == 2 * MEDIOS_POR_PUNTO:
		return (
			ADVERTENCIA_CON_LLAMADOS if antecedentes.hubo_llamados() else ADVERTENCIA_SIN_LLAMADOS
		)
	return ADVERTENCIAS[medios]
