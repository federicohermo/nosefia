## Verifica los siete ajustes responsivos de la capa táctil y las pantallas de interrupción
## en teléfonos, tablets y pantallas anchas.
extends GdUnitTestSuite

const CELULAR_CHICO := Vector2i(360, 640)
const CELULAR := Vector2i(390, 844)
const CELULAR_GRANDE := Vector2i(430, 932)
const APAISADO := Vector2i(844, 390)
const TABLET_V := Vector2i(820, 1180)
const TABLET_A := Vector2i(1180, 820)
const ESCRITORIO := Vector2i(1920, 1080)
const PANTALLAS_TACTILES: Array[Vector2i] = [CELULAR, APAISADO, TABLET_V, TABLET_A, ESCRITORIO]
const PANTALLAS_APAISADAS_TACTILES: Array[Vector2i] = [APAISADO, TABLET_A, ESCRITORIO]

const ESCENA_PAUSA := preload("res://src/ui/interrupciones/menu_de_pausa.tscn")
const ESCENA_LOGROS := preload("res://src/ui/interrupciones/pantalla_de_logros.tscn")
const ESCENA_CONFIG := preload("res://src/ui/interrupciones/pantalla_de_configuraciones.tscn")
const ESCENA_CONTROLES := preload("res://src/ui/interrupciones/pantalla_de_controles.tscn")
const ESCENA_CARGA := preload("res://src/ui/interrupciones/pantalla_de_carga.tscn")
const ESCENA_INSTRUCCIONES := preload("res://src/ui/interrupciones/pantalla_de_instrucciones.tscn")

const M := ModoDeEntrada.Modo


func before_test() -> void:
	AreaSegura.olvidar()
	DetectorDeModoDeEntrada.olvidar()


func after_test() -> void:
	LienzoDelTelefono.restaurar_el_borde()
	DetectorDeModoDeEntrada.olvidar()
	AreaSegura.olvidar()


func _forzar_modo(modo: ModoDeEntrada.Modo) -> DetectorDeModoDeEntrada:
	var detector: DetectorDeModoDeEntrada = auto_free(DetectorDeModoDeEntrada.new())
	add_child(detector)
	detector.aplicar_la_prueba(PartidaDePrueba.desde_busqueda("?debug_entrada=1"))
	detector.preferir(modo)
	await _esperar_carga()
	return detector


func _esperar_carga(max_cuadros: int = 10) -> void:
	var cuadros := 0
	while DetectorDeModoDeEntrada.cargando() and cuadros < max_cuadros:
		await get_tree().process_frame
		cuadros += 1
	assert_bool(DetectorDeModoDeEntrada.cargando()).is_false()


func _vista(tamano: Vector2i) -> SubViewport:
	var vista: SubViewport = auto_free(SubViewport.new())
	vista.size = tamano
	add_child(vista)
	return vista


func _cuadros(cuantos: int = 3) -> void:
	for _i: int in cuantos:
		await get_tree().process_frame


func _mensajes_de_prueba() -> Array[Mensaje]:
	var mensajes: Array[Mensaje] = []
	for indice: int in range(2):
		var m := Mensaje.new()
		m.texto = "Mensaje de prueba número %d para medir el conjunto en apaisado táctil." % indice
		mensajes.append(m)
	return mensajes


func _caso_de_prueba() -> CasoDeInvestigacion:
	var caso := CasoDeInvestigacion.new()
	var imagen := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var foto := ImageTexture.create_from_image(imagen)
	for indice: int in range(4):
		var pista := Pista.new()
		pista.identidad = "pista_%d" % indice
		pista.foto = foto
		pista.texto = "Nota %d" % indice
		caso.pistas.append(pista)
	return caso


func test_lienzo_tactil_escala() -> void:  # AC-PLY-317 AC-PLY-300 AC-PLY-301
	var base := 1.0 / LienzoDelTelefono.UNIDADES_POR_PUNTO
	var tope := LienzoDelTelefono.TOPE_DE_ESCALA / LienzoDelTelefono.UNIDADES_POR_PUNTO
	for telefono: Vector2i in [CELULAR_CHICO, CELULAR, CELULAR_GRANDE, APAISADO]:
		var escala := LienzoDelTelefono.escala_en(Vector2(telefono))
		assert_float(escala).is_equal_approx(base, 1e-4)
		assert_float(LienzoDelTelefono.LETRA_DE_LECTURA * escala).is_greater_equal(16.0 - 1e-3)
		assert_float(LienzoDelTelefono.LADO_TOCABLE * escala).is_greater_equal(44.0 - 1e-3)
	var intermedia := LienzoDelTelefono.escala_en(Vector2(500, 900))
	assert_float(intermedia).is_greater(base)
	assert_float(intermedia).is_less(tope)
	for grande: Vector2i in [TABLET_V, TABLET_A, ESCRITORIO]:
		var escala := LienzoDelTelefono.escala_en(Vector2(grande))
		assert_float(escala).is_equal_approx(tope, 1e-4)
	assert_float(float(ESCRITORIO.x) / LienzoDelTelefono.escala_en(Vector2(ESCRITORIO))).is_less(
		4500.0
	)


func test_cabecera_con_solapa_no_pisa_titulo_ni_volver() -> void:  # AC-PLY-318
	await _forzar_modo(M.TACTIL)
	for tamano: Vector2i in PANTALLAS_TACTILES:
		var vista := _vista(tamano)
		var pausa: MenuDePausa = ESCENA_PAUSA.instantiate()
		var logros: PantallaDeLogros = ESCENA_LOGROS.instantiate()
		var config: PantallaDeConfiguraciones = ESCENA_CONFIG.instantiate()
		var controles: PantallaDeControles = ESCENA_CONTROLES.instantiate()
		vista.add_child(pausa)
		vista.add_child(logros)
		vista.add_child(config)
		vista.add_child(controles)
		pausa.mostrar()
		logros.abrir()
		config.abrir()
		controles.abrir()
		await _cuadros()
		for par: Array in [
			[pausa.get_node("Fondo/Panel"), "Pausa"],
			[logros.marco(), "Logros"],
			[config.marco(), "Config"],
			[controles.marco(), "Controles"],
		]:
			var marco: Control = par[0]
			var nombre: String = par[1]
			var cabecera := marco.get_node("Cabecera") as CabeceraConSolapa
			var titulo := marco.get_node("Titulo") as Control
			var chaflan := CabeceraConSolapa.margen_del_chaflan(cabecera.size.y)
			var margen_izq := titulo.position.x - cabecera.position.x
			(
				assert_float(margen_izq)
				. override_failure_message(
					"%s %s: titulo en %.1f <= chaflan %.1f" % [nombre, tamano, margen_izq, chaflan]
				)
				. is_greater(chaflan + 4.0)
			)
			var pie := marco.get_node_or_null("Pie") as CabeceraConSolapa
			var volver := marco.get_node_or_null("Volver") as Control
			if pie != null and volver != null and pie.contenido == volver:
				if (
					volver.position.y < pie.position.y + pie.size.y
					and volver.get_rect().end.y > pie.position.y
				):
					var chaflan_pie := CabeceraConSolapa.margen_del_chaflan(pie.size.y)
					var margen_der := pie.get_rect().end.x - volver.get_rect().end.x
					(
						assert_float(margen_der)
						. override_failure_message(
							(
								"%s %s: volver der %.1f <= chaflan pie %.1f"
								% [nombre, tamano, margen_der, chaflan_pie]
							)
						)
						. is_greater(chaflan_pie + 4.0)
					)
		vista.free()


func test_controles_volver_y_pagina_tactil() -> void:  # AC-CFG-082 AC-PLY-307
	var detector := await _forzar_modo(M.TACTIL)
	for tamano: Vector2i in PANTALLAS_APAISADAS_TACTILES:
		var vista := _vista(tamano)
		var controles: PantallaDeControles = ESCENA_CONTROLES.instantiate()
		vista.add_child(controles)
		controles.abrir()
		controles.elegir_pestana(DibujoDeDispositivo.Dispositivo.TACTIL)
		await _cuadros()
		var marco := controles.marco()
		var volver := marco.get_node("Volver") as Button
		var pie := marco.get_node("Pie") as CabeceraConSolapa
		var desplazador := marco.get_node("Desplazador") as ScrollContainer
		assert_float(volver.get_rect().get_center().x).is_greater(marco.size.x * 0.5)
		assert_float(pie.get_rect().end.x - volver.get_rect().end.x).is_greater(
			CabeceraConSolapa.margen_del_chaflan(pie.size.y)
		)
		var fin_lista := desplazador.position.y + desplazador.size.y * desplazador.scale.y
		assert_float(fin_lista).is_less_equal(volver.position.y + 0.5)
		var pagina := controles.pagina_tactil
		assert_float(pagina.celular.scale.x).is_greater_equal(
			PaginaTactil.ESCALA_MINIMA_APAISADO_TACTIL
		)
		var leyendas := pagina.get_node("Leyendas") as BoxContainer
		assert_bool(leyendas.vertical).is_false()
		assert_object(pagina.nota().get_parent()).is_same(pagina)
		vista.free()
	var vista_v := _vista(CELULAR)
	var controles_v: PantallaDeControles = ESCENA_CONTROLES.instantiate()
	vista_v.add_child(controles_v)
	controles_v.abrir()
	controles_v.elegir_pestana(DibujoDeDispositivo.Dispositivo.TACTIL)
	await _cuadros()
	assert_bool((controles_v.pagina_tactil.get_node("Leyendas") as BoxContainer).vertical).is_true()
	vista_v.free()
	detector.preferir(M.TECLADO_Y_MOUSE)
	await _esperar_carga()
	var vista_esc := _vista(ESCRITORIO)
	var controles_esc: PantallaDeControles = ESCENA_CONTROLES.instantiate()
	vista_esc.add_child(controles_esc)
	controles_esc.abrir()
	controles_esc.elegir_pestana(DibujoDeDispositivo.Dispositivo.TACTIL)
	await _cuadros()
	var leyendas_esc := controles_esc.pagina_tactil.get_node("Leyendas") as BoxContainer
	assert_bool(leyendas_esc.vertical).is_false()
	assert_object(controles_esc.pagina_tactil.nota().get_parent()).is_same(leyendas_esc)
	assert_int(controles_esc.pagina_tactil.nota().get_index()).is_equal(1)
	vista_esc.free()


func test_logros_alinea_scroll_y_acota_bloqueados() -> void:  # AC-PLY-319
	await _forzar_modo(M.TACTIL)
	for tamano: Vector2i in PANTALLAS_APAISADAS_TACTILES:
		var vista := _vista(tamano)
		var logros: PantallaDeLogros = ESCENA_LOGROS.instantiate()
		logros.preparar(Logros.new(), _caso_de_prueba())
		vista.add_child(logros)
		logros.abrir()
		await _cuadros()
		var marco := logros.marco()
		var volver := marco.get_node("Volver") as Button
		var desplazador := marco.get_node("Desplazador") as ScrollContainer
		assert_float(desplazador.get_rect().end.x).is_equal_approx(volver.get_rect().end.x, 1.0)
		assert_float(desplazador.get_rect().end.y).is_less_equal(volver.position.y - 8.0)
		var pistas := logros.entradas(StringName(PantallaDeLogros.TEXTO_DE_LAS_PISTAS))
		assert_array(pistas).is_not_empty()
		var alto_anterior := -1.0
		for entrada: BoxContainer in pistas:
			var img := entrada.get_child(0) as TextureRect
			assert_float(img.custom_minimum_size.y).is_less_equal(
				PantallaDeLogros.ALTO_MAXIMO_DE_LA_TARJETA + 0.5
			)
			if alto_anterior >= 0.0:
				assert_float(img.custom_minimum_size.y).is_equal_approx(alto_anterior, 0.5)
			alto_anterior = img.custom_minimum_size.y
		vista.free()


func _medir_carga(carga: PantallaDeCarga) -> Dictionary:
	var marco := carga.get_node("Marco") as Control
	var datos := {
		"marco_size": marco.size,
		"marco_scale": marco.scale,
		"marco_pos": marco.position,
		"marca_visible": (marco.get_node("Marca") as Control).visible,
		"rects": {},
	}
	for ruta: String in [
		"BarraSuperior",
		"BarraInferior",
		"PuntosIzquierda",
		"PuntosDerecha",
		"Centro",
		"Centro/Borde",
		"Centro/Borde/Barra",
		"Centro/Texto",
		"Centro/Detalle",
	]:
		datos["rects"][ruta] = (marco.get_node(ruta) as Control).get_global_rect()
	var barra := marco.get_node("Centro/Borde/Barra") as ProgressBar
	var texto := marco.get_node("Centro/Texto") as Label
	var detalle := marco.get_node("Centro/Detalle") as Label
	datos["barra_min"] = barra.custom_minimum_size
	datos["texto_font"] = texto.get_theme_font_size(&"font_size")
	datos["detalle_font"] = detalle.get_theme_font_size(&"font_size")
	datos["texto_override"] = texto.has_theme_font_size_override(&"font_size")
	datos["detalle_override"] = detalle.has_theme_font_size_override(&"font_size")
	datos["sep_override"] = (marco.get_node("Centro") as VBoxContainer).has_theme_constant_override(
		&"separation"
	)
	return datos


func test_pantalla_de_carga_sin_solapamiento_y_escala_proporcional() -> void:  # AC-PLY-320
	var detector := await _forzar_modo(M.TECLADO_Y_MOUSE)
	var referencia := {}
	for tamano: Vector2i in PANTALLAS_APAISADAS_TACTILES:
		var vista_esc := _vista(tamano)
		var carga_esc: PantallaDeCarga = ESCENA_CARGA.instantiate()
		vista_esc.add_child(carga_esc)
		carga_esc.mostrar()
		carga_esc.pintar(0.5)
		carga_esc.contar_preparacion(2, 5)
		await _cuadros()
		referencia[tamano] = _medir_carga(carga_esc)
		vista_esc.free()
	detector.preferir(M.TACTIL)
	await _esperar_carga()
	for tamano: Vector2i in PANTALLAS_TACTILES:
		var vista := _vista(tamano)
		var carga: PantallaDeCarga = ESCENA_CARGA.instantiate()
		vista.add_child(carga)
		carga.mostrar()
		carga.pintar(0.5)
		carga.contar_preparacion(2, 5)
		await _cuadros()
		var marco := carga.get_node("Marco") as Control
		var sup := marco.get_node("BarraSuperior") as CabeceraConSolapa
		var inf := marco.get_node("BarraInferior") as CabeceraConSolapa
		assert_object(sup).is_instanceof(CabeceraConSolapa)
		assert_object(inf).is_instanceof(CabeceraConSolapa)
		var marca := marco.get_node("Marca") as TextureRect
		var centro := marco.get_node("Centro") as VBoxContainer
		var barra := marco.get_node("Centro/Borde/Barra") as ProgressBar
		var texto := marco.get_node("Centro/Texto") as Label
		var detalle := marco.get_node("Centro/Detalle") as Label
		if tamano in PANTALLAS_APAISADAS_TACTILES:
			var actual := _medir_carga(carga)
			var esp: Dictionary = referencia[tamano]
			assert_bool(actual["marca_visible"]).is_false()
			assert_bool(actual["texto_override"]).is_false()
			assert_bool(actual["detalle_override"]).is_false()
			assert_bool(actual["sep_override"]).is_false()
			(
				assert_bool(actual["marco_size"].is_equal_approx(LienzoDeManada.TAMANO_DEL_DISENO))
				. is_true()
			)
			assert_bool(actual["marco_size"].is_equal_approx(esp["marco_size"])).is_true()
			assert_bool(actual["marco_scale"].is_equal_approx(esp["marco_scale"])).is_true()
			assert_bool(actual["marco_pos"].is_equal_approx(esp["marco_pos"])).is_true()
			assert_bool(actual["barra_min"].is_equal_approx(esp["barra_min"])).is_true()
			assert_int(actual["texto_font"]).is_equal(esp["texto_font"])
			assert_int(actual["detalle_font"]).is_equal(esp["detalle_font"])
			var pantalla := Rect2(Vector2.ZERO, Vector2(tamano))
			for ruta: String in esp["rects"]:
				var r_act: Rect2 = actual["rects"][ruta]
				var r_esp: Rect2 = esp["rects"][ruta]
				assert_bool(r_act.is_equal_approx(r_esp)).is_true()
				assert_bool(pantalla.grow(0.5).encloses(r_act)).is_true()
			var rect_sup: Rect2 = actual["rects"]["BarraSuperior"]
			var rect_inf: Rect2 = actual["rects"]["BarraInferior"]
			var rect_centro: Rect2 = actual["rects"]["Centro"]
			assert_float(rect_centro.position.y).is_greater_equal(rect_sup.end.y - 0.5)
			assert_float(rect_centro.end.y).is_less_equal(rect_inf.position.y + 0.5)
		else:
			assert_bool(marca.visible).is_true()
			assert_float(barra.custom_minimum_size.x).is_less_equal(
				PantallaDeCarga.TAMANO_DE_LA_BARRA_VERTICAL.x + 0.5
			)
			assert_float(barra.custom_minimum_size.y).is_equal_approx(
				PantallaDeCarga.TAMANO_DE_LA_BARRA_VERTICAL.y, 0.5
			)
			assert_int(texto.get_theme_font_size(&"font_size")).is_equal(
				LienzoDelTelefono.LETRA_DESTACADA
			)
			assert_int(detalle.get_theme_font_size(&"font_size")).is_equal(
				LienzoDelTelefono.LETRA_DE_LECTURA
			)
			assert_int(centro.get_theme_constant(&"separation")).is_equal(
				PantallaDeCarga.SEPARACION_VERTICAL
			)
			var pts_izq := marco.get_node("PuntosIzquierda") as Control
			var pts_der := marco.get_node("PuntosDerecha") as Control
			var chaflan := sup.position.x + CabeceraConSolapa.margen_del_chaflan(sup.size.y)
			assert_float(pts_izq.position.x).is_greater_equal(chaflan)
			assert_float(pts_der.position.y).is_greater_equal(sup.position.y + sup.size.y)
			var rect_sup := sup.get_global_rect()
			var rect_inf := inf.get_global_rect()
			var rect_marca := marca.get_global_rect()
			var rect_centro := centro.get_global_rect()
			assert_float(rect_marca.position.y).is_greater_equal(rect_sup.end.y - 0.5)
			assert_float(rect_centro.end.y).is_less_equal(rect_inf.position.y + 0.5)
			assert_float(rect_centro.get_center().x).is_equal_approx(tamano.x / 2.0, 2.0)
			if tamano == CELULAR:
				vista.size = APAISADO
				await _cuadros()
				var rotada := _medir_carga(carga)
				var esp_apaisado: Dictionary = referencia[APAISADO]
				assert_bool(rotada["marca_visible"]).is_false()
				assert_bool(rotada["texto_override"]).is_false()
				assert_bool(rotada["detalle_override"]).is_false()
				assert_bool(rotada["sep_override"]).is_false()
				(
					assert_bool(
						rotada["marco_size"].is_equal_approx(LienzoDeManada.TAMANO_DEL_DISENO)
					)
					. is_true()
				)
				for ruta: String in esp_apaisado["rects"]:
					(
						assert_bool(
							(rotada["rects"][ruta] as Rect2).is_equal_approx(
								esp_apaisado["rects"][ruta]
							)
						)
						. is_true()
					)
		vista.free()


func test_instrucciones_y_pausa_centradas_y_acotadas() -> void:  # AC-PLY-321
	await _forzar_modo(M.TACTIL)
	for tamano: Vector2i in [TABLET_A, ESCRITORIO]:
		var vista := _vista(tamano)
		var inst: PantallaDeInstrucciones = ESCENA_INSTRUCCIONES.instantiate()
		vista.add_child(inst)
		inst.mostrar(_mensajes_de_prueba())
		inst.call("_process", 1.0)
		inst.set("_etapa", PantallaDeInstrucciones.Etapa.LEYENDO)
		inst.call("_ajustar")
		await _cuadros()
		var marco := inst.get_node("Marco") as Control
		var pie := inst.get_node("Marco/Pie") as Control
		var recuadro := inst.get("_recuadro") as Control
		var progreso := inst.get("_progreso") as Control
		var botones := inst.get_node("Marco/Botones") as Control
		var hueco := recuadro.position.x - pie.get_rect().end.x
		assert_float(hueco).is_less_equal(PantallaDeInstrucciones.MARGEN + 1.0)
		var total := recuadro.get_rect().end.x - pie.position.x
		assert_float(total).is_less_equal(PantallaDeInstrucciones.ANCHO_MAXIMO_DEL_CONJUNTO + 1.0)
		var margen_izq := pie.position.x
		var margen_der := marco.size.x - recuadro.get_rect().end.x
		assert_float(margen_izq).is_equal_approx(margen_der, 2.0)
		assert_float(progreso.get_rect().end.y).is_equal_approx(botones.get_rect().end.y, 1.0)
		vista.free()
	for tamano: Vector2i in PANTALLAS_APAISADAS_TACTILES:
		var vista := _vista(tamano)
		var pausa: MenuDePausa = ESCENA_PAUSA.instantiate()
		vista.add_child(pausa)
		pausa.mostrar()
		await _cuadros()
		var marco := pausa.get_node("Fondo/Panel") as Control
		var cabecera := marco.get_node("Cabecera") as Control
		var pie := marco.get_node("Pie") as Control
		var opciones := marco.get_node("Opciones") as Control
		assert_float(cabecera.size.x).is_less_equal(MarcoDeMenu.ANCHO_MAXIMO_DE_GRILLA + 1.0)
		assert_float(pie.size.x).is_less_equal(MarcoDeMenu.ANCHO_MAXIMO_DE_GRILLA + 1.0)
		assert_float(cabecera.position.x).is_equal_approx(
			marco.size.x - cabecera.get_rect().end.x, 2.0
		)
		assert_float(opciones.position.y - cabecera.get_rect().end.y).is_greater_equal(64.0)
		assert_float(pie.position.y - opciones.get_rect().end.y).is_greater_equal(64.0)
		vista.free()


func test_bordes_del_tema_emiten_un_solo_cambio_por_transicion() -> void:  # AC-PLY-308
	await _forzar_modo(M.TACTIL)
	LienzoDelTelefono.restaurar_el_borde()
	var marco: Control = auto_free(Control.new())
	var estilo := LienzoDelTelefono.TEMA.get_stylebox(&"normal", &"Button") as StyleBoxFlat
	var borde_de_escritorio := estilo.get_border_width(SIDE_LEFT)
	var avisos: Array[int] = [0]
	var contar := func() -> void: avisos[0] += 1
	LienzoDelTelefono.TEMA.changed.connect(contar)
	LienzoDelTelefono.ajustar(marco, Vector2(APAISADO))
	var avisos_al_entrar := avisos[0]
	var borde_al_entrar := estilo.get_border_width(SIDE_LEFT)
	LienzoDelTelefono.ajustar(marco, Vector2(APAISADO))
	var avisos_sin_cambio := avisos[0]
	LienzoDelTelefono.restaurar_el_borde()
	LienzoDelTelefono.TEMA.changed.disconnect(contar)
	var esperado := LienzoDelTelefono.borde_en(LienzoDelTelefono.escala_en(Vector2(APAISADO)))
	assert_int(avisos_al_entrar).is_equal(1)
	assert_int(borde_al_entrar).is_equal(esperado)
	assert_int(avisos_sin_cambio).is_equal(1)
	assert_int(avisos[0]).is_equal(2)
	assert_int(estilo.get_border_width(SIDE_LEFT)).is_equal(borde_de_escritorio)
