## La carga del menú cuenta el tiempo real con el reloj inyectado, cubre tanto la espera mínima
## como el tramo final BARRA_LLENA y entra al almacén una sola vez al volver.
extends GdUnitTestSuite

const ESCENA_DEL_MENU := "res://src/escenas/menu_de_inicio.tscn"
const Menu := preload("res://src/escenas/menu_de_inicio.gd")

var _escena_anterior: Node
var _creados: Array[Node] = []


class AlmacenDePrueba:
	extends Node3D
	var entradas: int = 0

	func empezar_partida_nueva() -> void:
		entradas += 1

	func retomar_la_partida() -> void:
		entradas += 1


func before_test() -> void:
	_escena_anterior = get_tree().current_scene
	_creados.clear()


func after_test() -> void:
	get_tree().current_scene = _escena_anterior
	for nodo: Node in _creados:
		if is_instance_valid(nodo):
			nodo.free()
	_creados.clear()


func _escena_vacia() -> PackedScene:
	var raiz := AlmacenDePrueba.new()
	var escena := PackedScene.new()
	escena.pack(raiz)
	raiz.free()
	return escena


func test_ausencia_cubre_espera_minima_y_barra_llena_con_una_sola_entrada() -> void:
	var menu: Control = load(ESCENA_DEL_MENU).instantiate()
	var reloj := [1000000]
	menu.set("_ahora", func() -> int: return reloj[0])
	add_child(menu)
	_creados.append(menu)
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
	var almacen: AlmacenDePrueba = null
	for hijo: Node in get_tree().root.get_children():
		if not hijos_antes.has(hijo):
			almacen = hijo as AlmacenDePrueba
			_creados.append(hijo)
	assert_object(almacen).is_not_null()
	var pantalla: PantallaDeCarga = menu.get("_pantalla")
	var cuadros := 0
	while pantalla.progreso() < 1.0 and cuadros < 120:
		reloj[0] += roundi(
			(Menu.LLENADO_FINAL / float(Menu.CUADROS_DEL_LLENADO) + 0.05) * 1000000.0
		)
		await get_tree().process_frame
		cuadros += 1
	assert_float(pantalla.progreso()).is_equal_approx(1.0, 1e-4)
	assert_int(almacen.entradas).is_zero()
	reloj[0] += roundi((Menu.BARRA_LLENA + 2.0) * 1000000.0)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(almacen.entradas).is_equal(1)
	assert_object(get_tree().current_scene).is_same(almacen)
