## El celular apaisado de la pestaña TÁCTIL, con los controles táctiles del local dentro.
##
## Se arma con los lados, las esquinas, los colores y los íconos de `ControlesTactiles` y del botón
## del celular: no es una imagen. La pantalla mide una unidad por punto, porque su lado corto es el
## del diseño táctil. Nada responde.
class_name CelularDeEjemplo
extends Control

const TAMANO := Vector2(1000.0, 470.0)
const PANTALLA := Rect2(44.0, 16.0, 904.0, 430.0)
const RADIO_DEL_MARCO := 56.0
const BORDE_DEL_MARCO := 4
const RADIO_DE_LA_PANTALLA := 18.0
const FONDO_DE_LA_PANTALLA := Color("080d0a")
const JUEGO := preload("res://assets/ui/manada/fondo_inicio.png")
const OPACIDAD_DEL_JUEGO := 0.45
const CENTRO_DE_LA_CAMARA := Vector2(19.0, 231.0)
const DIAMETRO_DE_LA_CAMARA := 10.0
const COLOR_DE_LA_CAMARA := Color(0.94, 0.96, 0.82, 0.6)
const DIAMETRO_DE_LA_MIRA := 8.0
const ICONO_DEL_CELULAR := preload("res://assets/ui/manada/celular.svg")

var _pantalla: Panel


func _ready() -> void:
	custom_minimum_size = TAMANO
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# El local no escala su letra con la preferencia de textos: su dibujo tampoco.
	theme = Theme.new()
	_armar_el_marco()
	_armar_la_zona_de_deslizar()
	_armar_los_controles()


## El control del ejemplo que se llama como el del local.
func control(nombre: StringName) -> Control:
	return _pantalla.get_node(NodePath(nombre))


func _armar_el_marco() -> void:
	var marco := _caja(TAMANO, _estilo(Color.BLACK, Color.WHITE, BORDE_DEL_MARCO, RADIO_DEL_MARCO))
	add_child(marco)
	var camara := _circulo(DIAMETRO_DE_LA_CAMARA, COLOR_DE_LA_CAMARA)
	camara.position = CENTRO_DE_LA_CAMARA - camara.size / 2.0
	marco.add_child(camara)
	_pantalla = _caja(
		PANTALLA.size, _estilo(FONDO_DE_LA_PANTALLA, FONDO_DE_LA_PANTALLA, 0, RADIO_DE_LA_PANTALLA)
	)
	_pantalla.position = PANTALLA.position
	marco.add_child(_pantalla)
	var juego := TextureRect.new()
	juego.texture = JUEGO
	juego.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	juego.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	juego.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	juego.mouse_filter = Control.MOUSE_FILTER_IGNORE
	juego.size = PANTALLA.size
	juego.modulate.a = OPACIDAD_DEL_JUEGO
	_pantalla.add_child(juego)
	var mira := _circulo(DIAMETRO_DE_LA_MIRA, Color.WHITE)
	mira.position = (PANTALLA.size - mira.size) / 2.0
	_pantalla.add_child(mira)


## El divisor de las dos zonas y la indicación, donde quedan en una pantalla apaisada.
func _armar_la_zona_de_deslizar() -> void:
	var lienzo := PANTALLA.size
	var divisor := Control.new()
	divisor.name = "Divisor"
	divisor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divisor.position = Vector2(lienzo.x / 2.0 - 1.0, lienzo.y - 325.0)
	divisor.size = Vector2(2.0, 300.0)
	divisor.draw.connect(
		func() -> void:
			divisor.draw_dashed_line(
				Vector2(1, 0),
				Vector2(1, divisor.size.y),
				ControlesTactiles.COLOR_DEL_DIVISOR,
				2.0,
				5.0
			)
	)
	_pantalla.add_child(divisor)
	var deslizar := HBoxContainer.new()
	deslizar.name = "Deslizar"
	deslizar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deslizar.add_theme_constant_override(&"separation", 8)
	var texto := Label.new()
	texto.text = ControlesTactiles.TEXTO_DE_DESLIZAR
	texto.add_theme_font_override(&"font", ControlesTactiles.FUENTE)
	texto.add_theme_font_size_override(&"font_size", 22)
	deslizar.add_child(_imagen(ControlesTactiles.FLECHA_IZQUIERDA))
	deslizar.add_child(texto)
	deslizar.add_child(_imagen(ControlesTactiles.FLECHA_DERECHA))
	_pantalla.add_child(deslizar)
	deslizar.reset_size()
	deslizar.position = Vector2(lienzo.x / 2.0 + 206.0, lienzo.y / 2.0 - 81.0) - deslizar.size / 2.0


func _armar_los_controles() -> void:
	var lienzo := PANTALLA.size
	var salida := _boton(
		ControlesTactiles.SALIDA,
		ControlesTactiles.LADO_DE_LA_SALIDA,
		_estilo(ControlesTactiles.FONDO, ControlesTactiles.BORDE, 2, 0.0),
		ControlesTactiles.ICONO_PAUSA
	)
	salida.position = ControlesTactiles.ESQUINA_DE_LA_SALIDA
	_armar_el_joystick()
	_armar_el_celular()
	var redondos: Array = [
		[
			ControlesTactiles.AGARRAR,
			ControlesTactiles.LADO_DEL_BOTON,
			ControlesTactiles.ICONO_CAJA,
			ControlesTactiles.BORDE,
			ControlesTactiles.ESQUINA_DE_AGARRAR,
		],
		[
			ControlesTactiles.INTERACTUAR,
			ControlesTactiles.LADO_DE_INTERACTUAR,
			ControlesTactiles.ICONO_MANO,
			ControlesTactiles.BORDE_CALIDO,
			ControlesTactiles.ESQUINA_DE_INTERACTUAR,
		],
		[
			ControlesTactiles.EXAMINAR,
			ControlesTactiles.LADO_DEL_BOTON,
			ControlesTactiles.ICONO_OJO,
			ControlesTactiles.BORDE,
			ControlesTactiles.ESQUINA_DE_EXAMINAR,
		],
		[
			ControlesTactiles.AGACHARSE,
			ControlesTactiles.LADO_DEL_BOTON,
			ControlesTactiles.ICONO_AGACHARSE,
			ControlesTactiles.BORDE,
			ControlesTactiles.ESQUINA_DE_AGACHARSE,
		],
	]
	for dato: Array in redondos:
		var lado: float = dato[1]
		var estilo := _estilo(ControlesTactiles.FONDO, dato[3], 3, lado / 2.0)
		var boton := _boton(dato[0], lado, estilo, dato[2])
		boton.position = lienzo - (dato[4] as Vector2) - boton.size


func _armar_el_joystick() -> void:
	var radio := ControlesTactiles.LADO_DEL_JOYSTICK / 2.0
	var aro := _caja(
		Vector2.ONE * ControlesTactiles.LADO_DEL_JOYSTICK,
		_estilo(ControlesTactiles.FONDO_DEL_JOYSTICK, ControlesTactiles.BORDE_CALIDO, 3, radio)
	)
	aro.name = ControlesTactiles.JOYSTICK
	var esquina := ControlesTactiles.ESQUINA_DEL_JOYSTICK
	aro.position = Vector2(esquina.x, PANTALLA.size.y - esquina.y - aro.size.y)
	var perilla := _circulo(ControlesTactiles.LADO_DE_LA_PERILLA, ControlesTactiles.BORDE)
	perilla.name = "Perilla"
	perilla.position = (aro.size - perilla.size) / 2.0
	aro.add_child(perilla)
	_pantalla.add_child(aro)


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
	var esquina := ControlesTactiles.ESQUINA_DEL_CELULAR
	boton.position = Vector2(PANTALLA.size.x - esquina.x - lado, esquina.y)
	var icono := _imagen(ICONO_DEL_CELULAR)
	icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icono.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icono.size = Vector2.ONE * PantallaDelCelular.ALTO_DEL_ICONO_EN_EL_BOTON
	icono.position = (boton.size - icono.size) / 2.0
	boton.add_child(icono)
	_pantalla.add_child(boton)


func _boton(nombre: StringName, lado: float, estilo: StyleBoxFlat, textura: Texture2D) -> Panel:
	var boton := _caja(Vector2.ONE * lado, estilo)
	boton.name = nombre
	var icono := _imagen(textura)
	icono.name = "Icono"
	icono.size = textura.get_size()
	icono.position = (boton.size - icono.size) / 2.0
	boton.add_child(icono)
	_pantalla.add_child(boton)
	return boton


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
