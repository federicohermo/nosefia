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


func _punto_libre_en_cubiculo(almacen: Node3D, base: Vector3) -> Vector3:
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	var capsula: CapsuleShape3D = jugador.get_node("Cuerpo").shape
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = capsula
	consulta.collision_mask = jugador.collision_mask
	consulta.exclude = [jugador.get_rid()]
	var espacio := jugador.get_world_3d().direct_space_state
	for desplazamiento_z: float in [0.0, -0.15, -0.3, -0.45, 0.15]:
		for desplazamiento_x: float in [0.0, 0.08, -0.08, 0.15, -0.15]:
			var candidato := Vector3(
				base.x + desplazamiento_x, base.y + 0.92, base.z + desplazamiento_z
			)
			consulta.transform = Transform3D(Basis.IDENTITY, candidato)
			if espacio.intersect_shape(consulta, 1).is_empty():
				return Vector3(candidato.x, base.y, candidato.z)
	return base


func _verificar_giro_de_util(
	jugador: CharacterBody3D, util: RigidBody3D, salto_maximo: float, pitch_lista: Array[float]
) -> float:
	var camara: Camera3D = jugador.get("_camara")
	var peor_salto := 0.0
	for pitch: float in pitch_lista:
		_orientar_vista(jugador, 0.0, pitch)
		_avanzar_manos(jugador, 15)
		var anterior := camara.to_local(util.global_position)
		for paso in range(1, 73):
			var yaw := paso * deg_to_rad(5.0)
			_orientar_vista(jugador, yaw, pitch)
			_avanzar_manos(jugador, 1)
			var actual := camara.to_local(util.global_position)
			var salto := actual.distance_to(anterior)
			peor_salto = maxf(peor_salto, salto)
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
	assert_float(peor_salto).is_less_equal(salto_maximo)
	return peor_salto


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
	var largo_paralelo := -punto_caja.position.z
	assert_float(largo_paralelo).is_equal_approx(brazo.spring_length, 0.01)

	# Girar 45° alejándose de la pared: la semidiagonal de la caja (0.431 m) supera el radio
	# (0.40 m), pero adelante está abierto y no debe saltar al torso (0.0).
	_orientar_vista(jugador, deg_to_rad(-45.0), 0.0)
	_avanzar_manos(jugador, 1)
	var largo_45 := -punto_caja.position.z
	assert_float(largo_45).is_greater(brazo.spring_length * 0.7)

	# Al girar a una pared de frente la retracción es inmediata, y al liberarse vuelve suavizada.
	_orientar_vista(jugador, deg_to_rad(90.0), 0.0)
	jugador.call("_acomodar_la_caja", DELTA)
	var largo_retraido := -punto_caja.position.z
	assert_float(largo_retraido).is_less(0.2)

	# Al girar hacia el lado abierto vuelve con RetornoDeLaMano sin saltar al máximo en 1 paso.
	_orientar_vista(jugador, deg_to_rad(-90.0), 0.0)
	jugador.call("_acomodar_la_caja", DELTA)
	var primer_retorno := -punto_caja.position.z
	assert_float(primer_retorno).is_greater(largo_retraido)
	assert_float(primer_retorno).is_less(brazo.spring_length * 0.9)
	jugador.call("_acomodar_la_caja", DELTA)
	var segundo_retorno := -punto_caja.position.z
	assert_float(segundo_retorno).is_greater(primer_retorno)
	assert_float(segundo_retorno).is_less(brazo.spring_length)

	# Llamar _acomodar_la_caja() sin argumentos coloca de inmediato en la distancia libre.
	jugador.call("_acomodar_la_caja")
	assert_float(-punto_caja.position.z).is_equal_approx(brazo.spring_length, 0.01)


func test_ocupar_el_frente_coloca_de_inmediato_sin_heredar_largo_previo() -> void:
	var jugador := await _armar_jugador_en_espacio()
	var brazo: SpringArm3D = jugador.get_node("Giro/BrazoDeCaja")
	var punto_caja: Node3D = jugador.get_node("Giro/PuntoDeCaja")
	var forma_caja: CollisionShape3D = jugador.get_node("FormaDeLaCaja")
	_agregar_pared(Vector3(0.0, 1.2, -0.7), Vector3(4.0, 2.4, 0.2))
	await get_tree().physics_frame
	_orientar_vista(jugador, 0.0, 0.0)
	jugador.ocupar_el_frente(true)
	var cerca := -punto_caja.position.z
	assert_float(cerca).is_less(brazo.spring_length * 0.5)
	assert_bool(forma_caja.disabled).is_false()
	var espacio := jugador.get_world_3d().direct_space_state
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = forma_caja.shape
	consulta.transform = forma_caja.global_transform
	consulta.collision_mask = brazo.collision_mask
	consulta.exclude = [jugador.get_rid()]
	assert_array(espacio.intersect_shape(consulta, 1)).is_empty()

	# Alejarse y volver a agarrar: no hereda el largo comprimido anterior.
	jugador.ocupar_el_frente(false)
	jugador.global_position = Vector3(0.0, 0.0, 3.0)
	await get_tree().physics_frame
	jugador.ocupar_el_frente(true)
	assert_float(-punto_caja.position.z).is_equal_approx(brazo.spring_length, 0.01)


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
	jugador.ubicar(Transform3D(Basis.IDENTITY, punto))
	await get_tree().physics_frame

	assert_bool(agarre.pedir_agarrar(balde.get("datos"), balde)).is_true()
	await get_tree().physics_frame
	var pitches: Array[float] = [0.0, deg_to_rad(-45.0), ReglasDelJugador.PITCH_MINIMO]
	balde.set("con_agua", false)
	_verificar_giro_de_util(jugador, balde, SALTO_MAXIMO_EN_CUBICULO, pitches)
	balde.set("con_agua", true)
	_verificar_giro_de_util(jugador, balde, SALTO_MAXIMO_EN_CUBICULO, [0.0, deg_to_rad(-45.0)])
	_limpiar_manos(jugador)


func test_bidones_y_mopa_y_tope_de_pitch_sin_cruzar_near_ni_perder_verticalidad() -> void:
	var almacen := await _armar_almacen()
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	jugador.set_physics_process(false)
	jugador.set_process(false)
	var agarre: Agarre = jugador.get("agarre")
	var camara: Camera3D = jugador.get("_camara")
	var examen: Examen = jugador.get("examen")
	var jabon_ref: Node3D = almacen.get_node("Objetos/JabonAmarillo")
	var posicion_cuartito := _punto_libre_en_cubiculo(
		almacen, Vector3(jabon_ref.global_position.x - 1.4, 0.09, jabon_ref.global_position.z)
	)
	jugador.ubicar(Transform3D(Basis.IDENTITY, posicion_cuartito))
	await get_tree().physics_frame

	for nombre: String in ["JabonAmarillo", "JabonAzul", "JabonRosa"]:
		var bidon: RigidBody3D = almacen.get_node("Objetos/" + nombre)
		assert_bool(agarre.pedir_agarrar(bidon.get("datos"), bidon)).is_true()
		jugador.ocupar_el_frente(true)
		await get_tree().physics_frame
		_verificar_giro_de_util(
			jugador,
			bidon,
			SALTO_MAXIMO_BIDON,
			[0.0, ReglasDelJugador.PITCH_MINIMO, ReglasDelJugador.PITCH_MAXIMO]
		)
		# Entrar y salir de Examen conserva la pose válida al volver.
		assert_bool(examen.iniciar()).is_true()
		examen.terminar()
		_avanzar_manos(jugador, 1)
		assert_bool(bidon.call("cabe_delante_de_la_camara", camara)).is_true()
		assert_bool(jugador.call("_cabe_el_util", bidon)).is_true()
		_limpiar_manos(jugador)

	# La mopa (es_largo = true) conserva el retroceso por su brazo y preparar_el_uso_en_la_mano.
	var mopa: RigidBody3D = almacen.get_node("Objetos/Mopa")
	assert_bool(agarre.pedir_agarrar(mopa.get("datos"), mopa)).is_true()
	_orientar_vista(jugador, deg_to_rad(90.0), 0.0)
	_avanzar_manos(jugador, 3)
	jugador.preparar_el_uso_en_la_mano()
	assert_bool(mopa.get_parent() == agarre.punto_de_carga).is_true()
	_limpiar_manos(jugador)
