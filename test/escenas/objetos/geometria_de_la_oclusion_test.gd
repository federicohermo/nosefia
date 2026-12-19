## La geometría que la oclusión de contacto lee de una malla armada en juego, como la de la mopa y
## la del balde: se lee una vez por malla, porque en la web cada lectura espera a la GPU.
##
## Se cuentan las lecturas que hace cada instancia, no lo que dibuja la sombra: eso lo cubre
## `oclusion_de_contacto_test.gd`.
extends GdUnitTestSuite

const Oclusion := preload("res://src/escenas/objetos/oclusion_de_contacto.gd")

## Cuántos giros distintos se le dan al cuerpo: cada uno obliga a recalcular los grupos de apoyo.
const GIROS := 4

## Cuánto se gira el cuerpo en cada paso, en radianes.
const PASO_DEL_GIRO := 0.2

const LADO := 0.2


func _malla_armada() -> ArrayMesh:
	var cubo := BoxMesh.new()
	cubo.size = Vector3.ONE * LADO
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, cubo.get_mesh_arrays())
	return malla


func _malla_con_ruta() -> Mesh:
	return load("res://assets/models/producto_actroncito.res") as Mesh


func _cuerpo_con(malla_del_cuerpo: Mesh) -> RigidBody3D:
	var cuerpo: RigidBody3D = auto_free(RigidBody3D.new())
	cuerpo.freeze = true
	var malla := MeshInstance3D.new()
	malla.mesh = malla_del_cuerpo
	malla.set_surface_override_material(0, ShaderMaterial.new())
	cuerpo.add_child(malla)
	var oclusion: Node3D = Oclusion.new()
	var mallas: Array[MeshInstance3D] = [malla]
	oclusion.configurar(mallas)
	cuerpo.add_child(oclusion)
	add_child(cuerpo)
	cuerpo.global_position = Vector3.UP * LADO
	return cuerpo


func _oclusion_de(cuerpo: Node) -> Node3D:
	return cuerpo.get_child(1)


func _esperar_la_fisica() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame


## Gira el cuerpo `GIROS` veces, y cada giro vuelve a calcular los grupos de apoyo.
func _girar(cuerpo: Node3D) -> void:
	var oclusion := _oclusion_de(cuerpo)
	for paso in GIROS:
		var antes: int = oclusion.calculos_de_apoyo
		cuerpo.rotation.z += PASO_DEL_GIRO
		await _esperar_la_fisica()
		assert_int(oclusion.calculos_de_apoyo).is_greater(antes)


func test_una_malla_armada_se_lee_una_sola_vez_aunque_la_pose_cambie() -> void:
	var cuerpo := _cuerpo_con(_malla_armada())
	await _esperar_la_fisica()
	var oclusion := _oclusion_de(cuerpo)
	assert_int(oclusion.lecturas_de_geometria).is_equal(1)
	await _girar(cuerpo)
	assert_int(oclusion.lecturas_de_geometria).is_equal(1)


func test_una_malla_con_ruta_no_se_lee_en_la_instancia() -> void:
	var cuerpo := _cuerpo_con(_malla_con_ruta())
	await _esperar_la_fisica()
	await _girar(cuerpo)
	assert_int(_oclusion_de(cuerpo).lecturas_de_geometria).is_equal(0)


func test_otra_malla_en_el_lugar_de_la_anterior_se_lee() -> void:
	var cuerpo := _cuerpo_con(_malla_armada())
	await _esperar_la_fisica()
	var oclusion := _oclusion_de(cuerpo)
	var malla := cuerpo.get_child(0) as MeshInstance3D
	malla.mesh = _malla_armada()
	await _girar(cuerpo)
	assert_int(oclusion.lecturas_de_geometria).is_equal(2)
	await _girar(cuerpo)
	assert_int(oclusion.lecturas_de_geometria).is_equal(2)


func test_cada_instancia_lee_su_propia_malla_una_vez() -> void:
	var compartida := _malla_armada()
	var uno := _cuerpo_con(compartida)
	var otro := _cuerpo_con(compartida)
	otro.global_position += Vector3.RIGHT
	await _esperar_la_fisica()
	await _girar(uno)
	assert_int(_oclusion_de(uno).lecturas_de_geometria).is_equal(1)
	assert_int(_oclusion_de(otro).lecturas_de_geometria).is_equal(1)


func _soltar_un_cuerpo_con_malla_armada() -> WeakRef:
	var malla := _malla_armada()
	var cuerpo := _cuerpo_con(malla)
	await _esperar_la_fisica()
	await _girar(cuerpo)
	remove_child(cuerpo)
	cuerpo.free()
	return weakref(malla)


func test_liberar_el_cuerpo_no_deja_viva_su_malla() -> void:
	var referencia := await _soltar_un_cuerpo_con_malla_armada()
	await get_tree().process_frame
	assert_object(referencia.get_ref()).is_null()


func test_cambiar_la_malla_suelta_la_anterior() -> void:
	var cuerpo := _cuerpo_con(_malla_armada())
	var malla := cuerpo.get_child(0) as MeshInstance3D
	await _esperar_la_fisica()
	var anterior: WeakRef = weakref(malla.mesh)
	malla.mesh = _malla_armada()
	await _girar(cuerpo)
	assert_object(anterior.get_ref()).is_null()
