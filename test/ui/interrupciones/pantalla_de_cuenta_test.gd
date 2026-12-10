## La pantalla de la cuenta: sin sesión pide el email y después el código; con sesión muestra el
## email y los dos botones. Avisa lo que el jugador pidió y no habla con la nube.
extends GdUnitTestSuite

const ESCENA := "res://src/ui/interrupciones/pantalla_de_cuenta.tscn"
const CORREO := "jugador@correo.com"

var _codigos: Array[String] = []
var _ingresos: Array[Array] = []
var _cierres_de_sesion := 0
var _borrados := 0
var _cierres := 0


func before_test() -> void:
	_codigos = []
	_ingresos = []
	_cierres_de_sesion = 0
	_borrados = 0
	_cierres = 0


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
	pantalla.abrir(CORREO if hay_sesion else "", hay_sesion)
	return pantalla


func _boton(pantalla: PantallaDeCuenta, nombre: String) -> Button:
	return pantalla.find_child(nombre, true, false)


func _campo(pantalla: PantallaDeCuenta, nombre: String) -> LineEdit:
	return pantalla.find_child(nombre, true, false)


func test_sin_sesion_pide_el_email_y_no_muestra_los_botones_de_la_cuenta() -> void:  # AC-CLD-030
	var pantalla := _pantalla(false)
	assert_bool(_campo(pantalla, "Email").visible).is_true()
	assert_bool(_boton(pantalla, "Pedir").visible).is_true()
	assert_bool(_boton(pantalla, "CerrarSesion").visible).is_false()
	assert_bool(_boton(pantalla, "BorrarCuenta").visible).is_false()
	assert_bool(_campo(pantalla, "Codigo").visible).is_false()


func test_con_sesion_muestra_el_email_y_los_dos_botones() -> void:  # AC-CLD-030
	var pantalla := _pantalla(true)
	assert_bool(_boton(pantalla, "CerrarSesion").visible).is_true()
	assert_bool(_boton(pantalla, "BorrarCuenta").visible).is_true()
	assert_bool(_campo(pantalla, "Email").visible).is_false()
	assert_str((pantalla.find_child("Cuenta", true, false) as Label).text).is_equal(CORREO)


func test_pedir_el_codigo_avisa_con_el_email_y_despues_pide_escribirlo() -> void:  # AC-CLD-003
	var pantalla := _pantalla(false)
	_campo(pantalla, "Email").text = " " + CORREO + " "
	_boton(pantalla, "Pedir").pressed.emit()
	assert_array(_codigos).is_equal([CORREO])
	pantalla.codigo_enviado()
	assert_bool(_campo(pantalla, "Codigo").visible).is_true()
	assert_bool(_boton(pantalla, "Entrar").visible).is_true()


func test_el_campo_del_codigo_acepta_los_ocho_digitos_de_la_nube() -> void:  # AC-CLD-003
	var pantalla := _pantalla(false)
	assert_int(_campo(pantalla, "Codigo").max_length).is_greater_equal(8)


func test_entrar_avisa_con_el_email_y_el_codigo() -> void:  # AC-CLD-003
	var pantalla := _pantalla(false)
	_campo(pantalla, "Email").text = CORREO
	pantalla.codigo_enviado()
	_campo(pantalla, "Codigo").text = "12345678"
	_boton(pantalla, "Entrar").pressed.emit()
	assert_array(_ingresos).is_equal([[CORREO, "12345678"]])


func test_un_codigo_rechazado_deja_un_mensaje_y_pide_otro() -> void:  # AC-CLD-004
	var pantalla := _pantalla(false)
	_campo(pantalla, "Email").text = CORREO
	pantalla.codigo_enviado()
	_campo(pantalla, "Codigo").text = "00000000"
	pantalla.sesion_rechazada()
	assert_str((pantalla.find_child("Mensaje", true, false) as Label).text).is_not_empty()
	assert_bool(_boton(pantalla, "Pedir").visible).is_true()
	assert_str(_campo(pantalla, "Codigo").text).is_empty()


func test_el_mensaje_de_falla_es_el_de_lo_que_se_pidio() -> void:  # AC-CLD-004
	var pantalla := _pantalla(false)
	var mensaje: Label = pantalla.find_child("Mensaje", true, false)
	_campo(pantalla, "Email").text = CORREO
	_boton(pantalla, "Pedir").pressed.emit()
	pantalla.codigo_enviado()
	_boton(pantalla, "Pedir").pressed.emit()
	pantalla.sesion_rechazada()
	assert_str(mensaje.text).is_equal(PantallaDeCuenta.TEXTO_DEL_PEDIDO_RECHAZADO)
	_campo(pantalla, "Codigo").text = "00000000"
	_boton(pantalla, "Entrar").pressed.emit()
	pantalla.sesion_rechazada()
	assert_str(mensaje.text).is_equal(PantallaDeCuenta.TEXTO_DEL_CODIGO_RECHAZADO)


func test_cerrar_la_sesion_avisa_una_vez() -> void:  # AC-CLD-024
	var pantalla := _pantalla(true)
	_boton(pantalla, "CerrarSesion").pressed.emit()
	assert_int(_cierres_de_sesion).is_equal(1)


func test_borrar_la_cuenta_pide_confirmar_antes_de_avisar() -> void:  # AC-CLD-025
	var pantalla := _pantalla(true)
	_boton(pantalla, "BorrarCuenta").pressed.emit()
	assert_int(_borrados).is_equal(0)
	_boton(pantalla, "BorrarCuenta").pressed.emit()
	assert_int(_borrados).is_equal(1)


func test_volver_cierra_y_avisa() -> void:
	var pantalla := _pantalla(true)
	_boton(pantalla, "Volver").pressed.emit()
	assert_int(_cierres).is_equal(1)
	assert_bool(pantalla.visible).is_false()
