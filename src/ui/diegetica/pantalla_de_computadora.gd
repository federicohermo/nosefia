## La pantalla de la computadora del almacén.
class_name PantallaDeComputadora
extends CanvasLayer

signal boton_pulsado
signal conjunta_pedida

const TEXTO_DEL_TITULO := "TERMINAL DE VENTAS  /  REGISTRO DE PRODUCTOS"
const TEXTO_DEL_TITULO_TACTIL := "REGISTRO DE PRODUCTOS"
const TEXTO_DE_MOSTRAR_EL_CELULAR := "MOSTRAR CELULAR"
const TEXTO_DE_OCULTAR_EL_CELULAR := "OCULTAR CELULAR"
## Aire alrededor del registro cuando comparte pantalla con el celular.
const MARGEN_CON_EL_CELULAR := 36.0
## En el margen derecho de la cabecera del registro.
const POSICION_DEL_BOTON := Vector2(1556.0, 54.0)
const TAMANO_DEL_BOTON := Vector2(320.0, 56.0)

@export var _marco: Control
@export var _cabecera: Control
@export var _titulo: Label
@export var _margenes: Control
@export var _caja: AppCaja

var _boton_del_celular: Button
var _conjunta: bool = false
var _alto_de_la_caja: float = 0.0


## Arranca oculta, y en el cuadro de entrada puede estar detrás de otra escena; se muestra cuando
## empieza la noche.
func _ready() -> void:
	visible = false
	_titulo.text = TEXTO_DEL_TITULO
	# Partido en renglones no pide un ancho mínimo: en vertical no ensancha el registro.
	_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MargenDeLaSalida.poner_en(_titulo)
	_armar_el_boton_del_celular()
	_alto_de_la_caja = _caja.custom_minimum_size.y
	# Sin su alto mínimo, en vertical llena lo que dejan la cabecera y los márgenes.
	_caja.size_flags_vertical = Control.SIZE_EXPAND_FILL
	get_viewport().size_changed.connect(_ajustar_al_viewport)
	get_viewport().size_changed.connect(_acomodar)
	add_to_group(PilaDeNotificaciones.GRUPO_DE_ABAJO)
	_ajustar_al_viewport()
	_acomodar()
	for boton in find_children("*", "BaseButton", true, false):
		_escuchar(boton)
	# El registro arma sus botones después de `_ready()`.
	get_tree().node_added.connect(_al_agregar_nodo)


func caja() -> AppCaja:
	return _caja


func boton_del_celular() -> Button:
	return _boton_del_celular


## Sólo la jornada que lo declara ofrece el botón.
func ofrecer_el_celular(se_ofrece: bool) -> void:
	_boton_del_celular.visible = se_ofrece
	mostrar_conjunta(false)
	_acomodar()


func conjunta() -> bool:
	return _conjunta


## En la pantalla conjunta el registro se achica para dejarle lugar al celular.
func mostrar_conjunta(activa: bool) -> void:
	_conjunta = activa
	_boton_del_celular.text = (
		TEXTO_DE_OCULTAR_EL_CELULAR if activa else TEXTO_DE_MOSTRAR_EL_CELULAR
	)
	_ajustar_al_viewport()


func mostrar() -> void:
	visible = true
	_correr_del_celular_tactil()


func ocultar() -> void:
	visible = false


func _al_cambiar_los_avisos() -> void:
	_acomodar()


## Reparte el registro según la orientación. Lo que mide el lienzo lo decide `_ajustar_al_viewport`.
## En vertical el registro va de la franja de arriba al pie, y el botón del celular, abajo de todo.
func _acomodar() -> void:
	var ventana := get_viewport().get_visible_rect().size
	var diseno := LienzoDelTelefono.diseno_de(ventana)
	var tactil := DisenoDeLaPantalla.es_tactil(diseno)
	var en_apaisado_tactil := diseno == DisenoDeLaPantalla.Diseno.APAISADO_TACTIL
	_titulo.text = TEXTO_DEL_TITULO_TACTIL if tactil else TEXTO_DEL_TITULO
	LienzoDelTelefono.letra(_titulo, LienzoDelTelefono.LETRA_DE_LECTURA, tactil)
	LienzoDelTelefono.letra(_boton_del_celular, LienzoDelTelefono.LETRA_DE_LECTURA, tactil)
	var libre := LienzoDelTelefono.libre(_marco, ventana)
	var boton := Rect2(
		libre.position.x,
		libre.end.y - LienzoDelTelefono.LADO_TOCABLE,
		libre.size.x,
		LienzoDelTelefono.LADO_TOCABLE
	)
	if en_apaisado_tactil:
		_cabecera.visible = false
		_caja.custom_minimum_size.y = 0.0
		_caja.acomodar(diseno)
		_montar_en_la_barra_lateral()
		LienzoDelTelefono.colocar(_margenes, ventana, libre)
	else:
		_restaurar_controles_del_marco()
		_cabecera.visible = true
		# Antes que los márgenes: su alto mínimo no los deja achicarse.
		_caja.custom_minimum_size.y = 0.0 if tactil else _alto_de_la_caja
		_caja.acomodar(diseno)
		if _boton_del_celular.visible and tactil:
			libre.size.y -= boton.size.y + LienzoDelTelefono.SEPARACION
		LienzoDelTelefono.colocar(_margenes, ventana, libre)
		LienzoDelTelefono.colocar(_boton_del_celular, ventana, boton)
	_correr_del_celular_tactil()


func _montar_en_la_barra_lateral() -> void:
	var ranura_titulo := _caja.ranura_de_titulo()
	if _titulo.get_parent() != ranura_titulo:
		_titulo.reparent(ranura_titulo, false)
	var ranura_celular := _caja.ranura_del_celular()
	if _boton_del_celular.get_parent() != ranura_celular:
		_boton_del_celular.reparent(ranura_celular, false)
	_boton_del_celular.theme_type_variation = &"BotonDelRegistro"
	_boton_del_celular.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boton_del_celular.custom_minimum_size = Vector2(0.0, LienzoDelTelefono.LADO_TOCABLE)
	ranura_celular.visible = _boton_del_celular.visible


func _restaurar_controles_del_marco() -> void:
	if _titulo.get_parent() != _cabecera:
		_titulo.reparent(_cabecera, false)
	if _boton_del_celular.get_parent() != _marco:
		_boton_del_celular.reparent(_marco, false)
		_boton_del_celular.theme_type_variation = &""
		_boton_del_celular.custom_minimum_size = Vector2.ZERO
		_boton_del_celular.size_flags_horizontal = Control.SIZE_FILL
		_boton_del_celular.anchor_left = 0.0
		_boton_del_celular.anchor_top = 0.0
		_boton_del_celular.anchor_right = 0.0
		_boton_del_celular.anchor_bottom = 0.0
		_boton_del_celular.offset_left = POSICION_DEL_BOTON.x
		_boton_del_celular.offset_top = POSICION_DEL_BOTON.y
		_boton_del_celular.offset_right = POSICION_DEL_BOTON.x + TAMANO_DEL_BOTON.x
		_boton_del_celular.offset_bottom = POSICION_DEL_BOTON.y + TAMANO_DEL_BOTON.y


## En apaisado con los botones táctiles, el del celular y los avisos van arriba a la derecha,
## sobre el lugar de este botón: se corre a su izquierda lo justo para no quedar debajo.
func _correr_del_celular_tactil() -> void:
	var ventana := get_viewport().get_visible_rect().size
	if LienzoDelTelefono.con_diseno_tactil(ventana):
		return
	var corrimiento := 0.0
	if DetectorDeModoDeEntrada.tactil_activo():
		var tactil := ControlesTactiles.zona_de_los_avisos(ventana)
		var escala := _marco.scale.x
		var fin := _marco.position.x + (POSICION_DEL_BOTON.x + TAMANO_DEL_BOTON.x) * escala
		var borde := tactil.position.x - LienzoDelTelefono.SEPARACION * escala
		corrimiento = maxf(0.0, fin - borde) / escala
	_boton_del_celular.offset_left = POSICION_DEL_BOTON.x - corrimiento
	_boton_del_celular.offset_right = POSICION_DEL_BOTON.x + TAMANO_DEL_BOTON.x - corrimiento


func _armar_el_boton_del_celular() -> void:
	_boton_del_celular = Button.new()
	_boton_del_celular.name = "BotonDelCelular"
	_boton_del_celular.text = TEXTO_DE_MOSTRAR_EL_CELULAR
	_boton_del_celular.position = POSICION_DEL_BOTON
	_boton_del_celular.size = TAMANO_DEL_BOTON
	_boton_del_celular.focus_mode = Control.FOCUS_NONE
	_boton_del_celular.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_boton_del_celular.visible = false
	_boton_del_celular.pressed.connect(func() -> void: conjunta_pedida.emit())
	_marco.add_child(_boton_del_celular)


func _al_agregar_nodo(nodo: Node) -> void:
	if nodo is BaseButton and is_ancestor_of(nodo):
		_escuchar(nodo)


func _escuchar(boton: BaseButton) -> void:
	var avisar := _al_pulsar.bind(boton)
	if not boton.pressed.is_connected(avisar):
		boton.pressed.connect(avisar)


func _al_pulsar(boton: BaseButton) -> void:
	if not boton.disabled:
		boton_pulsado.emit()


## En la conjunta el registro llena el área libre a la izquierda del celular, que se ubica en el
## mismo lienzo que el resto de las pantallas.
func _ajustar_al_viewport() -> void:
	var ventana := get_viewport().get_visible_rect().size
	LienzoDelTelefono.ajustar(_marco, ventana)
	# En vertical no entran lado a lado: el celular se abre encima del registro.
	var vertical := LienzoDelTelefono.con_diseno_tactil(ventana)
	if _conjunta and not vertical:
		_encajar_junto_al_celular(ventana)
	_correr_del_celular_tactil()


func _encajar_junto_al_celular(ventana: Vector2) -> void:
	var lienzo := _marco.scale.x
	var margen := MARGEN_CON_EL_CELULAR * lienzo
	var celular := _marco.position.x + PantallaDelCelular.BORDE_IZQUIERDO_EN_LA_CONJUNTA * lienzo
	var segura := LienzoDeManada.area_segura(ventana)
	var libre := Rect2(
		segura.position.x + margen,
		segura.position.y + margen,
		celular - segura.position.x - 2.0 * margen,
		segura.size.y - 2.0 * margen
	)
	LienzoDeManada.encajar(_marco, libre)
