## Geometría, contención de fibras, vaivén con inercia y acoplamiento físico de la mopa guardada.
extends GdUnitTestSuite

const ESCENA := "res://src/escenas/almacen.tscn"
const DELTA := 1.0 / 60.0
const FONDO_INTERIOR_BALDE := -0.1381
const RADIO_INTERIOR_BORDE := 0.1778
const TOPE_Z_AGARRE_MANIJA := -0.0139
const Y_AGARRE_MANIJA := 0.325
const Y_BORDE_BALDE := 0.175
const RADIO_MANGO_MAX := 0.023
const PUNTA_BASE_MOPA := Vector3(0.0, -0.851822, 0.0)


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


func _minima_y_fibras_en_balde(balde: Node3D, mopa: Node3D) -> float:
	var malla := mopa.get("malla") as MeshInstance3D
	var min_y := INF
	for superficie: int in malla.mesh.get_surface_count():
		var mat := malla.mesh.surface_get_material(superficie)
		if mat == null or not mat.resource_name.begins_with("util_fibra"):
			continue
		var vertices: PackedVector3Array = malla.mesh.surface_get_arrays(superficie)[
			Mesh.ARRAY_VERTEX
		]
		for v: Vector3 in vertices:
			min_y = minf(min_y, balde.to_local(malla.to_global(v)).y)
	return min_y


func _verificar_limites_fisicos(balde: Node3D, mopa: Node3D) -> void:
	var en_agarre := _punto_del_eje_en_altura(balde, mopa, Y_AGARRE_MANIJA)
	assert_float(en_agarre.z + RADIO_MANGO_MAX).is_less(TOPE_Z_AGARRE_MANIJA)
	var en_borde := _punto_del_eje_en_altura(balde, mopa, Y_BORDE_BALDE)
	assert_float(Vector2(en_borde.x, en_borde.z).length() + RADIO_MANGO_MAX).is_less(
		RADIO_INTERIOR_BORDE
	)
	assert_float(_minima_y_fibras_en_balde(balde, mopa)).is_greater(FONDO_INTERIOR_BALDE)


# AC-CLN-080 AC-CLN-084
func test_pose_inclinada_evita_manija_y_contiene_fibras_sobre_el_fondo() -> void:
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa := par[0]
	var balde := par[1]
	var fibras := mopa.get("malla") as MeshInstance3D
	assert_bool(balde.call("lleva_a", mopa)).is_true()
	assert_float(float(fibras.get("_inmersion"))).is_equal(1.0)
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
	# Al sacarla, libera la contención de fibras y restaura freeze_mode original.
	balde.call("sacar_util")
	assert_float(float(fibras.get("_inmersion"))).is_equal(0.0)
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
