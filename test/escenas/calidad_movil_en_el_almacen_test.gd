## Calidad 3D en Web del almacén: escala 3D por DPR y alto físico, recálculo al cambiar el tamaño
## del viewport, MSAA móvil y materiales livianos sin `detail_enabled` + `uv2_triplanar`.
extends GdUnitTestSuite

const ALMACEN := preload("res://src/escenas/almacen.tscn")
const AlmacenScript := preload("res://src/escenas/almacen.gd")
const SHADER_CON_VARIACION := preload("res://src/escenas/puestos/superficie_con_variacion.gdshader")


func test_escala_3d_en_1080p_y_menores_hasta_150_por_ciento_es_uno() -> void:
	assert_float(AlmacenScript.escala_3d_en_web(1.0, 1080)).is_equal(1.0)
	assert_float(AlmacenScript.escala_3d_en_web(1.25, 1080)).is_equal(1.0)
	assert_float(AlmacenScript.escala_3d_en_web(1.5, 1080)).is_equal(1.0)
	# Ventanas menores a 1080p nunca hacen supersampling por encima de 1.0.
	assert_float(AlmacenScript.escala_3d_en_web(1.0, 720)).is_equal(1.0)


func test_escala_3d_en_1440p_y_4k_acota_al_equivalente_de_1080p() -> void:
	assert_float(AlmacenScript.escala_3d_en_web(1.0, 1440)).is_equal_approx(0.75, 0.001)
	assert_float(AlmacenScript.escala_3d_en_web(1.25, 1440)).is_equal_approx(0.75, 0.001)
	assert_float(AlmacenScript.escala_3d_en_web(1.5, 1440)).is_equal_approx(0.75, 0.001)

	assert_float(AlmacenScript.escala_3d_en_web(1.0, 2160)).is_equal_approx(0.5, 0.001)
	assert_float(AlmacenScript.escala_3d_en_web(1.5, 2160)).is_equal_approx(0.5, 0.001)
	assert_float(AlmacenScript.escala_3d_en_web(2.0, 2160)).is_equal_approx(0.5, 0.001)

	# 5K y 8K respetan el piso de 0.5 para no degradar la nitidez 3D en exceso.
	assert_float(AlmacenScript.escala_3d_en_web(1.0, 2880)).is_equal_approx(0.5, 0.001)
	assert_float(AlmacenScript.escala_3d_en_web(2.0, 4320)).is_equal_approx(0.5, 0.001)


func test_escala_3d_en_hidpi_y_moviles_fhd_plus_conserva_piso_de_tres_cuartos() -> void:
	assert_float(AlmacenScript.escala_3d_en_web(1.75, 1080)).is_equal_approx(1.5 / 1.75, 0.001)
	assert_float(AlmacenScript.escala_3d_en_web(2.0, 1080)).is_equal_approx(0.75, 0.001)
	assert_float(AlmacenScript.escala_3d_en_web(3.0, 1080)).is_equal_approx(0.75, 0.001)
	assert_float(AlmacenScript.escala_3d_en_web(2.0, 900)).is_equal_approx(0.75, 0.001)
	assert_float(AlmacenScript.escala_3d_en_web(3.0, 720)).is_equal_approx(0.75, 0.001)


func test_escala_3d_ante_valores_no_positivos_o_nan_devuelve_rango_seguro() -> void:
	assert_float(AlmacenScript.escala_3d_en_web(0.0, 1080)).is_equal(1.0)
	assert_float(AlmacenScript.escala_3d_en_web(-2.0, 1080)).is_equal(1.0)
	assert_float(AlmacenScript.escala_3d_en_web(NAN, 1080)).is_equal(1.0)
	assert_float(AlmacenScript.escala_3d_en_web(NAN, 2160)).is_equal_approx(0.5, 0.001)
	assert_float(AlmacenScript.escala_3d_en_web(1.0, 0)).is_equal(1.0)
	assert_float(AlmacenScript.escala_3d_en_web(1.0, -480)).is_equal(1.0)
	assert_float(AlmacenScript.escala_3d_en_web(2.0, 0)).is_equal_approx(0.75, 0.001)


func test_calidad_en_vista_recalcula_al_cambiar_tamano_y_preserva_msaa_en_escritorio() -> void:
	var vista: SubViewport = auto_free(SubViewport.new())
	vista.msaa_3d = Viewport.MSAA_2X
	vista.size = Vector2i(1920, 1080)
	add_child(vista)

	var dpr_actual: Array[float] = [1.0]
	var invocaciones: Array[int] = [0]
	var al_redimensionar: Callable = func() -> void:
		invocaciones[0] += 1
		AlmacenScript._aplicar_escala_3d_a_vista(vista, dpr_actual[0])

	AlmacenScript._configurar_calidad_en_vista(vista, false, al_redimensionar)
	assert_int(vista.msaa_3d).is_equal(Viewport.MSAA_2X)
	assert_float(vista.scaling_3d_scale).is_equal_approx(1.0, 0.001)
	assert_int(invocaciones[0]).is_equal(1)

	# Configurar dos veces no duplica la conexión a `size_changed`.
	AlmacenScript._configurar_calidad_en_vista(vista, false, al_redimensionar)
	assert_int(invocaciones[0]).is_equal(2)

	vista.size = Vector2i(2560, 1440)
	await get_tree().process_frame
	assert_int(invocaciones[0]).is_equal(3)
	assert_float(vista.scaling_3d_scale).is_equal_approx(0.75, 0.001)

	vista.size = Vector2i(3840, 2160)
	await get_tree().process_frame
	assert_int(invocaciones[0]).is_equal(4)
	assert_float(vista.scaling_3d_scale).is_equal_approx(0.5, 0.001)

	# Al mover la ventana a otro monitor con mayor DPR se recalcula con ambos datos actuales.
	dpr_actual[0] = 2.0
	vista.size = Vector2i(1920, 1080)
	await get_tree().process_frame
	assert_int(invocaciones[0]).is_equal(5)
	assert_float(vista.scaling_3d_scale).is_equal_approx(0.75, 0.001)


func test_calidad_en_vista_desactiva_msaa_en_movil_y_aplica_escala() -> void:
	var vista: SubViewport = auto_free(SubViewport.new())
	vista.msaa_3d = Viewport.MSAA_2X
	vista.size = Vector2i(1920, 1080)
	add_child(vista)

	var al_redimensionar: Callable = func() -> void:
		AlmacenScript._aplicar_escala_3d_a_vista(vista, 2.0)

	AlmacenScript._configurar_calidad_en_vista(vista, true, al_redimensionar)
	assert_int(vista.msaa_3d).is_equal(Viewport.MSAA_DISABLED)
	assert_float(vista.scaling_3d_scale).is_equal_approx(0.75, 0.001)


func test_fuera_de_web_el_almacen_no_conecta_size_changed_para_escala_3d() -> void:
	assert_bool(OS.has_feature("web")).is_false()
	var almacen: Node3D = auto_free(ALMACEN.instantiate())
	add_child(almacen)
	await get_tree().process_frame
	var vista: Viewport = almacen.get_viewport()
	assert_object(vista).is_not_null()
	(
		assert_bool(vista.size_changed.is_connected(Callable(almacen, "_aplicar_escala_3d_en_web")))
		. is_false()
	)


func test_paredes_y_cielorraso_usan_shader_liviano_sin_detail_triplanar() -> void:
	var almacen: Node3D = auto_free(ALMACEN.instantiate())
	add_child(almacen)
	await get_tree().process_frame
	var edificio := almacen.get_node("Estructura/almacen") as MeshInstance3D
	var encontrados: Dictionary[String, Material] = {}
	for superficie: int in edificio.mesh.get_surface_count():
		var material: Material = edificio.get_active_material(superficie)
		if material != null and material.resource_name != "":
			encontrados[material.resource_name] = material

	for nombre: String in ["local_pared_pintada", "local_cielorraso"]:
		assert_bool(encontrados.has(nombre)).is_true()
		var mat := encontrados[nombre] as ShaderMaterial
		assert_object(mat).is_not_null()
		assert_object(mat.shader).is_same(SHADER_CON_VARIACION)

	assert_bool(encontrados.has("bano_pared_clara")).is_true()
	var bano := encontrados["bano_pared_clara"] as BaseMaterial3D
	assert_object(bano).is_not_null()
	assert_bool(bano.detail_enabled).is_false()
	assert_bool(bano.uv2_triplanar).is_false()
