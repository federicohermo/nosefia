## El menú de inicio cuando la nube contesta: la pregunta de conflicto, cerrar la sesión y la copia
## del almacén. Los avisos de la nube se emiten a mano: fuera de la web el traductor no pide nada.
extends GdUnitTestSuite

const ESCENA_DEL_MENU := "res://src/escenas/menu_de_inicio.tscn"

var _ruta: String


func before_test() -> void:
	_ruta = create_temp_dir("menu_con_la_nube").path_join("partida.guardado")
	if FileAccess.file_exists(_ruta):
		DirAccess.remove_absolute(_ruta)


func after_test() -> void:
	var ajuste: AjusteDePreferencias = auto_free(AjusteDePreferencias.new())
	add_child(ajuste)
	ajuste.aplicar(Preferencias.new())


## El guardado de la escena apunta a una carpeta temporal antes de entrar al árbol.
func _menu(de_la_web: bool = false) -> Control:
	var menu: Control = auto_free(load(ESCENA_DEL_MENU).instantiate())
	(menu.get("_guardado") as Guardado).ruta = _ruta
	menu.set("_menu_de_la_web", de_la_web)
	add_child(menu)
	return menu


func _boton(menu: Control, texto: String) -> Button:
	for boton: Button in menu.find_children("*", "Button", true, false):
		if boton.text == texto:
			return boton
	return null


## Fuera de la web el menú no calienta ninguna copia: se le da una para preguntar si la usaría.
func _camino(menu: Control) -> EntradaAlAlmacen.Camino:
	if menu.get("_copia") == null:
		menu.set("_copia", auto_free(Node3D.new()))
	return menu.call("_camino_de_la_entrada")


func _esc() -> InputEventAction:
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	return esc


## El menú en medio de una comparación con la nube, antes de que ésta pregunte.
func _comparando() -> Control:
	var guardado := Guardado.new()
	guardado.ruta = _ruta
	guardado.escribir(PartidaSerializada.sanear({}))
	var menu := _menu()
	menu.set_process(false)
	(menu.get("_menu") as MenuDeInicio).sincronizando = true
	menu.call("_pintar_los_botones")
	return menu


## Como al abrir el juego con una decisión sin resolver: la nube pregunta con la cuenta cerrada.
func _preguntando() -> Control:
	var menu := _comparando()
	(menu.get("_nube") as TraductorDeLaNube).conflicto_planteado.emit(2, 5)
	return menu


func _cuenta(menu: Control) -> PantallaDeCuenta:
	return menu.get("_cuenta_pantalla")


func _marco(menu: Control) -> Control:
	return menu.get("_marco")


func _elegir_la_local(menu: Control) -> void:
	(_cuenta(menu).find_child("Local", true, false) as Button).pressed.emit()


func test_cerrar_la_sesion_cierra_la_pregunta_y_devuelve_el_menu() -> void:  # AC-CLD-024
	var menu := _preguntando()
	assert_bool(_boton(menu, "CONTINUAR").disabled).is_true()
	(menu.get("_nube") as TraductorDeLaNube).sesion_cerrada.emit()
	assert_bool(_cuenta(menu).visible).is_false()
	assert_bool(_marco(menu).visible).is_true()
	assert_bool(_boton(menu, "CONTINUAR").disabled).is_false()
	assert_bool(_boton(menu, "NUEVO JUEGO").disabled).is_false()


func test_esc_no_cierra_la_pregunta() -> void:  # AC-CLD-009
	var menu := _preguntando()
	get_viewport().push_input(_esc())
	assert_bool(_cuenta(menu).visible).is_true()
	assert_bool(_marco(menu).visible).is_false()


func test_resuelta_al_abrir_el_juego_vuelve_al_primer_boton_del_menu() -> void:  # AC-CLD-009
	var menu := _preguntando()
	var nube: TraductorDeLaNube = menu.get("_nube")
	assert_bool(_cuenta(menu).conflicto_resuelto.is_connected(nube.resolver_el_conflicto)).is_true()
	_elegir_la_local(menu)
	nube.sincronizado.emit()
	await await_millis(400)
	assert_bool(_cuenta(menu).visible).is_false()
	assert_bool(_marco(menu).visible).is_true()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(_boton(menu, "CONTINUAR"))


func test_resuelta_al_iniciar_sesion_queda_en_la_cuenta() -> void:  # AC-CLD-009
	var menu := _comparando()
	var nube: TraductorDeLaNube = menu.get("_nube")
	_marco(menu).hide()
	_cuenta(menu).abrir("jugador@correo.com", true)
	nube.conflicto_planteado.emit(2, 5)
	_elegir_la_local(menu)
	nube.sincronizado.emit()
	await await_millis(400)
	assert_bool(_cuenta(menu).visible).is_true()
	assert_bool(_marco(menu).visible).is_false()
	var foco := get_viewport().gui_get_focus_owner()
	assert_bool(_cuenta(menu).marco().is_ancestor_of(foco)).is_true()


func test_la_pregunta_cierra_lo_que_estuviera_abierto() -> void:  # AC-CLD-009
	for pedido: String in ["_abrir_los_logros", "_abrir_las_configuraciones"]:
		var menu := _comparando()
		menu.call(pedido)
		(menu.get("_nube") as TraductorDeLaNube).conflicto_planteado.emit(2, 5)
		assert_bool((menu.get("_logros_pantalla") as PantallaDeLogros).visible).is_false()
		assert_bool((menu.get("_configuraciones") as PantallaDeConfiguraciones).visible).is_false()
		assert_bool(_marco(menu).visible).is_false()
		assert_bool(_cuenta(menu).visible).is_true()


## Fuera de la web el traductor está inactivo, igual que con datos de prueba en la URL.
func test_sin_nube_la_cuenta_avisa_y_no_pide_el_email() -> void:  # AC-CLD-028
	var menu := _menu(true)
	_boton(menu, MenuDeInicio.TEXTO_DE_INICIAR_SESION).pressed.emit()
	var cuenta := _cuenta(menu)
	assert_str((cuenta.find_child("Mensaje", true, false) as Label).text).is_equal(
		PantallaDeCuenta.TEXTO_DE_LA_NUBE_DESACTIVADA
	)
	assert_bool((cuenta.find_child("Campo", true, false) as LineEdit).visible).is_false()
	assert_bool((cuenta.find_child("Principal", true, false) as Button).visible).is_false()


func test_unir_logros_al_sincronizar_invalida_la_copia() -> void:  # AC-CLD-011
	var menu := _menu()
	menu.set_process(false)
	var nube: TraductorDeLaNube = menu.get("_nube")
	assert_int(_camino(menu)).is_equal(EntradaAlAlmacen.Camino.LA_COPIA)
	nube.sincronizado.emit()
	assert_int(_camino(menu)).is_equal(EntradaAlAlmacen.Camino.LA_COPIA)
	var unidos := Logros.new()
	unidos.desbloquear(Logros.Logro.REBELDE)
	ArchivoDeLogros.new().escribir(unidos)
	nube.sincronizado.emit()
	assert_int(_camino(menu)).is_not_equal(EntradaAlAlmacen.Camino.LA_COPIA)


func _textos_de(contenedor: Node) -> Array[String]:
	var textos: Array[String] = []
	for boton: Button in contenedor.get_children():
		textos.append(boton.text)
	return textos


## La web se le avisa antes de entrar al árbol: los tests corren fuera de ella.
func _sin_encimarse(menu: Control) -> void:
	var columna: VBoxContainer = menu.get_node("Marco/Opciones")
	var fila: HBoxContainer = menu.get_node("Marco/Fila")
	var ultimo := (columna.get_children().back() as Button).get_global_rect()
	var abajo := (fila.get_child(0) as Button).get_global_rect()
	var pie := (menu.get_node("Marco/BarraInferior") as Control).get_global_rect()
	var titulo := (menu.get_node("Marco/Titulo") as Control).get_global_rect()
	var primero := (columna.get_child(0) as Button).get_global_rect()
	assert_float(titulo.end.y).is_less_equal(primero.position.y)
	assert_float(ultimo.end.y).is_less_equal(abajo.position.y)
	assert_float(abajo.end.y).is_less_equal(pie.position.y)
	var aviso: Label = menu.get("_aviso")
	for boton: Button in menu.get_node("Marco").find_children("*", "Button", true, false):
		assert_bool(aviso.get_global_rect().intersects(boton.get_global_rect())).is_false()
	assert_float(aviso.get_global_rect().end.y).is_less_equal(pie.position.y)


func test_en_la_web_la_sesion_sigue_la_columna_sin_encimarse() -> void:  # AC-SAV-053
	var menu := _menu(true)
	await await_idle_frame()
	var columna: VBoxContainer = menu.get_node("Marco/Opciones")
	var fila: HBoxContainer = menu.get_node("Marco/Fila")
	assert_array(_textos_de(columna)).is_equal(
		["CONTINUAR", "NUEVO JUEGO", "LOGROS", MenuDeInicio.TEXTO_DE_INICIAR_SESION]
	)
	assert_array(_textos_de(fila)).is_equal(["CONFIGURACIONES"])
	(menu.get("_aviso") as Label).visible = true
	await await_idle_frame()
	_sin_encimarse(menu)
	var grandes := Preferencias.new()
	grandes.poner(Preferencias.Campo.TEXTOS, Preferencias.maximo(Preferencias.Campo.TEXTOS))
	var ajuste: AjusteDePreferencias = auto_free(AjusteDePreferencias.new())
	add_child(ajuste)
	ajuste.aplicar(grandes)
	await await_idle_frame()
	await await_idle_frame()
	_sin_encimarse(menu)
