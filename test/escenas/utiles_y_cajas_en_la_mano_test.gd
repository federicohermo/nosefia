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


func _avanzar_fisica_del_juego(jugador: CharacterBody3D, pasos: int = 1) -> void:
	for _i in pasos:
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


func test_caja_en_pasillo_estrecho_limita_giro_y_no_desactiva_forma() -> void:
	var jugador := await _armar_jugador_en_espacio()
	var brazo: SpringArm3D = jugador.get_node("Giro/BrazoDeCaja")
	var forma_caja: CollisionShape3D = jugador.get_node("FormaDeLaCaja")
	var punto_caja: Node3D = jugador.get_node("Giro/PuntoDeCaja")
	var giro: Node3D = jugador.get("_giro")
	# Dos paredes paralelas a 0.41 m de cada lado (paso de 0.82 m: la cápsula de 0.80 m entra,
	# la caja de 0.61 m entra en paralelo pero necesita 0.863 m a 45°).
	_agregar_pared(Vector3(-0.51, 1.2, 0.0), Vector3(0.2, 2.4, 3.0))
	_agregar_pared(Vector3(0.51, 1.2, 0.0), Vector3(0.2, 2.4, 3.0))
	await get_tree().physics_frame
	jugador.global_position = Vector3.ZERO
	_orientar_vista(jugador, 0.0, 0.0)
	jugador.ocupar_el_frente(true)
	_verificar_caja_libre(jugador, "pasillo paralelo al agarrar")

	# Girar hacia 45°: conserva pose libre, limita el yaw y la forma sigue activa.
	_orientar_vista(jugador, deg_to_rad(45.0), 0.0)
	_avanzar_manos(jugador, 1)
	_verificar_caja_libre(jugador, "pasillo giro hacia 45°")
	assert_float(absf(giro.rotation.y)).is_less(deg_to_rad(44.0))

	# Salir del pasillo hacia zona libre: la forma sigue activa y libre y vuelve al máximo.
	jugador.global_position = Vector3(0.0, 0.0, -3.5)
	_orientar_vista(jugador, deg_to_rad(45.0), 0.0)
	_avanzar_manos(jugador, 1)
	_verificar_caja_libre(jugador, "al salir del pasillo")
	jugador.call("_acomodar_la_caja")
	assert_float(-punto_caja.position.z).is_equal_approx(brazo.spring_length, 0.01)
	_verificar_caja_libre(jugador, "libre extendida tras salir")

	# Agarrar directamente a 45° dentro del pasillo: ajusta a pose válida, activa y libre.
	jugador.ocupar_el_frente(false)
	jugador.global_position = Vector3.ZERO
	_orientar_vista(jugador, deg_to_rad(45.0), 0.0)
	jugador.ocupar_el_frente(true)
	_verificar_caja_libre(jugador, "agarrar directo a 45° en pasillo")
	_orientar_vista(jugador, deg_to_rad(45.0), 0.0)
	_avanzar_manos(jugador, 1)
	_verificar_caja_libre(jugador, "girar tras agarrar a 45° en pasillo")
	jugador.global_position = Vector3(0.0, 0.0, -3.5)
	_avanzar_manos(jugador, 1)
	_verificar_caja_libre(jugador, "salir tras agarrar a 45° en pasillo")
	jugador.ocupar_el_frente(false)
	assert_bool(forma_caja.disabled).is_true()


func _verificar_cancelacion_segura(
	objeto: RigidBody3D,
	padre_origen: Node,
	pos_origen: Vector3,
	agarre: Agarre,
	forma_caja: CollisionShape3D,
	agarrados: int,
	soltados: int,
	etiqueta: String
) -> void:
	(
		assert_bool(forma_caja.disabled)
		. override_failure_message("FormaDeLaCaja activa en %s" % etiqueta)
		. is_true()
	)
	assert_object(agarre.manos().sostenido()).is_null()
	assert_object(agarre.cuerpo_sostenido()).is_null()
	assert_int(agarrados).override_failure_message("Reagarre en %s" % etiqueta).is_equal(1)
	assert_int(soltados).override_failure_message("Soltado en %s" % etiqueta).is_equal(0)
	assert_object(objeto.get_parent()).is_same(padre_origen)
	assert_bool(objeto.top_level).is_false()
	(
		assert_float(objeto.global_position.x)
		. override_failure_message("%s cambió X en %s" % [objeto.name, etiqueta])
		. is_equal_approx(pos_origen.x, 0.001)
	)
	(
		assert_float(objeto.global_position.z)
		. override_failure_message("%s cambió Z en %s" % [objeto.name, etiqueta])
		. is_equal_approx(pos_origen.z, 0.001)
	)
	(
		assert_float(objeto.global_position.y)
		. override_failure_message(
			(
				"%s se movió de %s a %s en %s"
				% [objeto.name, pos_origen, objeto.global_position, etiqueta]
			)
		)
		. is_equal_approx(pos_origen.y, ReglasDeLosObjetos.ROCE + 0.001)
	)
	assert_int(objeto.collision_layer).is_greater(0)
	assert_int(objeto.collision_mask).is_greater(0)


func _buscar_caja_visible(almacen: Node3D) -> RigidBody3D:
	for hijo in almacen.get_node("Objetos").get_children():
		if (
			hijo is RigidBody3D
			and hijo.name.begins_with("CajaDe")
			and hijo.visible
			and hijo.collision_layer > 0
		):
			return hijo
	assert_bool(false).override_failure_message("No hay caja visible en el depósito").is_true()
	return null


func _agregar_anillo_de_muros(
	centro: Vector3, radio_interno: float, espesor: float, y_inf: float, y_sup: float
) -> void:
	var lados := 16
	var alto := y_sup - y_inf
	var y_centro := (y_inf + y_sup) * 0.5
	var radio_centro := radio_interno + espesor * 0.5
	var largo_cara := 2.0 * (radio_interno + espesor) * tan(PI / lados) + 0.05
	for i in lados:
		var angulo := TAU * i / lados
		var pared := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(espesor, alto, largo_cara)
		forma.shape = caja
		pared.add_child(forma)
		pared.position = (
			centro + Vector3(cos(angulo) * radio_centro, y_centro, sin(angulo) * radio_centro)
		)
		pared.rotation.y = -angulo
		add_child(auto_free(pared))


func test_caja_sin_pose_inicial_no_activa_forma_y_cancela_agarre() -> void:
	var almacen := await _armar_almacen()
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	var agarre: Agarre = jugador.get("agarre")
	var forma_caja: CollisionShape3D = jugador.get_node("FormaDeLaCaja")
	jugador.set_physics_process(false)
	jugador.set_process(false)

	# Anillo de 16 muros a 0.41 m: la cápsula (0.40 m) cabe libre, pero el bidón no cabe en ningún
	# ángulo ni altura en mano (0.90..2.40 m) mientras el piso y un apoyo alcanzable quedan libres.
	var origen_bidon := Vector3(50.0, 0.0, 50.0)
	_agregar_pared(origen_bidon + Vector3(0.0, -0.1, 0.0), Vector3(8.0, 0.2, 8.0))
	_agregar_anillo_de_muros(origen_bidon, 0.41, 1.60, 0.90, 2.40)

	var bidon: RigidBody3D = almacen.get_node("Objetos/JabonAzul")
	var padre_bidon := bidon.get_parent()
	var formas_bidon: Array[CollisionShape3D] = jugador.call("_formas_de", bidon)
	var limites_bidon: AABB = jugador.call("_limites_de", bidon, formas_bidon)
	var pose_bidon := Transform3D(
		Basis.IDENTITY,
		(
			origen_bidon
			+ Vector3(
				0.65 - limites_bidon.get_center().x,
				ReglasDeLosObjetos.ROCE - limites_bidon.position.y,
				-limites_bidon.get_center().z
			)
		)
	)
	bidon.set("_origen_en_el_mundo", pose_bidon)
	bidon.global_transform = pose_bidon
	var pos_bidon := pose_bidon.origin

	# Anillo de 16 muros a 0.41 m a la altura de FormaDeLaCaja (0.83..1.45 m): la cápsula cabe
	# libre pero la caja no cabe en ningún ángulo (con el margen de Jolt) y el piso queda accesible.
	var origen_caja := Vector3(72.0, 0.0, 50.0)
	_agregar_pared(origen_caja + Vector3(0.0, -0.1, 0.0), Vector3(8.0, 0.2, 8.0))
	_agregar_anillo_de_muros(origen_caja, 0.41, 1.60, 0.83, 1.45)

	var caja := _buscar_caja_visible(almacen)
	var padre_caja := caja.get_parent()
	var formas_caja: Array[CollisionShape3D] = jugador.call("_formas_de", caja)
	var limites_caja: AABB = jugador.call("_limites_de", caja, formas_caja)
	var pose_caja := Transform3D(
		Basis.IDENTITY,
		(
			origen_caja
			+ Vector3(
				0.90 - limites_caja.get_center().x,
				ReglasDeLosObjetos.ROCE - limites_caja.position.y,
				-limites_caja.get_center().z
			)
		)
	)
	caja.call("declarar_origen", pose_caja)
	caja.global_transform = pose_caja
	caja.call("quedarse_quieta")
	var pos_caja := pose_caja.origin

	var eventos := [0, 0]
	var al_agarrar := func(_n: Node3D) -> void: eventos[0] += 1
	var al_soltar := func(_n: Node3D) -> void: eventos[1] += 1
	agarre.objeto_agarrado.connect(al_agarrar)
	agarre.objeto_soltado.connect(al_soltar)

	jugador.ubicar(Transform3D(Basis.IDENTITY, origen_bidon))
	await get_tree().physics_frame
	assert_bool(_capsula_libre_en(jugador, jugador.global_position)).is_true()
	eventos[0] = 0
	eventos[1] = 0
	assert_bool(agarre.pedir_agarrar(bidon.get("datos"), bidon)).is_true()
	_verificar_cancelacion_segura(
		bidon,
		padre_bidon,
		pos_bidon,
		agarre,
		forma_caja,
		eventos[0],
		eventos[1],
		"bidón cancelado al agarrar"
	)
	await _verificar_objeto_libre_y_apoyado(
		bidon, jugador, pos_bidon, "bidón cancelado por flujo normal", false
	)
	await _enfocar_desde_puesto_alcanzable(
		jugador, origen_bidon, bidon, "bidón cancelado por flujo normal"
	)

	jugador.ubicar(Transform3D(Basis.IDENTITY, origen_caja))
	await get_tree().physics_frame
	assert_bool(_capsula_libre_en(jugador, jugador.global_position)).is_true()
	eventos[0] = 0
	eventos[1] = 0
	assert_bool(agarre.pedir_agarrar(caja.get("datos"), caja)).is_true()
	jugador.ocupar_el_frente(true)
	_verificar_cancelacion_segura(
		caja, padre_caja, pos_caja, agarre, forma_caja, eventos[0], eventos[1], "caja cancelada"
	)
	await _verificar_objeto_libre_y_apoyado(
		caja, jugador, pos_caja, "caja cancelada por flujo normal", false
	)
	await _enfocar_desde_puesto_alcanzable(
		jugador, origen_caja, caja, "caja cancelada por flujo normal"
	)
	agarre.objeto_agarrado.disconnect(al_agarrar)
	agarre.objeto_soltado.disconnect(al_soltar)


func _buscar_cajas_visibles(almacen: Node3D, cantidad: int) -> Array[RigidBody3D]:
	var cajas: Array[RigidBody3D] = []
	for hijo in almacen.get_node("Objetos").get_children():
		if (
			hijo is RigidBody3D
			and hijo.name.begins_with("CajaDe")
			and hijo.visible
			and hijo.collision_layer > 0
		):
			cajas.append(hijo)
			if cajas.size() >= cantidad:
				return cajas
	(
		assert_int(cajas.size())
		. override_failure_message("Faltan cajas visibles en el depósito")
		. is_greater_equal(cantidad)
	)
	return cajas


func _agregar_muros_de_encierro(centro: Vector3, medio_ancho: float, largo: float) -> void:
	_agregar_pared(centro + Vector3(-medio_ancho, 1.5, 0.0), Vector3(0.2, 3.0, largo))
	_agregar_pared(centro + Vector3(medio_ancho, 1.5, 0.0), Vector3(0.2, 3.0, largo))
	_agregar_pared(centro + Vector3(0.0, 1.5, -medio_ancho), Vector3(largo, 3.0, 0.2))
	_agregar_pared(centro + Vector3(0.0, 1.5, medio_ancho), Vector3(largo, 3.0, 0.2))


func _base_y_apoyo(
	objeto: RigidBody3D, jugador: CharacterBody3D, formas: Array[CollisionShape3D]
) -> Dictionary:
	var limites: AABB = jugador.call("_limites_de", objeto, formas)
	var base_centro := (
		objeto.global_position
		+ Vector3(limites.get_center().x, limites.position.y, limites.get_center().z)
	)
	var espacio := jugador.get_world_3d().direct_space_state
	var rayo := PhysicsRayQueryParameters3D.create(
		base_centro + Vector3.UP * 0.05,
		base_centro + Vector3.DOWN * 0.05,
		objeto.collision_mask,
		[objeto.get_rid(), jugador.get_rid()]
	)
	return {"base_y": base_centro.y, "apoyo": espacio.intersect_ray(rayo), "limites": limites}


func _verificar_objeto_libre_y_apoyado(
	objeto: RigidBody3D,
	jugador: CharacterBody3D,
	pos_origen: Vector3,
	etiqueta: String,
	verificar_movido: bool = true
) -> void:
	if verificar_movido:
		(
			assert_bool(objeto.global_position.is_equal_approx(pos_origen))
			. override_failure_message(
				"%s volvió al origen ocupado en %s" % [objeto.name, etiqueta]
			)
			. is_false()
		)
	assert_int(objeto.collision_layer).is_greater(0)
	assert_int(objeto.collision_mask).is_greater(0)
	var espacio := jugador.get_world_3d().direct_space_state
	var formas: Array[CollisionShape3D] = jugador.call("_formas_de", objeto)
	assert_array(formas).is_not_empty()
	for forma: CollisionShape3D in formas:
		var consulta := PhysicsShapeQueryParameters3D.new()
		consulta.shape = forma.shape
		consulta.transform = forma.global_transform
		consulta.collision_mask = objeto.collision_mask | ReglasDeLosObjetos.CAPA_DEL_CONTORNO
		consulta.exclude = [objeto.get_rid()]
		(
			assert_array(espacio.intersect_shape(consulta, 1))
			. override_failure_message("%s quedó solapado en %s" % [objeto.name, etiqueta])
			. is_empty()
		)
	var medicion := _base_y_apoyo(objeto, jugador, formas)
	var apoyo: Dictionary = medicion["apoyo"]
	(
		assert_bool(apoyo.is_empty())
		. override_failure_message("%s quedó sin apoyo en %s" % [objeto.name, etiqueta])
		. is_false()
	)
	(
		assert_bool(
			ReglasDeLosObjetos.admite_lo_soltado(
				apoyo["normal"].y, jugador.call("_datos_de", apoyo["collider"])
			)
		)
		. is_true()
	)
	var base_esperada: float = apoyo["position"].y + ReglasDeLosObjetos.ROCE
	(
		assert_float(medicion["base_y"])
		. override_failure_message("%s no apoyó en ROCE en %s" % [objeto.name, etiqueta])
		. is_equal_approx(base_esperada, 0.002)
	)
	await get_tree().physics_frame
	var limites: AABB = medicion["limites"]
	var puesto := _encontrar_puesto_de_mira_para(jugador, objeto, limites)
	(
		assert_bool(puesto["ok"])
		. override_failure_message(
			(
				"%s no quedó enfocable desde una posición válida del jugador en %s (pos=%s, layer=%d, mask=%d)"
				% [
					objeto.name,
					etiqueta,
					objeto.global_position,
					objeto.collision_layer,
					objeto.collision_mask,
				]
			)
		)
		. is_true()
	)


func _encontrar_puesto_de_mira_para(
	jugador: CharacterBody3D, objeto: RigidBody3D, limites: AABB
) -> Dictionary:
	var puestos := _puestos_de_mira_para(jugador, objeto, limites)
	return {"ok": false} if puestos.is_empty() else puestos[0]


func _puestos_de_mira_para(
	jugador: CharacterBody3D, objeto: RigidBody3D, limites: AABB
) -> Array[Dictionary]:
	var espacio := jugador.get_world_3d().direct_space_state
	var centro := objeto.global_position + limites.get_center()
	var mascara := objeto.collision_layer | objeto.collision_mask
	var mascara_mira: int = jugador.get_node("Giro/Camara/CampoDeInteraccion").collision_mask
	var puntos: Array[Vector3] = [
		centro,
		centro + Vector3(0.0, limites.size.y * 0.4, 0.0),
		centro + Vector3(limites.size.x * 0.4, 0.0, 0.0),
		centro + Vector3(-limites.size.x * 0.4, 0.0, 0.0),
		centro + Vector3(0.0, 0.0, limites.size.z * 0.4),
		centro + Vector3(0.0, 0.0, -limites.size.z * 0.4),
	]
	var puestos: Array[Dictionary] = []
	for distancia: float in [0.65, 0.90, 1.15, 1.45]:
		for lado in 8:
			var angulo := TAU * lado / 8.0
			var prueba := Vector3(
				centro.x + cos(angulo) * distancia,
				objeto.global_position.y,
				centro.z + sin(angulo) * distancia
			)
			var rayo_piso := PhysicsRayQueryParameters3D.create(
				prueba + Vector3.UP * 0.8,
				prueba + Vector3.DOWN * 1.5,
				mascara,
				[objeto.get_rid(), jugador.get_rid()]
			)
			var piso := espacio.intersect_ray(rayo_piso)
			if piso.is_empty() or not ReglasDeLosObjetos.se_puede_apoyar_en(piso["normal"].y):
				continue
			var pie: Vector3 = piso["position"]
			if not _capsula_libre_en(jugador, pie):
				continue
			for altura: float in [
				ReglasDelJugador.ALTURA_DE_LA_CAMARA, ReglasDelJugador.ALTURA_AGACHADO
			]:
				var ojo := pie + Vector3.UP * altura
				for punto: Vector3 in puntos:
					if (
						ReglasDelJugador.proximidad(ojo, punto)
						> ReglasDelJugador.ALCANCE_DE_LA_MIRA
					):
						continue
					var rayo_mira := PhysicsRayQueryParameters3D.create(
						ojo, punto, mascara_mira, [jugador.get_rid()]
					)
					var golpe := espacio.intersect_ray(rayo_mira)
					if not golpe.is_empty() and golpe["collider"] == objeto:
						puestos.append(
							{"ok": true, "pie": pie, "ojo": ojo, "punto": punto, "altura": altura}
						)
	return puestos


func _es_alcanzable_desde(
	jugador: CharacterBody3D, inicio: Vector3, destino: Vector3, rid_objeto: RID
) -> bool:
	var espacio := jugador.get_world_3d().direct_space_state
	var forma_cuerpo: CollisionShape3D = jugador.get_node("Cuerpo")
	var paso := 0.35
	var cola: Array[Dictionary] = [{"celda": Vector2i.ZERO, "pos": inicio}]
	var visitadas: Dictionary[Vector2i, bool] = {Vector2i.ZERO: true}
	var vecinos: Array[Vector2i] = [
		Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)
	]
	var indice := 0
	while indice < cola.size() and visitadas.size() <= 1200:
		var item: Dictionary = cola[indice]
		indice += 1
		var actual: Vector3 = item["pos"]
		if Vector2(actual.x - destino.x, actual.z - destino.z).length() <= 0.45:
			var tramo := PhysicsShapeQueryParameters3D.new()
			tramo.shape = forma_cuerpo.shape
			tramo.transform = Transform3D(
				Basis.IDENTITY, actual + forma_cuerpo.position + Vector3.UP * 0.04
			)
			tramo.motion = destino - actual
			tramo.collision_mask = jugador.collision_mask
			tramo.exclude = [jugador.get_rid(), rid_objeto]
			if espacio.cast_motion(tramo)[0] >= 0.999:
				return true
		var celda: Vector2i = item["celda"]
		for dir: Vector2i in vecinos:
			var vecina := celda + dir
			if visitadas.has(vecina):
				continue
			var prueba := Vector3(inicio.x + vecina.x * paso, actual.y, inicio.z + vecina.y * paso)
			var rayo_piso := PhysicsRayQueryParameters3D.create(
				prueba + Vector3.UP * 0.6,
				prueba + Vector3.DOWN * 1.2,
				jugador.collision_mask,
				[jugador.get_rid(), rid_objeto]
			)
			var piso := espacio.intersect_ray(rayo_piso)
			if piso.is_empty() or not ReglasDeLosObjetos.se_puede_apoyar_en(piso["normal"].y):
				continue
			var pos_vec: Vector3 = piso["position"]
			if absf(pos_vec.y - actual.y) > 0.45 or not _capsula_libre_en(jugador, pos_vec):
				continue
			var mov := PhysicsShapeQueryParameters3D.new()
			mov.shape = forma_cuerpo.shape
			mov.transform = Transform3D(
				Basis.IDENTITY, actual + forma_cuerpo.position + Vector3.UP * 0.04
			)
			mov.motion = pos_vec - actual
			mov.collision_mask = jugador.collision_mask
			mov.exclude = [jugador.get_rid(), rid_objeto]
			if espacio.cast_motion(mov)[0] < 0.999:
				continue
			visitadas[vecina] = true
			cola.append({"celda": vecina, "pos": pos_vec})
	return false


func test_cancelacion_con_origen_ocupado_reubica_con_apoyo_sin_solapar() -> void:
	var almacen := await _armar_almacen()
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	var agarre: Agarre = jugador.get("agarre")
	var forma_caja: CollisionShape3D = jugador.get_node("FormaDeLaCaja")
	jugador.set_physics_process(false)
	jugador.set_process(false)
	var encierro := Vector3(52.0, 0.0, 52.0)
	_agregar_pared(encierro + Vector3(0.0, -0.1, 0.0), Vector3(8.0, 0.2, 8.0))
	jugador.ubicar(Transform3D(Basis.IDENTITY, encierro))

	var cajas := _buscar_cajas_visibles(almacen, 2)
	var caja := cajas[0]
	var bloqueadora := cajas[1]
	var padre_caja := caja.get_parent()
	var capa_caja := caja.collision_layer
	var mascara_caja := caja.collision_mask
	var pose_origen_caja := caja.global_transform
	caja.global_position = pose_origen_caja.origin + Vector3(0.0, 0.0, 1.5)
	bloqueadora.global_transform = pose_origen_caja
	bloqueadora.call("quedarse_quieta")
	_agregar_muros_de_encierro(pose_origen_caja.origin, 0.65, 1.8)

	var bidon: RigidBody3D = almacen.get_node("Objetos/JabonAzul")
	var padre_bidon := bidon.get_parent()
	var capa_bidon := bidon.collision_layer
	var mascara_bidon := bidon.collision_mask
	var pos_origen_bidon := bidon.global_position
	_agregar_pared(pos_origen_bidon, Vector3(0.48, 0.72, 0.48))
	_agregar_muros_de_encierro(pos_origen_bidon, 0.65, 1.8)
	await get_tree().physics_frame
	var pos_jugador := jugador.global_position
	assert_bool(_capsula_libre_en(jugador, pos_jugador)).is_true()

	var eventos := [0, 0]
	var al_agarrar := func(_n: Node3D) -> void: eventos[0] += 1
	var al_soltar := func(_n: Node3D) -> void: eventos[1] += 1
	agarre.objeto_agarrado.connect(al_agarrar)
	agarre.objeto_soltado.connect(al_soltar)

	eventos[0] = 0
	eventos[1] = 0
	assert_bool(agarre.pedir_agarrar(caja.get("datos"), caja)).is_true()
	jugador.call("_cancelar_agarre_actual")
	assert_bool(forma_caja.disabled).is_true()
	assert_object(agarre.manos().sostenido()).is_null()
	assert_object(agarre.cuerpo_sostenido()).is_null()
	assert_int(eventos[0]).is_equal(1)
	assert_int(eventos[1]).is_equal(0)
	assert_object(caja.get_parent()).is_same(padre_caja)
	assert_bool(caja.top_level).is_false()
	assert_int(caja.collision_layer).is_equal(capa_caja)
	assert_int(caja.collision_mask).is_equal(mascara_caja)
	await _verificar_objeto_libre_y_apoyado(
		caja, jugador, pose_origen_caja.origin, "caja origen ocupado"
	)
	await _enfocar_desde_puesto_alcanzable(jugador, pos_jugador, caja, "caja origen ocupado")

	jugador.ubicar(Transform3D(Basis.IDENTITY, encierro))
	eventos[0] = 0
	eventos[1] = 0
	assert_bool(agarre.pedir_agarrar(bidon.get("datos"), bidon)).is_true()
	jugador.call("_cancelar_agarre_actual")
	assert_bool(forma_caja.disabled).is_true()
	assert_object(agarre.manos().sostenido()).is_null()
	assert_object(agarre.cuerpo_sostenido()).is_null()
	assert_int(eventos[0]).is_equal(1)
	assert_int(eventos[1]).is_equal(0)
	assert_object(bidon.get_parent()).is_same(padre_bidon)
	assert_bool(bidon.top_level).is_false()
	assert_int(bidon.collision_layer).is_equal(capa_bidon)
	assert_int(bidon.collision_mask).is_equal(mascara_bidon)
	await _verificar_objeto_libre_y_apoyado(
		bidon, jugador, pos_origen_bidon, "bidón origen ocupado"
	)
	await _enfocar_desde_puesto_alcanzable(jugador, pos_jugador, bidon, "bidón origen ocupado")

	agarre.objeto_agarrado.disconnect(al_agarrar)
	agarre.objeto_soltado.disconnect(al_soltar)


func test_cancelacion_por_interactuar_ajusta_base_al_apoyo_real() -> void:
	var almacen := await _armar_almacen()
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	var agarre: Agarre = jugador.get("agarre")
	var camara: Camera3D = jugador.get("_camara")
	var forma_caja: CollisionShape3D = jugador.get_node("FormaDeLaCaja")
	jugador.set_physics_process(false)
	jugador.set_process(false)
	var base_escena := Vector3(64.0, 0.0, 64.0)
	_agregar_pared(base_escena + Vector3(0.0, -0.1, 0.0), Vector3(10.0, 0.2, 10.0))
	_agregar_anillo_de_muros(base_escena, 0.41, 1.60, 0.83, 1.45)
	jugador.ubicar(Transform3D(Basis.IDENTITY, base_escena))
	camara.position.y = ReglasDelJugador.ALTURA_AGACHADO

	var caja := _buscar_caja_visible(almacen)
	var capa_caja := caja.collision_layer
	var mascara_caja := caja.collision_mask
	var padre_caja := caja.get_parent()
	var formas: Array[CollisionShape3D] = jugador.call("_formas_de", caja)
	var limites: AABB = jugador.call("_limites_de", caja, formas)
	var eventos := [0, 0]
	var al_agarrar := func(_n: Node3D) -> void: eventos[0] += 1
	var al_soltar := func(_n: Node3D) -> void: eventos[1] += 1
	agarre.objeto_agarrado.connect(al_agarrar)
	agarre.objeto_soltado.connect(al_soltar)

	var casos: Array[Dictionary] = [
		{"nombre": "caja a 4 cm del piso", "altura_base": 0.04},
		{"nombre": "caja con penetración de 2 mm", "altura_base": -0.002},
	]
	for caso: Dictionary in casos:
		var nombre: String = caso["nombre"]
		var altura_base: float = caso["altura_base"]
		var pos_caja := (
			base_escena
			+ Vector3(
				0.90 - limites.get_center().x,
				altura_base - limites.position.y,
				-limites.get_center().z
			)
		)
		caja.global_transform = Transform3D(Basis.IDENTITY, pos_caja)
		caja.call("quedarse_quieta")
		var centro_caja := caja.global_position + limites.get_center()
		var dif := centro_caja - camara.global_position
		var yaw := atan2(-dif.x, -dif.z)
		var pitch := atan2(dif.y, Vector2(dif.x, dif.z).length())
		_orientar_vista(jugador, yaw, pitch)
		await get_tree().physics_frame
		assert_bool(_capsula_libre_en(jugador, jugador.global_position)).is_true()
		jugador.call("_leer_la_mira")
		(
			assert_object(jugador.get("_enfocado"))
			. override_failure_message("La mira no enfocó la caja en %s" % nombre)
			. is_same(caja)
		)
		eventos[0] = 0
		eventos[1] = 0
		jugador.call("_interactuar")
		jugador.ocupar_el_frente(true)
		assert_bool(forma_caja.disabled).is_true()
		assert_object(agarre.manos().sostenido()).is_null()
		assert_object(agarre.cuerpo_sostenido()).is_null()
		assert_int(eventos[0]).is_equal(1)
		assert_int(eventos[1]).is_equal(0)
		assert_object(caja.get_parent()).is_same(padre_caja)
		assert_bool(caja.top_level).is_false()
		assert_int(caja.collision_layer).is_equal(capa_caja)
		assert_int(caja.collision_mask).is_equal(mascara_caja)
		await _verificar_objeto_libre_y_apoyado(caja, jugador, pos_caja, nombre, false)

	agarre.objeto_agarrado.disconnect(al_agarrar)
	agarre.objeto_soltado.disconnect(al_soltar)


func _agregar_piso_con_admite(
	posicion: Vector3, tamano: Vector3, admite_encima: bool
) -> StaticBody3D:
	var piso := _agregar_pared(posicion, tamano)
	var script := GDScript.new()
	script.source_code = "extends StaticBody3D\nvar datos: ObjetoDelAlmacen\n"
	script.reload()
	piso.set_script(script)
	var datos := ObjetoDelAlmacen.new()
	datos.admite_encima = admite_encima
	piso.set("datos", datos)
	return piso


func _enfocar_desde_puesto_alcanzable(
	jugador: CharacterBody3D, inicio: Vector3, objeto: RigidBody3D, etiqueta: String
) -> void:
	var formas: Array[CollisionShape3D] = jugador.call("_formas_de", objeto)
	var limites: AABB = jugador.call("_limites_de", objeto, formas)
	var puestos := _puestos_de_mira_para(jugador, objeto, limites)
	(
		assert_array(puestos)
		. override_failure_message("No hay puesto de mira válido para %s" % etiqueta)
		. is_not_empty()
	)
	var camara: Camera3D = jugador.get("_camara")
	var alcanzado := false
	var ultimo_pie := Vector3.ZERO
	for puesto: Dictionary in puestos:
		var pie: Vector3 = puesto["pie"]
		if not _es_alcanzable_desde(jugador, inicio, pie, objeto.get_rid()):
			continue
		alcanzado = true
		ultimo_pie = pie
		var altura: float = puesto["altura"]
		var punto: Vector3 = puesto["punto"]
		jugador.ubicar(Transform3D(Basis.IDENTITY, pie))
		camara.position.y = altura
		var dif := punto - camara.global_position
		var yaw := atan2(-dif.x, -dif.z)
		var pitch := atan2(dif.y, Vector2(dif.x, dif.z).length())
		_orientar_vista(jugador, yaw, pitch)
		await get_tree().physics_frame
		jugador.get("_control").observar(Foco.SIN_OBJETIVO, 0.0, false)
		jugador.call("_leer_la_mira")
		if jugador.enfocado() == objeto:
			return
	(
		assert_bool(alcanzado)
		. override_failure_message("Ningún puesto de mira es alcanzable en %s" % etiqueta)
		. is_true()
	)
	(
		assert_object(jugador.enfocado())
		. override_failure_message(
			(
				"La mira no enfocó %s (enfocó %s) desde %s en %s"
				% [objeto.name, str(jugador.enfocado()), ultimo_pie, etiqueta]
			)
		)
		. is_same(objeto)
	)


func test_cancelacion_encuentra_apoyo_entre_radios_a_4m_y_recupera_colisiones() -> void:
	var almacen := await _armar_almacen()
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	var agarre: Agarre = jugador.get("agarre")
	var forma_caja: CollisionShape3D = jugador.get_node("FormaDeLaCaja")
	jugador.set_physics_process(false)
	jugador.set_process(false)

	var centro := Vector3(84.0, 0.0, 84.0)
	_agregar_piso_con_admite(centro + Vector3(0.0, -0.1, 0.0), Vector3(14.0, 0.2, 14.0), false)
	# Único apoyo de 1 m x 1 m a 4 m y 11.25° (entre dos rayos de 16 direcciones: desvío 0.78 m).
	var angulo := deg_to_rad(11.25)
	var apoyo_objetivo := centro + Vector3(sin(angulo), 0.0, -cos(angulo)) * 4.0
	var plataforma := _agregar_pared(
		apoyo_objetivo + Vector3(0.0, -0.09, 0.0), Vector3(1.0, 0.2, 1.0)
	)
	jugador.ubicar(Transform3D(Basis.IDENTITY, centro))

	var caja := _buscar_caja_visible(almacen)
	var capa_caja := caja.collision_layer
	var mascara_caja := caja.collision_mask
	var padre_caja := caja.get_parent()
	var pose_origen := caja.global_transform
	_agregar_pared(pose_origen.origin, Vector3(0.9, 1.2, 0.9))
	_agregar_muros_de_encierro(pose_origen.origin, 0.65, 1.8)
	await get_tree().physics_frame
	var pos_jugador := jugador.global_position
	assert_bool(_capsula_libre_en(jugador, pos_jugador)).is_true()

	assert_bool(agarre.pedir_agarrar(caja.get("datos"), caja)).is_true()
	jugador.call("_cancelar_agarre_actual")
	assert_bool(forma_caja.disabled).is_true()
	assert_object(agarre.manos().sostenido()).is_null()
	assert_object(caja.get_parent()).is_same(padre_caja)
	assert_bool(caja.top_level).is_false()
	assert_int(caja.collision_layer).is_equal(capa_caja)
	assert_int(caja.collision_mask).is_equal(mascara_caja)
	var dist_objetivo := (
		Vector2(
			caja.global_position.x - apoyo_objetivo.x, caja.global_position.z - apoyo_objetivo.z
		)
		. length()
	)
	(
		assert_float(dist_objetivo)
		. override_failure_message(
			(
				"La caja no cayó en el apoyo de 4 m a 11.25°: pos=%s objetivo=%s"
				% [caja.global_position, apoyo_objetivo]
			)
		)
		. is_less(0.75)
	)
	await _verificar_objeto_libre_y_apoyado(
		caja, jugador, pose_origen.origin, "apoyo único a 4 m y 11.25°"
	)
	await _enfocar_desde_puesto_alcanzable(jugador, pos_jugador, caja, "apoyo único a 4 m y 11.25°")

	# Si también se quita ese último apoyo y se llama pedir_agarrar directo, no vuelve al origen
	# ocupado: cae en un respaldo libre sobre el piso alcanzable, sin solaparse y enfocable.
	plataforma.queue_free()
	await get_tree().physics_frame
	jugador.ubicar(Transform3D(Basis.IDENTITY, centro))
	pos_jugador = jugador.global_position
	assert_bool(agarre.pedir_agarrar(caja.get("datos"), caja)).is_true()
	jugador.call("_cancelar_agarre_actual")
	assert_bool(forma_caja.disabled).is_true()
	assert_object(agarre.manos().sostenido()).is_null()
	assert_object(caja.get_parent()).is_same(padre_caja)
	assert_bool(caja.top_level).is_false()
	assert_int(caja.collision_layer).is_equal(capa_caja)
	assert_int(caja.collision_mask).is_equal(mascara_caja)
	assert_bool(caja.visible).is_true()
	assert_bool(caja.global_position.is_equal_approx(pose_origen.origin)).is_false()
	var espacio := jugador.get_world_3d().direct_space_state
	var formas: Array[CollisionShape3D] = jugador.call("_formas_de", caja)
	assert_array(formas).is_not_empty()
	for forma: CollisionShape3D in formas:
		var consulta := PhysicsShapeQueryParameters3D.new()
		consulta.shape = forma.shape
		consulta.transform = forma.global_transform
		consulta.collision_mask = caja.collision_mask | ReglasDeLosObjetos.CAPA_DEL_CONTORNO
		consulta.exclude = [caja.get_rid()]
		assert_array(espacio.intersect_shape(consulta, 1)).is_empty()
	var medicion := _base_y_apoyo(caja, jugador, formas)
	var apoyo: Dictionary = medicion["apoyo"]
	assert_bool(apoyo.is_empty()).is_false()
	assert_bool(ReglasDeLosObjetos.se_puede_apoyar_en(apoyo["normal"].y)).is_true()
	assert_float(medicion["base_y"]).is_equal_approx(
		apoyo["position"].y + ReglasDeLosObjetos.ROCE, 0.002
	)
	await get_tree().physics_frame
	await _enfocar_desde_puesto_alcanzable(
		jugador, pos_jugador, caja, "respaldo tras quitar plataforma"
	)


func test_cancelacion_descarta_apoyo_en_recinto_cerrado_y_elige_accesible() -> void:
	var almacen := await _armar_almacen()
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	var agarre: Agarre = jugador.get("agarre")
	var forma_caja: CollisionShape3D = jugador.get_node("FormaDeLaCaja")
	jugador.set_physics_process(false)
	jugador.set_process(false)

	var centro := Vector3(104.0, 0.0, 104.0)
	_agregar_piso_con_admite(centro + Vector3(0.0, -0.1, 0.0), Vector3(14.0, 0.2, 14.0), false)
	# Primer apoyo más cerca, encerrado por 4 muros altos de 3 m (interior 2.0 m x 2.0 m).
	var recinto := centro + Vector3(0.0, 0.0, -3.5)
	_agregar_pared(recinto + Vector3(0.0, -0.09, 0.0), Vector3(2.0, 0.2, 2.0))
	_agregar_muros_de_encierro(recinto, 1.1, 2.4)
	# Segundo apoyo lateral, abierto y alcanzable.
	var apoyo_abierto := centro + Vector3(3.2, 0.0, 0.0)
	_agregar_pared(apoyo_abierto + Vector3(0.0, -0.09, 0.0), Vector3(1.0, 0.2, 1.0))

	jugador.ubicar(Transform3D(Basis.IDENTITY, centro))

	var caja := _buscar_caja_visible(almacen)
	var capa_caja := caja.collision_layer
	var mascara_caja := caja.collision_mask
	var padre_caja := caja.get_parent()
	var pose_origen := caja.global_transform
	_agregar_pared(pose_origen.origin, Vector3(0.9, 1.2, 0.9))
	_agregar_muros_de_encierro(pose_origen.origin, 0.65, 1.8)
	await get_tree().physics_frame
	var pos_jugador := jugador.global_position
	assert_bool(_capsula_libre_en(jugador, pos_jugador)).is_true()

	assert_bool(agarre.pedir_agarrar(caja.get("datos"), caja)).is_true()
	jugador.call("_cancelar_agarre_actual")
	assert_bool(forma_caja.disabled).is_true()
	assert_object(agarre.manos().sostenido()).is_null()
	assert_object(caja.get_parent()).is_same(padre_caja)
	assert_bool(caja.top_level).is_false()
	assert_int(caja.collision_layer).is_equal(capa_caja)
	assert_int(caja.collision_mask).is_equal(mascara_caja)

	var dentro_del_recinto := (
		absf(caja.global_position.x - recinto.x) < 1.1
		and absf(caja.global_position.z - recinto.z) < 1.1
	)
	(
		assert_bool(dentro_del_recinto)
		. override_failure_message(
			"La caja terminó dentro del recinto cerrado: %s" % caja.global_position
		)
		. is_false()
	)
	var dist_abierto := (
		Vector2(caja.global_position.x - apoyo_abierto.x, caja.global_position.z - apoyo_abierto.z)
		. length()
	)
	(
		assert_float(dist_abierto)
		. override_failure_message(
			(
				"La caja no eligió el apoyo accesible: pos=%s abierto=%s"
				% [caja.global_position, apoyo_abierto]
			)
		)
		. is_less(0.75)
	)
	await _verificar_objeto_libre_y_apoyado(
		caja, jugador, pose_origen.origin, "apoyo accesible fuera de recinto"
	)
	await _enfocar_desde_puesto_alcanzable(
		jugador, pos_jugador, caja, "apoyo accesible fuera de recinto"
	)


func test_cancelacion_descarta_origen_libre_en_recinto_3x3_y_elige_apoyo_abierto() -> void:
	var almacen := await _armar_almacen()
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	var agarre: Agarre = jugador.get("agarre")
	var forma_caja: CollisionShape3D = jugador.get_node("FormaDeLaCaja")
	jugador.set_physics_process(false)
	jugador.set_process(false)

	var centro := Vector3(124.0, 0.0, 124.0)
	_agregar_piso_con_admite(centro + Vector3(0.0, -0.1, 0.0), Vector3(16.0, 0.2, 16.0), false)
	# Origen libre en el centro de un recinto de 3 x 3 m rodeado por 4 muros altos.
	var recinto := centro + Vector3(0.0, 0.0, -4.0)
	_agregar_pared(recinto + Vector3(0.0, -0.09, 0.0), Vector3(3.0, 0.2, 3.0))
	_agregar_muros_de_encierro(recinto, 1.6, 3.4)
	# Otro apoyo abierto y alcanzable por el jugador fuera del recinto.
	var apoyo_abierto := centro + Vector3(3.2, 0.0, 0.0)
	_agregar_pared(apoyo_abierto + Vector3(0.0, -0.09, 0.0), Vector3(1.0, 0.2, 1.0))

	jugador.ubicar(Transform3D(Basis.IDENTITY, centro))
	var caja := _buscar_caja_visible(almacen)
	var capa_caja := caja.collision_layer
	var mascara_caja := caja.collision_mask
	var padre_caja := caja.get_parent()
	var formas: Array[CollisionShape3D] = jugador.call("_formas_de", caja)
	var limites: AABB = jugador.call("_limites_de", caja, formas)
	var pose_origen := Transform3D(
		Basis.IDENTITY,
		recinto + Vector3(0.0, 0.01 + ReglasDeLosObjetos.ROCE - limites.position.y, 0.0)
	)
	caja.call("declarar_origen", pose_origen)
	caja.global_transform = pose_origen
	caja.call("quedarse_quieta")
	await get_tree().physics_frame
	var pos_jugador := jugador.global_position
	assert_bool(_capsula_libre_en(jugador, pos_jugador)).is_true()

	assert_bool(agarre.pedir_agarrar(caja.get("datos"), caja)).is_true()
	jugador.call("_cancelar_agarre_actual")
	assert_bool(forma_caja.disabled).is_true()
	assert_object(agarre.manos().sostenido()).is_null()
	assert_object(caja.get_parent()).is_same(padre_caja)
	assert_bool(caja.top_level).is_false()
	assert_int(caja.collision_layer).is_equal(capa_caja)
	assert_int(caja.collision_mask).is_equal(mascara_caja)

	var dentro_del_recinto := (
		absf(caja.global_position.x - recinto.x) < 1.6
		and absf(caja.global_position.z - recinto.z) < 1.6
	)
	(
		assert_bool(dentro_del_recinto)
		. override_failure_message(
			"La caja aceptó el origen libre dentro del recinto 3x3: %s" % caja.global_position
		)
		. is_false()
	)
	var dist_abierto := (
		Vector2(caja.global_position.x - apoyo_abierto.x, caja.global_position.z - apoyo_abierto.z)
		. length()
	)
	assert_float(dist_abierto).is_less(0.75)
	await _verificar_objeto_libre_y_apoyado(
		caja, jugador, pose_origen.origin, "apoyo abierto fuera de recinto 3x3"
	)
	await _enfocar_desde_puesto_alcanzable(
		jugador, pos_jugador, caja, "apoyo abierto fuera de recinto 3x3"
	)


func test_cancelacion_descarta_ruta_por_abertura_de_0_50m_y_elige_lado_accesible() -> void:
	var almacen := await _armar_almacen()
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	var agarre: Agarre = jugador.get("agarre")
	var forma_caja: CollisionShape3D = jugador.get_node("FormaDeLaCaja")
	jugador.set_physics_process(false)
	jugador.set_process(false)

	var centro := Vector3(164.0, 0.0, 164.0)
	_agregar_piso_con_admite(centro + Vector3(0.0, -0.1, 0.0), Vector3(16.0, 0.2, 16.0), false)
	# Losa RigidBody3D de 1.50 x 1.50 m: cubre todo el primer anillo (0.65 m) para que
	# _primer_inicio_bfs_libre llegue a probar +X a 1.00 m detrás de la abertura de 0.50 m.
	var losa := RigidBody3D.new()
	var script_losa := GDScript.new()
	script_losa.source_code = "extends RigidBody3D\nvar datos: ObjetoDelAlmacen\n"
	script_losa.reload()
	losa.set_script(script_losa)
	var datos_losa := ObjetoDelAlmacen.new()
	datos_losa.admite_encima = false
	losa.set("datos", datos_losa)
	losa.freeze = true
	losa.collision_layer = 1
	losa.collision_mask = 1
	var forma_losa := CollisionShape3D.new()
	var caja_losa := BoxShape3D.new()
	caja_losa.size = Vector3(1.5, 0.04, 1.5)
	forma_losa.shape = caja_losa
	losa.add_child(forma_losa)
	add_child(auto_free(losa))
	losa.global_position = centro
	# Tabique de 0.08 m en +0.52 (x in [0.48, 0.56]) con abertura de 0.50 m sobre +X: deja pasar
	# los dos rayos centrales, despeja al jugador (0.40) y al destino (1.00 - 0.40 = 0.60), y
	# bloquea el barrido de la cápsula de 0.80 m.
	var pared_x := centro.x + 0.52
	_agregar_pared(Vector3(pared_x, 1.5, centro.z - 4.25), Vector3(0.08, 3.0, 8.0))
	_agregar_pared(Vector3(pared_x, 1.5, centro.z + 4.25), Vector3(0.08, 3.0, 8.0))
	# Apoyo bloqueado tras la abertura de 0.50 m y apoyo accesible fuera de la losa en -X.
	var apoyo_bloqueado := centro + Vector3(2.0, 0.0, 0.0)
	_agregar_pared(apoyo_bloqueado + Vector3(0.0, -0.09, 0.0), Vector3(1.0, 0.2, 1.0))
	var apoyo_accesible := centro + Vector3(-2.4, 0.0, 0.0)
	_agregar_pared(apoyo_accesible + Vector3(0.0, -0.09, 0.0), Vector3(1.0, 0.2, 1.0))

	var pos_jugador := centro + Vector3(0.0, 0.02, 0.0)
	jugador.ubicar(Transform3D(Basis.IDENTITY, pos_jugador))
	var caja := _buscar_caja_visible(almacen)
	var capa_caja := caja.collision_layer
	var mascara_caja := caja.collision_mask
	var padre_caja := caja.get_parent()
	var formas: Array[CollisionShape3D] = jugador.call("_formas_de", caja)
	var limites: AABB = jugador.call("_limites_de", caja, formas)
	var pose_origen := Transform3D(
		Basis.IDENTITY,
		apoyo_bloqueado + Vector3(0.0, 0.01 + ReglasDeLosObjetos.ROCE - limites.position.y, 0.0)
	)
	caja.call("declarar_origen", pose_origen)
	caja.global_transform = pose_origen
	caja.call("quedarse_quieta")
	await get_tree().physics_frame

	var espacio := jugador.get_world_3d().direct_space_state
	var excluidos: Array[RID] = [caja.get_rid(), jugador.get_rid()]
	assert_bool(_capsula_libre_en(jugador, pos_jugador)).is_true()
	# Todo el primer anillo (0.65 m) cae sobre la losa RigidBody3D.
	for lado in 8:
		var angulo := TAU * lado / 8.0
		var prueba_anillo := Vector3(
			pos_jugador.x + cos(angulo) * 0.65, pos_jugador.y, pos_jugador.z + sin(angulo) * 0.65
		)
		var piso_anillo: Dictionary = jugador.call(
			"_piso_caminable_en", espacio, prueba_anillo, 0.6, 1.2, caja.collision_mask, excluidos
		)
		assert_bool(piso_anillo.is_empty()).is_false()
		assert_object(piso_anillo["collider"]).is_same(losa)

	# Confirma que +X a 1.00 m cumple todo lo que habría engañado a los rayos centrales
	# (piso estático, cápsula libre y ambos rayos libres), pero falla el barrido de cápsula.
	var punto_tras_abertura := centro + Vector3(1.0, 0.0, 0.0)
	var piso_tras: Dictionary = jugador.call(
		"_piso_caminable_en", espacio, punto_tras_abertura, 0.6, 1.2, caja.collision_mask, excluidos
	)
	assert_bool(piso_tras.is_empty()).is_false()
	assert_bool(piso_tras["collider"] is RigidBody3D).is_false()
	var pie_tras: Vector3 = piso_tras["position"]
	assert_float(absf(pie_tras.y - pos_jugador.y)).is_less_equal(0.45)
	var excluidos_caja: Array[RID] = [caja.get_rid()]
	assert_bool(jugador.call("_capsula_libre_para_cancelar", pie_tras, excluidos_caja)).is_true()
	for altura: float in [0.25, 1.0]:
		var rayo := PhysicsRayQueryParameters3D.create(
			pos_jugador + Vector3.UP * altura,
			pie_tras + Vector3.UP * altura,
			jugador.collision_mask,
			[jugador.get_rid(), caja.get_rid(), losa.get_rid()]
		)
		assert_bool(espacio.intersect_ray(rayo).is_empty()).is_true()
	(
		assert_bool(
			jugador.call("_paso_capsula_libre", espacio, pos_jugador, pie_tras, excluidos_caja)
		)
		. is_false()
	)

	assert_bool(agarre.pedir_agarrar(caja.get("datos"), caja)).is_true()
	jugador.call("_cancelar_agarre_actual")
	assert_bool(forma_caja.disabled).is_true()
	assert_object(agarre.manos().sostenido()).is_null()
	assert_object(caja.get_parent()).is_same(padre_caja)
	assert_bool(caja.top_level).is_false()
	assert_int(caja.collision_layer).is_equal(capa_caja)
	assert_int(caja.collision_mask).is_equal(mascara_caja)
	assert_float(caja.global_position.x).is_less(pared_x)
	var dist_accesible := (
		Vector2(
			caja.global_position.x - apoyo_accesible.x, caja.global_position.z - apoyo_accesible.z
		)
		. length()
	)
	assert_float(dist_accesible).is_less(0.75)
	await _verificar_objeto_libre_y_apoyado(
		caja, jugador, pose_origen.origin, "apoyo accesible sin cruzar abertura 0.50 m"
	)
	await _enfocar_desde_puesto_alcanzable(
		jugador, pos_jugador, caja, "apoyo accesible sin cruzar abertura 0.50 m"
	)


func test_interactuar_impide_agarre_sin_devolucion_valida_y_conserva_objeto() -> void:
	var almacen := await _armar_almacen()
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	var agarre: Agarre = jugador.get("agarre")
	var camara: Camera3D = jugador.get("_camara")
	var forma_caja: CollisionShape3D = jugador.get_node("FormaDeLaCaja")
	jugador.set_physics_process(false)
	jugador.set_process(false)

	var base_escena := Vector3(144.0, 0.0, 144.0)
	_agregar_piso_con_admite(base_escena + Vector3(0.0, -0.1, 0.0), Vector3(12.0, 0.2, 12.0), false)
	_agregar_pared(base_escena + Vector3(-0.35, 1.5, 0.0), Vector3(0.2, 3.0, 1.8))
	_agregar_pared(base_escena + Vector3(0.35, 1.5, 0.0), Vector3(0.2, 3.0, 1.8))
	jugador.ubicar(Transform3D(Basis.IDENTITY, base_escena))

	var caja := _buscar_caja_visible(almacen)
	var capa_caja := caja.collision_layer
	var mascara_caja := caja.collision_mask
	var padre_caja := caja.get_parent()
	var formas: Array[CollisionShape3D] = jugador.call("_formas_de", caja)
	var limites: AABB = jugador.call("_limites_de", caja, formas)
	var pose_origen_bloqueada := Transform3D(Basis.IDENTITY, base_escena + Vector3(6.0, 0.0, 6.0))
	_agregar_pared(pose_origen_bloqueada.origin, Vector3(0.9, 1.2, 0.9))
	_agregar_muros_de_encierro(pose_origen_bloqueada.origin, 0.65, 1.8)
	caja.call("declarar_origen", pose_origen_bloqueada)

	var pos_caja := (
		base_escena
		+ Vector3(-limites.get_center().x, ReglasDeLosObjetos.ROCE - limites.position.y, -1.5)
	)
	caja.global_transform = Transform3D(Basis.IDENTITY, pos_caja)
	caja.call("quedarse_quieta")
	var centro_caja := caja.global_position + limites.get_center()
	var dif := centro_caja - camara.global_position
	var pitch := atan2(dif.y, Vector2(dif.x, dif.z).length())
	_orientar_vista(jugador, 0.0, pitch)
	await get_tree().physics_frame

	var eventos := [0]
	var al_agarrar := func(_n: Node3D) -> void: eventos[0] += 1
	agarre.objeto_agarrado.connect(al_agarrar)
	jugador.call("_leer_la_mira")
	assert_object(jugador.enfocado()).is_same(caja)
	jugador.call("_interactuar")
	agarre.objeto_agarrado.disconnect(al_agarrar)

	assert_int(eventos[0]).is_equal(0)
	assert_object(agarre.manos().sostenido()).is_null()
	assert_bool(forma_caja.disabled).is_true()
	assert_object(caja.get_parent()).is_same(padre_caja)
	assert_bool(caja.top_level).is_false()
	assert_int(caja.collision_layer).is_equal(capa_caja)
	assert_int(caja.collision_mask).is_equal(mascara_caja)
	assert_bool(caja.visible).is_true()
	assert_bool(caja.global_position.is_equal_approx(pos_caja)).is_true()
	var espacio := jugador.get_world_3d().direct_space_state
	for forma: CollisionShape3D in formas:
		var consulta := PhysicsShapeQueryParameters3D.new()
		consulta.shape = forma.shape
		consulta.transform = forma.global_transform
		consulta.collision_mask = caja.collision_mask | ReglasDeLosObjetos.CAPA_DEL_CONTORNO
		consulta.exclude = [caja.get_rid()]
		assert_array(espacio.intersect_shape(consulta, 1)).is_empty()
	jugador.call("_leer_la_mira")
	assert_object(jugador.enfocado()).is_same(caja)


func test_bidon_en_pasillo_estrecho_valida_caja_y_util_en_misma_vista() -> void:
	var almacen := await _armar_almacen()
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	var camara: Camera3D = jugador.get("_camara")
	var giro: Node3D = jugador.get("_giro")
	var agarre: Agarre = jugador.get("agarre")
	jugador.set_physics_process(false)
	jugador.set_process(false)
	var origen := Vector3(55.0, 0.0, 55.0)
	_agregar_pared(origen + Vector3(0.0, -0.1, 0.0), Vector3(8.0, 0.2, 8.0))
	_agregar_pared(origen + Vector3(-0.51, 1.5, 0.0), Vector3(0.2, 3.0, 3.0))
	_agregar_pared(origen + Vector3(0.51, 1.5, 0.0), Vector3(0.2, 3.0, 3.0))
	jugador.ubicar(Transform3D(Basis.IDENTITY, origen))
	_orientar_vista(jugador, 0.0, 0.0)
	await get_tree().physics_frame

	var bidon: RigidBody3D = almacen.get_node("Objetos/JabonAzul")
	# Orden real del juego (_acomodar_la_caja antes de _acomodar_las_manos) sin borrar la pose.
	assert_bool(agarre.pedir_agarrar(bidon.get("datos"), bidon)).is_true()
	_orientar_vista(jugador, deg_to_rad(45.0), 0.0)
	_avanzar_fisica_del_juego(jugador, 1)
	assert_object(agarre.manos().sostenido()).is_not_null()
	_verificar_caja_libre(jugador, "bidón orden real tras giro a 45°")
	assert_float(absf(giro.rotation.y)).is_less(deg_to_rad(44.0))
	assert_bool(bidon.call("cabe_delante_de_la_camara", camara)).is_true()
	assert_bool(jugador.call("_cabe_el_util", bidon)).is_true()
	assert_float(bidon.global_basis.y.dot(Vector3.UP)).is_greater(0.999)

	# Orden real al agarrar directamente a 45° dentro del pasillo estrecho, sin borrar la pose.
	_limpiar_manos(jugador)
	jugador.ubicar(Transform3D(Basis.IDENTITY, origen))
	_orientar_vista(jugador, deg_to_rad(45.0), 0.0)
	await get_tree().physics_frame
	assert_bool(agarre.pedir_agarrar(bidon.get("datos"), bidon)).is_true()
	assert_object(agarre.manos().sostenido()).is_not_null()
	_verificar_caja_libre(jugador, "bidón orden real agarrado directo a 45° en pasillo")
	assert_bool(bidon.call("cabe_delante_de_la_camara", camara)).is_true()
	assert_bool(jugador.call("_cabe_el_util", bidon)).is_true()
	_avanzar_fisica_del_juego(jugador, 1)
	_verificar_caja_libre(jugador, "bidón orden real tras paso a 45° en pasillo")
	assert_bool(bidon.call("cabe_delante_de_la_camara", camara)).is_true()
	assert_bool(jugador.call("_cabe_el_util", bidon)).is_true()
	assert_float(bidon.global_basis.y.dot(Vector3.UP)).is_greater(0.999)

	# Caso adicional con orden inverso: el útil se acomoda primero y luego la caja limita el yaw.
	_limpiar_manos(jugador)
	jugador.ubicar(Transform3D(Basis.IDENTITY, origen))
	_orientar_vista(jugador, 0.0, 0.0)
	await get_tree().physics_frame
	assert_bool(agarre.pedir_agarrar(bidon.get("datos"), bidon)).is_true()
	bidon.set("_tiene_pose_en_mano", false)
	_orientar_vista(jugador, deg_to_rad(45.0), 0.0)
	_avanzar_manos(jugador, 1)
	assert_object(agarre.manos().sostenido()).is_not_null()
	_verificar_caja_libre(jugador, "bidón en pasillo tras giro a 45°")
	assert_float(absf(giro.rotation.y)).is_less(deg_to_rad(44.0))
	assert_bool(bidon.call("cabe_delante_de_la_camara", camara)).is_true()
	assert_bool(jugador.call("_cabe_el_util", bidon)).is_true()
	assert_float(bidon.global_basis.y.dot(Vector3.UP)).is_greater(0.999)

	# También en orden inverso al agarrar directamente a 45° dentro del pasillo estrecho.
	_limpiar_manos(jugador)
	jugador.ubicar(Transform3D(Basis.IDENTITY, origen))
	_orientar_vista(jugador, deg_to_rad(45.0), 0.0)
	await get_tree().physics_frame
	assert_bool(agarre.pedir_agarrar(bidon.get("datos"), bidon)).is_true()
	assert_object(agarre.manos().sostenido()).is_not_null()
	_verificar_caja_libre(jugador, "bidón agarrado directo a 45° en pasillo")
	assert_bool(bidon.call("cabe_delante_de_la_camara", camara)).is_true()
	assert_bool(jugador.call("_cabe_el_util", bidon)).is_true()
	_avanzar_manos(jugador, 1)
	_verificar_caja_libre(jugador, "bidón tras avanzar manos a 45° en pasillo")
	assert_bool(bidon.call("cabe_delante_de_la_camara", camara)).is_true()
	assert_bool(jugador.call("_cabe_el_util", bidon)).is_true()
	assert_float(bidon.global_basis.y.dot(Vector3.UP)).is_greater(0.999)
	_limpiar_manos(jugador)


func test_bidon_frente_a_tabique_fino_conserva_pose_valida() -> void:
	var almacen := await _armar_almacen()
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	var camara: Camera3D = jugador.get("_camara")
	var agarre: Agarre = jugador.get("agarre")
	var forma_caja: CollisionShape3D = jugador.get_node("FormaDeLaCaja")
	jugador.set_physics_process(false)
	jugador.set_process(false)
	var origen := Vector3(40.0, 0.0, 40.0)
	_agregar_pared(origen + Vector3(0.0, -0.1, 0.0), Vector3(12.0, 0.2, 12.0))
	# Tabique fino de 0.10 m con cara cercana a 0.40 m del jugador en origen.
	_agregar_pared(origen + Vector3(0.0, 1.2, -0.45), Vector3(4.0, 2.4, 0.10))
	jugador.ubicar(Transform3D(Basis.IDENTITY, origen))
	await get_tree().physics_frame
	var bidon: RigidBody3D = almacen.get_node("Objetos/JabonAzul")
	var padre_bidon := bidon.get_parent()
	var pos_bidon := bidon.global_position
	assert_bool(agarre.pedir_agarrar(bidon.get("datos"), bidon)).is_true()
	await get_tree().physics_frame

	# Primer agarre mirando directo al tabique fino: resuelve una vista o posición segura
	# (o cancela) antes de girar; nunca acepta un paso con near, rayo o forma bloqueados.
	_avanzar_manos(jugador, 1)
	if agarre.manos().sostenido() != null:
		assert_bool(bidon.call("cabe_delante_de_la_camara", camara)).is_true()
		assert_bool(jugador.call("_cabe_el_util", bidon)).is_true()
	else:
		assert_bool(agarre.pedir_agarrar(bidon.get("datos"), bidon)).is_true()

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

	# Primero se agarra en abierto; luego se cierra un anillo de 16 muros a 0.41 m (0.90..2.40 m)
	# que bloquea incluso la pose previa en mano dejando la cápsula libre, para que la cancelación
	# ocurra dentro de _avanzar_manos y no durante ocupar_el_frente al agarrar.
	var encierro := Vector3(60.0, 0.0, 60.0)
	_agregar_pared(encierro + Vector3(0.0, -0.1, 0.0), Vector3(8.0, 0.2, 8.0))
	var formas_bidon: Array[CollisionShape3D] = jugador.call("_formas_de", bidon)
	var limites_bidon: AABB = jugador.call("_limites_de", bidon, formas_bidon)
	var pose_bidon_local := Transform3D(
		Basis.IDENTITY,
		(
			encierro
			+ Vector3(
				0.65 - limites_bidon.get_center().x,
				ReglasDeLosObjetos.ROCE - limites_bidon.position.y,
				-limites_bidon.get_center().z
			)
		)
	)
	bidon.set("_origen_en_el_mundo", pose_bidon_local)
	bidon.global_transform = pose_bidon_local
	pos_bidon = pose_bidon_local.origin
	jugador.ubicar(Transform3D(Basis.IDENTITY, encierro))
	await get_tree().physics_frame
	var eventos := [0, 0]
	var al_agarrar := func(_n: Node3D) -> void: eventos[0] += 1
	var al_soltar := func(_n: Node3D) -> void: eventos[1] += 1
	agarre.objeto_agarrado.connect(al_agarrar)
	agarre.objeto_soltado.connect(al_soltar)
	assert_bool(agarre.pedir_agarrar(bidon.get("datos"), bidon)).is_true()
	_agregar_anillo_de_muros(encierro, 0.41, 1.60, 0.90, 2.40)
	await get_tree().physics_frame
	assert_bool(_capsula_libre_en(jugador, jugador.global_position)).is_true()
	assert_object(jugador.agarre.cuerpo_sostenido()).is_same(bidon)
	assert_bool(jugador.call("_util_cabe_todo", bidon)).is_false()
	_avanzar_manos(jugador, 1)
	_verificar_cancelacion_segura(
		bidon,
		padre_bidon,
		pos_bidon,
		agarre,
		forma_caja,
		eventos[0],
		eventos[1],
		"bidón cancelado sin reagarre"
	)
	await _verificar_objeto_libre_y_apoyado(
		bidon, jugador, pos_bidon, "bidón cancelado sin reagarre", false
	)
	await _enfocar_desde_puesto_alcanzable(jugador, encierro, bidon, "bidón cancelado sin reagarre")
	agarre.objeto_agarrado.disconnect(al_agarrar)
	agarre.objeto_soltado.disconnect(al_soltar)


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

	# La mopa (es_largo = true) retrae contra una pared y completa la mojada sin atravesarla.
	var zona_mopa := Vector3(70.0, 0.0, 70.0)
	_agregar_pared(zona_mopa + Vector3(0.0, -0.1, 0.0), Vector3(12.0, 0.2, 12.0))
	jugador.ubicar(Transform3D(Basis.IDENTITY, zona_mopa))
	await get_tree().physics_frame
	var mopa: RigidBody3D = almacen.get_node("Objetos/Mopa")
	assert_bool(agarre.pedir_agarrar(mopa.get("datos"), mopa)).is_true()
	# Pared a 0.50 m a la izquierda (-X), dejando lugar para el balde entre el jugador y la pared.
	_agregar_pared(zona_mopa + Vector3(-0.6, 1.2, 0.0), Vector3(0.2, 2.4, 3.0))
	balde.freeze = true
	balde.global_transform = Transform3D(Basis.IDENTITY, zona_mopa + Vector3(-0.3, 0.16, 0.0))
	await get_tree().physics_frame
	_orientar_vista(jugador, deg_to_rad(90.0), 0.0)
	_avanzar_manos(jugador, 3)
	assert_float(-agarre.punto_de_carga.position.z).is_less(brazo_carga.spring_length)
	assert_bool(jugador.call("_cabe_el_util", mopa)).is_true()
	mopa.call("mostrar_la_mojada", balde)
	assert_object(mopa.get("contacto_del_movimiento")).is_same(balde)
	jugador.preparar_el_uso_en_la_mano()
	assert_object(mopa.get("contacto_del_movimiento")).is_same(balde)
	var bajada: Tween = mopa.get("_bajada")
	assert_bool(bajada != null).is_true()
	var carga_mopa: Node3D = mopa.get("carga")
	var meta_balde := balde.to_global(Vector3(0.0, 0.07, 0.0))
	var distancia_minima := INF
	var paso_tween := ReglasDeLaLimpieza.DURACION_DE_LA_MOJADA * 0.1
	for _i in 12:
		if bajada.is_valid():
			bajada.custom_step(paso_tween)
		_avanzar_manos(jugador, 1)
		distancia_minima = minf(
			distancia_minima, carga_mopa.global_position.distance_to(meta_balde)
		)
		assert_bool(jugador.call("_cabe_el_util", mopa)).is_true()
	(
		assert_float(distancia_minima)
		. override_failure_message(
			"La cabeza de la mopa no entró en el balde: %.3f m" % distancia_minima
		)
		. is_less(0.12)
	)
	assert_object(mopa.get("contacto_del_movimiento")).is_null()
	assert_float(mopa.position.length()).is_less(0.05)
	assert_bool(jugador.call("_cabe_el_util", mopa)).is_true()
	_limpiar_manos(jugador)
