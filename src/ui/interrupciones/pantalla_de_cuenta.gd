## La pantalla de la cuenta. Sin sesión, un mismo campo y un mismo botón piden el email y después
## el código de un solo uso. Con sesión muestra el email y los botones para cerrarla y para borrar
## la cuenta, que se confirma en un paso aparte. Si el dispositivo y la nube tienen partida,
## pregunta cuál seguir. Mientras un pedido está en vuelo, su botón late y no se puede mandar otro.
## Sigue el estilo de la pantalla de logros. No decide nada ni habla con la nube: avisa lo que el
## jugador pidió.
##
## Esc cancela la confirmación del borrado, y si no, cierra la pantalla. Con la pregunta de la
## partida no hace nada: hasta que el jugador elija, ninguna de las dos se pisa.
class_name PantallaDeCuenta
extends CanvasLayer

signal codigo_pedido(email: String)
signal ingreso_pedido(email: String, codigo: String)
signal cierre_de_sesion_pedido
signal borrado_de_cuenta_pedido
signal cerrada
## `true` conserva la partida del dispositivo y la sube; `false` conserva la de la nube y la baja.
signal conflicto_resuelto(conservar_la_local: bool)

## Qué muestra la columna.
enum Paso { EMAIL, CODIGO, CUENTA, BORRADO, CONFLICTO, DESACTIVADA }

const TEXTO_DEL_TITULO := "/ CUENTA:"
const TEXTO_DE_VOLVER := "VOLVER"
const TEXTO_DEL_EMAIL := "Tu email"
const TEXTO_DEL_CODIGO := "Código que te llegó por email"
const TEXTO_DE_PEDIR_EL_CODIGO := "PEDIR EL CÓDIGO"
const TEXTO_DE_ENTRAR := "ENTRAR"
const TEXTO_DE_PEDIR_OTRO := "PEDIR OTRO CÓDIGO"
const TEXTO_DE_CERRAR_LA_SESION := "CERRAR SESIÓN"
const TEXTO_DE_BORRAR_LA_CUENTA := "BORRAR CUENTA"
const TEXTO_DE_CANCELAR := "CANCELAR"
const TEXTO_DE_CONFIRMAR_EL_BORRADO := "SÍ, BORRAR CUENTA"
const TEXTO_DE_ENVIANDO := "ENVIANDO"
const TEXTO_DE_ENTRANDO := "ENTRANDO"
const TEXTO_DE_BORRANDO := "BORRANDO"
const TEXTO_DE_LA_AYUDA := "Te mandamos un código de un solo uso. No hay contraseña."
const TEXTO_DEL_CODIGO_ENVIADO := "Te mandamos el código. Escribilo para entrar."
const TEXTO_DEL_CODIGO_RECHAZADO := "El código es incorrecto o venció. Pedí otro."
const TEXTO_DEL_PEDIDO_RECHAZADO := "No pudimos mandar el código. Probá de nuevo en un rato."
const TEXTO_DE_LA_CONFIRMACION := (
	"¿Borrar tu cuenta de la nube? Se borra tu email, tu partida y tus logros de la nube."
	+ " Lo de este dispositivo queda."
)
const TEXTO_DE_LA_FALLA := "No pudimos hablar con la nube. Probá de nuevo."
const TEXTO_DE_LA_CUENTA_BORRADA := "Borramos tu cuenta de la nube. Lo de este dispositivo quedó."
const TEXTO_DEL_CONFLICTO := (
	"Hay dos partidas guardadas. Elegí con cuál seguir" + " (tus logros se juntan solos):"
)
const TEXTO_DE_LA_LOCAL := "ESTE DISPOSITIVO — JORNADA %d"
const TEXTO_DE_LA_NUBE := "EN LA NUBE — JORNADA %d"
const TEXTO_DE_LA_NUBE_DESACTIVADA := (
	"Modo de prueba por URL: la nube está desactivada para no pisar tus datos."
	+ " Recargá la página sin datos de prueba en la URL para reactivar la nube."
)

## Supabase manda códigos de ocho dígitos; el campo no corta antes.
const LARGO_MAXIMO_DEL_CODIGO := 12
## En segundos: cuánto tarda la columna en aparecer al cambiar de paso, y la pantalla en irse.
const DURACION_DE_LA_TRANSICION := 0.2

## Dónde va la columna en apaisado, en píxeles del lienzo. Alta, el teclado del sistema no la
## tapa. En vertical la declara la escena, debajo del título, y el bloque entero va centrado.
const COSTADO_DE_LA_COLUMNA := 560.0
const TECHO_DE_LA_COLUMNA := 300.0
const TECHO_CON_TECLADO := 140.0
const ALTO_DE_LA_COLUMNA := 460.0

@export var _marco: Control
@export var _titulo: Label
@export var _columna: Control
@export var _mensaje: Label
@export var _campo: LineEdit
@export var _principal: Button
@export var _pedir_otro: Button
@export var _cuenta: Label
@export var _cerrar_sesion: Button
@export var _borrar_cuenta: Button
@export var _cancelar: Button
@export var _confirmar_el_borrado: Button
@export var _local: Button
@export var _nube: Button
@export var _volver: Button

var _paso := Paso.EMAIL
## El email al que se pidió el código: el campo pasa a pedir el código y ya no lo tiene.
var _email_guardado := ""
## Lo último que se le pidió a la nube fue un código, y no entrar con uno.
var _pidiendo_el_codigo := false
## El botón cuyo pedido está en vuelo, o `null`.
var _en_vuelo: Button
## Entrando, ya hay sesión y la nube todavía no decidió qué hacer con la partida.
var _con_sesion := false
## La pantalla se abrió sola para la pregunta: resuelta, se cierra.
var _desde_el_menu := false
var _texto_en_vuelo := ""
var _puntos: Array[ColorRect] = []
var _tiempo_del_latido := 0.0
var _transicion: Tween


func _ready() -> void:
	visible = false
	_titulo.text = TEXTO_DEL_TITULO
	_volver.text = TEXTO_DE_VOLVER
	_pedir_otro.text = TEXTO_DE_PEDIR_OTRO
	_cerrar_sesion.text = TEXTO_DE_CERRAR_LA_SESION
	_borrar_cuenta.text = TEXTO_DE_BORRAR_LA_CUENTA
	_cancelar.text = TEXTO_DE_CANCELAR
	for indice: int in range(3):
		var punto := ColorRect.new()
		punto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		punto.hide()
		_principal.add_child(punto)
		_puntos.append(punto)
	_volver.pressed.connect(cerrar)
	_principal.pressed.connect(_al_apretar_el_principal)
	_campo.text_submitted.connect(_al_apretar_el_principal.unbind(1))
	_pedir_otro.pressed.connect(_pedir_el_codigo.bind(_pedir_otro))
	_cerrar_sesion.pressed.connect(cierre_de_sesion_pedido.emit)
	_borrar_cuenta.pressed.connect(_al_borrar_la_cuenta)
	_cancelar.pressed.connect(_al_cancelar_el_borrado)
	_confirmar_el_borrado.pressed.connect(_al_confirmar_el_borrado)
	_local.pressed.connect(_al_elegir.bind(_local, true))
	_nube.pressed.connect(_al_elegir.bind(_nube, false))
	set_process(false)
	_columna.minimum_size_changed.connect(_centrar_el_bloque)
	LienzoDeManada.admitir_diseno_tactil(_marco)
	get_viewport().size_changed.connect(_ajustar_al_viewport)
	_ajustar_al_viewport()


func _process(delta: float) -> void:
	_tiempo_del_latido += delta
	_latir()


## Sin sesión pide el email, y después el código. Con sesión muestra la cuenta. Con la nube
## desactivada sólo avisa cómo reactivarla: un pedido no tendría respuesta.
func abrir(email: String, hay_sesion: bool, nube_activa: bool = true) -> void:
	_cuenta.text = email
	_campo.text = ""
	_mensaje.text = "" if hay_sesion else TEXTO_DE_LA_AYUDA
	_desde_el_menu = false
	_dejar_de_esperar()
	visible = true
	var paso := Paso.CUENTA if hay_sesion else Paso.EMAIL
	if not nube_activa:
		_mensaje.text = TEXTO_DE_LA_NUBE_DESACTIVADA
		paso = Paso.DESACTIVADA
	_ir_a(paso)
	if paso == Paso.EMAIL:
		_campo.grab_focus()
	else:
		enfocar()


## Deja el foco en «Volver»: ningún toque de más cierra la sesión ni borra la cuenta.
func enfocar() -> void:
	_volver.grab_focus(true)


func cerrar() -> void:
	if not visible:
		return
	_dejar_de_esperar()
	visible = false
	cerrada.emit()


## La nube mandó el código: ahora el jugador lo escribe.
func codigo_enviado() -> void:
	_mensaje.text = TEXTO_DEL_CODIGO_ENVIADO
	_campo.text = ""
	_dejar_de_esperar()
	if _paso != Paso.CODIGO:
		_ir_a(Paso.CODIGO)
	# La respuesta puede llegar con la pantalla cerrada, y el foco es entonces del menú.
	if visible:
		_campo.grab_focus()


## Con un pedido que no salió, o un código equivocado o vencido, el jugador sigue sin sesión.
func sesion_rechazada() -> void:
	_mensaje.text = (
		TEXTO_DEL_PEDIDO_RECHAZADO if _pidiendo_el_codigo else TEXTO_DEL_CODIGO_RECHAZADO
	)
	if _paso == Paso.CODIGO:
		_campo.text = ""
	_dejar_de_esperar()


## Entrando, sigue latiendo hasta que la nube decida: la pregunta no puede pisar la cuenta recién
## mostrada.
func sesion_iniciada(email: String) -> void:
	_cuenta.text = email
	_mensaje.text = ""
	if _paso == Paso.CODIGO and _en_vuelo == _principal:
		_con_sesion = true
		return
	_mostrar_la_cuenta()


func sesion_cerrada() -> void:
	cerrar()


func cuenta_borrada() -> void:
	_campo.text = ""
	_mensaje.text = TEXTO_DE_LA_CUENTA_BORRADA
	_dejar_de_esperar()
	_ir_a(Paso.EMAIL)
	if visible:
		_campo.grab_focus()


## Un borrado o un ingreso que falla vuelve a la cuenta: el mensaje no puede quedar donde va una
## pregunta. Con la de la partida queda en ella, para elegir de nuevo.
func sincronizacion_fallida() -> void:
	var entrando := _con_sesion
	_dejar_de_esperar()
	if not visible:
		return
	_mensaje.text = TEXTO_DE_LA_FALLA
	if entrando or _paso == Paso.BORRADO:
		_ir_a(Paso.CUENTA)
		enfocar()


## Los dos lados tienen partida y el jugador elige cuál sigue. Con `desde_el_menu` la pantalla se
## abre sólo para esto.
func preguntar_conflicto(
	jornada_local: int, jornada_de_la_nube: int, desde_el_menu: bool = false
) -> void:
	_desde_el_menu = desde_el_menu
	_mensaje.text = TEXTO_DEL_CONFLICTO
	_local.text = TEXTO_DE_LA_LOCAL % jornada_local
	_nube.text = TEXTO_DE_LA_NUBE % jornada_de_la_nube
	_dejar_de_esperar()
	visible = true
	_ir_a(Paso.CONFLICTO)
	_local.grab_focus(true)


## La nube terminó: sale de «Entrando» o de la pregunta contestada. En otro momento no cambia nada.
func sincronizado() -> void:
	var elegida := _paso == Paso.CONFLICTO and _en_vuelo != null
	if elegida and _desde_el_menu:
		_irse()
	elif elegida or _con_sesion:
		_mostrar_la_cuenta()


func se_abrio_sola() -> bool:
	return _desde_el_menu


func marco() -> Control:
	return _marco


func _unhandled_input(evento: InputEvent) -> void:
	if not visible or not evento.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if _paso == Paso.CONFLICTO:
		return
	if _paso == Paso.BORRADO and _en_vuelo == null:
		_al_cancelar_el_borrado()
	else:
		cerrar()


func _ir_a(paso: Paso) -> void:
	_paso = paso
	_pintar()
	_aparecer()


func _pintar() -> void:
	var en_el_codigo := _paso == Paso.CODIGO
	var sin_sesion := _paso == Paso.EMAIL or en_el_codigo
	var esperando := _en_vuelo != null
	_campo.visible = sin_sesion
	_campo.editable = not esperando
	_campo.placeholder_text = TEXTO_DEL_CODIGO if en_el_codigo else TEXTO_DEL_EMAIL
	_campo.max_length = LARGO_MAXIMO_DEL_CODIGO if en_el_codigo else 0
	_principal.visible = sin_sesion
	_principal.text = TEXTO_DE_ENTRAR if en_el_codigo else TEXTO_DE_PEDIR_EL_CODIGO
	_pedir_otro.visible = en_el_codigo
	_pedir_otro.text = TEXTO_DE_PEDIR_OTRO
	_cuenta.visible = _paso == Paso.CUENTA
	_cerrar_sesion.visible = _paso == Paso.CUENTA
	_borrar_cuenta.visible = _paso == Paso.CUENTA
	_cancelar.visible = _paso == Paso.BORRADO
	_confirmar_el_borrado.visible = _paso == Paso.BORRADO
	_confirmar_el_borrado.text = TEXTO_DE_CONFIRMAR_EL_BORRADO
	_local.visible = _paso == Paso.CONFLICTO
	_nube.visible = _paso == Paso.CONFLICTO
	_volver.visible = _paso != Paso.CONFLICTO
	for boton: Button in [
		_principal,
		_pedir_otro,
		_cerrar_sesion,
		_borrar_cuenta,
		_cancelar,
		_confirmar_el_borrado,
		_local,
		_nube,
	]:
		boton.disabled = esperando
	if esperando:
		_en_vuelo.text = _texto_en_vuelo
	_acomodar_la_columna.call_deferred()


func _aparecer() -> void:
	_columna.modulate.a = 0.0
	_fundir(_columna, 1.0)


## Resuelta la pregunta que la abrió, se va con un fundido. Los botones siguen apagados mientras.
func _irse() -> void:
	_fundir(_marco, 0.0)
	_transicion.tween_callback(cerrar)


func _fundir(control: Control, opacidad: float) -> void:
	if _transicion != null:
		_transicion.kill()
	_marco.modulate.a = 1.0
	_transicion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_transicion.tween_property(control, "modulate:a", opacidad, DURACION_DE_LA_TRANSICION)


## El botón dice qué está haciendo, con los puntos de la pantalla de carga, y todo lo que manda un
## pedido se apaga. Se llama antes de avisar: la respuesta puede llegar en el mismo cuadro.
func _esperar(boton: Button, texto: String) -> void:
	_en_vuelo = boton
	_texto_en_vuelo = texto
	_tiempo_del_latido = 0.0
	for punto: ColorRect in _puntos:
		punto.reparent(boton, false)
		punto.color = boton.get_theme_color("font_disabled_color")
		punto.show()
	_pintar()
	_latir()
	set_process(true)


func _dejar_de_esperar() -> void:
	_en_vuelo = null
	_con_sesion = false
	for punto: ColorRect in _puntos:
		punto.hide()
	set_process(false)
	_pintar()


## Los puntos van donde termina el texto del botón, que está centrado.
func _latir() -> void:
	var letra := _en_vuelo.get_theme_font_size("font_size")
	var fuente := _en_vuelo.get_theme_font("font")
	var ancho := fuente.get_string_size(_en_vuelo.text, HORIZONTAL_ALIGNMENT_LEFT, -1, letra).x
	var lado := letra * PantallaDeCarga.LADO_DEL_PUNTO
	var renglon := (_en_vuelo.size.y - fuente.get_height(letra)) / 2.0
	var base := renglon + fuente.get_ascent(letra) - lado
	var inicio := Vector2((_en_vuelo.size.x + ancho) / 2.0 + lado * 0.6, base - lado / 2.0)
	PantallaDeCarga.hacer_latir(_puntos, inicio, lado, _tiempo_del_latido)


func _mostrar_la_cuenta() -> void:
	_mensaje.text = ""
	_dejar_de_esperar()
	_ir_a(Paso.CUENTA)
	if visible:
		enfocar()


func _al_apretar_el_principal() -> void:
	if _paso == Paso.CODIGO:
		_al_entrar()
	else:
		_pedir_el_codigo(_principal)


func _pedir_el_codigo(boton: Button) -> void:
	if _en_vuelo != null:
		return
	if _paso == Paso.EMAIL:
		_email_guardado = _campo.text.strip_edges()
	if _email_guardado.is_empty():
		return
	_pidiendo_el_codigo = true
	_esperar(boton, TEXTO_DE_ENVIANDO)
	codigo_pedido.emit(_email_guardado)


func _al_entrar() -> void:
	var codigo := _campo.text.strip_edges()
	if _en_vuelo != null or codigo.is_empty():
		return
	_pidiendo_el_codigo = false
	_esperar(_principal, TEXTO_DE_ENTRANDO)
	ingreso_pedido.emit(_email_guardado, codigo)


## Borrar la cuenta no se deshace: se confirma en un paso aparte, con «Cancelar» elegido.
func _al_borrar_la_cuenta() -> void:
	_mensaje.text = TEXTO_DE_LA_CONFIRMACION
	_ir_a(Paso.BORRADO)
	_cancelar.grab_focus(true)


func _al_cancelar_el_borrado() -> void:
	_mensaje.text = ""
	_ir_a(Paso.CUENTA)
	enfocar()


func _al_confirmar_el_borrado() -> void:
	if _en_vuelo != null:
		return
	_esperar(_confirmar_el_borrado, TEXTO_DE_BORRANDO)
	borrado_de_cuenta_pedido.emit()


func _al_elegir(boton: Button, conservar_la_local: bool) -> void:
	if _en_vuelo != null:
		return
	_mensaje.text = TEXTO_DEL_CONFLICTO
	_esperar(boton, boton.text)
	conflicto_resuelto.emit(conservar_la_local)


func _ajustar_al_viewport() -> void:
	var disponible := get_viewport().get_visible_rect().size
	var letra := LienzoDelTelefono.LETRA_DE_LECTURA
	var tocable := Vector2(0, LienzoDelTelefono.LADO_TOCABLE)
	for control: Control in _columna.get_children():
		var alto := Vector2.ZERO if control is Label else tocable
		LienzoDeManada.agrandar_al_tacto(control, disponible, alto, letra)
	LienzoDeManada.agrandar_al_tacto(_volver, disponible, tocable, letra)
	LienzoDeManada.agrandar_al_tacto(
		_titulo, disponible, Vector2.ZERO, LienzoDelTelefono.LETRA_DE_TITULO
	)
	_acomodar_la_columna()


## Mientras se pide el email o el código, la columna sube al jugar con el dedo: el teclado del
## sistema ocupa la parte de abajo. No depende del foco: apretar el botón se lo quita al campo, y
## la columna se movería bajo el dedo.
func _acomodar_la_columna() -> void:
	var disponible := get_viewport().get_visible_rect().size
	var vertical := LienzoDelTelefono.con_diseno_tactil(disponible)
	_mensaje.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_LEFT if vertical else HORIZONTAL_ALIGNMENT_CENTER
	)
	_cuenta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if vertical else TextServer.AUTOWRAP_OFF
	MarcoDeMenu.ajustar(_marco, disponible, false)
	if LienzoDelTelefono.es_apaisada_tactil(disponible):
		MarcoDeMenu.alojar_volver_en_el_pie(_marco, _volver)
		_columna.offset_top = MarcoDeMenu.ARRIBA_CON_SOLAPA
		_columna.offset_bottom = MarcoDeMenu.ARRIBA_CON_SOLAPA
	if vertical:
		_centrar_el_bloque()
		return
	var techo := TECHO_DE_LA_COLUMNA
	if _campo.visible and DetectorDeModoDeEntrada.tactil_activo():
		techo = TECHO_CON_TECLADO
	_columna.offset_left = COSTADO_DE_LA_COLUMNA
	_columna.offset_right = -COSTADO_DE_LA_COLUMNA
	_columna.offset_top = techo
	_columna.offset_bottom = techo + ALTO_DE_LA_COLUMNA


## En vertical, la cuenta es un bloque centrado. Pidiendo el email o el código, sube lo que haga
## falta para que el campo y el botón principal queden en la mitad de arriba, sobre el teclado.
func _centrar_el_bloque() -> void:
	var sobre_el_teclado := 0.0
	if _campo.visible:
		sobre_el_teclado = _columna.offset_top + _columna.get_combined_minimum_size().y
		if _pedir_otro.visible:
			var separacion := _columna.get_theme_constant(&"separation")
			sobre_el_teclado -= _pedir_otro.get_combined_minimum_size().y + separacion
	var disponible := get_viewport().get_visible_rect().size
	MarcoDeMenu.compactar(_marco, disponible, sobre_el_teclado)
