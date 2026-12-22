## La capa táctil tiene tope en tablets y pantallas grandes, el subtítulo recupera alto en tablet
## vertical, y los avisos en apaisado táctil usan la escala del diseño táctil.
extends "res://test/escenas/local_tactil.gd"

const CELULAR_CHICO := Vector2i(360, 640)
const CELULAR := Vector2i(390, 844)
const CELULAR_GRANDE := Vector2i(430, 932)
const CELULAR_BAJO := Vector2i(863, 308)
const BORDE_DEL_TOPE := Vector2i(507, 900)
const TABLET_V_CHICA := Vector2i(768, 1024)
const TABLET_A_CHICA := Vector2i(1024, 768)
const TABLET_V := Vector2i(820, 1180)
const ESCRITORIO_CHICO := Vector2i(1280, 720)
const ESCRITORIO := Vector2i(1920, 1080)
const FACTOR_DE_TOPE := 1.30
const TOPE_PROPORCION := FACTOR_DE_TOPE * 390.0 / 430.0
const BOTONES: Array[StringName] = [
	ControlesTactiles.SALIDA,
	ControlesTactiles.CELULAR,
	ControlesTactiles.AGARRAR,
	ControlesTactiles.AGACHARSE,
	ControlesTactiles.EXAMINAR,
	ControlesTactiles.INTERACTUAR,
]
const DICHO_LARGO := (
	"Gracias. Falta que me des una caja de fideos, " + "dos de galletitas y la gaseosa grande."
)


func after_test() -> void:
	AreaSegura.olvidar()
	super.after_test()


func _abrir_en(tamano: Vector2i, modo: ModoDeEntrada.Modo = M.TACTIL) -> void:
	get_window().size = tamano
	await _abrir(modo)
	await _cuadros(3)


func _cerrar() -> void:
	if _almacen != null:
		_almacen.free()
		_almacen = null
	await _cuadros()


func test_los_controles_tienen_tope_en_pantallas_grandes() -> void:  # AC-PLY-314
	var unidad_celular := float(CELULAR.x) / ControlesTactiles.LADO_CORTO_DEL_DISENO
	assert_float(ControlesTactiles.unidad_de(Vector2(BORDE_DEL_TOPE))).is_equal_approx(
		TOPE_PROPORCION, 1e-4
	)
	for chica: Vector2i in [CELULAR_CHICO, CELULAR, CELULAR_GRANDE, APAISADO, CELULAR_BAJO]:
		var esperado := float(mini(chica.x, chica.y)) / ControlesTactiles.LADO_CORTO_DEL_DISENO
		assert_float(ControlesTactiles.unidad_de(Vector2(chica))).is_equal_approx(esperado, 1e-4)
	for grande: Vector2i in [
		TABLET_V_CHICA,
		TABLET_A_CHICA,
		TABLET_V,
		TABLET_APAISADA,
		ESCRITORIO_CHICO,
		ESCRITORIO,
	]:
		var unidad := ControlesTactiles.unidad_de(Vector2(grande))
		assert_float(unidad).is_equal_approx(TOPE_PROPORCION, 1e-4)
		assert_float(unidad).is_less_equal(unidad_celular * FACTOR_DE_TOPE + 1e-4)
	await _abrir_en(CELULAR)
	var base := {}
	for nombre: StringName in BOTONES + [ControlesTactiles.JOYSTICK]:
		base[nombre] = _rect(_control(nombre)).size.x
		if nombre != ControlesTactiles.JOYSTICK:
			assert_float(base[nombre]).is_greater_equal(LADO_MINIMO)
	await _cerrar()
	for grande: Vector2i in [TABLET_V, TABLET_APAISADA, ESCRITORIO]:
		await _abrir_en(grande)
		await _enfocar(_balde)
		for nombre: StringName in BOTONES + [ControlesTactiles.JOYSTICK]:
			var lado := _rect(_control(nombre)).size.x
			(
				assert_float(lado)
				. override_failure_message(
					"%s %s mide %.2f (base %.2f)" % [grande, nombre, lado, base[nombre]]
				)
				. is_equal_approx(base[nombre] * FACTOR_DE_TOPE, 0.5)
			)
		var agacharse := _rect(_control(ControlesTactiles.AGACHARSE)).get_center()
		assert_float(agacharse.x).is_greater(float(grande.x) * 2.0 / 3.0)
		assert_float(agacharse.y).is_greater(float(grande.y) * 0.5)
		await _cerrar()
	assert_float(ControlesTactiles.zona_de_la_salida(Vector2(ESCRITORIO)).size.x).is_equal_approx(
		ControlesTactiles.LADO_DE_LA_SALIDA * TOPE_PROPORCION, 0.1
	)
	assert_float(ControlesTactiles.zona_del_celular(Vector2(ESCRITORIO)).size.x).is_equal_approx(
		PantallaDelCelular.LADO_DEL_BOTON * TOPE_PROPORCION, 0.1
	)


func test_deslizar_para_mirar_sigue_sobre_el_lado_corto() -> void:  # AC-PLY-314
	await _abrir_en(ESCRITORIO)
	var recorridos: Array[Vector2] = []
	_controles.mirada_deslizada.connect(func(r: Vector2) -> void: recorridos.append(r))
	var desde := _punto_de_la_mirada()
	var paso := Vector2(100.0, 0.0)
	_dedo(0, desde, true)
	_arrastrar(0, desde, desde + paso)
	_dedo(0, desde + paso, false)
	await _cuadros()
	assert_array(recorridos).is_not_empty()
	var esperado := paso * LienzoDeManada.TAMANO_DEL_DISENO.y / float(ESCRITORIO.y)
	assert_float(recorridos[0].x).is_equal_approx(esperado.x, 0.1)


func test_subtitulo_y_dialogo_usan_el_tope_y_se_recalculan() -> void:  # AC-PLY-315
	await _abrir_en(ESCRITORIO)
	var hud: Hud = _almacen.get_node("Interfaz/Hud")
	var subtitulo: Label = hud.get_node("Subtitulo")
	var comprador: RichTextLabel = hud.get("_texto_del_comprador")
	hud.pensar(DICHO_LARGO)
	await _cuadros(3)
	var letra_subtitulo := subtitulo.get_theme_font_size(&"font_size")
	assert_int(letra_subtitulo).is_equal(roundi(Hud.LETRA_TACTIL_DEL_SUBTITULO * TOPE_PROPORCION))
	var letra_dialogo := Hud.letra_del_dialogo_en_pantalla(Vector2(ESCRITORIO))
	assert_int(letra_dialogo).is_less_equal(25)
	assert_int(comprador.get_theme_font_size(&"normal_font_size")).is_equal(letra_dialogo)
	# Girar de apaisado a vertical con el subtítulo visible recalcula zona y letra en el cuadro.
	get_window().size = TABLET_V
	_controles.call("_acomodar", Vector2(TABLET_V))
	assert_int(subtitulo.get_theme_font_size(&"font_size")).is_equal(
		roundi(Hud.LETRA_TACTIL_DEL_SUBTITULO * TOPE_PROPORCION)
	)
	assert_float(subtitulo.offset_bottom).is_equal_approx(
		-(float(TABLET_V.y) - ControlesTactiles.zona_libre(Vector2(TABLET_V)).end.y), 0.5
	)
	# Cambiar de modo táctil a escritorio en 1920x1080 restaura la letra de escritorio.
	get_window().size = ESCRITORIO
	var detector: DetectorDeModoDeEntrada = auto_free(DetectorDeModoDeEntrada.new())
	add_child(detector)
	detector.preferir(M.TECLADO_Y_MOUSE)
	await _esperar_carga()
	await _cuadros(3)
	assert_bool(subtitulo.has_theme_font_size_override(&"font_size")).is_false()
	assert_int(comprador.get_theme_font_size(&"normal_font_size")).is_equal(
		Hud.letra_del_dialogo_en_pantalla(Vector2(ESCRITORIO))
	)
	assert_int(Hud.letra_del_dialogo_en_pantalla(Vector2(ESCRITORIO))).is_equal(
		Hud.LETRA_DEL_DIALOGO
	)
	await _cerrar()
	# En 390x844 la letra del subtítulo y del diálogo sigue >= 16 puntos.
	await _abrir_en(CELULAR)
	var hud_cel: Hud = _almacen.get_node("Interfaz/Hud")
	var sub_cel: Label = hud_cel.get_node("Subtitulo")
	assert_int(sub_cel.get_theme_font_size(&"font_size")).is_greater_equal(int(LETRA_MINIMA))
	assert_int(Hud.letra_del_dialogo_en_pantalla(Vector2(CELULAR))).is_greater_equal(
		int(LETRA_MINIMA)
	)


func test_en_tablet_vertical_el_subtitulo_recupera_alto() -> void:  # AC-PLY-316
	for tablet: Vector2i in [TABLET_V_CHICA, TABLET_V]:
		var zona := ControlesTactiles.zona_libre(Vector2(tablet))
		var proporcion := zona.size.y / float(tablet.y)
		(
			assert_float(proporcion)
			. override_failure_message("%s zona libre = %.1f%%" % [tablet, proporcion * 100.0])
			. is_greater_equal(0.50)
		)
	var alto_franja_diseno := ControlesTactiles._alto_de_la_franja()
	for celular: Vector2i in [CELULAR_CHICO, CELULAR, CELULAR_GRANDE]:
		var unidad := float(celular.x) / ControlesTactiles.LADO_CORTO_DEL_DISENO
		var esperada := (
			float(celular.y) - (alto_franja_diseno + ControlesTactiles.LIBRE_EN_VERTICAL.z) * unidad
		)
		var zona := ControlesTactiles.zona_libre(Vector2(celular))
		assert_float(zona.size.y).is_equal_approx(esperada, 0.5)


func test_en_apaisado_tactil_los_avisos_usan_la_escala_del_diseno_tactil() -> void:  # AC-NTF-050
	for pantalla: Vector2i in [APAISADO, TABLET_APAISADA, ESCRITORIO]:
		await _abrir_en(pantalla)
		var pila: PilaDeNotificaciones = _almacen.get_node("Interfaz/PilaDeNotificaciones")
		pila.actualizar_tiempo(Notificaciones.UMBRAL_DEL_AVISO)
		await _cuadros(4)
		var marco: Control = pila.get_node("Marco")
		assert_float(marco.scale.x).is_equal_approx(
			LienzoDelTelefono.escala_en(Vector2(pantalla)), 1e-4
		)
		var carteles: Array[Node] = pila.get_node("Marco/Pila").get_children()
		assert_array(carteles).is_not_empty()
		var esperado := (
			LienzoDelTelefono.LETRA_DE_LECTURA * LienzoDelTelefono.escala_en(Vector2(pantalla))
		)
		for cartel: Control in carteles:
			for etiqueta: Label in cartel.find_children("*", "Label", true, false):
				var en_pantalla := _letra_en_pantalla(etiqueta)
				(
					assert_float(en_pantalla)
					. override_failure_message(
						"%s «%s» mide %.2f" % [pantalla, etiqueta.text, en_pantalla]
					)
					. is_equal_approx(esperado, 0.25)
				)
				assert_float(en_pantalla).is_greater_equal(LETRA_MINIMA - 0.1)
				assert_float(en_pantalla).is_less_equal(LETRA_MINIMA * FACTOR_DE_TOPE + 0.1)
		await _cerrar()
	# Fuera del modo táctil en 1920x1080 se conserva la escala de escritorio.
	await _abrir_en(ESCRITORIO, M.TECLADO_Y_MOUSE)
	var pila_esc: PilaDeNotificaciones = _almacen.get_node("Interfaz/PilaDeNotificaciones")
	var marco_esc: Control = pila_esc.get_node("Marco")
	assert_float(marco_esc.scale.x).is_equal_approx(1.0, 1e-4)


func test_la_densidad_no_achica_los_controles_en_celulares() -> void:  # AC-PLY-314
	for densidad: float in [2.0, 3.0]:
		AreaSegura.simular_densidad(densidad)
		for celular: Vector2i in [CELULAR_CHICO, CELULAR, CELULAR_GRANDE, APAISADO, CELULAR_BAJO]:
			var pantalla := Vector2(celular) * densidad
			var esperado := minf(pantalla.x, pantalla.y) / ControlesTactiles.LADO_CORTO_DEL_DISENO
			assert_float(ControlesTactiles.unidad_de(pantalla)).is_equal_approx(esperado, 1e-4)
		for grande: Vector2i in [
			TABLET_V_CHICA,
			TABLET_A_CHICA,
			TABLET_V,
			TABLET_APAISADA,
			ESCRITORIO_CHICO,
			ESCRITORIO,
		]:
			var pantalla := Vector2(grande) * densidad
			assert_float(ControlesTactiles.unidad_de(pantalla)).is_equal_approx(
				TOPE_PROPORCION * densidad, 1e-4
			)
	AreaSegura.olvidar()
