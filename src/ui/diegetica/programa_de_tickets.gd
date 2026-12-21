## El panel presenta tres renglones y publica los dos botones de la ficha.
class_name ProgramaDeTickets
extends CanvasLayer

signal borrado_pedido
signal impresion_pedida
signal boton_pulsado
signal eleccion_pedida(renglon: int, producto: Producto)

## El panel en vertical crece hasta que cada línea de la lista de productos alcanza para un dedo,
## y va centrado, sin pasar el ancho ni el alto libres. Los renglones suben debajo del título y
## los botones bajan al pie, donde llega el pulgar, siempre debajo de los renglones. Las medidas
## van en unidades del panel.
const TITULO_EN_VERTICAL := 40.0
const RENGLONES_EN_VERTICAL := 150.0
const AIRE_BAJO_LOS_BOTONES := 40.0
const ALTO_DE_LA_SALIDA := 60.0
## En apaisado táctil el panel se divide en dos columnas con márgenes parejos: título, subtítulo
## de modo y acciones (IMPRIMIR arriba de BORRAR) a la izquierda, y los tres renglones a la derecha.
const ANCHO_EN_COLUMNAS := 880.0
const ALTO_MAXIMO_EN_COLUMNAS := 430.0
const MARGEN_INTERIOR_EN_COLUMNAS := 28.0
const ANCHO_COLUMNA_IZQUIERDA := 376.0
const SEPARACION_DE_COLUMNAS := 48.0
const COLUMNA_DE_LOS_RENGLONES := 462.0
const ALTO_MINIMO_DEL_RENGLON_EN_COLUMNAS := 72.0
const SEPARACION_DE_LOS_RENGLONES := 14.0
const ALTO_BOTON_IMPRIMIR_EN_COLUMNAS := 68.0
const ALTO_BOTON_BORRAR_EN_COLUMNAS := 62.0
const SEPARACION_BOTONES_EN_COLUMNAS := 12.0
const TAMANO_TITULO_EN_COLUMNAS := 44
const TAMANO_SUBTITULO_EN_COLUMNAS := 24
const TAMANO_IMPRIMIR_EN_COLUMNAS := 34
const TAMANO_BORRAR_EN_COLUMNAS := 28
const ANCHO_DEL_DIVISOR := 2.0

const TEXTO_MODO_ESCANER := "MODO ESCÁNER"
const TEXTO_MODO_MANUAL := "MODO MANUAL"
const TEXTO_PISTA_ESCANER := "ESCANEÁ UN PRODUCTO"
const COLOR_CLARO := Color("f0f4d1")
const COLOR_OSCURO := Color("1a1a1a")
const COLOR_FONDO_BOTON := Color(0.164706, 0.188235, 0.211765, 1.0)
const COLOR_TENUE := Color(0.611765, 0.65098, 0.568627, 1.0)

@export var marco: Control
@export var interior: Control
@export var selectores: Array[SelectorDeRenglon]
@export var filas: Array[Label]
@export var flechas: Array[Label]
@export var borrar: Button
@export var imprimir: Button
@export var salida: Label
@export var renglon_lleno: StyleBox
@export var renglon_vacio: StyleBox

var _catalogo: Array[Producto] = Catalogo.en_orden_alfabetico(Catalogo.todos())
var _posicion_del_panel := Vector2.ZERO
var _escala_del_panel := Vector2.ONE
var _pivote_del_panel := Vector2.ZERO
var _ancho_del_panel := 0.0
var _alto_del_panel := 0.0
var _ancho_del_interior := 0.0
var _alto_del_interior := 0.0
## Dónde está y cuánto mide cada hijo del panel en el diseño de escritorio.
var _en_el_panel: Dictionary[Control, Vector2] = {}
var _tamanos_en_el_panel: Dictionary[Control, Vector2] = {}
var _fuente_titulo := 0
var _fuente_borrar := 0
var _fuente_imprimir := 0
var _subtitulo_de_modo: Label
var _divisor_de_columnas: ColorRect
var _pistas_de_filas: Array[Label] = []
var _con_productos := false
var _es_manual := false
var _en_columnas := false


func _ready() -> void:
	for indice in selectores.size():
		var selector := selectores[indice]
		selector.armar(_catalogo)
		selector.hide()
		selector.producto_elegido.connect(_al_elegir.bind(indice))
		selector.lista_abierta.connect(_al_abrir_una_lista.bind(selector))
	borrar.pressed.connect(_al_borrar)
	imprimir.pressed.connect(_al_imprimir)
	salida.text = LienzoDeManada.TEXTO_DE_SALIDA
	RotuloDeSalida.poner_en(salida)
	var panel := interior.get_parent() as Control
	_posicion_del_panel = panel.position
	_escala_del_panel = panel.scale
	_pivote_del_panel = panel.pivot_offset
	_ancho_del_panel = panel.size.x
	_alto_del_panel = panel.size.y
	_ancho_del_interior = interior.size.x
	_alto_del_interior = interior.size.y
	for hijo: Control in panel.get_children():
		_en_el_panel[hijo] = hijo.position
		_tamanos_en_el_panel[hijo] = hijo.size
	var titulo := panel.get_node("Titulo") as Label
	_fuente_titulo = titulo.get_theme_font_size(&"font_size")
	_fuente_borrar = borrar.get_theme_font_size(&"font_size")
	_fuente_imprimir = imprimir.get_theme_font_size(&"font_size")
	_armar_elementos_en_columnas(panel)
	get_viewport().size_changed.connect(_ajustar)
	add_to_group(PilaDeNotificaciones.GRUPO_DE_ABAJO)
	_ajustar()
	ocultar()


func _armar_elementos_en_columnas(panel: Control) -> void:
	_divisor_de_columnas = ColorRect.new()
	_divisor_de_columnas.name = "DivisorDeColumnas"
	_divisor_de_columnas.color = Color(0.941176, 0.956863, 0.819608, 0.22)
	_divisor_de_columnas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_divisor_de_columnas.visible = false
	panel.add_child(_divisor_de_columnas)
	_subtitulo_de_modo = Label.new()
	_subtitulo_de_modo.name = "SubtituloDeModo"
	_subtitulo_de_modo.text = TEXTO_MODO_ESCANER
	_subtitulo_de_modo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitulo_de_modo.add_theme_font_size_override(&"font_size", TAMANO_SUBTITULO_EN_COLUMNAS)
	_subtitulo_de_modo.add_theme_color_override(&"font_color", COLOR_TENUE)
	_subtitulo_de_modo.visible = false
	panel.add_child(_subtitulo_de_modo)
	for fila in filas:
		var pista := Label.new()
		pista.name = "Pista"
		pista.text = TEXTO_PISTA_ESCANER
		pista.set_anchors_preset(Control.PRESET_FULL_RECT)
		pista.offset_left = 60.0
		pista.offset_right = -12.0
		pista.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pista.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pista.add_theme_font_size_override(&"font_size", TAMANO_SUBTITULO_EN_COLUMNAS)
		pista.add_theme_color_override(&"font_color", COLOR_TENUE)
		pista.visible = false
		fila.add_child(pista)
		_pistas_de_filas.append(pista)


func mostrar(generador: GeneradorDeTickets) -> void:
	var renglones := generador.renglones()
	var manual := generador.es_manual()
	_es_manual = manual
	_con_productos = false
	for indice in filas.size():
		filas[indice].visible = not manual
		selectores[indice].visible = manual
		var producto: Producto = (
			generador.en_el_renglon(indice)
			if manual
			else (renglones[indice] if indice < renglones.size() else null)
		)
		var tiene_producto := producto != null
		if tiene_producto:
			_con_productos = true
		filas[indice].text = Catalogo.de(producto.id).nombre if tiene_producto else ""
		flechas[indice].visible = not manual
		selectores[indice].mostrar_producto(producto)
		filas[indice].add_theme_stylebox_override(
			"normal", renglon_lleno if tiene_producto else renglon_vacio
		)
		flechas[indice].add_theme_color_override(
			"font_color", Color.BLACK if tiene_producto else COLOR_CLARO
		)
		filas[indice].add_theme_color_override(
			"font_color", Color.BLACK if tiene_producto else COLOR_CLARO
		)
	_subtitulo_de_modo.text = TEXTO_MODO_MANUAL if manual else TEXTO_MODO_ESCANER
	_actualizar_pistas()
	_pintar_botones(_en_columnas)
	visible = true
	FocoDeLaInterfaz.en_el_primero(self)


func ocultar() -> void:
	cerrar_las_listas()
	visible = false


func _al_cambiar_los_avisos() -> void:
	_ajustar()


func _ajustar() -> void:
	var pantalla := get_viewport().get_visible_rect().size
	var vertical := LienzoDelTelefono.ajustar(marco, pantalla)
	var libre := LienzoDelTelefono.libre(marco, pantalla)
	LienzoDelTelefono.letra(salida, LienzoDelTelefono.LETRA_DE_LECTURA, vertical)
	LienzoDelTelefono.colocar(
		salida,
		pantalla,
		Rect2(libre.position.x, libre.end.y - ALTO_DE_LA_SALIDA, libre.size.x, ALTO_DE_LA_SALIDA)
	)
	var en_columnas := LienzoDelTelefono.es_apaisada_tactil(pantalla)
	if not en_columnas:
		libre.size.y -= ALTO_DE_LA_SALIDA + LienzoDelTelefono.SEPARACION
	_ubicar_el_panel(libre if vertical else Rect2(), en_columnas)


## `libre` es el lugar del panel en el diseño táctil, y vacío en escritorio.
func _ubicar_el_panel(libre: Rect2, en_columnas: bool) -> void:
	_en_columnas = en_columnas
	var panel := interior.get_parent() as Control
	var vertical := libre.has_area()
	var primero := _en_el_panel[selectores[0]].y
	var pie_de_los_botones := _en_el_panel[imprimir].y + _tamanos_en_el_panel[imprimir].y
	var escala := 1.0
	var ancho := _ancho_del_panel
	var alto := _alto_del_panel
	var borde_vertical := _alto_del_panel - _alto_del_interior
	if vertical:
		var minimo := RENGLONES_EN_VERTICAL - primero + pie_de_los_botones + AIRE_BAJO_LOS_BOTONES
		if en_columnas:
			ancho = ANCHO_EN_COLUMNAS
			minimo = (
				borde_vertical
				+ 2.0 * MARGEN_INTERIOR_EN_COLUMNAS
				+ selectores.size() * ALTO_MINIMO_DEL_RENGLON_EN_COLUMNAS
				+ (selectores.size() - 1) * SEPARACION_DE_LOS_RENGLONES
			)
		var dedo := LienzoDelTelefono.LADO_TOCABLE / SelectorDeRenglon.ALTO_DEL_ITEM
		escala = minf(dedo, minf(libre.size.x / ancho, libre.size.y / minimo))
		alto = libre.size.y / escala
		if en_columnas:
			alto = minf(alto, ALTO_MAXIMO_EN_COLUMNAS)
	panel.pivot_offset = Vector2.ZERO if vertical else _pivote_del_panel
	panel.scale = Vector2.ONE * escala if vertical else _escala_del_panel
	if vertical:
		var y_panel := (
			libre.get_center().y - alto * escala / 2.0 if en_columnas else libre.position.y
		)
		panel.position = Vector2(libre.get_center().x - ancho * escala / 2.0, y_panel)
	else:
		panel.position = _posicion_del_panel
	panel.size = Vector2(ancho, alto)
	interior.size = Vector2(ancho - (_ancho_del_panel - _ancho_del_interior), alto - borde_vertical)
	if vertical and en_columnas:
		_acomodar_en_columnas(panel)
	else:
		_acomodar_en_una_columna(panel, vertical, primero, pie_de_los_botones, alto)
	_actualizar_pistas()
	_pintar_botones(vertical and en_columnas)


func _acomodar_en_columnas(panel: Control) -> void:
	var titulo := panel.get_node("Titulo") as Label
	var x_izq := interior.position.x + MARGEN_INTERIOR_EN_COLUMNAS
	var y_top := interior.position.y + MARGEN_INTERIOR_EN_COLUMNAS
	var y_bot := interior.position.y + interior.size.y - MARGEN_INTERIOR_EN_COLUMNAS
	var alto_util := y_bot - y_top
	titulo.position = Vector2(x_izq, y_top)
	titulo.size = Vector2(ANCHO_COLUMNA_IZQUIERDA, 48.0)
	titulo.add_theme_font_size_override(&"font_size", TAMANO_TITULO_EN_COLUMNAS)
	_subtitulo_de_modo.visible = true
	_subtitulo_de_modo.position = Vector2(x_izq, y_top + 52.0)
	_subtitulo_de_modo.size = Vector2(ANCHO_COLUMNA_IZQUIERDA, 30.0)
	# IMPRIMIR arriba como acción principal, BORRAR debajo como acción secundaria.
	borrar.position = Vector2(x_izq, y_bot - ALTO_BOTON_BORRAR_EN_COLUMNAS)
	borrar.size = Vector2(ANCHO_COLUMNA_IZQUIERDA, ALTO_BOTON_BORRAR_EN_COLUMNAS)
	borrar.add_theme_font_size_override(&"font_size", TAMANO_BORRAR_EN_COLUMNAS)
	imprimir.position = Vector2(
		x_izq, borrar.position.y - SEPARACION_BOTONES_EN_COLUMNAS - ALTO_BOTON_IMPRIMIR_EN_COLUMNAS
	)
	imprimir.size = Vector2(ANCHO_COLUMNA_IZQUIERDA, ALTO_BOTON_IMPRIMIR_EN_COLUMNAS)
	imprimir.add_theme_font_size_override(&"font_size", TAMANO_IMPRIMIR_EN_COLUMNAS)
	_divisor_de_columnas.visible = true
	_divisor_de_columnas.position = Vector2(
		x_izq + ANCHO_COLUMNA_IZQUIERDA + (SEPARACION_DE_COLUMNAS - ANCHO_DEL_DIVISOR) / 2.0, y_top
	)
	_divisor_de_columnas.size = Vector2(ANCHO_DEL_DIVISOR, alto_util)
	var cantidad := selectores.size()
	var alto_renglon := clampf(
		(alto_util - (cantidad - 1) * SEPARACION_DE_LOS_RENGLONES) / float(cantidad),
		ALTO_MINIMO_DEL_RENGLON_EN_COLUMNAS,
		SelectorDeRenglon.ALTO_DEL_RENGLON
	)
	var separacion := (
		(alto_util - cantidad * alto_renglon) / float(cantidad - 1) if cantidad > 1 else 0.0
	)
	var corrimiento_flecha := _en_el_panel[flechas[0]].x - _en_el_panel[filas[0]].x
	for indice in cantidad:
		var y_fila := y_top + indice * (alto_renglon + separacion)
		filas[indice].position = Vector2(COLUMNA_DE_LOS_RENGLONES, y_fila)
		filas[indice].size = Vector2(_tamanos_en_el_panel[filas[indice]].x, alto_renglon)
		flechas[indice].position = Vector2(COLUMNA_DE_LOS_RENGLONES + corrimiento_flecha, y_fila)
		flechas[indice].size = Vector2(_tamanos_en_el_panel[flechas[indice]].x, alto_renglon)
		selectores[indice].position = Vector2(COLUMNA_DE_LOS_RENGLONES, y_fila)
		selectores[indice].ajustar_renglon(alto_renglon, true)
		selectores[indice].limitar_hasta(y_bot, y_top)


func _acomodar_en_una_columna(
	panel: Control, vertical: bool, primero: float, pie_de_los_botones: float, alto: float
) -> void:
	var titulo := panel.get_node("Titulo") as Label
	titulo.add_theme_font_size_override(&"font_size", _fuente_titulo)
	borrar.add_theme_font_size_override(&"font_size", _fuente_borrar)
	imprimir.add_theme_font_size_override(&"font_size", _fuente_imprimir)
	_subtitulo_de_modo.visible = false
	_divisor_de_columnas.visible = false
	for hijo: Control in _en_el_panel:
		if hijo != interior:
			hijo.size = _tamanos_en_el_panel[hijo]
		var desde := _en_el_panel[hijo]
		var corrido := Vector2.ZERO
		if vertical and hijo == titulo:
			corrido = Vector2(_en_el_panel[selectores[0]].x, TITULO_EN_VERTICAL) - desde
		elif vertical and (hijo == borrar or hijo == imprimir):
			corrido.y = alto - AIRE_BAJO_LOS_BOTONES - pie_de_los_botones
		elif vertical and hijo != interior:
			corrido.y = RENGLONES_EN_VERTICAL - primero
		hijo.position = desde + corrido
	for selector in selectores:
		selector.ajustar_renglon(SelectorDeRenglon.ALTO_DEL_RENGLON, false)
		selector.limitar_hasta(interior.position.y + interior.size.y, NAN)


func _actualizar_pistas() -> void:
	for indice in filas.size():
		_pistas_de_filas[indice].visible = (
			_en_columnas and not _es_manual and filas[indice].text.is_empty()
		)


func _pintar_botones(en_columnas: bool) -> void:
	if not en_columnas:
		for boton: Button in [imprimir, borrar]:
			for estilo: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus"]:
				boton.remove_theme_stylebox_override(estilo)
			for color: StringName in [
				&"font_color",
				&"font_hover_color",
				&"font_pressed_color",
				&"font_hover_pressed_color",
				&"font_focus_color",
			]:
				boton.remove_theme_color_override(color)
		return
	var relleno_imprimir := (
		COLOR_CLARO if _con_productos else Color(0.941176, 0.956863, 0.819608, 0.14)
	)
	var borde_imprimir := (
		COLOR_CLARO if _con_productos else Color(0.941176, 0.956863, 0.819608, 0.45)
	)
	var texto_imprimir := (
		COLOR_OSCURO if _con_productos else Color(0.941176, 0.956863, 0.819608, 0.65)
	)
	_aplicar_estilo_de_boton(imprimir, relleno_imprimir, borde_imprimir, texto_imprimir)
	var borde_borrar := (
		Color(0.611765, 0.65098, 0.568627, 0.75)
		if _con_productos
		else Color(0.611765, 0.65098, 0.568627, 0.35)
	)
	var texto_borrar := COLOR_TENUE if _con_productos else Color(0.611765, 0.65098, 0.568627, 0.55)
	_aplicar_estilo_de_boton(borrar, COLOR_FONDO_BOTON, borde_borrar, texto_borrar)


func _aplicar_estilo_de_boton(boton: Button, relleno: Color, borde: Color, texto: Color) -> void:
	var caja := StyleBoxFlat.new()
	caja.bg_color = relleno
	caja.border_color = borde
	caja.set_border_width_all(2)
	for estilo: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus"]:
		boton.add_theme_stylebox_override(estilo, caja)
	for color: StringName in [
		&"font_color",
		&"font_hover_color",
		&"font_pressed_color",
		&"font_hover_pressed_color",
		&"font_focus_color",
	]:
		boton.add_theme_color_override(color, texto)


func _al_borrar() -> void:
	boton_pulsado.emit()
	borrado_pedido.emit()


func _al_imprimir() -> void:
	boton_pulsado.emit()
	impresion_pedida.emit()


## Cierra las listas desplegadas y dice si había alguna.
func cerrar_las_listas_abiertas() -> bool:
	var habia := false
	for selector in selectores:
		if selector.esta_abierta():
			habia = true
	cerrar_las_listas()
	return habia


func cerrar_las_listas() -> void:
	for selector in selectores:
		selector.cerrar()


func _al_elegir(producto: Producto, renglon: int) -> void:
	eleccion_pedida.emit(renglon, producto)


func _al_abrir_una_lista(abierto: SelectorDeRenglon) -> void:
	for selector in selectores:
		if selector != abierto:
			selector.cerrar()
