## El nodo que pide los sonidos adentro del motor: busca la fila, elige la voz y le pone el
## `stream` y el bus.
##
## **No verifica que suene, y no puede.** Está medido que en `--headless` —que es exactamente cómo
## corre el nodo `tests`— un `play()` deja `playing == false` doscientos frames después: el driver
## dummy no mezcla. El criterio obvio sería rojo permanente y el arreglo tentador sería apagar el
## test. Lo que este archivo deja verificable es **qué se le pidió al reproductor**: qué `stream`
## quedó puesto, por qué bus, en qué voz y en qué lugar.
class_name ReproductorDeSonidos
extends Node

signal sonido_pedido(evento: EntradaSonora.Evento)
signal sonido_rechazado(evento: EntradaSonora.Evento, motivo: Motivo)

## Por qué no sonó. Es un conjunto cerrado y por eso es un `enum`: un `String` suelto dejaría el
## aviso mudo justo donde el bug tampoco se ve.
enum Motivo { SIN_FILA, BUS_NO_DECLARADO, SIN_SONIDO, SIN_VOZ, SIN_POSICION }

## En la web no se crean buses en juego: el navegador inserta el nuevo en otro lugar que el motor,
## y desde ahí cada barra de volumen regula otro bus. Allá el sonido tapado sólo baja de volumen.
var filtra_con_buses := not OS.has_feature("web")
var _tabla: TablaDeSonidos = null
var _ronda := RondaDeVoces.new(RondaDeVoces.VOCES_DEL_LOCAL)
var _ronda_del_espacio := RondaDeVoces.new(RondaDeVoces.VOCES_DEL_LOCAL)
var _voces: Array[AudioStreamPlayer] = []
var _voces_del_espacio: Array[AudioStreamPlayer3D] = []

## Una voz plana por evento en bucle, creada la primera vez que se pide.
var _bucles: Dictionary = {}

## Los reproductores de cada evento en bucle que suena desde emisores.
var _emisores_en_bucle: Dictionary = {}

## Las posiciones de cada emisor de la escena, por su nombre.
var _posiciones: Dictionary = {}

var _suenan: Dictionary = {}
var _oyente := Vector3.ZERO

## Un contador de golpes por objeto, por su `get_instance_id()`: la regla es de cada objeto.
var _golpes: Dictionary = {}

## Lo que cada voz del espacio necesita para apagarse: su volumen y su bus sin obstáculos, el
## objeto que la produjo, su nivel de apagado, desde cuántos obstáculos no apaga más y su bus
## propio, si ya lo necesitó.
var _bases: Dictionary = {}
var _salidas: Dictionary = {}
var _origenes: Dictionary = {}
var _niveles: Dictionary = {}
var _maximos: Dictionary = {}
var _buses_propios: Dictionary = {}

## El sorteo de las variantes, y la última que sonó de cada fila.
var _azar := RandomNumberGenerator.new()
var _anteriores: Dictionary = {}


## Las voces se crean acá y no en el `.tscn`: cuántas hay lo dice `RondaDeVoces`, y ocho nodos
## escritos a mano en una escena serían ese número copiado donde nadie lo mira.
func _ready() -> void:
	for indice in range(_ronda.voces()):
		var voz := AudioStreamPlayer.new()
		voz.name = "Voz%d" % indice
		add_child(voz)
		_voces.append(voz)
	for indice in range(_ronda_del_espacio.voces()):
		var voz := AudioStreamPlayer3D.new()
		voz.name = "VozDelEspacio%d" % indice
		# Terminada, deja de tirar rayos en cada cuadro. Volver a pedirla la anota de nuevo.
		voz.finished.connect(voz_terminada.bind(voz))
		add_child(voz)
		_voces_del_espacio.append(voz)


## Los buses propios se crean en juego y se borran con el reproductor: si no, cada partida
## dejaría los suyos en el mezclador.
func _exit_tree() -> void:
	for nombre: String in _buses_propios.values():
		var indice := AudioServer.get_bus_index(nombre)
		if indice >= 0:
			AudioServer.remove_bus(indice)
	_buses_propios.clear()


## El tope se recalcula en cada cuadro porque el jugador camina. Sin cámara no hay oído.
func _process(_delta: float) -> void:
	if _emisores_en_bucle.is_empty():
		return
	var camara := get_viewport().get_camera_3d()
	if camara != null:
		actualizar_emisores(camara.global_position)


## El apagado va por cuadro de física porque tira rayos contra el mundo.
func _physics_process(delta: float) -> void:
	if _niveles.is_empty():
		return
	var camara := get_viewport().get_camera_3d()
	if camara != null:
		actualizar_apagado(camara.global_position, delta)


## Le entrega al reproductor la tabla de la partida.
func arrancar(tabla: TablaDeSonidos) -> void:
	_tabla = tabla


func tabla() -> TablaDeSonidos:
	return _tabla


## Fija la semilla del sorteo de variantes. En el juego queda la que el motor pone al azar.
func sembrar(semilla: int) -> void:
	_azar.seed = semilla
	_anteriores.clear()


## Anota los emisores fijos de la escena: cada hijo es un emisor, con su nombre, y suena desde
## sus propios hijos o, si no tiene, desde sí mismo.
func registrar_emisores(raiz: Node3D) -> void:
	for emisor: Node in raiz.get_children():
		var puntos: Array[Vector3] = []
		for punto: Node in emisor.get_children():
			puntos.append((punto as Node3D).global_position)
		if puntos.is_empty():
			puntos.append((emisor as Node3D).global_position)
		_posiciones[StringName(emisor.name)] = puntos


## Las voces planas que reparte la ronda, para que un caso pueda mirar qué quedó pedido.
func voces() -> Array[AudioStreamPlayer]:
	return _voces.duplicate()


## Las voces del espacio que reparte su ronda.
func voces_en_el_espacio() -> Array[AudioStreamPlayer3D]:
	return _voces_del_espacio.duplicate()


## La voz plana de un evento en bucle. Cada bucle tiene la suya: la música no corta al ambiente.
##
## Los bucles suenan como stream también en la web. Allá una muestra copia su buffer entero cada
## vez que se retoma, y salir de la pausa retomaba todos los bucles en el mismo cuadro.
func voz_en_bucle(evento: EntradaSonora.Evento) -> AudioStreamPlayer:
	if not _bucles.has(evento):
		var voz := AudioStreamPlayer.new()
		voz.name = "Bucle%d" % evento
		voz.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		add_child(voz)
		_bucles[evento] = voz
	return _bucles[evento]


## Los reproductores de un evento en bucle que suena desde emisores, uno por posición.
func emisores_en_bucle(evento: EntradaSonora.Evento) -> Array[AudioStreamPlayer3D]:
	var emisores: Array[AudioStreamPlayer3D] = []
	emisores.assign(_emisores_en_bucle.get(evento, []))
	return emisores


## Pide el sonido de un evento, y devuelve `true` **sólo si lo pidió**.
##
## Los rechazos se declaran por señal en vez de en silencio: un bus mal escrito cae a `Master`
## sin que el motor diga una palabra, y ésa es exactamente la falla que este método existe para
## cerrar. `lugar` es el objeto que lo produjo, si lo hay: una fila del espacio suena desde ahí.
func pedir(
	evento: EntradaSonora.Evento,
	sonoridad: EntradaSonora.Sonoridad = EntradaSonora.Sonoridad.NINGUNA,
	golpe: ContadorDeGolpes.Golpe = null,
	lugar: Node3D = null
) -> bool:
	var entrada := _fila_que_suena(evento, sonoridad)
	if entrada == null:
		return false
	if golpe == null:
		golpe = ContadorDeGolpes.pleno()
	if entrada.en_bucle:
		return _sonar_en_bucle(entrada)
	var voz: Node = null
	if entrada.posicional:
		var posiciones := _posiciones_de(entrada, lugar)
		if posiciones.is_empty():
			sonido_rechazado.emit(evento, Motivo.SIN_POSICION)
			return false
		voz = _siguiente(_voces_del_espacio, _ronda_del_espacio)
		if voz != null:
			(voz as AudioStreamPlayer3D).global_position = posiciones[0]
	else:
		voz = _siguiente(_voces, _ronda)
	if voz == null:
		sonido_rechazado.emit(evento, Motivo.SIN_VOZ)
		return false
	_poner(voz, entrada, _bus_filtrado(entrada.bus, golpe.corte_hz), golpe.volumen_db)
	if entrada.posicional:
		_preparar_apagado(voz, lugar, entrada.obstaculos_maximos)
	sonido_pedido.emit(evento)
	return true


## Pide el sonido de un evento que trae su origen: el objeto que lo produjo, si lo hay, y la
## rapidez de su contacto. La sonoridad sale del objeto, y el golpe de su contador.
##
## `del_tacho` es el contexto de un agarre que saca una bolsa del tacho: ese gesto suena con el
## sonido de sacar y no con el de alzar. Llega con el pedido, y el contador igual se reinicia.
func recibir(
	evento: EntradaSonora.Evento,
	origen: Object = null,
	rapidez: float = 0.0,
	del_tacho: bool = false
) -> bool:
	var datos := _datos_de(origen)
	if datos == null:
		return pedir(evento, EntradaSonora.Sonoridad.NINGUNA, null, origen as Node3D)
	var clave := origen.get_instance_id()
	if not _golpes.has(clave):
		_golpes[clave] = ContadorDeGolpes.new()
	var golpe: ContadorDeGolpes.Golpe = (_golpes[clave] as ContadorDeGolpes).al_evento(
		evento, rapidez
	)
	if golpe == null:
		return false
	if del_tacho and evento == EntradaSonora.Evento.OBJETO_AGARRADO:
		return pedir(EntradaSonora.Evento.BOLSA_SACADA)
	var sonoridad := EntradaSonora.Sonoridad.NINGUNA
	if EntradaSonora.EVENTOS_DE_OBJETO.has(evento):
		sonoridad = _sonoridad_de(origen, datos)
	return pedir(evento, sonoridad, golpe, origen as Node3D)


## Pausa los emisores que el tope deja afuera y suelta los que entran, según dónde está el oído.
func actualizar_emisores(oyente: Vector3) -> void:
	_oyente = oyente
	for evento: EntradaSonora.Evento in _emisores_en_bucle:
		var emisores: Array = _emisores_en_bucle[evento]
		var distancias: Array[float] = []
		for emisor: AudioStreamPlayer3D in emisores:
			distancias.append(emisor.global_position.distance_to(oyente))
		var suenan := EmisoresDelAmbiente.que_suenan(distancias, EmisoresDelAmbiente.TOPE)
		var primera := not _suenan.has(evento)
		var antes: Array = _suenan.get(evento, [])
		_suenan[evento] = suenan
		# Sólo se escribe lo que cambió: en la web, cada escritura de la pausa reinicia el sample y
		# copia su buffer entero. Escrita en cada cuadro, se llevaba casi toda la CPU.
		for indice in range(emisores.size()):
			var emisor := emisores[indice] as AudioStreamPlayer3D
			# A un emisor frenado no se le toca la pausa: escribirla lo haría sonar.
			if emisor.process_mode == Node.PROCESS_MODE_DISABLED:
				continue
			if primera or suenan.has(indice) != antes.has(indice):
				emisor.stream_paused = not suenan.has(indice)


## Frena o retoma los emisores de un bucle. Al retomar, el motor les quita la pausa a todos, y por
## eso el tope se vuelve a escribir entero.
func frenar_los_emisores(evento: EntradaSonora.Evento, modo: Node.ProcessMode) -> void:
	for emisor: AudioStreamPlayer3D in emisores_en_bucle(evento):
		emisor.process_mode = modo
	_suenan.erase(evento)
	actualizar_emisores(_oyente)


## Los índices de los emisores de ese bucle que dejó sonar el último tope. Se guardan aparte
## porque en headless el motor no recuerda la pausa de un reproductor que no mezcla.
func emisores_que_suenan(evento: EntradaSonora.Evento) -> Array[int]:
	var suenan: Array[int] = []
	suenan.assign(_suenan.get(evento, []))
	return suenan


## Acerca el apagado de cada voz del espacio a los obstáculos que hay entre ella y el oído.
func actualizar_apagado(oyente: Vector3, segundos: float) -> void:
	_oyente = oyente
	for clave: Variant in _niveles.keys():
		if not is_instance_valid(clave):
			_olvidar(clave)
			continue
		var voz := clave as AudioStreamPlayer3D
		if voz.stream == null or voz.stream_paused:
			continue
		if not is_instance_valid(_origenes[voz]):
			_origenes[voz] = null
		var cantidad := obstaculos_entre(oyente, voz.global_position, _origenes[voz])
		_niveles[voz] = ApagadoPorObstaculos.acercar(
			_niveles[voz], mini(cantidad, _maximos[voz]), segundos
		)
		_aplicar_apagado(voz)


## Cuántos obstáculos hay entre el oído y un sonido, hasta el máximo que apaga. `propio` es lo
## que produjo el sonido, que no se tapa a sí mismo.
func obstaculos_entre(oido: Vector3, sonido: Vector3, propio: Object) -> int:
	var espacio := get_viewport().world_3d.direct_space_state
	# El rayo sale del sonido: lo que lo encierra no lo tapa. Y sigue desde cada choque sin
	# excluir el cuerpo, porque un mismo sólido puede tener muchas paredes.
	var consulta := PhysicsRayQueryParameters3D.create(sonido, oido)
	# El hueco de la ventanilla sólo frena productos: el aire sigue abierto.
	consulta.collision_mask &= ~ReglasDeLosObjetos.CAPA_DEL_HUECO
	if propio is CollisionObject3D:
		consulta.exclude = [(propio as CollisionObject3D).get_rid()]
	var paso := (oido - sonido).normalized() * 0.01
	var entradas: Array[float] = []
	for _rayo in range(ApagadoPorObstaculos.MAXIMO * 4):
		var choque := espacio.intersect_ray(consulta)
		if choque.is_empty():
			break
		if _tapa(choque.collider):
			entradas.append(sonido.distance_to(choque.position))
		consulta.from = choque.position + paso
	return ApagadoPorObstaculos.contar(entradas)


## Corta un bucle.
func callar(evento: EntradaSonora.Evento) -> void:
	voz_en_bucle(evento).stream = null
	for emisor: AudioStreamPlayer3D in _emisores_en_bucle.get(evento, []):
		_olvidar(emisor)
		emisor.queue_free()
	_emisores_en_bucle.erase(evento)
	_suenan.erase(evento)


## Deja todas las voces sin nada pedido.
##
## Se limpia el `stream` y no se llama a `stop()`: `stop()` deja el stream puesto, y lo que un
## caso puede leer en headless es justamente el stream. Con `stop()` el silencio no sería
## verificable.
func silenciar() -> void:
	for voz in _voces:
		voz.stream = null
	for voz in _voces_del_espacio:
		voz.stream = null
	for evento: EntradaSonora.Evento in _bucles.keys() + _emisores_en_bucle.keys():
		callar(evento)


## La fila de ese par si puede sonar, o `null` después de declarar por qué no.
func _fila_que_suena(
	evento: EntradaSonora.Evento, sonoridad: EntradaSonora.Sonoridad
) -> EntradaSonora:
	if _tabla == null:
		push_error("Reproductor sin arrancar: revisar audio_del_almacen.gd")
		return null
	var entrada := _tabla.de(evento, sonoridad)
	var motivo := -1
	if entrada == null:
		motivo = Motivo.SIN_FILA
	elif not entrada.es_valida():
		motivo = Motivo.BUS_NO_DECLARADO
	elif not entrada.tiene_sonido():
		motivo = Motivo.SIN_SONIDO
	if motivo < 0:
		return entrada
	sonido_rechazado.emit(evento, motivo)
	return null


## Un bucle plano suena en su voz; uno del espacio, en un reproductor por posición de su emisor.
## Si ya suena, no empieza de nuevo.
func _sonar_en_bucle(entrada: EntradaSonora) -> bool:
	if not entrada.posicional:
		var voz := voz_en_bucle(entrada.evento)
		if voz.stream == entrada.variante(0):
			return true
		_poner(voz, entrada, entrada.bus, 0.0)
		sonido_pedido.emit(entrada.evento)
		return true
	if _emisores_en_bucle.has(entrada.evento):
		return true
	var posiciones := _posiciones_de(entrada, null)
	if posiciones.is_empty():
		sonido_rechazado.emit(entrada.evento, Motivo.SIN_POSICION)
		return false
	var emisores: Array[AudioStreamPlayer3D] = []
	for posicion in posiciones:
		var emisor := AudioStreamPlayer3D.new()
		emisor.name = "Emisor%d_%d" % [entrada.evento, emisores.size()]
		emisor.max_distance = entrada.alcance
		emisor.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		add_child(emisor)
		emisor.global_position = posicion
		_poner(emisor, entrada, entrada.bus, EmisoresDelAmbiente.VOLUMEN_DB)
		_preparar_apagado(emisor, null, entrada.obstaculos_maximos)
		emisores.append(emisor)
	_emisores_en_bucle[entrada.evento] = emisores
	actualizar_emisores(_oyente)
	sonido_pedido.emit(entrada.evento)
	return true


## Anota lo que la voz necesita para apagarse, y la apaga ya: un sonido que empieza del otro
## lado de una pared empieza apagado, sin transición.
func _preparar_apagado(voz: AudioStreamPlayer3D, origen: Object, maximo: int) -> void:
	_bases[voz] = voz.volume_db
	_maximos[voz] = maximo
	_salidas[voz] = voz.bus
	_origenes[voz] = origen
	var camara := get_viewport().get_camera_3d()
	var oido := camara.global_position if camara != null else _oyente
	var cantidad := obstaculos_entre(oido, voz.global_position, origen)
	_niveles[voz] = float(mini(cantidad, maximo))
	_aplicar_apagado(voz)


## Un reproductor del motor no filtra solo: el pasa-bajos vive en un bus propio de la voz, que
## manda al bus de su fila. Sin obstáculos, la voz sale directo por el de su fila.
func _aplicar_apagado(voz: AudioStreamPlayer3D) -> void:
	var nivel: float = _niveles[voz]
	var salida: String = _salidas[voz]
	var volumen: float = _bases[voz] + ApagadoPorObstaculos.volumen_db(nivel)
	if voz.volume_db != volumen:
		voz.volume_db = volumen
	if nivel <= 0.0 or not filtra_con_buses:
		if voz.bus != salida:
			voz.bus = salida
		return
	if not _buses_propios.has(voz):
		_buses_propios[voz] = "Apagado %d" % voz.get_instance_id()
		_agregar_bus(_buses_propios[voz], AudioEffectLowPassFilter.new())
	var indice := AudioServer.get_bus_index(_buses_propios[voz])
	_mandar(indice, salida)
	var filtro := AudioServer.get_bus_effect(indice, 0) as AudioEffectLowPassFilter
	filtro.cutoff_hz = ApagadoPorObstaculos.corte_hz(nivel)
	if voz.bus != _buses_propios[voz]:
		voz.bus = _buses_propios[voz]


## Una voz del espacio que terminó deja de medir obstáculos hasta que se la vuelva a pedir.
func voz_terminada(voz: AudioStreamPlayer3D) -> void:
	_olvidar(voz)


## Suelta lo anotado de una voz que ya no existe o que terminó. Su bus propio se borra con el
## reproductor.
func _olvidar(voz: Object) -> void:
	_bases.erase(voz)
	_salidas.erase(voz)
	_origenes.erase(voz)
	_niveles.erase(voz)
	_maximos.erase(voz)


## Si ese cuerpo tapa el sonido: lo fijo, salvo una puerta abierta.
func _tapa(cuerpo: Object) -> bool:
	if cuerpo.has_method(ApagadoPorObstaculos.METODO_DE_LA_PUERTA):
		var puerta := cuerpo.call(ApagadoPorObstaculos.METODO_DE_LA_PUERTA) as Puerta
		return puerta != null and not puerta.abierta()
	return cuerpo is StaticBody3D


## Desde dónde suena una fila del espacio: el objeto, si lo hay, o las posiciones de su emisor.
func _posiciones_de(entrada: EntradaSonora, lugar: Node3D) -> Array[Vector3]:
	var posiciones: Array[Vector3] = []
	if is_instance_valid(lugar) and lugar.is_inside_tree():
		posiciones.append(lugar.global_position)
		return posiciones
	posiciones.assign(_posiciones.get(entrada.emisor, []))
	return posiciones


## La voz que sigue en esa ronda, o `null` si la ronda está vacía.
func _siguiente(voces_de_la_ronda: Array, ronda: RondaDeVoces) -> Node:
	var indice := ronda.siguiente()
	if indice < 0:
		return null
	return voces_de_la_ronda[indice]


## Una voz plana y una del espacio no comparten una clase del motor, pero sí estas propiedades.
func _poner(voz: Node, entrada: EntradaSonora, bus: String, volumen_db: float) -> void:
	var indice := EleccionDeVariante.siguiente(
		entrada.cantidad_de_variantes(), _anteriores.get(entrada, -1), _azar
	)
	_anteriores[entrada] = indice
	voz.set(&"stream", entrada.variante(indice))
	voz.set(&"bus", bus)
	voz.set(&"volume_db", volumen_db + entrada.volumen_db)
	voz.call(&"play")


## Los datos de dominio del objeto que produjo el evento, o `null` si no es un objeto.
func _datos_de(origen: Object) -> ObjetoDelAlmacen:
	# Se leen los datos y no se interactúa: interactuar es un gesto, y sobre una puerta la abre.
	if not is_instance_valid(origen) or not ReglasDeLosObjetos.PROPIEDAD_DATOS in origen:
		return null
	return origen.get(ReglasDeLosObjetos.PROPIEDAD_DATOS) as ObjetoDelAlmacen


## Cómo suena el objeto ahora: la de su propia instancia si la declara, y si no la de sus datos.
func _sonoridad_de(origen: Object, datos: ObjetoDelAlmacen) -> EntradaSonora.Sonoridad:
	if EntradaSonora.PROPIEDAD_SONORIDAD_VIGENTE in origen:
		var vigente: EntradaSonora.Sonoridad = origen.get(EntradaSonora.PROPIEDAD_SONORIDAD_VIGENTE)
		if vigente != EntradaSonora.Sonoridad.NINGUNA:
			return vigente
	return datos.sonoridad


## El bus por el que sale un sonido con ese corte pasa-altos. Sin corte es el bus de la fila.
##
## Un reproductor del motor no filtra solo: el filtro vive en un bus. Se crea uno por corte, la
## primera vez que se pide, y manda al bus de la fila para que su volumen siga mandando.
func _bus_filtrado(bus: String, corte_hz: float) -> String:
	if corte_hz <= 0.0 or not filtra_con_buses:
		return bus
	var nombre := "%s · pasa-altos %d Hz" % [bus, int(corte_hz)]
	if AudioServer.get_bus_index(nombre) < 0:
		var filtro := AudioEffectHighPassFilter.new()
		filtro.cutoff_hz = corte_hz
		_mandar(_agregar_bus(nombre, filtro), bus)
	return nombre


## El mezclador corre en otro hilo, y `set_bus_send()` no toma su candado: cambiar el envío
## mientras mezcla hace caer el motor. Esto se pide en cada cuadro, así que el candado se toma
## sólo si la salida cambió.
func _mandar(indice: int, salida: String) -> void:
	if AudioServer.get_bus_send(indice) == salida:
		return
	AudioServer.lock()
	AudioServer.set_bus_send(indice, salida)
	AudioServer.unlock()


## `add_bus()` tampoco toma el candado.
func _agregar_bus(nombre: String, filtro: AudioEffect) -> int:
	AudioServer.lock()
	AudioServer.add_bus()
	var indice := AudioServer.bus_count - 1
	AudioServer.set_bus_name(indice, nombre)
	AudioServer.add_bus_effect(indice, filtro)
	AudioServer.unlock()
	return indice
