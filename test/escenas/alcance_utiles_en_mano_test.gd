## Alcance de útiles verticales en la mano: salida del cubículo del baño sin rezagos ni saltos,
## y acercamiento con bidones sin pared invisible ni inflación de `camara.near`.
extends GdUnitTestSuite

const UtilDeLimpieza := preload("res://src/escenas/objetos/util_de_limpieza.gd")
const ESCENA_DEL_ALMACEN := "res://src/escenas/almacen.tscn"
const DELTA := 1.0 / 60.0
const TOLERANCIA_ALCANCE := 0.005
const SALTO_MAXIMO_SALIDA := 0.25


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
	for dz: float in [0.0, -0.15, 0.15, -0.3, 0.3, -0.5, 0.5, -0.75, 0.75, -1.0, 1.0]:
		for dx: float in [0.0, 0.15, -0.15, 0.3, -0.3, 0.5, -0.5, 0.75, -0.75, 1.0, -1.0]:
			var cand := Vector3(base.x + dx, base.y, base.z + dz)
			if _capsula_libre_en(jugador, cand):
				return cand
	assert_bool(false).override_failure_message("Sin punto libre cerca de %s" % base).is_true()
	return base


func _girar_vertice_de_manija_prueba(vertice: Vector3, angulo: float) -> Vector3:
	var bisagra := Vector3(0.0, 0.134, 0.0)
	var seno := sin(angulo)
	var coseno := cos(angulo)
	var paso := sin(2.0 * angulo)
	var apertura := absf(seno) * 0.003 + 0.04 * paso * paso
	var altura := absf(seno) * 0.015
	var tx := clampf((absf(vertice.x) - 0.06) / 0.08, 0.0, 1.0)
	var ty := clampf((vertice.y - 0.1445) / 0.0105, 0.0, 1.0)
	var ta := clampf((vertice.y - 0.18) / 0.07, 0.0, 1.0)
	var wx := smoothstep(0.0, 1.0, tx)
	var wy := smoothstep(0.0, 1.0, ty)
	var wa := smoothstep(0.0, 1.0, ta)
	var p := Vector3(
		vertice.x + signf(vertice.x) * apertura * wx * wy, vertice.y + altura * wa, vertice.z
	)
	var rel := p - bisagra
	return Vector3(
		bisagra.x + rel.x,
		bisagra.y + coseno * rel.y - seno * rel.z,
		bisagra.z + seno * rel.y + coseno * rel.z
	)


func _max_z_malla_en_camara(util: RigidBody3D, camara: Camera3D) -> float:
	var malla: MeshInstance3D = util.get("malla")
	if malla == null or malla.mesh == null:
		return -INF
	var tiene_manija := "_angulo" in malla
	var angulo: float = float(malla.get("_angulo")) if tiene_manija else 0.0
	var max_z := -INF
	for superficie in malla.mesh.get_surface_count():
		var arrays := malla.mesh.surface_get_arrays(superficie)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var material := malla.mesh.surface_get_material(superficie)
		var es_manija := (
			tiene_manija
			and material != null
			and material.resource_name in ["util_asa_grafito", "util_borde_crema"]
			and arrays[Mesh.ARRAY_TEX_UV2] != null
		)
		var uv2: PackedVector2Array = (
			arrays[Mesh.ARRAY_TEX_UV2] if es_manija else PackedVector2Array()
		)
		for i in vertices.size():
			var v := vertices[i]
			if es_manija and uv2[i].x >= 0.5:
				v = _girar_vertice_de_manija_prueba(v, angulo)
			max_z = maxf(max_z, camara.to_local(malla.to_global(v)).z)
	return max_z


func _afirmar_util_en_alcance_y_valido(
	jugador: CharacterBody3D, util: RigidBody3D, etiqueta: String
) -> Vector3:
	var camara: Camera3D = jugador.get("_camara")
	var pos_cam := camara.to_local(util.global_position)
	assert_float(UtilDeLimpieza.LIMITE_LATERAL_MIN).is_greater_equal(-0.15)
	assert_float(UtilDeLimpieza.LIMITE_ALTURA_MAX).is_less_equal(0.0)
	assert_float(UtilDeLimpieza.LIMITE_PROFUNDIDAD_MAX).is_greater_equal(-0.72)
	(
		assert_float(pos_cam.x)
		. override_failure_message(
			"%s fuera de limite lateral min en %s: %s" % [util.name, etiqueta, pos_cam]
		)
		. is_greater_equal(maxf(UtilDeLimpieza.LIMITE_LATERAL_MIN, -0.15) - TOLERANCIA_ALCANCE)
	)
	(
		assert_float(pos_cam.x)
		. override_failure_message(
			"%s fuera de limite lateral max en %s: %s" % [util.name, etiqueta, pos_cam]
		)
		. is_less_equal(UtilDeLimpieza.LIMITE_LATERAL_MAX + TOLERANCIA_ALCANCE)
	)
	(
		assert_float(pos_cam.y)
		. override_failure_message(
			"%s fuera de limite altura min en %s: %s" % [util.name, etiqueta, pos_cam]
		)
		. is_greater_equal(UtilDeLimpieza.LIMITE_ALTURA_MIN - TOLERANCIA_ALCANCE)
	)
	(
		assert_float(pos_cam.y)
		. override_failure_message(
			"%s fuera de limite altura max en %s: %s" % [util.name, etiqueta, pos_cam]
		)
		. is_less_equal(minf(UtilDeLimpieza.LIMITE_ALTURA_MAX, 0.0) + TOLERANCIA_ALCANCE)
	)
	(
		assert_float(pos_cam.z)
		. override_failure_message(
			"%s fuera de profundidad max en %s: %s" % [util.name, etiqueta, pos_cam]
		)
		. is_greater_equal(maxf(UtilDeLimpieza.LIMITE_PROFUNDIDAD_MAX, -0.72) - TOLERANCIA_ALCANCE)
	)
	(
		assert_float(pos_cam.z)
		. override_failure_message(
			"%s cruzó near en origen en %s: %s" % [util.name, etiqueta, pos_cam]
		)
		. is_less_equal(-camara.near + TOLERANCIA_ALCANCE)
	)
	(
		assert_bool(util.call("cabe_delante_de_la_camara", camara))
		. override_failure_message(
			"%s cruzó camara.near en %s: %s" % [util.name, etiqueta, pos_cam]
		)
		. is_true()
	)
	var max_z_malla := _max_z_malla_en_camara(util, camara)
	(
		assert_float(max_z_malla)
		. override_failure_message(
			(
				"%s tiene vértice detrás de near (%.4f >= %.4f) en %s"
				% [util.name, max_z_malla, -camara.near, etiqueta]
			)
		)
		. is_less(-camara.near + 0.0005)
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
	var camara: Camera3D = jugador.get("_camara")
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
	# Dirección de salida: desde el inodoro atravesando la puerta hacia afuera del cubículo.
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

	var anterior := _afirmar_util_en_alcance_y_valido(jugador, util, "%s inicio" % etiqueta)
	var pos_inicial := jugador.global_position
	var peor_salto := 0.0
	for paso in 65:
		# Sale retrocediendo y desplazándose lateralmente rozando el marco de la puerta.
		var mezcla_lat := 0.28 if paso < 20 else 0.55
		var dir_paso := (dir_salida + dir_lateral * mezcla_lat).normalized()
		# Mira hacia el inodoro o gira gradualmente hacia el tacho/derecha del marco al salir.
		var al_inodoro := inodoro.global_position - jugador.global_position
		al_inodoro.y = 0.0
		var progreso_giro := clampf(float(paso) / 45.0, 0.0, 1.0)
		var yaw_actual := atan2(-al_inodoro.x, -al_inodoro.z) - giro_derecha_rad * progreso_giro
		_orientar_vista(jugador, yaw_actual, deg_to_rad(-12.0))
		_avanzar_fisica(jugador, dir_paso * rapidez)
		assert_object(agarre.manos().sostenido()).is_not_null()
		var actual := _afirmar_util_en_alcance_y_valido(
			jugador, util, "%s paso %d" % [etiqueta, paso]
		)
		(
			assert_float(-actual.z)
			. override_failure_message(
				(
					"%s se alejó más de 0.72 m de la cámara en %s paso %d: z=%.4f"
					% [util.name, etiqueta, paso, actual.z]
				)
			)
			. is_less_equal(0.72 + TOLERANCIA_ALCANCE)
		)
		(
			assert_float(util.global_position.y)
			. override_failure_message(
				(
					"%s quedó flotando a la altura de los ojos en %s paso %d: y=%.3f (cam=%.3f)"
					% [util.name, etiqueta, paso, util.global_position.y, camara.global_position.y]
				)
			)
			. is_less(camara.global_position.y)
		)
		var salto := actual.distance_to(anterior)
		peor_salto = maxf(peor_salto, salto)
		anterior = actual
		assert_bool(util.call("cabe_delante_de_la_camara", camara)).is_true()
	(
		assert_float(peor_salto)
		. override_failure_message(
			"Salto brusco al salir del cubículo (%s): %.4f m" % [etiqueta, peor_salto]
		)
		. is_less_equal(SALTO_MAXIMO_SALIDA)
	)
	var avance := (jugador.global_position - pos_inicial).dot(dir_salida)
	(
		assert_float(avance)
		. override_failure_message(
			(
				"El jugador quedó frenado al salir del cubículo (%s): avance=%.3f m"
				% [etiqueta, avance]
			)
		)
		. is_greater(1.0)
	)
	if giro_derecha_rad != 0.0:
		var dist_util_inodoro := (
			Vector2(
				util.global_position.x - inodoro.global_position.x,
				util.global_position.z - inodoro.global_position.z
			)
			. length()
		)
		(
			assert_float(dist_util_inodoro)
			. override_failure_message(
				(
					"%s quedó flotando sobre el inodoro tras salir (%s): dist=%.3f m"
					% [util.name, etiqueta, dist_util_inodoro]
				)
			)
			. is_greater(0.85)
		)
	_limpiar_manos(jugador)
	util.global_transform = pose_origen
	await get_tree().physics_frame


func test_salir_del_cubiculo_del_bano_con_balde_mantiene_alcance_sin_saltos() -> void:
	var almacen := await _armar_almacen()
	await _abrir_puertas_del_bano(almacen)
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	jugador.set_physics_process(false)
	jugador.set_process(false)
	var balde: RigidBody3D = almacen.get_node("Objetos/Balde")

	var vel_caminar := ReglasDelJugador.VELOCIDAD_DE_CAMINATA
	var vel_correr := vel_caminar * ReglasDelJugador.MULTIPLICADOR_DE_CORRER
	balde.set("con_agua", false)
	await _recorrer_salida_de_cubiculo(
		almacen, balde, vel_caminar, 1.0, "balde vacio caminando +lat"
	)
	await _recorrer_salida_de_cubiculo(
		almacen, balde, vel_correr, -1.0, "balde vacio corriendo -lat"
	)
	await _recorrer_salida_de_cubiculo(
		almacen, balde, vel_correr, 1.0, "balde vacio corriendo +lat"
	)
	await _recorrer_salida_de_cubiculo(
		almacen,
		balde,
		vel_caminar,
		-1.0,
		"balde vacio caminando girando a derecha del marco",
		deg_to_rad(55.0)
	)
	await _recorrer_salida_de_cubiculo(
		almacen,
		balde,
		vel_correr,
		1.0,
		"balde vacio corriendo girando a derecha del marco",
		deg_to_rad(55.0)
	)
	balde.set("con_agua", true)
	await _recorrer_salida_de_cubiculo(
		almacen, balde, vel_caminar, -1.0, "balde agua caminando -lat"
	)
	await _recorrer_salida_de_cubiculo(
		almacen,
		balde,
		vel_caminar * ReglasDelJugador.MULTIPLICADOR_DE_CORRER_CON_PESO,
		1.0,
		"balde agua corriendo +lat"
	)


func test_salir_del_cubiculo_del_bano_con_bidones_mantiene_alcance_sin_saltos() -> void:
	var almacen := await _armar_almacen()
	await _abrir_puertas_del_bano(almacen)
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	jugador.set_physics_process(false)
	jugador.set_process(false)
	var vel_correr := (
		ReglasDelJugador.VELOCIDAD_DE_CAMINATA * ReglasDelJugador.MULTIPLICADOR_DE_CORRER_INTERMEDIO
	)
	for nombre: String in ["JabonAmarillo", "JabonAzul", "JabonRosa"]:
		var bidon: RigidBody3D = almacen.get_node("Objetos/" + nombre)
		await _recorrer_salida_de_cubiculo(almacen, bidon, vel_correr, 1.0, nombre + " corriendo")


func test_cilindros_no_inflan_distancia_minima_de_camara_con_esquinas_del_aabb() -> void:
	var almacen := await _armar_almacen()
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	var camara: Camera3D = jugador.get("_camara")
	var agarre: Agarre = jugador.get("agarre")
	jugador.set_physics_process(false)
	jugador.set_process(false)
	var zona := Vector3(180.0, 0.0, 180.0)
	_agregar_pared(zona + Vector3(0.0, -0.1, 0.0), Vector3(12.0, 0.2, 12.0))
	jugador.ubicar(Transform3D(Basis.IDENTITY, zona))
	await get_tree().physics_frame

	for nombre: String in ["JabonAmarillo", "JabonAzul", "JabonRosa", "Balde"]:
		var util: RigidBody3D = almacen.get_node("Objetos/" + nombre)
		assert_bool(agarre.pedir_agarrar(util.get("datos"), util)).is_true()
		await get_tree().physics_frame
		# Prueba en 45° de giro entre la malla y la cámara: un AABB cuadrado inflaría en +9.5 cm.
		for pitch: float in [
			0.0, deg_to_rad(-30.0), deg_to_rad(30.0), ReglasDelJugador.PITCH_MINIMO
		]:
			_orientar_vista(jugador, 0.0, pitch)
			var base_45 := Basis(Vector3.UP, deg_to_rad(45.0))
			var d_near: float = util.call("distancia_minima_de_camara", camara, base_45)
			util.global_transform = Transform3D(
				base_45, camara.to_global(Vector3(0.0, 0.0, -d_near))
			)
			var max_z_malla := _max_z_malla_en_camara(util, camara)
			# Cero corte real contra camara.near.
			(
				assert_float(max_z_malla)
				. override_failure_message(
					(
						"%s cortó camara.near a 45° pitch=%.2f: max_z=%.4f"
						% [nombre, pitch, max_z_malla]
					)
				)
				. is_less(-camara.near)
			)
			# Y no infla con la esquina fantasma del AABB (holgura real acotada respecto de la malla).
			var holgura_real := (-camara.near) - max_z_malla
			(
				assert_float(holgura_real)
				. override_failure_message(
					(
						"%s infla d_near con esquina AABB a 45° pitch=%.2f: holgura=%.4f m"
						% [nombre, pitch, holgura_real]
					)
				)
				. is_less(0.035)
			)
			# cabe_delante_de_la_camara debe coincidir: libre en -d_near y falso si cruza near.
			assert_bool(util.call("cabe_delante_de_la_camara", camara)).is_true()
			var z_corte := -d_near + holgura_real + 0.015
			util.global_transform = Transform3D(
				base_45, camara.to_global(Vector3(0.0, 0.0, z_corte))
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
	# Pared de prueba con cara frontal en z = zona.z - 2.0 y mostrador bajo en z = zona.z + 2.0
	var pared_z := zona.z - 2.0
	_agregar_pared(Vector3(zona.x, 1.5, pared_z - 0.1), Vector3(6.0, 3.0, 0.2))
	var mostrador_z := zona.z + 2.0
	_agregar_pared(Vector3(zona.x, 0.5, mostrador_z + 0.3), Vector3(4.0, 1.0, 0.6))
	await get_tree().physics_frame

	var bidon_real: RigidBody3D = almacen.get_node("Objetos/JabonAzul")
	for nombre: String in ["JabonAmarillo", "JabonAzul", "JabonRosa"]:
		var bidon: RigidBody3D = almacen.get_node("Objetos/" + nombre)
		var pose_origen := bidon.global_transform
		for angulo_deg: float in [0.0, 30.0]:
			var inicio := Vector3(zona.x, 0.0, pared_z + 1.8)
			jugador.ubicar(Transform3D(Basis.IDENTITY, inicio))
			_orientar_vista(jugador, deg_to_rad(angulo_deg), 0.0)
			await get_tree().physics_frame
			assert_bool(agarre.pedir_agarrar(bidon.get("datos"), bidon)).is_true()
			await get_tree().physics_frame
			jugador.call("_acomodar_la_caja", DELTA)
			jugador.call("_acomodar_las_manos", DELTA)

			var vel_avance := Vector3(0.0, 0.0, -ReglasDelJugador.VELOCIDAD_DE_CAMINATA)
			var anterior := _afirmar_util_en_alcance_y_valido(
				jugador, bidon, "%s pared %.0f° inicio" % [nombre, angulo_deg]
			)
			for paso in 45:
				_avanzar_fisica(jugador, vel_avance)
				var actual := _afirmar_util_en_alcance_y_valido(
					jugador, bidon, "%s pared %.0f° paso %d" % [nombre, angulo_deg, paso]
				)
				assert_float(actual.distance_to(anterior)).is_less_equal(0.25)
				anterior = actual

			# Sin pared invisible exagerada: el jugador debe poder acercarse hasta <= 0.62 m de la pared.
			var dist_a_pared := jugador.global_position.z - pared_z
			(
				assert_float(dist_a_pared)
				. override_failure_message(
					(
						"%s frenó al jugador con pared invisible a %.3f m (angulo=%.0f°)"
						% [nombre, dist_a_pared, angulo_deg]
					)
				)
				. is_less_equal(0.62)
			)
			_limpiar_manos(jugador)
			bidon.global_transform = pose_origen
			await get_tree().physics_frame

		# Acercamiento a mostrador bajo (1.0 m de alto): el jugador llega hasta el borde real.
		jugador.ubicar(Transform3D(Basis.IDENTITY, Vector3(zona.x, 0.0, mostrador_z - 1.6)))
		_orientar_vista(jugador, PI, 0.0)
		await get_tree().physics_frame
		assert_bool(agarre.pedir_agarrar(bidon.get("datos"), bidon)).is_true()
		await get_tree().physics_frame
		jugador.call("_acomodar_la_caja", DELTA)
		jugador.call("_acomodar_las_manos", DELTA)
		for paso in 45:
			_avanzar_fisica(jugador, Vector3(0.0, 0.0, ReglasDelJugador.VELOCIDAD_DE_CAMINATA))
			_afirmar_util_en_alcance_y_valido(
				jugador, bidon, "%s mostrador paso %d" % [nombre, paso]
			)
		var dist_a_mostrador := mostrador_z - jugador.global_position.z
		(
			assert_float(dist_a_mostrador)
			. override_failure_message(
				"%s frenó lejos del mostrador a %.3f m" % [nombre, dist_a_mostrador]
			)
			. is_less_equal(0.55)
		)
		_limpiar_manos(jugador)
		bidon.global_transform = pose_origen
		await get_tree().physics_frame

	# También contra un mueble real del almacén (el lavatorio/vanitory del baño).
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
	assert_bool(agarre.pedir_agarrar(bidon_real.get("datos"), bidon_real)).is_true()
	await get_tree().physics_frame
	jugador.call("_acomodar_la_caja", DELTA)
	jugador.call("_acomodar_las_manos", DELTA)
	for paso in 35:
		_avanzar_fisica(jugador, dir_mueble * ReglasDelJugador.VELOCIDAD_DE_CAMINATA)
		_afirmar_util_en_alcance_y_valido(
			jugador, bidon_real, "JabonAzul mueble real paso %d" % paso
		)
	var avance_real := (jugador.global_position - pos_frente).dot(dir_mueble)
	(
		assert_float(avance_vacio - avance_real)
		. override_failure_message(
			(
				"JabonAzul frenó antes frente al vanitory: vacio=%.3f m, bidon=%.3f m"
				% [avance_vacio, avance_real]
			)
		)
		. is_less_equal(0.18)
	)
	_limpiar_manos(jugador)


func _solapamiento_de_cuerpo(
	cuerpo: RigidBody3D, mascara: int, excluidos: Array[RID], holgura: float = 0.0
) -> String:
	var espacio := cuerpo.get_world_3d().direct_space_state
	for nodo in cuerpo.find_children("*", "CollisionShape3D", true, false):
		var forma := nodo as CollisionShape3D
		if forma == null or forma.disabled or forma.shape == null:
			continue
		var consulta := PhysicsShapeQueryParameters3D.new()
		consulta.shape = forma.shape
		consulta.transform = forma.global_transform
		consulta.collision_mask = mascara
		consulta.exclude = excluidos
		if holgura <= 0.0:
			var choques := espacio.intersect_shape(consulta, 4)
			if not choques.is_empty():
				var primero: Dictionary = choques[0]
				var col: Object = primero.get("collider")
				var nombre_col: String = str((col as Node).name) if col is Node else str(col)
				return "pos=%s col=%s" % [cuerpo.global_position, nombre_col]
		else:
			var puntos := espacio.collide_shape(consulta, 32)
			for i in range(0, puntos.size() - 1, 2):
				var prof := puntos[i].distance_to(puntos[i + 1])
				if prof > holgura:
					return "pos=%s penetracion=%.4f" % [cuerpo.global_position, prof]
	return ""


func test_resguardar_pose_valida_nunca_conserva_util_fuera_de_alcance() -> void:
	var almacen := await _armar_almacen()
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	var camara: Camera3D = jugador.get("_camara")
	var agarre: Agarre = jugador.get("agarre")
	jugador.set_physics_process(false)
	jugador.set_process(false)
	var zona := Vector3(210.0, 0.0, 210.0)
	_agregar_pared(zona + Vector3(0.0, -0.1, 0.0), Vector3(14.0, 0.2, 14.0))
	# Marco de puerta con abertura de 0.90 m en z = zona.z - 0.5: el jugador mira a través.
	_agregar_pared(zona + Vector3(-1.45, 1.5, -0.5), Vector3(2.0, 3.0, 0.16))
	_agregar_pared(zona + Vector3(1.45, 1.5, -0.5), Vector3(2.0, 3.0, 0.16))
	jugador.ubicar(Transform3D(Basis.IDENTITY, zona))
	_orientar_vista(jugador, 0.0, 0.0)
	await get_tree().physics_frame

	var balde: RigidBody3D = almacen.get_node("Objetos/Balde")
	assert_bool(agarre.pedir_agarrar(balde.get("datos"), balde)).is_true()
	await get_tree().physics_frame
	jugador.call("_acomodar_las_manos", DELTA)

	# Las poses amplias heredadas (flotando a la izquierda, arriba o lejos) quedan fuera de alcance.
	for pose_invalida: Vector3 in [
		Vector3(-0.65, 0.15, -1.25),
		Vector3(-0.20, -0.30, -0.60),
		Vector3(0.30, 0.05, -0.60),
		Vector3(0.30, -0.30, -0.75),
	]:
		(
			assert_bool(UtilDeLimpieza._esta_en_alcance_de_camara(pose_invalida, camara.near))
			. is_false()
		)

	# Forzamos una pose previa en el mundo flotando detrás del marco (fuera de alcance) e invocamos
	# directamente `_resguardar_pose_valida_del_util` para ejercer la rama de resguardo.
	var pose_lejana := Transform3D(
		balde.global_basis, camara.to_global(Vector3(-0.65, 0.15, -1.25))
	)
	balde.global_transform = pose_lejana
	jugador.set("_util_pose_valida", pose_lejana)
	jugador.set("_tiene_pose_valida_del_util", true)
	assert_bool(jugador.call("_util_cabe_todo", balde)).is_false()

	assert_bool(jugador.call("_resguardar_pose_valida_del_util", balde, DELTA)).is_true()
	_afirmar_util_en_alcance_y_valido(
		jugador, balde, "resguardo directo tras pose fuera de alcance"
	)
	var pose_guardada: Transform3D = jugador.get("_util_pose_valida")
	var pos_guardada_cam := camara.to_local(pose_guardada.origin)
	assert_bool(UtilDeLimpieza._esta_en_alcance_de_camara(pos_guardada_cam, camara.near)).is_true()
	assert_float(pos_guardada_cam.z).is_greater_equal(
		UtilDeLimpieza.LIMITE_PROFUNDIDAD_MAX - TOLERANCIA_ALCANCE
	)

	# Y en el paso siguiente `_acomodar_las_manos` mantiene pose y resguardo dentro del alcance.
	jugador.call("_acomodar_las_manos", DELTA)
	_afirmar_util_en_alcance_y_valido(jugador, balde, "recuperación tras pose fuera de alcance")
	_limpiar_manos(jugador)


func test_retroceso_tras_marco_vertical_limita_paso_sin_salto_al_pecho() -> void:
	var almacen := await _armar_almacen()
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	var camara: Camera3D = jugador.get("_camara")
	var agarre: Agarre = jugador.get("agarre")
	jugador.set_physics_process(false)
	jugador.set_process(false)

	var zona := Vector3(240.0, 0.0, 240.0)
	_agregar_pared(zona + Vector3(0.0, -0.1, 0.0), Vector3(14.0, 0.2, 14.0))
	# Marco vertical de z = -0.49 a -0.41 con abertura en x = [0.27, 0.72].
	_agregar_pared(zona + Vector3(-0.73, 1.5, -0.45), Vector3(2.0, 3.0, 0.08))
	_agregar_pared(zona + Vector3(1.72, 1.5, -0.45), Vector3(2.0, 3.0, 0.08))
	jugador.ubicar(Transform3D(Basis.IDENTITY, zona))
	_orientar_vista(jugador, 0.0, 0.0)
	await get_tree().physics_frame

	var balde: RigidBody3D = almacen.get_node("Objetos/Balde")
	assert_bool(agarre.pedir_agarrar(balde.get("datos"), balde)).is_true()
	await get_tree().physics_frame
	jugador.call("_acomodar_la_caja", DELTA)
	jugador.call("_acomodar_las_manos", DELTA)

	# Pose válida previa detrás del marco en (0.48, -0.30, -0.71), dentro de la caja real.
	var pos_previa_cam := Vector3(0.48, -0.30, -0.71)
	balde.global_transform = Transform3D(Basis.IDENTITY, camara.to_global(pos_previa_cam))
	balde.set("_pose_en_camara", pos_previa_cam)
	balde.set("_tiene_pose_en_mano", true)
	jugador.call("_guardar_pose_valida_del_util", balde)
	var antes := _afirmar_util_en_alcance_y_valido(jugador, balde, "pose previa detrás del marco")

	# Paso rápido del jugador (-0.080, 0, +0.016) en un cuadro a 60 Hz: debe limitar el paso en vez
	# de teletransportar el balde al pecho delante del tabique.
	var paso_rapido := Vector3(-0.080, 0.0, 0.016)
	_avanzar_fisica(jugador, paso_rapido / DELTA)
	assert_object(agarre.manos().sostenido()).is_not_null()
	var despues := _afirmar_util_en_alcance_y_valido(
		jugador, balde, "tras paso rápido detrás del marco"
	)
	var salto := despues.distance_to(antes)
	(
		assert_float(salto)
		. override_failure_message("El balde saltó detrás del marco al pecho: %.4f m" % salto)
		. is_less_equal(SALTO_MAXIMO_SALIDA)
	)
	assert_float(jugador.global_position.x).is_greater(zona.x + paso_rapido.x + 0.01)

	# La vía `_acomodar_util_en_vista_actual` con delta >= 0 tampoco debe aceptar un salto > 0.25 m.
	jugador.ubicar(Transform3D(Basis.IDENTITY, zona))
	_orientar_vista(jugador, 0.0, 0.0)
	balde.global_transform = Transform3D(Basis.IDENTITY, camara.to_global(pos_previa_cam))
	balde.set("_pose_en_camara", pos_previa_cam)
	balde.set("_tiene_pose_en_mano", true)
	jugador.call("_guardar_pose_valida_del_util", balde)
	jugador.global_position = zona + paso_rapido
	var acomodado: bool = jugador.call("_acomodar_util_en_vista_actual", DELTA)
	if acomodado:
		(
			assert_float(camara.to_local(balde.global_position).distance_to(pos_previa_cam))
			. is_less_equal(SALTO_MAXIMO_SALIDA)
		)
	else:
		assert_bool(acomodado).is_false()
	_limpiar_manos(jugador)


func test_asa_animada_del_balde_no_cruza_near_al_agarrar_junto_a_pared() -> void:
	var almacen := await _armar_almacen()
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	var camara: Camera3D = jugador.get("_camara")
	var agarre: Agarre = jugador.get("agarre")
	jugador.set_physics_process(false)
	jugador.set_process(false)

	var zona := Vector3(255.0, 0.0, 255.0)
	_agregar_pared(zona + Vector3(0.0, -0.1, 0.0), Vector3(12.0, 0.2, 12.0))
	# Pared a 0.62 m del jugador: al levantar el balde el asa gira de ±PI/2 a 0 junto al plano near.
	_agregar_pared(zona + Vector3(0.0, 1.5, -0.72), Vector3(6.0, 3.0, 0.2))
	jugador.ubicar(Transform3D(Basis.IDENTITY, zona))
	_orientar_vista(jugador, 0.0, 0.0)
	await get_tree().physics_frame

	var balde: RigidBody3D = almacen.get_node("Objetos/Balde")
	var manija: MeshInstance3D = balde.get("malla")
	assert_bool(agarre.pedir_agarrar(balde.get("datos"), balde)).is_true()
	await get_tree().physics_frame

	# Con el asa tumbada a ±PI/2 y en ángulos intermedios, ningún vértice deformado cruza near.
	for angulo: float in [PI / 2.0, -PI / 2.0, PI / 4.0, -PI / 4.0, 0.0]:
		manija.set("_angulo", angulo)
		for pitch: float in [
			0.0, deg_to_rad(-30.0), deg_to_rad(30.0), ReglasDelJugador.PITCH_MINIMO
		]:
			_orientar_vista(jugador, 0.0, pitch)
			var base := Basis.IDENTITY
			var d_near: float = balde.call("distancia_minima_de_camara", camara, base)
			balde.global_transform = Transform3D(base, camara.to_global(Vector3(0.0, 0.0, -d_near)))
			var max_z_deformado := _max_z_malla_en_camara(balde, camara)
			(
				assert_float(max_z_deformado)
				. override_failure_message(
					(
						"Asa del balde cruzó near (angulo=%.2f, pitch=%.2f): max_z=%.4f >= %.4f"
						% [angulo, pitch, max_z_deformado, -camara.near]
					)
				)
				. is_less(-camara.near)
			)
			assert_bool(balde.call("cabe_delante_de_la_camara", camara)).is_true()

	# A PI/2 y pitch 0, la distancia estática vieja (0.19450 + near + 0.005) debe ser rechazada.
	_orientar_vista(jugador, 0.0, 0.0)
	manija.set("_angulo", PI / 2.0)
	var z_estatico_viejo := -(camara.near + 0.19450 + UtilDeLimpieza.MARGEN_DELANTE_DE_CAMARA)
	balde.global_transform = Transform3D(
		Basis.IDENTITY, camara.to_global(Vector3(0.0, 0.0, z_estatico_viejo))
	)
	assert_bool(balde.call("cabe_delante_de_la_camara", camara)).is_false()

	# Durante el giro completo del asa al levantar el balde junto a la pared, 0 cruces de near.
	manija.set("_suspendido", false)
	manija.set("_angulo", PI / 2.0)
	manija.set("_desde", PI / 2.0)
	manija.set("_hasta", PI / 2.0)
	manija.set("_tiempo", 0.25)
	jugador.ubicar(Transform3D(Basis.IDENTITY, zona))
	_orientar_vista(jugador, 0.0, 0.0)
	jugador.call("_acomodar_la_caja", DELTA)
	jugador.call("_acomodar_las_manos", DELTA)
	for paso in 20:
		manija.call("_process", DELTA)
		_avanzar_fisica(jugador, Vector3(0.0, 0.0, -ReglasDelJugador.VELOCIDAD_DE_CAMINATA))
		_afirmar_util_en_alcance_y_valido(
			jugador, balde, "giro del asa junto a pared paso %d" % paso
		)
	_limpiar_manos(jugador)


func test_bordes_cubiculo_giro_360_pitch_extremo_examen_y_soltar_junto_a_pared() -> void:
	var almacen := await _armar_almacen()
	await _abrir_puertas_del_bano(almacen)
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	var agarre: Agarre = jugador.get("agarre")
	var examen: Examen = jugador.get("examen")
	jugador.set_physics_process(false)
	jugador.set_process(false)

	var mancha: Node3D = almacen.get_node("LimpiezaDelAlmacen/ManchaEnElPisoDelOtroInodoro")
	var punto_cubiculo := _punto_libre_cercano(
		jugador, Vector3(mancha.global_position.x, 0.09, mancha.global_position.z)
	)
	var zona_pared := Vector3(225.0, 0.0, 225.0)
	var piso_prueba := _agregar_pared(
		zona_pared + Vector3(0.0, -0.1, 0.0), Vector3(10.0, 0.2, 10.0)
	)
	var pared_prueba := _agregar_pared(
		zona_pared + Vector3(0.0, 1.5, -0.65), Vector3(6.0, 3.0, 0.2)
	)
	var cara_pared_z := zona_pared.z - 0.55

	for nombre: String in ["Balde", "JabonAzul"]:
		var util: RigidBody3D = almacen.get_node("Objetos/" + nombre)
		var pose_origen := util.global_transform
		jugador.ubicar(Transform3D(Basis.IDENTITY, punto_cubiculo))
		await get_tree().physics_frame
		assert_bool(agarre.pedir_agarrar(util.get("datos"), util)).is_true()
		await get_tree().physics_frame
		for pitch: float in [0.0, ReglasDelJugador.PITCH_MINIMO, ReglasDelJugador.PITCH_MAXIMO]:
			_orientar_vista(jugador, 0.0, pitch)
			jugador.call("_acomodar_la_caja", DELTA)
			jugador.call("_acomodar_las_manos", DELTA)
			for paso in range(1, 25):
				_orientar_vista(jugador, paso * deg_to_rad(15.0), pitch)
				jugador.call("_acomodar_la_caja", DELTA)
				jugador.call("_acomodar_las_manos", DELTA)
				_afirmar_util_en_alcance_y_valido(
					jugador, util, "%s cubiculo pitch=%.2f paso=%d" % [nombre, pitch, paso]
				)

		# Entrar y salir de Examen junto a una pared mantiene pose válida sin salto brusco.
		jugador.ubicar(Transform3D(Basis.IDENTITY, zona_pared))
		_orientar_vista(jugador, 0.0, 0.0)
		await get_tree().physics_frame
		jugador.call("_acomodar_la_caja", DELTA)
		jugador.call("_acomodar_las_manos", DELTA)
		assert_float(jugador.global_position.distance_to(zona_pared)).is_less(0.5)
		var antes_examen := _afirmar_util_en_alcance_y_valido(
			jugador, util, "%s antes de Examen" % nombre
		)
		assert_bool(examen.iniciar()).is_true()
		examen.terminar()
		var tras_examen := _afirmar_util_en_alcance_y_valido(
			jugador, util, "%s tras Examen" % nombre
		)
		(
			assert_float(tras_examen.distance_to(antes_examen))
			. override_failure_message(
				(
					"%s saltó al volver de Examen: %.4f m"
					% [nombre, tras_examen.distance_to(antes_examen)]
				)
			)
			. is_less_equal(SALTO_MAXIMO_SALIDA)
		)
		jugador.call("_acomodar_la_caja", DELTA)
		jugador.call("_acomodar_las_manos", DELTA)
		var post_examen := _afirmar_util_en_alcance_y_valido(
			jugador, util, "%s post-Examen paso" % nombre
		)
		assert_float(post_examen.distance_to(tras_examen)).is_less_equal(SALTO_MAXIMO_SALIDA)

		# Soltar junto a pared con piso despejado al costado suelta limpio y sin solapamiento.
		agarre.soltar(true)
		assert_object(agarre.manos().sostenido()).is_null()
		assert_bool(util.freeze).is_false()
		assert_float(util.global_position.z).is_greater(cara_pared_z)
		assert_float(util.global_position.y).is_greater_equal(zona_pared.y - 0.05)
		assert_float(util.global_position.distance_to(jugador.global_position)).is_less(2.0)
		var solape_lateral := _solapamiento_de_cuerpo(
			util, util.collision_mask, [util.get_rid(), piso_prueba.get_rid()]
		)
		(
			assert_str(solape_lateral)
			. override_failure_message(
				"%s soltado quedó solapado con pared o jugador: %s" % [nombre, solape_lateral]
			)
			. is_empty()
		)
		var solape_piso := _solapamiento_de_cuerpo(
			util, util.collision_mask, [util.get_rid()], ReglasDeLosObjetos.ROCE
		)
		(
			assert_str(solape_piso)
			. override_failure_message(
				"%s soltado penetró sólidos al soltar: %s" % [nombre, solape_piso]
			)
			. is_empty()
		)
		await get_tree().physics_frame
		assert_float(util.global_position.z).is_greater(cara_pared_z)
		assert_float(util.global_position.y).is_greater_equal(zona_pared.y - 0.05)
		var solape_fisica := _solapamiento_de_cuerpo(
			util, pared_prueba.collision_layer, [util.get_rid(), piso_prueba.get_rid()]
		)
		(
			assert_str(solape_fisica)
			. override_failure_message(
				"%s soltado penetró pared o jugador tras física: %s" % [nombre, solape_fisica]
			)
			. is_empty()
		)
		util.global_transform = pose_origen
		await get_tree().physics_frame


func _max_z_malla_directa_en_camara(parte: MeshInstance3D, camara: Camera3D) -> float:
	if parte == null or parte.mesh == null:
		return -INF
	var max_z := -INF
	for superficie in parte.mesh.get_surface_count():
		var arrays := parte.mesh.surface_get_arrays(superficie)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for v: Vector3 in vertices:
			max_z = maxf(max_z, camara.to_local(parte.to_global(v)).z)
	return max_z


func _max_z_conjunto_real_en_camara(util: RigidBody3D, camara: Camera3D) -> float:
	var max_z := _max_z_malla_en_camara(util, camara)
	var guardado: Node3D = util.get("_util_guardado")
	if guardado != null and "malla" in guardado:
		max_z = maxf(max_z, _max_z_malla_directa_en_camara(guardado.get("malla"), camara))
	return max_z


func _apuntar_hacia(jugador: CharacterBody3D, objetivo: Vector3) -> void:
	var camara: Camera3D = jugador.get("_camara")
	var dir := objetivo - camara.global_position
	var horiz := Vector2(dir.x, dir.z).length()
	var yaw := atan2(-dir.x, -dir.z)
	var pitch := clampf(
		atan2(dir.y, maxf(horiz, 0.0001)),
		ReglasDelJugador.PITCH_MINIMO,
		ReglasDelJugador.PITCH_MAXIMO
	)
	_orientar_vista(jugador, yaw, pitch)


func _clic_agarrar(jugador: CharacterBody3D) -> void:
	var evento := InputEventAction.new()
	evento.action = ReglasDeLosObjetos.ACCION_AGARRAR
	evento.pressed = true
	jugador.call("_unhandled_input", evento)


func _afirmar_balde_con_mopa_en_mano(
	jugador: CharacterBody3D, balde: RigidBody3D, mopa: RigidBody3D, etiqueta: String
) -> Vector3:
	var camara: Camera3D = jugador.get("_camara")
	var agarre: Agarre = jugador.get("agarre")
	(
		assert_object(agarre.cuerpo_sostenido())
		. override_failure_message("Agarre cancelado o soltado en %s" % etiqueta)
		. is_same(balde)
	)
	(
		assert_bool(balde.call("lleva_a", mopa))
		. override_failure_message("La mopa se desacopló del balde en %s" % etiqueta)
		. is_true()
	)
	(
		assert_bool(balde.call("esta_al_alcance", camara))
		. override_failure_message("Balde con mopa fuera de alcance en %s" % etiqueta)
		. is_true()
	)
	(
		assert_bool(balde.call("cabe_delante_de_la_camara", camara))
		. override_failure_message("Balde con mopa cruzó near en %s" % etiqueta)
		. is_true()
	)
	var max_z := _max_z_conjunto_real_en_camara(balde, camara)
	(
		assert_float(max_z)
		. override_failure_message(
			(
				"Balde+mopa tiene vértice detrás de near (%.4f >= %.4f) en %s"
				% [max_z, -camara.near, etiqueta]
			)
		)
		. is_less(-camara.near + 0.0005)
	)
	(
		assert_bool(jugador.call("_cabe_el_util", balde))
		. override_failure_message("Balde con mopa atravesó un sólido en %s" % etiqueta)
		. is_true()
	)
	assert_float(balde.global_basis.y.dot(Vector3.UP)).is_greater(0.999)
	var pos_cam := camara.to_local(balde.global_position)
	var vertical: Basis = balde.call("_base_vertical", camara)
	var d_near: float = balde.call("distancia_minima_de_camara", camara, vertical)
	var profundidad_max := UtilDeLimpieza._profundidad_maxima_de_camara(d_near)
	(
		assert_float(pos_cam.z)
		. override_failure_message(
			(
				"Balde con mopa fuera de profundidad dinamica (%.4f < %.4f) en %s"
				% [pos_cam.z, profundidad_max, etiqueta]
			)
		)
		. is_greater_equal(profundidad_max - TOLERANCIA_ALCANCE)
	)
	return pos_cam


func _restaurar_balde_con_mopa(
	jugador: CharacterBody3D, balde: RigidBody3D, pose: Transform3D
) -> void:
	_limpiar_manos(jugador)
	balde.global_transform = pose
	balde.linear_velocity = Vector3.ZERO
	balde.angular_velocity = Vector3.ZERO
	balde.call("sincronizar_contenido")


func _probar_agarre_desde_mira_en_cuartito(
	jugador: CharacterBody3D, balde: RigidBody3D, mopa: RigidBody3D
) -> void:
	var pose_cuartito := balde.global_transform
	var pos_balde := pose_cuartito.origin
	var probados := 0
	for offset: Vector3 in [
		Vector3(-0.65, 0.0, 0.0),
		Vector3(-0.75, 0.0, -0.35),
		Vector3(-1.05, 0.0, 0.0),
		Vector3(-0.90, 0.0, -0.45),
		Vector3(-0.90, 0.0, 0.45),
		Vector3(0.0, 0.0, -0.70),
		Vector3(0.0, 0.0, -0.95),
		Vector3(0.0, 0.0, 0.95),
		Vector3(0.95, 0.0, 0.0),
	]:
		var pie := Vector3(pos_balde.x + offset.x, 0.09, pos_balde.z + offset.z)
		if not _capsula_libre_en(jugador, pie):
			continue
		jugador.ubicar(Transform3D(Basis.IDENTITY, pie))
		_apuntar_hacia(jugador, pos_balde + offset.normalized() * 0.14)
		await get_tree().physics_frame
		jugador.call("_leer_la_mira")
		if jugador.enfocado() != balde:
			continue
		probados += 1
		_clic_agarrar(jugador)
		await get_tree().physics_frame
		for paso in 6:
			jugador.call("_acomodar_la_caja", DELTA)
			jugador.call("_acomodar_las_manos", DELTA)
			_afirmar_balde_con_mopa_en_mano(
				jugador, balde, mopa, "cuartito offset=%s paso=%d" % [offset, paso]
			)
		# Girar levemente y dar unos pasos en el cuartito sin soltar ni atravesar nada.
		var giro: Node3D = jugador.get("_giro")
		var yaw_base := giro.rotation.y
		for paso in 6:
			_orientar_vista(jugador, yaw_base + deg_to_rad(5.0 * paso), deg_to_rad(-25.0))
			_avanzar_fisica(jugador, Vector3.ZERO)
			_afirmar_balde_con_mopa_en_mano(
				jugador, balde, mopa, "cuartito giro offset=%s paso=%d" % [offset, paso]
			)
		_restaurar_balde_con_mopa(jugador, balde, pose_cuartito)
		await get_tree().physics_frame
	assert_int(probados).is_greater(0)


func _probar_cuatro_lados_y_pitches_con_mopa(
	jugador: CharacterBody3D, balde: RigidBody3D, mopa: RigidBody3D
) -> void:
	var camara: Camera3D = jugador.get("_camara")
	var zona := Vector3(270.0, 0.0, 270.0)
	_agregar_pared(zona + Vector3(0.0, -0.1, 0.0), Vector3(14.0, 0.2, 14.0))
	var pose_zona := Transform3D(Basis.IDENTITY, zona + Vector3(0.0, 0.16, 0.0))
	balde.global_transform = pose_zona
	balde.call("sincronizar_contenido")
	await get_tree().physics_frame

	# Agarrar desde los 4 lados alrededor del balde apuntando con la mira hacia abajo.
	for lado: Vector3 in [
		Vector3(0.0, 0.0, 0.95),
		Vector3(0.0, 0.0, -0.95),
		Vector3(0.95, 0.0, 0.0),
		Vector3(-0.95, 0.0, 0.0),
	]:
		jugador.ubicar(Transform3D(Basis.IDENTITY, zona + lado))
		var lateral := Vector3.UP.cross(lado).normalized()
		_apuntar_hacia(jugador, pose_zona.origin + lado.normalized() * 0.14 + lateral * 0.08)
		await get_tree().physics_frame
		jugador.call("_leer_la_mira")
		assert_object(jugador.enfocado()).is_same(balde)
		_clic_agarrar(jugador)
		await get_tree().physics_frame
		jugador.call("_acomodar_la_caja", DELTA)
		jugador.call("_acomodar_las_manos", DELTA)
		_afirmar_balde_con_mopa_en_mano(jugador, balde, mopa, "lado %s" % lado)
		_restaurar_balde_con_mopa(jugador, balde, pose_zona)
		await get_tree().physics_frame

	# Barrido de pitches de 0° a -75° tanto al agarrar como con ambos lados de la mopa.
	var agarre: Agarre = jugador.get("agarre")
	for lado_mopa: float in [-1.0, 1.0]:
		balde.set("_lado_de_la_mopa", lado_mopa)
		balde.call("sincronizar_contenido")
		for pitch_deg: float in [0.0, -15.0, -30.0, -35.0, -45.0, -55.0, -65.0, -75.0]:
			jugador.ubicar(Transform3D(Basis.IDENTITY, zona + Vector3(0.0, 0.0, 1.0)))
			_orientar_vista(jugador, 0.0, deg_to_rad(pitch_deg))
			await get_tree().physics_frame
			assert_bool(agarre.pedir_agarrar(balde.get("datos"), balde)).is_true()
			await get_tree().physics_frame
			jugador.call("_acomodar_la_caja", DELTA)
			jugador.call("_acomodar_las_manos", DELTA)
			var pos_cam := _afirmar_balde_con_mopa_en_mano(
				jugador, balde, mopa, "agarre lado=%.0f pitch=%.0f°" % [lado_mopa, pitch_deg]
			)
			if is_zero_approx(pitch_deg):
				assert_float(pos_cam.z).is_greater_equal(
					UtilDeLimpieza.LIMITE_PROFUNDIDAD_MAX - TOLERANCIA_ALCANCE
				)
			# Verificar proyección convexa de la mopa: sin inflación por esquinas AABB a 45°.
			var base_45 := Basis(Vector3.UP, deg_to_rad(45.0))
			var d_near: float = balde.call("distancia_minima_de_camara", camara, base_45)
			balde.global_transform = Transform3D(
				base_45, camara.to_global(Vector3(0.0, 0.0, -d_near))
			)
			balde.call("sincronizar_contenido")
			var max_z := _max_z_conjunto_real_en_camara(balde, camara)
			assert_float(max_z).is_less(-camara.near)
			var holgura := (-camara.near) - max_z
			(
				assert_float(holgura)
				. override_failure_message(
					(
						"Balde+mopa infla d_near en lado=%.0f pitch=%.0f°: holgura=%.4f m"
						% [lado_mopa, pitch_deg, holgura]
					)
				)
				. is_less(0.035)
			)
			_restaurar_balde_con_mopa(jugador, balde, pose_zona)
			await get_tree().physics_frame
	balde.set("_lado_de_la_mopa", -1.0)
	balde.call("sincronizar_contenido")

	# Barrido continuo 0° -> -75° -> 0° sosteniendo el balde con mopa: vuelve a z >= -0.72 en 0°.
	jugador.ubicar(Transform3D(Basis.IDENTITY, zona + Vector3(0.0, 0.0, 1.0)))
	_orientar_vista(jugador, 0.0, 0.0)
	await get_tree().physics_frame
	assert_bool(agarre.pedir_agarrar(balde.get("datos"), balde)).is_true()
	await get_tree().physics_frame
	jugador.call("_acomodar_la_caja", DELTA)
	jugador.call("_acomodar_las_manos", DELTA)
	var anterior := _afirmar_balde_con_mopa_en_mano(jugador, balde, mopa, "barrido inicio")
	for paso in range(1, 31):
		var t := float(paso) / 15.0 if paso <= 15 else float(30 - paso) / 15.0
		_orientar_vista(jugador, 0.0, deg_to_rad(-75.0 * t))
		_avanzar_fisica(jugador, Vector3.ZERO)
		var actual := _afirmar_balde_con_mopa_en_mano(
			jugador, balde, mopa, "barrido pitch paso %d" % paso
		)
		assert_float(actual.distance_to(anterior)).is_less_equal(SALTO_MAXIMO_SALIDA)
		anterior = actual
	assert_float(anterior.z).is_greater_equal(
		UtilDeLimpieza.LIMITE_PROFUNDIDAD_MAX - TOLERANCIA_ALCANCE
	)
	_restaurar_balde_con_mopa(jugador, balde, pose_zona)
	await get_tree().physics_frame


func _probar_entrar_y_salir_de_cubiculo_con_mopa(
	almacen: Node3D, jugador: CharacterBody3D, balde: RigidBody3D, mopa: RigidBody3D
) -> void:
	var agarre: Agarre = jugador.get("agarre")
	var inodoro: Node3D = almacen.get_node("Estructura/inodoro/StaticBody3D")
	var puerta: Node3D = almacen.get_node("Estructura/bano_puerta_1")
	var mancha: Node3D = almacen.get_node("LimpiezaDelAlmacen/ManchaEnElPisoDelOtroInodoro")
	var dentro := _punto_libre_cercano(
		jugador, Vector3(mancha.global_position.x, 0.09, mancha.global_position.z)
	)
	var dir_salida := Vector3(
		puerta.global_position.x - inodoro.global_position.x,
		0.0,
		puerta.global_position.z - inodoro.global_position.z
	)
	dir_salida = dir_salida.normalized()
	var afuera := _punto_libre_cercano(jugador, dentro + dir_salida * 1.45)
	var yaw_entrar := atan2(dir_salida.x, dir_salida.z)
	var vel := ReglasDelJugador.VELOCIDAD_DE_CAMINATA

	jugador.ubicar(Transform3D(Basis.IDENTITY, afuera))
	_orientar_vista(jugador, yaw_entrar, deg_to_rad(-18.0))
	await get_tree().physics_frame
	assert_bool(agarre.pedir_agarrar(balde.get("datos"), balde)).is_true()
	await get_tree().physics_frame
	jugador.call("_acomodar_la_caja", DELTA)
	jugador.call("_acomodar_las_manos", DELTA)

	# Entrar al cubículo llevando el balde con mopa adentro.
	var anterior := _afirmar_balde_con_mopa_en_mano(jugador, balde, mopa, "cubiculo entrada inicio")
	var inicio_entrada := jugador.global_position
	for paso in 45:
		_orientar_vista(jugador, yaw_entrar, deg_to_rad(-18.0))
		_avanzar_fisica(jugador, -dir_salida * vel)
		var actual := _afirmar_balde_con_mopa_en_mano(
			jugador, balde, mopa, "cubiculo entrada paso %d" % paso
		)
		assert_float(actual.distance_to(anterior)).is_less_equal(SALTO_MAXIMO_SALIDA)
		anterior = actual
	var avance_entrada := (jugador.global_position - inicio_entrada).dot(-dir_salida)
	assert_float(avance_entrada).is_greater(0.75)

	# Mirar hacia abajo adentro del cubículo y girar antes de salir.
	for pitch_deg: float in [-35.0, -55.0, -18.0]:
		_orientar_vista(jugador, yaw_entrar, deg_to_rad(pitch_deg))
		_avanzar_fisica(jugador, Vector3.ZERO)
		anterior = _afirmar_balde_con_mopa_en_mano(
			jugador, balde, mopa, "cubiculo pitch %.0f°" % pitch_deg
		)

	# Salir del cubículo retrocediendo y girando junto al marco.
	var inicio_salida := jugador.global_position
	for paso in 55:
		var giro_progreso := clampf(float(paso) / 40.0, 0.0, 1.0)
		_orientar_vista(jugador, yaw_entrar - deg_to_rad(45.0) * giro_progreso, deg_to_rad(-15.0))
		_avanzar_fisica(jugador, dir_salida * vel)
		var actual := _afirmar_balde_con_mopa_en_mano(
			jugador, balde, mopa, "cubiculo salida paso %d" % paso
		)
		assert_float(actual.distance_to(anterior)).is_less_equal(SALTO_MAXIMO_SALIDA)
		anterior = actual
	var avance_salida := (jugador.global_position - inicio_salida).dot(dir_salida)
	assert_float(avance_salida).is_greater(0.85)
	_limpiar_manos(jugador)


func test_agarrar_balde_con_mopa_en_cuartito_pitches_lados_y_cubiculo() -> void:
	var almacen := await _armar_almacen(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA - 1)
	await _abrir_puertas_del_bano(almacen)
	var jugador: CharacterBody3D = almacen.get_node("Jugador")
	jugador.set_physics_process(false)
	jugador.set_process(false)
	var balde: RigidBody3D = almacen.get_node("Objetos/Balde")
	var mopa: RigidBody3D = almacen.get_node("Objetos/Mopa")
	assert_bool(balde.call("lleva_a", mopa)).is_true()

	await _probar_agarre_desde_mira_en_cuartito(jugador, balde, mopa)
	await _probar_cuatro_lados_y_pitches_con_mopa(jugador, balde, mopa)
	await _probar_entrar_y_salir_de_cubiculo_con_mopa(almacen, jugador, balde, mopa)
