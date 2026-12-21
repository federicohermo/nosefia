extends GdUnitTestSuite

const CAPA_PERSONALIZADA_RAIZ := 6
const CAPA_PERSONALIZADA_HIJO := 5
const CAPA_PERSONALIZADA_OCULTA := 3
const CAPA_PERSONALIZADA_TOP_LEVEL := 9
const CAPA_PERSONALIZADA_SEGUNDA := 2


func test_iniciar_mueve_visuales_propios_a_capa_y_terminar_restaura() -> void:
	var contexto := _armar_examen()
	var examen: Examen = contexto["examen"]
	var agarre: Agarre = contexto["agarre"]
	var raiz: MeshInstance3D = auto_free(MeshInstance3D.new())
	raiz.layers = CAPA_PERSONALIZADA_RAIZ
	var hijo: MeshInstance3D = MeshInstance3D.new()
	hijo.layers = CAPA_PERSONALIZADA_HIJO
	raiz.add_child(hijo)
	var oculto: MeshInstance3D = MeshInstance3D.new()
	oculto.layers = CAPA_PERSONALIZADA_OCULTA
	oculto.visible = false
	raiz.add_child(oculto)
	var datos := _datos_de_prueba(&"caja_capas")
	assert_bool(agarre.pedir_agarrar(datos, raiz)).is_true()

	assert_bool(examen.iniciar()).is_true()
	assert_int(raiz.layers).is_equal(Examen.CAPA_VISUAL)
	assert_int(hijo.layers).is_equal(Examen.CAPA_VISUAL)
	assert_int(oculto.layers).is_equal(Examen.CAPA_VISUAL)

	examen.terminar()
	assert_int(raiz.layers).is_equal(CAPA_PERSONALIZADA_RAIZ)
	assert_int(hijo.layers).is_equal(CAPA_PERSONALIZADA_HIJO)
	assert_int(oculto.layers).is_equal(CAPA_PERSONALIZADA_OCULTA)


func test_nodos_top_level_y_sus_descendientes_no_entran_en_capa_de_examen() -> void:
	var contexto := _armar_examen()
	var examen: Examen = contexto["examen"]
	var agarre: Agarre = contexto["agarre"]
	var objeto: Node3D = auto_free(Node3D.new())
	var propia: MeshInstance3D = MeshInstance3D.new()
	propia.layers = 1
	objeto.add_child(propia)
	var gota_directa: MeshInstance3D = MeshInstance3D.new()
	gota_directa.top_level = true
	gota_directa.layers = CAPA_PERSONALIZADA_TOP_LEVEL
	objeto.add_child(gota_directa)
	var grupo_mundial: Node3D = Node3D.new()
	grupo_mundial.top_level = true
	var malla_mundial: MeshInstance3D = MeshInstance3D.new()
	malla_mundial.layers = CAPA_PERSONALIZADA_HIJO
	grupo_mundial.add_child(malla_mundial)
	objeto.add_child(grupo_mundial)
	assert_bool(agarre.pedir_agarrar(_datos_de_prueba(&"mopa_gotas"), objeto)).is_true()

	assert_bool(examen.iniciar()).is_true()
	assert_int(propia.layers).is_equal(Examen.CAPA_VISUAL)
	assert_int(gota_directa.layers).is_equal(CAPA_PERSONALIZADA_TOP_LEVEL)
	assert_int(malla_mundial.layers).is_equal(CAPA_PERSONALIZADA_HIJO)

	examen.terminar()
	assert_int(propia.layers).is_equal(1)
	assert_int(gota_directa.layers).is_equal(CAPA_PERSONALIZADA_TOP_LEVEL)
	assert_int(malla_mundial.layers).is_equal(CAPA_PERSONALIZADA_HIJO)


func test_abrir_y_cerrar_varias_veces_conserva_capas_de_cada_objeto() -> void:
	var contexto := _armar_examen()
	var examen: Examen = contexto["examen"]
	var agarre: Agarre = contexto["agarre"]
	var primero: Node3D = auto_free(Node3D.new())
	var malla_a: MeshInstance3D = MeshInstance3D.new()
	malla_a.layers = CAPA_PERSONALIZADA_HIJO
	primero.add_child(malla_a)
	assert_bool(agarre.pedir_agarrar(_datos_de_prueba(&"primero"), primero)).is_true()

	for _vuelta: int in 2:
		assert_bool(examen.iniciar()).is_true()
		assert_int(malla_a.layers).is_equal(Examen.CAPA_VISUAL)
		examen.terminar()
		assert_int(malla_a.layers).is_equal(CAPA_PERSONALIZADA_HIJO)

	agarre.soltar(true)
	var segundo: Node3D = auto_free(Node3D.new())
	var malla_b: MeshInstance3D = MeshInstance3D.new()
	malla_b.layers = CAPA_PERSONALIZADA_SEGUNDA
	segundo.add_child(malla_b)
	assert_bool(agarre.pedir_agarrar(_datos_de_prueba(&"segundo"), segundo)).is_true()
	assert_bool(examen.iniciar()).is_true()
	assert_int(malla_b.layers).is_equal(Examen.CAPA_VISUAL)
	assert_int(malla_a.layers).is_equal(CAPA_PERSONALIZADA_HIJO)
	examen.terminar()
	assert_int(malla_b.layers).is_equal(CAPA_PERSONALIZADA_SEGUNDA)


func test_terminar_tolera_visual_liberado_durante_el_examen() -> void:
	var contexto := _armar_examen()
	var examen: Examen = contexto["examen"]
	var agarre: Agarre = contexto["agarre"]
	var objeto: Node3D = auto_free(Node3D.new())
	var sobreviviente: MeshInstance3D = MeshInstance3D.new()
	sobreviviente.layers = CAPA_PERSONALIZADA_HIJO
	objeto.add_child(sobreviviente)
	var borrado: MeshInstance3D = MeshInstance3D.new()
	borrado.layers = CAPA_PERSONALIZADA_OCULTA
	objeto.add_child(borrado)
	var terminados: Array[int] = [0]
	examen.examen_terminado.connect(func() -> void: terminados[0] += 1)
	assert_bool(agarre.pedir_agarrar(_datos_de_prueba(&"parcial"), objeto)).is_true()
	assert_bool(examen.iniciar()).is_true()
	assert_int(sobreviviente.layers).is_equal(Examen.CAPA_VISUAL)
	borrado.free()

	examen.terminar()
	assert_int(sobreviviente.layers).is_equal(CAPA_PERSONALIZADA_HIJO)
	assert_int(terminados[0]).is_equal(1)


func test_terminar_sin_examen_no_cambia_capas_ni_emite_senal() -> void:
	var contexto := _armar_examen()
	var examen: Examen = contexto["examen"]
	var agarre: Agarre = contexto["agarre"]
	var objeto: Node3D = auto_free(Node3D.new())
	var malla: MeshInstance3D = MeshInstance3D.new()
	malla.layers = CAPA_PERSONALIZADA_HIJO
	objeto.add_child(malla)
	var terminados: Array[int] = [0]
	examen.examen_terminado.connect(func() -> void: terminados[0] += 1)
	assert_bool(agarre.pedir_agarrar(_datos_de_prueba(&"quieto"), objeto)).is_true()

	examen.terminar()
	assert_int(malla.layers).is_equal(CAPA_PERSONALIZADA_HIJO)
	assert_int(terminados[0]).is_equal(0)


func _armar_examen() -> Dictionary:
	var agarre: Agarre = auto_free(Agarre.new())
	agarre.punto_de_carga = auto_free(Node3D.new())
	agarre.punto_de_soltado = auto_free(Node3D.new())
	agarre.punto_de_respaldo = auto_free(Node3D.new())
	agarre.punto_de_producto = auto_free(Node3D.new())
	var examen: Examen = auto_free(Examen.new())
	examen.agarre = agarre
	examen.punto_de_examen = auto_free(Node3D.new())
	return {"agarre": agarre, "examen": examen}


func _datos_de_prueba(id: StringName) -> ObjetoDelAlmacen:
	var datos: ObjetoDelAlmacen = ObjetoDelAlmacen.new()
	datos.id = id
	datos.levantable = true
	return datos
