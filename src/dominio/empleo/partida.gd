# gdlint:ignore=max-public-methods
## Lo que dura más que una noche: qué jornada va, el legajo que se arrastra y cómo termina todo.
##
## **Es la pieza que hace jugable la regla del despido.** Hasta acá el legajo vivía adentro del
## script de la escena y moría con ella, así que `despedido()` no podía devolver `true` jugando:
## la regla estaba en verde en los tests y muerta en la build. Con la partida el mismo legajo
## cruza todas las jornadas y el despido se alcanza.
##
## **Va en `dominio/` y no en un autoload**, y está medido por qué: el gate de tests no mira
## `escenas/`, así que «qué jornada va» escrito ahí nace sin test; y un autoload es peor, porque
## el gate de capas no puede verlo. Este spec no agrega el primero.
##
## Abre y cierra jornadas, pero **no las hace correr**: el tiempo lo trae `sistemas/` y entra
## por `cerrar_la_jornada()` ya convertido en cuántas tareas se cumplieron.
class_name Partida
extends RefCounted

## Los estados en los que puede estar una partida. Es un conjunto cerrado y por eso es un
## `enum`: un `String` suelto dejaría al `if` del menú sin entrar nunca, sin decir una palabra.
enum Final {
	EN_CURSO,
	CONTRATO_CUMPLIDO,
	DESPEDIDO,
	JEFE_SABOTEADOR,
	JEFE_INCOMPETENTE,
	LOCURA_PARANOICA,
}
enum Llamado {
	LOCAL_DESORDENADO,
	OBJETO_AFUERA,
	PAPEL_EN_EL_INODORO,
	OBJETO_TIRADO,
	HELADERAS_ABIERTAS,
}
enum RegistroDePoetico { RECHAZADO, ANOTADO, REPETIDO }

const ReglasDelCierre := preload("res://src/dominio/almacen/reglas_del_cierre.gd")

## Con qué objeto en la mano se abre la puerta de la oficina del jefe, y de qué pista es la acción
## de abrirla (BR-PLY-060, BR-INV-142, BR-INV-145).
const PALANCA := &"palanca"
const LLAVE := &"llave"

## A qué final lleva abrir la oficina del jefe con cada objeto (BR-SHF-060, BR-SHF-061).
const _FINAL_DE_LA_OFICINA: Dictionary[StringName, Final] = {
	PALANCA: Final.JEFE_SABOTEADOR,
	LLAVE: Final.JEFE_INCOMPETENTE,
}

## La última noche de la prueba: de ahí sale el resultado que la primera jornada completa hereda.
const _ULTIMA_DE_LA_PRUEBA := ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA - 1

var expediente: Expediente:
	get:
		return _expediente
	set(_nuevo):
		push_error("El expediente pertenece a la partida y no se sustituye")

## Memoria viva de interacciones, fiados, regalos e indicios que cruza entre noches.
var memoria: MemoriaDelLocal = MemoriaDelLocal.new()

## La reflexión de la última noche cerrada, o `null` si esa noche no tiene o la partida terminó.
var reflexion: ReflexionDeCierre:
	get:
		return _reflexion
	set(_nueva):
		push_error("La reflexión la abre el cierre de la jornada y no se sustituye")

## Las noches de prueba ya cerradas, por jornada (BR-EMP-041).
var noches_de_prueba: Dictionary[int, ResultadoDeLaNoche]:
	get:
		return _noches_de_prueba.duplicate()
	set(_nuevas):
		push_error("Las noches de prueba las anota el cierre de la jornada y no se sustituyen")

## Con qué sortea la partida lo que no se decide al diseñar: los pedidos de las jornadas 3 a 5.
## Se fija al empezar y cruza el guardado, así que reintentar o continuar sortea lo mismo.
var semilla: int:
	get:
		return _semilla
	set(_nueva):
		push_error("La semilla se fija al empezar la partida y no se sustituye")

## Si al cerrar la noche quedó una bolsa afuera: cambia la Tarea 5 de la devolución. Como los
## llamados, sólo se anota con la jornada abierta.
var bolsa_afuera := false:
	set(valor):
		bolsa_afuera = valor and _jornada_abierta and not terminada()

## Dónde quedó un vencido sin desechar al cerrar la noche: dentro del local —en la góndola, en la
## mano o suelto— o afuera. Cambian la Tarea 5 de la devolución. Como los llamados, sólo se anotan
## con la jornada abierta.
var vencido_en_el_local := false:
	set(valor):
		vencido_en_el_local = valor and _jornada_abierta and not terminada()

var vencido_afuera := false:
	set(valor):
		vencido_afuera = valor and _jornada_abierta and not terminada()

## Si el último pedido enviado con wifi al proveedor no era el de las cajas vacías: cambia la Tarea
## 5 de la devolución. Como los llamados, sólo se anota con la jornada abierta.
var pedido_equivocado := false:
	set(valor):
		pedido_equivocado = valor and _jornada_abierta and not terminada()

## Las clases de desorden con que cerró la noche. Asignarlas anota el llamado por desorden; sin
## clases no hay desorden. Como los llamados, sólo se anotan con la jornada abierta.
var clases_de_desorden: Array[ReglasDelCierre.Clase]:
	get:
		return _clases_de_desorden.duplicate()
	set(clases):
		if clases.is_empty():
			return
		anotar_llamado(Llamado.LOCAL_DESORDENADO)
		if _llamados.has(Llamado.LOCAL_DESORDENADO):
			_clases_de_desorden = clases.duplicate()

## Dónde estaba cada caja del depósito al cerrar la última jornada (BR-SAV-022). Una partida
## nueva no trae ninguna, y el cierre las anota.
var poses_de_las_cajas: Dictionary[Producto.Id, Transform3D]:
	get:
		return _poses_de_las_cajas.duplicate()
	set(nuevas):
		_poses_de_las_cajas = nuevas.duplicate()

## Los números de ticket ya sorteados: ninguno se repite en la partida.
var numeros_de_ticket := NumerosDeTicket.new()

## Si ya se mostró el pensamiento de la primera pista anotada (BR-SUB-016).
var primera_pista_pensada := false

## Si la vista ya se giró deslizando el dedo, y la indicación que lo pide no vuelve.
var vista_deslizada := false

var _expediente: Expediente
var _legajo: Legajo
var _jornada: int = ReglasDeLaPartida.PRIMERA_JORNADA
var _obligatorias: Array[Tarea] = []
var _jornada_abierta: bool = false
var _final: Final = Final.EN_CURSO
var _llamados: Array[Llamado] = []
var _clases_de_desorden: Array[ReglasDelCierre.Clase] = []
var _antecedentes := Antecedentes.new()
var _devoluciones: Array[Mensaje] = []
var _mopa_secada := false
var _poetico_usado_en: Array[int] = []
var _reflexion: ReflexionDeCierre = null
var _noches_de_prueba: Dictionary[int, ResultadoDeLaNoche] = {}
var _semilla: int = 0
var _poses_de_las_cajas: Dictionary[Producto.Id, Transform3D] = {}


func anotar_uso_de_poetico(
	identidad: StringName, resultado: ReglasDeLaLimpieza.Resultado, permitido: bool
) -> RegistroDePoetico:
	if (
		not permitido
		or not _jornada_abierta
		or terminada()
		or resultado != ReglasDeLaLimpieza.Resultado.BALDE_TENIDO
		or not AnomaliasDeLaJornada.sustituye_azul(identidad, _jornada)
	):
		return RegistroDePoetico.RECHAZADO
	if uso_de_poetico_en(_jornada):
		return RegistroDePoetico.REPETIDO
	_poetico_usado_en.append(_jornada)
	return RegistroDePoetico.ANOTADO


func uso_de_poetico_en(jornada: int) -> bool:
	return _poetico_usado_en.has(jornada)


func anotar_llamado(llamado: Llamado) -> void:
	if not _jornada_abierta or terminada() or _llamados.has(llamado):
		return
	_llamados.append(llamado)


func medios() -> int:
	return _legajo.medios()


func llamados() -> Array[Llamado]:
	return _llamados.duplicate()


## La partida del primer día: legajo limpio y la primera jornada por abrir.
##
## El constructor recibe el legajo en vez de armarlo para que el 019 pueda restaurar uno que
## viene de disco sin abrirle una segunda puerta a esta clase.
static func nueva() -> Partida:
	return Partida.new(Legajo.new())


## La partida de un guardado. Un diccionario vacío da la partida nueva.
static func desde(datos: Dictionary) -> Partida:
	var saneado := PartidaSerializada.sanear(datos)
	var medios: int = saneado[PartidaSerializada.clave(PartidaSerializada.Campo.MEDIOS)]
	var legajo := Legajo.con_medios(medios)
	legajo.restaurar_la_prueba(
		saneado[PartidaSerializada.clave(PartidaSerializada.Campo.APERCIBIMIENTOS_DE_LA_PRUEBA)],
		saneado[PartidaSerializada.clave(PartidaSerializada.Campo.ULTIMA_DE_LA_PRUEBA_COMPLETA)]
	)
	var partida := Partida.new(legajo)
	partida._jornada = saneado[PartidaSerializada.clave(PartidaSerializada.Campo.JORNADA)]
	partida._antecedentes = Antecedentes.desde(saneado)
	for dato: Variant in saneado[PartidaSerializada.clave(PartidaSerializada.Campo.DEVOLUCIONES)]:
		var mensaje := Mensaje.desde_datos(dato)
		if mensaje != null:
			partida._devoluciones.append(mensaje)
	partida._mopa_secada = saneado[PartidaSerializada.clave(PartidaSerializada.Campo.MOPA_SECADA)]
	partida.primera_pista_pensada = saneado[PartidaSerializada.clave(
		PartidaSerializada.Campo.PRIMERA_PISTA_PENSADA
	)]
	partida.vista_deslizada = saneado[PartidaSerializada.clave(
		PartidaSerializada.Campo.VISTA_DESLIZADA
	)]
	var guardada: int = saneado[PartidaSerializada.clave(PartidaSerializada.Campo.SEMILLA)]
	if guardada > 0:
		partida._semilla = guardada
	var noches: Dictionary = saneado[PartidaSerializada.clave(
		PartidaSerializada.Campo.NOCHES_DE_PRUEBA
	)]
	for jornada: Variant in noches:
		var noche := ResultadoDeLaNoche.desde_datos(noches[jornada])
		if jornada is int and _es_de_prueba(jornada) and noche != null:
			partida._noches_de_prueba[jornada] = noche
	partida._poses_de_las_cajas = _poses_validas(
		saneado[PartidaSerializada.clave(PartidaSerializada.Campo.POSES_DE_LAS_CAJAS)]
	)
	partida._restaurar_la_investigacion(saneado)
	partida.memoria.cargar_diccionario(
		saneado[PartidaSerializada.clave(PartidaSerializada.Campo.MEMORIA_VIVA)]
	)
	return partida


func _restaurar_la_investigacion(saneado: Dictionary) -> void:
	var notas := PackedStringArray()
	var horas: Dictionary[String, String] = {}
	for dato: Variant in saneado[PartidaSerializada.clave(PartidaSerializada.Campo.NOTAS)]:
		var nota := Mensaje.desde_datos(dato)
		if nota != null:
			notas.append(nota.identidad)
			horas[nota.identidad] = nota.hora
	ReflexionDeCierre.restaurar_notas(_expediente, notas)
	var identidades := PackedStringArray()
	for dato: Variant in saneado[PartidaSerializada.clave(PartidaSerializada.Campo.EXPEDIENTE)]:
		if dato is String:
			identidades.append(dato)
	_expediente.restaurar(
		identidades,
		saneado[PartidaSerializada.clave(PartidaSerializada.Campo.ELECCIONES)],
		saneado[PartidaSerializada.clave(PartidaSerializada.Campo.SORTEOS)]
	)
	_expediente.fijar_horas(horas)
	var pendiente: int = saneado[PartidaSerializada.clave(
		PartidaSerializada.Campo.CIERRE_PENDIENTE
	)]
	if pendiente == _jornada - 1:
		_reflexion = ReflexionDeCierre.para(pendiente, _expediente)


static func _poses_validas(crudas: Dictionary) -> Dictionary[Producto.Id, Transform3D]:
	var validas: Dictionary[Producto.Id, Transform3D] = {}
	for id: Variant in crudas:
		var pose: Variant = crudas[id]
		if (
			id is int
			and Producto.Id.values().has(id)
			and pose is Transform3D
			and (pose as Transform3D).is_finite()
		):
			validas[id] = pose
	return validas


## Si la mopa ya se secó una vez en la partida y se mostró su pensamiento (BR-SUB-014).
func mopa_secada() -> bool:
	return _mopa_secada


func anotar_mopa_secada() -> void:
	_mopa_secada = true


func _init(legajo: Legajo) -> void:
	_legajo = legajo
	_expediente = Expediente.new(CasoDeInvestigacion.de_la_partida())
	var azar := RandomNumberGenerator.new()
	azar.randomize()
	# Cero es lo que trae un guardado sin semilla, y por eso no sirve de semilla.
	_semilla = maxi(absi(azar.seed), 1)


## El legajo que la partida recibió, **la misma instancia** y no una copia. Con una copia, un
## legajo restaurado acumularía sobre otro objeto y la historia guardada no despediría a nadie.
func legajo() -> Legajo:
	return _legajo


## Los apercibimientos enteros acumulados, para el comentario del jefe.
##
## Existe para que el cableado de la escena no tenga que encadenar dos llamadas hasta el legajo:
## quienes lo leen necesitan el número, no la pieza que lo lleva.
func apercibimientos() -> int:
	return _legajo.apercibimientos()


static func _es_de_prueba(jornada: int) -> bool:
	return (
		jornada >= ReglasDeLaPartida.PRIMERA_JORNADA
		and jornada < ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA
	)


## Las cuentas que la devolución lee entre noches, con la última noche cerrada ya anotada.
func antecedentes() -> Antecedentes:
	return _antecedentes


## Los mensajes de las devoluciones recibidas, en el orden en que llegaron.
func mensajes_del_jefe() -> PackedStringArray:
	var textos := PackedStringArray()
	for mensaje: Mensaje in _devoluciones:
		textos.append(mensaje.texto)
	return textos


func devoluciones_del_jefe() -> Array[Mensaje]:
	return _devoluciones.duplicate()


func datos_de_devoluciones() -> Array:
	var datos: Array = []
	for mensaje: Mensaje in _devoluciones:
		datos.append(mensaje.a_datos())
	return datos


func jornada() -> int:
	return _jornada


func final() -> Final:
	return _final


func terminada() -> bool:
	return _final != Final.EN_CURSO


## Si la noche en curso es la última que el contrato pide.
##
## La cuenta sale de las dos constantes y nunca de un número escrito acá: la partida numera
## desde `PRIMERA_JORNADA`, así que la última es esa más las que faltan.
func es_la_ultima_jornada() -> bool:
	var ultima := ReglasDeLaPartida.PRIMERA_JORNADA + ReglasDeLaPartida.JORNADAS_DE_LA_PARTIDA - 1
	return _jornada == ultima


## Las obligatorias de la jornada abierta, para que quien la haga correr cuente contra las
## mismas instancias que el turno está contando.
func obligatorias() -> Array[Tarea]:
	return _obligatorias


## Abre la noche y entrega su turno.
##
## **Las obligatorias se piden de nuevo en cada jornada, y ésa es la razón de ser de esta
## función.** Reusar la lista de ayer arrancaría la noche siguiente con las tareas ya
## completadas: la jornada empezaría ganada, sin un solo error y sin un solo rojo.
##
## Sobre una partida terminada no abre y devuelve `null`, por el mismo motivo que el guard de
## `cerrar_la_jornada()`: la puerta es pública y el 017 la va a tocar desde una pantalla. Sin
## esto, una noche jugada después del despido avanzaría una partida ya terminada.
func abrir_la_jornada() -> Turno:
	if terminada():
		return null
	_llamados.clear()
	_clases_de_desorden.clear()
	bolsa_afuera = false
	vencido_en_el_local = false
	vencido_afuera = false
	pedido_equivocado = false
	_obligatorias = Apertura.obligatorias(_jornada)
	_expediente.sortear_camino(_jornada, _azar_del_camino())
	_jornada_abierta = true
	return Apertura.turno_de_la_jornada(_obligatorias)


## Anota la noche y avanza, o termina la partida.
##
## El guard de `_jornada_abierta` es lo que hace que la puerta sea idempotente: es pública, y el
## 017 la va a tocar desde una pantalla. Sin él, un segundo cierre anota una jornada que nadie
## jugó, con la banda que le toque.
##
## **El despido se pregunta antes que el contrato cumplido**, y no es un detalle de orden: la
## última noche puede cerrar mal justo cuando el legajo llega al tope, y ahí felicitar a alguien
## recién echado sería la lectura equivocada de las dos condiciones a la vez.
##
## Los clientes mal atendidos los cuenta la ventanilla y entran por parámetro: la partida no
## sabe cuántos vinieron. Sólo pesan en la prueba, donde cada uno suma como una falla.
func cerrar_la_jornada(
	cumplidas: int, clientes_mal_atendidos: int = 0, hora_del_cierre: String = ""
) -> void:
	if not _jornada_abierta:
		return
	_jornada_abierta = false
	var cerrada := _jornada
	var medios_antes := _legajo.medios()
	var sin_cumplir: Array[Tarea.Tipo] = []
	for tarea: Tarea in _obligatorias:
		if not tarea.completada():
			sin_cumplir.append(tarea.tipo())
	if _es_de_prueba(cerrada):
		var noche := ResultadoDeLaNoche.new(clientes_mal_atendidos, sin_cumplir)
		_noches_de_prueba[cerrada] = noche
		_legajo.registrar_prueba(noche.fallas())
	else:
		_legajo.registrar(cumplidas, _obligatorias.size(), _llamados.size())
		_antecedentes.anotar_noche(sin_cumplir, _llamados, _legajo.medios() - medios_antes)
	var completa := (
		Consecuencias.consecuencia_de(cumplidas, _obligatorias.size())
		== Consecuencias.Banda.NINGUNA
	)
	if cerrada == _ULTIMA_DE_LA_PRUEBA:
		_legajo.cerrar_la_prueba(completa)
	if _despedido_al_cerrar(cerrada):
		_final = Final.DESPEDIDO
	elif es_la_ultima_jornada():
		_final = _final_del_contrato_cumplido()
	else:
		if cerrada == _ULTIMA_DE_LA_PRUEBA:
			_legajo.empezar_las_jornadas_completas()
		_jornada += 1
	_reflexion = (
		null if terminada() else ReflexionDeCierre.para(cerrada, _expediente, hora_del_cierre)
	)
	# Después de anotar la noche: la devolución lee las cuentas que ya la incluyen.
	_devoluciones.append_array(DevolucionDelJefe.new(cerrada, self).mensajes_fechados())


## La puerta de la oficina del jefe se abrió en la jornada 7 con `con` en la mano, la palanca o la
## llave (BR-SHF-060, BR-SHF-061): registra su pista y termina la jornada y la partida en ese
## momento, sin cierre, sin devolución y sin evaluar la noche. Devuelve si terminó; con otro objeto,
## sin la pista activa o con la jornada cerrada, no cambia nada.
func abrir_la_oficina_del_jefe(con: StringName, hora: String = "") -> bool:
	if terminada() or not _jornada_abierta or not _FINAL_DE_LA_OFICINA.has(con):
		return false
	var resultado := _expediente.registrar_por_canal(con, Pista.Canal.ACCION, _jornada, hora)
	if resultado == Expediente.Resultado.DESCONOCIDA:
		return false
	_jornada_abierta = false
	_reflexion = null
	_final = _FINAL_DE_LA_OFICINA[con]
	return true


## El azar de esta jornada sale de la semilla de la partida: con la misma, sale el mismo camino.
func _azar_del_camino() -> RandomNumberGenerator:
	var azar := RandomNumberGenerator.new()
	azar.seed = hash([_semilla, _jornada])
	return azar


## Con el contrato cumplido, una sola pista en toda la partida basta para que la investigación quede
## incompleta (BR-INV-103). Elegir una hipótesis sin pista no cuenta: no entra en `identidades()`.
func _final_del_contrato_cumplido() -> Final:
	if _expediente.identidades().is_empty():
		return Final.CONTRATO_CUMPLIDO
	return Final.LOCURA_PARANOICA


func _despedido_al_cerrar(cerrada: int) -> bool:
	if cerrada < _ULTIMA_DE_LA_PRUEBA:
		return false
	if cerrada == _ULTIMA_DE_LA_PRUEBA:
		return _legajo.perdio_la_prueba()
	return _legajo.despedido()
