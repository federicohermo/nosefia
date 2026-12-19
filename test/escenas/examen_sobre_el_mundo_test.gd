extends GdUnitTestSuite

const JUGADOR := preload("res://src/escenas/jugador.tscn")
const ALMACEN := preload("res://src/escenas/almacen.tscn")
const BLOOM := preload("res://src/escenas/puestos/bloom_del_almacen.tscn")
const AperturaConLugar := preload("res://test/escenas/apertura_con_lugar.gd")


func test_capa_de_examen_y_camaras_tienen_cableado_y_owner_validos() -> void:
	var jugador: CharacterBody3D = auto_free(JUGADOR.instantiate())
	var bloom: CanvasLayer = auto_free(BLOOM.instantiate())
	add_child(jugador)
	var capa: CanvasLayer = jugador.get_node_or_null("CapaDeExamen")
	var contenedor: SubViewportContainer = jugador.get_node_or_null(
		"CapaDeExamen/ContenedorDeExamen"
	)
	var vista: SubViewport = jugador.get_node_or_null(
		"CapaDeExamen/ContenedorDeExamen/VistaDeExamen"
	)
	var camara_examen: Camera3D = jugador.get_node_or_null(
		"CapaDeExamen/ContenedorDeExamen/VistaDeExamen/CamaraDeExamen"
	)
	var camara: Camera3D = jugador.get_node("Giro/Camara")

	assert_object(capa).is_not_null()
	assert_object(contenedor).is_not_null()
	assert_object(vista).is_not_null()
	assert_object(camara_examen).is_not_null()
	assert_int(capa.layer).is_less(bloom.layer)
	assert_bool(contenedor.stretch).is_true()
	assert_bool(contenedor.visible).is_false()
	assert_int(contenedor.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	assert_float(contenedor.anchor_left).is_equal(0.0)
	assert_float(contenedor.anchor_top).is_equal(0.0)
	assert_float(contenedor.anchor_right).is_equal(1.0)
	assert_float(contenedor.anchor_bottom).is_equal(1.0)
	assert_bool(vista.transparent_bg).is_true()
	assert_bool(vista.own_world_3d).is_false()
	assert_int(vista.msaa_3d).is_equal(Viewport.MSAA_2X)
	assert_int(vista.render_target_update_mode).is_equal(SubViewport.UPDATE_DISABLED)
	assert_int(camara_examen.cull_mask).is_equal(Examen.CAPA_VISUAL)
	assert_int(camara_examen.physics_interpolation_mode).is_equal(
		Node.PHYSICS_INTERPOLATION_MODE_OFF
	)
	assert_bool(camara_examen.is_physics_interpolated()).is_false()
	assert_int(camara.cull_mask & Examen.CAPA_VISUAL).is_zero()
	assert_int(camara.cull_mask).is_equal(1048575 & ~Examen.CAPA_VISUAL)
	assert_object(capa.owner).is_same(jugador)
	assert_object(contenedor.owner).is_same(jugador)
	assert_object(vista.owner).is_same(jugador)
	assert_object(camara_examen.owner).is_same(jugador)
	assert_object(jugador.get_viewport().get_camera_3d()).is_same(camara)


func test_iniciar_y_terminar_activa_vista_sincroniza_camara_y_desactiva() -> void:
	var jugador: CharacterBody3D = auto_free(JUGADOR.instantiate())
	add_child(jugador)
	jugador.set_physics_process(false)
	var agarre: Agarre = jugador.get("agarre")
	var examen: Examen = jugador.get("examen")
	var camara: Camera3D = jugador.get_node("Giro/Camara")
	var contenedor: SubViewportContainer = jugador.get_node("CapaDeExamen/ContenedorDeExamen")
	var vista: SubViewport = jugador.get_node("CapaDeExamen/ContenedorDeExamen/VistaDeExamen")
	var camara_examen: Camera3D = jugador.get_node(
		"CapaDeExamen/ContenedorDeExamen/VistaDeExamen/CamaraDeExamen"
	)
	var objeto: RigidBody3D = auto_free(RigidBody3D.new())
	var malla: MeshInstance3D = MeshInstance3D.new()
	malla.layers = 3
	objeto.add_child(malla)
	add_child(objeto)
	var datos := ObjetoDelAlmacen.new()
	datos.id = &"objeto_prueba"
	datos.levantable = true
	assert_bool(agarre.pedir_agarrar(datos, objeto)).is_true()

	assert_bool(examen.iniciar()).is_true()
	assert_bool(contenedor.visible).is_true()
	assert_int(vista.render_target_update_mode).is_equal(SubViewport.UPDATE_ALWAYS)
	assert_int(malla.layers).is_equal(Examen.CAPA_VISUAL)
	assert_object(objeto.get_parent()).is_same(examen.punto_de_examen)

	camara.global_transform = Transform3D(Basis(Vector3.UP, 0.4), Vector3(1.0, 2.0, -3.0))
	camara.fov = 62.5
	camara.near = 0.08
	camara.far = 42.0
	camara.projection = Camera3D.PROJECTION_PERSPECTIVE
	jugador.call("_process", 0.016)

	assert_bool(camara_examen.global_transform.is_equal_approx(camara.global_transform)).is_true()
	assert_float(camara_examen.fov).is_equal_approx(camara.fov, 0.001)
	assert_float(camara_examen.near).is_equal_approx(camara.near, 0.001)
	assert_float(camara_examen.far).is_equal_approx(camara.far, 0.001)
	assert_int(camara_examen.projection).is_equal(camara.projection)
	assert_object(jugador.get_viewport().get_camera_3d()).is_same(camara)

	examen.terminar()
	assert_bool(contenedor.visible).is_false()
	assert_int(vista.render_target_update_mode).is_equal(SubViewport.UPDATE_DISABLED)
	assert_int(malla.layers).is_equal(3)


func test_arrastre_y_giro_siguen_rotando_el_objeto_examinado() -> void:
	var jugador: CharacterBody3D = auto_free(JUGADOR.instantiate())
	add_child(jugador)
	jugador.set_physics_process(false)
	var agarre: Agarre = jugador.get("agarre")
	var examen: Examen = jugador.get("examen")
	var objeto: RigidBody3D = auto_free(RigidBody3D.new())
	objeto.add_child(MeshInstance3D.new())
	add_child(objeto)
	var datos := ObjetoDelAlmacen.new()
	datos.id = &"girar"
	datos.levantable = true
	assert_bool(agarre.pedir_agarrar(datos, objeto)).is_true()
	assert_bool(examen.iniciar()).is_true()
	var antes: Basis = objeto.basis

	var arrastre := InputEventMouseMotion.new()
	arrastre.relative = Vector2(30.0, -15.0)
	arrastre.button_mask = MOUSE_BUTTON_MASK_LEFT
	jugador.call("_unhandled_input", arrastre)
	assert_bool(objeto.basis.is_equal_approx(antes)).is_false()

	var tras_arrastre: Basis = objeto.basis
	examen.girar(Vector2.RIGHT, 0.25)
	assert_bool(objeto.basis.is_equal_approx(tras_arrastre)).is_false()
	examen.terminar()


func test_examinar_mopa_balde_y_reiniciar_jornada_en_el_almacen() -> void:
	var almacen: Node3D = auto_free(ALMACEN.instantiate())
	add_child(almacen)
	AperturaConLugar.abrir_con_semilla(almacen)
	var jugador: CharacterBody3D = almacen.get("_jugador")
	jugador.set_physics_process(false)
	var agarre: Agarre = almacen.get("_agarre")
	var examen: Examen = jugador.get("examen")
	var hud: CanvasLayer = almacen.get("_hud")
	var bloom: CanvasLayer = almacen.get_node("Ambiente/Bloom")
	var capa: CanvasLayer = jugador.get_node("CapaDeExamen")
	var contenedor: SubViewportContainer = jugador.get_node("CapaDeExamen/ContenedorDeExamen")
	var vista: SubViewport = jugador.get_node("CapaDeExamen/ContenedorDeExamen/VistaDeExamen")
	assert_int(capa.layer).is_less(bloom.layer)
	assert_int(hud.layer).is_greater(capa.layer)
	var luces_interior: int = 0
	for luz: Node in almacen.find_children("LuzInterior", "Light3D", true, false):
		luces_interior += 1
		assert_int((luz as Light3D).light_cull_mask & Examen.CAPA_VISUAL).is_zero()
	assert_int(luces_interior).is_greater(0)

	await get_tree().process_frame
	await get_tree().process_frame
	var mopa: Node3D = _buscar_util(almacen, ReglasDeLaLimpieza.ID_DE_LA_MOPA)
	var balde: Node3D = _buscar_util(almacen, ReglasDeLaLimpieza.ID_DEL_BALDE)
	assert_object(mopa).is_not_null()
	assert_object(balde).is_not_null()

	_verificar_capas_al_examinar(agarre, examen, contenedor, vista, mopa, true)

	var carga_del_balde: MeshInstance3D = balde.get("carga")
	assert_object(carga_del_balde).is_not_null()
	carga_del_balde.call("llenar")
	var originales_balde: Dictionary = _registrar_visuales(balde)
	assert_bool(agarre.pedir_agarrar(balde.get("datos"), balde)).is_true()
	assert_bool(examen.iniciar()).is_true()
	assert_bool(contenedor.visible).is_true()
	assert_int(vista.render_target_update_mode).is_equal(SubViewport.UPDATE_ALWAYS)
	_afirmar_capas_durante_examen(originales_balde)

	almacen.call("_al_abrir_la_jornada", ReglasDeLaPartida.PRIMERA_JORNADA)
	assert_bool(examen.esta_examinando()).is_false()
	assert_bool(contenedor.visible).is_false()
	assert_int(vista.render_target_update_mode).is_equal(SubViewport.UPDATE_DISABLED)
	_afirmar_capas_restauradas(originales_balde)


func test_examinar_caja_del_deposito_y_jabon_restaura_capas() -> void:
	var almacen: Node3D = auto_free(ALMACEN.instantiate())
	add_child(almacen)
	AperturaConLugar.abrir_con_semilla(almacen)
	var jugador: CharacterBody3D = almacen.get("_jugador")
	jugador.set_physics_process(false)
	var agarre: Agarre = almacen.get("_agarre")
	var examen: Examen = jugador.get("examen")
	var contenedor: SubViewportContainer = jugador.get_node("CapaDeExamen/ContenedorDeExamen")
	var vista: SubViewport = jugador.get_node("CapaDeExamen/ContenedorDeExamen/VistaDeExamen")
	await get_tree().process_frame
	await get_tree().process_frame

	var jabon: Node3D = _buscar_util(almacen, &"jabon_amarillo")
	assert_object(jabon).is_not_null()
	_verificar_capas_al_examinar(agarre, examen, contenedor, vista, jabon, false)

	var caja: Node3D = _buscar_caja(almacen)
	assert_object(caja).is_not_null()
	_verificar_capas_al_examinar(agarre, examen, contenedor, vista, caja, false)


func _verificar_capas_al_examinar(
	agarre: Agarre,
	examen: Examen,
	contenedor: SubViewportContainer,
	vista: SubViewport,
	nodo: Node3D,
	rotar_vuelta: bool
) -> void:
	var originales: Dictionary = _registrar_visuales(nodo)
	assert_bool(agarre.pedir_agarrar(nodo.get("datos"), nodo)).is_true()
	assert_bool(examen.iniciar()).is_true()
	assert_bool(contenedor.visible).is_true()
	assert_int(vista.render_target_update_mode).is_equal(SubViewport.UPDATE_ALWAYS)
	_afirmar_capas_durante_examen(originales)
	if rotar_vuelta:
		for _paso: int in 4:
			examen.girar(Vector2.RIGHT, 0.5)
			examen.girar(Vector2.UP, 0.5)
		assert_object(nodo.get_parent()).is_same(examen.punto_de_examen)
		_afirmar_capas_durante_examen(originales)
	examen.terminar()
	assert_bool(contenedor.visible).is_false()
	assert_int(vista.render_target_update_mode).is_equal(SubViewport.UPDATE_DISABLED)
	_afirmar_capas_restauradas(originales)
	agarre.soltar(true)


func _registrar_visuales(raiz: Node3D) -> Dictionary:
	var propios: Dictionary = {}
	var ajenos: Dictionary = {}
	for visual: VisualInstance3D in raiz.find_children("*", "VisualInstance3D", true, false):
		var actual: Node = visual
		var es_propio := true
		while actual != raiz and actual is Node3D:
			if (actual as Node3D).top_level:
				es_propio = false
				break
			actual = actual.get_parent()
		if es_propio:
			propios[visual] = visual.layers
		else:
			ajenos[visual] = visual.layers
	return {"propios": propios, "ajenos": ajenos}


func _afirmar_capas_durante_examen(registro: Dictionary) -> void:
	var propios: Dictionary = registro["propios"]
	var ajenos: Dictionary = registro["ajenos"]
	assert_int(propios.size()).is_greater(0)
	for visual: VisualInstance3D in propios:
		assert_int(visual.layers).is_equal(Examen.CAPA_VISUAL)
	for visual: VisualInstance3D in ajenos:
		assert_int(visual.layers).is_equal(ajenos[visual])
		assert_int(visual.layers).is_not_equal(Examen.CAPA_VISUAL)


func _afirmar_capas_restauradas(registro: Dictionary) -> void:
	var propios: Dictionary = registro["propios"]
	var ajenos: Dictionary = registro["ajenos"]
	for visual: VisualInstance3D in propios:
		assert_int(visual.layers).is_equal(propios[visual])
	for visual: VisualInstance3D in ajenos:
		assert_int(visual.layers).is_equal(ajenos[visual])


func _buscar_util(almacen: Node3D, id: StringName) -> Node3D:
	for nodo: Node in almacen.find_children("*", "RigidBody3D", true, false):
		if "datos" in nodo:
			var datos: ObjetoDelAlmacen = nodo.get("datos") as ObjetoDelAlmacen
			if datos != null and datos.id == id:
				return nodo as Node3D
	return null


func _buscar_caja(almacen: Node3D) -> Node3D:
	for nodo: Node in almacen.find_children("*", "RigidBody3D", true, false):
		if "datos" in nodo and nodo.get("datos") is ObjetoDelAlmacen:
			var datos: ObjetoDelAlmacen = nodo.get("datos") as ObjetoDelAlmacen
			if datos != null and str(datos.id).begins_with("caja"):
				return nodo as Node3D
	return null
