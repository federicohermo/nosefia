## El soporte de la atención: cablea persona, diálogo y objetos recibidos.
##
## **No decide nada sobre el juego.** A quién hay que atender, cuánto marca la caja y cuándo la
## obligatoria queda cumplida son preguntas del dominio; qué señal va con qué método es lo único
## que se decide acá.
##
## El jugador encuadra sólo su cámara por una puerta propia, sin escribir el cuerpo desde acá.
## El control conserva sus ángulos; al salir la vista recupera su reposo y su orientación efectiva.
## Dintel y antepecho se leen a su profundidad real; la base enterrada no es visible.
##
## **El reloj está acá para cerrar el panel cuando la noche termina**, no para pausarlo: si la
## ventanilla se quedara abierta encima de la placa de cierre, el jugador vería las dos y no
## tendría cómo sacar la de arriba.
##
## Va en `puestos/` y no en `objetos/`, que es el criterio de esa carpeta —cuántas instancias
## hay—: hay una sola y llega cableada.
extends StaticBody3D

signal entregas_abandonadas(cuerpos: Array[Node3D])
## Sale una vez por compra vencida, con lo que el comprador ya había recibido: el aviso de salida
## espera a saber si quedaron productos sobre el apoyo.
signal comprador_se_fue(comprador: Comprador, dejo_productos: bool)
## Sale con la identidad de la pista cuando el jugador pulsa su fragmento en el diálogo.
signal pista_pedida(identidad: String)
## Sale cuando la ventanilla se abre (`true`) o se cierra (`false`).
signal dialogo_cambiado(abierto: bool)

## El script del jugador se preloadea para poder tiparlo: los scripts de `escenas/` son cáscara y
## no declaran `class_name`, así que sin esto el tipo estático sería `CharacterBody3D` y llamarle
## `suspender()` no compilaría.
const JugadorDelLocal := preload("res://src/escenas/jugador.gd")
const CompradorEnRetirada := preload("res://src/escenas/objetos/comprador_en_retirada.gd")
const CompradorInteractuable := preload("res://src/escenas/objetos/comprador_interactuable.gd")
const RUTAS_DE_ANIMACIONES := {
	DialogosDeCompradores.Personaje.TIN: "res://assets/characters/martin/idle.tres",
	DialogosDeCompradores.Personaje.TIA: "res://assets/characters/tiago/idle.tres",
	DialogosDeCompradores.Personaje.FEDE: "res://assets/characters/fede/idle.tres",
	DialogosDeCompradores.Personaje.MIA: "res://assets/characters/mia/idle.tres",
	DialogosDeCompradores.Personaje.CAMI: "res://assets/characters/cami/idle.tres",
}

## El hueco de la pared desde el puesto, con los bordes metidos en la pared. Su cara de adentro cae
## donde termina el local: lo frenado no llega a apoyarse en el marco, que ya cuenta como afuera.
const VOLUMEN_DEL_HUECO := AABB(Vector3(-0.75, -0.05, -0.1), Vector3(1.5, 1.44, 0.1))

@export var jugador: JugadorDelLocal
@export var reloj: RelojDelTurno
@export var atenciones: Ventanilla
@export var panel: PanelDeLaVentanilla
@export var borde_superior: Marker3D
@export var antepecho: MeshInstance3D
@export var comprador_visible: AnimatedSprite3D
@export var apoyo_de_entregas: Marker3D
@export var objetivo: CompradorInteractuable
@export var acceso_al_cobro: CollisionShape3D

## Si el panel está abierto ahora mismo. Es estado de cáscara —qué ventana hay arriba— y no una
## regla del juego: a quién hay que atender lo sigue contestando el dominio.
var _abierta := false
var _recibidos: Dictionary[Comprador, Array] = {}
var _imagen_de: Atencion = null
var _retiradas: Array[CompradorEnRetirada] = []
var _entrada: Tween
var _posicion_de_espera: Vector3
var _hueco: StaticBody3D
var _animaciones: Dictionary[DialogosDeCompradores.Personaje, SpriteFrames] = {}


func _ready() -> void:
	add_to_group(BotonesTactiles.GRUPO_CON_SALIDA)
	_posicion_de_espera = comprador_visible.position
	_armar_el_hueco()
	objetivo.atenciones = atenciones
	objetivo.manos = jugador.agarre.manos()
	objetivo.interaccion_pedida.connect(_al_pulsar)
	jugador.agarre.objeto_soltado.connect(_al_soltar)
	reloj.turno_cerrado.connect(_al_cerrar_el_turno)
	panel.cobro_pedido.connect(atenciones.pedir_cobrar)
	panel.despacho_pedido.connect(atenciones.pedir_despachar_sin_vender)
	panel.pista_pedida.connect(pista_pedida.emit)
	atenciones.comprador_llegado.connect(_al_llegar_un_comprador)
	atenciones.cobro_rechazado.connect(_al_rechazarse_el_cobro)
	atenciones.atencion_despachada.connect(_al_despacharse)
	atenciones.ventanilla_vacia.connect(panel.mostrar_sin_nadie)
	atenciones.presentacion_cambiada.connect(_repintar)
	atenciones.comprador_vencido.connect(_al_vencer)
	atenciones.jornada_preparada.connect(_al_preparar)
	atenciones.conversacion_terminada.connect(cerrar)


## Con un comprador, ningún producto atraviesa la abertura: ni el soltado ni el que rueda. Lo demás
## no mira esta capa y sigue saliendo.
func _armar_el_hueco() -> void:
	var caja := BoxShape3D.new()
	caja.size = VOLUMEN_DEL_HUECO.size
	var forma := CollisionShape3D.new()
	forma.shape = caja
	forma.position = VOLUMEN_DEL_HUECO.get_center()
	_hueco = StaticBody3D.new()
	_hueco.collision_layer = 0
	_hueco.collision_mask = 0
	_hueco.add_child(forma)
	add_child(_hueco)
	comprador_visible.visibility_changed.connect(_al_cambiar_la_presencia)


func _al_cambiar_la_presencia() -> void:
	_hueco.collision_layer = ReglasDeLosObjetos.CAPA_DEL_HUECO if comprador_visible.visible else 0


func _al_preparar() -> void:
	_detener_entrada()
	comprador_visible.position = _posicion_de_espera
	_limpiar_retiradas()
	_imagen_de = null
	for comprador: Comprador in _recibidos:
		_descartar_recibidos(comprador)
	_recibidos.clear()
	var generica := not atenciones.tarea().fisica()
	collision_layer = 2 if generica else 0
	acceso_al_cobro.set_deferred("disabled", not generica)
	if generica:
		add_to_group(ReglasDelJugador.GRUPO_INTERACTUABLE)
	else:
		remove_from_group(ReglasDelJugador.GRUPO_INTERACTUABLE)
	panel.preparar(atenciones.tarea().fisica())
	comprador_visible.hide()
	comprador_visible.stop()
	comprador_visible.sprite_frames = null
	_animaciones.clear()
	objetivo.limpiar()
	for personaje: DialogosDeCompradores.Personaje in atenciones.tarea().personajes():
		if RUTAS_DE_ANIMACIONES.has(personaje):
			_animaciones[personaje] = load(RUTAS_DE_ANIMACIONES[personaje]) as SpriteFrames
	objetivo.precargar(_animaciones.values())
	cerrar()


func _al_pulsar() -> void:
	if not _abierta and jugador.suspendido():
		return
	var comprador := atenciones.tarea().en_ventanilla()
	if comprador == null:
		return
	var resultado := atenciones.pedir_interaccion(jugador.agarre.manos().sostenido())
	if RecepcionDeCompra.aceptado(resultado):
		var nodo := jugador.agarre.entregar()
		if nodo != null:
			nodo.reparent(self)
			nodo.hide()
			nodo.set_meta(&"recibido_por_comprador", true)
			if not _recibidos.has(comprador):
				_recibidos[comprador] = []
			_recibidos[comprador].append(nodo)
	_repintar()


## Soltar un producto mirando al hueco es el intento de entrega: vuelve a la mano y cuenta como el
## clic sobre el comprador. `objetivo` sólo cubre la figura, y la figura no siempre está ahí.
func _al_soltar(nodo: Node3D) -> void:
	var datos := nodo.get("datos") as ObjetoDelAlmacen
	if not ReglasDeLaVentanilla.se_entrega_al_soltar_en_el_hueco(datos):
		return
	if not _la_mira_llega_al_hueco(nodo):
		return
	await get_tree().physics_frame
	if not is_instance_valid(nodo) or jugador.agarre.cuerpo_sostenido() != null:
		return
	if jugador.agarre.pedir_agarrar(datos, nodo):
		_al_pulsar()


## Sin comprador el hueco no tiene capa, y el rayo no lo encuentra.
func _la_mira_llega_al_hueco(soltado: Node3D) -> bool:
	var mira := jugador.mira()
	var consulta := PhysicsRayQueryParameters3D.create(
		mira.origin,
		mira.origin - mira.basis.z * ReglasDelJugador.ALCANCE_DE_LA_MIRA,
		1 | ReglasDeLosObjetos.CAPA_DEL_HUECO
	)
	consulta.exclude = [jugador.get_rid(), (soltado as CollisionObject3D).get_rid()]
	var golpe := get_world_3d().direct_space_state.intersect_ray(consulta)
	return golpe.get("collider") == _hueco


func _repintar() -> void:
	var atendida := atenciones.atencion()
	_mostrar_personaje(atendida)
	if atendida != null and atendida.vendida() and atendida.despachada():
		_descartar_recibidos(atendida.comprador())
	if atendida != null and atendida.fisica():
		if atendida.abre_la_ventanilla() and not _abierta:
			abrir()
		elif atendida.despachada():
			cerrar()
	elif atenciones.tarea().fisica():
		cerrar()
	if not _abierta:
		return
	if atenciones.tarea().en_ventanilla() == null:
		panel.mostrar_sin_nadie()
	else:
		panel.mostrar(atendida)


func _mostrar_personaje(atendida: Atencion) -> void:
	if atendida == null or not atendida.fisica() or atendida.despachada():
		if atendida != null and atendida == _imagen_de and comprador_visible.visible:
			_conservar_imagen()
		_imagen_de = null
		_detener_entrada()
		comprador_visible.position = _posicion_de_espera
		comprador_visible.hide()
		comprador_visible.stop()
		return
	var cuadros := _animacion_de(atendida.comprador().personaje)
	if comprador_visible.sprite_frames != cuadros:
		comprador_visible.sprite_frames = cuadros
		comprador_visible.set_frame_and_progress(0, 0.0)
	comprador_visible.show()
	comprador_visible.play(&"idle")
	if _imagen_de != atendida:
		_iniciar_entrada()
	_imagen_de = atendida


func _animacion_de(personaje: DialogosDeCompradores.Personaje) -> SpriteFrames:
	if not _animaciones.has(personaje):
		var cargada := load(RUTAS_DE_ANIMACIONES[personaje]) as SpriteFrames
		_animaciones[personaje] = cargada
		objetivo.precargar([cargada])
	return _animaciones[personaje]


func _iniciar_entrada() -> void:
	_detener_entrada()
	var recorrido := _distancia_hasta_la_pared()
	comprador_visible.position = _posicion_de_espera - comprador_visible.basis.x * recorrido
	_entrada = create_tween()
	_entrada.tween_property(comprador_visible, "position", _posicion_de_espera, recorrido)


func _detener_entrada() -> void:
	if _entrada != null:
		_entrada.kill()
		_entrada = null


func _distancia_hasta_la_pared() -> float:
	var textura := comprador_visible.sprite_frames.get_frame_texture(&"idle", 0)
	return (
		antepecho.get_aabb().size.x / 2.0 + textura.get_width() * comprador_visible.pixel_size / 2.0
	)


func _conservar_imagen() -> void:
	_detener_entrada()
	var imagen := comprador_visible.duplicate(0) as AnimatedSprite3D
	# La retirada conserva sólo el dibujo, nunca el objetivo ni su contorno transitorio.
	for hijo in imagen.get_children():
		imagen.remove_child(hijo)
		hijo.free()
	imagen.material_overlay = null
	imagen.set_script(CompradorEnRetirada)
	var retirada := imagen as CompradorEnRetirada
	var recorrido := (imagen.position - _posicion_de_espera).dot(imagen.basis.x)
	var limite := _distancia_hasta_la_pared() - recorrido
	retirada.preparar(limite)
	add_child(retirada)
	retirada.set_frame_and_progress(comprador_visible.frame, comprador_visible.frame_progress)
	retirada.play(&"idle")
	_retiradas.append(retirada)


## Los que ya se van son parte del entorno. El del vidrio sigue en su conversación.
func frenar_a_los_que_se_van(modo: Node.ProcessMode) -> void:
	for retirada in _retiradas:
		if is_instance_valid(retirada):
			retirada.process_mode = modo


func _limpiar_retiradas() -> void:
	for retirada in _retiradas:
		if is_instance_valid(retirada):
			retirada.hide()
			retirada.queue_free()
	_retiradas.clear()


func _descartar_recibidos(comprador: Comprador) -> void:
	for nodo: Node3D in _recibidos.get(comprador, []):
		if is_instance_valid(nodo) and not nodo.is_queued_for_deletion():
			nodo.queue_free()
	_recibidos[comprador] = []


func _al_vencer(comprador: Comprador) -> void:
	var abandonadas: Array[Node3D] = []
	for nodo: Node3D in _recibidos.get(comprador, []):
		if not is_instance_valid(nodo) or nodo.is_queued_for_deletion():
			continue
		if nodo.get("datos") is UnidadDeProducto:
			nodo.remove_meta(&"recibido_por_comprador")
			abandonadas.append(nodo)
		else:
			nodo.queue_free()
	_recibidos[comprador] = []
	entregas_abandonadas.emit(abandonadas)
	comprador_se_fue.emit(comprador, not abandonadas.is_empty())
	_repintar()


## El clic izquierdo abre lo fijo.
func accionar() -> void:
	if not atenciones.tarea().fisica():
		abrir()


## Encuadra la atención sin mover el cuerpo del jugador.
func abrir() -> void:
	var ya_abierta := _abierta
	_abierta = true
	if not ya_abierta:
		dialogo_cambiado.emit(true)
	var referencia := borde_superior.global_transform
	var soporte: AABB = (
		referencia.affine_inverse() * antepecho.global_transform * antepecho.get_aabb()
	)
	var tamano := Vector2(soporte.size.x, -soporte.end.y)
	var profundidad := -soporte.position.z
	var marco := referencia
	marco.origin = referencia * Vector3(soporte.get_center().x, -tamano.y / 2.0, -profundidad / 2.0)
	jugador.asomarse(marco, tamano, profundidad)
	jugador.suspender()
	atenciones.pedir_abrir()
	var atendida := atenciones.atencion()
	var familia := ReferenciaDeControles.Familia.NINGUNA
	if atendida != null:
		familia = atendida.contexto_de_interaccion(null).familia
	jugador.declarar_la_atencion(familia)


## Cierra una vez y devuelve el control.
func cerrar() -> void:
	if not _abierta:
		return
	_abierta = false
	panel.ocultar()
	jugador.dejar_de_asomarse()
	jugador.declarar_la_atencion(ReferenciaDeControles.Familia.NINGUNA)
	if reloj.corriendo():
		jugador.reanudar()
	dialogo_cambiado.emit(false)


## Si el clic derecho sale ahora. Con un comprador físico no hay salida, y ahí Esc pausa.
func ofrece_salida() -> bool:
	return _abierta and not atenciones.tarea().fisica() and atenciones.puede_abandonar()


## Si el diálogo espera Agarrar/Soltar, que en la ventanilla es el clic que lo avanza.
func ofrece_agarrar() -> bool:
	return _abierta and atenciones.tarea().fisica()


## Atiende el cierre antes de que la interfaz reciba el gesto.
func _input(evento: InputEvent) -> void:
	if not _abierta:
		return
	if atenciones.tarea().fisica():
		# La copia de mouse de un toque es para la interfaz: pide la pista y no avanza.
		if evento is InputEventMouse and evento.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if evento is InputEventMouseButton and panel.fragmento_bajo_el_cursor():
			return
		if evento.is_action_pressed(ReglasDeLosObjetos.ACCION_AGARRAR):
			get_viewport().set_input_as_handled()
			_al_pulsar()
			jugador.tomar_el_cursor_desde_entrada()
		elif evento.is_action_pressed(ReglasDelJugador.ACCION_USAR):
			get_viewport().set_input_as_handled()
	elif evento.is_action_pressed(ReglasDelJugador.ACCION_USAR):
		get_viewport().set_input_as_handled()
		if atenciones.puede_abandonar():
			cerrar()
			jugador.tomar_el_cursor_desde_entrada()


func _al_llegar_un_comprador(_comprador: Comprador) -> void:
	_repintar()


## Un cobro rechazado repinta la misma atención: el aviso de lo que falta lo arma el dominio, así
## que acá no hay que traducir la lista a un cartel.
func _al_rechazarse_el_cobro(_faltantes: Array[Producto]) -> void:
	panel.mostrar(atenciones.atencion())


## Despachado el comprador, el vidrio queda vacío hasta que el jugador vuelva a tocar.
func _al_despacharse(_despachados: int) -> void:
	if not atenciones.tarea().fisica():
		panel.mostrar_sin_nadie()


func _al_cerrar_el_turno(_cumplidas: int) -> void:
	_detener_entrada()
	comprador_visible.position = _posicion_de_espera
	_limpiar_retiradas()
	_imagen_de = null
	comprador_visible.hide()
	comprador_visible.stop()
	comprador_visible.sprite_frames = null
	_animaciones.clear()
	objetivo.limpiar()
	cerrar()
