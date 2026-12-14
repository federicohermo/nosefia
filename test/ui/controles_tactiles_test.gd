## Dónde quedan los controles táctiles en cada pantalla, y lo que el subtítulo les deja libre.
extends "res://test/escenas/local_tactil.gd"

const PANTALLAS: Array[Vector2i] = [
	Vector2i(844, 390), Vector2i(390, 844), Vector2i(1180, 820), Vector2i(820, 1180)
]
const EN_LOS_BORDES: Array[StringName] = [
	ControlesTactiles.AGARRAR,
	ControlesTactiles.INTERACTUAR,
	ControlesTactiles.EXAMINAR,
	ControlesTactiles.AGACHARSE,
]
## El lado mínimo de un botón para un dedo, en puntos.
const LADO_PARA_UN_DEDO := 44.0


func test_los_controles_entran_en_cada_pantalla() -> void:  # AC-PLY-235
	await _abrir()
	var todos := EN_LOS_BORDES + [ControlesTactiles.SALIDA, ControlesTactiles.CELULAR]
	for tamano in PANTALLAS:
		get_window().size = tamano
		await _cuadros()
		var encuadre := Rect2(Vector2.ZERO, tamano)
		var centro := encuadre.get_center()
		var rects: Array[Rect2] = []
		for nombre: StringName in todos:
			var rect := _rect(_control(nombre))
			assert_bool(encuadre.encloses(rect)).is_true()
			for otro in rects:
				assert_bool(rect.intersects(otro)).is_false()
			rects.append(rect)
			var a_la_derecha := rect.get_center().x > centro.x
			var abajo := rect.get_center().y > centro.y
			var izquierdos := [ControlesTactiles.SALIDA]
			var de_arriba := [ControlesTactiles.SALIDA, ControlesTactiles.CELULAR]
			assert_bool(a_la_derecha).is_equal(nombre not in izquierdos)
			assert_bool(abajo).is_equal(nombre not in de_arriba)
			assert_float(rect.size.x).is_greater_equal(LADO_PARA_UN_DEDO)
		var interactuar := _rect(_control(ControlesTactiles.INTERACTUAR)).size.x
		for nombre: StringName in [
			ControlesTactiles.AGARRAR, ControlesTactiles.EXAMINAR, ControlesTactiles.AGACHARSE
		]:
			assert_float(interactuar).is_greater(_rect(_control(nombre)).size.x)
		var agarrar := _rect(_control(ControlesTactiles.AGARRAR)).size.x
		assert_float(interactuar / agarrar).is_equal_approx(
			ControlesTactiles.LADO_DE_INTERACTUAR / ControlesTactiles.LADO_DEL_BOTON, 0.001
		)


func test_agacharse_queda_al_alcance_del_pulgar() -> void:  # AC-PLY-262
	await _abrir()
	var telefonos: Array[Vector2i] = [Vector2i(390, 844), Vector2i(412, 915)]
	for tamano: Vector2i in PANTALLAS + telefonos:
		get_window().size = tamano
		await _cuadros()
		var agacharse := _rect(_control(ControlesTactiles.AGACHARSE))
		var donde := "%s en %s" % [agacharse, tamano]
		assert_float(agacharse.get_center().x).override_failure_message(donde).is_greater(
			tamano.x * 2.0 / 3.0
		)
		assert_float(agacharse.get_center().y).override_failure_message(donde).is_greater(
			tamano.y / 2.0
		)
		if tamano not in telefonos:
			continue
		var interactuar := _rect(_control(ControlesTactiles.INTERACTUAR))
		assert_float(agacharse.end.y).is_less_equal(interactuar.position.y)
		assert_float(agacharse.get_center().x).is_between(interactuar.position.x, interactuar.end.x)
		for nombre: StringName in [ControlesTactiles.AGARRAR, ControlesTactiles.EXAMINAR]:
			assert_float(_rect(_control(nombre)).end.x).is_less_equal(agacharse.position.x)


func test_los_avisos_no_tapan_el_boton_del_celular() -> void:  # AC-PLY-234
	await _abrir()
	var avisos: Control = _almacen.get_node("Interfaz/PilaDeNotificaciones/Marco")
	for tamano in PANTALLAS:
		get_window().size = tamano
		await _cuadros()
		var boton := _rect(_control(ControlesTactiles.CELULAR))
		assert_bool(avisos.get_global_rect().intersects(boton)).is_false()


func test_el_celular_se_dibuja_con_las_medidas_del_diseno() -> void:  # AC-PLY-235
	await _abrir()
	var icono: Control = _almacen.find_child("Redondel", true, false).get_parent()
	for tamano in PANTALLAS:
		get_window().size = tamano
		await _cuadros()
		var unidad := minf(tamano.x, tamano.y) / ControlesTactiles.LADO_CORTO_DEL_DISENO
		assert_float(_rect(icono).size.y).is_equal_approx(
			PantallaDelCelular.ALTO_DEL_ICONO_EN_EL_BOTON * unidad, 0.5
		)


func test_el_subtitulo_y_el_comprador_no_pisan_los_controles() -> void:  # AC-PLY-231
	await _abrir()
	var hud: Hud = _almacen.get_node("Interfaz/Hud")
	var largo := "una palabra tras otra ".repeat(8)
	for tamano: Vector2i in [APAISADO, TABLET_APAISADA, Vector2i(390, 844), Vector2i(360, 800)]:
		get_window().size = tamano
		await _cuadros()
		hud.mostrar_subtitulo(largo)
		await _cuadros()
		_no_pisa_los_controles(hud.get_node("Subtitulo"))
		hud.vaciar_subtitulo()
		hud.decir_comprador(largo)
		await _cuadros()
		var comprador: Control = hud.get_node("Comprador")
		assert_bool(comprador.visible).is_true()
		_no_pisa_los_controles(comprador)
		hud.vaciar_subtitulo()
	_no_dibujan_la_hora()


func _no_dibujan_la_hora() -> void:
	var hora := RegEx.create_from_string("[0-9]{1,2}:[0-9]{2}")
	var textos := _controles.find_children("*", "Label", true, false)
	assert_array(textos).is_not_empty()
	for texto: Label in textos:
		assert_object(hora.search(texto.text)).is_null()


## Ni los botones de abajo ni la franja de arriba, y se lee sin zoom.
func _no_pisa_los_controles(texto: Control) -> void:
	var rect := texto.get_global_rect()
	assert_bool(Rect2(Vector2.ZERO, get_window().size).encloses(rect)).is_true()
	for nombre: StringName in EN_LOS_BORDES:
		assert_bool(rect.intersects(_rect(_control(nombre)))).is_false()
	_afirmar_libre_la_franja([texto], "subtítulo %s" % get_window().size)
	_afirmar_legible(texto, "subtítulo %s" % get_window().size)


func test_con_la_persiana_cerrada_no_se_ve_ningun_control() -> void:  # AC-PLY-289
	await _abrir()
	var persiana: PersianaDeLaNoche = _almacen.get_node("Interfaz/PersianaDeLaNoche")
	var celular: PantallaDelCelular = _almacen.get_node("Interfaz/PantallaDelCelular")
	celular.mostrar_recordatorio(true)
	await _cuadros()
	assert_bool(_control(ControlesTactiles.SALIDA).is_visible_in_tree()).is_true()
	persiana.mostrar_baja()
	await _cuadros()
	_afirmar_sin_controles(celular)
	persiana.terminar()
	persiana.anunciar(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA)
	await _cuadros()
	_afirmar_sin_controles(celular)
	persiana.terminar()
	await _cuadros()
	assert_bool(_control(ControlesTactiles.SALIDA).is_visible_in_tree()).is_true()


func test_con_las_instrucciones_del_jefe_no_se_ve_ningun_control() -> void:  # AC-PLY-289
	await _abrir(M.TACTIL, Partida.desde({"jornada": ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA}))
	var instrucciones: PantallaDeInstrucciones = _almacen.get_node(
		"Interfaz/PantallaDeInstrucciones"
	)
	var celular: PantallaDelCelular = _almacen.get_node("Interfaz/PantallaDelCelular")
	_almacen.call("_entrar_a_la_jornada")
	await _cuadros()
	assert_bool(instrucciones.visible).is_true()
	_afirmar_sin_controles(celular)


func _afirmar_sin_controles(celular: PantallaDelCelular) -> void:
	var marco: Control = _controles.get_node("Marco")
	assert_bool(marco.get_child_count() > 0).is_true()
	for control: Control in marco.get_children():
		(
			assert_bool(control.is_visible_in_tree())
			. override_failure_message("%s se ve" % control.name)
			. is_false()
		)
	assert_bool(celular.recordatorio_a_la_vista).is_false()
