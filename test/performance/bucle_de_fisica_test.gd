## Invariantes deterministas del paso de física del jugador y la caché del antepecho.
extends GdUnitTestSuite

const ESCENA_DEL_JUGADOR := preload("res://src/escenas/jugador.tscn")
const Jugador := preload("res://src/escenas/jugador.gd")
const CompradorInteractuable := preload("res://src/escenas/objetos/comprador_interactuable.gd")
const ManchaEnElPiso := preload("res://src/escenas/objetos/mancha_en_el_piso.gd")
const DELTA := 1.0 / 60.0


class JugadorMedido:
	extends Jugador

	var rayos_de_mira := 0
	var acomodos_de_caja := 0
	var consultas_caja_libre := 0
	var busquedas_en_carga := 0

	func reiniciar_contadores() -> void:
		rayos_de_mira = 0
		acomodos_de_caja = 0
		consultas_caja_libre = 0
		busquedas_en_carga = 0

	func _lanzar_rayo(
		espacio: PhysicsDirectSpaceState3D, consulta: PhysicsRayQueryParameters3D
	) -> Dictionary:
		rayos_de_mira += 1
		return super(espacio, consulta)

	func _acomodar_la_caja(delta: float = -1.0) -> void:
		acomodos_de_caja += 1
		super(delta)

	func _caja_libre_en(lugar: Vector3) -> bool:
		consultas_caja_libre += 1
		return super(lugar)

	func _cuerpo_en_mano_de_carga() -> RigidBody3D:
		busquedas_en_carga += 1
		return super()


class CompradorMedido:
	extends CompradorInteractuable

	var lecturas_de_caras := 0

	func _caras_de_la_malla(malla: Mesh) -> PackedVector3Array:
		lecturas_de_caras += 1
		return super(malla)


class ObjetivoConFiltro:
	extends StaticBody3D

	var admite := false
	var consultas := 0

	func admite_foco_en(_punto: Vector3, _ojo: Vector3) -> bool:
		consultas += 1
		return admite


class ManchaSonda:
	extends ManchaEnElPiso

	func _ready() -> void:
		pass


class UtilVerticalFalso:
	extends RigidBody3D

	var datos: ObjetoDelAlmacen
	var resguardos := 0

	func resguardar_en_mano(_camara: Camera3D, _cabe: Callable, _delta: float) -> bool:
		resguardos += 1
		return true

	func cabe_delante_de_la_camara(_camara: Camera3D) -> bool:
		return true


class ProductoFalso:
	extends StaticBody3D

	var datos: ObjetoDelAlmacen = UnidadDeProducto.new()


func _armar_jugador() -> JugadorMedido:
	var suelo := StaticBody3D.new()
	var forma_suelo := CollisionShape3D.new()
	var caja_suelo := BoxShape3D.new()
	caja_suelo.size = Vector3(20.0, 0.2, 20.0)
	forma_suelo.shape = caja_suelo
	forma_suelo.position = Vector3(0.0, -0.1, 0.0)
	suelo.add_child(forma_suelo)
	add_child(auto_free(suelo))

	var base: CharacterBody3D = ESCENA_DEL_JUGADOR.instantiate()
	base.set_script(JugadorMedido)
	var jugador: JugadorMedido = auto_free(base)
	jugador.agarre = jugador.get_node("Agarre") as Agarre
	jugador.examen = jugador.get_node("Examen") as Examen
	add_child(jugador)
	jugador.ubicar(Transform3D(Basis.IDENTITY, Vector3.ZERO))
	jugador.set_physics_process(false)
	jugador.set_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	return jugador


func _agregar_cuerpo(
	posicion: Vector3, tamano: Vector3, interactuable: bool = true, capa: int = 2
) -> StaticBody3D:
	var cuerpo := StaticBody3D.new()
	return _configurar_cuerpo(cuerpo, posicion, tamano, interactuable, capa)


func _configurar_cuerpo(
	cuerpo: StaticBody3D,
	posicion: Vector3,
	tamano: Vector3,
	interactuable: bool = true,
	capa: int = 2
) -> StaticBody3D:
	cuerpo.collision_layer = capa
	cuerpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = tamano
	forma.shape = caja
	cuerpo.add_child(forma)
	cuerpo.position = posicion
	if interactuable:
		cuerpo.add_to_group(ReglasDelJugador.GRUPO_INTERACTUABLE)
	add_child(auto_free(cuerpo))
	return cuerpo


func _sincronizar_fisica() -> void:
	for _i in 3:
		await get_tree().physics_frame


func test_el_rayo_central_resuelve_el_foco_en_un_rayo_sin_escanear_el_resto() -> void:
	var jugador := await _armar_jugador()
	var ojo := jugador.mira().origin
	var frente := _agregar_cuerpo(ojo + Vector3(0.0, 0.0, -1.0), Vector3(0.25, 0.25, 0.25))
	var otros: Array[StaticBody3D] = [
		_agregar_cuerpo(ojo + Vector3(0.6, 0.0, -0.9), Vector3(0.2, 0.2, 0.2)),
		_agregar_cuerpo(ojo + Vector3(-0.6, 0.0, -0.9), Vector3(0.2, 0.2, 0.2)),
		_agregar_cuerpo(ojo + Vector3(0.0, 0.0, 1.0), Vector3(0.2, 0.2, 0.2)),
		_agregar_cuerpo(ojo + Vector3(0.8, 0.3, 0.7), Vector3(0.2, 0.2, 0.2)),
	]
	await _sincronizar_fisica()
	var campo: Area3D = jugador.get_node("Giro/Camara/CampoDeInteraccion")
	var solapados := campo.get_overlapping_bodies()
	assert_array(solapados).contains(frente)
	for otro: StaticBody3D in otros:
		assert_array(solapados).contains(otro)

	jugador.reiniciar_contadores()
	jugador.call("_leer_la_mira")
	assert_object(jugador.enfocado()).is_same(frente)
	assert_int(jugador.rayos_de_mira).is_equal(1)


func test_cuerpos_detras_o_fuera_de_cono_no_disparan_rayos_adicionales() -> void:
	var jugador := await _armar_jugador()
	var ojo := jugador.mira().origin
	var fuera_de_cono: Array[StaticBody3D] = [
		_agregar_cuerpo(ojo + Vector3(0.0, 0.0, 1.0), Vector3(0.2, 0.2, 0.2)),
		_agregar_cuerpo(ojo + Vector3(0.8, 0.0, 0.8), Vector3(0.2, 0.2, 0.2)),
		_agregar_cuerpo(ojo + Vector3(-0.9, 0.0, -0.4), Vector3(0.2, 0.2, 0.2)),
		_agregar_cuerpo(ojo + Vector3(0.9, 0.3, -0.4), Vector3(0.2, 0.2, 0.2)),
	]
	await _sincronizar_fisica()
	var campo: Area3D = jugador.get_node("Giro/Camara/CampoDeInteraccion")
	for cuerpo: StaticBody3D in fuera_de_cono:
		assert_array(campo.get_overlapping_bodies()).contains(cuerpo)

	jugador.reiniciar_contadores()
	jugador.call("_leer_la_mira")
	assert_object(jugador.enfocado()).is_null()
	assert_int(jugador.rayos_de_mira).is_equal(1)

	jugador.reiniciar_contadores()
	var medido: CampoDeInteraccion.Candidato = jugador.call("_medir_candidato", fuera_de_cono[2])
	assert_bool(medido.visible).is_true()
	assert_int(jugador.rayos_de_mira).is_greater(0)


func test_el_descarte_angular_conserva_la_histeresis_del_foco_y_corta_por_mejor_desvio() -> void:
	var jugador := await _armar_jugador()
	var ojo := jugador.mira().origin
	# A 10° del eje: fuera de DESVIO_MAXIMO_DE_LA_MIRA (8°), pero dentro de 8° / 0.6 (~13.33°).
	var angulo_banda := deg_to_rad(10.0)
	var objetivo := _agregar_cuerpo(
		ojo + Vector3(sin(angulo_banda), 0.0, -cos(angulo_banda)) * 1.2, Vector3(0.06, 0.06, 0.06)
	)
	await _sincronizar_fisica()

	jugador.reiniciar_contadores()
	jugador.call("_leer_la_mira")
	assert_object(jugador.enfocado()).is_null()
	assert_int(jugador.rayos_de_mira).is_equal(1)

	objetivo.position = ojo + Vector3(0.0, 0.0, -1.2)
	await _sincronizar_fisica()
	jugador.call("_leer_la_mira")
	assert_object(jugador.enfocado()).is_same(objetivo)

	objetivo.position = ojo + Vector3(sin(angulo_banda), 0.0, -cos(angulo_banda)) * 1.2
	await _sincronizar_fisica()
	jugador.reiniciar_contadores()
	jugador.call("_leer_la_mira")
	assert_object(jugador.enfocado()).is_same(objetivo)
	# El punto más cercano al eje (`eje.clamp`) acierta primero y evita rayos de caras más lejanas.
	assert_int(jugador.rayos_de_mira).is_less(9)

	objetivo.queue_free()
	await _sincronizar_fisica()
	jugador.call("_leer_la_mira")

	# A 4.3° del eje: fuera de DESVIO_MAXIMO_DE_PRODUCTOS (3°), pero dentro de 3° / 0.6 (5°).
	var angulo_producto := deg_to_rad(4.3)
	var producto := _configurar_cuerpo(
		ProductoFalso.new(),
		ojo + Vector3(sin(angulo_producto), 0.0, -cos(angulo_producto)) * 1.2,
		Vector3(0.02, 0.02, 0.02)
	)
	await _sincronizar_fisica()

	jugador.reiniciar_contadores()
	jugador.call("_leer_la_mira")
	assert_object(jugador.enfocado()).is_null()
	assert_int(jugador.rayos_de_mira).is_equal(1)

	producto.position = ojo + Vector3(0.0, 0.0, -1.2)
	await _sincronizar_fisica()
	jugador.call("_leer_la_mira")
	assert_object(jugador.enfocado()).is_same(producto)

	producto.position = ojo + Vector3(sin(angulo_producto), 0.0, -cos(angulo_producto)) * 1.2
	await _sincronizar_fisica()
	jugador.reiniciar_contadores()
	jugador.call("_leer_la_mira")
	assert_object(jugador.enfocado()).is_same(producto)


func test_rayo_central_atraviesa_mancha_no_elegible_y_continua_ante_filtro_rechazado() -> void:
	var jugador := await _armar_jugador()
	var ojo := jugador.mira().origin
	var mancha: ManchaSonda = auto_free(ManchaSonda.new())
	mancha.collision_layer = 2
	mancha.collision_mask = 0
	var forma_mancha := CollisionShape3D.new()
	var caja_mancha := BoxShape3D.new()
	caja_mancha.size = Vector3(0.3, 0.3, 0.02)
	forma_mancha.shape = caja_mancha
	mancha.add_child(forma_mancha)
	mancha.position = ojo + Vector3(0.0, 0.0, -0.7)
	add_child(mancha)

	var detras := _agregar_cuerpo(ojo + Vector3(0.0, 0.0, -1.1), Vector3(0.25, 0.25, 0.25))
	await _sincronizar_fisica()

	jugador.reiniciar_contadores()
	jugador.call("_leer_la_mira")
	assert_object(jugador.enfocado()).is_same(detras)
	assert_int(jugador.rayos_de_mira).is_equal(2)

	mancha.add_to_group(ReglasDelJugador.GRUPO_INTERACTUABLE)
	jugador.reiniciar_contadores()
	jugador.call("_leer_la_mira")
	assert_object(jugador.enfocado()).is_same(mancha)
	assert_int(jugador.rayos_de_mira).is_equal(1)

	mancha.queue_free()
	detras.queue_free()
	await _sincronizar_fisica()

	var transparente: ObjetivoConFiltro = auto_free(ObjetivoConFiltro.new())
	transparente.collision_layer = 2
	transparente.collision_mask = 0
	transparente.add_to_group(ReglasDelJugador.GRUPO_INTERACTUABLE)
	var forma_t := CollisionShape3D.new()
	var caja_t := BoxShape3D.new()
	caja_t.size = Vector3(0.06, 0.06, 0.02)
	forma_t.shape = caja_t
	transparente.add_child(forma_t)
	transparente.position = ojo + Vector3(0.0, 0.0, -0.8)
	add_child(transparente)

	var angulo_lateral := deg_to_rad(5.0)
	var lateral := _agregar_cuerpo(
		ojo + Vector3(sin(angulo_lateral), 0.0, -cos(angulo_lateral)) * 1.1,
		Vector3(0.08, 0.08, 0.08)
	)
	await _sincronizar_fisica()

	jugador.reiniciar_contadores()
	jugador.call("_leer_la_mira")
	assert_int(transparente.consultas).is_equal(1)
	assert_object(jugador.enfocado()).is_same(lateral)


func test_frente_libre_omite_consultas_de_caja_y_manos_busca_una_vez() -> void:
	var jugador := await _armar_jugador()
	jugador.reiniciar_contadores()
	jugador.call("_physics_process", DELTA)
	assert_int(jugador.acomodos_de_caja).is_zero()
	assert_int(jugador.consultas_caja_libre).is_zero()
	assert_int(jugador.busquedas_en_carga).is_equal(1)

	jugador.ocupar_el_frente(true)
	jugador.reiniciar_contadores()
	jugador.call("_physics_process", DELTA)
	assert_int(jugador.acomodos_de_caja).is_equal(1)
	assert_int(jugador.consultas_caja_libre).is_equal(1)

	jugador.ocupar_el_frente(false)
	assert_bool((jugador.get_node("FormaDeLaCaja") as CollisionShape3D).disabled).is_true()
	jugador.reiniciar_contadores()
	jugador.call("_physics_process", DELTA)
	assert_int(jugador.acomodos_de_caja).is_zero()
	assert_int(jugador.consultas_caja_libre).is_zero()

	var intermedio := Node3D.new()
	jugador.agarre.punto_de_carga.add_child(auto_free(intermedio))
	assert_object(jugador.call("_cuerpo_en_mano_de_carga")).is_null()

	var bidon := UtilVerticalFalso.new()
	bidon.datos = ObjetoDelAlmacen.new()
	bidon.datos.id = ReglasDeLaLimpieza.JABONES.keys()[0]
	bidon.datos.nombre = "Bidón"
	var forma_bidon := CollisionShape3D.new()
	var caja_bidon := BoxShape3D.new()
	caja_bidon.size = Vector3(0.15, 0.25, 0.15)
	forma_bidon.shape = caja_bidon
	bidon.add_child(forma_bidon)
	intermedio.add_child(bidon)

	jugador.reiniciar_contadores()
	jugador.call("_acomodar_las_manos", DELTA)
	assert_int(jugador.busquedas_en_carga).is_equal(1)
	assert_int(bidon.resguardos).is_equal(1)


func test_antepecho_cachea_caras_por_malla_y_refresca_al_reemplazarla() -> void:
	var comprador: CompradorMedido = auto_free(CompradorMedido.new())
	var sprite := AnimatedSprite3D.new()
	var forma := CollisionShape3D.new()
	var antepecho := MeshInstance3D.new()
	comprador.figura_de_foco = sprite
	comprador.forma = forma
	comprador.antepecho = antepecho
	add_child(auto_free(sprite))
	add_child(auto_free(forma))
	add_child(auto_free(antepecho))
	add_child(comprador)

	var ojo := Vector3(0.0, 0.0, 1.0)
	var punto := Vector3(0.0, 0.0, -1.0)

	antepecho.mesh = null
	assert_bool(comprador.call("_tapado_por_el_antepecho", ojo, punto)).is_false()
	assert_int(comprador.lecturas_de_caras).is_zero()

	var primera := BoxMesh.new()
	primera.size = Vector3(1.0, 1.0, 0.2)
	antepecho.mesh = primera
	for _i in 4:
		assert_bool(comprador.call("_tapado_por_el_antepecho", ojo, punto)).is_true()
	assert_int(comprador.lecturas_de_caras).is_equal(1)

	var segunda := BoxMesh.new()
	segunda.size = Vector3(0.2, 0.2, 0.2)
	antepecho.mesh = segunda
	assert_bool(comprador.call("_tapado_por_el_antepecho", ojo, punto)).is_true()
	assert_bool(comprador.call("_tapado_por_el_antepecho", ojo, punto)).is_true()
	assert_int(comprador.lecturas_de_caras).is_equal(2)

	# Un rayo que sí cruza el AABB de la malla original pero no la segunda más chica ya no tapa.
	var borde_ojo := Vector3(0.35, 0.0, 1.0)
	var borde_punto := Vector3(0.35, 0.0, -1.0)
	assert_bool(comprador.call("_tapado_por_el_antepecho", borde_ojo, borde_punto)).is_false()
	assert_int(comprador.lecturas_de_caras).is_equal(2)
