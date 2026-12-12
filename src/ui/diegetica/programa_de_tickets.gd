## El panel presenta tres renglones y publica los dos botones de la ficha.
class_name ProgramaDeTickets
extends CanvasLayer

signal borrado_pedido
signal impresion_pedida
signal boton_pulsado
signal eleccion_pedida(renglon: int, producto: Producto)

## El panel en vertical: con esta escala un renglón de la lista llega a 44 puntos en un teléfono de
## 390 de ancho, y el título queda debajo de los botones táctiles.
const ESCALA_EN_VERTICAL := 2.04
const TITULO_EN_VERTICAL := 250.0
const ALTO_DEL_TITULO_EN_EL_PANEL := 185.0
## Entre la X y el botón del celular de una tablet.
const SALIDA_EN_VERTICAL := Rect2(130, 150, 760, 60)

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
	LienzoDeManada.admitir_vertical(marco)
	var panel := interior.get_parent() as Control
	_posicion_del_panel = panel.position
	_escala_del_panel = panel.scale
	_pivote_del_panel = panel.pivot_offset
	get_viewport().size_changed.connect(_ajustar)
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


func _ajustar() -> void:
	var pantalla := get_viewport().get_visible_rect().size
	LienzoDeManada.ajustar(marco, pantalla)
	LienzoDeManada.colocar_en_vertical(salida, pantalla, SALIDA_EN_VERTICAL)
	_ubicar_el_panel(LienzoDeManada.tamano_del_diseno(pantalla) == LienzoDeManada.TAMANO_VERTICAL)


func _ubicar_el_panel(vertical: bool) -> void:
	var panel := interior.get_parent() as Control
	var limite := interior.position.y + interior.size.y
	if vertical:
		panel.pivot_offset = Vector2.ZERO
		panel.scale = Vector2.ONE * ESCALA_EN_VERTICAL
		panel.position = Vector2(
			(marco.size.x - panel.size.x * ESCALA_EN_VERTICAL) / 2.0,
			TITULO_EN_VERTICAL - ALTO_DEL_TITULO_EN_EL_PANEL * ESCALA_EN_VERTICAL
		)
		limite = minf(limite, (marco.size.y - panel.position.y) / ESCALA_EN_VERTICAL)
	else:
		panel.pivot_offset = _pivote_del_panel
		panel.scale = _escala_del_panel
		panel.position = _posicion_del_panel
	for selector in selectores:
		selector.limitar_hasta(limite)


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
