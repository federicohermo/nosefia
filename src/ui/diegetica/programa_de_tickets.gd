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
## En apaisado táctil el panel sobra de ancho y falta de alto: el título y los botones quedan a la
## izquierda, y los tres renglones a la derecha, más juntos. La lista de productos abre desde el
## tope del panel, porque debajo de un renglón no le queda alto.
const ANCHO_EN_COLUMNAS := 904.0
const COLUMNA_DE_LOS_RENGLONES := 482.0
const TOPE_DEL_PANEL := 16.0
const SEPARACION_DE_LOS_RENGLONES := 16.0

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
## Dónde está cada hijo del panel en el diseño apaisado.
var _en_el_panel: Dictionary[Control, Vector2] = {}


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
	get_viewport().size_changed.connect(_ajustar)
	add_to_group(PilaDeNotificaciones.GRUPO_DE_ABAJO)
	_ajustar()
	ocultar()


func mostrar(generador: GeneradorDeTickets) -> void:
	var renglones := generador.renglones()
	for indice in filas.size():
		var manual := generador.es_manual()
		filas[indice].visible = not manual
		selectores[indice].visible = manual
		var producto: Producto = (
			generador.en_el_renglon(indice)
			if manual
			else (renglones[indice] if indice < renglones.size() else null)
		)
		var tiene_producto := producto != null
		filas[indice].text = Catalogo.de(producto.id).nombre if tiene_producto else ""
		flechas[indice].visible = not manual
		selectores[indice].mostrar_producto(producto)
		filas[indice].add_theme_stylebox_override(
			"normal", renglon_lleno if tiene_producto else renglon_vacio
		)
		flechas[indice].add_theme_color_override(
			"font_color", Color.BLACK if tiene_producto else Color("f0f4d1")
		)
		filas[indice].add_theme_color_override(
			"font_color", Color.BLACK if tiene_producto else Color("f0f4d1")
		)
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


## `libre` es el lugar del panel en vertical, y vacío en apaisado.
func _ubicar_el_panel(libre: Rect2, en_columnas: bool) -> void:
	var panel := interior.get_parent() as Control
	var vertical := libre.has_area()
	var primero := _en_el_panel[selectores[0]].y
	var pie_de_los_botones := _en_el_panel[imprimir].y + imprimir.size.y
	var escala := 1.0
	var ancho := _ancho_del_panel
	var alto := _alto_del_panel
	if vertical:
		var minimo := RENGLONES_EN_VERTICAL - primero + pie_de_los_botones + AIRE_BAJO_LOS_BOTONES
		if en_columnas:
			ancho = ANCHO_EN_COLUMNAS
			minimo = _alto_de_los_renglones() + 2.0 * TOPE_DEL_PANEL
		var dedo := LienzoDelTelefono.LADO_TOCABLE / SelectorDeRenglon.ALTO_DEL_ITEM
		escala = minf(dedo, minf(libre.size.x / ancho, libre.size.y / minimo))
		alto = libre.size.y / escala
	panel.pivot_offset = Vector2.ZERO if vertical else _pivote_del_panel
	panel.scale = Vector2.ONE * escala if vertical else _escala_del_panel
	panel.position = (
		Vector2(libre.get_center().x - ancho * escala / 2.0, libre.position.y)
		if vertical
		else _posicion_del_panel
	)
	panel.size = Vector2(ancho, alto)
	interior.size = Vector2(
		ancho - (_ancho_del_panel - _ancho_del_interior),
		alto - (_alto_del_panel - _alto_del_interior)
	)
	var titulo := panel.get_node("Titulo")
	for hijo: Control in _en_el_panel:
		var desde := _en_el_panel[hijo]
		var corrido := Vector2.ZERO
		if vertical and hijo == titulo:
			corrido = Vector2(_en_el_panel[selectores[0]].x, TITULO_EN_VERTICAL) - desde
		elif vertical and (hijo == borrar or hijo == imprimir):
			corrido.y = alto - AIRE_BAJO_LOS_BOTONES - pie_de_los_botones
		elif vertical and en_columnas and hijo != interior:
			corrido = _corrimiento_del_renglon(hijo, desde)
		elif vertical and hijo != interior:
			corrido.y = RENGLONES_EN_VERTICAL - primero
		hijo.position = desde + corrido
	for selector in selectores:
		selector.limitar_hasta(
			interior.position.y + interior.size.y, interior.position.y if en_columnas else NAN
		)


## El alto que ocupan los renglones juntos, en unidades del panel.
func _alto_de_los_renglones() -> float:
	var alto_de_uno := selectores[0].size.y
	return selectores.size() * alto_de_uno + (selectores.size() - 1) * SEPARACION_DE_LOS_RENGLONES


## Cuánto se corre `hijo`, que está en `desde`, para quedar en la columna de los renglones: cada
## renglón, su flecha y su selector, uno debajo del otro desde el tope del panel. Lo demás no se
## corre.
func _corrimiento_del_renglon(hijo: Control, desde: Vector2) -> Vector2:
	var indice := -1
	# `find` sobre un arreglo tipado, con un nodo de otra clase, escribe un error del motor.
	for posicion in selectores.size():
		if [filas[posicion], flechas[posicion], selectores[posicion]].has(hijo):
			indice = posicion
	if indice < 0:
		return Vector2.ZERO
	var alto_de_uno := selectores[0].size.y
	var arriba := TOPE_DEL_PANEL + indice * (alto_de_uno + SEPARACION_DE_LOS_RENGLONES)
	var columna := COLUMNA_DE_LOS_RENGLONES - _en_el_panel[selectores[0]].x
	return Vector2(columna, arriba - desde.y)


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
