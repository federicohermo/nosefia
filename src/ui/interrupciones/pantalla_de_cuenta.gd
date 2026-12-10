## La pantalla de la cuenta: pide el email y el código de un solo uso, o, con la sesión iniciada,
## muestra el email y los botones para cerrar la sesión y borrar la cuenta. Sigue el estilo de la
## pantalla de logros. No decide nada ni habla con la nube: avisa lo que el jugador pidió.
##
## Esc la cierra.
class_name PantallaDeCuenta
extends CanvasLayer

signal codigo_pedido(email: String)
signal ingreso_pedido(email: String, codigo: String)
signal cierre_de_sesion_pedido
signal borrado_de_cuenta_pedido
signal cerrada

const TEXTO_DEL_TITULO := "/ CUENTA:"
const TEXTO_DE_VOLVER := "VOLVER"
const TEXTO_DEL_EMAIL := "Tu email"
const TEXTO_DEL_CODIGO := "Código que te llegó por email"
const TEXTO_DE_PEDIR_EL_CODIGO := "PEDIR EL CÓDIGO"
const TEXTO_DE_ENTRAR := "ENTRAR"
const TEXTO_DE_PEDIR_OTRO := "PEDIR OTRO CÓDIGO"
const TEXTO_DE_CERRAR_LA_SESION := "CERRAR SESIÓN"
const TEXTO_DE_BORRAR_LA_CUENTA := "BORRAR CUENTA"
const TEXTO_DE_CONFIRMAR_EL_BORRADO := "¿SEGURO? BORRAR CUENTA"
const TEXTO_DE_LA_AYUDA := "Te mandamos un código de un solo uso. No hay contraseña."
const TEXTO_DEL_CODIGO_ENVIADO := "Te mandamos el código. Escribilo para entrar."
const TEXTO_DEL_CODIGO_RECHAZADO := "El código es incorrecto o venció. Pedí otro."
const TEXTO_DEL_PEDIDO_RECHAZADO := "No pudimos mandar el código. Probá de nuevo en un rato."
const TEXTO_DE_LA_FALLA := "No pudimos hablar con la nube. Probá de nuevo."
const TEXTO_DE_LA_CUENTA_BORRADA := "Borramos tu cuenta de la nube. Lo de este dispositivo quedó."

## Supabase manda códigos de ocho dígitos; el campo no corta antes.
const LARGO_MAXIMO_DEL_CODIGO := 12

@export var _marco: Control
@export var _titulo: Label
@export var _mensaje: Label
@export var _email: LineEdit
@export var _codigo: LineEdit
@export var _pedir: Button
@export var _entrar: Button
@export var _cuenta: Label
@export var _cerrar_sesion: Button
@export var _borrar_cuenta: Button
@export var _volver: Button

var _con_sesion: bool = false
var _borrado_a_confirmar: bool = false
var _codigo_pedido: bool = false
## Lo último que se le pidió a la nube fue un código, y no entrar con uno.
var _pidiendo_el_codigo: bool = false


func _ready() -> void:
	visible = false
	_titulo.text = TEXTO_DEL_TITULO
	_volver.text = TEXTO_DE_VOLVER
	_email.placeholder_text = TEXTO_DEL_EMAIL
	_codigo.placeholder_text = TEXTO_DEL_CODIGO
	_codigo.max_length = LARGO_MAXIMO_DEL_CODIGO
	_entrar.text = TEXTO_DE_ENTRAR
	_cerrar_sesion.text = TEXTO_DE_CERRAR_LA_SESION
	_volver.pressed.connect(cerrar)
	_pedir.pressed.connect(_al_pedir_el_codigo)
	_email.text_submitted.connect(_al_pedir_el_codigo.unbind(1))
	_entrar.pressed.connect(_al_entrar)
	_codigo.text_submitted.connect(_al_entrar.unbind(1))
	_cerrar_sesion.pressed.connect(cierre_de_sesion_pedido.emit)
	_borrar_cuenta.pressed.connect(_al_borrar_la_cuenta)
	get_viewport().size_changed.connect(_ajustar_al_viewport)
	_ajustar_al_viewport()


## Sin sesión pide el email, y después el código. Con sesión muestra la cuenta.
func abrir(email: String, hay_sesion: bool) -> void:
	_con_sesion = hay_sesion
	_cuenta.text = email
	_codigo_pedido = false
	_borrado_a_confirmar = false
	_mensaje.text = "" if hay_sesion else TEXTO_DE_LA_AYUDA
	_codigo.text = ""
	_pintar()
	visible = true
	if hay_sesion:
		enfocar()
	else:
		_email.grab_focus()


## Deja el foco en «Volver»: ningún toque de más cierra la sesión ni borra la cuenta.
func enfocar() -> void:
	_volver.grab_focus(true)


func cerrar() -> void:
	if not visible:
		return
	visible = false
	cerrada.emit()


## La nube mandó el código: ahora el jugador lo escribe.
func codigo_enviado() -> void:
	_codigo_pedido = true
	_mensaje.text = TEXTO_DEL_CODIGO_ENVIADO
	_pintar()
	_codigo.grab_focus()


## Con un pedido que no salió, o un código equivocado o vencido, el jugador sigue sin sesión.
func sesion_rechazada() -> void:
	_mensaje.text = (
		TEXTO_DEL_PEDIDO_RECHAZADO if _pidiendo_el_codigo else TEXTO_DEL_CODIGO_RECHAZADO
	)
	_codigo.text = ""
	_pintar()


func sesion_iniciada(email: String) -> void:
	_con_sesion = true
	_cuenta.text = email
	_mensaje.text = ""
	_pintar()
	enfocar()


func sesion_cerrada() -> void:
	cerrar()


func cuenta_borrada() -> void:
	_con_sesion = false
	_codigo_pedido = false
	_borrado_a_confirmar = false
	_mensaje.text = TEXTO_DE_LA_CUENTA_BORRADA
	_pintar()


func sincronizacion_fallida() -> void:
	if visible:
		_mensaje.text = TEXTO_DE_LA_FALLA


func marco() -> Control:
	return _marco


func _unhandled_input(evento: InputEvent) -> void:
	if visible and evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		cerrar()


func _pintar() -> void:
	_email.visible = not _con_sesion
	_pedir.visible = not _con_sesion
	_pedir.text = TEXTO_DE_PEDIR_OTRO if _codigo_pedido else TEXTO_DE_PEDIR_EL_CODIGO
	_codigo.visible = not _con_sesion and _codigo_pedido
	_entrar.visible = not _con_sesion and _codigo_pedido
	_cuenta.visible = _con_sesion
	_cerrar_sesion.visible = _con_sesion
	_borrar_cuenta.visible = _con_sesion
	_borrar_cuenta.text = (
		TEXTO_DE_CONFIRMAR_EL_BORRADO if _borrado_a_confirmar else TEXTO_DE_BORRAR_LA_CUENTA
	)


func _al_pedir_el_codigo() -> void:
	var email := _email.text.strip_edges()
	if email.is_empty():
		return
	_pidiendo_el_codigo = true
	codigo_pedido.emit(email)


func _al_entrar() -> void:
	var codigo := _codigo.text.strip_edges()
	if codigo.is_empty():
		return
	_pidiendo_el_codigo = false
	ingreso_pedido.emit(_email.text.strip_edges(), codigo)


## Borrar la cuenta no se deshace: el primer toque pide confirmar y el segundo borra.
func _al_borrar_la_cuenta() -> void:
	if not _borrado_a_confirmar:
		_borrado_a_confirmar = true
		_pintar()
		return
	_borrado_a_confirmar = false
	_pintar()
	borrado_de_cuenta_pedido.emit()


func _ajustar_al_viewport() -> void:
	LienzoDeManada.ajustar(_marco, get_viewport().get_visible_rect().size)
