## Los menús en un teléfono con isla, en vertical y apaisado: lo que se lee y se toca queda dentro
## del área segura y el marco no cruza un botón. En vertical, además, el bloque va centrado en el
## alto y, encima de otra pantalla, el fondo la tapa. En apaisado el marco del diseño entero va
## centrado en el área segura, con el título arriba como lo dibuja.
extends GdUnitTestSuite

const Telefono := preload("res://test/area_segura_del_telefono.gd")
const PAUSA := "res://src/ui/interrupciones/menu_de_pausa.tscn"
const CONFIGURACIONES := "res://src/ui/interrupciones/pantalla_de_configuraciones.tscn"
const LOGROS := "res://src/ui/interrupciones/pantalla_de_logros.tscn"
const CUENTA := "res://src/ui/interrupciones/pantalla_de_cuenta.tscn"
const CONTROLES := "res://src/ui/interrupciones/pantalla_de_controles.tscn"
const CARGA := "res://src/ui/interrupciones/pantalla_de_carga.tscn"
const MENU := "res://src/escenas/menu_de_inicio.tscn"
## Lo opaco que tiene que ser el fondo para que no se lea lo de atrás.
const OPACIDAD_QUE_TAPA := 0.95

var _ruta: String


func before_test() -> void:
	Telefono.simular()
	_ruta = create_temp_dir("menu_en_el_area_segura").path_join("partida.guardado")


func after_test() -> void:
	AreaSegura.olvidar()
	await await_idle_frame()


func _montar(tamano: Vector2i, escena: String) -> Node:
	var pantalla: Node = load(escena).instantiate()
	auto_free(Telefono.vista(self, tamano)).add_child(pantalla)
	return pantalla


func _asentar() -> void:
	for _cuadro: int in 4:
		await get_tree().process_frame


func _fallas(
	pantalla: Node, tamano: Vector2i, centrada: bool, tambien: Array[Control] = []
) -> Array[String]:
	var fallas := Telefono.fuera_del_area(pantalla, tamano)
	fallas.append_array(Telefono.marco_cruzado(pantalla, tamano))
	var corrido := Telefono.descentrado(pantalla, tamano, tambien)
	if centrada and tamano.x < tamano.y and corrido > Telefono.DESCENTRADO_ADMITIDO:
		fallas.append("%s descentrado en %.2f del alto" % [tamano, corrido])
	return fallas


## Algún fondo visible cubre la pantalla entera y no deja leer lo de atrás.
func _tapa_lo_de_atras(pantalla: Node, tamano: Vector2i) -> bool:
	var entera := Rect2(Vector2.ZERO, Vector2(tamano)).grow(-0.5)
	for fondo: ColorRect in pantalla.find_children("*", "ColorRect", true, false):
		if fondo.is_visible_in_tree() and fondo.get_global_rect().encloses(entera):
			if fondo.color.a * fondo.modulate.a >= OPACIDAD_QUE_TAPA - 0.001:
				return true
	return false


## Una línea más fina que un píxel de la pantalla se pierde a tramos: de la solapa quedaba sólo
## la diagonal.
func _lineas_finas(raiz: Node, tamano: Vector2i) -> Array[String]:
	var fallas: Array[String] = []
	var vistas := 0
	for linea: CabeceraConSolapa in raiz.find_children("*", "CabeceraConSolapa", true, false):
		if not linea.is_visible_in_tree():
			continue
		vistas += 1
		var escala := linea.get_global_transform_with_canvas().get_scale()
		var en_pantalla := linea.ancho_trazado * minf(absf(escala.x), absf(escala.y))
		if is_nan(en_pantalla) or en_pantalla < 1.0:
			fallas.append("%s %s mide %.2f píxeles" % [tamano, linea.name, en_pantalla])
	if vistas == 0:
		fallas.append("%s %s sin líneas a la vista" % [tamano, raiz.name])
	return fallas


func test_las_lineas_del_marco_miden_al_menos_un_pixel() -> void:
	var fallas: Array[String] = []
	for tamano: Vector2i in Telefono.TAMANOS:
		var menu: Control = load(MENU).instantiate()
		(menu.get("_guardado") as Guardado).ruta = _ruta
		menu.set("_menu_de_la_web", true)
		auto_free(Telefono.vista(self, tamano)).add_child(menu)
		var pausa: MenuDePausa = _montar(tamano, PAUSA)
		pausa.mostrar()
		await _asentar()
		fallas.append_array(_lineas_finas(menu, tamano))
		fallas.append_array(_lineas_finas(pausa, tamano))
	assert_array(fallas).is_empty()


func test_la_pausa_va_junta_y_centrada_en_el_area_segura_y_tapa_lo_de_atras() -> void:
	var fallas: Array[String] = []
	for tamano: Vector2i in Telefono.TAMANOS:
		var pausa: MenuDePausa = _montar(tamano, PAUSA)
		pausa.mostrar()
		await _asentar()
		fallas.append_array(_fallas(pausa, tamano, true))
		if not _tapa_lo_de_atras(pausa, tamano):
			fallas.append("%s la pausa deja leer lo de atrás" % tamano)
	assert_array(fallas).is_empty()


func test_configuraciones_queda_en_el_area_segura_y_tapa_lo_de_atras() -> void:
	var fallas: Array[String] = []
	for tamano: Vector2i in Telefono.TAMANOS:
		var pantalla: PantallaDeConfiguraciones = _montar(tamano, CONFIGURACIONES)
		pantalla.preparar(Preferencias.new())
		pantalla.abrir()
		await _asentar()
		fallas.append_array(_fallas(pantalla, tamano, true))
		if tamano.x < tamano.y and not _tapa_lo_de_atras(pantalla, tamano):
			fallas.append("%s configuraciones deja leer lo de atrás" % tamano)
	assert_array(fallas).is_empty()


func test_los_logros_quedan_en_el_area_segura_y_tapan_lo_de_atras() -> void:
	var fallas: Array[String] = []
	for tamano: Vector2i in Telefono.TAMANOS:
		var pantalla: PantallaDeLogros = _montar(tamano, LOGROS)
		pantalla.preparar(Logros.new(), CasoDeInvestigacion.de_la_partida())
		pantalla.abrir()
		await _asentar()
		fallas.append_array(_fallas(pantalla, tamano, true))
		if tamano.x < tamano.y and not _tapa_lo_de_atras(pantalla, tamano):
			fallas.append("%s logros deja leer lo de atrás" % tamano)
	assert_array(fallas).is_empty()


## Pidiendo el email el bloque sube sobre el teclado (AC-CLD-032): se centra sólo con sesión.
func test_la_cuenta_va_centrada_en_el_area_segura_y_tapa_lo_de_atras() -> void:
	var fallas: Array[String] = []
	for tamano: Vector2i in Telefono.TAMANOS:
		for hay_sesion: bool in [false, true]:
			var pantalla: PantallaDeCuenta = _montar(tamano, CUENTA)
			pantalla.abrir("alguien@ejemplo.com", hay_sesion)
			await _asentar()
			fallas.append_array(_fallas(pantalla, tamano, hay_sesion))
			if tamano.x < tamano.y and not _tapa_lo_de_atras(pantalla, tamano):
				fallas.append("%s la cuenta deja leer lo de atrás" % tamano)
	assert_array(fallas).is_empty()


func test_los_controles_quedan_en_el_area_segura_y_tapan_lo_de_atras() -> void:
	var fallas: Array[String] = []
	for tamano: Vector2i in Telefono.TAMANOS:
		for cual: DibujoDeDispositivo.Dispositivo in DibujoDeDispositivo.Dispositivo.values():
			var pantalla: PantallaDeControles = _montar(tamano, CONTROLES)
			pantalla.preparar(AsignacionDeControles.new())
			pantalla.poner_joystick_conectado(true)
			pantalla.abrir()
			pantalla.elegir_pestana(cual)
			await _asentar()
			fallas.append_array(_fallas(pantalla, tamano, true))
			if tamano.x < tamano.y and not _tapa_lo_de_atras(pantalla, tamano):
				fallas.append("%s los controles dejan leer lo de atrás" % tamano)
	assert_array(fallas).is_empty()


func test_la_carga_va_centrada_en_el_area_segura() -> void:
	var fallas: Array[String] = []
	for tamano: Vector2i in Telefono.TAMANOS:
		var carga: PantallaDeCarga = _montar(tamano, CARGA)
		carga.mostrar()
		carga.pintar(0.5)
		carga.contar_preparacion(999, 999)
		await _asentar()
		fallas.append_array(_fallas(carga, tamano, true))
	assert_array(fallas).is_empty()


func test_el_menu_de_inicio_va_centrado_con_el_logo_sin_estirar() -> void:
	var fallas: Array[String] = []
	for tamano: Vector2i in Telefono.TAMANOS:
		var menu: Control = load(MENU).instantiate()
		(menu.get("_guardado") as Guardado).ruta = _ruta
		menu.set("_menu_de_la_web", true)
		auto_free(Telefono.vista(self, tamano)).add_child(menu)
		await _asentar()
		var logo := menu.get_node("Marco/Titulo") as TextureRect
		fallas.append_array(_fallas(menu.get_node("Marco"), tamano, true, [logo]))
		var dibujado := logo.get_global_rect()
		var esperado := logo.texture.get_size().aspect()
		var estirado := logo.stretch_mode == TextureRect.STRETCH_SCALE
		if estirado and absf(dibujado.size.aspect() - esperado) > 0.02 * esperado:
			fallas.append("%s el logo se estira" % tamano)
		if not Telefono.area(tamano).grow(0.5).encloses(dibujado):
			fallas.append("%s el logo sale del área segura" % tamano)
	assert_array(fallas).is_empty()
