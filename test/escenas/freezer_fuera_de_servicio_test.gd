extends GdUnitTestSuite

const ALMACEN := preload("res://src/escenas/almacen.tscn")
const AperturaConLugar := preload("res://test/escenas/apertura_con_lugar.gd")

## Margen vertical admitido al comparar posiciones contra la altura de la tapa.
const TOLERANCIA_TAPA := 0.01
const MARGEN_INTERIOR_X := 0.04
const MARGEN_INTERIOR_Z := 0.04


func _abrir_almacen_completo() -> Node3D:
	var almacen: Node3D = auto_free(ALMACEN.instantiate())
	add_child(almacen)
	AperturaConLugar.abrir_con_semilla(almacen)
	AperturaConLugar.abrir_con_todo_el_lugar(almacen)
	almacen.call("_al_abrir_la_jornada", ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA + 1)
	almacen.get("_jugador").set_physics_process(false)
	return almacen


func _freezer(almacen: Node3D) -> MeshInstance3D:
	return almacen.get_node("Estructura/freezer_helados") as MeshInstance3D


func _es_del_freezer(collider: Object, freezer: Node3D) -> bool:
	return collider is Node and freezer.is_ancestor_of(collider as Node)


func _limites_del_vidrio_local(freezer: MeshInstance3D) -> AABB:
	var vidrio := freezer.get_node("freezer_helados_vidrio") as MeshInstance3D
	var inv := freezer.global_transform.affine_inverse()
	return (inv * vidrio.global_transform) * vidrio.get_aabb()


func _altura_maxima_de_la_forma(freezer: MeshInstance3D, nombre_forma: String) -> float:
	var nodo := freezer.get_node("Tapa/" + nombre_forma) as CollisionShape3D
	var forma := nodo.shape as ConvexPolygonShape3D
	var a_freezer := freezer.global_transform.affine_inverse() * nodo.global_transform
	var maxima := -INF
	for punto: Vector3 in forma.points:
		maxima = maxf(maxima, (a_freezer * punto).y)
	return maxima


func _altura_tapa_en(freezer: MeshInstance3D, punto_local_xz: Vector2) -> float:
	var vidrio := _limites_del_vidrio_local(freezer)
	var mitad_x := vidrio.position.x + vidrio.size.x * 0.5
	var nombre_forma := "TapaDerecha" if punto_local_xz.x >= mitad_x else "TapaIzquierda"
	return _altura_maxima_de_la_forma(freezer, nombre_forma)


func _esta_adentro_del_compartimiento(freezer: MeshInstance3D, punto_global: Vector3) -> bool:
	var p := freezer.global_transform.affine_inverse() * punto_global
	var vidrio := _limites_del_vidrio_local(freezer)
	var techo := _altura_tapa_en(freezer, Vector2(p.x, p.z)) - TOLERANCIA_TAPA
	var fondo := freezer.get_aabb().position.y
	var en_x := (
		p.x > vidrio.position.x + MARGEN_INTERIOR_X and p.x < vidrio.end.x - MARGEN_INTERIOR_X
	)
	var en_z := (
		p.z > vidrio.position.z + MARGEN_INTERIOR_Z and p.z < vidrio.end.z - MARGEN_INTERIOR_Z
	)
	return en_x and en_z and p.y > fondo and p.y < techo


func test_los_compartimientos_del_freezer_son_solidos_entre_el_fondo_y_la_tapa() -> void:
	var almacen := _abrir_almacen_completo()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var freezer := _freezer(almacen)
	var espacio := almacen.get_world_3d().direct_space_state
	var puntos_locales: Array[Vector3] = [
		Vector3(-0.30, 0.05, -0.10),
		Vector3(-0.30, 0.20, 0.15),
		Vector3(-0.40, 0.05, -0.10),
		Vector3(0.00, 0.10, -0.10),
		Vector3(0.25, 0.10, 0.15),
		Vector3(0.55, 0.05, 0.10),
		Vector3(0.55, 0.20, -0.10),
		Vector3(0.60, 0.05, -0.10),
	]
	for local: Vector3 in puntos_locales:
		var consulta := PhysicsPointQueryParameters3D.new()
		consulta.position = freezer.global_transform * local
		consulta.collision_mask = ReglasDeLosObjetos.MASCARA_DEL_PRODUCTO
		var choques := espacio.intersect_point(consulta)
		var cubierto := false
		for choque: Dictionary in choques:
			if _es_del_freezer(choque["collider"], freezer):
				cubierto = true
				break
		(
			assert_bool(cubierto)
			. override_failure_message(
				"el punto local %v dentro del freezer no tiene colisión" % [local]
			)
			. is_true()
		)


func test_una_unidad_soltada_sobre_el_freezer_queda_arriba_y_se_puede_volver_a_agarrar() -> void:
	var almacen := _abrir_almacen_completo()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var freezer := _freezer(almacen)
	var presentacion: Node3D = almacen.get("_reposicion_manual")
	var agarre: Agarre = almacen.get("_agarre")
	var producto := Catalogo.de(Producto.Id.PURA_COLA)
	var blancos: Array[Vector3] = [
		Vector3(-0.30, 0.65, -0.10),
		Vector3(0.10, 0.65, 0.05),
		Vector3(0.50, 0.65, 0.10),
	]
	var espacio := almacen.get_world_3d().direct_space_state
	presentacion.call("retirar", producto.id)
	var cuerpo: RigidBody3D = agarre.soltar(true)
	for blanco: Vector3 in blancos:
		cuerpo.global_position = freezer.global_transform * blanco
		cuerpo.linear_velocity = Vector3.ZERO
		cuerpo.angular_velocity = Vector3.ZERO
		for _cuadro in 90:
			await get_tree().physics_frame
		(
			assert_bool(_esta_adentro_del_compartimiento(freezer, cuerpo.global_position))
			. override_failure_message(
				(
					"la unidad soltada en %v quedó adentro del freezer en %v"
					% [blanco, freezer.global_transform.affine_inverse() * cuerpo.global_position]
				)
			)
			. is_false()
		)
		var pos_local := freezer.global_transform.affine_inverse() * cuerpo.global_position
		var techo := _altura_tapa_en(freezer, Vector2(pos_local.x, pos_local.z))
		assert_float(pos_local.y).is_greater(techo - TOLERANCIA_TAPA)
		var rayo := PhysicsRayQueryParameters3D.create(
			cuerpo.global_position + Vector3(0.0, 0.8, 0.0), cuerpo.global_position, 3
		)
		var impacto := espacio.intersect_ray(rayo)
		assert_bool(impacto.is_empty()).is_false()
		if not impacto.is_empty():
			assert_object(impacto["collider"]).is_same(cuerpo)
		var identidad: UnidadDeProducto = cuerpo.datos
		assert_bool(agarre.pedir_agarrar(identidad, cuerpo)).is_true()
		assert_object(agarre.manos().sostenido()).is_same(identidad)
		agarre.soltar(true)
		await get_tree().physics_frame


func test_una_unidad_una_caja_y_un_util_tirados_hacia_el_freezer_no_entran() -> void:
	var almacen := _abrir_almacen_completo()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var freezer := _freezer(almacen)
	var presentacion: Node3D = almacen.get("_reposicion_manual")
	var agarre: Agarre = almacen.get("_agarre")
	presentacion.call("retirar", Producto.Id.PURA_COLA)
	var unidad: RigidBody3D = agarre.soltar(true)
	var caja := almacen.get_node("Objetos/CajaDeCoracola") as RigidBody3D
	var util := almacen.get_node("Objetos/JabonAzul") as RigidBody3D
	var cuerpos: Array[RigidBody3D] = [unidad, caja, util]
	var blancos: Array[Vector3] = [
		Vector3(-0.30, 0.10, -0.05),
		Vector3(0.50, 0.10, 0.05),
	]
	for cuerpo: RigidBody3D in cuerpos:
		for blanco: Vector3 in blancos:
			var origen_local := blanco + Vector3(0.0, 0.70, -0.80)
			var destino_global := freezer.global_transform * blanco
			var origen_global := freezer.global_transform * origen_local
			cuerpo.freeze = false
			cuerpo.can_sleep = false
			cuerpo.global_position = origen_global
			cuerpo.linear_velocity = (destino_global - origen_global).normalized() * 5.0
			cuerpo.angular_velocity = Vector3.ZERO
			for _cuadro in 100:
				await get_tree().physics_frame
			(
				assert_bool(_esta_adentro_del_compartimiento(freezer, cuerpo.global_position))
				. override_failure_message(
					(
						"%s tirado hacia %v quedó adentro del freezer en %v"
						% [
							cuerpo.name,
							blanco,
							freezer.global_transform.affine_inverse() * cuerpo.global_position,
						]
					)
				)
				. is_false()
			)


func test_el_jugador_sigue_chocando_con_el_freezer_y_la_tapa_bloquea_los_exhibidos() -> void:
	var almacen := _abrir_almacen_completo()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var freezer := _freezer(almacen)
	assert_bool((freezer.get_node("freezer_helados_vidrio") as Node3D).visible).is_true()
	assert_bool((freezer.get_node("freezer_aviso_fuera_de_servicio") as Node3D).visible).is_true()
	var jugador: CharacterBody3D = almacen.get("_jugador")
	var caja_freezer := freezer.global_transform * freezer.get_aabb()
	jugador.global_position = Vector3(
		caja_freezer.get_center().x, 0.11, caja_freezer.position.z - 0.65
	)
	await get_tree().physics_frame
	var choque := jugador.move_and_collide(Vector3.BACK, true)
	assert_object(choque).is_not_null()
	if choque != null:
		assert_bool(_es_del_freezer(choque.get_collider(), freezer)).is_true()
	var espacio := almacen.get_world_3d().direct_space_state
	var centros: Array[Vector3] = []
	for exhibido: Node in freezer.find_children("exhibido_*", "MultiMeshInstance3D", true, false):
		var mmi := exhibido as MultiMeshInstance3D
		assert_bool(mmi.visible).is_true()
		for i: int in mmi.multimesh.instance_count:
			var t := mmi.global_transform * mmi.multimesh.get_instance_transform(i)
			centros.append((t * mmi.multimesh.mesh.get_aabb()).get_center())
	for exhibido: Node in freezer.find_children("exhibido_*", "MeshInstance3D", true, false):
		var mi := exhibido as MeshInstance3D
		assert_bool(mi.visible).is_true()
		centros.append((mi.global_transform * mi.get_aabb()).get_center())
	assert_int(centros.size()).is_greater(0)
	for centro: Vector3 in centros:
		var rayo := PhysicsRayQueryParameters3D.create(centro + Vector3(0.0, 0.9, 0.0), centro, 3)
		var impacto := espacio.intersect_ray(rayo)
		assert_bool(impacto.is_empty()).is_false()
		if not impacto.is_empty():
			assert_bool(_es_del_freezer(impacto["collider"], freezer)).is_true()
			var local_hit := (
				freezer.global_transform.affine_inverse() * (impacto["position"] as Vector3)
			)
			var techo := _altura_tapa_en(freezer, Vector2(local_hit.x, local_hit.z))
			assert_float(local_hit.y).is_greater_equal(techo - TOLERANCIA_TAPA)
