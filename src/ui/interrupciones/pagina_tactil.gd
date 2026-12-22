## La pestaña TÁCTIL de la pantalla de controles: el celular de ejemplo y, debajo, las dos
## leyendas y la nota de los botones que aparecen solos. En apaisado de escritorio las leyendas van
## a los lados, con la nota entre las dos; con el diseño táctil, una debajo de la otra y la nota al
## final. El celular se ve en la orientación de la pantalla, como lo tiene el jugador.
class_name PaginaTactil
extends VBoxContainer

const SEPARACION := 32
## El ancho de las leyendas en apaisado: deja el mismo margen a los dos lados.
const ANCHO_DE_LAS_LEYENDAS := 1520.0
const SEPARACION_DE_LOS_RENGLONES := 2
const SEPARACION_DEL_ICONO := 18
const LADO_DEL_ICONO := 44.0
## La letra del diseño apaisado. Con el diseño táctil queda la del tema, que se lee en un teléfono.
const LETRA_EN_APAISADO := 26
const COLOR := Color("f0f4d1")
const TEXTO_DE_MOVERSE := "Apoyá a la izquierda: Moverse"
const TEXTO_DE_MIRAR := "Deslizar a la derecha: Mirar"
const TEXTO_DE_INTERACTUAR := "Interactuar"
const TEXTO_DE_EXAMINAR := "Examinar"
const TEXTO_DE_AGACHARSE := "Agacharse"
const TEXTO_DE_AGARRAR := "Agarrar / Soltar"
const TEXTO_DEL_CELULAR := "Abrir el celular"
const TEXTO_DE_PAUSA := "Pausa"
const TEXTO_DE_SALIR := "Salir de interfaces"
const TEXTO_DE_LA_NOTA := "Agarrar, Interactuar y Examinar aparecen cuando se pueden usar."
## En columna el celular se achica para que las leyendas queden cerca.
const ESCALA_DEL_CELULAR_VERTICAL := 0.65
const ANCHO_DE_LA_NOTA := 420.0
const ANCHO_DOS_COLUMNAS := 900.0
const SEPARACION_DE_COLUMNAS := 64
const ESCALA_MINIMA_APAISADO_TACTIL := 0.80
const ESCALA_MAXIMA_APAISADO_TACTIL := 1.25

var celular: CelularDeEjemplo

var _lugar_del_celular: Control
var _leyendas: BoxContainer
var _nota: Label
var _columnas: Array[VBoxContainer] = []
var _textos: Array[Label] = []


func _ready() -> void:
	add_theme_constant_override(&"separation", SEPARACION)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_lugar_del_celular = Control.new()
	_lugar_del_celular.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lugar_del_celular.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_lugar_del_celular)
	celular = CelularDeEjemplo.new()
	_lugar_del_celular.add_child(celular)
	_leyendas = BoxContainer.new()
	_leyendas.name = "Leyendas"
	_leyendas.add_theme_constant_override(&"separation", SEPARACION_DE_LOS_RENGLONES)
	_leyendas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_leyendas)
	_columna(
		[
			[_joystick_chico(), TEXTO_DE_MOVERSE],
			[_flechas(), TEXTO_DE_MIRAR],
			[_icono(ControlesTactiles.ICONO_MANO, Vector2(36, 36)), TEXTO_DE_INTERACTUAR],
			[_icono(ControlesTactiles.ICONO_OJO, Vector2(36, 28)), TEXTO_DE_EXAMINAR],
			[_icono(ControlesTactiles.ICONO_AGACHARSE, Vector2(24, 30)), TEXTO_DE_AGACHARSE],
		]
	)
	_columna(
		[
			[_icono(ControlesTactiles.ICONO_CAJA, Vector2(36, 32)), TEXTO_DE_AGARRAR],
			[_telefono(), TEXTO_DEL_CELULAR],
			[_icono(ControlesTactiles.ICONO_PAUSA, Vector2(24, 28)), TEXTO_DE_PAUSA],
			[_icono(ControlesTactiles.ICONO_CERRAR, Vector2(28, 28)), TEXTO_DE_SALIR],
		]
	)
	_nota = Label.new()
	_nota.text = TEXTO_DE_LA_NOTA
	_nota.theme_type_variation = &"TextoDelMenu"
	_nota.modulate.a = PantallaDeControles.OPACIDAD_DE_LO_FIJO
	_nota.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_textos.append(_nota)
	_leyendas.add_child(_nota)
	poner_en_columna(false, false)


func columnas() -> Array[VBoxContainer]:
	return _columnas


func nota() -> Label:
	return _nota


## `en_columna` usa el diseño táctil; `ancho` es el ancho útil de la lista y `alto_disponible`
## permite ajustar el celular sin desbordar en apaisado bajo. `celular_vertical` es la orientación
## de la pantalla, que no es la del diseño.
func poner_en_columna(
	en_columna: bool,
	celular_vertical: bool,
	ancho: float = ANCHO_DE_LAS_LEYENDAS,
	alto_disponible: float = 0.0
) -> void:
	var apaisado_tactil := en_columna and not celular_vertical and ancho >= ANCHO_DOS_COLUMNAS
	var vertical := en_columna and not apaisado_tactil
	celular.poner_vertical(celular_vertical)
	var escala := 1.0
	if apaisado_tactil:
		escala = clampf(
			ancho / 1000.0, ESCALA_MINIMA_APAISADO_TACTIL, ESCALA_MAXIMA_APAISADO_TACTIL
		)
		if alto_disponible > 0.0:
			var escala_por_alto := (alto_disponible * 0.62) / celular.custom_minimum_size.y
			escala = clampf(
				minf(escala, escala_por_alto),
				ESCALA_MINIMA_APAISADO_TACTIL,
				ESCALA_MAXIMA_APAISADO_TACTIL
			)
	elif vertical:
		escala = ESCALA_DEL_CELULAR_VERTICAL
	celular.scale = Vector2.ONE * escala
	_lugar_del_celular.custom_minimum_size = celular.custom_minimum_size * escala
	if apaisado_tactil:
		if _nota.get_parent() != self:
			_nota.reparent(self, false)
		_nota.custom_minimum_size.x = minf(ancho, 1200.0)
		_nota.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_leyendas.vertical = false
		_leyendas.alignment = BoxContainer.ALIGNMENT_CENTER
		_leyendas.add_theme_constant_override(&"separation", SEPARACION_DE_COLUMNAS)
		_leyendas.custom_minimum_size.x = 0.0
		for columna: VBoxContainer in _columnas:
			columna.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		for texto: Label in _textos:
			texto.remove_theme_font_size_override(&"font_size")
		return
	if _nota.get_parent() != _leyendas:
		_nota.reparent(_leyendas, false)
	_nota.custom_minimum_size.x = ancho if vertical else ANCHO_DE_LA_NOTA
	_nota.size_flags_horizontal = (
		Control.SIZE_SHRINK_BEGIN if vertical else Control.SIZE_EXPAND_FILL
	)
	_nota.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_LEFT if vertical else HORIZONTAL_ALIGNMENT_CENTER
	)
	_leyendas.move_child(_nota, _leyendas.get_child_count() - 1 if vertical else 1)
	_leyendas.vertical = vertical
	_leyendas.alignment = BoxContainer.ALIGNMENT_BEGIN
	_leyendas.add_theme_constant_override(&"separation", SEPARACION_DE_LOS_RENGLONES)
	_leyendas.custom_minimum_size.x = 0.0 if vertical else ANCHO_DE_LAS_LEYENDAS
	var lados := [Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_END]
	for indice: int in _columnas.size():
		_columnas[indice].size_flags_horizontal = (
			Control.SIZE_SHRINK_BEGIN if vertical else Control.SIZE_EXPAND | lados[indice]
		)
	for texto: Label in _textos:
		if vertical:
			texto.remove_theme_font_size_override(&"font_size")
		else:
			texto.add_theme_font_size_override(&"font_size", LETRA_EN_APAISADO)


## Un renglón por cada par de ícono y texto.
func _columna(renglones: Array) -> void:
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override(&"separation", SEPARACION_DE_LOS_RENGLONES)
	for renglon: Array in renglones:
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override(&"separation", SEPARACION_DEL_ICONO)
		var lugar := Control.new()
		lugar.custom_minimum_size = Vector2.ONE * LADO_DEL_ICONO
		lugar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var icono: Control = renglon[0]
		icono.position = (lugar.custom_minimum_size - icono.size) / 2.0
		lugar.add_child(icono)
		fila.add_child(lugar)
		var texto := Label.new()
		texto.text = renglon[1]
		texto.theme_type_variation = &"TextoDelMenu"
		texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		fila.add_child(texto)
		_textos.append(texto)
		columna.add_child(fila)
	_columnas.append(columna)
	_leyendas.add_child(columna)


## Los íconos del local son blancos: acá van del color del texto.
static func _icono(textura: Texture2D, tamano: Vector2) -> TextureRect:
	var icono := TextureRect.new()
	icono.texture = textura
	icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icono.size = tamano
	icono.modulate = COLOR
	return icono


## El ícono del botón del celular, que ya es de ese color.
static func _telefono() -> TextureRect:
	var telefono := _icono(CelularDeEjemplo.ICONO_DEL_CELULAR, Vector2(22, 34))
	telefono.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	telefono.modulate = Color.WHITE
	return telefono


static func _flechas() -> Control:
	var flechas := Control.new()
	flechas.size = Vector2(28, 21)
	var izquierda := _icono(ControlesTactiles.FLECHA_IZQUIERDA, Vector2(12, 21))
	var derecha := _icono(ControlesTactiles.FLECHA_DERECHA, Vector2(12, 21))
	derecha.position.x = 16.0
	flechas.add_child(izquierda)
	flechas.add_child(derecha)
	return flechas


## El joystick en chico: el aro y la perilla.
static func _joystick_chico() -> Panel:
	var aro := _redondel(36.0, Color.TRANSPARENT, 2)
	var perilla := _redondel(14.0, COLOR, 0)
	perilla.position = (aro.size - perilla.size) / 2.0
	aro.add_child(perilla)
	return aro


static func _redondel(diametro: float, fondo: Color, borde: int) -> Panel:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fondo
	estilo.border_color = COLOR
	estilo.set_border_width_all(borde)
	estilo.set_corner_radius_all(roundi(diametro / 2.0))
	var redondel := Panel.new()
	redondel.size = Vector2.ONE * diametro
	redondel.add_theme_stylebox_override(&"panel", estilo)
	return redondel
