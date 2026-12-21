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


func _apoyar_en_estante_desde_el_jugador(
	local: Node3D, caja: RigidBody3D, tabla: MeshInstance3D, yaw_jugador: float
) -> void:
	var jugador: Node3D = local.get("_jugador")
	var giro_nodo: Node3D = jugador.get_node("Giro")
	var camara: Camera3D = jugador.get_node("Giro/Camara")
	var agarre: Agarre = local.get("_agarre")
	var limites := tabla.get_aabb()
	var arriba := tabla.global_transform * Vector3(limites.get_center().x, limites.end.y, 0.0)
	var altura_ojos: float = camara.position.y + giro_nodo.position.y
	# Se ubica al jugador sobre el frente del estante a alcance de la mira, girado en `yaw_jugador`.
	var hacia_el_jugador := Basis(Vector3.UP, yaw_jugador) * Vector3.BACK
	jugador.global_position = Vector3(
		arriba.x + hacia_el_jugador.x * 1.1,
		arriba.y - altura_ojos + 0.15,
		arriba.z + hacia_el_jugador.z * 1.1
	)
	giro_nodo.rotation.y = yaw_jugador
	camara.look_at(arriba, Vector3.UP)
	for _cuadro in 2:
		await get_tree().physics_frame
	assert_bool(agarre.pedir_agarrar(caja.get("datos"), caja)).is_true()
	agarre.soltar(false)
	assert_object(agarre.manos().sostenido()).is_null()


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


func test_en_estantes_centrales_y_del_fondo_la_etiqueta_mira_al_pasillo() -> void:  # AC-PLY-311
	var local := await _abrir()
	var puesto: Node = local.get("_reposicion_manual")
	var cajas: Array = local.get("_cajas_de_productos")
	var caja: RigidBody3D = cajas[0]
	var tabla_central := _tabla(local, "deposito_pallet_central_derecho_1_0")
	var tabla_fondo := _tabla(local, "deposito_pallet_fondo_1_0")
	# Despeja otras cajas de los dos estantes para probar el apoyo en el centro de cada tabla.
	var otras_pos: Array = []
	for i in range(1, cajas.size()):
		var c: RigidBody3D = cajas[i]
		otras_pos.append([c, c.global_transform])
		c.global_position = Vector3(30.0 + i * 1.5, 1.0, 30.0)
	for _cuadro in 2:
		await get_tree().physics_frame

	# Prueba de frente, en diagonal exacta a 45° y casi paralelo al pasillo en ambos estantes.
	for tabla: MeshInstance3D in [tabla_central, tabla_fondo]:
		var limites := tabla.get_aabb()
		var arriba := tabla.global_transform * Vector3(limites.get_center().x, limites.end.y, 0.0)
		var del_mueble := _yaw(tabla.global_basis)
		for desvio: float in [0.0, PI / 4.0, -PI / 4.0, 1.35, -1.35, PI]:
			caja.global_basis = Basis(Vector3.UP, del_mueble + desvio)
			var giro: Basis = puesto.call(
				"_giro_sobre", caja, tabla.get_node("StaticBody3D"), arriba
			)
			_afirmar_etiqueta_al_pasillo(giro, tabla, "%s desvio=%.2f" % [tabla.name, desvio])

		# Flujo real de agarrar y soltar sobre el estante desde frente y desde ángulo mayor a 45°.
		var normal_estante := tabla.global_basis.orthonormalized().z
		var yaw_normal := atan2(normal_estante.x, normal_estante.z)
		for delta_yaw: float in [0.0, 0.95, -0.95]:
			await _apoyar_en_estante_desde_el_jugador(local, caja, tabla, yaw_normal + delta_yaw)
			assert_float(caja.global_position.y).is_greater(arriba.y)
			_afirmar_etiqueta_al_pasillo(
				caja.global_basis, tabla, "real %s delta=%.2f" % [tabla.name, delta_yaw]
			)

	# Restaura las demás cajas.
	for par: Array in otras_pos:
		(par[0] as RigidBody3D).global_transform = par[1]


func test_sobre_otra_caja_copia_su_giro() -> void:  # AC-PLY-312
	var local := await _abrir()
	var puesto: Node = local.get("_reposicion_manual")
	var cajas: Array = local.get("_cajas_de_productos")
	var caja: RigidBody3D = cajas[0]
	var base: RigidBody3D = cajas[1]
	# Simula una caja que quedó de costado antes del arreglo: la de arriba copia ese giro.
	var giro_de_costado := Basis(Vector3.UP, 0.35)
	base.global_basis = giro_de_costado
	caja.global_basis = Basis(Vector3.UP, 1.9)
	var apilada: Basis = puesto.call("_giro_sobre", caja, base, base.global_position)
	assert_bool(apilada.is_equal_approx(giro_de_costado)).is_true()

	# También copia cuando la de abajo está alineada con el estante.
	var tabla := _tabla(local, "deposito_pallet_fondo_1_0")
	var giro_alineado := tabla.global_basis.orthonormalized() * Basis(Vector3.UP, PI / 2.0)
	base.global_basis = giro_alineado
	var apilada_alineada: Basis = puesto.call("_giro_sobre", caja, base, base.global_position)
	assert_bool(apilada_alineada.is_equal_approx(giro_alineado)).is_true()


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
