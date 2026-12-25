## El panel de la ventanilla: copia lo que la atención dice y lo pone en pantalla.
##
## **Las condiciones sólo eligen la presentación que devuelve el dominio.** Qué
## va en cada renglón, cuánto marca la caja y qué no se puede vender son reglas, y una regla
## escrita acá arriba nace sin test: está medido que ni `gate_de_tests.py` ni `gate_de_capas.py`
## la ven.
## Todo lo que se lee sale ya decidido de `Atencion`.
##
## **No pausa nada, y es deliberado**: mientras el panel está arriba el turno sigue corriendo.
## Atender cuesta minutos, y ésa es la mitad de la tensión que este spec pone del lado de la
## tarea.
##
## Va en `diegetica/` y no en `interrupciones/`, que es el criterio de esa carpeta —si el reloj
## sigue corriendo—: éste corre.
class_name PanelDeLaVentanilla
extends CanvasLayer

signal cobro_pedido
signal despacho_pedido
## El jugador pulsó un fragmento del diálogo que es una pista: sale con su identidad.
signal pista_pedida(identidad: String)

## Lo único propio de esta capa son las palabras de los botones y el cartel de la ventanilla
## vacía. Viven acá y **no** además en el `.tscn`: un texto en los dos lados se cambia en uno solo
## el día que haya que cambiarlo.
const TEXTO_DE_COBRAR := "COBRAR"
const TEXTO_DE_DESPACHAR := "DESPACHAR SIN COBRAR"
const TEXTO_SIN_NADIE := "No hay nadie en la ventanilla."

## Hasta dónde llega el diálogo en apaisado, en el lienzo. En vertical llega hasta los botones de
## acción, y a lo ancho: abajo va Agarrar/Soltar.
const PIE_DEL_DIALOGO := 1000.0
const ALTO_MINIMO_DEL_DIALOGO := 136.0
## El panel en vertical, de arriba abajo: el cliente, el pedido, que se lleva el alto que sobra, el
## cobro con sus botones al pie y la salida. Las medidas van en el lienzo del teléfono.
const ALTO_DEL_RENGLON := 72.0
const ALTO_DEL_NOMBRE := 120.0
const ALTO_DEL_ESTADO := 200.0
const ALTO_DE_LA_SALIDA := 60.0
const RELLENO := 24.0
## Lo que en el diseño táctil no tiene lugar. La cabecera sí: enmarca el título, y acompaña a la
## salida que lo corre.
const DECORACION_APAISADA: Array[NodePath] = [^"Linea", ^"Solapa"]
## Lo menos que se ve del estado del cobro cuando el alto no alcanza: lo demás se desplaza.
const ALTO_MINIMO_DEL_ESTADO := 72.0

@export var _fondo: ColorRect
@export var _marco: Control
@export var _titulo: Label
@export var _cabecera: Control
@export var _cliente: Label
@export var _pedido: Label
@export var _cobro: Label
@export var _salida: Label
@export var _nombre: Label
@export var _renglones: VBoxContainer
@export var _aviso: Label
@export var _cobrar: Button
@export var _despachar: Button
@export var _fisico: Control
@export var _blanco: Control
@export var _burbuja: PanelContainer
@export var _texto: RichTextLabel

var _version_fisica: bool = false
var _vertical: bool = false
var _tactil: bool = false
var _letra_del_dialogo: int = 0
## Si el cursor está sobre un fragmento de pista: ese clic es de la pista y no avanza el diálogo.
var _sobre_un_fragmento: bool = false


## Arranca invisible: la ventanilla se abre cuando el jugador va, no cuando empieza la noche.
func _ready() -> void:
	visible = false
	_titulo.text = "/ ATENDER:"
	MargenDeLaSalida.poner_en(_titulo, _cabecera)
	_cliente.text = "/ CLIENTE:"
	_pedido.text = "/ PEDIDO:"
	_cobro.text = "/ COBRO:"
	_salida.text = LienzoDeManada.TEXTO_DE_SALIDA
	RotuloDeSalida.poner_en(_salida)
	ArrastreDeLista.en(_renglones.get_parent() as ScrollContainer)
	ArrastreDeLista.en(_aviso.get_parent() as ScrollContainer)
	get_viewport().size_changed.connect(_ajustar_al_viewport)
	add_to_group(PilaDeNotificaciones.GRUPO_DE_ABAJO)
	_ajustar_al_viewport()
	_cobrar.text = TEXTO_DE_COBRAR
	_despachar.text = TEXTO_DE_DESPACHAR
	_cobrar.pressed.connect(cobro_pedido.emit)
	_despachar.pressed.connect(despacho_pedido.emit)
	_blanco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texto.mouse_filter = Control.MOUSE_FILTER_STOP
	_letra_del_dialogo = Hud.LETRA_DEL_DIALOGO
	_texto.meta_underlined = false
	_texto.meta_clicked.connect(func(identidad: Variant) -> void: pista_pedida.emit(str(identidad)))
	_texto.meta_hover_started.connect(func(_identidad: Variant) -> void: _sobre_un_fragmento = true)
	_texto.meta_hover_ended.connect(func(_identidad: Variant) -> void: _sobre_un_fragmento = false)


func _process(_delta: float) -> void:
	if visible and _burbuja.visible and DetectorDeModoDeEntrada.tactil_en_pantalla() != _tactil:
		_ajustar_al_viewport()


func preparar(fisica: bool) -> void:
	_version_fisica = fisica
	_fondo.visible = not fisica
	_fisico.visible = fisica
	_botones(not fisica)


## Pinta la atención y se muestra.
func mostrar(atencion: Atencion) -> void:
	preparar(atencion.fisica())
	if atencion.fisica():
		_mostrar_comprador(atencion)
		return
	_nombre.text = atencion.comprador().nombre()
	_pintar(atencion.renglones())
	_aviso.text = atencion.aviso()
	_botones(true)
	visible = true
	FocoDeLaInterfaz.en_el_primero(self)


## El cartel de que no queda nadie por atender.
##
## Es un método aparte y no un `mostrar(null)` para que acá no haya que decidir nada: dos
## situaciones distintas y dos llamadas de presentación.
func mostrar_sin_nadie() -> void:
	_blanco.hide()
	_burbuja.hide()
	_nombre.text = TEXTO_SIN_NADIE
	_pintar([])
	_aviso.text = ""
	_botones(false)
	visible = true


func ocultar() -> void:
	visible = false
	_sobre_un_fragmento = false


func _al_cambiar_los_avisos() -> void:
	_ajustar_al_viewport()


func fragmento_bajo_el_cursor() -> bool:
	return false


func _mostrar_comprador(atencion: Atencion) -> void:
	if atencion.despachada():
		mostrar_sin_nadie()
		return
	_blanco.hide()
	_burbuja.visible = atencion.abre_la_ventanilla()
	if _burbuja.visible:
		_sobre_un_fragmento = false
		var actual: String = atencion.dialogo().entrada_actual()
		_texto.text = actual
		_acomodar_dialogo.call_deferred()
		for identidad: String in extraer_pistas_de_texto(actual):
			pista_pedida.emit(identidad)
	visible = true


## Devuelve todas las identidades `[url=ID]` incrustadas en un texto de diálogo.
static func extraer_pistas_de_texto(texto: String) -> PackedStringArray:
	var encontradas := PackedStringArray()
	var desde := 0
	while true:
		var abre := texto.find("[url=", desde)
		if abre < 0:
			break
		var inicio := abre + 5
		var cierre := texto.find("]", inicio)
		if cierre < 0:
			break
		var identidad := texto.substr(inicio, cierre - inicio).strip_edges()
		if not identidad.is_empty() and not encontradas.has(identidad):
			encontradas.append(identidad)
		desde = cierre + 1
	return encontradas


## La letra del diálogo no baja de la del comprador en el local, que se mide con el lado corto de
## la pantalla: en un teléfono la del lienzo apaisado no se lee.
func _acomodar_dialogo() -> void:
	var pantalla := get_viewport().get_visible_rect().size
	var vertical := LienzoDelTelefono.con_diseno_tactil(pantalla)
	var letra := Hud.letra_del_dialogo(pantalla, _fisico.scale.y, _letra_del_dialogo)
	for propiedad: StringName in [&"normal_font_size", &"bold_font_size"]:
		_texto.add_theme_font_size_override(propiedad, letra)
	var pie := PIE_DEL_DIALOGO
	if vertical:
		var libre := LienzoDelTelefono.libre(_fisico, pantalla, true)
		_burbuja.position.x = libre.position.x
		_burbuja.size.x = libre.size.x
		pie = libre.end.y
	_burbuja.size.y = 0.0
	# El texto parte sus renglones con el ancho nuevo antes de medirlo.
	_burbuja.notification(Container.NOTIFICATION_SORT_CHILDREN)
	_burbuja.size.y = maxf(ALTO_MINIMO_DEL_DIALOGO, float(_texto.get_content_height()) + 30.0)
	# El contenedor no baja de su contenido: se apoya con el alto que le quedó.
	_burbuja.position.y = pie - _burbuja.size.y


## Reemplaza los renglones de la atención anterior.
##
## Se sacan del árbol **antes** de liberarlos: `queue_free()` no los desprende hasta el final del
## cuadro, así que sin el `remove_child` el segundo comprador tendría el pedido del primero
## apilado encima.
func _pintar(lineas: Array[String]) -> void:
	for viejo in _renglones.get_children():
		_renglones.remove_child(viejo)
		viejo.queue_free()
	for linea in lineas:
		var etiqueta := Label.new()
		etiqueta.text = linea
		etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_renglones.add_child(etiqueta)
		LienzoDelTelefono.letra(etiqueta, LienzoDelTelefono.LETRA_DE_LECTURA, _vertical)


## Los botones sólo tienen sentido con alguien del otro lado del vidrio.
func _botones(hay_alguien: bool) -> void:
	_cobrar.visible = hay_alguien
	_despachar.visible = hay_alguien


func _ajustar_al_viewport() -> void:
	_tactil = DetectorDeModoDeEntrada.tactil_en_pantalla()
	var pantalla := get_viewport().get_visible_rect().size
	_vertical = LienzoDelTelefono.ajustar(_marco, pantalla)
	LienzoDelTelefono.ajustar(_fisico, pantalla)
	var libre := LienzoDelTelefono.libre(_marco, pantalla)
	var lugares := (
		_en_columnas(libre)
		if LienzoDelTelefono.es_apaisada_tactil(pantalla)
		else _en_vertical(libre)
	)
	for nombre: NodePath in lugares:
		LienzoDelTelefono.colocar(_marco.get_node(nombre) as Control, pantalla, lugares[nombre])
	for nombre in DECORACION_APAISADA:
		(_marco.get_node(nombre) as Control).visible = not _vertical
	for texto: Control in [
		_titulo, _cliente, _nombre, _pedido, _cobro, _salida, _aviso, _cobrar, _despachar
	]:
		LienzoDelTelefono.letra(texto, LienzoDelTelefono.LETRA_DE_LECTURA, _vertical)
	for renglon: Control in _renglones.get_children():
		LienzoDelTelefono.letra(renglon, LienzoDelTelefono.LETRA_DE_LECTURA, _vertical)
	# En apaisado el diálogo recupera su lugar; en vertical lo ubica `_acomodar_dialogo`.
	LienzoDelTelefono.colocar(_burbuja, pantalla, Rect2(_burbuja.position, _burbuja.size))
	_acomodar_dialogo.call_deferred()


## Dónde va cada parte del panel en vertical, dentro de `libre`.
func _en_vertical(libre: Rect2) -> Dictionary[NodePath, Rect2]:
	var x := libre.position.x
	var ancho := libre.size.x
	var adentro := ancho - 2.0 * RELLENO
	var y := libre.position.y
	var lugares: Dictionary[NodePath, Rect2] = {
		^"Cabecera": Rect2(x, y, ancho, ALTO_DEL_RENGLON),
		^"Titulo": Rect2(x + RELLENO, y, adentro, ALTO_DEL_RENGLON),
		^"Cliente": Rect2(x, y + ALTO_DEL_RENGLON + RELLENO, ancho, ALTO_DEL_RENGLON),
		^"Nombre":
		Rect2(x + RELLENO, y + 2.0 * (ALTO_DEL_RENGLON + RELLENO), adentro, ALTO_DEL_NOMBRE),
	}
	var abajo := libre.end.y
	lugares[^"Salida"] = Rect2(x, abajo - ALTO_DE_LA_SALIDA, ancho, ALTO_DE_LA_SALIDA)
	abajo -= ALTO_DE_LA_SALIDA + RELLENO
	var boton := LienzoDelTelefono.LADO_TOCABLE
	var cobro_abajo := abajo
	abajo -= RELLENO + boton
	lugares[^"Despachar"] = Rect2(x + RELLENO, abajo, adentro, boton)
	abajo -= RELLENO + boton
	lugares[^"Cobrar"] = Rect2(x + RELLENO, abajo, adentro, boton)
	abajo -= RELLENO + ALTO_DEL_ESTADO
	lugares[^"Estado"] = Rect2(x + RELLENO, abajo, adentro, ALTO_DEL_ESTADO)
	abajo -= RELLENO + 2.0
	lugares[^"SeparadorCobro"] = Rect2(x + RELLENO, abajo, adentro, 2.0)
	abajo -= RELLENO + ALTO_DEL_RENGLON
	lugares[^"Cobro"] = Rect2(x + RELLENO, abajo, adentro, ALTO_DEL_RENGLON)
	abajo -= RELLENO
	lugares[^"PanelCobro"] = Rect2(x, abajo, ancho, cobro_abajo - abajo)
	var pedido_abajo := abajo - RELLENO
	var pedido_arriba := lugares[^"Nombre"].end.y + RELLENO
	y = pedido_arriba + RELLENO
	lugares[^"Pedido"] = Rect2(x + RELLENO, y, adentro, ALTO_DEL_RENGLON)
	y += ALTO_DEL_RENGLON + RELLENO
	lugares[^"SeparadorPedido"] = Rect2(x + RELLENO, y, adentro, 2.0)
	y += 2.0 + RELLENO
	lugares[^"Lectura"] = Rect2(x + RELLENO, y, adentro, pedido_abajo - RELLENO - y)
	lugares[^"PanelPedido"] = Rect2(x, pedido_arriba, ancho, pedido_abajo - pedido_arriba)
	return lugares


## Dónde va cada parte del panel en apaisado táctil, dentro de `libre`. Sobra ancho y falta alto:
## el cliente y el pedido van a la izquierda, y el cobro con sus botones al pie, a la derecha. El
## pedido y el estado se desplazan con el dedo cuando no entran.
func _en_columnas(libre: Rect2) -> Dictionary[NodePath, Rect2]:
	var mitad := (libre.size.x - RELLENO) / 2.0
	var izquierda := libre.position.x
	var derecha := izquierda + mitad + RELLENO
	var arriba := libre.position.y
	var abajo := libre.end.y
	var lugares: Dictionary[NodePath, Rect2] = {
		^"Cabecera": Rect2(izquierda, arriba, libre.size.x, ALTO_DEL_RENGLON),
		^"Titulo":
		Rect2(izquierda + RELLENO, arriba, libre.size.x - 2.0 * RELLENO, ALTO_DEL_RENGLON),
		^"Salida": Rect2(izquierda, abajo - ALTO_DE_LA_SALIDA, libre.size.x, ALTO_DE_LA_SALIDA),
	}
	var y := arriba + ALTO_DEL_RENGLON + RELLENO
	lugares[^"Cliente"] = Rect2(izquierda, y, mitad, ALTO_DEL_RENGLON)
	y += ALTO_DEL_RENGLON + RELLENO
	lugares[^"Nombre"] = Rect2(izquierda + RELLENO, y, mitad - 2.0 * RELLENO, ALTO_DEL_NOMBRE)
	y += ALTO_DEL_NOMBRE + RELLENO
	lugares[^"PanelPedido"] = Rect2(izquierda, y, mitad, abajo - y)
	var adentro := mitad - 2.0 * RELLENO
	var dentro := y + RELLENO
	lugares[^"Pedido"] = Rect2(izquierda + RELLENO, dentro, adentro, ALTO_DEL_RENGLON)
	dentro += ALTO_DEL_RENGLON + RELLENO
	lugares[^"SeparadorPedido"] = Rect2(izquierda + RELLENO, dentro, adentro, 2.0)
	dentro += 2.0 + RELLENO
	lugares[^"Lectura"] = Rect2(izquierda + RELLENO, dentro, adentro, abajo - RELLENO - dentro)
	var cobro_arriba := arriba + ALTO_DEL_RENGLON + RELLENO
	lugares[^"PanelCobro"] = Rect2(derecha, cobro_arriba, mitad, abajo - cobro_arriba)
	var boton := LienzoDelTelefono.LADO_TOCABLE
	var base := abajo - RELLENO
	lugares[^"Despachar"] = Rect2(derecha + RELLENO, base - boton, adentro, boton)
	base -= boton + RELLENO
	lugares[^"Cobrar"] = Rect2(derecha + RELLENO, base - boton, adentro, boton)
	base -= boton + RELLENO
	dentro = cobro_arriba + RELLENO
	lugares[^"Cobro"] = Rect2(derecha + RELLENO, dentro, adentro, ALTO_DEL_RENGLON)
	dentro += ALTO_DEL_RENGLON + RELLENO
	lugares[^"SeparadorCobro"] = Rect2(derecha + RELLENO, dentro, adentro, 2.0)
	dentro += 2.0 + RELLENO
	var alto_del_estado := maxf(ALTO_MINIMO_DEL_ESTADO, base - dentro)
	lugares[^"Estado"] = Rect2(derecha + RELLENO, dentro, adentro, alto_del_estado)
	return lugares
