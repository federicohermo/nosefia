## Alcance de útiles verticales en la mano: salida del cubículo sin rezagos ni saltos,
## agarre del balde con mopa mirando abajo, proyección exacta de formas y bidones sin pared
## invisible.
extends GdUnitTestSuite

const UtilDeLimpieza := preload("res://src/escenas/objetos/util_de_limpieza.gd")
const ESCENA_DEL_ALMACEN := "res://src/escenas/almacen.tscn"
const DELTA := 1.0 / 60.0
const TOLERANCIA := 0.005
const SALTO_MAXIMO := 0.25


func before_test() -> void:
	Guardado.new().borrar()


func after_test() -> void:
	Guardado.new().borrar()


func _armar_almacen(jornada: int = -1) -> Node3D:
	var almacen: Node3D = auto_free(load(ESCENA_DEL_ALMACEN).instantiate())
	almacen.set("compradores_de_la_apertura", func(_n: int) -> Array[Comprador]: return [])
	if jornada > 0:
		almacen.set("_partida", Partida.desde({"jornada": jornada}))
	add_child(almacen)
	await get_tree().process_frame
	for _i in 4:
		await get_tree().physics_frame
	var persiana: PersianaDeLaNoche = almacen.get_node("Interfaz/PersianaDeLaNoche")
	persiana.terminar()
	return almacen


func _abrir_puertas_del_bano(almacen: Node3D) -> void:
	for numero: int in [1, 2]:
		var puerta: Node3D = almacen.get_node("Estructura/bano_puerta_%d/CuerpoDeLaHoja" % numero)
		puerta.call("alternar")
	for _i in 45:
		await get_tree().physics_frame


func _agregar_pared(posicion: Vector3, tamano: Vector3) -> StaticBody3D:
	var pared := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = tamano
	forma.shape = caja
	pared.add_child(forma)
	pared.position = posicion
	add_child(auto_free(pared))
	return pared


func _orientar_vista(jugador: CharacterBody3D, yaw: float, pitch: float) -> void:
	var control: ControlDelJugador = jugador.get("_control")
	control.orientar(yaw)
	var giro: Node3D = jugador.get("_giro")
	var camara: Camera3D = jugador.get("_camara")
	giro.rotation.y = yaw
	camara.rotation.x = pitch


func _avanzar_fisica(jugador: CharacterBody3D, velocidad: Vector3) -> void:
	jugador.velocity = velocidad
	jugador.move_and_slide()
	jugador.call("_acomodar_la_caja", DELTA)
	jugador.call("_acomodar_las_manos", DELTA)


func _limpiar_manos(jugador: CharacterBody3D) -> void:
	var agarre: Agarre = jugador.get("agarre")
	if agarre.manos().sostenido() != null:
		agarre.soltar(true)
	jugador.ocupar_el_frente(false)


func _capsula_libre_en(jugador: CharacterBody3D, base: Vector3) -> bool:
	var capsula: CapsuleShape3D = jugador.get_node("Cuerpo").shape
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = capsula
	consulta.collision_mask = jugador.collision_mask
	consulta.exclude = [jugador.get_rid()]
	consulta.transform = Transform3D(Basis.IDENTITY, Vector3(base.x, base.y + 0.92, base.z))
	return jugador.get_world_3d().direct_space_state.intersect_shape(consulta, 1).is_empty()


func _punto_libre_cercano(jugador: CharacterBody3D, base: Vector3) -> Vector3:
	for dz: float in [0.0, -0.15, 0.15, -0.3, 0.3, -0.5, 0.5, -0.75, 0.75]:
		for dx: float in [0.0, 0.15, -0.15, 0.3, -0.3, 0.5, -0.5, 0.75, -0.75]:
			var cand := Vector3(base.x + dx, base.y, base.z + dz)
			if _capsula_libre_en(jugador, cand):
				return cand
	assert_bool(false).override_failure_message("Sin punto libre cerca de %s" % base).is_true()
	return base


func _afirmar_util_valido(jugador: CharacterBody3D, util: RigidBody3D, etiqueta: String) -> Vector3:
	var camara: Camera3D = jugador.get("_camara")
	var pos_cam := camara.to_local(util.global_position)
	(
		assert_bool(util.call("esta_al_alcance", camara))
		. override_failure_message("%s fuera de alcance en %s: %s" % [util.name, etiqueta, pos_cam])
		. is_true()
	)
	(
		assert_bool(util.call("cabe_delante_de_la_camara", camara))
		. override_failure_message("%s cruzó near en %s: %s" % [util.name, etiqueta, pos_cam])
		. is_true()
	)
	(
		assert_bool(jugador.call("_cabe_el_util", util))
		. override_failure_message(
			"%s atravesó un sólido en %s: %s" % [util.name, etiqueta, pos_cam]
		)
		. is_true()
	)
	assert_float(util.global_basis.y.dot(Vector3.UP)).is_greater(0.999)
	return pos_cam


func _recorrer_salida_de_cubiculo(
	almacen: Node3D,
	util: RigidBody3D,
	rapidez: float,
	lateral_signo: float,
	etiqueta: String,
	giro_derecha_rad: float = 0.0
) -> void:
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	var agarre: Agarre = jugador.get("agarre")
	var inodoro: Node3D = almacen.get_node("Estructura/inodoro/StaticBody3D")
	var puerta: Node3D = almacen.get_node("Estructura/bano_puerta_1")
	var mancha: Node3D = almacen.get_node("LimpiezaDelAlmacen/ManchaEnElPisoDelOtroInodoro")
	var inicio := _punto_libre_cercano(
		jugador, Vector3(mancha.global_position.x, 0.09, mancha.global_position.z)
	)
	var hacia_inodoro := inodoro.global_position - inicio
	hacia_inodoro.y = 0.0
	var yaw_inodoro := atan2(-hacia_inodoro.x, -hacia_inodoro.z)
	var dir_salida := Vector3(
		puerta.global_position.x - inodoro.global_position.x,
		0.0,
		puerta.global_position.z - inodoro.global_position.z
	)
	dir_salida = dir_salida.normalized()
	var dir_lateral := Vector3.UP.cross(dir_salida).normalized() * lateral_signo

	var pose_origen := util.global_transform
	jugador.ubicar(Transform3D(Basis.IDENTITY, inicio))
	_orientar_vista(jugador, yaw_inodoro, deg_to_rad(-18.0))
	await get_tree().physics_frame
	assert_bool(agarre.pedir_agarrar(util.get("datos"), util)).is_true()
	await get_tree().physics_frame
	jugador.call("_acomodar_la_caja", DELTA)
	jugador.call("_acomodar_las_manos", DELTA)

	var anterior := _afirmar_util_valido(jugador, util, "%s inicio" % etiqueta)
	var pos_inicial := jugador.global_position
	var peor_salto := 0.0
	for paso in 65:
		var mezcla_lat := 0.28 if paso < 20 else 0.55
		var dir_paso := (dir_salida + dir_lateral * mezcla_lat).normalized()
		var al_inodoro := inodoro.global_position - jugador.global_position
		al_inodoro.y = 0.0
		var progreso := clampf(float(paso) / 45.0, 0.0, 1.0)
		var yaw_actual := atan2(-al_inodoro.x, -al_inodoro.z) - giro_derecha_rad * progreso
		_orientar_vista(jugador, yaw_actual, deg_to_rad(-12.0))
		_avanzar_fisica(jugador, dir_paso * rapidez)
		assert_object(agarre.manos().sostenido()).is_not_null()
		var actual := _afirmar_util_valido(jugador, util, "%s paso %d" % [etiqueta, paso])
		peor_salto = maxf(peor_salto, actual.distance_to(anterior))
		anterior = actual
	(
		assert_float(peor_salto)
		. override_failure_message(
			"Salto brusco al salir del cubículo (%s): %.4f m" % [etiqueta, peor_salto]
		)
		. is_less_equal(SALTO_MAXIMO)
	)
	var avance := (jugador.global_position - pos_inicial).dot(dir_salida)
	assert_float(avance).is_greater(1.0)
	_limpiar_manos(jugador)
	util.global_transform = pose_origen
	if util.has_method("sincronizar_contenido"):
		util.call("sincronizar_contenido")
	await get_tree().physics_frame


func test_salir_del_cubiculo_con_balde_mopa_y_bidones_mantiene_alcance_sin_saltos() -> void:
	var almacen := await _armar_almacen(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA - 1)
	await _abrir_puertas_del_bano(almacen)
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	jugador.set_physics_process(false)
	jugador.set_process(false)
	var balde: RigidBody3D = almacen.get_node("Objetos/Balde")
	var mopa: RigidBody3D = almacen.get_node("Objetos/Mopa")
	assert_bool(balde.call("lleva_a", mopa)).is_true()

	var vel_caminar := ReglasDelJugador.VELOCIDAD_DE_CAMINATA
	var vel_correr := vel_caminar * ReglasDelJugador.MULTIPLICADOR_DE_CORRER
	var vel_bidon := vel_caminar * ReglasDelJugador.MULTIPLICADOR_DE_CORRER_INTERMEDIO

	# Balde con mopa adentro: caminando y corriendo en diagonal/lateral.
	await _recorrer_salida_de_cubiculo(
		almacen, balde, vel_caminar, 1.0, "balde+mopa caminando +lat"
	)
	await _recorrer_salida_de_cubiculo(
		almacen, balde, vel_correr, -1.0, "balde+mopa corriendo -lat", deg_to_rad(45.0)
	)

	# Balde vacío: caminando y corriendo con giro frente al marco.
	balde.call("sacar_util")
	await _recorrer_salida_de_cubiculo(
		almacen, balde, vel_caminar, -1.0, "balde vacio caminando -lat", deg_to_rad(55.0)
	)
	await _recorrer_salida_de_cubiculo(
		almacen, balde, vel_correr, 1.0, "balde vacio corriendo +lat", deg_to_rad(55.0)
	)

	# Los 3 bidones: caminando y corriendo.
	for nombre: String in ["JabonAmarillo", "JabonAzul", "JabonRosa"]:
		var bidon: RigidBody3D = almacen.get_node("Objetos/" + nombre)
		await _recorrer_salida_de_cubiculo(almacen, bidon, vel_caminar, -1.0, nombre + " caminando")
		await _recorrer_salida_de_cubiculo(almacen, bidon, vel_bidon, 1.0, nombre + " corriendo")


func test_agarrar_balde_con_mopa_en_cuartito_mirando_abajo_y_ambos_lados() -> void:
	var almacen := await _armar_almacen(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA - 1)
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	var agarre: Agarre = jugador.get("agarre")
	jugador.set_physics_process(false)
	jugador.set_process(false)
	var balde: RigidBody3D = almacen.get_node("Objetos/Balde")
	var mopa: RigidBody3D = almacen.get_node("Objetos/Mopa")
	assert_bool(balde.call("lleva_a", mopa)).is_true()

	var pose_cuartito := balde.global_transform
	var pos_balde := pose_cuartito.origin
	var pie_cuartito := _punto_libre_cercano(
		jugador, Vector3(pos_balde.x - 0.85, 0.09, pos_balde.z)
	)
	var hacia_balde := pos_balde - pie_cuartito
	hacia_balde.y = 0.0
	var yaw_balde := atan2(-hacia_balde.x, -hacia_balde.z)

	for lado_mopa: float in [-1.0, 1.0]:
		balde.set("_lado_de_la_mopa", lado_mopa)
		balde.call("sincronizar_contenido")
		for pitch: float in [
			deg_to_rad(-20.0),
			deg_to_rad(-40.0),
			deg_to_rad(-60.0),
			ReglasDelJugador.PITCH_MINIMO,
		]:
			jugador.ubicar(Transform3D(Basis.IDENTITY, pie_cuartito))
			_orientar_vista(jugador, yaw_balde, pitch)
			await get_tree().physics_frame
			assert_bool(agarre.pedir_agarrar(balde.get("datos"), balde)).is_true()
			await get_tree().physics_frame
			jugador.call("_acomodar_la_caja", DELTA)
			jugador.call("_acomodar_las_manos", DELTA)
			(
				assert_object(agarre.cuerpo_sostenido())
				. override_failure_message(
					"Se canceló agarre balde+mopa lado=%.0f pitch=%.2f" % [lado_mopa, pitch]
				)
				. is_same(balde)
			)
			assert_bool(balde.call("lleva_a", mopa)).is_true()
			_afirmar_util_valido(
				jugador, balde, "cuartito lado=%.0f pitch=%.2f" % [lado_mopa, pitch]
			)
			_limpiar_manos(jugador)
			balde.global_transform = pose_cuartito
			balde.linear_velocity = Vector3.ZERO
			balde.angular_velocity = Vector3.ZERO
			balde.call("sincronizar_contenido")
			await get_tree().physics_frame


func test_proyeccion_analitica_exacta_sin_inflacion_de_aabb() -> void:
	var almacen := await _armar_almacen(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA - 1)
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	var camara: Camera3D = jugador.get("_camara")
	var agarre: Agarre = jugador.get("agarre")
	jugador.set_physics_process(false)
	jugador.set_process(false)
	var zona := Vector3(180.0, 0.0, 180.0)
	_agregar_pared(zona + Vector3(0.0, -0.1, 0.0), Vector3(12.0, 0.2, 12.0))
	jugador.ubicar(Transform3D(Basis.IDENTITY, zona))
	await get_tree().physics_frame

	var balde: RigidBody3D = almacen.get_node("Objetos/Balde")
	# Con mopa adentro: d_near a 45° es consistente con cabe_delante_de_la_camara.
	assert_bool(agarre.pedir_agarrar(balde.get("datos"), balde)).is_true()
	await get_tree().physics_frame
	_orientar_vista(jugador, 0.0, deg_to_rad(-35.0))
	var base_45 := Basis(Vector3.UP, deg_to_rad(45.0))
	var d_mopa: float = balde.call("distancia_minima_de_camara", camara, base_45)
	balde.global_transform = Transform3D(base_45, camara.to_global(Vector3(0.0, 0.0, -d_mopa)))
	assert_bool(balde.call("cabe_delante_de_la_camara", camara)).is_true()
	balde.global_transform = Transform3D(
		base_45, camara.to_global(Vector3(0.0, 0.0, -d_mopa + 0.01))
	)
	assert_bool(balde.call("cabe_delante_de_la_camara", camara)).is_false()
	_limpiar_manos(jugador)
	balde.call("sacar_util")

	# Para cilindros (Balde vacío y los 3 bidones) a 45°, d_near es menor que la diagonal del AABB.
	var utiles: Array[RigidBody3D] = [
		balde,
		almacen.get_node("Objetos/JabonAmarillo"),
		almacen.get_node("Objetos/JabonAzul"),
		almacen.get_node("Objetos/JabonRosa"),
	]
	for util: RigidBody3D in utiles:
		assert_bool(agarre.pedir_agarrar(util.get("datos"), util)).is_true()
		await get_tree().physics_frame
		if util == balde:
			(util.get("malla") as Node).set("_angulo", 0.0)
		_orientar_vista(jugador, 0.0, 0.0)
		var forma := util.get_node("Forma") as CollisionShape3D
		var cyl := forma.shape as CylinderShape3D
		var d_exacto: float = util.call("distancia_minima_de_camara", camara, base_45)
		var max_z_aabb_cuadrado := (base_45 * forma.position).z + cyl.radius * sqrt(2.0)
		var d_aabb := camara.near + max_z_aabb_cuadrado + UtilDeLimpieza.MARGEN_DELANTE_DE_CAMARA
		(
			assert_float(d_exacto)
			. override_failure_message(
				"%s infla d_near a 45°: exacto=%.4f vs aabb=%.4f" % [util.name, d_exacto, d_aabb]
			)
			. is_less(d_aabb - 0.05)
		)
		util.global_transform = Transform3D(base_45, camara.to_global(Vector3(0.0, 0.0, -d_exacto)))
		assert_bool(util.call("cabe_delante_de_la_camara", camara)).is_true()
		util.global_transform = Transform3D(
			base_45, camara.to_global(Vector3(0.0, 0.0, -d_exacto + 0.01))
		)
		assert_bool(util.call("cabe_delante_de_la_camara", camara)).is_false()
		_limpiar_manos(jugador)


func test_bidones_se_acercan_a_paredes_y_muebles_sin_pared_invisible() -> void:
	var almacen := await _armar_almacen()
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	var agarre: Agarre = jugador.get("agarre")
	jugador.set_physics_process(false)
	jugador.set_process(false)
	var zona := Vector3(195.0, 0.0, 195.0)
	_agregar_pared(zona + Vector3(0.0, -0.1, 0.0), Vector3(12.0, 0.2, 12.0))
	var pared_z := zona.z - 2.0
	_agregar_pared(Vector3(zona.x, 1.5, pared_z - 0.1), Vector3(6.0, 3.0, 0.2))
	await get_tree().physics_frame

	var jabon_azul: RigidBody3D = almacen.get_node("Objetos/JabonAzul")
	for nombre: String in ["JabonAmarillo", "JabonAzul", "JabonRosa"]:
		var bidon: RigidBody3D = almacen.get_node("Objetos/" + nombre)
		var pose_origen := bidon.global_transform
		jugador.ubicar(Transform3D(Basis.IDENTITY, Vector3(zona.x, 0.0, pared_z + 1.8)))
		_orientar_vista(jugador, 0.0, 0.0)
		await get_tree().physics_frame
		assert_bool(agarre.pedir_agarrar(bidon.get("datos"), bidon)).is_true()
		await get_tree().physics_frame
		jugador.call("_acomodar_la_caja", DELTA)
		jugador.call("_acomodar_las_manos", DELTA)
		for paso in 45:
			_avanzar_fisica(jugador, Vector3(0.0, 0.0, -ReglasDelJugador.VELOCIDAD_DE_CAMINATA))
			_afirmar_util_valido(jugador, bidon, "%s pared paso %d" % [nombre, paso])
		var dist_a_pared := jugador.global_position.z - pared_z
		(
			assert_float(dist_a_pared)
			. override_failure_message(
				"%s trabó al jugador lejos de la pared: %.3f m" % [nombre, dist_a_pared]
			)
			. is_less_equal(0.62)
		)
		_limpiar_manos(jugador)
		bidon.global_transform = pose_origen
		await get_tree().physics_frame

	# Contra un mueble real del almacén (el vanitory del baño).
	var lavatorio: Node3D = almacen.get_node("Estructura/vanitory/StaticBody3D")
	var pos_frente := _punto_libre_cercano(
		jugador, Vector3(lavatorio.global_position.x - 1.35, 0.09, lavatorio.global_position.z)
	)
	var hacia_mueble := lavatorio.global_position - pos_frente
	hacia_mueble.y = 0.0
	var yaw_mueble := atan2(-hacia_mueble.x, -hacia_mueble.z)
	var dir_mueble := hacia_mueble.normalized()
	jugador.ubicar(Transform3D(Basis.IDENTITY, pos_frente))
	_orientar_vista(jugador, yaw_mueble, 0.0)
	await get_tree().physics_frame
	for _paso in 35:
		_avanzar_fisica(jugador, dir_mueble * ReglasDelJugador.VELOCIDAD_DE_CAMINATA)
	var avance_vacio := (jugador.global_position - pos_frente).dot(dir_mueble)

	jugador.ubicar(Transform3D(Basis.IDENTITY, pos_frente))
	_orientar_vista(jugador, yaw_mueble, 0.0)
	await get_tree().physics_frame
	assert_bool(agarre.pedir_agarrar(jabon_azul.get("datos"), jabon_azul)).is_true()
	await get_tree().physics_frame
	jugador.call("_acomodar_la_caja", DELTA)
	jugador.call("_acomodar_las_manos", DELTA)
	for paso in 35:
		_avanzar_fisica(jugador, dir_mueble * ReglasDelJugador.VELOCIDAD_DE_CAMINATA)
		_afirmar_util_valido(jugador, jabon_azul, "vanitory paso %d" % paso)
	var avance_bidon := (jugador.global_position - pos_frente).dot(dir_mueble)
	assert_float(avance_vacio - avance_bidon).is_less_equal(0.18)
	_limpiar_manos(jugador)


func test_resguardar_pose_valida_nunca_conserva_util_fuera_de_alcance_y_vuelve_de_examen() -> void:
	var almacen := await _armar_almacen()
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	var camara: Camera3D = jugador.get("_camara")
	var agarre: Agarre = jugador.get("agarre")
	var examen: Examen = jugador.get("examen")
	jugador.set_physics_process(false)
	jugador.set_process(false)
	var zona := Vector3(210.0, 0.0, 210.0)
	_agregar_pared(zona + Vector3(0.0, -0.1, 0.0), Vector3(14.0, 0.2, 14.0))
	_agregar_pared(zona + Vector3(-1.45, 1.5, -0.5), Vector3(2.0, 3.0, 0.16))
	_agregar_pared(zona + Vector3(1.45, 1.5, -0.5), Vector3(2.0, 3.0, 0.16))
	jugador.ubicar(Transform3D(Basis.IDENTITY, zona))
	_orientar_vista(jugador, 0.0, 0.0)
	await get_tree().physics_frame

	var balde: RigidBody3D = almacen.get_node("Objetos/Balde")
	assert_bool(agarre.pedir_agarrar(balde.get("datos"), balde)).is_true()
	await get_tree().physics_frame
	jugador.call("_acomodar_las_manos", DELTA)

	# Una pose guardada fuera del alcance jamás es conservada por `_resguardar_pose_valida_del_util`.
	var pose_lejana := Transform3D(
		balde.global_basis, camara.to_global(Vector3(-0.65, 0.15, -1.25))
	)
	balde.global_transform = pose_lejana
	jugador.set("_util_pose_valida", pose_lejana)
	jugador.set("_tiene_pose_valida_del_util", true)
	assert_bool(jugador.call("_util_cabe_todo", balde)).is_false()
	assert_bool(jugador.call("_resguardar_pose_valida_del_util", balde)).is_true()
	_afirmar_util_valido(jugador, balde, "resguardo tras pose fuera de alcance")
	var guardada: Transform3D = jugador.get("_util_pose_valida")
	balde.global_transform = guardada
	assert_bool(balde.call("esta_al_alcance", camara)).is_true()

	# Volver de Examen junto a una pared conserva alcance sin salto brusco.
	var antes := _afirmar_util_valido(jugador, balde, "antes de Examen")
	assert_bool(examen.iniciar()).is_true()
	examen.terminar()
	var tras := _afirmar_util_valido(jugador, balde, "tras Examen")
	assert_float(tras.distance_to(antes)).is_less_equal(SALTO_MAXIMO)
	_limpiar_manos(jugador)
