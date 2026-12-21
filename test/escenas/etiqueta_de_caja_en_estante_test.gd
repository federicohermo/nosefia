## Las cajas del depósito apoyadas en un estante quedan con su etiqueta mirando al pasillo,
## cualquiera sea el ángulo con que se llevaban o se apoyaron.
extends GdUnitTestSuite

const ALMACEN := preload("res://src/escenas/almacen.tscn")
const AperturaConLugar := preload("res://test/escenas/apertura_con_lugar.gd")


func _abrir() -> Node3D:
	var local: Node3D = auto_free(ALMACEN.instantiate())
	add_child(local)
	AperturaConLugar.abrir_con_semilla(local)
	local.get("_jugador").set_physics_process(false)
	local.get("_reloj").set_process(false)
	for _cuadro in 4:
		await get_tree().physics_frame
	return local


func _yaw(base: Basis) -> float:
	var costado := base.orthonormalized().x
	return atan2(-costado.z, costado.x)


func _tabla(local: Node3D, nombre: String) -> MeshInstance3D:
	return local.find_children(nombre, "MeshInstance3D", true, false)[0] as MeshInstance3D


func _media_altura(caja: RigidBody3D) -> float:
	var forma := caja.get_node("Cuerpo") as CollisionShape3D
	return LimitesDeForma.de(forma.shape).size.y * forma.scale.y / 2.0


func _tope_de_tabla(tabla: MeshInstance3D) -> Vector3:
	var limites := tabla.get_aabb()
	return tabla.global_transform * Vector3(limites.get_center().x, limites.end.y, 0.0)


func _rayo_desde_mira(local: Node3D, caja: RigidBody3D, mascara: int) -> Dictionary:
	var jugador: Node3D = local.get("_jugador")
	var ojo: Transform3D = jugador.call("mira")
	var lejos := ReglasDelJugador.fin_de_la_mira(ojo.origin, -ojo.basis.z)
	var consulta := PhysicsRayQueryParameters3D.create(ojo.origin, lejos, mascara)
	consulta.exclude = [caja.get_rid(), jugador.get_rid()]
	return local.get_world_3d().direct_space_state.intersect_ray(consulta)


func _apoyo_debajo(local: Node3D, caja: RigidBody3D, tolerancia: float) -> Dictionary:
	var jugador: Node3D = local.get("_jugador")
	var largo := _media_altura(caja) + tolerancia
	var consulta := PhysicsRayQueryParameters3D.create(
		caja.global_position, caja.global_position + Vector3.DOWN * largo, caja.collision_mask
	)
	consulta.exclude = [caja.get_rid(), jugador.get_rid()]
	return local.get_world_3d().direct_space_state.intersect_ray(consulta)


func _bloque_sobre_tabla(
	local: Node3D, tabla: MeshInstance3D, centro: Vector3, tamano: Vector3
) -> StaticBody3D:
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = (tabla.get_node("StaticBody3D") as StaticBody3D).collision_layer
	cuerpo.collision_mask = 0
	var colision := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tamano
	colision.shape = forma
	cuerpo.add_child(colision)
	local.add_child(cuerpo)
	cuerpo.global_transform = Transform3D(tabla.global_basis.orthonormalized(), centro)
	return cuerpo


func _apoyar_en_punto_desde_el_jugador(
	local: Node3D, caja: RigidBody3D, punto: Vector3, yaw_jugador: float, apoyo_esperado: Node3D
) -> Basis:
	var jugador: Node3D = local.get("_jugador")
	var puesto: Node = local.get("_reposicion_manual")
	var giro_nodo: Node3D = jugador.get_node("Giro")
	var camara: Camera3D = jugador.get_node("Giro/Camara")
	var agarre: Agarre = local.get("_agarre")
	var mascara := caja.collision_mask
	var altura_ojos: float = camara.position.y + giro_nodo.position.y
	# Se ubica al jugador sobre el frente del apoyo a alcance de la mira, girado en `yaw_jugador`.
	var hacia_el_jugador := Basis(Vector3.UP, yaw_jugador) * Vector3.BACK
	jugador.global_position = Vector3(
		punto.x + hacia_el_jugador.x * 1.1,
		maxf(0.0, punto.y - altura_ojos + 0.15),
		punto.z + hacia_el_jugador.z * 1.1
	)
	giro_nodo.rotation.y = yaw_jugador
	camara.look_at(punto, Vector3.UP)
	for _cuadro in 2:
		await get_tree().physics_frame
	assert_bool(agarre.pedir_agarrar(caja.get("datos"), caja)).is_true()
	var mira := _rayo_desde_mira(local, caja, mascara)
	assert_object(mira.get("collider")).is_same(apoyo_esperado)
	var giro_en_mano: Basis = puesto.call("_giro_de_la_mano", caja)
	agarre.soltar(false)
	assert_object(agarre.manos().sostenido()).is_null()
	return giro_en_mano


func _afirmar_etiqueta_al_pasillo(base: Basis, tabla: MeshInstance3D, etiqueta: String) -> void:
	var orto := base.orthonormalized()
	assert_vector(orto.y).is_equal_approx(Vector3.UP, Vector3.ONE * 0.001)
	var eje_del_pasillo := tabla.global_basis.orthonormalized().z
	eje_del_pasillo = Vector3(eje_del_pasillo.x, 0.0, eje_del_pasillo.z).normalized()
	var cara_etiqueta := Vector3(orto.x.x, 0.0, orto.x.z).normalized()
	(
		assert_float(absf(cara_etiqueta.dot(eje_del_pasillo)))
		. override_failure_message(
			(
				"%s: la etiqueta no mira al pasillo (dot=%.4f)"
				% [etiqueta, cara_etiqueta.dot(eje_del_pasillo)]
			)
		)
		. is_equal_approx(1.0, 0.001)
	)


func _despejar_otras_cajas(cajas: Array, dejar: Array[RigidBody3D]) -> Array:
	var otras_pos: Array = []
	for i in cajas.size():
		var c: RigidBody3D = cajas[i]
		if dejar.has(c):
			continue
		otras_pos.append([c, c.global_transform])
		c.global_position = Vector3(30.0 + i * 1.5, 1.0, 30.0)
	return otras_pos


func test_en_estantes_centrales_y_del_fondo_la_etiqueta_mira_al_pasillo() -> void:  # AC-PLY-311
	var local := await _abrir()
	var puesto: Node = local.get("_reposicion_manual")
	var cajas: Array = local.get("_cajas_de_productos")
	var caja: RigidBody3D = cajas[0]
	var suelo := local.get_node("Estructura/SueloSolido") as Node3D
	var tabla_central := _tabla(local, "deposito_pallet_central_derecho_1_0")
	var tabla_fondo := _tabla(local, "deposito_pallet_fondo_1_0")
	var tolerancia: float = puesto.TOLERANCIA_DEL_APOYO
	# Despeja otras cajas de los dos estantes para probar el apoyo en el centro de cada tabla.
	var otras_pos := _despejar_otras_cajas(cajas, [caja])
	for _cuadro in 2:
		await get_tree().physics_frame

	# Prueba de frente, en diagonal exacta a 45° y casi paralelo al pasillo en ambos estantes.
	for tabla: MeshInstance3D in [tabla_central, tabla_fondo]:
		var arriba := _tope_de_tabla(tabla)
		var cuerpo_tabla := tabla.get_node("StaticBody3D") as Node3D
		var del_mueble := _yaw(tabla.global_basis)
		for desvio: float in [0.0, PI / 4.0, -PI / 4.0, 1.35, -1.35, PI]:
			caja.global_basis = Basis(Vector3.UP, del_mueble + desvio)
			var giro: Basis = puesto.call("_giro_sobre", caja, cuerpo_tabla, arriba)
			_afirmar_etiqueta_al_pasillo(giro, tabla, "%s desvio=%.2f" % [tabla.name, desvio])

		# Flujo real de agarrar y soltar sobre el estante desde frente y desde ángulo mayor a 45°.
		var normal_estante := tabla.global_basis.orthonormalized().z
		var yaw_normal := atan2(normal_estante.x, normal_estante.z)
		for delta_yaw: float in [0.0, 0.95, -0.95]:
			await _apoyar_en_punto_desde_el_jugador(
				local, caja, arriba, yaw_normal + delta_yaw, cuerpo_tabla
			)
			var apoyo_final := _apoyo_debajo(local, caja, tolerancia)
			assert_object(apoyo_final.get("collider")).is_same(cuerpo_tabla)
			_afirmar_etiqueta_al_pasillo(
				caja.global_basis, tabla, "real %s delta=%.2f" % [tabla.name, delta_yaw]
			)

	# Suelta en diagonal con el punto ocupado y espacio cercano: se corre sobre la misma tabla.
	var cuerpo_central := tabla_central.get_node("StaticBody3D") as Node3D
	var arriba_central := _tope_de_tabla(tabla_central)
	var derecha := tabla_central.global_basis.orthonormalized().x
	var normal_central := tabla_central.global_basis.orthonormalized().z
	var yaw_diagonal := atan2(normal_central.x, normal_central.z) + PI / 4.0
	var media_alto := _media_altura(caja)
	var tamano_tabla := tabla_central.get_aabb().size
	caja.global_position = Vector3(30.0, 1.0, 30.0)
	var bloque_cercano := _bloque_sobre_tabla(
		local,
		tabla_central,
		arriba_central - derecha * 0.25 + Vector3.UP * media_alto,
		Vector3(0.3, media_alto * 2.0, tamano_tabla.z * 0.8)
	)
	await _apoyar_en_punto_desde_el_jugador(
		local, caja, arriba_central, yaw_diagonal, cuerpo_central
	)
	var apoyo_cercano := _apoyo_debajo(local, caja, tolerancia)
	assert_object(apoyo_cercano.get("collider")).is_same(cuerpo_central)
	(
		assert_float(
			(
				Vector2(
					caja.global_position.x - arriba_central.x,
					caja.global_position.z - arriba_central.z
				)
				. length()
			)
		)
		. is_greater(0.05)
	)
	_afirmar_etiqueta_al_pasillo(caja.global_basis, tabla_central, "diagonal con espacio cercano")
	bloque_cercano.queue_free()
	caja.global_position = Vector3(30.0, 1.0, 30.0)
	await get_tree().physics_frame

	# Suelta en diagonal con la tabla bloqueada: cae al piso y recupera el giro de la mano.
	# Un techo bajo impide que entre la caja entera sin cortar el rayo de la mira desde abajo.
	var bloque_techo := _bloque_sobre_tabla(
		local,
		tabla_central,
		arriba_central + Vector3.UP * (media_alto * 1.65),
		Vector3(tamano_tabla.x, 0.1, tamano_tabla.z)
	)
	var giro_mano := await _apoyar_en_punto_desde_el_jugador(
		local, caja, arriba_central, yaw_diagonal, cuerpo_central
	)
	var apoyo_piso := _apoyo_debajo(local, caja, tolerancia)
	assert_object(apoyo_piso.get("collider")).is_same(suelo)
	assert_bool(caja.global_basis.orthonormalized().is_equal_approx(giro_mano)).is_true()
	var cara_piso := caja.global_basis.orthonormalized().x
	var eje_pasillo := Vector3(normal_central.x, 0.0, normal_central.z).normalized()
	(
		assert_float(absf(Vector3(cara_piso.x, 0.0, cara_piso.z).normalized().dot(eje_pasillo)))
		. is_less(0.9)
	)
	bloque_techo.queue_free()

	# Restaura las demás cajas.
	for par: Array in otras_pos:
		(par[0] as RigidBody3D).global_transform = par[1]


func test_sobre_otra_caja_copia_su_giro() -> void:  # AC-PLY-312
	var local := await _abrir()
	var puesto: Node = local.get("_reposicion_manual")
	var cajas: Array = local.get("_cajas_de_productos")
	var caja: RigidBody3D = cajas[0]
	var base: RigidBody3D = cajas[1]
	var tolerancia: float = puesto.TOLERANCIA_DEL_APOYO
	var media_alto := _media_altura(base)
	# Tabla superior: tiene espacio libre encima para apilar mediante una suelta real.
	var tabla := _tabla(local, "deposito_pallet_fondo_2_0")
	var otras_pos := _despejar_otras_cajas(cajas, [caja, base])
	var arriba := _tope_de_tabla(tabla)
	var normal := tabla.global_basis.orthonormalized().z
	var yaw_diagonal := atan2(normal.x, normal.z) + 0.95
	var giro_de_costado := tabla.global_basis.orthonormalized()
	var giro_alineado := tabla.global_basis.orthonormalized() * Basis(Vector3.UP, PI / 2.0)

	# Verifica que el caso de costado realmente no tenga la etiqueta mirando al pasillo.
	var eje_pasillo := Vector3(normal.x, 0.0, normal.z).normalized()
	var cara_costado := Vector3(giro_de_costado.x.x, 0.0, giro_de_costado.x.z).normalized()
	assert_float(absf(cara_costado.dot(eje_pasillo))).is_less(0.01)

	# Suelta real sobre caja inferior con etiqueta de costado y sobre caja alineada al estante.
	for giro_base: Basis in [giro_de_costado, giro_alineado]:
		base.global_transform = Transform3D(giro_base, arriba + Vector3.UP * media_alto)
		var tapa_base := base.global_position + Vector3.UP * media_alto
		await _apoyar_en_punto_desde_el_jugador(local, caja, tapa_base, yaw_diagonal, base)
		var apoyo_final := _apoyo_debajo(local, caja, tolerancia)
		assert_object(apoyo_final.get("collider")).is_same(base)
		var giro_final_base := base.global_basis.orthonormalized()
		assert_bool(giro_final_base.is_equal_approx(giro_base)).is_true()
		assert_bool(caja.global_basis.orthonormalized().is_equal_approx(giro_final_base)).is_true()

	# Restaura las demás cajas.
	for par: Array in otras_pos:
		(par[0] as RigidBody3D).global_transform = par[1]


func test_en_el_piso_otros_muebles_y_bidon_se_conserva_el_giro_actual() -> void:  # AC-PLY-313
	var local := await _abrir()
	var puesto: Node = local.get("_reposicion_manual")
	var jugador: Node3D = local.get("_jugador")
	var agarre: Agarre = local.get("_agarre")
	var caja: RigidBody3D = local.get("_cajas_de_productos")[0]
	var suelo := local.get_node("Estructura/SueloSolido") as Node3D

	# En el piso conserva el giro con que se la llevaba.
	var apoyadas_en_piso: Array[Basis] = []
	for yaw: float in [0.6, 2.0]:
		jugador.get_node("Giro").rotation.y = yaw
		jugador.get_node("Giro/Camara").rotation = Vector3(-0.7, 0.0, 0.0)
		assert_bool(agarre.pedir_agarrar(caja.get("datos"), caja)).is_true()
		var llevada := caja.global_basis.orthonormalized()
		agarre.soltar(false)
		assert_object(agarre.manos().sostenido()).is_null()
		var apoyada := caja.global_basis.orthonormalized()
		assert_vector(apoyada.y).is_equal_approx(Vector3.UP, Vector3.ONE * 0.001)
		var costado := Vector3(llevada.x.x, 0.0, llevada.x.z).normalized()
		assert_vector(apoyada.x).is_equal_approx(costado, Vector3.ONE * 0.001)
		apoyadas_en_piso.append(apoyada)
	assert_bool(apoyadas_en_piso[0].is_equal_approx(apoyadas_en_piso[1])).is_false()
	caja.global_basis = Basis(Vector3.UP, 0.4)
	(
		assert_bool(
			(puesto.call("_giro_sobre", caja, suelo, Vector3.ZERO) as Basis).is_equal_approx(
				caja.global_basis
			)
		)
		. is_true()
	)

	# Sobre otro mueble que no es estante del depósito conserva el cuarto de vuelta más cercano.
	var otro_mueble := Node3D.new()
	otro_mueble.name = "mostrador_prueba"
	add_child(auto_free(otro_mueble))
	var cuerpo_otro := StaticBody3D.new()
	otro_mueble.add_child(cuerpo_otro)
	var punto_alto := Vector3(0.0, 1.0, 0.0)
	var del_otro := _yaw(cuerpo_otro.global_basis)
	for torcido: float in [0.2, 1.35]:
		caja.global_basis = Basis(Vector3.UP, del_otro + torcido)
		var giro_otro: Basis = puesto.call("_giro_sobre", caja, cuerpo_otro, punto_alto)
		var esperado_otro := del_otro + snappedf(torcido, PI / 2.0)
		assert_float(angle_difference(_yaw(giro_otro), esperado_otro)).is_equal_approx(0.0, 0.001)

	# Un bidón de jabón sobre un estante del depósito conserva el cuarto de vuelta más cercano.
	var bidon: RigidBody3D = local.get_node("Objetos/JabonAzul")
	var tabla := _tabla(local, "deposito_pallet_central_derecho_1_0")
	var limites := tabla.get_aabb()
	var arriba := tabla.global_transform * Vector3(limites.get_center().x, limites.end.y, 0.0)
	var del_estante := _yaw(tabla.global_basis)
	for torcido_bidon: float in [0.1, 1.4]:
		bidon.global_basis = Basis(Vector3.UP, del_estante + torcido_bidon)
		var giro_bidon: Basis = puesto.call(
			"_giro_sobre", bidon, tabla.get_node("StaticBody3D"), arriba
		)
		var esperado_bidon := del_estante + snappedf(torcido_bidon, PI / 2.0)
		assert_float(angle_difference(_yaw(giro_bidon), esperado_bidon)).is_equal_approx(0.0, 0.001)
