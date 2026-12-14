## El menú pide el almacén apenas aparece, y «Nuevo juego» siempre pasa por la pantalla de carga.
##
## Ningún caso deja correr un cuadro con «Nuevo juego» elegido: con el almacén listo, el menú
## cambiaría la escena de la corrida de tests.
extends GdUnitTestSuite

const ESCENA_DEL_MENU := "res://src/escenas/menu_de_inicio.tscn"
const PANTALLA_DE_CARGA := "res://src/ui/interrupciones/pantalla_de_carga.tscn"
const MENU := preload("res://src/escenas/menu_de_inicio.gd")
## Lo que dura un cuadro a 60 por segundo.
const PRIMER_CUADRO := 1.0 / 60.0


func _menu() -> Control:
	var menu: Control = auto_free(load(ESCENA_DEL_MENU).instantiate())
	add_child(menu)
	return menu


func _carga_de(menu: Control) -> CargaEnSegundoPlano:
	return menu.find_children("*", "CargaEnSegundoPlano", true, false)[0]


func _pantallas_visibles(menu: Control) -> int:
	var visibles := 0
	for pantalla: PantallaDeCarga in menu.find_children("*", "PantallaDeCarga", true, false):
		if pantalla.visible:
			visibles += 1
	return visibles


func _elegir_nuevo_juego(menu: Control) -> void:
	menu.set_process(false)
	var ahora: Array[int] = [0]
	menu.set("_ahora", func() -> int: return ahora[0])
	var pedidos: PedidosDelMenu = menu.find_children("*", "PedidosDelMenu", true, false)[0]
	pedidos.elegir(MenuDeInicio.Opcion.NUEVO_JUEGO)
	if menu.get("_fundiendo"):
		assert_int(_pantallas_visibles(menu)).is_zero()
		ahora[0] = 300000
		menu.call("_process", 0.0)


func test_cada_menu_nuevo_pide_el_almacen() -> void:
	var primero := _menu()
	assert_bool(_carga_de(primero).is_processing()).is_true()
	remove_child(primero)
	assert_bool(_carga_de(_menu()).is_processing()).is_true()


func test_el_menu_arranca_sin_pantalla_de_carga() -> void:
	assert_int(_pantallas_visibles(_menu())).is_equal(0)


func test_doble_clic_mientras_carga_muestra_una_sola_pantalla() -> void:
	var menu := _menu()
	_elegir_nuevo_juego(menu)
	_elegir_nuevo_juego(menu)
	assert_int(_pantallas_visibles(menu)).is_equal(1)


func test_con_el_almacen_ya_cargado_nuevo_juego_tambien_muestra_la_pantalla() -> void:
	var menu := _menu()
	_carga_de(menu).lista.emit(PackedScene.new())
	_elegir_nuevo_juego(menu)
	assert_int(_pantallas_visibles(menu)).is_equal(1)


func test_si_la_carga_falla_vuelve_al_menu_y_nuevo_juego_pide_otra_vez() -> void:
	var menu := _menu()
	_elegir_nuevo_juego(menu)
	_carga_de(menu).fallo.emit()
	assert_int(_pantallas_visibles(menu)).is_equal(0)
	_elegir_nuevo_juego(menu)
	assert_int(_pantallas_visibles(menu)).is_equal(1)
	assert_bool(_carga_de(menu).is_processing()).is_true()


## Elige «Continuar» con el reloj y los cuadros bajo control del test, y devuelve la pantalla.
func _continuar(menu: Control, ahora: Array[int]) -> PantallaDeCarga:
	menu.set_process(false)
	menu.set("_ahora", func() -> int: return ahora[0])
	menu.call("entrar_al_almacen")
	return menu.get("_pantalla")


## El almacén leído y la copia ya armada debajo del menú, lista para entrar.
func _con_la_copia(menu: Control) -> void:
	menu.set("_almacen", PackedScene.new())
	menu.set("_copia", auto_free(Node3D.new()))


func test_con_la_lectura_a_medias_la_barra_arranca_en_cero() -> void:
	var menu := _menu()
	_carga_de(menu).set_process(false)
	_carga_de(menu).set("_progreso", 0.5)
	var pantalla := _continuar(menu, [0])
	menu.call("_process", PRIMER_CUADRO)
	assert_bool(pantalla.visible).is_true()
	assert_float(pantalla.progreso()).is_equal(0.0)


func test_con_el_almacen_leido_la_barra_arranca_en_cero() -> void:
	var menu := _menu()
	menu.set("_almacen", PackedScene.new())
	var pantalla := _continuar(menu, [0])
	menu.call("_process", PRIMER_CUADRO)
	assert_float(pantalla.progreso()).is_equal(0.0)


func test_con_la_copia_calentada_la_barra_arranca_en_cero() -> void:
	var menu := _menu()
	_con_la_copia(menu)
	var pantalla := _continuar(menu, [0])
	menu.call("_process", PRIMER_CUADRO)
	assert_bool(pantalla.visible).is_true()
	assert_float(pantalla.progreso()).is_equal(0.0)


func test_con_la_copia_calentandose_en_el_menu_la_barra_arranca_en_cero() -> void:
	var menu := _menu()
	_con_la_copia(menu)
	var pantalla := _continuar(menu, [0])
	menu.get("_calentamiento").avanzo.emit(0.6)
	assert_float(pantalla.progreso()).is_equal(0.0)


func test_lo_ya_calentado_sube_por_toda_la_barra_sin_saltos_ni_bajadas() -> void:
	var menu := _menu()
	_con_la_copia(menu)
	var ahora: Array[int] = [0]
	var pantalla := _continuar(menu, ahora)
	var calentamiento: CalentamientoDeShaders = menu.get("_calentamiento")
	var objetivo := 0.6
	var anterior := 0.0
	var paso := int(MENU.LLENADO_FINAL * 1000000.0 / MENU.CUADROS_DEL_LLENADO)
	for cuadro: int in MENU.CUADROS_DEL_LLENADO:
		calentamiento.avanzo.emit(objetivo)
		if cuadro == 0:
			assert_float(pantalla.progreso()).is_equal(0.0)
		assert_float(pantalla.progreso()).is_between(anterior, objetivo)
		assert_float(pantalla.progreso() - anterior).is_less(objetivo)
		anterior = pantalla.progreso()
		await await_idle_frame()
		ahora[0] += paso
	await await_idle_frame()
	ahora[0] += paso
	calentamiento.avanzo.emit(objetivo)
	assert_float(pantalla.progreso()).is_equal(objetivo)


func test_la_pantalla_de_carga_usa_el_tema_sin_estilos_propios() -> void:
	var texto := FileAccess.get_file_as_string(PANTALLA_DE_CARGA)
	assert_str(texto).contains("res://assets/ui/manada/tema.tres")
	assert_str(texto).not_contains("theme_override_")
