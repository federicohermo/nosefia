## Conecta los usos de limpiar con el limpiador, y pinta lo que el piso contesta: las manchas, el
## agua del balde y la punta de la mopa.
##
## **No decide nada.** Qué hace cada útil sobre qué, qué jabón borra cada mancha y de qué color se
## ve cada cosa lo contesta `PisoDelLocal`. Acá se traduce lo que la mira tiene adelante al `id`
## con que el dominio lo nombra, y se pinta.
extends Node3D

## Los scripts de `escenas/` se preloadean para poder tiparlos: son cáscara y no declaran
## `class_name`.
const JugadorDelLocal := preload("res://src/escenas/jugador.gd")
const ManchaQueSeVe := preload("res://src/escenas/objetos/mancha_en_el_piso.gd")
const ESCENA_DE_MANCHA := preload("res://src/escenas/objetos/mancha_en_el_piso.tscn")
const UtilDeLimpieza := preload("res://src/escenas/objetos/util_de_limpieza.gd")
const ArtefactoDelBano := preload("res://src/escenas/puestos/artefacto_del_bano.gd")
const CharcosTemporales := preload("res://src/escenas/objetos/charcos_temporales.gd")
const PisoParaAgua := preload("res://src/escenas/objetos/piso_para_agua.gd")
const SuperficieLiquida := preload("res://src/escenas/objetos/superficie_liquida.gd")

@export var jugador: JugadorDelLocal
@export var limpiador: Limpiador
@export var suelo: StaticBody3D
@export var casco_del_local: StaticBody3D

## Los dos útiles que muestran su carga. Los jabones no cambian cómo se ven.
@export var balde: UtilDeLimpieza
@export var mopa: UtilDeLimpieza

var _posicion_previa := Vector3.ZERO
var _muestreada := false
var _intervalo_visual := 0.0
var _cantidad_mostrada := -1.0
var _charcos := CharcosTemporales.new()
var _recipiente_de_la_mojada: Node3D

## Los pares declarados permiten consultar el gesto sin usar ni revelar el estado de la mezcla.
var _pares := Uso.para_el_almacen()
var _derrames_dinamicos: Dictionary[PisoDelLocal.Lugar, Node3D] = {}
var _restos_de_derrames: Dictionary[PisoDelLocal.Lugar, Node3D] = {}
var _salpicaduras_activas: Array[Dictionary] = []


func _init() -> void:
	# La escena también puede descartarse antes de entrar al árbol: el dibujo ya tiene dueño.
	add_child(_charcos)


func _physics_process(delta: float) -> void:
	_avanzar_salpicaduras(delta)
	var posicion := jugador.global_position
	var metros := posicion.distance_to(_posicion_previa) if _muestreada else 0.0
	_posicion_previa = posicion
	_muestreada = true
	limpiador.desgastar_mopa(jugador.id_en_la_mano(), delta, metros)
	_intervalo_visual += delta
	if _intervalo_visual < 0.15 or limpiador.piso() == null:
		return
	_intervalo_visual = 0.0
	var estado := limpiador.piso().mopa()
	if estado.carga_restante() == _cantidad_mostrada:
		return
	_cantidad_mostrada = estado.carga_restante()
	mopa.mostrar_la_carga(estado.esta_mojada(), estado.color(), estado.carga_restante())
	mopa.mostrar_goteo(estado.esta_mojada(), estado.color())


func _ready() -> void:
	jugador.uso_pedido.connect(_al_pedir_uso)
	jugador.agarre.objeto_agarrado.connect(_al_agarrar)
	jugador.consultar_interaccion_con(_contexto_de_limpiar)
	jugador.uso_sobre_superficie_pedido.connect(_al_usar_la_superficie)
	limpiador.balde_llenado.connect(_al_llenar_el_balde)
	limpiador.balde_tenido.connect(_al_tenir_el_balde)
	limpiador.balde_vaciado.connect(_al_vaciar_el_balde)
	limpiador.mopa_mojada.connect(_al_mojar_la_mopa.unbind(1))
	limpiador.mopa_guardada.connect(_al_guardar_la_mopa)
	limpiador.pasada_dada.connect(_al_dar_pasada)
	# **No se repinta acá.** El `_ready()` de un hijo corre ANTES que el de la raíz, así que el
	# limpiador todavía no tiene piso y `repintar()` moriría con un `Nonexistent function … in
	# base 'Nil'` que no nombra ni a este archivo ni al orden. Quien repinta es el cableado, al
	# abrir la jornada.


func _al_agarrar(nodo: Node3D) -> void:
	if nodo == mopa and balde.lleva_a(mopa):
		_agitar_con_la_mopa(0.7)
		balde.sacar_util(false)
		if limpiador.piso() != null:
			limpiador.piso().sacar_mopa()
			# Lo caminado mientras estaba adentro no se descuenta.
			_posicion_previa = jugador.global_position
			_muestreada = true
			repintar()


func _al_guardar_la_mopa() -> void:
	if not balde.guardar_util(mopa, true):
		if limpiador.piso() != null:
			limpiador.piso().sacar_mopa()
		return
	if jugador.agarre.cuerpo_sostenido() == mopa:
		jugador.agarre.entregar()
	balde.guardar_util(mopa)
	repintar()
	_agitar_con_la_mopa(-0.7)


## El agua se agita del lado por el que cruza la mopa: baja al entrar y sube al salir.
func _agitar_con_la_mopa(fuerza: float) -> void:
	# La superficie sigue visible mientras se vacía: manda el dominio.
	if limpiador.piso() == null or not limpiador.piso().balde().tiene_agua():
		return
	var lado := Vector2(0.0, balde.lado_del_contenido() * 0.5)
	(balde.carga as SuperficieLiquida).sacudir(fuerza, lado)


func _al_mojar_la_mopa() -> void:
	# Al entrar al balde la señal sólo suena: no hay mojada en la mano.
	if limpiador.piso().balde().tiene_mopa():
		return
	# El recorrido anterior a mojarla no pertenece a la carga recién recuperada.
	_posicion_previa = jugador.global_position
	_muestreada = true
	repintar()
	var artefacto := _recipiente_de_la_mojada as ArtefactoDelBano
	if artefacto != null:
		mopa.mostrar_la_mojada(artefacto, artefacto.punto_para_la_mopa(), Basis.IDENTITY)
	else:
		mopa.mostrar_la_mojada(balde)
		(balde.carga as SuperficieLiquida).sacudir(0.55)
	jugador.preparar_el_uso_en_la_mano()


func _al_tenir_el_balde(_agua: ReglasDeLaLimpieza.Agua) -> void:
	(balde.carga as SuperficieLiquida).mezclar(limpiador.piso().balde().color())
	repintar()


func _al_llenar_el_balde() -> void:
	(balde.carga as SuperficieLiquida).llenar()
	repintar()


func _al_vaciar_el_balde() -> void:
	(balde.carga as SuperficieLiquida).vaciar()
	repintar()


func _al_usar_la_superficie(punto: Vector3, normal: Vector3, cuerpo: PhysicsBody3D) -> void:
	var sectores: Array[Node3D] = []
	sectores.assign(manchas())
	var libre := PisoParaAgua.admite(
		{"position": punto, "normal": normal, "collider": cuerpo},
		suelo,
		sectores,
		[jugador.get_rid()],
		casco_del_local
	)
	var resultado := limpiador.humedecer_piso(jugador.id_en_la_mano(), libre)
	if resultado == ReglasDeLaLimpieza.Resultado.CHARCO_DEJADO:
		_charcos.dejar_en(punto, normal)


func reiniciar() -> void:
	for nodo: Node3D in _derrames_dinamicos.values():
		if is_instance_valid(nodo):
			nodo.queue_free()
	_derrames_dinamicos.clear()
	for restos: Node3D in _restos_de_derrames.values():
		if is_instance_valid(restos):
			restos.queue_free()
	_restos_de_derrames.clear()
	for salp: Dictionary in _salpicaduras_activas:
		var n: Node3D = salp.get("nodo") as Node3D
		if is_instance_valid(n):
			n.queue_free()
	_salpicaduras_activas.clear()
	_pares = Uso.para_el_almacen(limpiador.piso().jornada())
	_charcos.limpiar()
	_muestreada = false
	_cantidad_mostrada = -1.0
	(balde.carga as SuperficieLiquida).reiniciar()
	balde.sacar_util()
	balde.restaurar_colision_del_contenido()
	if limpiador.piso().balde().tiene_mopa():
		balde.guardar_util(mopa)
	repintar()


## Crea una mancha limpiable real sobre la superficie exacta del piso, con salpicadura 3D y
## vidrios/restos del envase que se dispersan al romperse.
func crear_derrame_en(
	posicion: Vector3,
	tipo: ReglasDeLaLimpieza.TipoDeMancha,
	es_vidrio: bool = false,
	color_liquido: Color = Color(0.28, 0.14, 0.06)
) -> bool:
	var piso := limpiador.piso()
	if piso == null:
		return false
	var y_suelo: float = _altura_del_suelo_en(posicion)
	var origen_piso := Vector3(posicion.x, y_suelo + 0.004, posicion.z)
	var lugar := piso.registrar_derrame(tipo)
	var mancha_nodo: ManchaQueSeVe = _derrames_dinamicos.get(lugar, null)
	if mancha_nodo == null or not is_instance_valid(mancha_nodo):
		mancha_nodo = ESCENA_DE_MANCHA.instantiate() as ManchaQueSeVe
		mancha_nodo.lugar = lugar
		mancha_nodo.acuosa = true
		mancha_nodo.escala_visual = 0.85
		add_child(mancha_nodo)
		_derrames_dinamicos[lugar] = mancha_nodo
	mancha_nodo.global_position = origen_piso
	repintar()
	# Expande el charco desde el punto de impacto para que se vea desparramarse.
	mancha_nodo.scale = Vector3(0.08, 1.0, 0.08)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mancha_nodo, "scale", Vector3.ONE, 0.48)
	mancha_nodo.tocar_en(origen_piso)
	_lanzar_salpicadura_y_restos(lugar, posicion, y_suelo, es_vidrio, color_liquido)
	if limpiador.reloj != null:
		limpiador.reloj.descumplir(limpiador.reloj.obligatoria(Tarea.Tipo.LIMPIAR))
	return true


func _altura_del_suelo_en(posicion: Vector3) -> float:
	if not is_inside_tree():
		return 0.104
	var espacio := get_world_3d().direct_space_state
	var desde := Vector3(posicion.x, maxf(posicion.y + 0.25, 0.6), posicion.z)
	var hasta := Vector3(posicion.x, -1.0, posicion.z)
	var consulta := PhysicsRayQueryParameters3D.create(desde, hasta, 1)
	if jugador != null:
		consulta.exclude = [jugador.get_rid()]
	var golpe := espacio.intersect_ray(consulta)
	if not golpe.is_empty():
		var hit_y: float = (golpe["position"] as Vector3).y
		if hit_y >= -0.05 and hit_y <= 0.35:
			return hit_y
	return 0.104


func _lanzar_salpicadura_y_restos(
	lugar: PisoDelLocal.Lugar,
	impacto: Vector3,
	y_suelo: float,
	es_vidrio: bool,
	color_liquido: Color
) -> void:
	var viejos: Node3D = _restos_de_derrames.get(lugar, null)
	if viejos != null and is_instance_valid(viejos):
		viejos.queue_free()
	var grupo_restos := Node3D.new()
	grupo_restos.name = "RestosDerrame_%d" % lugar
	add_child(grupo_restos)
	_restos_de_derrames[lugar] = grupo_restos

	var rng := RandomNumberGenerator.new()
	rng.randomize()

	var mat_gota := StandardMaterial3D.new()
	mat_gota.albedo_color = color_liquido
	mat_gota.roughness = 0.22
	var malla_gota := SphereMesh.new()
	malla_gota.radius = 0.022
	malla_gota.height = 0.044
	malla_gota.radial_segments = 6
	malla_gota.rings = 4

	var origen_impacto := Vector3(impacto.x, maxf(impacto.y, y_suelo + 0.06), impacto.z)
	for i: int in range(14):
		var gota := MeshInstance3D.new()
		gota.mesh = malla_gota
		gota.material_override = mat_gota
		gota.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(gota)
		gota.global_position = origen_impacto
		var ang: float = rng.randf_range(0.0, TAU)
		var vel_h: float = rng.randf_range(0.8, 2.2)
		var vel := Vector3(cos(ang) * vel_h, rng.randf_range(1.1, 2.5), sin(ang) * vel_h)
		(
			_salpicaduras_activas
			. append(
				{
					"nodo": gota,
					"vel": vel,
					"y_suelo": y_suelo + 0.008,
					"vida": rng.randf_range(0.45, 0.75),
					"persistir": false,
				}
			)
		)

	var mat_resto := StandardMaterial3D.new()
	if es_vidrio:
		mat_resto.albedo_color = Color(0.11, 0.24, 0.12, 0.88)
		mat_resto.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_resto.roughness = 0.08
		mat_resto.metallic = 0.15
	else:
		mat_resto.albedo_color = color_liquido.lightened(0.25)
		mat_resto.roughness = 0.7
	var cant_restos: int = 9 if es_vidrio else 5
	for i: int in range(cant_restos):
		var fragmento := MeshInstance3D.new()
		if es_vidrio:
			var prisma := PrismMesh.new()
			prisma.left_to_right = rng.randf_range(0.2, 0.8)
			prisma.size = Vector3(
				rng.randf_range(0.024, 0.062),
				rng.randf_range(0.020, 0.052),
				rng.randf_range(0.004, 0.008)
			)
			fragmento.mesh = prisma
		else:
			var caja := BoxMesh.new()
			caja.size = Vector3(
				rng.randf_range(0.04, 0.08),
				rng.randf_range(0.006, 0.015),
				rng.randf_range(0.03, 0.06)
			)
			fragmento.mesh = caja
		fragmento.material_override = mat_resto
		fragmento.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grupo_restos.add_child(fragmento)
		fragmento.global_position = origen_impacto
		fragmento.rotation = Vector3(
			PI * 0.5 if es_vidrio else rng.randf_range(-0.4, 0.4),
			rng.randf_range(0.0, TAU),
			rng.randf_range(-0.2, 0.2)
		)
		var ang: float = rng.randf_range(0.0, TAU)
		var vel_h: float = rng.randf_range(0.6, 1.9)
		var vel := Vector3(cos(ang) * vel_h, rng.randf_range(0.9, 2.0), sin(ang) * vel_h)
		(
			_salpicaduras_activas
			. append(
				{
					"nodo": fragmento,
					"vel": vel,
					"y_suelo": y_suelo + 0.007,
					"vida": 1.2,
					"persistir": true,
					"rebotado": false,
					"plano_x": PI * 0.5 if es_vidrio else 0.0,
				}
			)
		)


func _avanzar_salpicaduras(delta: float) -> void:
	if _salpicaduras_activas.is_empty():
		return
	var restantes: Array[Dictionary] = []
	for item: Dictionary in _salpicaduras_activas:
		var nodo := item["nodo"] as Node3D
		if not is_instance_valid(nodo):
			continue
		var persistir: bool = bool(item["persistir"])
		var vida: float = float(item["vida"]) - delta
		var vel: Vector3 = item["vel"] as Vector3
		var y_suelo: float = float(item["y_suelo"])
		vel.y -= 9.8 * delta
		var pos: Vector3 = nodo.global_position + vel * delta
		if pos.y <= y_suelo:
			pos.y = y_suelo
			if persistir and not bool(item.get("rebotado", false)):
				vel = Vector3(vel.x * 0.35, absf(vel.y) * 0.22, vel.z * 0.35)
				item["rebotado"] = true
			else:
				vel = Vector3.ZERO
				if persistir:
					nodo.global_position = pos
					nodo.rotation.x = float(item.get("plano_x", 0.0))
					nodo.rotation.z = 0.0
					continue
				else:
					nodo.scale = Vector3(1.6, 0.25, 1.6)
					vida = minf(vida, 0.12)
		nodo.global_position = pos
		if persistir and vel.length_squared() > 0.01:
			nodo.rotate_y(delta * 5.0)
		item["vel"] = vel
		item["vida"] = vida
		if vida <= 0.0 and not persistir:
			nodo.queue_free()
			continue
		restantes.append(item)
	_salpicaduras_activas = restantes


func _al_dar_pasada(lugar: PisoDelLocal.Lugar) -> void:
	repintar()
	if not limpiador.piso().mancha_de(lugar).esta_limpia():
		return
	var restos: Node3D = _restos_de_derrames.get(lugar, null)
	if restos != null and is_instance_valid(restos):
		var tw := create_tween()
		tw.tween_property(restos, "scale", Vector3(0.01, 0.01, 0.01), 0.35)
		tw.tween_callback(restos.queue_free)
		_restos_de_derrames.erase(lugar)
	for mancha: ManchaQueSeVe in manchas():
		if mancha.lugar_de_la_mancha() == lugar:
			mancha.encoger()


## Deja las manchas, el balde y la mopa como los ve el dominio. Lo llama el cableado al abrir la
## jornada, y cada gesto que cambia algo.
##
## Una mancha que esta noche no puso queda oculta y con el cuerpo apagado: no se ve ni frena la
## mira, y como `manchas()` no la devuelve, tampoco reserva el sector de un charco.
func repintar() -> void:
	var piso := limpiador.piso()
	for mancha in _todas_las_manchas():
		var estado := piso.mancha_de(mancha.lugar_de_la_mancha())
		if estado == null:
			mancha.mostrar(false, Color.TRANSPARENT)
			mancha.hide()
			continue
		mancha.mostrar(not estado.esta_limpia(), estado.color(), estado.tipo())
	balde.mostrar_la_carga(piso.balde().tiene_agua(), piso.balde().color())
	balde.sonoridad_vigente = EntradaSonora.sonoridad_del_balde(piso.balde().tiene_agua())
	balde.con_agua = piso.balde().tiene_agua()
	mopa.mostrar_la_carga(
		piso.mopa().esta_mojada(), piso.mopa().color(), piso.mopa().carga_restante()
	)


## Las manchas de la noche, en el orden del `.tscn`: las que el piso de esta jornada declara.
## Sin jornada abierta no hay ninguna.
func manchas() -> Array[ManchaQueSeVe]:
	var encontradas: Array[ManchaQueSeVe] = []
	var piso := limpiador.piso()
	if piso == null:
		return encontradas
	for mancha in _todas_las_manchas():
		if piso.mancha_de(mancha.lugar_de_la_mancha()) != null:
			encontradas.append(mancha)
	return encontradas


## Todos los discos que cuelgan de este puesto, uno por lugar, sean o no de esta noche.
func _todas_las_manchas() -> Array[ManchaQueSeVe]:
	var encontradas: Array[ManchaQueSeVe] = []
	for hijo in get_children():
		var mancha := hijo as ManchaQueSeVe
		if mancha == null:
			continue
		encontradas.append(mancha)
	return encontradas


## El uso contextual llega por `uso_pedido`, que se reparte entre los puestos: se descarta lo que
## no es de limpiar.
func _al_pedir_uso(objetivo: Node3D) -> void:
	var mancha := objetivo as ManchaQueSeVe
	if mancha != null:
		mancha.tocar_en(jugador.global_position)
		limpiador.pasar(jugador.id_en_la_mano(), mancha.lugar_de_la_mancha())
		return
	var destino := _destino_de(objetivo)
	if destino != &"":
		# Sin lugar para quedar adentro no se pide el uso: el dominio la mojaría igual.
		if (
			objetivo == balde
			and jugador.uso_es_primario()
			and jugador.id_en_la_mano() == ReglasDeLaLimpieza.ID_DE_LA_MOPA
			and not balde.guardar_util(mopa, true)
		):
			return
		_recipiente_de_la_mojada = objetivo
		limpiador.usar(jugador.id_en_la_mano(), destino, jugador.uso_es_primario())
		_recipiente_de_la_mojada = null


## Los gestos de ese objetivo con lo que hay en la mano: distingue balde vacío de balde con agua
## sin revelar el color de la mezcla ni cambiar el piso.
func _contexto_de_limpiar(
	objetivo: Node3D, sostenido: ObjetoDelAlmacen
) -> ReferenciaDeControles.Contexto:
	var destino := Uso.MANCHA if objetivo is ManchaQueSeVe else _destino_de(objetivo)
	if destino == &"":
		return null
	var en_la_mano := ObjetoDelAlmacen.SIN_ID if sostenido == null else sostenido.id
	var piso := limpiador.piso()
	var efecto := (
		piso.efecto(en_la_mano, destino) if piso != null else _pares.resolver(en_la_mano, destino)
	)
	return ReferenciaDeControles.contexto_del_uso(
		efecto, piso != null and piso.balde().tiene_agua()
	)


## Qué es, para limpiar, lo que la mira tiene adelante: un artefacto del baño dice qué es, y un
## útil se nombra por su `id`. Lo demás no es de este puesto.
func _destino_de(objetivo: Node3D) -> StringName:
	var artefacto := objetivo as ArtefactoDelBano
	if artefacto != null:
		return artefacto.destino_del_uso()
	var util := objetivo as UtilDeLimpieza
	if util != null:
		return util.datos.id
	return &""
