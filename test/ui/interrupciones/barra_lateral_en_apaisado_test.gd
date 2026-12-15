## Las pantallas con lista en apaisado táctil: una columna fija a la izquierda con sus secciones o
## «Volver», el contenido que se desplaza a la derecha, el margen del marco y un ancho de lectura.
## Se prueba en los teléfonos apaisados con y sin la barra del navegador, y en una tablet.
extends "res://test/ui/interrupciones/apoyo_del_apaisado_tactil.gd"

const SIN_BARRA := Vector2i(915, 412)
const CON_BARRA := Vector2i(915, 340)
const APAISADOS: Array[Vector2i] = [CON_BARRA, SIN_BARRA, APAISADO, TABLET]
const SECCIONES: Array[StringName] = [&"PISTAS", &"FINALES", &"LOGROS"]


func _escala(tamano: Vector2i) -> float:
	return LienzoDelTelefono.escala_en(Vector2(tamano))


func _logros(tamano: Vector2i) -> PantallaDeLogros:
	var logros := Logros.new()
	var caso := CasoDeInvestigacion.de_la_partida()
	for pista: Pista in caso.pistas:
		if pista.deja_nota():
			logros.descubrir_pista(pista.identidad)
	for logro: Logros.Logro in Logros.Logro.values():
		logros.desbloquear(logro)
	var pantalla: PantallaDeLogros = _montar(tamano, LOGROS)
	pantalla.preparar(logros, caso)
	pantalla.abrir()
	return pantalla


func _configuraciones(tamano: Vector2i) -> PantallaDeConfiguraciones:
	var pantalla: PantallaDeConfiguraciones = _montar(tamano, CONFIGURACIONES)
	pantalla.preparar(_preferencias())
	pantalla.abrir()
	return pantalla


func _menu(tamano: Vector2i) -> Control:
	var menu: Control = load(MENU).instantiate()
	(menu.get("_guardado") as Guardado).ruta = _ruta
	menu.set("_menu_de_la_web", true)
	auto_free(Telefono.vista(self, tamano)).add_child(menu)
	return menu


func _botones(raiz: Node) -> Array[BaseButton]:
	var todos: Array[BaseButton] = []
	for nodo: Node in raiz.find_children("*", "BaseButton", true, false):
		var boton := nodo as BaseButton
		if boton.is_visible_in_tree():
			todos.append(boton)
	return todos


func _caja(control: Control) -> Rect2:
	return Telefono.lo_visible(control)


func _x_distintas(entradas: Array[BoxContainer]) -> int:
	var xs: Dictionary[int, bool] = {}
	for entrada: BoxContainer in entradas:
		xs[roundi(entrada.get_global_rect().position.x)] = true
	return xs.size()


func test_los_bordes_de_los_botones_miden_un_pixel_en_apaisado_tactil() -> void:  # AC-PLY-308
	var fallas: Array[String] = []
	for tamano: Vector2i in APAISADOS:
		var pantallas: Array[Node] = [_menu(tamano), _montar(tamano, PAUSA), _logros(tamano)]
		(pantallas[1] as MenuDePausa).mostrar()
		pantallas.append(_configuraciones(tamano))
		await _asentar()
		for pantalla: Node in pantallas:
			for boton: BaseButton in _botones(pantalla):
				var estilo := boton.get_theme_stylebox(&"normal") as StyleBoxFlat
				var borde := (
					estilo.get_border_width(SIDE_LEFT) * boton.get_global_transform().get_scale().y
				)
				if borde < LienzoDelTelefono.PIXELES_DEL_BORDE - TOLERANCIA:
					fallas.append("%s %s: borde de %.2f" % [tamano, boton.name, borde])
	assert_array(fallas).is_empty()


func test_en_escritorio_los_botones_conservan_el_borde_del_tema() -> void:  # AC-PLY-304
	_detector.preferir(M.TECLADO_Y_MOUSE)
	var pantalla := _logros(ESCRITORIO)
	await _asentar()
	var del_tema := LienzoDelTelefono.TEMA.get_stylebox(&"normal", &"Button") as StyleBoxFlat
	for boton: BaseButton in _botones(pantalla):
		var estilo := boton.get_theme_stylebox(&"normal") as StyleBoxFlat
		assert_int(estilo.get_border_width(SIDE_LEFT)).is_equal(
			del_tema.get_border_width(SIDE_LEFT)
		)


func test_logros_pone_sus_secciones_a_la_izquierda_y_volver_en_esa_columna() -> void:  # AC-PLY-307
	var fallas: Array[String] = []
	for tamano: Vector2i in APAISADOS:
		var pantalla := _logros(tamano)
		await _asentar()
		var escala := _escala(tamano)
		var segura := Telefono.area(tamano)
		var secciones := pantalla.get_node("Fondo/Panel/Secciones") as Control
		var botones: Array[Button] = []
		for hijo: Node in secciones.get_children():
			botones.append(hijo as Button)
		if botones.size() != SECCIONES.size():
			fallas.append("%s hay %d secciones" % [tamano, botones.size()])
			continue
		var lista := _caja(pantalla.get_node("Fondo/Panel/Desplazador") as Control)
		var volver := _caja(pantalla.get_node("Fondo/Panel/Volver") as Control)
		var margen := LienzoDelTelefono.MARGEN * escala
		var barra := LienzoDelTelefono.ANCHO_DE_LA_BARRA_LATERAL * escala
		for boton: Button in botones:
			var caja := _caja(boton)
			if caja.end.x > lista.position.x:
				fallas.append("%s %s pasa del contenido" % [tamano, boton.text])
			if caja.position.x - segura.position.x < margen - TOLERANCIA:
				fallas.append("%s %s toca el borde izquierdo" % [tamano, boton.text])
			if caja.size.x > barra + TOLERANCIA:
				fallas.append("%s %s mide %.1f de ancho" % [tamano, boton.text, caja.size.x])
			if volver.position.y < caja.end.y:
				fallas.append("%s Volver queda sobre %s" % [tamano, boton.text])
		if volver.size.x > barra + TOLERANCIA or volver.end.x > lista.position.x:
			fallas.append(
				"%s Volver mide %.1f y termina en %.1f" % [tamano, volver.size.x, volver.end.x]
			)
		if lista.position.x - volver.end.x < 0.0:
			fallas.append("%s el contenido pisa a Volver" % tamano)
		if segura.end.x - lista.end.x < margen - TOLERANCIA:
			fallas.append("%s el contenido toca el borde derecho" % tamano)
	assert_array(fallas).is_empty()


func test_logros_reparte_cada_seccion_en_dos_o_tres_columnas_segun_el_ancho() -> void:  # AC-PLY-307
	var fallas: Array[String] = []
	for tamano: Vector2i in APAISADOS:
		var pantalla := _logros(tamano)
		await _asentar()
		var escala := _escala(tamano)
		var lista := pantalla.get_node("Fondo/Panel/Desplazador") as Control
		var esperadas := LienzoDelTelefono.columnas_de_la_grilla(lista.size.x)
		for seccion: StringName in [&"FINALES", &"LOGROS"]:
			pantalla.call("_ir_a_la_seccion", SECCIONES.find(seccion))
			await _asentar()
			var entradas := pantalla.entradas(seccion)
			if _x_distintas(entradas) != esperadas:
				fallas.append(
					(
						"%s %s: %d columnas, esperaba %d"
						% [tamano, seccion, _x_distintas(entradas), esperadas]
					)
				)
			for entrada: BoxContainer in entradas:
				if entrada.get_global_rect().end.x > lista.get_global_rect().end.x + TOLERANCIA:
					fallas.append("%s %s pasa del ancho de la lista" % [tamano, seccion])
		assert_bool(esperadas >= LienzoDelTelefono.COLUMNAS_MINIMAS).is_true()
		assert_bool(esperadas <= LienzoDelTelefono.COLUMNAS_MAXIMAS).is_true()
		assert_float(escala).is_greater(0.0)
	assert_array(fallas).is_empty()


func test_tocar_una_seccion_la_muestra_y_las_otras_se_ocultan() -> void:  # AC-PLY-307
	var pantalla := _logros(APAISADO)
	await _asentar()
	var secciones := pantalla.get_node("Fondo/Panel/Secciones") as Control
	for indice: int in SECCIONES.size():
		(secciones.get_child(indice) as Button).pressed.emit()
		await _asentar()
		assert_str(pantalla.seccion_actual()).is_equal(SECCIONES[indice])
		for otra: int in SECCIONES.size():
			var visible := (
				(pantalla.get_node("Fondo/Panel/Desplazador/Columnas").get_child(otra) as Control)
				. visible
			)
			assert_bool(visible).is_equal(otra == indice)


func test_logros_en_apaisado_no_trae_las_flechas_ni_los_puntos() -> void:  # AC-PLY-307
	var pantalla := _logros(APAISADO)
	await _asentar()
	assert_bool((pantalla.get_node("Fondo/Panel/Navegacion") as Control).visible).is_false()
	assert_bool((pantalla.get_node("Fondo/Panel/Puntos") as Control).visible).is_false()


func test_configuraciones_pone_volver_a_la_izquierda_y_limita_las_filas() -> void:  # AC-PLY-307
	var fallas: Array[String] = []
	for tamano: Vector2i in APAISADOS:
		var pantalla := _configuraciones(tamano)
		await _asentar()
		var escala := _escala(tamano)
		var segura := Telefono.area(tamano)
		var margen := LienzoDelTelefono.MARGEN * escala
		var volver := _caja(pantalla.get_node("Fondo/Panel/Volver") as Control)
		var lista := _caja(pantalla.get_node("Fondo/Panel/Desplazador") as Control)
		if volver.size.x > LienzoDelTelefono.ANCHO_DE_LA_BARRA_LATERAL * escala + TOLERANCIA:
			fallas.append("%s Volver mide %.1f" % [tamano, volver.size.x])
		if volver.end.x > lista.position.x:
			fallas.append("%s Volver pisa la lista" % tamano)
		if volver.position.x - segura.position.x < margen - TOLERANCIA:
			fallas.append("%s Volver toca el borde izquierdo" % tamano)
		if segura.end.x - lista.end.x < margen - TOLERANCIA:
			fallas.append("%s la lista toca el borde derecho" % tamano)
		for fila: Container in pantalla.filas():
			var ancho := fila.get_global_rect().size.x
			if ancho > LienzoDelTelefono.ANCHO_DE_LECTURA * escala + TOLERANCIA:
				fallas.append("%s una fila mide %.1f" % [tamano, ancho])
	assert_array(fallas).is_empty()


func test_la_pausa_y_la_cuenta_no_pasan_del_ancho_de_lectura() -> void:  # AC-PLY-308
	var fallas: Array[String] = []
	for tamano: Vector2i in APAISADOS:
		var escala := _escala(tamano)
		var maximo := LienzoDelTelefono.ANCHO_DE_LECTURA * escala + TOLERANCIA
		var pausa: MenuDePausa = _montar(tamano, PAUSA)
		pausa.mostrar()
		var cuenta: PantallaDeCuenta = _montar(tamano, CUENTA)
		cuenta.abrir("", false)
		await _asentar()
		for pantalla: Node in [pausa, cuenta]:
			for boton: BaseButton in _botones(pantalla):
				if boton.get_global_rect().size.x > maximo:
					fallas.append(
						"%s %s mide %.1f" % [tamano, boton.name, boton.get_global_rect().size.x]
					)
	assert_array(fallas).is_empty()


func test_controles_reparte_pestanas_volver_y_lista() -> void:  # AC-PLY-307
	var fallas: Array[String] = []
	for tamano: Vector2i in APAISADOS:
		var pantalla: PantallaDeControles = _montar(tamano, CONTROLES)
		pantalla.preparar(_preferencias().controles())
		pantalla.abrir()
		await _asentar()
		var escala := _escala(tamano)
		var segura := Telefono.area(tamano)
		var margen := LienzoDelTelefono.MARGEN * escala
		var barra := LienzoDelTelefono.ANCHO_DE_LA_BARRA_LATERAL * escala
		var volver := _caja(pantalla.get_node("Fondo/Panel/Volver") as Control)
		var lista := _caja(pantalla.get_node("Fondo/Panel/Desplazador") as Control)
		var pestanas: Array[Button] = []
		for nodo: Node in pantalla.find_children("*", "Button", true, false):
			var boton := nodo as Button
			if boton.toggle_mode and boton.is_visible_in_tree():
				pestanas.append(boton)
		if pestanas.size() != PantallaDeControles.PESTANAS.size():
			fallas.append("%s hay %d pestañas" % [tamano, pestanas.size()])
		for boton: Button in pestanas:
			var caja := _caja(boton)
			if caja.end.x > lista.position.x or caja.size.x > barra + TOLERANCIA:
				fallas.append(
					"%s una pestaña mide %.1f y termina en %.1f" % [tamano, caja.size.x, caja.end.x]
				)
			if caja.position.x - segura.position.x < margen - TOLERANCIA:
				fallas.append("%s una pestaña toca el borde izquierdo" % tamano)
			if volver.position.y < caja.end.y:
				fallas.append("%s Volver queda sobre una pestaña" % tamano)
		if volver.size.x > barra + TOLERANCIA or volver.end.x > lista.position.x:
			fallas.append("%s Volver mide %.1f" % [tamano, volver.size.x])
		if segura.end.x - lista.end.x < margen - TOLERANCIA:
			fallas.append("%s la lista toca el borde derecho" % tamano)
	assert_array(fallas).is_empty()
