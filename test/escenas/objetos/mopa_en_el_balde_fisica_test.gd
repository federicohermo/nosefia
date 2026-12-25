## Geometría, contención de fibras, vaivén con inercia y acoplamiento físico de la mopa guardada.
extends GdUnitTestSuite

const ESCENA := "res://src/escenas/almacen.tscn"
const DELTA := 1.0 / 60.0
const FONDO_INTERIOR_BALDE := -0.1381
const FONDO_EXTERIOR_BALDE := -0.1560
const RADIO_INTERIOR_BORDE := 0.1778
const TOPE_Z_AGARRE_MANIJA := 0.0139
const Y_AGARRE_MANIJA := 0.325
const Y_BORDE_BALDE := 0.175
const RADIO_MANGO_MAX := 0.023
const PUNTA_BASE_MOPA := Vector3(0.0, -0.851822, 0.0)
const PIVOTE_DE_ARTICULACION := Vector3(0.0, -0.752, 0.0)


func before_test() -> void:
	Guardado.new().borrar()


func after_test() -> void:
	Guardado.new().borrar()
	get_tree().paused = false


func _abrir() -> Node3D:
	var almacen: Node3D = auto_free(load(ESCENA).instantiate())
	almacen.set("compradores_de_la_apertura", func(_n: int) -> Array[Comprador]: return [])
	almacen.set("_partida", Partida.desde({"jornada": AnomaliasDeLaJornada.JORNADA_SIN_AZUL}))
	add_child(almacen)
	for _i in 6:
		await get_tree().physics_frame
	var persiana: PersianaDeLaNoche = almacen.get_node("Interfaz/PersianaDeLaNoche")
	persiana.terminar()
	almacen.get("_jugador").set_physics_process(false)
	almacen.get("_jugador").set_process(false)
	almacen.get("_limpieza").set_physics_process(false)
	return almacen


func _mopa_y_balde(almacen: Node3D) -> Array[RigidBody3D]:
	return [almacen.get_node("Objetos/Mopa"), almacen.get_node("Objetos/Balde")]


func _punto_del_eje_en_altura(balde: Node3D, mopa: Node3D, altura_local: float) -> Vector3:
	var local := balde.global_transform.affine_inverse() * mopa.global_transform
	var eje := local.basis.y.normalized()
	var t := (altura_local - local.origin.y) / eje.y
	return local.origin + eje * t


func _min_y_collarin_en_balde(balde: Node3D, mopa: Node3D) -> float:
	var malla := mopa.get("malla") as MeshInstance3D
	var rigidas: Array = malla.get("_rigidas")
	assert_bool(rigidas.is_empty()).is_false()
	var art: Transform3D = (rigidas[0] as ShaderMaterial).get_shader_parameter("articulacion")
	var min_y := INF
	for superficie: int in malla.mesh.get_surface_count():
		var mat := malla.mesh.surface_get_material(superficie)
		if mat == null or mat.resource_name != "util_plastico_azul":
			continue
		var vertices: PackedVector3Array = malla.mesh.surface_get_arrays(superficie)[
			Mesh.ARRAY_VERTEX
		]
		for v: Vector3 in vertices:
			var articulado := art * v if v.y < -0.748 else v
			min_y = minf(min_y, balde.to_local(malla.to_global(articulado)).y)
	return min_y


func _solapamientos_con_solidos(
	almacen: Node3D,
	balde: RigidBody3D,
	mopa: RigidBody3D,
	cuerpo: RigidBody3D,
	soporte_extra: Array[RID] = []
) -> Array[Dictionary]:
	var espacio := balde.get_world_3d().direct_space_state
	var suelo: CollisionObject3D = almacen.get_node("Estructura/SueloSolido")
	var jugador: CollisionObject3D = almacen.get("_jugador")
	var excluidos: Array[RID] = [
		balde.get_rid(), mopa.get_rid(), jugador.get_rid(), suelo.get_rid()
	]
	excluidos.append_array(soporte_extra)
	var mascara := int(balde.get("_mascara_de_origen"))
	var choques: Array[Dictionary] = []
	for forma: CollisionShape3D in cuerpo.find_children("*", "CollisionShape3D", false, false):
		if forma.disabled or forma.shape == null:
			continue
		var consulta := PhysicsShapeQueryParameters3D.new()
		consulta.shape = forma.shape
		consulta.transform = forma.global_transform
		consulta.collision_mask = mascara
		consulta.exclude = excluidos
		choques.append_array(espacio.intersect_shape(consulta, 4))
	return choques


func _verificar_limites_fisicos(balde: Node3D, mopa: Node3D) -> void:
	var transform_balde := (
		balde.get_global_transform_interpolated()
		if bool(balde.call("_esta_en_mano"))
		else balde.global_transform
	)
	var lado := float(balde.call("lado_del_contenido"))
	var en_agarre := _punto_del_eje_en_altura(balde, mopa, Y_AGARRE_MANIJA)
	assert_float(en_agarre.z * lado - RADIO_MANGO_MAX).is_greater(TOPE_Z_AGARRE_MANIJA)
	var en_borde := _punto_del_eje_en_altura(balde, mopa, Y_BORDE_BALDE)
	assert_float(Vector2(en_borde.x, en_borde.z).length() + RADIO_MANGO_MAX).is_less(
		RADIO_INTERIOR_BORDE
	)
	var base_en_balde := transform_balde.affine_inverse() * mopa.to_global(PUNTA_BASE_MOPA)
	var base_esperada: Vector3 = balde.call("_base_de_la_mopa_en_balde")
	assert_float(base_en_balde.distance_to(base_esperada)).is_less(0.01)
	assert_float(base_en_balde.y).is_greater(FONDO_EXTERIOR_BALDE)
	assert_float(_min_y_collarin_en_balde(balde, mopa)).is_greater(FONDO_INTERIOR_BALDE)
	var fibras := mopa.get("malla") as MeshInstance3D
	var pinturas_fibra: Array = fibras.get("_todos_fibra")
	var pinturas_articuladas: Array = fibras.get("_todos_articulados")
	assert_bool(pinturas_fibra.is_empty()).is_false()
	assert_bool(pinturas_articuladas.is_empty()).is_false()
	var centro_esperado := fibras.to_local(transform_balde * Vector3(0.0, 0.07, 0.0))
	var vertical_esperada := (fibras.global_basis.inverse() * transform_balde.basis.y).normalized()
	for pintura: ShaderMaterial in pinturas_fibra:
		assert_float(float(pintura.get_shader_parameter("inmersion"))).is_equal(1.0)
		(
			assert_float(
				(pintura.get_shader_parameter("centro_balde") as Vector3).distance_to(
					centro_esperado
				)
			)
			. is_less(0.01)
		)
		(
			assert_float(
				(pintura.get_shader_parameter("vertical_balde") as Vector3).dot(vertical_esperada)
			)
			. is_greater(0.999)
		)
		assert_vector(pintura.get_shader_parameter("flexion") as Vector2).is_equal(Vector2.ZERO)
		assert_vector(pintura.get_shader_parameter("caida") as Vector3).is_equal(Vector3.ZERO)
	for pintura: ShaderMaterial in pinturas_articuladas:
		var art: Transform3D = pintura.get_shader_parameter("articulacion")
		(
			assert_float((mopa.global_basis * art.basis * Vector3.UP).dot(transform_balde.basis.y))
			. is_greater(0.999)
		)
		assert_float((art * PIVOTE_DE_ARTICULACION).distance_to(PIVOTE_DE_ARTICULACION)).is_less(
			0.001
		)


# AC-CLN-080 AC-CLN-084
func test_pose_inclinada_evita_manija_y_contiene_fibras_sobre_el_fondo() -> void:
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa := par[0]
	var balde := par[1]
	var fibras := mopa.get("malla") as MeshInstance3D
	assert_bool(balde.call("lleva_a", mopa)).is_true()
	assert_float(float(fibras.get("_inmersion"))).is_equal(1.0)
	assert_array(_solapamientos_con_solidos(almacen, balde, mopa, balde)).is_empty()
	assert_array(_solapamientos_con_solidos(almacen, balde, mopa, mopa)).is_empty()
	_verificar_limites_fisicos(balde, mopa)
	# También en la mano (con la manija levantada en z = 0) respeta el despeje y la contención.
	var jugador: Node3D = almacen.get("_jugador")
	jugador.set("_enfocado", balde)
	var agarrar := InputEventAction.new()
	agarrar.action = ReglasDeLosObjetos.ACCION_AGARRAR
	agarrar.pressed = true
	jugador.call("_unhandled_input", agarrar)
	for _i in 4:
		await get_tree().physics_frame
	assert_float(float(fibras.get("_inmersion"))).is_equal(1.0)
	_verificar_limites_fisicos(balde, mopa)
	# La base de la mopa mantiene la escala normal (1.0) mientras está guardada.
	assert_vector(fibras.scale).is_equal_approx(Vector3.ONE, Vector3.ONE * 0.001)
	# Al sacarla, libera la contención de fibras, la articulación y el freeze_mode original.
	balde.call("sacar_util")
	assert_float(float(fibras.get("_inmersion"))).is_equal(0.0)
	assert_bool((fibras.get("_articulacion") as Basis).is_equal_approx(Basis.IDENTITY)).is_true()
	for pintura: ShaderMaterial in fibras.get("_todos_fibra"):
		assert_float(float(pintura.get_shader_parameter("inmersion"))).is_equal(0.0)
	for pintura: ShaderMaterial in fibras.get("_todos_articulados"):
		(
			assert_bool(
				(pintura.get_shader_parameter("articulacion") as Transform3D).is_equal_approx(
					Transform3D.IDENTITY
				)
			)
			. is_true()
		)
	assert_int(mopa.freeze_mode).is_equal(RigidBody3D.FREEZE_MODE_STATIC)


func test_vaiven_con_inercia_se_mueve_respeta_limites_y_vuelve_al_reposo() -> void:  # AC-CLN-084
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa := par[0]
	var balde := par[1]
	var base_reposo := (balde.global_transform.affine_inverse() * mopa.global_transform).basis
	var jugador: Node3D = almacen.get("_jugador")
	jugador.set("_enfocado", balde)
	var agarrar := InputEventAction.new()
	agarrar.action = ReglasDeLosObjetos.ACCION_AGARRAR
	agarrar.pressed = true
	jugador.call("_unhandled_input", agarrar)
	for _i in 3:
		await get_tree().physics_frame
	# Acelerar y girar bruscamente varios pasos para excitar ambos ejes del vaivén.
	var origen := balde.global_position
	var max_cambio_vaiven := 0.0
	for paso in 14:
		var t := float(paso + 1)
		balde.global_position = origen + Vector3(0.008 * t * t, 0.0, -0.009 * t * t)
		balde.rotate_y(0.09)
		await get_tree().physics_frame
		var vaiven: Vector2 = balde.get("_vaiven")
		max_cambio_vaiven = maxf(max_cambio_vaiven, vaiven.length())
		assert_float(vaiven.x).is_between(
			float(balde.get("VAIVEN_X_MIN")), float(balde.get("VAIVEN_X_MAX"))
		)
		assert_float(vaiven.y).is_between(
			-float(balde.get("VAIVEN_Z_MAX")), float(balde.get("VAIVEN_Z_MAX"))
		)
		_verificar_limites_fisicos(balde, mopa)
	assert_float(max_cambio_vaiven).is_greater(0.02)
	var local_en_movimiento := balde.global_transform.affine_inverse() * mopa.global_transform
	assert_bool(local_en_movimiento.basis.is_equal_approx(base_reposo)).is_false()
	# Al detenerse, el resorte amortiguado devuelve la mopa a su inclinación de reposo.
	for _i in 120:
		await get_tree().physics_frame
	var vaiven_final: Vector2 = balde.get("_vaiven")
	assert_float(vaiven_final.length()).is_less(0.01)
	var local_final := balde.global_transform.affine_inverse() * mopa.global_transform
	var angulo_residual := local_final.basis.get_rotation_quaternion().angle_to(
		base_reposo.get_rotation_quaternion()
	)
	assert_float(angulo_residual).is_less(0.01)
	# Un salto grande (> 0.5 m) reinicia el vaivén sin arrastre espurio.
	balde.global_position += Vector3(1.2, 0.0, 0.0)
	await get_tree().physics_frame
	assert_float((balde.get("_vaiven") as Vector2).length()).is_less(0.001)


func test_patada_fuerte_mantiene_mopa_acoplada_dentro_del_balde() -> void:  # AC-CLN-084
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa := par[0]
	var balde := par[1]
	assert_int(mopa.freeze_mode).is_equal(RigidBody3D.FREEZE_MODE_KINEMATIC)
	var inicio_balde := balde.global_position
	var base_esperada: Vector3 = balde.get("BASE_DE_LA_MOPA_EN_BALDE")
	balde.apply_central_impulse(Vector3(-4.0, 0.0, 2.5) * balde.mass)
	for _i in 35:
		await get_tree().physics_frame
		var base_en_balde := balde.to_local(mopa.to_global(PUNTA_BASE_MOPA))
		assert_float(base_en_balde.distance_to(base_esperada)).is_less(0.01)
		_verificar_limites_fisicos(balde, mopa)
	assert_float(balde.global_position.distance_to(inicio_balde)).is_greater(0.20)
	assert_bool(balde.call("lleva_a", mopa)).is_true()


func test_empujar_balde_o_mopa_guardada_mueve_el_conjunto_sin_separarlo() -> void:  # AC-CLN-084
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa := par[0]
	var balde := par[1]
	var base_esperada: Vector3 = balde.get("BASE_DE_LA_MOPA_EN_BALDE")
	# Empujar la mopa guardada delega al balde y mueve ambos juntos.
	var antes_mopa := balde.global_position
	for _i in 12:
		mopa.call("empujar", Vector3(-0.08, 0.0, 0.06))
		await get_tree().physics_frame
		var base_en_balde := balde.to_local(mopa.to_global(PUNTA_BASE_MOPA))
		assert_float(base_en_balde.distance_to(base_esperada)).is_less(0.01)
	assert_float(balde.global_position.distance_to(antes_mopa)).is_greater(0.10)
	# Empujar directamente el balde también arrastra la mopa sin desfasarla.
	var antes_balde := balde.global_position
	for _i in 12:
		balde.call("empujar", Vector3(0.08, 0.0, -0.06))
		await get_tree().physics_frame
		var base_en_balde := balde.to_local(mopa.to_global(PUNTA_BASE_MOPA))
		assert_float(base_en_balde.distance_to(base_esperada)).is_less(0.01)
	assert_float(balde.global_position.distance_to(antes_balde)).is_greater(0.10)
	# Al sacar la mopa se limpia el vínculo con el contenedor.
	balde.call("sacar_util")
	assert_object(mopa.get("_contenedor")).is_null()
	assert_float(float(balde.call("lado_del_contenido"))).is_equal(0.0)


func test_manija_y_mopa_quedan_en_lados_opuestos_al_agarrar_y_apoyar_desde_ambos_lados() -> void:
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa := par[0]
	var balde := par[1]
	var manija: MeshInstance3D = balde.get_node("Malla")
	var agarre: Agarre = almacen.get("_agarre")
	var jugador: Node3D = almacen.get("_jugador")
	# Por defecto la manija arranca en +PI/2 (+Z) y la mopa se inclina hacia -Z.
	assert_float(float(balde.call("lado_del_contenido"))).is_equal(-1.0)
	for signo_jugador: float in [1.0, -1.0]:
		jugador.global_position = balde.to_global(Vector3(0.0, 0.0, signo_jugador * 0.8))
		jugador.reset_physics_interpolation()
		assert_bool(agarre.pedir_agarrar(balde.get("datos"), balde)).is_true()
		(
			assert_bool(
				balde.get_global_transform_interpolated().is_equal_approx(balde.global_transform)
			)
			. is_true()
		)
		for _i in 22:
			await get_tree().physics_frame
			var angulo := float(manija.get("_angulo"))
			var z_palo := _punto_del_eje_en_altura(balde, mopa, Y_AGARRE_MANIJA).z
			assert_float(angulo).is_greater_equal(0.0)
			assert_float(z_palo).is_less(0.0)
		agarre.soltar(true)
		(
			assert_bool(
				balde.get_global_transform_interpolated().is_equal_approx(balde.global_transform)
			)
			. is_true()
		)
		for _i in 22:
			await get_tree().physics_frame
			var angulo := float(manija.get("_angulo"))
			var z_palo := _punto_del_eje_en_altura(balde, mopa, Y_AGARRE_MANIJA).z
			assert_float(angulo).is_greater_equal(0.0)
			assert_float(z_palo).is_less(0.0)
		assert_float(float(manija.get("_angulo"))).is_greater(1.5)


func test_meter_mopa_con_manija_en_menos_z_inclina_mopa_hacia_mas_z_sin_cruce() -> void:
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa := par[0]
	var balde := par[1]
	var manija: MeshInstance3D = balde.get_node("Malla")
	var agarre: Agarre = almacen.get("_agarre")
	var jugador: Node3D = almacen.get("_jugador")
	var reposo := float(manija.get("REPOSO"))
	balde.call("sacar_util")
	manija.set("_angulo", -reposo)
	manija.set("_reposo", -reposo)
	manija.set("_desde", -reposo)
	manija.set("_hasta", -reposo)
	assert_bool(balde.call("guardar_util", mopa)).is_true()
	assert_float(float(balde.call("lado_del_contenido"))).is_equal(1.0)
	_verificar_limites_fisicos(balde, mopa)
	var z_palo := _punto_del_eje_en_altura(balde, mopa, Y_AGARRE_MANIJA).z
	assert_float(z_palo).is_greater(0.0)
	for signo_jugador: float in [-1.0, 1.0]:
		jugador.global_position = balde.to_global(Vector3(0.0, 0.0, signo_jugador * 0.8))
		jugador.reset_physics_interpolation()
		assert_bool(agarre.pedir_agarrar(balde.get("datos"), balde)).is_true()
		for _i in 22:
			await get_tree().physics_frame
			assert_float(float(manija.get("_angulo"))).is_less_equal(0.0)
			assert_float(_punto_del_eje_en_altura(balde, mopa, Y_AGARRE_MANIJA).z).is_greater(0.0)
		agarre.soltar(true)
		for _i in 22:
			await get_tree().physics_frame
			assert_float(float(manija.get("_angulo"))).is_less_equal(0.0)
			assert_float(_punto_del_eje_en_altura(balde, mopa, Y_AGARRE_MANIJA).z).is_greater(0.0)
		assert_float(float(manija.get("_angulo"))).is_less(-1.5)
	_verificar_limites_fisicos(balde, mopa)


func test_interpolacion_y_vaiven_siguen_al_balde_sin_desfase_ni_flotar() -> void:  # AC-CLN-084
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa := par[0]
	var balde := par[1]
	var agarre: Agarre = almacen.get("_agarre")
	var jugador: Node3D = almacen.get("_jugador")
	var fibras := mopa.get("malla") as MeshInstance3D
	# En el piso la mopa hereda la interpolación física normal.
	assert_int(mopa.physics_interpolation_mode).is_equal(Node.PHYSICS_INTERPOLATION_MODE_INHERIT)
	assert_int(balde.process_physics_priority).is_equal(2)
	assert_int(balde.process_priority).is_equal(10)
	# Al levantar el balde, la mopa pasa a OFF y en _process copia el transform interpolado.
	assert_bool(agarre.pedir_agarrar(balde.get("datos"), balde)).is_true()
	assert_int(mopa.physics_interpolation_mode).is_equal(Node.PHYSICS_INTERPOLATION_MODE_OFF)
	(
		assert_bool(
			balde.get_global_transform_interpolated().is_equal_approx(balde.global_transform)
		)
		. is_true()
	)
	# _process(delta) NO debe avanzar el vaivén (evita picos de 2ª derivada sobre el jugador).
	balde.call("_reiniciar_vaiven")
	var origen := balde.global_position
	balde.call("_process", 1.0 / 60.0)
	for paso in 6:
		var t := float(paso + 1)
		balde.global_position = origen + Vector3(0.01 * t * t, 0.0, -0.01 * t * t)
		balde.rotate_y(0.08)
		balde.call("_process", 1.0 / 60.0)
	assert_vector(balde.get("_vaiven") as Vector2).is_equal(Vector2.ZERO)
	# Al mover al jugador en física, _process ubica la mopa exactamente en la pose interpolada.
	balde.call("_reiniciar_vaiven")
	var pos_jugador := jugador.global_position
	for paso in 6:
		var t := float(paso + 1)
		jugador.global_position = pos_jugador + Vector3(0.012 * t * t, 0.0, -0.01 * t * t)
		await get_tree().physics_frame
		# Al abrir el cuadro de física la mopa ya vuelve a la pose física del balde.
		var esperado_fisico: Transform3D = (
			balde.global_transform * balde.call("_pose_de_la_mopa", balde.get("_vaiven"))
		)
		assert_float(mopa.global_position.distance_to(esperado_fisico.origin)).is_less(0.0005)
		await get_tree().process_frame
		# Comprobar la pose en el mismo instante de fracción de interpolación que `_process`.
		balde.call("_process", 1.0 / 60.0)
		var vaiven_dibujado: Vector2 = balde.call("_vaiven_dibujado")
		var esperado: Transform3D = (
			balde.get_global_transform_interpolated()
			* balde.call("_pose_de_la_mopa", vaiven_dibujado)
		)
		assert_float(mopa.global_position.distance_to(esperado.origin)).is_less(0.0005)
		(
			assert_float(
				mopa.global_basis.get_rotation_quaternion().angle_to(
					esperado.basis.get_rotation_quaternion()
				)
			)
			. is_less(0.001)
		)
		# Con inmersion = 1.0 las fibras apoyadas en el fondo no tienen flexion ni caida.
		var pinturas: Array = fibras.get("_todos_fibra")
		assert_bool(pinturas.is_empty()).is_false()
		for pintura: ShaderMaterial in pinturas:
			assert_vector(pintura.get_shader_parameter("flexion") as Vector2).is_equal(Vector2.ZERO)
			assert_vector(pintura.get_shader_parameter("caida") as Vector3).is_equal(Vector3.ZERO)
	assert_float((balde.get("_vaiven") as Vector2).length()).is_greater(0.005)
	_verificar_limites_fisicos(balde, mopa)
	# Al soltar/apoyar el balde en el piso, la mopa vuelve a INHERIT y el balde resetea.
	agarre.soltar(true)
	assert_int(mopa.physics_interpolation_mode).is_equal(Node.PHYSICS_INTERPOLATION_MODE_INHERIT)
	(
		assert_bool(
			balde.get_global_transform_interpolated().is_equal_approx(balde.global_transform)
		)
		. is_true()
	)
	# Al volver a agarrar y luego sacar la mopa, también restaura INHERIT y prioridades en 0.
	assert_bool(agarre.pedir_agarrar(balde.get("datos"), balde)).is_true()
	assert_int(mopa.physics_interpolation_mode).is_equal(Node.PHYSICS_INTERPOLATION_MODE_OFF)
	balde.call("sacar_util")
	assert_int(mopa.physics_interpolation_mode).is_equal(Node.PHYSICS_INTERPOLATION_MODE_INHERIT)
	assert_int(balde.process_physics_priority).is_equal(0)
	assert_int(balde.process_priority).is_equal(0)


# AC-PLY-152 AC-CLN-084
func test_empujar_balde_hacia_pared_real_detiene_el_conjunto_sin_atravesarla() -> void:
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa := par[0]
	var balde := par[1]
	# Pared este real del cuartito en x ~= 10.80: con -Z del balde hacia +X, el palo apunta a ella.
	balde.global_transform = Transform3D(
		Basis(Vector3.UP, -PI / 2.0), Vector3(10.00, 0.258237, -13.50)
	)
	balde.linear_velocity = Vector3.ZERO
	balde.angular_velocity = Vector3.ZERO
	balde.call("sincronizar_contenido")
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_float(mopa.global_position.x).is_greater(balde.global_position.x)
	assert_array(_solapamientos_con_solidos(almacen, balde, mopa, balde)).is_empty()
	assert_array(_solapamientos_con_solidos(almacen, balde, mopa, mopa)).is_empty()
	for _i in 30:
		balde.call("empujar", Vector3(0.12, 0.0, 0.0))
		await get_tree().physics_frame
		assert_array(_solapamientos_con_solidos(almacen, balde, mopa, balde)).is_empty()
		assert_array(_solapamientos_con_solidos(almacen, balde, mopa, mopa)).is_empty()
	for _i in 15:
		await get_tree().physics_frame
	assert_float(balde.global_position.x).is_greater(10.25)
	assert_float(balde.global_position.x).is_less(10.52)
	assert_array(_solapamientos_con_solidos(almacen, balde, mopa, balde)).is_empty()
	assert_array(_solapamientos_con_solidos(almacen, balde, mopa, mopa)).is_empty()
	_verificar_limites_fisicos(balde, mopa)
	# Alejarse de la pared sigue respondiendo normalmente.
	var x_detenido := balde.global_position.x
	for _i in 10:
		balde.call("empujar", Vector3(-0.08, 0.0, 0.0))
		await get_tree().physics_frame
	assert_float(balde.global_position.x).is_less(x_detenido - 0.10)


# AC-PLY-152 AC-CLN-084
func test_guardar_mopa_en_balde_cerca_de_pared_evita_penetrar_solidos() -> void:
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa := par[0]
	var balde := par[1]
	var manija: MeshInstance3D = balde.get_node("Malla")
	var reposo := float(manija.get("REPOSO"))
	# 1) Balde apoyado a 24 cm de la pared este real (x ~= 10.80): el lado -Z chocaría la pared.
	balde.call("sacar_util")
	manija.set("_angulo", reposo)
	manija.set("_reposo", reposo)
	manija.set("_desde", reposo)
	manija.set("_hasta", reposo)
	var pos_cerca := Vector3(10.56, 0.258237, -13.50)
	balde.global_transform = Transform3D(Basis(Vector3.UP, -PI / 2.0), pos_cerca)
	balde.linear_velocity = Vector3.ZERO
	balde.angular_velocity = Vector3.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_array(_solapamientos_con_solidos(almacen, balde, mopa, balde)).is_empty()
	assert_bool(balde.call("guardar_util", mopa)).is_true()
	await get_tree().physics_frame
	assert_float(float(balde.call("lado_del_contenido"))).is_equal(1.0)
	assert_float(balde.global_position.distance_to(pos_cerca)).is_less(0.02)
	assert_array(_solapamientos_con_solidos(almacen, balde, mopa, balde)).is_empty()
	assert_array(_solapamientos_con_solidos(almacen, balde, mopa, mopa)).is_empty()
	_verificar_limites_fisicos(balde, mopa)
	# 2) En pasillo angosto de 49 cm, gira el conjunto en el lugar sin desplazar ni penetrar.
	balde.call("sacar_util")
	mopa.global_position = Vector3(9.20, 1.0, -13.50)
	var obstaculo: StaticBody3D = auto_free(StaticBody3D.new())
	obstaculo.collision_layer = 1
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.10, 1.60, 1.20)
	forma.shape = caja
	obstaculo.add_child(forma)
	almacen.add_child(obstaculo)
	obstaculo.global_position = Vector3(10.26, 0.90, -13.50)
	var base_inicial := Basis(Vector3.UP, -PI / 2.0)
	balde.global_transform = Transform3D(base_inicial, pos_cerca)
	balde.linear_velocity = Vector3.ZERO
	balde.angular_velocity = Vector3.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_float(balde.global_position.distance_to(pos_cerca)).is_less(0.01)
	assert_array(_solapamientos_con_solidos(almacen, balde, mopa, balde)).is_empty()
	assert_bool(balde.call("guardar_util", mopa)).is_true()
	await get_tree().physics_frame
	assert_float(balde.global_position.distance_to(pos_cerca)).is_less(0.02)
	assert_bool(balde.global_basis.is_equal_approx(base_inicial)).is_false()
	assert_array(_solapamientos_con_solidos(almacen, balde, mopa, balde)).is_empty()
	assert_array(_solapamientos_con_solidos(almacen, balde, mopa, mopa)).is_empty()
	_verificar_limites_fisicos(balde, mopa)
	# 3) Si ningún giro en el lugar cabe, desplaza el balde lo mínimo manteniendo el apoyo.
	balde.call("sacar_util")
	mopa.global_position = Vector3(9.20, 1.0, -13.50)
	var dintel: StaticBody3D = auto_free(StaticBody3D.new())
	dintel.collision_layer = 1
	var forma_dintel := CollisionShape3D.new()
	var caja_dintel := BoxShape3D.new()
	caja_dintel.size = Vector3(0.44, 0.16, 0.64)
	forma_dintel.shape = caja_dintel
	dintel.add_child(forma_dintel)
	almacen.add_child(dintel)
	dintel.global_position = Vector3(10.56, 1.00, -13.50)
	balde.global_transform = Transform3D(base_inicial, pos_cerca)
	balde.linear_velocity = Vector3.ZERO
	balde.angular_velocity = Vector3.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_bool(balde.call("guardar_util", mopa)).is_true()
	await get_tree().physics_frame
	assert_float(balde.global_position.distance_to(pos_cerca)).is_greater(0.01)
	assert_float(balde.global_position.distance_to(pos_cerca)).is_less(0.40)
	assert_array(_solapamientos_con_solidos(almacen, balde, mopa, balde)).is_empty()
	assert_array(_solapamientos_con_solidos(almacen, balde, mopa, mopa)).is_empty()
	_verificar_limites_fisicos(balde, mopa)


# AC-PLY-152 AC-CLN-081
func test_guardar_mopa_bajo_estante_bajo_se_rechaza_sin_penetrar_ni_soltar() -> void:
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa := par[0]
	var balde := par[1]
	var agarre: Agarre = almacen.get("_agarre")
	var limpiador: Limpiador = almacen.get("_limpiador")
	# Despejar el pallet central derecho 1_0 y apoyar el balde centrado bajo la tabla superior.
	var objetos := almacen.get_node("Objetos")
	for hijo: Node in objetos.get_children():
		if (
			hijo is RigidBody3D
			and (
				str(hijo.get_meta("soporte_del_modelo", ""))
				== "gondola_deposito03/deposito_pallet_central_derecho_1_0"
			)
		):
			var caja := hijo as RigidBody3D
			caja.freeze = true
			caja.global_position = Vector3(0.0, 0.4, 2.0)
	balde.call("sacar_util")
	if limpiador.piso() != null:
		limpiador.piso().sacar_mopa()
	var pose_estante := Transform3D(Basis.IDENTITY, Vector3(3.52, 1.516, -9.13425))
	balde.global_transform = pose_estante
	balde.linear_velocity = Vector3.ZERO
	balde.angular_velocity = Vector3.ZERO
	mopa.global_position = Vector3(2.20, 1.0, -9.13)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var tabla_apoyo: CollisionObject3D = almacen.get_node(
		"Estructura/gondola_deposito03/deposito_pallet_central_derecho_1_0/StaticBody3D"
	)
	var balde_antes := balde.global_transform
	var mopa_antes := mopa.global_transform
	(
		assert_array(
			_solapamientos_con_solidos(almacen, balde, mopa, balde, [tabla_apoyo.get_rid()])
		)
		. is_empty()
	)
	# 1) Directo vía guardar_util: rechaza sin mutar el balde ni la mopa.
	assert_bool(balde.call("guardar_util", mopa, true)).is_false()
	assert_bool(balde.call("guardar_util", mopa)).is_false()
	assert_bool(balde.call("lleva_a", mopa)).is_false()
	assert_bool(balde.global_transform.is_equal_approx(balde_antes)).is_true()
	assert_bool(mopa.global_transform.is_equal_approx(mopa_antes)).is_true()
	# 2) Con la mopa en mano vía limpiador.usar / _al_guardar_la_mopa: no suelta ni desincroniza.
	assert_bool(agarre.pedir_agarrar(mopa.get("datos"), mopa)).is_true()
	assert_object(agarre.cuerpo_sostenido()).is_same(mopa)
	assert_bool(limpiador.piso().balde().tiene_mopa()).is_false()
	limpiador.usar(mopa.get("datos").id, balde.get("datos").id)
	await get_tree().physics_frame
	assert_object(agarre.cuerpo_sostenido()).is_same(mopa)
	assert_bool(limpiador.piso().balde().tiene_mopa()).is_false()
	assert_bool(balde.call("lleva_a", mopa)).is_false()
	assert_float(balde.global_position.distance_to(balde_antes.origin)).is_less(0.01)
	(
		assert_array(
			_solapamientos_con_solidos(almacen, balde, mopa, balde, [tabla_apoyo.get_rid()])
		)
		. is_empty()
	)
	# 3) Por clic y con agua: la mopa que no entró no se moja.
	limpiador.piso().balde().llenar()
	var jugador: Node3D = almacen.get("_jugador")
	jugador.set("_enfocado", balde)
	var clic := InputEventAction.new()
	clic.action = ReglasDeLosObjetos.ACCION_AGARRAR
	clic.pressed = true
	jugador.call("_unhandled_input", clic)
	assert_object(agarre.cuerpo_sostenido()).is_same(mopa)
	assert_bool(limpiador.piso().balde().tiene_mopa()).is_false()
	assert_bool(limpiador.piso().mopa().esta_mojada()).is_false()
