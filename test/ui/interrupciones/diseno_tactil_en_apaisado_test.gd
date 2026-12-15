## Los menús y las lecturas con el modo táctil en un teléfono apaisado (844×390) y en una tablet
## (1180×820): se acierta con el dedo, se lee sin zoom y nada sale del área segura. Se mide en
## puntos, y un punto es un píxel de la vista.
extends GdUnitTestSuite

const Telefono := preload("res://test/area_segura_del_telefono.gd")
const M := ModoDeEntrada.Modo
const C := Preferencias.Campo
const D := DibujoDeDispositivo.Dispositivo
const PAUSA := "res://src/ui/interrupciones/menu_de_pausa.tscn"
const CONFIGURACIONES := "res://src/ui/interrupciones/pantalla_de_configuraciones.tscn"
const LOGROS := "res://src/ui/interrupciones/pantalla_de_logros.tscn"
const CUENTA := "res://src/ui/interrupciones/pantalla_de_cuenta.tscn"
const CONTROLES := "res://src/ui/interrupciones/pantalla_de_controles.tscn"
const CARGA := "res://src/ui/interrupciones/pantalla_de_carga.tscn"
const MENU := "res://src/escenas/menu_de_inicio.tscn"
const INSTRUCCIONES := "res://src/ui/interrupciones/pantalla_de_instrucciones.tscn"
const PERSIANA := "res://src/ui/interrupciones/persiana_de_la_noche.tscn"
const EPILOGO := "res://src/ui/interrupciones/pantalla_de_epilogo.tscn"
const FINAL := "res://src/ui/interrupciones/pantalla_de_final.tscn"
const HIPOTESIS := "res://src/ui/interrupciones/pantalla_de_hipotesis.tscn"
const GUION := preload("res://src/dominio/investigacion/conversacion_con_el_jefe.tres")
const APAISADO := Vector2i(844, 390)
const TABLET := Vector2i(1180, 820)
const TAMANOS: Array[Vector2i] = [APAISADO, TABLET]
const ESCRITORIO := Vector2i(1920, 1080)
## El lado mínimo de lo que se toca y la letra mínima de lo que se lee, en puntos.
const DEDO := 44.0
const LETRA := 16.0
const TOLERANCIA := 0.5
const FINALES: Array[FinalConPantalla.Cual] = [
	FinalConPantalla.Cual.DESPEDIDO,
	FinalConPantalla.Cual.EMPLEADO_ESTRESADO,
	FinalConPantalla.Cual.LOCURA_PARANOICA,
	FinalConPantalla.Cual.JEFE_SABOTEADOR,
	FinalConPantalla.Cual.JEFE_INCOMPETENTE,
]

var _detector: DetectorDeModoDeEntrada
var _ruta: String
var _avisos: int = 0


func before_test() -> void:
	DetectorDeModoDeEntrada.olvidar()
	_detector = auto_free(DetectorDeModoDeEntrada.new())
	add_child(_detector)
	_detector.preferir(M.TACTIL)
	# Las pantallas que cargan las preferencias del disco las vuelven a aplicar.
	ArchivoDePreferencias.new().escribir(_preferencias())
	Telefono.simular()
	_ruta = create_temp_dir("diseno_tactil_apaisado").path_join("partida.guardado")
	_avisos = 0


func after_test() -> void:
	Input.emulate_touch_from_mouse = false
	ArchivoDePreferencias.new().escribir(Preferencias.new())
	DetectorDeModoDeEntrada.olvidar()
	AreaSegura.olvidar()
	await await_idle_frame()


func _preferencias() -> Preferencias:
	var preferencias := Preferencias.new()
	preferencias.poner_modo_de_entrada(M.TACTIL)
	return preferencias


func _montar(tamano: Vector2i, escena: String) -> Node:
	var pantalla: Node = load(escena).instantiate()
	auto_free(Telefono.vista(self, tamano)).add_child(pantalla)
	return pantalla


func _asentar() -> void:
	for _cuadro: int in 4:
		await get_tree().process_frame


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
func _fallas(raiz: Node, tamano: Vector2i, salvo: Node = null) -> Array[String]:
	var fallas := Telefono.fuera_del_area(raiz, tamano)
	for control: Control in Telefono.leidos_y_tocados(raiz):
		if salvo != null and salvo.is_ancestor_of(control):
			continue
		var caja := Telefono.lo_visible(control)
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
	for tamano: Vector2i in TAMANOS:
		var menu := _menu(tamano)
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
					if control.get_global_rect().position.y < nombre.end.y - TOLERANCIA:
						fallas.append("%s un control queda sobre su nombre" % tamano)
	var ajuste_final: AjusteDePreferencias = auto_free(AjusteDePreferencias.new())
	add_child(ajuste_final)
	ajuste_final.aplicar(_preferencias())
	assert_array(fallas).is_empty()


func _arrastrar(pantalla: Node, desde: Vector2, hasta: Vector2) -> void:
	var ventana := pantalla.get_viewport()
	var apretar := InputEventMouseButton.new()
	apretar.button_index = MOUSE_BUTTON_LEFT
	apretar.button_mask = MOUSE_BUTTON_MASK_LEFT
	apretar.pressed = true
	await _puntero(ventana, apretar, desde)
	var antes := desde
	for paso: int in range(1, 11):
		var ahora := desde.lerp(hasta, paso / 10.0)
		var mover := InputEventMouseMotion.new()
		mover.button_mask = MOUSE_BUTTON_MASK_LEFT
		mover.relative = ahora - antes
		await _puntero(ventana, mover, ahora)
		antes = ahora
	var soltar := InputEventMouseButton.new()
	soltar.button_index = MOUSE_BUTTON_LEFT
	await _puntero(ventana, soltar, hasta)


func _puntero(ventana: Viewport, evento: InputEventMouse, donde: Vector2) -> void:
	evento.position = donde
	evento.global_position = donde
	ventana.push_input(evento, true)
	await get_tree().process_frame


# AC-CFG-081, AC-PLY-302
func test_la_lista_de_configuraciones_se_arrastra_y_volver_no_se_mueve() -> void:
	Input.emulate_touch_from_mouse = true
	var grande := _preferencias()
	grande.poner(C.TEXTOS, Preferencias.maximo(C.TEXTOS))
	var ajuste: AjusteDePreferencias = auto_free(AjusteDePreferencias.new())
	add_child(ajuste)
	ajuste.aplicar(grande)
	var pantalla: PantallaDeConfiguraciones = _montar(APAISADO, CONFIGURACIONES)
	pantalla.preparar(grande)
	pantalla.preferencias_cambiadas.connect(func(_p: Preferencias) -> void: _avisos += 1)
	pantalla.abrir()
	await _asentar()
	var lista: ScrollContainer = pantalla.get_node("Fondo/Panel/Desplazador")
	var volver := (pantalla.get_node("Fondo/Panel/Volver") as Control).get_global_rect()
	var nombre := (pantalla.filas()[2].get_child(0) as Control).get_global_rect().get_center()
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


func _instrucciones(tamano: Vector2i, ahora: Array[int]) -> PantallaDeInstrucciones:
	var pantalla: PantallaDeInstrucciones = _montar(tamano, INSTRUCCIONES)
	pantalla.set("_ahora", func() -> int: return ahora[0])
	return pantalla


func _avanzar_el_reloj(pantalla: Node, ahora: Array[int], microsegundos: int) -> void:
	var hasta := ahora[0] + microsegundos
	while ahora[0] < hasta:
		ahora[0] = mini(ahora[0] + 10000, hasta)
		pantalla.call("_process", 0.0)


func _deslizar(vista: Viewport, punto: Vector2, recorrido: Vector2) -> void:
	var toque := InputEventScreenTouch.new()
	toque.position = punto
	toque.pressed = true
	vista.push_input(toque, true)
	var gesto := InputEventScreenDrag.new()
	gesto.position = punto + recorrido
	gesto.relative = recorrido
	vista.push_input(gesto, true)
	toque.position = gesto.position
	toque.pressed = false
	vista.push_input(toque, true)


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
		fallas.append_array(_fallas(persiana, tamano))
		for final: FinalConPantalla.Cual in FINALES:
			for placa: EpilogosDeLosFinales.Placa in EpilogosDeLosFinales.placas_de(final):
				var epilogo: PantallaDeEpilogo = _montar(tamano, EPILOGO)
				var sola: Array[EpilogosDeLosFinales.Placa] = [placa]
				epilogo.mostrar(sola)
				epilogo.set_process(false)
				epilogo.avanzar(2.0 * RecorridoDelEpilogo.SEGUNDOS_DEL_FUNDIDO)
				await await_idle_frame()
				fallas.append_array(_fallas(epilogo, tamano))
				epilogo.queue_free()
			var pantalla_de_final: PantallaDeFinal = _montar(tamano, FINAL)
			pantalla_de_final.mostrar(final)
			await await_idle_frame()
			fallas.append_array(_fallas(pantalla_de_final, tamano))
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
			fallas.append_array(_fallas(pantalla, tamano))
			reflexion.siguiente()
	assert_array(fallas).is_empty()
