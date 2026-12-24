extends GdUnitTestSuite

const ALMACEN := preload("res://src/escenas/almacen.tscn")
const PANTALLA_DE_CONTROLES := preload("res://src/ui/interrupciones/pantalla_de_controles.tscn")
const SuperficieLiquida := preload("res://src/escenas/objetos/superficie_liquida.gd")


func test_dos_almacenes_comparten_modelos_formas_y_casilleros() -> void:
	var primero: Node3D = auto_free(ALMACEN.instantiate())
	var segundo: Node3D = auto_free(ALMACEN.instantiate())
	add_child(primero)
	add_child(segundo)
	await get_tree().physics_frame

	var repo_a: Node3D = primero.get("_reposicion_manual")
	var repo_b: Node3D = segundo.get("_reposicion_manual")
	var modelos_a: Array = repo_a.get("_modelos")
	var modelos_b: Array = repo_b.get("_modelos")
	var formas_a: Array = repo_a.get("_formas")
	var formas_b: Array = repo_b.get("_formas")

	assert_int(modelos_a.size()).is_greater(0)
	assert_int(modelos_a.size()).is_equal(modelos_b.size())
	assert_int(formas_a.size()).is_equal(modelos_a.size())
	assert_int(formas_b.size()).is_equal(formas_a.size())

	for indice in modelos_a.size():
		assert_object(modelos_a[indice]).is_same(modelos_b[indice])
		assert_object(formas_a[indice]).is_same(formas_b[indice])
	assert_object(repo_a.get("_modelo_vencido")).is_same(repo_b.get("_modelo_vencido"))

	var filas_verificadas := 0
	for fila: Array in repo_a.get("_casilleros"):
		if fila.size() < 2:
			continue
		filas_verificadas += 1
		var forma_base := _forma_de_zona(fila[0])
		assert_object(forma_base).is_not_null()
		for indice in range(1, fila.size()):
			assert_object(_forma_de_zona(fila[indice])).is_same(forma_base)
	assert_int(filas_verificadas).is_greater(0)


func test_manchas_de_igual_radio_comparten_malla_en_reposo() -> void:
	var primera := _crear_mancha_oculta(0.25)
	var segunda := _crear_mancha_oculta(0.25)
	add_child(primera)
	add_child(segunda)

	assert_object(primera.mesh).is_not_null()
	assert_object(primera.mesh).is_same(segunda.mesh)


func test_recursos_estaticos_de_dominio_se_reutilizan_entre_consultas() -> void:
	var sonidos := TablaDeSonidos.desde_disco()
	assert_object(sonidos).is_not_null()
	assert_object(TablaDeSonidos.desde_disco()).is_same(sonidos)

	var caso := CasoDeInvestigacion.de_la_partida()
	assert_object(caso).is_not_null()
	assert_object(CasoDeInvestigacion.de_la_partida()).is_same(caso)

	for interlocutor: Conversacion.Interlocutor in Conversacion.ARCHIVOS.keys():
		var conversacion := Conversacion.de(interlocutor)
		assert_object(conversacion).is_not_null()
		assert_object(Conversacion.de(interlocutor)).is_same(conversacion)


func test_pantalla_de_controles_y_selector_difieren_su_construccion_hasta_abrirse() -> void:
	var pantalla: CanvasLayer = auto_free(PANTALLA_DE_CONTROLES.instantiate())
	add_child(pantalla)
	assert_bool(pantalla.get("_construido")).is_false()
	pantalla.call("abrir")
	assert_bool(pantalla.get("_construido")).is_true()

	var contenedor: Control = auto_free(Control.new())
	add_child(contenedor)
	var selector: SelectorDeRenglon = auto_free(SelectorDeRenglon.new())
	selector.armar(Catalogo.todos())
	contenedor.add_child(selector)
	assert_bool(selector.get("_lista_poblada")).is_false()

	var cabecera: Button = selector.get("_cabecera")
	cabecera.pressed.emit()
	assert_bool(selector.get("_lista_poblada")).is_true()

	var items: VBoxContainer = selector.get("_items")
	var primero := items.get_child(SelectorDeRenglon.PRIMER_PRODUCTO) as Button
	var segundo := items.get_child(SelectorDeRenglon.PRIMER_PRODUCTO + 1) as Button
	assert_object(primero.get_theme_stylebox("normal")).is_same(
		segundo.get_theme_stylebox("normal")
	)


func _crear_mancha_oculta(radio: float) -> MeshInstance3D:
	var mancha: MeshInstance3D = auto_free(SuperficieLiquida.new())
	mancha.set("en_balde", false)
	mancha.visible = false
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = radio
	mancha.mesh = cilindro
	return mancha


func _forma_de_zona(zona: Node) -> Shape3D:
	for hijo in zona.get_children():
		if hijo is CollisionShape3D:
			return (hijo as CollisionShape3D).shape
	return null
