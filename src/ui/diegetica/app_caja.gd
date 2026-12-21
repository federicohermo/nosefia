## La app de registro: la planilla de lo vendido, con una fila por producto y el total.
##
## No decide nada: las filas, los topes, el total y si coincide con lo vendido los contesta
## `RegistroDeVentas`, que tiene test. Acá sólo se dibuja lo que responde.
class_name AppCaja
extends Control

signal suma_pedida(producto: Producto)
signal resta_pedida(producto: Producto)

const TEXTO_DEL_TITULO := "/ PRODUCTOS:"
const TEXTO_DEL_SUBTITULO := "REGISTRO DE ARTÍCULOS DEL LOCAL"
const TEXTO_DE_AYUDA := "Anotá con + y − cuántas unidades se vendieron de cada producto."
const TEXTO_DEL_OPERADOR := "CAJA 01\nOPERADOR\nTURNO NOCHE"
const TEXTO_DEL_ATAJO_DE_SALIDA := "CLIC DERECHO"
const TEXTO_DE_SALIDA := "< VOLVER AL LOCAL"
const TEXTO_DE_LA_TABLA := "/ UNIDADES VENDIDAS"
const TEXTO_DE_LA_COLUMNA_IMAGEN := "IMAGEN"
const TEXTO_DE_LA_COLUMNA_MARCA := "MARCA"
const TEXTO_DE_LA_COLUMNA_PRODUCTO := "PRODUCTO"
const TEXTO_DE_LA_COLUMNA_PRECIO := "PRECIO"
const TEXTO_DE_LA_COLUMNA_VENDIDO := "VENDIDO"
const TEXTO_DE_LA_CANTIDAD := "%d PRODUCTOS EN EL REGISTRO"
const TEXTO_DEL_DESPLAZAMIENTO := "ARRASTRÁ PARA DESPLAZAR  /  + − AJUSTAR UNIDADES"
const TEXTO_DE_LA_ETIQUETA_TOTAL := "TOTAL"
const TEXTO_DE_SUMAR := "+"
const TEXTO_DE_RESTAR := "−"
## La fila que la cruceta tiene elegida se aclara: el panel no dibuja el foco.
const COLOR_DE_LA_FILA_ELEGIDA := Color(1.35, 1.35, 1.35)

## En vertical cada fila va en un piso: la foto, la marca con el rubro y el precio, y los botones,
## que crecen al tamaño del dedo.
const LADO_DEL_BOTON := 64.0
## El ancho de cada columna fija, igual en el encabezado y en las filas. La marca y el rubro
## se reparten lo que sobra según su peso.
const ALTO_DE_LA_FILA := 105.0
const ANCHO_DE_LA_IMAGEN := ALTO_DE_LA_FILA  # las imágenes son cuadradas
const ANCHO_DEL_PRECIO := 168.0
const ANCHO_DE_LO_VENDIDO := 240.0
const PESO_DE_LA_MARCA := 2.0
const PESO_DEL_RUBRO := 3.0
## En apaisado táctil la barra lateral lleva el título, el botón del celular y el total; a la
## derecha la tabla ocupa todo el alto con renglones simples tocables.
const ANCHO_LATERAL_EN_APAISADO := LienzoDelTelefono.ANCHO_DE_LA_BARRA_LATERAL
const ANCHO_DE_LA_IMAGEN_EN_APAISADO := 156.0
const LADO_DE_LA_IMAGEN_EN_APAISADO := 112.0
const ANCHO_DEL_PRECIO_EN_APAISADO := 216.0
const ANCHO_DE_LAS_UNIDADES_EN_APAISADO := 100.0
const SEPARACION_BOTONES_EN_APAISADO := 12
const SEPARACION_DATOS_EN_APAISADO := 16
const SEPARACION_PISOS_EN_APAISADO := 20
const SEPARACION_LATERAL_EN_APAISADO := 16
const ALTO_DEL_ENCABEZADO_EN_APAISADO := 60.0
const MARGEN_DEL_ENCABEZADO_EN_APAISADO := 46
const ALTO_DEL_TOTAL_EN_APAISADO := 148.0
const MARGEN_VERTICAL_DEL_TOTAL_EN_APAISADO := 14.0
const ANCHO_DE_LO_VENDIDO_EN_APAISADO := (
	2.0 * LienzoDelTelefono.LADO_TOCABLE
	+ ANCHO_DE_LAS_UNIDADES_EN_APAISADO
	+ 2.0 * SEPARACION_BOTONES_EN_APAISADO
)
const IMAGENES := {
	Producto.Id.ACTRONCITO: preload("res://assets/ui/manada/actroncito.png"),
	Producto.Id.DUREXTRA: preload("res://assets/ui/manada/durextra.png"),
	Producto.Id.BURBALOO: preload("res://assets/ui/manada/burbaloo.png"),
	Producto.Id.ZUCARACHAS: preload("res://assets/ui/manada/zucarachas.png"),
	Producto.Id.LAYSNNT: preload("res://assets/ui/manada/laysntt.png"),
	Producto.Id.MALBARDO: preload("res://assets/ui/manada/malbardo.png"),
	Producto.Id.PROGRES: preload("res://assets/ui/manada/prongles.png"),
	Producto.Id.JORGILLO: preload("res://assets/ui/manada/jorgillo.png"),
	Producto.Id.ARVECOR: preload("res://assets/ui/manada/arvejas.png"),
	Producto.Id.CHISITOS: preload("res://assets/ui/manada/chisitos.png"),
	Producto.Id.OREMOS: preload("res://assets/ui/manada/oremos.png"),
	Producto.Id.PEPITO: preload("res://assets/ui/manada/pepitos.png"),
	Producto.Id.SALADICK: preload("res://assets/ui/manada/saladik.png"),
	Producto.Id.UAKALAS: preload("res://assets/ui/manada/uakas.png"),
	Producto.Id.PURA_COLA: preload("res://assets/ui/manada/pura_cola.png"),
	Producto.Id.FROT_LUPS: preload("res://assets/ui/manada/frotlups.png"),
	Producto.Id.MAROLINI: preload("res://assets/ui/manada/marolini.png"),
	Producto.Id.AMARGADITO: preload("res://assets/ui/manada/amargadito.png"),
	Producto.Id.CINDOLOR: preload("res://assets/ui/manada/cindolor.png"),
	Producto.Id.FLIM_POF: preload("res://assets/ui/manada/flinpuf.png"),
	Producto.Id.DON_SATURADOS: preload("res://assets/ui/manada/donsaturados.png"),
	Producto.Id.PETISAS: preload("res://assets/ui/manada/petisas.png"),
	Producto.Id.MACUMBAS: preload("res://assets/ui/manada/macumbas.png"),
	Producto.Id.COSA_DE_MANI: preload("res://assets/ui/manada/cosa_de_mani.png"),
	Producto.Id.DURONGA: preload("res://assets/ui/manada/duronga.png"),
	Producto.Id.FERNET_GOD: preload("res://assets/ui/manada/fernet_god.png"),
	Producto.Id.MAYONCHIS: preload("res://assets/ui/manada/mayonchis.png"),
	Producto.Id.OAAAA: preload("res://assets/ui/manada/oaaaa.png"),
	Producto.Id.TERMINATOR: preload("res://assets/ui/manada/terminator.png"),
	Producto.Id.MARRANOS: preload("res://assets/ui/manada/marranos.png"),
	Producto.Id.FEEL_RICKY_FORT: preload("res://assets/ui/manada/feel_ricky_fort.png"),
	Producto.Id.POETICO: preload("res://assets/ui/manada/poetico.png"),
}

@export var _titulo: Label
@export var _subtitulo: Label
@export var _ayuda: Label
@export var _operador: Label
@export var _salida: Label
@export var _atajo_de_salida: Label
@export var _titulo_de_tabla: Label
@export var _columna_imagen: Label
@export var _columna_marca: Label
@export var _columna_producto: Label
@export var _columna_precio: Label
@export var _columna_vendido: Label
@export var _cantidad: Label
@export var _desplazamiento: Label
@export var _etiqueta_del_total: Label
@export var _filas: VBoxContainer
@export var _scroll: ScrollContainer
@export var _total: Label
## Lo que cambia de lugar o de visibilidad entre escritorio, vertical y apaisado táctil.
@export var _columnas: BoxContainer
@export var _panel_de_informacion: Control
@export var _informacion_contenido: VBoxContainer
@export var _espacio: Control
@export var _tabla: Control
@export var _encabezado: Control
@export var _encabezado_margenes: MarginContainer
@export var _encabezado_columnas: HBoxContainer
@export var _pie: BoxContainer
@export var _informacion_del_pie: Control
@export var _panel_del_total: PanelContainer
@export var _columnas_del_total: BoxContainer
@export var _separador: Control

var _diseno: DisenoDeLaPantalla.Diseno = DisenoDeLaPantalla.Diseno.APAISADO_DE_ESCRITORIO
var _registro: RegistroDeVentas
var _arrastrando: bool = false
var _posicion_del_arrastre: float = 0.0
var _armadas: Array[Fila] = []
## Las medidas de escritorio tomadas de la escena para volver intactas al cambiar de modo.
var _alto_de_la_lista: float = 0.0
var _ancho_de_la_informacion: float = 0.0
var _alto_del_encabezado: float = 0.0
var _margen_del_encabezado: int = 0
var _separacion_del_encabezado: int = 0
var _separacion_de_la_informacion: int = 0
var _ancho_del_total: float = 0.0
var _alto_del_total: float = 0.0
var _separacion_del_total: int = 0
var _ancho_de_la_etiqueta_del_total: float = 0.0
var _estilo_del_total_en_apaisado: StyleBoxFlat

## Las etiquetas de unidades de cada fila, por `producto.id`. Las filas se arman una
## vez por planilla y después sólo se reescriben: rehacerlas en cada gesto vaciaría el contenedor
## un instante y el desplazamiento volvería arriba.
var _unidades_por_id: Dictionary = {}


## Lo que de una fila cambia con la orientación.
class Fila:
	var producto: Producto
	var panel: PanelContainer
	var pisos: BoxContainer
	var datos: HBoxContainer
	var grupo_botones: HBoxContainer
	var imagen: TextureRect
	var marca: Label
	var rubro: Label
	var precio: Label
	var unidades: Label
	var botones: Array[Button] = []


func _ready() -> void:
	_titulo.text = TEXTO_DEL_TITULO
	MargenDeLaSalida.poner_en(_titulo)
	_subtitulo.text = TEXTO_DEL_SUBTITULO
	_ayuda.text = TEXTO_DE_AYUDA
	_operador.text = TEXTO_DEL_OPERADOR
	_salida.text = TEXTO_DE_SALIDA
	_atajo_de_salida.text = TEXTO_DEL_ATAJO_DE_SALIDA
	_titulo_de_tabla.text = TEXTO_DE_LA_TABLA
	_encabezar(_columna_imagen, TEXTO_DE_LA_COLUMNA_IMAGEN, ANCHO_DE_LA_IMAGEN)
	_encabezar(_columna_marca, TEXTO_DE_LA_COLUMNA_MARCA, 0.0, PESO_DE_LA_MARCA)
	_encabezar(_columna_producto, TEXTO_DE_LA_COLUMNA_PRODUCTO, 0.0, PESO_DEL_RUBRO)
	_encabezar(_columna_precio, TEXTO_DE_LA_COLUMNA_PRECIO, ANCHO_DEL_PRECIO)
	_encabezar(_columna_vendido, TEXTO_DE_LA_COLUMNA_VENDIDO, ANCHO_DE_LO_VENDIDO)
	_desplazamiento.text = TEXTO_DEL_DESPLAZAMIENTO
	_etiqueta_del_total.text = TEXTO_DE_LA_ETIQUETA_TOTAL
	_guardar_medidas_de_escritorio()
	_scroll.gui_input.connect(_al_tocar_la_lista)
	_scroll.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	RotuloDeSalida.poner_en(_salida)
	RotuloDeSalida.poner_en(_atajo_de_salida)
	_salida.visibility_changed.connect(_mostrar_la_informacion)
	ArrastreDeLista.en(_scroll)


func _guardar_medidas_de_escritorio() -> void:
	_alto_de_la_lista = _scroll.custom_minimum_size.y
	_ancho_de_la_informacion = _panel_de_informacion.custom_minimum_size.x
	_alto_del_encabezado = _encabezado.custom_minimum_size.y
	_margen_del_encabezado = _encabezado_margenes.get_theme_constant(&"margin_right")
	_separacion_del_encabezado = _encabezado_columnas.get_theme_constant(&"separation")
	_separacion_de_la_informacion = _informacion_contenido.get_theme_constant(&"separation")
	_ancho_del_total = _panel_del_total.custom_minimum_size.x
	_alto_del_total = _panel_del_total.custom_minimum_size.y
	_separacion_del_total = _columnas_del_total.get_theme_constant(&"separation")
	_ancho_de_la_etiqueta_del_total = _etiqueta_del_total.custom_minimum_size.x


func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_terminar_arrastre()
	elif que == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_terminar_arrastre()


## El dedo lo atiende `ArrastreDeLista`: acá sólo arrastra el mouse.
func _input(evento: InputEvent) -> void:
	if not _arrastrando or evento.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		if not evento.pressed:
			_terminar_arrastre()
			get_viewport().set_input_as_handled()
	elif evento is InputEventMouseMotion:
		var escala := _scroll.get_global_transform_with_canvas().get_scale().y
		var barra := _scroll.get_v_scroll_bar()
		_posicion_del_arrastre = clampf(
			_posicion_del_arrastre - evento.relative.y / escala,
			barra.min_value,
			maxf(barra.min_value, barra.max_value - barra.page)
		)
		_scroll.scroll_vertical = roundi(_posicion_del_arrastre)
		get_viewport().set_input_as_handled()


func _al_tocar_la_lista(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.device != InputEvent.DEVICE_ID_EMULATION:
		if evento.button_index == MOUSE_BUTTON_LEFT and evento.pressed:
			_arrastrando = true
			_posicion_del_arrastre = _scroll.scroll_vertical
			_pintar_cursor(Control.CURSOR_DRAG)
			_scroll.accept_event()


func _terminar_arrastre() -> void:
	if not _arrastrando:
		return
	_arrastrando = false
	_pintar_cursor(Control.CURSOR_POINTING_HAND)


func _pintar_cursor(forma: Control.CursorShape) -> void:
	_scroll.mouse_default_cursor_shape = forma
	for panel: PanelContainer in _filas.get_children():
		panel.mouse_default_cursor_shape = forma
		(panel.get_child(0) as Control).mouse_default_cursor_shape = forma


func mostrar(registro: RegistroDeVentas) -> void:
	if registro != _registro:
		_registro = registro
		_armar_filas()
	for producto in registro.productos():
		var unidades: Label = _unidades_por_id[producto.id]
		unidades.text = str(registro.unidades_de(producto))
	_total.text = texto_de_pesos(registro.total())
	if is_visible_in_tree():
		FocoDeLaInterfaz.en_el_primero(_filas)


## Reparte la planilla en tres diseños: escritorio, vertical táctil y apaisado táctil.
## En apaisado táctil la barra izquierda aloja `titulo_externo`, la cantidad de artículos,
## `boton_celular` (encima del total) y el total, mientras la tabla ocupa todo el alto a la derecha.
func acomodar(
	diseno: DisenoDeLaPantalla.Diseno, titulo_externo: Control = null, boton_celular: Control = null
) -> void:
	_diseno = diseno
	var en_vertical := diseno == DisenoDeLaPantalla.Diseno.VERTICAL
	var en_apaisado_tactil := diseno == DisenoDeLaPantalla.Diseno.APAISADO_TACTIL
	var tactil := DisenoDeLaPantalla.es_tactil(diseno)
	_columnas.vertical = en_vertical
	_columnas.move_child(_tabla, 0 if en_vertical else 1)
	_acomodar_la_barra_lateral(
		en_vertical, en_apaisado_tactil, tactil, titulo_externo, boton_celular
	)
	_acomodar_la_tabla(en_vertical, en_apaisado_tactil, tactil)
	LienzoDelTelefono.letra(_titulo_de_tabla, LienzoDelTelefono.LETRA_DE_TITULO, tactil)
	LienzoDelTelefono.letra(_etiqueta_del_total, LienzoDelTelefono.LETRA_DE_LECTURA, tactil)
	LienzoDelTelefono.letra(_total, LienzoDelTelefono.LETRA_DESTACADA, tactil)
	LienzoDelTelefono.letra(_salida, LienzoDelTelefono.LETRA_DE_LECTURA, tactil)
	LienzoDelTelefono.letra(_atajo_de_salida, LienzoDelTelefono.LETRA_DE_LECTURA, tactil)
	for fila in _armadas:
		_acomodar_la_fila(fila)
	_mostrar_la_informacion()


func _acomodar_la_barra_lateral(
	en_vertical: bool,
	en_apaisado_tactil: bool,
	tactil: bool,
	titulo_externo: Control,
	boton_celular: Control
) -> void:
	_panel_de_informacion.custom_minimum_size.x = (
		ANCHO_LATERAL_EN_APAISADO if en_apaisado_tactil else _ancho_de_la_informacion
	)
	_panel_de_informacion.size_flags_vertical = (
		Control.SIZE_EXPAND_FILL if en_apaisado_tactil else Control.SIZE_FILL
	)
	_informacion_contenido.add_theme_constant_override(
		&"separation",
		SEPARACION_LATERAL_EN_APAISADO if en_apaisado_tactil else _separacion_de_la_informacion
	)
	for sobra: Control in [_titulo, _subtitulo, _ayuda, _operador]:
		sobra.visible = not tactil
	_separador.visible = not en_vertical
	_espacio.visible = not en_vertical
	(_salida.get_parent() as Control).visible = not en_apaisado_tactil
	_acomodar_la_cantidad(en_apaisado_tactil)
	_acomodar_el_total(en_vertical, en_apaisado_tactil)
	if en_apaisado_tactil:
		_ordenar_la_barra_lateral(titulo_externo, boton_celular)


func _acomodar_la_cantidad(en_apaisado_tactil: bool) -> void:
	if en_apaisado_tactil:
		if _cantidad.get_parent() != _informacion_contenido:
			_cantidad.reparent(_informacion_contenido, false)
		_cantidad.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_cantidad.visible = true
	else:
		if _cantidad.get_parent() != _informacion_del_pie:
			_cantidad.reparent(_informacion_del_pie, false)
			_informacion_del_pie.move_child(_cantidad, 0)
		_cantidad.autowrap_mode = TextServer.AUTOWRAP_OFF
	LienzoDelTelefono.letra(_cantidad, LienzoDelTelefono.LETRA_DE_LECTURA, en_apaisado_tactil)


func _acomodar_el_total(en_vertical: bool, en_apaisado_tactil: bool) -> void:
	if en_apaisado_tactil:
		if _panel_del_total.get_parent() != _informacion_contenido:
			_panel_del_total.reparent(_informacion_contenido, false)
		_panel_del_total.custom_minimum_size = Vector2(0.0, ALTO_DEL_TOTAL_EN_APAISADO)
		_panel_del_total.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_panel_del_total.size_flags_vertical = Control.SIZE_FILL
		_panel_del_total.add_theme_stylebox_override(&"panel", _estilo_total_en_apaisado())
		_columnas_del_total.vertical = true
		_columnas_del_total.add_theme_constant_override(&"separation", 4)
		_etiqueta_del_total.custom_minimum_size.x = 0.0
		_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	else:
		if _panel_del_total.get_parent() != _pie:
			_panel_del_total.reparent(_pie, false)
			_pie.move_child(_panel_del_total, _pie.get_child_count() - 1)
		_panel_del_total.custom_minimum_size = Vector2(_ancho_del_total, _alto_del_total)
		_panel_del_total.size_flags_horizontal = (
			Control.SIZE_EXPAND_FILL if en_vertical else Control.SIZE_FILL
		)
		_panel_del_total.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_panel_del_total.remove_theme_stylebox_override(&"panel")
		_columnas_del_total.vertical = false
		_columnas_del_total.add_theme_constant_override(&"separation", _separacion_del_total)
		_etiqueta_del_total.custom_minimum_size.x = _ancho_de_la_etiqueta_del_total
		_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _ordenar_la_barra_lateral(titulo_externo: Control, boton_celular: Control) -> void:
	var orden: Array[Control] = []
	if titulo_externo != null:
		if titulo_externo.get_parent() != _informacion_contenido:
			titulo_externo.reparent(_informacion_contenido, false)
		orden.append(titulo_externo)
	orden.append(_separador)
	orden.append(_cantidad)
	orden.append(_espacio)
	if boton_celular != null:
		if boton_celular.get_parent() != _informacion_contenido:
			boton_celular.reparent(_informacion_contenido, false)
		boton_celular.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		boton_celular.custom_minimum_size = Vector2(0.0, LienzoDelTelefono.LADO_TOCABLE)
		orden.append(boton_celular)
	orden.append(_panel_del_total)
	for indice in orden.size():
		_informacion_contenido.move_child(orden[indice], indice)


func _estilo_total_en_apaisado() -> StyleBoxFlat:
	if _estilo_del_total_en_apaisado == null:
		var base := _panel_del_total.get_theme_stylebox(&"panel") as StyleBoxFlat
		_estilo_del_total_en_apaisado = (base.duplicate() if base != null else StyleBoxFlat.new())
		_estilo_del_total_en_apaisado.content_margin_top = MARGEN_VERTICAL_DEL_TOTAL_EN_APAISADO
		_estilo_del_total_en_apaisado.content_margin_bottom = MARGEN_VERTICAL_DEL_TOTAL_EN_APAISADO
	return _estilo_del_total_en_apaisado


func _acomodar_la_tabla(en_vertical: bool, en_apaisado_tactil: bool, tactil: bool) -> void:
	_titulo_de_tabla.visible = not en_apaisado_tactil
	_pie.visible = not en_apaisado_tactil
	_informacion_del_pie.visible = not tactil
	_encabezado.visible = not en_vertical
	_encabezado.custom_minimum_size.y = (
		ALTO_DEL_ENCABEZADO_EN_APAISADO if en_apaisado_tactil else _alto_del_encabezado
	)
	_encabezado_margenes.add_theme_constant_override(
		&"margin_right",
		MARGEN_DEL_ENCABEZADO_EN_APAISADO if en_apaisado_tactil else _margen_del_encabezado
	)
	_encabezado_columnas.add_theme_constant_override(
		&"separation",
		SEPARACION_DATOS_EN_APAISADO if en_apaisado_tactil else _separacion_del_encabezado
	)
	_columna_imagen.custom_minimum_size.x = (
		ANCHO_DE_LA_IMAGEN_EN_APAISADO if en_apaisado_tactil else ANCHO_DE_LA_IMAGEN
	)
	_columna_imagen.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER if en_apaisado_tactil else HORIZONTAL_ALIGNMENT_LEFT
	)
	_columna_precio.custom_minimum_size.x = (
		ANCHO_DEL_PRECIO_EN_APAISADO if en_apaisado_tactil else ANCHO_DEL_PRECIO
	)
	_columna_precio.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_RIGHT if en_apaisado_tactil else HORIZONTAL_ALIGNMENT_LEFT
	)
	_columna_vendido.custom_minimum_size.x = (
		ANCHO_DE_LO_VENDIDO_EN_APAISADO if en_apaisado_tactil else ANCHO_DE_LO_VENDIDO
	)
	_columna_vendido.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER if en_apaisado_tactil else HORIZONTAL_ALIGNMENT_LEFT
	)
	for columna: Label in [
		_columna_imagen, _columna_marca, _columna_producto, _columna_precio, _columna_vendido
	]:
		LienzoDelTelefono.letra(columna, LienzoDelTelefono.LETRA_DE_LECTURA, en_apaisado_tactil)
	# En táctil la tabla se lleva el alto que sobra y la lista no pide el alto de escritorio.
	var alto := Control.SIZE_EXPAND_FILL if tactil else Control.SIZE_FILL
	_tabla.size_flags_vertical = alto
	_scroll.size_flags_vertical = alto
	_scroll.custom_minimum_size.y = 0.0 if tactil else _alto_de_la_lista


## En vertical el panel de información lleva sólo la salida: sin ella, en modo táctil, no queda
## una barra vacía al pie.
func _mostrar_la_informacion() -> void:
	_panel_de_informacion.visible = (
		_diseno != DisenoDeLaPantalla.Diseno.VERTICAL or _salida.visible
	)


## La fila conserva sus columnas: en vertical se esconden dos y la marca dice las tres; en apaisado
## táctil vuelve a renglón simple con botones tocables.
func _acomodar_la_fila(fila: Fila) -> void:
	var en_vertical := _diseno == DisenoDeLaPantalla.Diseno.VERTICAL
	var en_apaisado_tactil := _diseno == DisenoDeLaPantalla.Diseno.APAISADO_TACTIL
	var tactil := DisenoDeLaPantalla.es_tactil(_diseno)
	var lineas: Array[String] = [fila.producto.nombre.to_upper()]
	if en_vertical:
		lineas.append(Catalogo.rubro_de(fila.producto.id).to_upper())
		lineas.append(texto_de_pesos(fila.producto.precio))
	fila.marca.text = "\n".join(lineas)
	fila.marca.autowrap_mode = (
		TextServer.AUTOWRAP_WORD_SMART if en_vertical else TextServer.AUTOWRAP_OFF
	)
	fila.marca.text_overrun_behavior = (
		TextServer.OVERRUN_NO_TRIMMING if en_vertical else TextServer.OVERRUN_TRIM_ELLIPSIS
	)
	fila.rubro.visible = not en_vertical
	fila.precio.visible = not en_vertical
	fila.precio.custom_minimum_size.x = (
		ANCHO_DEL_PRECIO_EN_APAISADO if en_apaisado_tactil else ANCHO_DEL_PRECIO
	)
	fila.precio.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_RIGHT if en_apaisado_tactil else HORIZONTAL_ALIGNMENT_LEFT
	)
	fila.panel.custom_minimum_size.y = (
		0.0
		if en_vertical
		else (LienzoDelTelefono.LADO_TOCABLE if en_apaisado_tactil else ALTO_DE_LA_FILA)
	)
	var lado := LienzoDelTelefono.LADO_TOCABLE if tactil else LADO_DEL_BOTON
	var ancho_imagen := (
		lado
		if en_vertical
		else (ANCHO_DE_LA_IMAGEN_EN_APAISADO if en_apaisado_tactil else ANCHO_DE_LA_IMAGEN)
	)
	var lado_imagen := (
		lado
		if en_vertical
		else (LADO_DE_LA_IMAGEN_EN_APAISADO if en_apaisado_tactil else ALTO_DE_LA_FILA)
	)
	fila.imagen.custom_minimum_size = Vector2(lado_imagen, lado_imagen)
	(fila.imagen.get_parent() as Control).custom_minimum_size.x = ancho_imagen
	fila.pisos.add_theme_constant_override(
		&"separation", SEPARACION_PISOS_EN_APAISADO if en_apaisado_tactil else 24
	)
	fila.datos.add_theme_constant_override(
		&"separation", SEPARACION_DATOS_EN_APAISADO if en_apaisado_tactil else 24
	)
	fila.grupo_botones.add_theme_constant_override(
		&"separation", SEPARACION_BOTONES_EN_APAISADO if en_apaisado_tactil else 24
	)
	for boton in fila.botones:
		boton.custom_minimum_size = Vector2.ONE * lado
		LienzoDelTelefono.letra(boton, LienzoDelTelefono.LETRA_DE_TITULO, tactil)
	fila.unidades.custom_minimum_size = (
		Vector2(ANCHO_DE_LAS_UNIDADES_EN_APAISADO, lado)
		if en_apaisado_tactil
		else Vector2.ONE * lado
	)
	LienzoDelTelefono.letra(fila.marca, LienzoDelTelefono.LETRA_DE_LECTURA, tactil)
	LienzoDelTelefono.letra(fila.rubro, LienzoDelTelefono.LETRA_DE_LECTURA, tactil)
	LienzoDelTelefono.letra(fila.precio, LienzoDelTelefono.LETRA_DE_LECTURA, tactil)
	LienzoDelTelefono.letra(fila.unidades, LienzoDelTelefono.LETRA_DE_TITULO, tactil)


## El monto con el signo, un espacio y el punto como separador de miles. La planilla no produce
## montos negativos.
static func texto_de_pesos(monto: int) -> String:
	var cifras := str(monto)
	var miles := ""
	while cifras.length() > 3:
		miles = "." + cifras.substr(cifras.length() - 3) + miles
		cifras = cifras.substr(0, cifras.length() - 3)
	return "$ " + cifras + miles


func _encabezar(columna: Label, texto: String, ancho: float, peso: float = 0.0) -> void:
	columna.text = texto
	columna.custom_minimum_size.x = ancho
	columna.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if peso > 0.0:
		columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		columna.size_flags_stretch_ratio = peso


func _armar_filas() -> void:
	for vieja in _filas.get_children():
		_filas.remove_child(vieja)
		vieja.queue_free()
	_unidades_por_id.clear()
	_armadas.clear()
	for producto in _registro.productos():
		var fila := _fila_de(producto)
		_filas.add_child(fila.panel)
		_armadas.append(fila)
		_acomodar_la_fila(fila)
	_cantidad.text = TEXTO_DE_LA_CANTIDAD % _unidades_por_id.size()


func _fila_de(producto: Producto) -> Fila:
	var armada := Fila.new()
	armada.producto = producto
	var panel := PanelContainer.new()
	armada.panel = panel
	panel.theme_type_variation = (
		&"FilaAlternaDelRegistro" if _filas.get_child_count() % 2 else &"FilaDelRegistro"
	)
	panel.custom_minimum_size = Vector2(0, ALTO_DE_LA_FILA)
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# Con el joystick se elige la fila entera: arriba y abajo pasan de producto, y los costados
	# restan y suman. Los dos botones siguen siendo del clic.
	panel.focus_mode = Control.FOCUS_ALL
	panel.gui_input.connect(_al_elegir_la_fila.bind(producto, panel))
	panel.focus_entered.connect(_resaltar.bind(panel, true))
	panel.focus_exited.connect(_resaltar.bind(panel, false))
	var pisos := BoxContainer.new()
	pisos.name = "Pisos"
	pisos.add_theme_constant_override(&"separation", 24)
	pisos.mouse_filter = Control.MOUSE_FILTER_PASS
	pisos.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	armada.pisos = pisos
	panel.add_child(pisos)
	var fila := _piso(pisos)
	fila.name = "Datos"
	fila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	armada.datos = fila
	var marco := CenterContainer.new()
	marco.custom_minimum_size = Vector2(ANCHO_DE_LA_IMAGEN, 0)
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(marco)
	var imagen := TextureRect.new()
	imagen.texture = IMAGENES.get(producto.id)
	imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	imagen.custom_minimum_size = Vector2(ANCHO_DE_LA_IMAGEN, ALTO_DE_LA_FILA)
	imagen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marco.add_child(imagen)
	armada.imagen = imagen
	armada.marca = _etiqueta(producto.nombre.to_upper(), 0, PESO_DE_LA_MARCA)
	fila.add_child(armada.marca)
	armada.rubro = _etiqueta(Catalogo.rubro_de(producto.id).to_upper(), 0, PESO_DEL_RUBRO)
	fila.add_child(armada.rubro)
	armada.precio = _etiqueta(texto_de_pesos(producto.precio), ANCHO_DEL_PRECIO)
	fila.add_child(armada.precio)
	var botones := _piso(pisos)
	botones.name = "Botones"
	botones.alignment = BoxContainer.ALIGNMENT_END
	armada.grupo_botones = botones
	var restar := _boton(TEXTO_DE_RESTAR, func() -> void: resta_pedida.emit(producto))
	restar.name = "Restar"
	botones.add_child(restar)
	var unidades := _etiqueta("", 64)
	unidades.name = "Unidades"
	unidades.theme_type_variation = &"CantidadDelRegistro"
	unidades.custom_minimum_size.y = 64
	unidades.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	unidades.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_unidades_por_id[producto.id] = unidades
	armada.unidades = unidades
	botones.add_child(unidades)
	var sumar := _boton(TEXTO_DE_SUMAR, func() -> void: suma_pedida.emit(producto))
	sumar.name = "Sumar"
	botones.add_child(sumar)
	armada.botones = [restar, sumar]
	return armada


func _piso(pisos: BoxContainer) -> HBoxContainer:
	var piso := HBoxContainer.new()
	piso.add_theme_constant_override(&"separation", 24)
	piso.mouse_filter = Control.MOUSE_FILTER_PASS
	piso.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pisos.add_child(piso)
	return piso


func _etiqueta(texto: String, ancho: float, peso: float = 0.0) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.custom_minimum_size = Vector2(ancho, 0)
	etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	etiqueta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if peso > 0.0:
		etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		etiqueta.size_flags_stretch_ratio = peso
	return etiqueta


func _resaltar(panel: PanelContainer, elegida: bool) -> void:
	panel.self_modulate = COLOR_DE_LA_FILA_ELEGIDA if elegida else Color.WHITE


## Con la fila elegida, la izquierda resta una unidad y la derecha suma una.
func _al_elegir_la_fila(evento: InputEvent, producto: Producto, panel: PanelContainer) -> void:
	if evento.is_action_pressed(&"ui_left"):
		resta_pedida.emit(producto)
		panel.accept_event()
	elif evento.is_action_pressed(&"ui_right"):
		suma_pedida.emit(producto)
		panel.accept_event()


## El clic queda en el botón y la rueda llega a la lista. Así un «+» no inicia un arrastre.
func _boton(texto: String, al_apretar: Callable) -> Button:
	var boton := Button.new()
	boton.text = texto
	boton.theme_type_variation = &"BotonDelRegistro"
	boton.custom_minimum_size = Vector2.ONE * LADO_DEL_BOTON
	boton.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	boton.mouse_filter = Control.MOUSE_FILTER_STOP
	boton.mouse_force_pass_scroll_events = true
	boton.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	boton.focus_mode = Control.FOCUS_NONE
	boton.pressed.connect(al_apretar)
	return boton
