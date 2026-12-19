## El texto de salida de una pantalla según el modo de entrada: en modo táctil no nombra el mouse
## y lleva la X, que es con lo que se sale.
class_name RotuloDeSalida
extends Node

const TEXTO_TACTIL := "VOLVER AL LOCAL"
const ICONO := ControlesTactiles.ICONO_CERRAR
const AIRE_DEL_ICONO := 12.0

var _rotulo: Label
var _icono: TextureRect
var _texto_tactil: String
var _texto_de_siempre: String
var _tactil: bool = false


## Sin `texto_tactil`, el rótulo se esconde en modo táctil. El texto de siempre ya está puesto.
static func poner_en(rotulo: Label, texto_tactil: String = TEXTO_TACTIL) -> void:
	var cambio := RotuloDeSalida.new()
	cambio._rotulo = rotulo
	cambio._texto_tactil = texto_tactil
	cambio._texto_de_siempre = rotulo.text
	if not texto_tactil.is_empty():
		cambio._armar_el_icono()
		# La letra en vertical cambia después: el ícono se mide de nuevo.
		rotulo.theme_changed.connect(cambio._reacomodar)
		rotulo.resized.connect(cambio._reacomodar)
	rotulo.add_child(cambio)


func _process(_delta: float) -> void:
	var tactil := DetectorDeModoDeEntrada.tactil_activo()
	if tactil != _tactil:
		_cambiar(tactil)


func _cambiar(tactil: bool) -> void:
	_tactil = tactil
	if _texto_tactil.is_empty():
		_rotulo.visible = not tactil
		return
	_rotulo.text = _texto_tactil if tactil else _texto_de_siempre
	_icono.visible = tactil
	_dejar_lugar_al_icono()
	_ubicar_el_icono()


func _reacomodar() -> void:
	if _tactil:
		_dejar_lugar_al_icono()
		_ubicar_el_icono()


## Alineado a la izquierda, el texto se corre para que el ícono quede adentro.
func _dejar_lugar_al_icono() -> void:
	if _rotulo.horizontal_alignment != HORIZONTAL_ALIGNMENT_LEFT:
		return
	if not _tactil:
		_rotulo.remove_theme_stylebox_override(&"normal")
		return
	var puesto := _rotulo.get_theme_stylebox(&"normal")
	if (
		puesto is StyleBoxEmpty
		and is_equal_approx(puesto.content_margin_left, _lado() + AIRE_DEL_ICONO)
	):
		return
	var margen := StyleBoxEmpty.new()
	margen.content_margin_left = _lado() + AIRE_DEL_ICONO
	_rotulo.add_theme_stylebox_override(&"normal", margen)


func _ubicar_el_icono() -> void:
	if not _tactil:
		return
	var letra := _rotulo.get_theme_font_size(&"font_size")
	var ancho := (
		_rotulo
		. get_theme_font(&"font")
		. get_string_size(_rotulo.text, HORIZONTAL_ALIGNMENT_LEFT, -1, letra)
		. x
	)
	var lado := _lado()
	var desde := lado + AIRE_DEL_ICONO
	match _rotulo.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_CENTER:
			desde = (_rotulo.size.x - ancho) / 2.0
		HORIZONTAL_ALIGNMENT_RIGHT:
			desde = _rotulo.size.x - ancho
	_icono.size = Vector2.ONE * lado
	_icono.position = Vector2(desde - AIRE_DEL_ICONO - lado, (_rotulo.size.y - lado) / 2.0)


func _lado() -> float:
	return float(_rotulo.get_theme_font_size(&"font_size"))


func _armar_el_icono() -> void:
	_icono = TextureRect.new()
	_icono.name = "Icono"
	_icono.texture = ICONO
	_icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icono.visible = false
	_rotulo.add_child(_icono)
	_rotulo.resized.connect(_ubicar_el_icono)
