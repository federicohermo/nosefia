## Flujo observable de la fila ENTRADA y la pestaña TÁCTIL bloqueadas salvo `?debug_entrada=1`.
extends GdUnitTestSuite

const CONFIGURACIONES := "res://src/ui/interrupciones/pantalla_de_configuraciones.tscn"
const CONTROLES := "res://src/ui/interrupciones/pantalla_de_controles.tscn"
const M := ModoDeEntrada.Modo

var _ruta_pref_original := ""
var _ruta_pref_prueba := ""


func before_test() -> void:
	DetectorDeModoDeEntrada.olvidar()
	_ruta_pref_original = ArchivoDePreferencias.ruta_por_defecto
	_ruta_pref_prueba = "user://preferencias_test_1049_%d.datos" % Time.get_ticks_usec()
	ArchivoDePreferencias.ruta_por_defecto = _ruta_pref_prueba


func after_test() -> void:
	DetectorDeModoDeEntrada.olvidar()
	if FileAccess.file_exists(_ruta_pref_prueba):
		DirAccess.remove_absolute(_ruta_pref_prueba)
	ArchivoDePreferencias.ruta_por_defecto = _ruta_pref_original
	LienzoDelTelefono.restaurar_el_borde()


func _detector(busqueda: String = "") -> DetectorDeModoDeEntrada:
	var detector: DetectorDeModoDeEntrada = auto_free(DetectorDeModoDeEntrada.new())
	add_child(detector)
	if not busqueda.is_empty():
		detector.aplicar_la_prueba(PartidaDePrueba.desde_busqueda(busqueda))
	return detector


func _configuraciones(
	preferencias: Preferencias = Preferencias.new(), busqueda: String = ""
) -> Array:
	var detector := _detector(busqueda)
	var ajuste: AjusteDePreferencias = auto_free(AjusteDePreferencias.new())
	add_child(ajuste)
	ajuste.aplicar(preferencias)
	var pantalla: PantallaDeConfiguraciones = auto_free(load(CONFIGURACIONES).instantiate())
	add_child(pantalla)
	var cambios: Array[Preferencias] = []
	pantalla.preferencias_cambiadas.connect(
		func(nuevas: Preferencias) -> void:
			cambios.append(nuevas)
			ajuste.cambiar(nuevas)
	)
	pantalla.preparar(preferencias)
	pantalla.abrir()
	await await_idle_frame()
	return [pantalla, detector, cambios, ajuste]


func _fila_de_entrada(pantalla: PantallaDeConfiguraciones) -> Container:
	return pantalla.filas().back() as Container


func _botones_de_entrada(pantalla: PantallaDeConfiguraciones) -> Array[Button]:
	var botones: Array[Button] = []
	for hijo: Node in _fila_de_entrada(pantalla).get_children():
		if hijo is Button:
			botones.append(hijo as Button)
	return botones


func _texto_de_entrada(pantalla: PantallaDeConfiguraciones) -> String:
	var fila := _fila_de_entrada(pantalla)
	for hijo: Node in fila.get_children().slice(1):
		if hijo is Label:
			return (hijo as Label).text
	return ""


func _controles(busqueda: String = "", soporta_toques: bool = false) -> PantallaDeControles:
	_detector(busqueda)
	var pantalla: PantallaDeControles = auto_free(load(CONTROLES).instantiate())
	add_child(pantalla)
	pantalla.poner_soporte_tactil(soporta_toques)
	pantalla.preparar(AsignacionDeControles.new())
	pantalla.abrir()
	return pantalla


func _pestana_tactil(pantalla: PantallaDeControles) -> Button:
	var botones := pantalla.find_children("*", "Button", true, false)
	for nodo: Node in botones:
		var boton := nodo as Button
		for hijo: Node in boton.find_children("*", "Label", true, false):
			if (hijo as Label).text == PantallaDeControles.TEXTO_TACTIL:
				return boton
	return null


func _esperar_carga(max_cuadros: int = 10) -> void:
	var cuadros := 0
	while DetectorDeModoDeEntrada.cargando() and cuadros < max_cuadros:
		await await_idle_frame()
		cuadros += 1


func test_sin_debug_entrada_las_flechas_estan_deshabilitadas_y_no_escriben() -> void:  # AC-CFG-094
	var archivo := ArchivoDePreferencias.new()
	var pref := Preferencias.new()
	pref.poner_modo_de_entrada(M.TACTIL)
	archivo.escribir(pref)
	var antes := FileAccess.get_file_as_string(_ruta_pref_prueba)

	var armado := await _configuraciones(archivo.cargar())
	var pantalla: PantallaDeConfiguraciones = armado[0]
	var detector: DetectorDeModoDeEntrada = armado[1]
	var cambios: Array[Preferencias] = armado[2]
	var botones := _botones_de_entrada(pantalla)
	assert_int(botones.size()).is_equal(2)
	for boton: Button in botones:
		assert_bool(boton.disabled).is_true()
		boton.pressed.emit()
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_false()
	assert_str(_texto_de_entrada(pantalla)).is_equal(
		PantallaDeConfiguraciones.MODOS_DE_ENTRADA[M.TECLADO_Y_MOUSE]
	)
	assert_array(cambios).is_empty()
	assert_str(FileAccess.get_file_as_string(_ruta_pref_prueba)).is_equal(antes)

	var toque := InputEventScreenTouch.new()
	toque.pressed = true
	detector.atender(toque)
	toque.pressed = false
	detector.atender(toque)
	await _esperar_carga()
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()
	assert_str(_texto_de_entrada(pantalla)).is_equal(
		PantallaDeConfiguraciones.MODOS_DE_ENTRADA[M.TACTIL]
	)


func test_sin_debug_una_preferencia_fija_guardada_se_ignora_sin_reescribir() -> void:  # AC-CFG-095
	var archivo := ArchivoDePreferencias.new()
	for guardado: ModoDeEntrada.Modo in [M.TACTIL, M.TECLADO_Y_MOUSE]:
		DetectorDeModoDeEntrada.olvidar()
		var pref := Preferencias.new()
		pref.poner_modo_de_entrada(guardado)
		archivo.escribir(pref)
		var crudo_antes := FileAccess.get_file_as_string(_ruta_pref_prueba)

		var armado := await _configuraciones(archivo.cargar())
		var detector: DetectorDeModoDeEntrada = armado[1]
		assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_false()
		var toque := InputEventScreenTouch.new()
		toque.pressed = true
		detector.atender(toque)
		assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()
		toque.pressed = false
		detector.atender(toque)
		await _esperar_carga()
		var tecla := InputEventKey.new()
		tecla.physical_keycode = KEY_W
		tecla.pressed = true
		detector.atender(tecla)
		assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_false()
		assert_str(FileAccess.get_file_as_string(_ruta_pref_prueba)).is_equal(crudo_antes)
		assert_int(archivo.cargar().modo_de_entrada()).is_equal(guardado)
		(armado[0] as Node).queue_free()
		(armado[1] as Node).queue_free()
		(armado[3] as Node).queue_free()
		await await_idle_frame()


# AC-CFG-096
func test_sin_debug_y_sin_soporte_tactil_la_pestana_se_apaga_y_muestra_aviso() -> void:
	var pantalla := _controles("", false)
	var boton := _pestana_tactil(pantalla)
	assert_object(boton).is_not_null()
	assert_bool(boton.visible).is_true()
	assert_float(boton.modulate.a).is_equal_approx(
		PantallaDeControles.OPACIDAD_DE_LA_PESTANA_SIN_JOYSTICK, 1e-4
	)
	pantalla.elegir_pestana(DibujoDeDispositivo.Dispositivo.TACTIL)
	assert_bool(pantalla.pagina_tactil.visible).is_false()
	assert_bool(pantalla.aviso_sin_tactil_visible()).is_true()


# AC-CFG-097
func test_sin_debug_y_con_soporte_tactil_la_pestana_funciona_sin_toques_previos() -> void:
	var pantalla := _controles("", true)
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_false()
	var boton := _pestana_tactil(pantalla)
	assert_object(boton).is_not_null()
	assert_float(boton.modulate.a).is_equal_approx(1.0, 1e-4)
	pantalla.elegir_pestana(DibujoDeDispositivo.Dispositivo.TACTIL)
	assert_bool(pantalla.pagina_tactil.visible).is_true()
	assert_bool(pantalla.aviso_sin_tactil_visible()).is_false()


func test_con_debug_entrada_se_habilitan_entrada_y_pestana_tactil() -> void:  # AC-CFG-098
	var armado := await _configuraciones(Preferencias.new(), "?debug_entrada=1")
	var pantalla: PantallaDeConfiguraciones = armado[0]
	var botones := _botones_de_entrada(pantalla)
	assert_bool(botones[0].disabled).is_false()
	assert_bool(botones[1].disabled).is_false()
	botones[1].pressed.emit()
	assert_str(_texto_de_entrada(pantalla)).is_equal(
		PantallaDeConfiguraciones.MODOS_DE_ENTRADA[M.TACTIL]
	)
	assert_bool(pantalla.aviso_de_carga().visible).is_true()
	await _esperar_carga()
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()

	var controles := _controles("?debug_entrada=1", false)
	var boton := _pestana_tactil(controles)
	assert_float(boton.modulate.a).is_equal_approx(1.0, 1e-4)
	controles.elegir_pestana(DibujoDeDispositivo.Dispositivo.TACTIL)
	assert_bool(controles.pagina_tactil.visible).is_true()
	assert_bool(controles.aviso_sin_tactil_visible()).is_false()


func test_tactil_por_url_sin_debug_bloquea_entrada_y_respeta_soporte() -> void:  # AC-CFG-099
	var armado := await _configuraciones(Preferencias.new(), "?tactil=1")
	var pantalla: PantallaDeConfiguraciones = armado[0]
	var botones := _botones_de_entrada(pantalla)
	assert_bool(botones[0].disabled).is_true()
	assert_bool(botones[1].disabled).is_true()
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()
	assert_str(_texto_de_entrada(pantalla)).is_equal(
		PantallaDeConfiguraciones.MODOS_DE_ENTRADA[M.TACTIL]
	)

	var controles := _controles("?tactil=1", false)
	controles.elegir_pestana(DibujoDeDispositivo.Dispositivo.TACTIL)
	assert_bool(controles.pagina_tactil.visible).is_false()
	assert_bool(controles.aviso_sin_tactil_visible()).is_true()


func test_debug_entrada_junto_con_tactil_no_apaga_tactil() -> void:  # AC-CFG-099
	var armado := await _configuraciones(Preferencias.new(), "?debug_entrada=1&tactil=1")
	var pantalla: PantallaDeConfiguraciones = armado[0]
	await _esperar_carga()
	var botones := _botones_de_entrada(pantalla)
	assert_bool(botones[0].disabled).is_false()
	assert_bool(botones[1].disabled).is_false()
	botones[0].pressed.emit()
	assert_str(_texto_de_entrada(pantalla)).is_equal(
		PantallaDeConfiguraciones.MODOS_DE_ENTRADA[M.TECLADO_Y_MOUSE]
	)
	assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_true()
