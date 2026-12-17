## Los menús y las lecturas con el modo táctil en un teléfono apaisado (844×390) y en una tablet
## (1180×820): se acierta con el dedo, se lee sin zoom y nada sale del área segura. Se mide en
## puntos, y un punto es un píxel de la vista.
extends "res://test/ui/interrupciones/apoyo_del_apaisado_tactil.gd"


func _letra(control: Control) -> float:
	var escala := control.get_global_transform().get_scale().y
	if control is RichTextLabel:
		return control.get_theme_font_size(&"normal_font_size") * escala
	return control.get_theme_font_size(&"font_size") * escala


func _tiene_texto(control: Control) -> bool:
	if control is RichTextLabel:
		return not (control as RichTextLabel).get_parsed_text().strip_edges().is_empty()
	return (
		(control is Label or control is Button)
		and not str(control.get("text")).strip_edges().is_empty()
	)


## Lo que se toca mide al menos un dedo, lo que se lee mide al menos la letra mínima y nada
## asoma del área segura. `salvo` es lo que no se mide: el dibujo del celular de ejemplo.
## `con_franja` pide además que nada quede en la franja de arriba de los controles táctiles: los
## menús se abren con el juego en pausa o antes de jugar, sin controles, y no lo piden.
func _fallas(
	raiz: Node, tamano: Vector2i, salvo: Node = null, con_franja: bool = false
) -> Array[String]:
	var fallas := Telefono.fuera_del_area(raiz, tamano)
	var franja := ControlesTactiles.franja_con_los_avisos(Vector2(tamano))
	for control: Control in Telefono.leidos_y_tocados(raiz):
		if salvo != null and salvo.is_ancestor_of(control):
			continue
		if con_franja and Telefono.lo_visible(control).intersects(franja):
			fallas.append("%s %s queda en la franja de arriba" % [tamano, control.name])
		var nombre := "%s %s" % [tamano, control.name]
		if control is ScrollBar:
			continue
		# Lo que la lista recorta se mide entero: el dedo lo desplaza hasta verlo.
		var entero := control.get_global_rect().size
		if control is BaseButton or control is Slider:
			if minf(entero.x, entero.y) < DEDO - TOLERANCIA:
				fallas.append("%s mide %s" % [nombre, entero])
		if _tiene_texto(control) and _letra(control) < LETRA - TOLERANCIA:
			fallas.append("%s tiene letra de %.1f" % [nombre, _letra(control)])
	return fallas


## Arriba y abajo del bloque queda al menos el aire del diseño táctil.
func _sin_aire(raiz: Node, tamano: Vector2i) -> Array[String]:
	var segura := Telefono.area(tamano)
	var aire := LienzoDelTelefono.AIRE * LienzoDelTelefono.escala_en(Vector2(tamano))
	var bloque := Rect2()
	for control: Control in Telefono.leidos_y_tocados(raiz):
		var caja := Telefono.lo_visible(control)
		bloque = bloque.merge(caja) if bloque.has_area() else caja
	var fallas: Array[String] = []
	if bloque.position.y - segura.position.y < aire - TOLERANCIA:
		fallas.append("%s sin aire arriba: %.1f" % [tamano, bloque.position.y])
	if segura.end.y - bloque.end.y < aire - TOLERANCIA:
		fallas.append("%s sin aire abajo: %.1f" % [tamano, segura.end.y - bloque.end.y])
	return fallas


func _menu(tamano: Vector2i) -> Control:
	var menu: Control = load(MENU).instantiate()
	(menu.get("_guardado") as Guardado).ruta = _ruta
	menu.set("_menu_de_la_web", true)
	auto_free(Telefono.vista(self, tamano)).add_child(menu)
	return menu


func test_el_menu_de_inicio_la_pausa_y_la_carga_se_aciertan_y_se_leen() -> void:  # AC-SAV-060
	var fallas: Array[String] = []
	var menu := _menu(TAMANOS[0])
	var vista_del_menu := menu.get_viewport() as SubViewport
	for tamano: Vector2i in TAMANOS:
		vista_del_menu.size = tamano
		var pausa: MenuDePausa = _montar(tamano, PAUSA)
		pausa.mostrar()
		var carga: PantallaDeCarga = _montar(tamano, CARGA)
		carga.mostrar()
		carga.pintar(0.5)
		carga.contar_preparacion(999, 999)
		await _asentar()
		for pantalla: Node in [menu, pausa, carga]:
			fallas.append_array(_fallas(pantalla, tamano))
	assert_array(fallas).is_empty()


func test_la_pausa_y_configuraciones_dejan_aire_en_el_alto() -> void:  # AC-PLY-306
	var fallas: Array[String] = []
	var pausa: MenuDePausa = _montar(APAISADO, PAUSA)
	pausa.mostrar()
	var configuraciones: PantallaDeConfiguraciones = _montar(APAISADO, CONFIGURACIONES)
	configuraciones.preparar(Preferencias.new())
	configuraciones.abrir()
	await _asentar()
	fallas.append_array(_sin_aire(pausa, APAISADO))
	fallas.append_array(_sin_aire(configuraciones, APAISADO))
	assert_array(fallas).is_empty()


# AC-PLY-306
func test_el_final_pone_sus_botones_en_una_fila_y_deja_aire_al_pie() -> void:
	var fallas: Array[String] = []
	for con_area_segura: bool in [true, false]:
		if not con_area_segura:
			AreaSegura.olvidar()
		var pantalla: PantallaDeFinal = _montar(CON_BARRA, FINAL)
		var mensaje: Label = pantalla.get("_mensaje")
		for final: FinalConPantalla.Cual in FINALES:
			pantalla.mostrar(final)
			var mensajes: Array = [pantalla.mensaje()]
			if final == FinalConPantalla.Cual.DESPEDIDO:
				mensajes = FinalConPantalla.TIPS
			for texto: String in mensajes:
				mensaje.text = texto
				await _asentar()
				var nueva := pantalla.boton_de_nueva_partida().get_global_rect()
				var volver := pantalla.boton_de_volver().get_global_rect()
				if absf(nueva.position.y - volver.position.y) > TOLERANCIA:
					fallas.append("%s los botones no van en una fila" % final)
				if volver.position.x < nueva.end.x:
					fallas.append("%s los botones se pisan" % final)
				fallas.append_array(_sin_aire(pantalla, CON_BARRA))
				fallas.append_array(_fallas(pantalla, CON_BARRA))
	assert_array(fallas).is_empty()


func test_configuraciones_se_acierta_y_se_lee_con_la_letra_al_maximo() -> void:  # AC-CFG-080
	var fallas: Array[String] = []
	for tamano: Vector2i in TAMANOS:
		for con_letra_grande: bool in [false, true]:
			var preferencias := _preferencias()
			if con_letra_grande:
				preferencias.poner(C.TEXTOS, Preferencias.maximo(C.TEXTOS))
			var ajuste: AjusteDePreferencias = auto_free(AjusteDePreferencias.new())
			add_child(ajuste)
			ajuste.aplicar(preferencias)
			var pantalla: PantallaDeConfiguraciones = _montar(tamano, CONFIGURACIONES)
			pantalla.preparar(preferencias)
			pantalla.abrir()
			await _asentar()
			fallas.append_array(_fallas(pantalla, tamano))
			for fila: Control in pantalla.filas():
				var nombre := (fila.get_child(0) as Control).get_global_rect()
				for control: Control in fila.find_children("*", "Range", false, false):
					if control.get_global_rect().intersects(nombre):
						fallas.append("%s un control pisa su nombre" % tamano)
			ajuste.queue_free()
	var ajuste_final: AjusteDePreferencias = auto_free(AjusteDePreferencias.new())
	add_child(ajuste_final)
	ajuste_final.aplicar(_preferencias())
	assert_array(fallas).is_empty()


# AC-CFG-081, AC-PLY-302
func test_la_lista_de_configuraciones_se_arrastra_y_volver_no_se_mueve() -> void:
	Input.emulate_touch_from_mouse = true
	var grande := _preferencias()
	grande.poner(C.TEXTOS, Preferencias.maximo(C.TEXTOS))
	var ajuste: AjusteDePreferencias = auto_free(AjusteDePreferencias.new())
	add_child(ajuste)
	ajuste.aplicar(grande)
	var pantalla: PantallaDeConfiguraciones = _montar(Vector2i(568, 320), CONFIGURACIONES)
	pantalla.preparar(grande)
	pantalla.preferencias_cambiadas.connect(func(_p: Preferencias) -> void: _avisos += 1)
	pantalla.abrir()
	await _asentar()
	var lista: ScrollContainer = pantalla.get_node("Fondo/Panel/Desplazador")
	var volver := (pantalla.get_node("Fondo/Panel/Volver") as Control).get_global_rect()
	var nombre := (pantalla.filas()[0].get_child(0) as Control).get_global_rect().get_center()
	await _arrastrar(pantalla, nombre, nombre - Vector2(0, 150))
	assert_int(lista.scroll_vertical).is_greater(0)
	assert_int(_avisos).is_zero()
	lista.scroll_vertical = int(lista.get_v_scroll_bar().max_value)
	await _asentar()
	(
		assert_bool(
			(pantalla.get_node("Fondo/Panel/Volver") as Control).get_global_rect().is_equal_approx(
				volver
			)
		)
		. is_true()
	)
	ajuste.aplicar(_preferencias())


func test_los_logros_se_acierta_y_se_leen() -> void:  # AC-ACH-020
	var fallas: Array[String] = []
	for tamano: Vector2i in TAMANOS:
		var pantalla: PantallaDeLogros = _montar(tamano, LOGROS)
		pantalla.preparar(Logros.new(), CasoDeInvestigacion.de_la_partida())
		pantalla.abrir()
		await _asentar()
		fallas.append_array(_fallas(pantalla, tamano))
	assert_array(fallas).is_empty()


func test_los_controles_en_cada_pestana_se_aciertan_y_se_leen() -> void:  # AC-CFG-082
	var fallas: Array[String] = []
	for tamano: Vector2i in TAMANOS:
		for cual: DibujoDeDispositivo.Dispositivo in DibujoDeDispositivo.Dispositivo.values():
			var pantalla: PantallaDeControles = _montar(tamano, CONTROLES)
			pantalla.preparar(AsignacionDeControles.new())
			pantalla.poner_joystick_conectado(true)
			pantalla.abrir()
			pantalla.elegir_pestana(cual)
			await _asentar()
			fallas.append_array(_fallas(pantalla, tamano, pantalla.pagina_tactil.celular))
			var lista: ScrollContainer = pantalla.marco().get_node("Desplazador")
			var volver := pantalla.marco().get_node("Volver") as Control
			var antes := volver.get_global_rect()
			lista.scroll_vertical = int(lista.get_v_scroll_bar().max_value)
			await get_tree().process_frame
			if not volver.get_global_rect().is_equal_approx(antes):
				fallas.append("%s VOLVER se mueve con la lista" % tamano)
	assert_array(fallas).is_empty()


func test_la_cuenta_se_acierta_y_se_lee() -> void:  # AC-PLY-301
	var fallas: Array[String] = []
	for tamano: Vector2i in TAMANOS:
		for hay_sesion: bool in [false, true]:
			var pantalla: PantallaDeCuenta = _montar(tamano, CUENTA)
			pantalla.abrir("alguien@ejemplo.com", hay_sesion)
			await _asentar()
			fallas.append_array(_fallas(pantalla, tamano))
	assert_array(fallas).is_empty()


func test_las_instrucciones_se_pasan_deslizando_y_entran_en_cada_paso() -> void:  # AC-SHF-160
	var fallas: Array[String] = []
	for tamano: Vector2i in TAMANOS:
		var ahora: Array[int] = [0]
		var pantalla := _instrucciones(tamano, ahora)
		var jornada := ReglasDeLaPartida.PRIMERA_JORNADA
		pantalla.mostrar(InstruccionesDelJefe.de_la_jornada(GUION.mensajes, jornada))
		var pasos: Array = pantalla.get("_pasos")
		for paso: int in pasos.size():
			_avanzar_el_reloj(pantalla, ahora, 1000000)
			await await_idle_frame()
			fallas.append_array(_fallas(pantalla, tamano))
			if paso + 1 < pasos.size():
				pantalla.call("_al_avanzar")
		var contador: Label = pantalla.get("_contador")
		var caja := (pantalla.get("_recuadro") as Control).get_global_rect()
		var al_costado := Vector2(caja.size.x * 0.5, 0)
		var vista := pantalla.get_viewport()
		_avanzar_el_reloj(pantalla, ahora, 1000000)
		var ultima := contador.text
		_deslizar(vista, caja.get_center(), al_costado)
		_avanzar_el_reloj(pantalla, ahora, 1000000)
		if contador.text == ultima and pasos.size() > 1:
			fallas.append("%s deslizar hacia la derecha no vuelve un paso" % tamano)
	assert_array(fallas).is_empty()


func test_las_instrucciones_van_en_dos_zonas_la_cabecera_y_el_texto() -> void:  # AC-SHF-160
	var fallas: Array[String] = []
	for tamano: Vector2i in TAMANOS:
		var ahora: Array[int] = [0]
		var pantalla := _instrucciones(tamano, ahora)
		var jornada := ReglasDeLaPartida.PRIMERA_JORNADA
		pantalla.mostrar(InstruccionesDelJefe.de_la_jornada(GUION.mensajes, jornada))
		_avanzar_el_reloj(pantalla, ahora, 1000000)
		await await_idle_frame()
		var texto := (pantalla.get("_recuadro") as Control).get_global_rect()
		var botones := (pantalla.get("_botones") as Control).get_global_rect()
		var retrato := (pantalla.get("_retrato") as Control).get_global_rect()
		var fin_de_la_columna := 0.0
		for nombre: String in ["_retrato", "_contador", "_pie", "_progreso"]:
			var caja := (pantalla.get(nombre) as Control).get_global_rect()
			fin_de_la_columna = maxf(fin_de_la_columna, caja.end.x)
			if caja.end.x > texto.position.x + TOLERANCIA:
				fallas.append("%s %s invade la zona del texto" % [tamano, nombre])
		if retrato.position.y < texto.position.y - TOLERANCIA:
			fallas.append("%s el retrato arranca sobre el texto" % tamano)
		if botones.position.x < texto.position.x - TOLERANCIA or botones.position.y < texto.end.y:
			fallas.append("%s los botones no quedan al pie del texto" % tamano)
		var marco := (pantalla.get("_marco") as Control).get_global_rect()
		var izquierda := texto.position.x - fin_de_la_columna
		var derecha := marco.end.x - texto.end.x
		if absf(izquierda - derecha) > TOLERANCIA:
			fallas.append("%s el texto no va centrado: %.1f y %.1f" % [tamano, izquierda, derecha])
		if texto.size.y < botones.size.y:
			fallas.append("%s al texto le queda %.1f de alto" % [tamano, texto.size.y])
	assert_array(fallas).is_empty()


func test_la_persiana_el_epilogo_y_el_final_se_leen_enteros() -> void:  # AC-SHF-161
	var fallas: Array[String] = []
	for tamano: Vector2i in TAMANOS:
		var persiana: PersianaDeLaNoche = _montar(tamano, PERSIANA)
		persiana.anunciar(4)
		persiana.set_process(false)
		await await_idle_frame()
		var pantalla := Rect2(Vector2.ZERO, Vector2(tamano))
		var cortina: Control = persiana.get("_persiana")
		if not cortina.get_global_rect().grow(TOLERANCIA).encloses(pantalla):
			fallas.append("%s la persiana no cubre la pantalla" % tamano)
		fallas.append_array(_fallas(persiana, tamano, null, true))
		for final: FinalConPantalla.Cual in FINALES:
			for placa: EpilogosDeLosFinales.Placa in EpilogosDeLosFinales.placas_de(final):
				var epilogo: PantallaDeEpilogo = _montar(tamano, EPILOGO)
				var sola: Array[EpilogosDeLosFinales.Placa] = [placa]
				epilogo.mostrar(sola)
				epilogo.set_process(false)
				epilogo.avanzar(2.0 * RecorridoDelEpilogo.SEGUNDOS_DEL_FUNDIDO)
				await await_idle_frame()
				fallas.append_array(_fallas(epilogo, tamano, null, true))
				epilogo.queue_free()
			var pantalla_de_final: PantallaDeFinal = _montar(tamano, FINAL)
			pantalla_de_final.mostrar(final)
			await await_idle_frame()
			fallas.append_array(_fallas(pantalla_de_final, tamano, null, true))
			pantalla_de_final.queue_free()
	assert_array(fallas).is_empty()


func test_cambiar_el_modo_con_la_pantalla_abierta_cambia_su_diseno() -> void:  # AC-PLY-303
	_detector.preferir(M.TECLADO_Y_MOUSE)
	var pausa: MenuDePausa = _montar(APAISADO, PAUSA)
	pausa.mostrar()
	await _asentar()
	var marco := pausa.get("_marco") as Control
	assert_vector(marco.size).is_equal(LienzoDeManada.TAMANO_DEL_DISENO)
	_detector.preferir(M.TACTIL)
	pausa.get_viewport().size_changed.emit()
	await _asentar()
	assert_bool(pausa.visible).is_true()
	assert_bool(marco.size.x > LienzoDeManada.TAMANO_DEL_DISENO.x).is_true()
	assert_array(_fallas(pausa, APAISADO)).is_empty()
	_detector.preferir(M.TECLADO_Y_MOUSE)
	pausa.get_viewport().size_changed.emit()
	await _asentar()
	assert_vector(marco.size).is_equal(LienzoDeManada.TAMANO_DEL_DISENO)


func test_sin_modo_tactil_el_apaisado_sigue_en_el_lienzo_de_siempre() -> void:  # AC-PLY-304
	_detector.preferir(M.TECLADO_Y_MOUSE)
	for tamano: Vector2i in [APAISADO, TABLET, ESCRITORIO]:
		var pausa: MenuDePausa = _montar(tamano, PAUSA)
		pausa.mostrar()
		var configuraciones: PantallaDeConfiguraciones = _montar(tamano, CONFIGURACIONES)
		configuraciones.preparar(Preferencias.new())
		configuraciones.abrir()
		await _asentar()
		for pantalla: Node in [pausa, configuraciones]:
			var marco := pantalla.get("_marco") as Control
			assert_vector(marco.size).is_equal(LienzoDeManada.TAMANO_DEL_DISENO)


# AC-INV-260
func test_la_reflexion_muestra_cada_hipotesis_adentro_y_tocable() -> void:
	var fallas: Array[String] = []
	var expediente := Expediente.new(CasoDeInvestigacion.de_la_partida())
	expediente.registrar("2A")
	var reflexion := ReflexionDeCierre.para(4, expediente)
	reflexion.empezar()
	for tamano: Vector2i in TAMANOS:
		var pantalla: PantallaDeHipotesis = _montar(tamano, HIPOTESIS)
		for _opcion: int in reflexion.opciones().size():
			pantalla.mostrar(reflexion)
			await await_idle_frame()
			fallas.append_array(_fallas(pantalla, tamano, null, true))
			reflexion.siguiente()
	assert_array(fallas).is_empty()
