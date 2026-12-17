## Las pantallas con lista en apaisado táctil: una columna fija a la izquierda con sus secciones o
## «Volver», el contenido que se desplaza a la derecha, el margen del marco y un ancho de lectura.
## Se prueba en los teléfonos apaisados con y sin la barra del navegador, y en una tablet.
extends "res://test/ui/interrupciones/apoyo_del_apaisado_tactil.gd"

const SIN_BARRA := Vector2i(915, 412)
const APAISADOS: Array[Vector2i] = [APAISADO_BAJO, CON_BARRA, SIN_BARRA, APAISADO, TABLET]
const SECCIONES: Array[StringName] = [&"PISTAS", &"FINALES", &"LOGROS"]
const VERTICAL := Vector2i(390, 844)

var _ajuste: AjusteDePreferencias = null


func after_test() -> void:
	if is_instance_valid(_ajuste):
		_ajuste.aplicar(Preferencias.new())
	await super()


func _escala(tamano: Vector2i) -> float:
	return LienzoDelTelefono.escala_en(Vector2(tamano))


## Con `alternadas`, sólo se descubre una pista de cada dos: la grilla mezcla tarjetas con foto y
## tarjetas bloqueadas.
## «Volver» queda en la mitad derecha, debajo de la lista, dentro del margen y sin pasar del ancho
## de la columna lateral.
func _volver_abajo_a_la_derecha(
	tamano: Vector2i, volver: Rect2, lista: Rect2, debajo_de_la_lista: bool = true
) -> Array[String]:
	var fallas: Array[String] = []
	var escala := _escala(tamano)
	var segura := Telefono.area(tamano)
	var margen := LienzoDelTelefono.MARGEN * escala
	if debajo_de_la_lista and volver.position.y < lista.end.y - TOLERANCIA:
		fallas.append("%s Volver pisa la lista" % tamano)
	if volver.get_center().x < segura.get_center().x:
		fallas.append("%s Volver no queda a la derecha" % tamano)
	if segura.end.x - volver.end.x < margen - TOLERANCIA:
		fallas.append("%s Volver toca el borde derecho" % tamano)
	if volver.size.x > LienzoDelTelefono.ANCHO_DE_LA_BARRA_LATERAL * escala + TOLERANCIA:
		fallas.append("%s Volver mide %.1f" % [tamano, volver.size.x])
	return fallas


func _logros(tamano: Vector2i, alternadas: bool = false) -> PantallaDeLogros:
	var logros := Logros.new()
	var caso := CasoDeInvestigacion.de_la_partida()
	var vistas := 0
	for pista: Pista in caso.pistas:
		if pista.deja_nota():
			vistas += 1
			if not alternadas or vistas % 2 == 0:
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


## Los botones y los campos que se ven, que son los que llevan borde.
func _con_borde(raiz: Node) -> Array[Control]:
	var todos: Array[Control] = []
	for nodo: Node in raiz.find_children("*", "Control", true, false):
		var control := nodo as Control
		if (control is BaseButton or control is LineEdit) and control.is_visible_in_tree():
			todos.append(control)
	return todos


## Lo que mide el borde del control, en píxeles de la pantalla.
func _borde_en_pantalla(control: Control) -> float:
	var estilo := control.get_theme_stylebox(&"normal") as StyleBoxFlat
	return estilo.get_border_width(SIDE_LEFT) * control.get_global_transform().get_scale().y


## Lo que mide el borde de un botón en el tema, como lo escribe el archivo.
func _borde_del_archivo() -> int:
	var tema: Theme = ResourceLoader.load(
		LienzoDelTelefono.TEMA.resource_path, "Theme", ResourceLoader.CACHE_MODE_IGNORE
	)
	return (tema.get_stylebox(&"normal", &"Button") as StyleBoxFlat).get_border_width(SIDE_LEFT)


func _x_distintas(entradas: Array[BoxContainer]) -> int:
	var xs: Dictionary[int, bool] = {}
	for entrada: BoxContainer in entradas:
		xs[roundi(entrada.get_global_rect().position.x)] = true
	return xs.size()


func test_botones_y_campos_llevan_un_borde_de_un_pixel_en_apaisado_tactil() -> void:  # AC-PLY-308
	var fallas: Array[String] = []
	var menu := _menu(APAISADOS[0])
	var vista_del_menu := menu.get_viewport() as SubViewport
	for tamano: Vector2i in APAISADOS:
		vista_del_menu.size = tamano
		var pantallas: Array[Node] = [menu, _montar(tamano, PAUSA), _logros(tamano)]
		(pantallas[1] as MenuDePausa).mostrar()
		pantallas.append(_configuraciones(tamano))
		for hay_sesion: bool in [false, true]:
			var cuenta: PantallaDeCuenta = _montar(tamano, CUENTA)
			cuenta.abrir("alguien@ejemplo.com", hay_sesion)
			pantallas.append(cuenta)
		await _asentar()
		var campos := 0
		for pantalla: Node in pantallas:
			for control: Control in _con_borde(pantalla):
				campos += 1 if control is LineEdit else 0
				if _borde_en_pantalla(control) < LienzoDelTelefono.PIXELES_DEL_BORDE - TOLERANCIA:
					fallas.append(
						"%s %s: borde de %.2f" % [tamano, control.name, _borde_en_pantalla(control)]
					)
		if campos == 0:
			fallas.append("%s ninguna pantalla muestra un campo" % tamano)
	assert_array(fallas).is_empty()


func test_escritorio_y_vertical_conservan_el_borde_del_tema() -> void:  # AC-PLY-304
	var del_archivo := _borde_del_archivo()
	for tamano: Vector2i in [ESCRITORIO, VERTICAL]:
		_detector.preferir(M.TECLADO_Y_MOUSE if tamano == ESCRITORIO else M.TACTIL)
		var pantalla := _logros(tamano)
		var cuenta: PantallaDeCuenta = _montar(tamano, CUENTA)
		cuenta.abrir("alguien@ejemplo.com", false)
		await _asentar()
		for raiz: Node in [pantalla, cuenta]:
			for control: Control in _con_borde(raiz):
				var estilo := control.get_theme_stylebox(&"normal") as StyleBoxFlat
				assert_int(estilo.get_border_width(SIDE_LEFT)).is_equal(del_archivo)


func test_el_brillo_y_la_letra_se_aplican_con_una_pantalla_tactil_abierta() -> void:  # AC-CFG-007
	_ajuste = auto_free(AjusteDePreferencias.new())
	add_child(_ajuste)
	var pantalla := _logros(APAISADO)
	await _asentar()
	var volver := pantalla.get("_volver") as Button
	var letra := volver.get_theme_font_size(&"font_size")
	var preferencias := Preferencias.new()
	preferencias.poner(C.BRILLO, 50.0)
	preferencias.poner(C.TEXTOS, 1.5)
	_ajuste.aplicar(preferencias)
	assert_float(pantalla.marco().modulate.r).is_equal_approx(0.5, 1e-5)
	assert_int(volver.get_theme_font_size(&"font_size")).is_equal(roundi(letra * 1.5))


func test_logros_secciones_a_la_izquierda_y_volver_a_la_derecha() -> void:  # AC-PLY-307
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
		fallas.append_array(_volver_abajo_a_la_derecha(tamano, volver, lista))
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
			# La sección entra deslizándose: se mide ya asentada.
			pantalla.call("_terminar_la_entrada")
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


func test_cada_pista_ocupa_una_celda_igual_este_o_no_desbloqueada() -> void:  # AC-ACH-020
	var fallas: Array[String] = []
	for tamano: Vector2i in APAISADOS:
		var pantalla := _logros(tamano, true)
		await _asentar()
		var entradas := pantalla.entradas(&"PISTAS")
		var primera := (entradas[0].get_child(0) as Control).get_global_rect().size
		var bloqueadas := 0
		for indice: int in entradas.size():
			var imagen := entradas[indice].get_child(0) as TextureRect
			if imagen.texture == PantallaDeLogros.IMAGEN_BLOQUEADA:
				bloqueadas += 1
			var caja := imagen.get_global_rect()
			if caja.size.distance_to(primera) > TOLERANCIA:
				fallas.append(
					"%s la pista %d mide %s y no %s" % [tamano, indice, caja.size, primera]
				)
			for otra: BoxContainer in entradas:
				var desnivel := absf(
					(
						otra.get_global_rect().position.y
						- entradas[indice].get_global_rect().position.y
					)
				)
				if desnivel > TOLERANCIA and desnivel < primera.y / 2.0:
					fallas.append("%s la pista %d no queda alineada arriba" % [tamano, indice])
		if bloqueadas == 0 or bloqueadas == entradas.size():
			fallas.append("%s la grilla no mezcla pistas bloqueadas y descubiertas" % tamano)
		var proporcion := primera.x / primera.y
		if proporcion < PantallaDeLogros.PROPORCION_DE_LA_TARJETA - 0.01:
			fallas.append("%s la imagen tiene proporción %.2f" % [tamano, proporcion])
	assert_array(fallas).is_empty()


func test_tocar_una_seccion_la_hace_entrar_deslizandose_desde_su_lado() -> void:  # AC-ACH-020
	var pantalla := _logros(APAISADO)
	await _asentar()
	var secciones := pantalla.get_node("Fondo/Panel/Secciones") as Control
	var columnas := pantalla.get_node("Fondo/Panel/Desplazador/Columnas") as Control
	for indice: int in [2, 0]:
		(secciones.get_child(indice) as Button).pressed.emit()
		var llegada := columnas.get_child(indice) as Control
		var sentido := 1 if indice == 2 else -1
		assert_float(llegada.position.x * sentido).is_greater(0.0)
		await await_millis(1500)
		assert_float(llegada.position.x).is_equal(0.0)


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


func test_configuraciones_filas_a_la_izquierda_y_volver_a_la_derecha() -> void:  # AC-PLY-307
	var fallas: Array[String] = []
	for tamano: Vector2i in APAISADOS:
		var pantalla := _configuraciones(tamano)
		await _asentar()
		var escala := _escala(tamano)
		var segura := Telefono.area(tamano)
		var margen := LienzoDelTelefono.MARGEN * escala
		var volver := _caja(pantalla.get_node("Fondo/Panel/Volver") as Control)
		var lista := _caja(pantalla.get_node("Fondo/Panel/Desplazador") as Control)
		fallas.append_array(_volver_abajo_a_la_derecha(tamano, volver, lista, false))
		var barra := LienzoDelTelefono.ANCHO_DE_LA_BARRA_LATERAL * escala
		if lista.position.x - segura.position.x < margen - TOLERANCIA:
			fallas.append("%s la lista toca el borde izquierdo" % tamano)
		if lista.position.x - segura.position.x > barra:
			fallas.append("%s la lista deja una columna vacía a la izquierda" % tamano)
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
		var mensaje := pantalla.marco().get_node("Volver").get_parent().get_children()
		for nodo: Node in mensaje:
			var etiqueta := nodo as Label
			if etiqueta != null and etiqueta != pantalla.marco().get_node("Titulo"):
				var caja_mensaje := etiqueta.get_global_rect()
				if caja_mensaje.size.y <= 0.0:
					fallas.append("%s el mensaje de controles no tiene alto" % tamano)
				if caja_mensaje.intersects(volver):
					fallas.append("%s el mensaje pisa Volver" % tamano)
	assert_array(fallas).is_empty()


# AC-PLY-307
func test_logros_y_configuraciones_alojan_volver_en_la_solapa_del_pie_como_en_escritorio() -> void:
	var fallas: Array[String] = []
	for cual: String in [LOGROS, CONFIGURACIONES]:
		_detector.preferir(M.TECLADO_Y_MOUSE)
		var pc := _montar(ESCRITORIO, cual)
		pc.call("abrir")
		await _asentar()
		fallas.append_array(_volver_en_solapa_del_pie(pc, ESCRITORIO))
		_detector.preferir(M.TACTIL)
		for tamano: Vector2i in APAISADOS:
			var tactil := _montar(tamano, cual)
			tactil.call("abrir")
			await _asentar()
			fallas.append_array(_volver_en_solapa_del_pie(tactil, tamano))
	assert_array(fallas).is_empty()


## La misma relación geométrica que en escritorio: el pie envuelve a «Volver» por abajo y su borde
## superior cae entre el borde superior e inferior del botón, mientras la lista termina encima.
func _volver_en_solapa_del_pie(pantalla: Node, tamano: Vector2i) -> Array[String]:
	var fallas: Array[String] = []
	var pie := (pantalla.get_node("Fondo/Panel/Pie") as Control).get_global_rect()
	var volver := (pantalla.get_node("Fondo/Panel/Volver") as Control).get_global_rect()
	var lista := (pantalla.get_node("Fondo/Panel/Desplazador") as Control).get_global_rect()
	if not (volver.position.y < pie.position.y and pie.position.y < volver.end.y):
		fallas.append(
			(
				"%s %s: el pie (%s) no corta a la altura de Volver (%s)"
				% [tamano, pantalla.name, pie, volver]
			)
		)
	if pie.end.y <= volver.end.y + TOLERANCIA:
		fallas.append(
			(
				"%s %s: el borde inferior del pie (%s) no queda debajo de Volver (%s)"
				% [tamano, pantalla.name, pie, volver]
			)
		)
	if volver.position.x <= pie.position.x or volver.end.x >= pie.end.x:
		fallas.append("%s %s: Volver queda fuera del ancho del pie" % [tamano, pantalla.name])
	if lista.end.y > volver.position.y + TOLERANCIA:
		fallas.append(
			(
				"%s %s: la lista (%s) no termina encima de Volver (%s)"
				% [tamano, pantalla.name, lista, volver]
			)
		)
	return fallas
