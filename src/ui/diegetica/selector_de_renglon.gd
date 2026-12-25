## El renglón del modo manual: la fila de «Manada — UI» y su lista desplegable de productos.
##
## Presenta lo que le dan y publica lo que se elige: no sabe de generadores ni de tickets.
class_name SelectorDeRenglon
extends Control

## `null` es vaciar el renglón.
signal producto_elegido(producto: Producto)
signal lista_abierta
signal animacion_terminada

## Dentro de la lista, el hijo 0 es el margen, el 1 la opción vacía y el 2 el primer producto.
const PRIMER_PRODUCTO := 2
const COLOR_CLARO := Color("f0f4d1")
const COLOR_OSCURO := Color("1a1a1a")
const COLOR_DEL_PANEL := Color("3f434a")
const COLOR_TENUE := Color(0.611765, 0.65098, 0.568627, 1.0)
const TAMANO_DEL_TEXTO := 34
const TAMANO_DE_LA_PISTA := 24
const TEXTO_DE_LA_PISTA := "ELEGÍ UN PRODUCTO"
const ANCHO := 380.0
const ALTO_DE_LA_LISTA := 429.0
const ALTO_DEL_RENGLON := 95.0
const ALTO_DE_LA_CABECERA := 72.0
const ALTO_DEL_ITEM := 60.0
const MARGEN_INFERIOR := 28.0
const MARGEN_DEL_NOMBRE := 57.0
const MARGEN_DEL_VACIO := 27.0
const ANCHO_DEL_BORDE := 1
const DURACION_DE_LA_ANIMACION := 0.15
const TAMANO_DE_LA_FLECHA := Vector2(16.72, 29.28)
const TAMANO_DE_LA_EQUIS := Vector2(17.04, 23.43)
const TAMANO_DEL_NOMBRE := Vector2(268.0, 37.0)
const TAMANO_DEL_TEXTO_DE_PISTA := Vector2(304.0, 37.0)

const FLECHA := preload("res://assets/ui/manada/ticket_flecha.svg")
const EQUIS := preload("res://assets/ui/manada/ticket_x.svg")

static var _estilo_item_normal: StyleBoxFlat
static var _estilo_item_resaltado: StyleBoxFlat
static var _estilo_vacio_normal: StyleBoxFlat
static var _estilo_vacio_resaltado: StyleBoxFlat

var _catalogo: Array[Producto] = []
var _lista_poblada := false
var _items: VBoxContainer
var _producto: Producto
var _abierta := false
var _lleno := _estilo(COLOR_CLARO)
var _vacio := _estilo(COLOR_DEL_PANEL)
var _estilo_abierto := StyleBoxEmpty.new()
var _cabecera: Button
var _borde: BordeDePixel
var _flecha: TextureRect
var _nombre: Label
var _pista: Label
var _equis: TextureRect
var _lista: Panel
var _limite_inferior := INF
var _arriba_de_la_lista := NAN
var _alto_del_renglon := ALTO_DEL_RENGLON
var _con_pista := false
var _alto_final := ALTO_DE_LA_LISTA
var _progreso := 0.0
var _animando := false
var _tween: Tween


func armar(catalogo: Array[Producto]) -> void:
	_catalogo = catalogo
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lista = _armar_la_lista()
	add_child(_lista)
	_cabecera = _boton(_vacio, _vacio)
	_cabecera.name = "Cabecera"
	_cabecera.pressed.connect(_alternar)
	_borde = _borde_de_pixel()
	_cabecera.add_child(_borde)
	add_child(_cabecera)
	_flecha = _textura(FLECHA, "Flecha", TAMANO_DE_LA_FLECHA)
	_flecha.pivot_offset = TAMANO_DE_LA_FLECHA / 2.0
	add_child(_flecha)
	_nombre = Label.new()
	_nombre.name = "Nombre"
	_nombre.position = Vector2(MARGEN_DEL_NOMBRE, 29.0)
	_nombre.size = TAMANO_DEL_NOMBRE
	_nombre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_nombre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nombre.add_theme_font_size_override("font_size", TAMANO_DEL_TEXTO)
	add_child(_nombre)
	_pista = crear_pista(TEXTO_DE_LA_PISTA)
	_pista.position = Vector2(MARGEN_DEL_NOMBRE, 29.0)
	_pista.size = TAMANO_DEL_TEXTO_DE_PISTA
	add_child(_pista)
	_equis = _textura(EQUIS, "Equis", TAMANO_DE_LA_EQUIS)
	_equis.position = Vector2(335.0, 36.0)
	add_child(_equis)
	_desplegar(0.0)
	mostrar_producto(null)


func mostrar_producto(producto: Producto) -> void:
	_producto = producto
	_nombre.text = Catalogo.de(producto.id).nombre.to_upper() if producto != null else ""
	_pintar()


## El borde, en las coordenadas del padre, que la lista abierta no pasa. Con `arriba` la lista abre
## desde ahí y no desde el renglón: cuando debajo del renglón no queda alto para ella.
func limitar_hasta(limite: float, arriba: float = NAN) -> void:
	_limite_inferior = limite
	_arriba_de_la_lista = arriba
	if _abierta or _animando:
		_ajustar_el_alto_de_la_lista()
		_desplegar(_progreso)


func ajustar_renglon(alto: float, con_pista: bool = false) -> void:
	if is_equal_approx(_alto_del_renglon, alto) and _con_pista == con_pista:
		return
	_alto_del_renglon = alto
	_con_pista = con_pista
	size = Vector2(ANCHO, alto)
	_pintar()
	_desplegar(_progreso)


func elegido() -> Producto:
	return _producto


func esta_abierta() -> bool:
	return _abierta


func cerrar() -> void:
	if not _abierta:
		return
	_abierta = false
	_devolver_el_foco_a_la_cabecera()
	_pintar()
	_animar(0.0)


func _input(evento: InputEvent) -> void:
	var clic := evento as InputEventMouseButton
	if not (_abierta or _animando) or clic == null or not clic.pressed:
		return
	if clic.button_index != MOUSE_BUTTON_LEFT:
		return
	var local := _lista.get_global_transform_with_canvas().affine_inverse() * clic.position
	if Rect2(Vector2.ZERO, Vector2(ANCHO, _alto_final)).has_point(local):
		# Una línea a medio desplegar no se elige: el clic se traga hasta que termina.
		if _animando:
			get_viewport().set_input_as_handled()
		return
	if _abierta:
		cerrar()
		get_viewport().set_input_as_handled()


func _alternar() -> void:
	if _abierta:
		cerrar()
		return
	_poblar_la_lista()
	_abierta = true
	_ajustar_el_alto_de_la_lista()
	_lista.visible = true
	z_index = 1
	# El z_index sólo ordena el dibujo: el clic lo gana el último nodo del árbol.
	get_parent().move_child(self, -1)
	_pintar()
	_animar(1.0)
	lista_abierta.emit()
	_enfocar_el_primer_producto()


## Con la lista abierta la cruceta elige entre los productos. Se empieza por el primero y no por
## la opción vacía, que borraría el renglón con el primer X.
func _enfocar_el_primer_producto() -> void:
	var primero := _items.get_child(mini(PRIMER_PRODUCTO, _items.get_child_count() - 1)) as Button
	if primero != null:
		primero.grab_focus(true)


## Una lista que se cierra no deja al jugador sin foco: vuelve al renglón.
func _devolver_el_foco_a_la_cabecera() -> void:
	if not is_inside_tree():
		return
	var foco := get_viewport().gui_get_focus_owner()
	if foco != null and _lista.is_ancestor_of(foco):
		_cabecera.grab_focus(true)


func _ajustar_el_alto_de_la_lista() -> void:
	var en_columna := not is_nan(_arriba_de_la_lista)
	var arriba := _arriba_de_la_lista if en_columna else position.y
	var margen := 0.0 if en_columna else MARGEN_INFERIOR
	_lista.position.y = arriba - position.y
	_alto_final = minf(ALTO_DE_LA_LISTA, _limite_inferior - margen - arriba)
	var desplazamiento := _lista.get_node("Desplazamiento") as Control
	desplazamiento.size.y = _alto_final - ALTO_DE_LA_CABECERA - 1.0


## Despliega la lista y gira la flecha: 0 es el renglón cerrado y 1 la lista abierta.
## Cuando la lista nace desde arriba de la columna, la cabecera sube con ella para no tapar ítems.
func _desplegar(progreso: float) -> void:
	_progreso = progreso
	_lista.size.y = _alto_final * progreso
	var desplazamiento_y := (
		(_arriba_de_la_lista - position.y) * progreso if not is_nan(_arriba_de_la_lista) else 0.0
	)
	_cabecera.position.y = desplazamiento_y
	_cabecera.size = Vector2(ANCHO, ALTO_DE_LA_CABECERA if _abierta else _alto_del_renglon)
	var alto_actual := lerpf(_alto_del_renglon, ALTO_DE_LA_CABECERA, progreso)
	_flecha.rotation_degrees = 90.0 * progreso
	var centro_cerrado := Vector2(34.07, _alto_del_renglon / 2.0)
	var centro_abierto := Vector2(25.66, ALTO_DE_LA_CABECERA / 2.0)
	var centro := centro_cerrado.lerp(centro_abierto, progreso)
	_flecha.position = Vector2(centro.x, desplazamiento_y + centro.y) - TAMANO_DE_LA_FLECHA / 2.0
	_flecha.size = TAMANO_DE_LA_FLECHA
	_nombre.position.y = desplazamiento_y + (alto_actual - TAMANO_DEL_NOMBRE.y) / 2.0
	_nombre.size = TAMANO_DEL_NOMBRE
	_pista.position.y = desplazamiento_y + (alto_actual - TAMANO_DEL_TEXTO_DE_PISTA.y) / 2.0
	_pista.size = TAMANO_DEL_TEXTO_DE_PISTA
	_equis.position.y = desplazamiento_y + (alto_actual - TAMANO_DE_LA_EQUIS.y) / 2.0
	_equis.size = TAMANO_DE_LA_EQUIS


func _animar(hacia: float) -> void:
	if _tween != null:
		_tween.kill()
	_animando = true
	_tween = create_tween()
	_tween.tween_method(
		_desplegar, _progreso, hacia, DURACION_DE_LA_ANIMACION * absf(hacia - _progreso)
	)
	_tween.tween_callback(_terminar_la_animacion)


func _terminar_la_animacion() -> void:
	_animando = false
	if not _abierta:
		_lista.visible = false
		z_index = 0
	animacion_terminada.emit()


func _elegir(producto: Producto) -> void:
	cerrar()
	producto_elegido.emit(producto)


func _pintar() -> void:
	var relleno := _producto != null and not _abierta
	var estilo: StyleBox = _estilo_abierto if _abierta else (_lleno if relleno else _vacio)
	var color := COLOR_OSCURO if relleno else COLOR_CLARO
	for estado: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus"]:
		_cabecera.add_theme_stylebox_override(estado, estilo)
	_nombre.add_theme_color_override("font_color", color)
	_flecha.self_modulate = color
	_equis.self_modulate = color
	_equis.visible = _producto != null
	_pista.visible = _producto == null and _con_pista
	_borde.visible = not _abierta
	var alto := ALTO_DE_LA_CABECERA if _abierta else _alto_del_renglon
	_cabecera.size = Vector2(ANCHO, alto)


func _armar_la_lista() -> Panel:
	var lista := Panel.new()
	lista.name = "Lista"
	lista.size = Vector2(ANCHO, ALTO_DE_LA_LISTA)
	lista.visible = false
	lista.clip_contents = true
	lista.add_theme_stylebox_override("panel", _estilo(COLOR_DEL_PANEL))
	var separador := SeparadorDePixel.new()
	separador.name = "Separador"
	separador.colocar(Vector2(18.5, ALTO_DE_LA_CABECERA - 0.5))
	lista.add_child(separador)
	var desplazamiento := ScrollContainer.new()
	desplazamiento.name = "Desplazamiento"
	desplazamiento.position = Vector2(ANCHO_DEL_BORDE, ALTO_DE_LA_CABECERA)
	desplazamiento.size = Vector2(ANCHO - 2.0, ALTO_DE_LA_LISTA - ALTO_DE_LA_CABECERA - 1.0)
	desplazamiento.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lista.add_child(desplazamiento)
	ArrastreDeLista.en(desplazamiento)
	_items = VBoxContainer.new()
	_items.name = "Items"
	_items.add_theme_constant_override("separation", 0)
	_items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desplazamiento.add_child(_items)
	lista.add_child(_borde_de_pixel())
	return lista


func _poblar_la_lista() -> void:
	if _lista_poblada:
		return
	_lista_poblada = true
	if _estilo_item_normal == null:
		_estilo_item_normal = _estilo(COLOR_DEL_PANEL, 56.0)
		_estilo_item_resaltado = _estilo(COLOR_CLARO, 56.0)
		_estilo_vacio_normal = _estilo(COLOR_DEL_PANEL, MARGEN_DEL_VACIO)
		_estilo_vacio_resaltado = _estilo(COLOR_CLARO, MARGEN_DEL_VACIO)
	var margen := Control.new()
	margen.custom_minimum_size.y = 4.0
	margen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_items.add_child(margen)
	_items.add_child(_item(null))
	for producto in _catalogo:
		_items.add_child(_item(producto))


## Sin producto es la opción vacía de Figma: «>» y ningún nombre.
func _item(producto: Producto) -> Button:
	var normal := _estilo_item_normal if producto != null else _estilo_vacio_normal
	var resaltado := _estilo_item_resaltado if producto != null else _estilo_vacio_resaltado
	var item := _boton(normal, resaltado)
	item.text = Catalogo.de(producto.id).nombre.to_upper() if producto != null else ">"
	item.alignment = HORIZONTAL_ALIGNMENT_LEFT
	item.custom_minimum_size.y = ALTO_DEL_ITEM
	item.add_theme_color_override("font_color", COLOR_CLARO)
	for estado: StringName in [
		&"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"
	]:
		item.add_theme_color_override(estado, COLOR_OSCURO)
	item.pressed.connect(_elegir.bind(producto))
	var linea := SeparadorDePixel.new()
	linea.name = "Linea"
	linea.colocar(Vector2(17.5, ALTO_DEL_ITEM - 1.0))
	item.add_child(linea)
	if producto == null:
		item.name = "OpcionVacia"
		return item
	var equis := _textura(EQUIS, "EquisDelItem", TAMANO_DE_LA_EQUIS)
	equis.position = Vector2(334.0, 19.0)
	equis.self_modulate = COLOR_CLARO
	item.add_child(equis)
	item.mouse_entered.connect(func() -> void: equis.self_modulate = COLOR_OSCURO)
	item.mouse_exited.connect(func() -> void: equis.self_modulate = COLOR_CLARO)
	return item


func _boton(normal: StyleBox, resaltado: StyleBox) -> Button:
	var boton := Button.new()
	boton.add_theme_font_size_override("font_size", TAMANO_DEL_TEXTO)
	boton.add_theme_stylebox_override("normal", normal)
	for estado: StringName in [&"hover", &"pressed", &"hover_pressed", &"focus"]:
		boton.add_theme_stylebox_override(estado, resaltado)
	return boton


func _borde_de_pixel() -> BordeDePixel:
	var borde := BordeDePixel.new()
	borde.name = "Borde"
	borde.color = COLOR_CLARO
	return borde


func _textura(textura: Texture2D, nombre: String, tamano: Vector2) -> TextureRect:
	var rectangulo := TextureRect.new()
	rectangulo.name = nombre
	rectangulo.texture = textura
	rectangulo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rectangulo.stretch_mode = TextureRect.STRETCH_SCALE
	rectangulo.size = tamano
	rectangulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rectangulo


static func _estilo(relleno: Color, margen: float = 0.0) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = relleno
	estilo.content_margin_left = margen
	return estilo


static func crear_pista(texto: String) -> Label:
	var pista := Label.new()
	pista.name = "Pista"
	pista.text = texto
	pista.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pista.add_theme_font_size_override("font_size", TAMANO_DE_LA_PISTA)
	pista.add_theme_color_override("font_color", COLOR_TENUE)
	pista.visible = false
	return pista
