## El celular de la pestaña TÁCTIL, con los controles táctiles del local dentro. Se ve apaisado o
## vertical, como el teléfono del jugador.
##
## Se arma con los lados, las esquinas, los colores y los íconos de `ControlesTactiles` y del botón
## del celular: no es una imagen. La pantalla mide una unidad por punto, porque su lado corto es el
## del diseño táctil. El joystick del local no tiene lugar: acá va bajo un pulgar. Nada responde.
class_name CelularDeEjemplo
extends Control

const PANTALLA := Vector2(904.0, 430.0)
## Lo que el marco deja alrededor de la pantalla: la cámara va en el lado ancho.
const BISEL := Vector4(44.0, 16.0, 52.0, 24.0)
const RADIO_DEL_MARCO := 56.0
const BORDE_DEL_MARCO := 4
const RADIO_DE_LA_PANTALLA := 18.0
const FONDO_DE_LA_PANTALLA := Color("080d0a")
const JUEGO := preload("res://assets/ui/manada/fondo_inicio.png")
const OPACIDAD_DEL_JUEGO := 0.45
const DIAMETRO_DE_LA_CAMARA := 10.0
const COLOR_DE_LA_CAMARA := Color(0.94, 0.96, 0.82, 0.6)
const DIAMETRO_DE_LA_MIRA := 8.0
const ICONO_DEL_CELULAR := preload("res://assets/ui/manada/celular.svg")
## Dónde apoya el pulgar, desde la esquina de abajo a la izquierda, y hacia dónde empuja.
const PULGAR := Vector2(110.0, 204.0)
const INCLINACION_DEL_PULGAR := Vector2(0.35, -0.55)
const DIAMETRO_DEL_DEDO := 76.0
const COLOR_DEL_DEDO := Color(1.0, 1.0, 1.0, 0.28)

var _vertical := false
var _marco: Panel
var _camara: Panel
var _pantalla: Panel
var _juego: TextureRect
var _mira: Panel
var _deslizar: HBoxContainer
var _controles: Dictionary[StringName, Control] = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# El local no escala su letra con la preferencia de textos: su dibujo tampoco.
	theme = Theme.new()
	_armar_el_marco()
	_armar_la_indicacion()
	_armar_los_controles()
	_acomodar()


## El control del ejemplo que se llama como el del local.
func control(nombre: StringName) -> Control:
	return _pantalla.get_node(NodePath(nombre))


func poner_vertical(vertical: bool) -> void:
	_vertical = vertical
	if _pantalla != null:
		_acomodar()


func _armar_el_marco() -> void:
	_marco = _caja(
		Vector2.ZERO, _estilo(Color.BLACK, Color.WHITE, BORDE_DEL_MARCO, RADIO_DEL_MARCO)
	)
	add_child(_marco)
	_camara = _circulo(DIAMETRO_DE_LA_CAMARA, COLOR_DE_LA_CAMARA)
	_marco.add_child(_camara)
	_pantalla = _caja(
		Vector2.ZERO, _estilo(FONDO_DE_LA_PANTALLA, FONDO_DE_LA_PANTALLA, 0, RADIO_DE_LA_PANTALLA)
	)
	_marco.add_child(_pantalla)
	_juego = TextureRect.new()
	_juego.texture = JUEGO
	_juego.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_juego.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_juego.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_juego.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_juego.modulate.a = OPACIDAD_DEL_JUEGO
	_pantalla.add_child(_juego)
	_mira = _circulo(DIAMETRO_DE_LA_MIRA, Color.WHITE)
	_pantalla.add_child(_mira)


func _armar_la_indicacion() -> void:
	_deslizar = HBoxContainer.new()
	_deslizar.name = "Deslizar"
	_deslizar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deslizar.add_theme_constant_override(&"separation", 8)
	var texto := Label.new()
	texto.text = ControlesTactiles.TEXTO_DE_DESLIZAR
	texto.add_theme_font_override(&"font", ControlesTactiles.FUENTE)
	texto.add_theme_font_size_override(&"font_size", 22)
	_deslizar.add_child(_imagen(ControlesTactiles.FLECHA_IZQUIERDA))
	_deslizar.add_child(texto)
	_deslizar.add_child(_imagen(ControlesTactiles.FLECHA_DERECHA))
	_pantalla.add_child(_deslizar)


func _armar_los_controles() -> void:
	_boton(
		ControlesTactiles.SALIDA,
		ControlesTactiles.LADO_DE_LA_SALIDA,
		_estilo(ControlesTactiles.FONDO, ControlesTactiles.BORDE, 2, 0.0),
		ControlesTactiles.ICONO_PAUSA
	)
	_armar_el_joystick()
	_armar_el_celular()
	var redondos: Array = [
		[ControlesTactiles.AGARRAR, ControlesTactiles.LADO_DEL_BOTON, ControlesTactiles.ICONO_CAJA],
		[
			ControlesTactiles.INTERACTUAR,
			ControlesTactiles.LADO_DE_INTERACTUAR,
			ControlesTactiles.ICONO_MANO,
		],
		[ControlesTactiles.EXAMINAR, ControlesTactiles.LADO_DEL_BOTON, ControlesTactiles.ICONO_OJO],
		[
			ControlesTactiles.AGACHARSE,
			ControlesTactiles.LADO_DEL_BOTON,
			ControlesTactiles.ICONO_AGACHARSE,
		],
	]
	for dato: Array in redondos:
		var lado: float = dato[1]
		var borde := (
			ControlesTactiles.BORDE_CALIDO
			if dato[0] == ControlesTactiles.INTERACTUAR
			else ControlesTactiles.BORDE
		)
		_boton(dato[0], lado, _estilo(ControlesTactiles.FONDO, borde, 3, lado / 2.0), dato[2])


## El joystick que aparece bajo el pulgar, con el dedo encima y la perilla empujada.
func _armar_el_joystick() -> void:
	var lado := ControlesTactiles.LADO_DEL_JOYSTICK
	var aro := _caja(
		Vector2.ONE * lado,
		_estilo(ControlesTactiles.FONDO_DEL_JOYSTICK, ControlesTactiles.BORDE_CALIDO, 3, lado / 2.0)
	)
	aro.name = ControlesTactiles.JOYSTICK
	var perilla := _circulo(ControlesTactiles.LADO_DE_LA_PERILLA, ControlesTactiles.BORDE)
	perilla.name = "Perilla"
	var recorrido := (lado - ControlesTactiles.LADO_DE_LA_PERILLA) / 2.0
	perilla.position = (aro.size - perilla.size) / 2.0 + INCLINACION_DEL_PULGAR * recorrido
	aro.add_child(perilla)
	var dedo := _circulo(DIAMETRO_DEL_DEDO, COLOR_DEL_DEDO)
	dedo.name = "Dedo"
	dedo.position = perilla.position + (perilla.size - dedo.size) / 2.0
	aro.add_child(dedo)
	_pantalla.add_child(aro)
	_controles[ControlesTactiles.JOYSTICK] = aro


## El botón que en el local dibuja la pantalla del celular.
func _armar_el_celular() -> void:
	var lado := PantallaDelCelular.LADO_DEL_BOTON
	var boton := _caja(
		Vector2.ONE * lado,
		_estilo(
			PantallaDelCelular.FONDO_DEL_BOTON,
			PantallaDelCelular.PAPEL,
			roundi(PantallaDelCelular.BORDE_DEL_BOTON),
			lado / 2.0
		)
	)
	boton.name = ControlesTactiles.CELULAR
	var icono := _imagen(ICONO_DEL_CELULAR)
	icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icono.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icono.size = Vector2.ONE * PantallaDelCelular.ALTO_DEL_ICONO_EN_EL_BOTON
	icono.position = (boton.size - icono.size) / 2.0
	boton.add_child(icono)
	_pantalla.add_child(boton)
	_controles[ControlesTactiles.CELULAR] = boton


## Cada control desde su esquina de la pantalla, como los pone el local.
func _acomodar() -> void:
	var lienzo := Vector2(PANTALLA.y, PANTALLA.x) if _vertical else PANTALLA
	var bisel := Vector4(BISEL.y, BISEL.x, BISEL.w, BISEL.z) if _vertical else BISEL
	var tamano := lienzo + Vector2(bisel.x + bisel.z, bisel.y + bisel.w)
	custom_minimum_size = tamano
	_marco.size = tamano
	_pantalla.position = Vector2(bisel.x, bisel.y)
	_pantalla.size = lienzo
	_camara.position = (
		Vector2(tamano.x / 2.0, bisel.y / 2.0)
		if _vertical
		else Vector2(bisel.x / 2.0, tamano.y / 2.0)
	)
	_camara.position -= _camara.size / 2.0
	_juego.size = lienzo
	_mira.position = (lienzo - _mira.size) / 2.0
	_controles[ControlesTactiles.SALIDA].position = ControlesTactiles.ESQUINA_DE_LA_SALIDA
	var celular := _controles[ControlesTactiles.CELULAR]
	celular.position = Vector2(
		lienzo.x - ControlesTactiles.ESQUINA_DEL_CELULAR.x - celular.size.x,
		ControlesTactiles.ESQUINA_DEL_CELULAR.y
	)
	var esquinas := {
		ControlesTactiles.AGARRAR: ControlesTactiles.ESQUINA_DE_AGARRAR,
		ControlesTactiles.AGACHARSE: ControlesTactiles.ESQUINA_DE_AGACHARSE,
		ControlesTactiles.EXAMINAR: ControlesTactiles.ESQUINA_DE_EXAMINAR,
		ControlesTactiles.INTERACTUAR: ControlesTactiles.ESQUINA_DE_INTERACTUAR,
	}
	for nombre: StringName in esquinas:
		var boton := _controles[nombre]
		boton.position = lienzo - (esquinas[nombre] as Vector2) - boton.size
	var joystick := _controles[ControlesTactiles.JOYSTICK]
	joystick.position = Vector2(PULGAR.x, lienzo.y - PULGAR.y) - joystick.size / 2.0
	_deslizar.reset_size()
	var centro := (
		Vector2(lienzo.x * 0.75, lienzo.y - 274.0)
		if _vertical
		else Vector2(lienzo.x / 2.0 + 206.0, lienzo.y / 2.0 - 81.0)
	)
	_deslizar.position = centro - _deslizar.size / 2.0
	update_minimum_size()


func _boton(nombre: StringName, lado: float, estilo: StyleBoxFlat, textura: Texture2D) -> void:
	var boton := _caja(Vector2.ONE * lado, estilo)
	boton.name = nombre
	var icono := _imagen(textura)
	icono.name = "Icono"
	icono.size = textura.get_size()
	icono.position = (boton.size - icono.size) / 2.0
	boton.add_child(icono)
	_pantalla.add_child(boton)
	_controles[nombre] = boton


static func _caja(tamano: Vector2, estilo: StyleBoxFlat) -> Panel:
	var caja := Panel.new()
	caja.size = tamano
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_theme_stylebox_override(&"panel", estilo)
	return caja


static func _circulo(diametro: float, color: Color) -> Panel:
	return _caja(Vector2.ONE * diametro, _estilo(color, color, 0, diametro / 2.0))


static func _imagen(textura: Texture2D) -> TextureRect:
	var imagen := TextureRect.new()
	imagen.texture = textura
	imagen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	imagen.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	return imagen


static func _estilo(fondo: Color, borde: Color, ancho: int, radio: float) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fondo
	estilo.border_color = borde
	estilo.set_border_width_all(ancho)
	estilo.set_corner_radius_all(roundi(radio))
	return estilo
