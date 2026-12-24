## Compatibilidad WebGL2 móvil del almacén: escala 3D en pantallas de alta densidad y materiales
## de paredes/cielorraso sin `detail_enabled` + `uv2_triplanar`.
extends GdUnitTestSuite

const ALMACEN := preload("res://src/escenas/almacen.tscn")
const AlmacenScript := preload("res://src/escenas/almacen.gd")
const SHADER_CON_VARIACION := preload("res://src/escenas/puestos/superficie_con_variacion.gdshader")


func test_escala_3d_en_escritorio_siempre_es_uno() -> void:
	assert_float(AlmacenScript.escala_3d_para_movil(false, 1.0)).is_equal(1.0)
	assert_float(AlmacenScript.escala_3d_para_movil(false, 2.5)).is_equal(1.0)


func test_escala_3d_en_movil_recorta_fillrate_con_piso_de_tres_cuartos() -> void:
	assert_float(AlmacenScript.escala_3d_para_movil(true, 1.0)).is_equal(1.0)
	assert_float(AlmacenScript.escala_3d_para_movil(true, 1.5)).is_equal(1.0)
	assert_float(AlmacenScript.escala_3d_para_movil(true, 2.0)).is_equal_approx(0.75, 0.001)
	assert_float(AlmacenScript.escala_3d_para_movil(true, 3.0)).is_equal_approx(0.75, 0.001)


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
