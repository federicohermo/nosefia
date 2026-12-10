## Lo que comparten las suites de la pantalla de la cuenta: la pantalla en cada paso, y lo que
## avisó.
extends GdUnitTestSuite

const ESCENA := "res://src/ui/interrupciones/pantalla_de_cuenta.tscn"
const CORREO := "jugador@correo.com"
const CODIGO := "12345678"

var _codigos: Array[String] = []
var _ingresos: Array[Array] = []
var _cierres_de_sesion := 0
var _borrados := 0
var _cierres := 0
var _resueltos: Array[bool] = []


func before_test() -> void:
	_codigos = []
	_ingresos = []
	_cierres_de_sesion = 0
	_borrados = 0
	_cierres = 0
	_resueltos = []


func _pantalla(hay_sesion: bool) -> PantallaDeCuenta:
	var pantalla: PantallaDeCuenta = auto_free(load(ESCENA).instantiate())
	add_child(pantalla)
	pantalla.codigo_pedido.connect(func(email: String) -> void: _codigos.append(email))
	pantalla.ingreso_pedido.connect(
		func(email: String, codigo: String) -> void: _ingresos.append([email, codigo])
	)
	pantalla.cierre_de_sesion_pedido.connect(func() -> void: _cierres_de_sesion += 1)
	pantalla.borrado_de_cuenta_pedido.connect(func() -> void: _borrados += 1)
	pantalla.cerrada.connect(func() -> void: _cierres += 1)
	pantalla.conflicto_resuelto.connect(func(local: bool) -> void: _resueltos.append(local))
	pantalla.abrir(CORREO if hay_sesion else "", hay_sesion)
	return pantalla


## La pantalla en el paso del código, como queda después de que la nube mandó el correo.
func _esperando_el_codigo() -> PantallaDeCuenta:
	var pantalla := _pantalla(false)
	_campo(pantalla).text = CORREO
	_boton(pantalla, "Principal").pressed.emit()
	pantalla.codigo_enviado()
	return pantalla


## La pantalla con el código mandado y el ingreso en vuelo.
func _entrando() -> PantallaDeCuenta:
	var pantalla := _esperando_el_codigo()
	_campo(pantalla).text = CODIGO
	_boton(pantalla, "Principal").pressed.emit()
	return pantalla


func _confirmando() -> PantallaDeCuenta:
	var pantalla := _pantalla(true)
	_boton(pantalla, "BorrarCuenta").pressed.emit()
	return pantalla


## La pantalla con la pregunta de conflicto, abierta sola o sobre la cuenta.
func _preguntando(desde_el_menu: bool = false) -> PantallaDeCuenta:
	var pantalla := _pantalla(true)
	pantalla.preguntar_conflicto(2, 5, desde_el_menu)
	return pantalla


func _boton(pantalla: PantallaDeCuenta, nombre: String) -> Button:
	return pantalla.find_child(nombre, true, false)


func _campo(pantalla: PantallaDeCuenta) -> LineEdit:
	return pantalla.find_child("Campo", true, false)


func _mensaje(pantalla: PantallaDeCuenta) -> String:
	return (pantalla.find_child("Mensaje", true, false) as Label).text


func _esc() -> InputEventAction:
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	return esc


## Los puntos del latido a la vista: cuelgan del botón que está esperando.
func _puntos(pantalla: PantallaDeCuenta) -> Array[ColorRect]:
	var puntos: Array[ColorRect] = []
	for boton: Button in pantalla.find_children("*", "Button", true, false):
		for hijo: Node in boton.get_children():
			if hijo is ColorRect and (hijo as ColorRect).is_visible_in_tree():
				puntos.append(hijo)
	return puntos


func _esta_en_espera(pantalla: PantallaDeCuenta, nombre: String, texto: String) -> void:
	var boton := _boton(pantalla, nombre)
	assert_str(boton.text).contains(texto)
	assert_bool(boton.disabled).is_true()
	assert_bool(_campo(pantalla).editable).is_false()
	assert_int(_puntos(pantalla).size()).is_equal(3)
	for punto: ColorRect in _puntos(pantalla):
		assert_object(punto.get_parent()).is_same(boton)


func _no_espera_nada(pantalla: PantallaDeCuenta) -> void:
	assert_array(_puntos(pantalla)).is_empty()
	assert_bool(_campo(pantalla).editable).is_true()
	for boton: Button in pantalla.find_children("*", "Button", true, false):
		assert_bool(boton.disabled).is_false()
