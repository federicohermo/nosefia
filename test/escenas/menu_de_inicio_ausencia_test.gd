## La espera mínima de la pantalla de carga en el menú cuenta el tiempo real con el reloj de pared
## inyectado, conserva el máximo progreso y muestra el aviso en la web.
extends GdUnitTestSuite

const ESCENA_DEL_MENU := "res://src/escenas/menu_de_inicio.tscn"
const ESCENA_DE_CARGA := preload("res://src/ui/interrupciones/pantalla_de_carga.tscn")


func _escena_vacia() -> PackedScene:
	var raiz := Node3D.new()
	var escena := PackedScene.new()
	escena.pack(raiz)
	raiz.free()
	return escena


func _crear_pantalla(en_web: bool) -> PantallaDeCarga:
	var pantalla: PantallaDeCarga = auto_free(ESCENA_DE_CARGA.instantiate())
	pantalla.set("_en_la_web", en_web)
	add_child(pantalla)
	pantalla.mostrar()
	return pantalla


func test_ausencia_mayor_al_minimo_cumple_la_espera_con_delta_cero() -> void:
	var menu: Control = auto_free(load(ESCENA_DEL_MENU).instantiate())
	var reloj := [1000000]
	menu.set("_ahora", func() -> int: return reloj[0])
	add_child(menu)
	await get_tree().process_frame
	menu.set_process(false)
	var hijos_antes := get_tree().root.get_children()
	menu.set("_almacen", _escena_vacia())
	menu.call("_preparar_la_entrada")
	var espera: EsperaDeLaCarga = menu.get("_espera")
	assert_object(espera).is_not_null()
	assert_bool(espera.puede_entrar()).is_false()
	reloj[0] += roundi((EsperaDeLaCarga.MINIMO + 2.0) * 1000000.0)
	menu._process(0.0)
	assert_bool(espera.puede_entrar()).is_true()
	assert_object(menu.get("_espera")).is_null()
	var calentamiento: CalentamientoDeShaders = menu.get("_calentamiento")
	calentamiento.set_process(false)
	for hijo: Node in get_tree().root.get_children():
		if not hijos_antes.has(hijo):
			hijo.free()


func test_pantalla_de_carga_no_retrocede_la_barra() -> void:
	var pantalla := _crear_pantalla(false)
	pantalla.pintar(0.65)
	pantalla.pintar(0.2)
	assert_float(pantalla.progreso()).is_equal_approx(0.65, 1e-6)
	pantalla.pintar(0.9)
	assert_float(pantalla.progreso()).is_equal_approx(0.9, 1e-6)


func test_pantalla_de_carga_muestra_aviso_de_segundo_plano_en_la_web() -> void:
	var pantalla := _crear_pantalla(true)
	var aviso: Label = pantalla.get("_aviso_segundo_plano")
	assert_object(aviso).is_not_null()
	assert_bool(aviso.visible).is_true()
	assert_str(aviso.text).is_not_empty()


func test_pantalla_de_carga_oculta_aviso_de_segundo_plano_fuera_de_la_web() -> void:
	var pantalla := _crear_pantalla(false)
	var aviso: Label = pantalla.get("_aviso_segundo_plano")
	assert_object(aviso).is_not_null()
	assert_bool(aviso.visible).is_false()
