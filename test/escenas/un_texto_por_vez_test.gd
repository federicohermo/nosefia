extends GdUnitTestSuite

const TinYTia := preload("res://test/escenas/tin_y_tia.gd")
const RelojDePrueba := preload("res://test/reloj_de_prueba.gd")
const M := ModoDeEntrada.Modo

var _almacenes: Array[Node3D] = []
var _ventana_original := Vector2i(1280, 720)
var _ruta_guardado_original := ""


func before_test() -> void:
	_ventana_original = get_window().size
	_ruta_guardado_original = Guardado.ruta_por_defecto


func after_test() -> void:
	get_tree().paused = false
	var detector := DetectorDeModoDeEntrada.new()
	add_child(detector)
	detector.preferir(M.TECLADO_Y_MOUSE)
	detector.free()
	LienzoDelTelefono.restaurar_el_borde()
	get_window().size = _ventana_original
	for almacen in _almacenes:
		almacen.get_node("Servicios/AudioDelAlmacen/Reproductor").silenciar()
		almacen.queue_free()
	_almacenes.clear()
	for _cuadro in 4:
		await get_tree().process_frame
	if Guardado.ruta_por_defecto != _ruta_guardado_original:
		Guardado.new().borrar()
		Guardado.ruta_por_defecto = _ruta_guardado_original


func _abrir(con_guardado: bool = false) -> Node3D:
	var almacen: Node3D = load("res://src/escenas/almacen.tscn").instantiate()
	if not con_guardado:
		almacen.set(
			"_partida", Partida.desde({"jornada": ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA})
		)
	almacen.set("compradores_de_la_apertura", TinYTia.en_cualquier_jornada)
	_almacenes.append(almacen)
	add_child(almacen)
	almacen.get_node("Jugador").set_physics_process(false)
	almacen.get_node("Servicios/RelojDelTurno").set_process(false)
	if con_guardado:
		(almacen.get_node("Interfaz/PersianaDeLaNoche") as PersianaDeLaNoche).terminar()
	for _cuadro in 5 if con_guardado else 3:
		await get_tree().physics_frame
	return almacen


func _con_comprador(almacen: Node3D, entradas: Array[String] = ["Inicial"]) -> Atencion:
	var atenciones: Ventanilla = almacen.get("_atenciones")
	RelojDePrueba.avanzar_hasta(almacen.get("_reloj"), Vector2i(20, 30))
	var comprador := atenciones.atencion().comprador()
	var guion := DialogosDeCompradores.new()
	guion.tin = PackedStringArray(entradas)
	guion.despedida_tin = PackedStringArray(["Despedida 1", "Despedida 2"])
	comprador.dialogos = guion
	return atenciones.atencion()


func _pulsar(almacen: Node3D) -> void:
	var puesto: Node3D = almacen.get_node("Estructura/Ventanilla")
	if puesto.get("_abierta"):
		var evento := InputEventAction.new()
		evento.action = ReglasDeLosObjetos.ACCION_AGARRAR
		evento.pressed = true
		puesto.call("_input", evento)
	else:
		puesto.get_node("Comprador/Objetivo").call("accionar")


func _entregar_productos_sin_ticket(almacen: Node3D, atendida: Atencion) -> Ticket:
	var agarre: Agarre = almacen.get("_agarre")
	agarre.soltar(true)
	var productos: Array[Producto] = []
	for producto in atendida.comprador().pedido().productos():
		almacen.get("_reposicion_manual").retirar(producto.id)
		_pulsar(almacen)
		productos.append(producto)
	return Ticket.new(productos)


func _avanzar_subtitulo(almacen: Node3D, segundos: float) -> void:
	var hud: Hud = almacen.get("_hud")
	hud.call("_process", segundos)
	almacen.call("_process", segundos)


func _letra_en_pantalla(texto: RichTextLabel) -> float:
	var escala := texto.get_global_transform_with_canvas().get_scale().y
	return texto.get_theme_font_size(&"normal_font_size") * escala


func _cuadros(cantidad: int = 4) -> void:
	for _cuadro in cantidad:
		await get_tree().process_frame


func _esperar_dialogo(panel: PanelDeLaVentanilla) -> void:
	panel.call("_ajustar_al_viewport")
	panel.call("_acomodar_dialogo")
	await _cuadros(4)


func _usar_modo(modo: M) -> void:
	var detector := DetectorDeModoDeEntrada.new()
	add_child(detector)
	detector.preferir(modo)
	detector.free()


func test_la_despedida_vacia_el_texto_de_entrega_en_el_mismo_cuadro() -> void:  # AC-CTR-190
	var almacen := await _abrir()
	var atendida := _con_comprador(almacen)
	var puesto: Node3D = almacen.get_node("Estructura/Ventanilla")
	var hud: Hud = almacen.get("_hud")
	var comprador: Control = hud.get("_comprador")
	var subtitulo: Label = hud.get("_subtitulo")
	_pulsar(almacen)
	_pulsar(almacen)
	assert_bool(puesto.get("_abierta")).is_false()
	var ticket := _entregar_productos_sin_ticket(almacen, atendida)
	assert_bool(hud.hay_subtitulo()).is_true()
	assert_bool(comprador.visible).is_true()
	var texto_entrega := (hud.get("_texto_del_comprador") as RichTextLabel).text
	assert_str(texto_entrega).is_not_empty()
	# Llevar el texto de entrega al desvanecido antes de completar la compra.
	_avanzar_subtitulo(almacen, Subtitulo.duracion(texto_entrega) + Subtitulo.DESVANECIDO * 0.5)
	assert_bool(hud.hay_subtitulo()).is_true()
	var objeto_ticket: ObjetoAgarrable = (
		load("res://src/escenas/objetos/objeto_agarrable.tscn").instantiate()
	)
	objeto_ticket.datos = ticket
	almacen.add_child(objeto_ticket)
	assert_bool((almacen.get("_agarre") as Agarre).pedir_agarrar(ticket, objeto_ticket)).is_true()
	_pulsar(almacen)
	assert_bool(puesto.get("_abierta")).is_true()
	assert_bool(hud.hay_subtitulo()).is_false()
	assert_bool(comprador.visible).is_false()
	assert_str(subtitulo.text).is_empty()
	_pulsar(almacen)
	_pulsar(almacen)
	assert_bool(puesto.get("_abierta")).is_false()
	assert_bool(hud.hay_subtitulo()).is_false()


func test_un_pensamiento_visible_se_vacia_al_abrir_la_inicial_y_no_vuelve() -> void:  # AC-SUB-054
	var almacen := await _abrir()
	_con_comprador(almacen)
	var puesto: Node3D = almacen.get_node("Estructura/Ventanilla")
	var hud: Hud = almacen.get("_hud")
	var subtitulo: Label = hud.get("_subtitulo")
	almacen.call("_pensar", "Pensamiento previo.")
	assert_bool(hud.hay_subtitulo()).is_true()
	assert_str(subtitulo.text).is_not_empty()
	_pulsar(almacen)
	assert_bool(puesto.get("_abierta")).is_true()
	assert_bool(hud.hay_subtitulo()).is_false()
	assert_str(subtitulo.text).is_empty()
	_pulsar(almacen)
	assert_bool(puesto.get("_abierta")).is_false()
	assert_bool(hud.hay_subtitulo()).is_false()


func test_al_avanzar_el_dialogo_sigue_siendo_el_unico_texto() -> void:  # AC-CTR-191
	var almacen := await _abrir()
	_con_comprador(almacen, ["Entrada 1", "Entrada 2", "Entrada 3"])
	var puesto: Node3D = almacen.get_node("Estructura/Ventanilla")
	var hud: Hud = almacen.get("_hud")
	var subtitulo: Label = hud.get("_subtitulo")
	var comprador: Control = hud.get("_comprador")
	almacen.call("_pensar", "Previo.")
	_pulsar(almacen)
	for _paso in 2:
		assert_bool(puesto.get("_abierta")).is_true()
		assert_bool(hud.hay_subtitulo()).is_false()
		assert_str(subtitulo.text).is_empty()
		assert_bool(comprador.visible).is_false()
		_pulsar(almacen)
	assert_bool(puesto.get("_abierta")).is_true()
	assert_bool(hud.hay_subtitulo()).is_false()
	_pulsar(almacen)
	assert_bool(puesto.get("_abierta")).is_false()


func test_pensamientos_con_ventanilla_se_encolan_fifo_con_duplicados() -> void:  # AC-SUB-055
	var almacen := await _abrir()
	_con_comprador(almacen)
	var puesto: Node3D = almacen.get_node("Estructura/Ventanilla")
	var hud: Hud = almacen.get("_hud")
	var subtitulo: Label = hud.get("_subtitulo")
	var primero := "Primero en la cola."
	var segundo := "Segundo en la cola."
	_pulsar(almacen)
	assert_bool(puesto.get("_abierta")).is_true()
	almacen.call("_pensar", primero)
	almacen.call("_pensar", segundo)
	almacen.call("_pensar", primero)
	assert_bool(hud.hay_subtitulo()).is_false()
	_pulsar(almacen)
	assert_bool(puesto.get("_abierta")).is_false()
	assert_str(subtitulo.text).is_equal(primero)
	_avanzar_subtitulo(almacen, Subtitulo.duracion(primero) + Subtitulo.DESVANECIDO)
	assert_str(subtitulo.text).is_equal(segundo)
	_avanzar_subtitulo(almacen, Subtitulo.duracion(segundo) + Subtitulo.DESVANECIDO)
	assert_str(subtitulo.text).is_equal(primero)
	_avanzar_subtitulo(almacen, Subtitulo.duracion(primero) + Subtitulo.DESVANECIDO)
	assert_bool(hud.hay_subtitulo()).is_false()


func test_cola_se_reproduce_por_vencimiento_turno_y_pausa() -> void:  # AC-SUB-056
	var almacen := await _abrir()
	_con_comprador(almacen)
	var puesto: Node3D = almacen.get_node("Estructura/Ventanilla")
	var hud: Hud = almacen.get("_hud")
	var subtitulo: Label = hud.get("_subtitulo")
	var reloj: RelojDelTurno = almacen.get("_reloj")
	var primero := "Primero."
	var segundo := "Segundo."
	_pulsar(almacen)
	almacen.call("_pensar", primero)
	almacen.call("_pensar", segundo)
	# Vencimiento del comprador con la ventanilla abierta.
	RelojDePrueba.avanzar_hasta(reloj, Vector2i(23, 0))
	assert_bool(puesto.get("_abierta")).is_false()
	assert_str(subtitulo.text).is_equal(primero)
	# Durante el desvanecido, el segundo no pisa al primero.
	_avanzar_subtitulo(almacen, Subtitulo.duracion(primero) + Subtitulo.DESVANECIDO * 0.5)
	assert_str(subtitulo.text).is_equal(primero)
	# Con pausa abierta, el HUD está oculto y no corre la cola.
	hud.pausar(true)
	assert_bool(hud.visible).is_false()
	get_tree().paused = true
	almacen.call("_process", 10.0)
	assert_str(subtitulo.text).is_equal(primero)
	get_tree().paused = false
	hud.pausar(false)
	assert_bool(hud.visible).is_true()
	_avanzar_subtitulo(almacen, Subtitulo.DESVANECIDO)
	assert_str(subtitulo.text).is_equal(segundo)
	_avanzar_subtitulo(almacen, Subtitulo.duracion(segundo) + Subtitulo.DESVANECIDO)
	assert_bool(hud.hay_subtitulo()).is_false()
	# Cierre del turno con la ventanilla abierta.
	RelojDePrueba.avanzar_hasta(reloj, Vector2i(23, 30))
	_pulsar(almacen)
	assert_bool(puesto.get("_abierta")).is_true()
	almacen.call("_pensar", primero)
	puesto.call("_al_cerrar_el_turno", 0)
	assert_bool(puesto.get("_abierta")).is_false()
	assert_str(subtitulo.text).is_equal(primero)


func test_un_pensamiento_nuevo_durante_la_cola_va_al_final() -> void:  # AC-SUB-057
	var almacen := await _abrir()
	_con_comprador(almacen)
	var hud: Hud = almacen.get("_hud")
	var subtitulo: Label = hud.get("_subtitulo")
	var primero := "Uno."
	var segundo := "Dos."
	var tercero := "Tres."
	_pulsar(almacen)
	almacen.call("_pensar", primero)
	_pulsar(almacen)
	assert_str(subtitulo.text).is_equal(primero)
	almacen.call("_pensar", segundo)
	assert_str(subtitulo.text).is_equal(primero)
	_avanzar_subtitulo(almacen, Subtitulo.duracion(primero) + Subtitulo.DESVANECIDO)
	assert_str(subtitulo.text).is_equal(segundo)
	almacen.call("_pensar", tercero)
	assert_str(subtitulo.text).is_equal(segundo)
	_avanzar_subtitulo(almacen, Subtitulo.duracion(segundo) + Subtitulo.DESVANECIDO)
	assert_str(subtitulo.text).is_equal(tercero)
	_avanzar_subtitulo(almacen, Subtitulo.duracion(tercero) + Subtitulo.DESVANECIDO)
	assert_bool(hud.hay_subtitulo()).is_false()


func test_la_cola_se_vacia_al_cerrar_jornada_y_al_abrir_la_siguiente() -> void:  # AC-SUB-058
	var almacen := await _abrir()
	_con_comprador(almacen)
	var hud: Hud = almacen.get("_hud")
	var subtitulo: Label = hud.get("_subtitulo")
	var puesto: Node3D = almacen.get_node("Estructura/Ventanilla")
	_pulsar(almacen)
	almacen.call("_pensar", "Encolado.")
	almacen.call("_al_cerrar_la_jornada", ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA, 0)
	puesto.call("cerrar")
	assert_bool(hud.hay_subtitulo()).is_false()
	assert_array(almacen.get("_cola_de_pensamientos")).is_empty()
	_pulsar(almacen)
	almacen.call("_pensar", "Otro encolado.")
	almacen.call("_al_abrir_la_jornada", ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA)
	assert_bool(hud.hay_subtitulo()).is_false()
	assert_str(subtitulo.text).is_empty()
	assert_array(almacen.get("_cola_de_pensamientos")).is_empty()
	assert_bool(almacen.get("_reproduciendo_cola")).is_false()


func test_la_cola_se_vacia_al_forzar_la_puerta_del_jefe() -> void:  # AC-SUB-058
	Guardado.ruta_por_defecto = "user://un_texto_por_vez_jefe_prueba.guardado"
	Guardado.new().borrar()
	var jornada_7 := QuejasDeLaJornada.JORNADA
	var guardada := {
		"jornada": jornada_7,
		"medios": 0,
		"elecciones": {jornada_7 - 3: "2A", jornada_7 - 2: "5A", jornada_7 - 1: "6B"},
		"expediente": ["2A", "5A", "6B"],
	}
	assert_bool(Guardado.new().escribir(PartidaSerializada.sanear(guardada))).is_true()
	var almacen := await _abrir(true)
	_con_comprador(almacen)
	var hud: Hud = almacen.get("_hud")
	var puesto: Node3D = almacen.get_node("Estructura/Ventanilla")
	_pulsar(almacen)
	assert_bool(puesto.get("_abierta")).is_true()
	almacen.call("_pensar", "Encolado antes del final.")
	assert_array(almacen.get("_cola_de_pensamientos")).is_not_empty()
	var palanca: ObjetoAgarrable = almacen.get_node("Objetos/Palanca")
	assert_bool((almacen.get("_agarre") as Agarre).pedir_agarrar(palanca.datos, palanca)).is_true()
	almacen.get_node("Estructura/puertajefe/CuerpoDeLaHoja").call("accionar")
	await _cuadros(3)
	assert_int((almacen.get("_partida") as Partida).final()).is_equal(Partida.Final.JEFE_SABOTEADOR)
	assert_array(almacen.get("_cola_de_pensamientos")).is_empty()
	assert_bool(almacen.get("_reproduciendo_cola")).is_false()
	assert_bool(hud.hay_subtitulo()).is_false()
	puesto.call("cerrar")
	assert_array(almacen.get("_cola_de_pensamientos")).is_empty()
	assert_bool(hud.hay_subtitulo()).is_false()


func test_mopa_berreta_no_se_muestra_sobre_el_dialogo_ni_entra_en_la_cola() -> void:  # AC-SUB-059
	var almacen := await _abrir()
	_con_comprador(almacen)
	var hud: Hud = almacen.get("_hud")
	var puesto: Node3D = almacen.get_node("Estructura/Ventanilla")
	var subtitulo: Label = hud.get("_subtitulo")
	_pulsar(almacen)
	assert_bool(puesto.get("_abierta")).is_true()
	almacen.call("_pensar_gesto", SubtitulosDeLosGestos.Id.MOPA_BERRETA)
	assert_bool(hud.hay_subtitulo()).is_false()
	assert_array(almacen.get("_cola_de_pensamientos")).is_empty()
	var comun := "Común después."
	almacen.call("_pensar", comun)
	_pulsar(almacen)
	assert_bool(puesto.get("_abierta")).is_false()
	assert_str(subtitulo.text).is_equal(comun)


func test_pensamiento_encolado_mide_distancia_al_mostrarse() -> void:  # AC-SUB-060
	var almacen := await _abrir()
	_con_comprador(almacen)
	var jugador: Node3D = almacen.get_node("Jugador")
	var hud: Hud = almacen.get("_hud")
	var subtitulo: Label = hud.get("_subtitulo")
	var origen := jugador.global_position
	var texto := "Pensamiento con lugar."
	_pulsar(almacen)
	almacen.call("_pensar_en", texto, origen)
	jugador.global_position = origen + Vector3(Subtitulo.DISTANCIA_PARA_IRSE + 2.0, 0.0, 0.0)
	_pulsar(almacen)
	assert_str(subtitulo.text).is_equal(texto)
	_avanzar_subtitulo(almacen, Subtitulo.duracion(texto) - 0.1)
	assert_float(subtitulo.modulate.a).is_equal_approx(1.0, 0.01)
	jugador.global_position += Vector3(Subtitulo.DISTANCIA_PARA_IRSE + 0.5, 0.0, 0.0)
	_avanzar_subtitulo(almacen, Subtitulo.DESVANECIDO * 0.5)
	assert_float(subtitulo.modulate.a).is_less(1.0)


func test_con_ventanilla_cerrada_y_cola_vacia_lo_nuevo_reemplaza() -> void:  # AC-SUB-061
	var almacen := await _abrir()
	var hud: Hud = almacen.get("_hud")
	var subtitulo: Label = hud.get("_subtitulo")
	var primero := "Primero."
	var segundo := "Segundo."
	almacen.call("_pensar", primero)
	assert_str(subtitulo.text).is_equal(primero)
	almacen.call("_pensar", segundo)
	assert_str(subtitulo.text).is_equal(segundo)
	assert_bool(hud.hay_subtitulo()).is_true()


func test_letra_de_entrega_coincide_con_el_dialogo_en_escritorio() -> void:  # AC-CTR-192
	_usar_modo(M.TECLADO_Y_MOUSE)
	var almacen := await _abrir()
	var hud: Hud = almacen.get("_hud")
	var puesto: Node3D = almacen.get_node("Estructura/Ventanilla")
	var panel: PanelDeLaVentanilla = puesto.get("panel")
	var texto_entrega: RichTextLabel = hud.get("_texto_del_comprador")
	var texto_dialogo: RichTextLabel = panel.get("_texto")
	hud.decir_comprador("Hola.")
	var pantallas: Array[Vector2i] = [
		Vector2i(1920, 1080),
		Vector2i(1366, 768),
		Vector2i(1280, 720),
		Vector2i(2560, 1440),
	]
	for pantalla in pantallas:
		get_window().size = pantalla
		await _esperar_dialogo(panel)
		var en_hud := _letra_en_pantalla(texto_entrega)
		var en_dialogo := _letra_en_pantalla(texto_dialogo)
		assert_float(absf(en_hud - en_dialogo)).is_less_equal(1.0)


func test_letra_de_entrega_coincide_con_el_dialogo_en_vertical_y_tactil() -> void:  # AC-CTR-193
	var almacen := await _abrir()
	_con_comprador(almacen)
	var hud: Hud = almacen.get("_hud")
	var puesto: Node3D = almacen.get_node("Estructura/Ventanilla")
	var panel: PanelDeLaVentanilla = puesto.get("panel")
	var texto_entrega: RichTextLabel = hud.get("_texto_del_comprador")
	var texto_dialogo: RichTextLabel = panel.get("_texto")
	_pulsar(almacen)
	assert_bool(panel.visible).is_true()
	hud.decir_comprador("Hola.")
	var casos := [
		[Vector2i(844, 390), M.TECLADO_Y_MOUSE],
		[Vector2i(844, 390), M.TACTIL],
		[Vector2i(390, 844), M.TACTIL],
		[Vector2i(390, 844), M.TECLADO_Y_MOUSE],
	]
	for caso: Array in casos:
		_usar_modo(caso[1])
		get_window().size = caso[0]
		await _cuadros(4)
		assert_bool(panel.get("_tactil")).is_equal(caso[1] == M.TACTIL)
		var en_hud := _letra_en_pantalla(texto_entrega)
		var en_dialogo := _letra_en_pantalla(texto_dialogo)
		assert_float(absf(en_hud - en_dialogo)).is_less_equal(1.0)


func test_pensamientos_y_examen_conservan_su_letra() -> void:  # AC-CTR-194
	_usar_modo(M.TECLADO_Y_MOUSE)
	get_window().size = Vector2i(1920, 1080)
	var almacen := await _abrir()
	var hud: Hud = almacen.get("_hud")
	var subtitulo: Label = hud.get("_subtitulo")
	var letra_escritorio := subtitulo.get_theme_font_size(&"font_size")
	hud.pensar("Pensamiento.")
	await _cuadros(2)
	assert_int(subtitulo.get_theme_font_size(&"font_size")).is_equal(letra_escritorio)
	hud.mostrar_subtitulo("Examen.")
	await _cuadros(2)
	assert_int(subtitulo.get_theme_font_size(&"font_size")).is_equal(letra_escritorio)
	_usar_modo(M.TACTIL)
	get_window().size = Vector2i(844, 390)
	await _cuadros(4)
	var letra_tactil := subtitulo.get_theme_font_size(&"font_size")
	var esperada := roundi(
		Hud.LETRA_TACTIL_DEL_SUBTITULO * ControlesTactiles.unidad_de(Vector2(844, 390))
	)
	assert_int(letra_tactil).is_equal(esperada)
	hud.pensar("Pensamiento táctil.")
	await _cuadros(2)
	assert_int(subtitulo.get_theme_font_size(&"font_size")).is_equal(letra_tactil)
	hud.mostrar_subtitulo("Examen táctil.")
	await _cuadros(2)
	assert_int(subtitulo.get_theme_font_size(&"font_size")).is_equal(letra_tactil)
