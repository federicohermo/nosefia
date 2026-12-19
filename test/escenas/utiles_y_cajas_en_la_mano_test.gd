## Reacción continua de balde, bidones y cajas en la mano al chocar o girar junto a sólidos.
extends GdUnitTestSuite

const ESCENA_DEL_ALMACEN := "res://src/escenas/almacen.tscn"
const ESCENA_DEL_JUGADOR := "res://src/escenas/jugador.tscn"
const DELTA := 1.0 / 60.0
const SALTO_MAXIMO_EN_CUBICULO := 0.22
const SALTO_MAXIMO_BIDON := 0.25


func before_test() -> void:
	Guardado.new().borrar()


func after_test() -> void:
	Guardado.new().borrar()


func _armar_almacen() -> Node3D:
	var almacen: Node3D = auto_free(load(ESCENA_DEL_ALMACEN).instantiate())
	almacen.set("compradores_de_la_apertura", func(_n: int) -> Array[Comprador]: return [])
	add_child(almacen)
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	var persiana: PersianaDeLaNoche = almacen.get_node("Interfaz/PersianaDeLaNoche")
	persiana.terminar()
	return almacen


func _armar_jugador_en_espacio() -> CharacterBody3D:
	var suelo := StaticBody3D.new()
	var forma_suelo := CollisionShape3D.new()
	var caja_suelo := BoxShape3D.new()
	caja_suelo.size = Vector3(20.0, 0.2, 20.0)
	forma_suelo.shape = caja_suelo
	forma_suelo.position = Vector3(0.0, -0.1, 0.0)
	suelo.add_child(forma_suelo)
	add_child(auto_free(suelo))
	var jugador: CharacterBody3D = auto_free(load(ESCENA_DEL_JUGADOR).instantiate())
	add_child(jugador)
	jugador.ubicar(Transform3D(Basis.IDENTITY, Vector3.ZERO))
	jugador.set_physics_process(false)
	jugador.set_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	return jugador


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


func _avanzar_manos(jugador: CharacterBody3D, pasos: int = 1) -> void:
	for _i in pasos:
		jugador.call("_acomodar_las_manos", DELTA)
		jugador.call("_acomodar_la_caja", DELTA)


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


func _punto_libre_en_cubiculo(almacen: Node3D, base: Vector3) -> Vector3:
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	for desplazamiento_z: float in [0.0, -0.15, 0.15, -0.3, 0.3, -0.5, 0.5, -0.75, 0.75, -1.0, 1.0]:
		for desplazamiento_x: float in [
			0.0, 0.15, -0.15, 0.3, -0.3, 0.5, -0.5, 0.75, -0.75, 1.0, -1.0
		]:
			var candidato := Vector3(base.x + desplazamiento_x, base.y, base.z + desplazamiento_z)
			if _capsula_libre_en(jugador, candidato):
				return candidato
	assert_bool(false).override_failure_message("No hay punto libre cerca de %s" % base).is_true()
	return base


func _verificar_caja_libre(jugador: CharacterBody3D, etiqueta: String) -> void:
	var brazo: SpringArm3D = jugador.get_node("Giro/BrazoDeCaja")
	var forma_caja: CollisionShape3D = jugador.get_node("FormaDeLaCaja")
	assert_bool(forma_caja.disabled).override_failure_message(etiqueta).is_false()
	var espacio := jugador.get_world_3d().direct_space_state
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = forma_caja.shape
	consulta.transform = forma_caja.global_transform
	consulta.collision_mask = brazo.collision_mask
	consulta.exclude = [jugador.get_rid()]
	(
		assert_array(espacio.intersect_shape(consulta, 1))
		. override_failure_message("FormaDeLaCaja solapada en %s" % etiqueta)
		. is_empty()
	)


func _pose_de_reposo_bloqueada(jugador: CharacterBody3D, util: RigidBody3D) -> bool:
	var camara: Camera3D = jugador.get("_camara")
	var ancla := util.get_parent() as Node3D
	var anterior := util.global_transform
	var derecha := camara.global_basis.x
	derecha.y = 0.0
	var vertical := Basis.IDENTITY
	if derecha.length_squared() >= 0.000001:
		derecha = derecha.normalized()
		vertical = Basis(derecha, Vector3.UP, derecha.cross(Vector3.UP))
	util.global_transform = Transform3D(vertical, ancla.global_position)
	var bloqueada: bool = (
		not util.call("cabe_delante_de_la_camara", camara)
		or not jugador.call("_cabe_el_util", util)
	)
	util.global_transform = anterior
	return bloqueada


func _verificar_giro_de_util(
	jugador: CharacterBody3D, util: RigidBody3D, salto_maximo: float, pitch_lista: Array[float]
) -> int:
	var camara: Camera3D = jugador.get("_camara")
	var peor_salto := 0.0
	var peor_detalle := ""
	var poses_bloqueadas := 0
	for pitch: float in pitch_lista:
		_orientar_vista(jugador, 0.0, pitch)
		_avanzar_manos(jugador, 15)
		var anterior := camara.to_local(util.global_position)
		for paso in range(1, 73):
			var yaw := paso * deg_to_rad(5.0)
			_orientar_vista(jugador, yaw, pitch)
			if _pose_de_reposo_bloqueada(jugador, util):
				poses_bloqueadas += 1
			_avanzar_manos(jugador, 1)
			var actual := camara.to_local(util.global_position)
			var salto := actual.distance_to(anterior)
			if salto > peor_salto:
				peor_salto = salto
				peor_detalle = (
					"%s pos=%s pitch=%.2f yaw=%.1f prev=%s curr=%s"
					% [util.name, jugador.global_position, pitch, rad_to_deg(yaw), anterior, actual]
				)
			(
				assert_bool(util.call("cabe_delante_de_la_camara", camara))
				. override_failure_message(
					(
						"%s cruzó near en pitch=%.2f yaw=%.1f pos_cam=%s"
						% [util.name, pitch, rad_to_deg(yaw), actual]
					)
				)
				. is_true()
			)
			(
				assert_bool(jugador.call("_cabe_el_util", util))
				. override_failure_message(
					(
						"%s atravesó un sólido en pitch=%.2f yaw=%.1f pos_cam=%s"
						% [util.name, pitch, rad_to_deg(yaw), actual]
					)
				)
				. is_true()
			)
			assert_float(util.global_basis.y.dot(Vector3.UP)).is_greater(0.999)
			anterior = actual
	(
		assert_int(poses_bloqueadas)
		. override_failure_message("%s no enfrentó ninguna pose de reposo bloqueada" % util.name)
		. is_greater(0)
	)
	(
		assert_float(peor_salto)
		. override_failure_message("Salto excesivo: %s salto=%.4f" % [peor_detalle, peor_salto])
		. is_less_equal(salto_maximo)
	)
	return poses_bloqueadas


func _verificar_retorno_de_examen(
	jugador: CharacterBody3D, util: RigidBody3D, yaw_preferido: float
) -> void:
	var camara: Camera3D = jugador.get("_camara")
	var examen: Examen = jugador.get("examen")
	var encontrado := false
	_orientar_vista(jugador, yaw_preferido, 0.0)
	if _pose_de_reposo_bloqueada(jugador, util):
		encontrado = true
	else:
		for paso in range(1, 72):
			_orientar_vista(jugador, yaw_preferido + paso * deg_to_rad(5.0), 0.0)
			if _pose_de_reposo_bloqueada(jugador, util):
				encontrado = true
				break
	assert_bool(encontrado).is_true()
	_avanzar_manos(jugador, 1)
	assert_bool(util.call("cabe_delante_de_la_camara", camara)).is_true()
	assert_bool(jugador.call("_cabe_el_util", util)).is_true()
	assert_bool(examen.iniciar()).is_true()
	examen.terminar()
	# Inmediatamente al terminar, antes de avanzar las manos, la pose ya es válida.
	assert_bool(util.call("cabe_delante_de_la_camara", camara)).is_true()
	assert_bool(jugador.call("_cabe_el_util", util)).is_true()
	_avanzar_manos(jugador, 1)
	assert_bool(util.call("cabe_delante_de_la_camara", camara)).is_true()
	assert_bool(jugador.call("_cabe_el_util", util)).is_true()


func _punto_junto_a_gondola_con_stock(almacen: Node3D) -> Vector3:
	var reposicion: Node3D = almacen.get_node("ReposicionManual")
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	var estante: Estante = reposicion.get("repositor").estante()
	var primero := AABB()
	var hallado := false
	for id: Producto.Id in reposicion.call("casilleros"):
		var producto := Catalogo.de(id)
		var vacios := estante.casilleros_vacios(producto)
		var total: int = reposicion.call("casilleros")[id]
		for indice in total:
			if indice in vacios:
				continue
			primero = reposicion.call("zona", id, indice)
			if primero.size != Vector3.ZERO:
				hallado = true
				break
		if hallado:
			break
	assert_bool(hallado).override_failure_message("No hay casillero con stock").is_true()
	var centro := primero.get_center()
	for radio: float in [0.55, 0.7, 0.85, 1.0]:
		for dir: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			var candidato := Vector3(centro.x + dir.x * radio, 0.09, centro.z + dir.z * radio)
			if _capsula_libre_en(jugador, candidato):
				return candidato
	assert_bool(false).override_failure_message("Sin punto libre junto a góndola").is_true()
	return Vector3.ZERO


func test_caja_a_45_grados_junto_a_pared_no_salta_al_torso_y_vuelve_suavizada() -> void:
	var jugador := await _armar_jugador_en_espacio()
	var capsula: CapsuleShape3D = jugador.get_node("Cuerpo").shape
	var brazo: SpringArm3D = jugador.get_node("Giro/BrazoDeCaja")
	var punto_caja: Node3D = jugador.get_node("Giro/PuntoDeCaja")
	# Pared a x = 0, cápsula rozándola en x = radius.
	_agregar_pared(Vector3(-0.1, 1.2, 0.0), Vector3(0.2, 2.4, 8.0))
	await get_tree().physics_frame
	jugador.global_position = Vector3(capsula.radius, 0.0, 0.0)
	_orientar_vista(jugador, 0.0, 0.0)
	jugador.ocupar_el_frente(true)
	assert_float(-punto_caja.position.z).is_equal_approx(brazo.spring_length, 0.01)
	_verificar_caja_libre(jugador, "paralelo al agarrar")

	# Girar 45° alejándose de la pared (-45°): adelante está abierto y no salta al torso.
	_orientar_vista(jugador, deg_to_rad(-45.0), 0.0)
	_avanzar_manos(jugador, 1)
	assert_float(-punto_caja.position.z).is_greater(brazo.spring_length * 0.7)
	_verificar_caja_libre(jugador, "física -45°")

	# Girar 45° hacia la pared (+45°): se separa de la pared y la forma no penetra.
	_orientar_vista(jugador, deg_to_rad(45.0), 0.0)
	_avanzar_manos(jugador, 1)
	_verificar_caja_libre(jugador, "física +45°")

	# Agarrar directamente en ambos sentidos (±45°) también queda libre antes de habilitar.
	jugador.ocupar_el_frente(false)
	_orientar_vista(jugador, deg_to_rad(-45.0), 0.0)
	jugador.ocupar_el_frente(true)
	_verificar_caja_libre(jugador, "agarrar -45°")
	jugador.ocupar_el_frente(false)
	_orientar_vista(jugador, deg_to_rad(45.0), 0.0)
	jugador.ocupar_el_frente(true)
	_verificar_caja_libre(jugador, "agarrar +45°")

	# Al girar a una pared de frente la retracción es inmediata, y al liberarse vuelve suavizada.
	_orientar_vista(jugador, deg_to_rad(90.0), 0.0)
	jugador.call("_acomodar_la_caja", DELTA)
	var largo_retraido := -punto_caja.position.z
	assert_float(largo_retraido).is_less(0.2)
	_verificar_caja_libre(jugador, "frente a pared 90°")

	# Al girar hacia el lado abierto vuelve con RetornoDeLaMano sin saltar al máximo en 1 paso.
	_orientar_vista(jugador, deg_to_rad(-90.0), 0.0)
	jugador.call("_acomodar_la_caja", DELTA)
	var primer_retorno := -punto_caja.position.z
	assert_float(primer_retorno).is_greater(largo_retraido)
	assert_float(primer_retorno).is_less(brazo.spring_length * 0.9)
	_verificar_caja_libre(jugador, "primer retorno -90°")
	jugador.call("_acomodar_la_caja", DELTA)
	var segundo_retorno := -punto_caja.position.z
	assert_float(segundo_retorno).is_greater(primer_retorno)
	assert_float(segundo_retorno).is_less(brazo.spring_length)
	_verificar_caja_libre(jugador, "segundo retorno -90°")

	# Llamar _acomodar_la_caja() sin argumentos coloca de inmediato en la distancia libre.
	jugador.call("_acomodar_la_caja")
	assert_float(-punto_caja.position.z).is_equal_approx(brazo.spring_length, 0.01)
	_verificar_caja_libre(jugador, "acomodar sin delta")


func test_ocupar_el_frente_coloca_de_inmediato_sin_heredar_largo_previo() -> void:
	var jugador := await _armar_jugador_en_espacio()
	var brazo: SpringArm3D = jugador.get_node("Giro/BrazoDeCaja")
	var punto_caja: Node3D = jugador.get_node("Giro/PuntoDeCaja")
	_agregar_pared(Vector3(0.0, 1.2, -0.7), Vector3(4.0, 2.4, 0.2))
	await get_tree().physics_frame
	_orientar_vista(jugador, 0.0, 0.0)
	jugador.ocupar_el_frente(true)
	assert_float(-punto_caja.position.z).is_less(brazo.spring_length * 0.5)
	_verificar_caja_libre(jugador, "agarrar contra pared")

	# Alejarse y volver a agarrar: no hereda el largo comprimido anterior.
	jugador.ocupar_el_frente(false)
	jugador.global_position = Vector3(0.0, 0.0, 3.0)
	await get_tree().physics_frame
	jugador.ocupar_el_frente(true)
	assert_float(-punto_caja.position.z).is_equal_approx(brazo.spring_length, 0.01)
	_verificar_caja_libre(jugador, "agarrar lejos")


func test_bidon_frente_a_tabique_fino_conserva_pose_valida() -> void:
	var almacen := await _armar_almacen()
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	var camara: Camera3D = jugador.get("_camara")
	var agarre: Agarre = jugador.get("agarre")
	jugador.set_physics_process(false)
	jugador.set_process(false)
	var origen := Vector3(40.0, 0.0, 40.0)
	_agregar_pared(origen + Vector3(0.0, -0.1, 0.0), Vector3(12.0, 0.2, 12.0))
	# Tabique fino de 0.10 m con cara cercana a 0.40 m del jugador en origen.
	_agregar_pared(origen + Vector3(0.0, 1.2, -0.45), Vector3(4.0, 2.4, 0.10))
	jugador.ubicar(Transform3D(Basis.IDENTITY, origen))
	await get_tree().physics_frame
	var bidon: RigidBody3D = almacen.get_node("Objetos/JabonAzul")
	assert_bool(agarre.pedir_agarrar(bidon.get("datos"), bidon)).is_true()
	await get_tree().physics_frame

	# Al girar desde espacio abierto hacia el tabique fino, conserva pose válida (near + rayo).
	_orientar_vista(jugador, deg_to_rad(180.0), 0.0)
	_avanzar_manos(jugador, 1)
	assert_bool(bidon.call("cabe_delante_de_la_camara", camara)).is_true()
	assert_bool(jugador.call("_cabe_el_util", bidon)).is_true()
	for paso in range(1, 13):
		_orientar_vista(jugador, deg_to_rad(180.0 - paso * 15.0), 0.0)
		_avanzar_manos(jugador, 1)
		assert_bool(bidon.call("cabe_delante_de_la_camara", camara)).is_true()
		assert_bool(jugador.call("_cabe_el_util", bidon)).is_true()

	# Al acercarse de frente desde 1.2 m hasta 0.40 m del tabique, ambos predicados siguen en true.
	jugador.ubicar(Transform3D(Basis.IDENTITY, origen + Vector3(0.0, 0.0, 0.8)))
	_orientar_vista(jugador, 0.0, 0.0)
	_avanzar_manos(jugador, 1)
	assert_bool(bidon.call("cabe_delante_de_la_camara", camara)).is_true()
	assert_bool(jugador.call("_cabe_el_util", bidon)).is_true()
	jugador.global_position = origen
	_avanzar_manos(jugador, 1)
	assert_bool(bidon.call("cabe_delante_de_la_camara", camara)).is_true()
	assert_bool(jugador.call("_cabe_el_util", bidon)).is_true()
	_limpiar_manos(jugador)


func test_balde_vacio_y_con_agua_en_cubiculo_gira_sin_saltos_ni_cruzar_near() -> void:
	var almacen := await _armar_almacen()
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	jugador.set_physics_process(false)
	jugador.set_process(false)
	var agarre: Agarre = jugador.get("agarre")
	var balde: RigidBody3D = almacen.get_node("Objetos/Balde")
	var mancha_cubiculo: Node3D = almacen.get_node(
		"LimpiezaDelAlmacen/ManchaEnElPisoDelOtroInodoro"
	)
	var punto := _punto_libre_en_cubiculo(
		almacen, Vector3(mancha_cubiculo.global_position.x, 0.09, mancha_cubiculo.global_position.z)
	)
	assert_bool(_capsula_libre_en(jugador, punto)).is_true()
	jugador.ubicar(Transform3D(Basis.IDENTITY, punto))
	await get_tree().physics_frame

	assert_bool(agarre.pedir_agarrar(balde.get("datos"), balde)).is_true()
	await get_tree().physics_frame
	var pitches: Array[float] = [0.0, deg_to_rad(-45.0), ReglasDelJugador.PITCH_MINIMO]
	balde.set("con_agua", false)
	_verificar_giro_de_util(jugador, balde, SALTO_MAXIMO_EN_CUBICULO, pitches)
	balde.set("con_agua", true)
	_verificar_giro_de_util(jugador, balde, SALTO_MAXIMO_EN_CUBICULO, [0.0, deg_to_rad(-45.0)])
	_verificar_retorno_de_examen(jugador, balde, deg_to_rad(90.0))
	_limpiar_manos(jugador)


func test_bidones_y_mopa_y_tope_de_pitch_sin_cruzar_near_ni_perder_verticalidad() -> void:
	var almacen := await _armar_almacen()
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	jugador.set_physics_process(false)
	jugador.set_process(false)
	var agarre: Agarre = jugador.get("agarre")
	var balde: RigidBody3D = almacen.get_node("Objetos/Balde")
	var brazo_carga: SpringArm3D = jugador.get_node("Giro/Camara/BrazoDeCarga")
	var jabon_ref: Node3D = almacen.get_node("Objetos/JabonAmarillo")
	var puerta: Node3D = almacen.get_node("Estructura/puerta_limpieza/CuerpoDeLaHoja")
	var pos_cuartito := _punto_libre_en_cubiculo(
		almacen, Vector3(jabon_ref.global_position.x - 1.4, 0.09, jabon_ref.global_position.z)
	)
	var pos_puerta := _punto_libre_en_cubiculo(
		almacen, Vector3(puerta.global_position.x, 0.09, puerta.global_position.z)
	)
	var pos_gondola := _punto_junto_a_gondola_con_stock(almacen)
	assert_bool(_capsula_libre_en(jugador, pos_cuartito)).is_true()
	assert_bool(_capsula_libre_en(jugador, pos_puerta)).is_true()
	assert_bool(_capsula_libre_en(jugador, pos_gondola)).is_true()

	for nombre: String in ["JabonAmarillo", "JabonAzul", "JabonRosa"]:
		var bidon: RigidBody3D = almacen.get_node("Objetos/" + nombre)
		assert_bool(agarre.pedir_agarrar(bidon.get("datos"), bidon)).is_true()
		jugador.ocupar_el_frente(true)
		for punto: Vector3 in [pos_cuartito, pos_puerta, pos_gondola]:
			jugador.ubicar(Transform3D(Basis.IDENTITY, punto))
			await get_tree().physics_frame
			_verificar_giro_de_util(
				jugador,
				bidon,
				SALTO_MAXIMO_BIDON,
				[0.0, ReglasDelJugador.PITCH_MINIMO, ReglasDelJugador.PITCH_MAXIMO]
			)
		jugador.ubicar(Transform3D(Basis.IDENTITY, pos_cuartito))
		await get_tree().physics_frame
		_verificar_retorno_de_examen(jugador, bidon, deg_to_rad(90.0))
		_limpiar_manos(jugador)

	# La mopa (es_largo = true) retrae contra una pared y conserva la mojada.
	jugador.ubicar(Transform3D(Basis.IDENTITY, pos_cuartito))
	await get_tree().physics_frame
	var mopa: RigidBody3D = almacen.get_node("Objetos/Mopa")
	assert_bool(agarre.pedir_agarrar(mopa.get("datos"), mopa)).is_true()
	var pared_cerca := pos_cuartito + Vector3(-0.6, 1.2, 0.0)
	_agregar_pared(pared_cerca, Vector3(0.2, 2.4, 3.0))
	await get_tree().physics_frame
	_orientar_vista(jugador, deg_to_rad(90.0), 0.0)
	_avanzar_manos(jugador, 3)
	assert_float(-agarre.punto_de_carga.position.z).is_less(brazo_carga.spring_length)
	assert_bool(jugador.call("_cabe_el_util", mopa)).is_true()
	mopa.call("mostrar_la_mojada", balde)
	assert_object(mopa.get("contacto_del_movimiento")).is_same(balde)
	jugador.preparar_el_uso_en_la_mano()
	assert_object(mopa.get("contacto_del_movimiento")).is_same(balde)
	assert_bool(mopa.get("_bajada") != null).is_true()
	_limpiar_manos(jugador)
