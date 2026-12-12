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

## Hasta dónde llega el diálogo, en el lienzo. En vertical queda más arriba del borde: abajo va el
## botón Agarrar/Soltar.
const PIE_DEL_DIALOGO := 1000.0
const PIE_DEL_DIALOGO_EN_VERTICAL := 1200.0
const DIALOGO_EN_VERTICAL := Rect2(40, 964, 1000, 236)
## El panel en vertical: el cliente arriba, después el pedido y abajo el cobro.
const EN_VERTICAL := {
	^"Cabecera": Rect2(40, 280, 1000, 50),
	^"Titulo": Rect2(60, 285, 500, 48),
	^"Cliente": Rect2(40, 355, 1000, 65),
	^"Nombre": Rect2(60, 425, 960, 90),
	^"PanelPedido": Rect2(30, 525, 1020, 570),
	^"Pedido": Rect2(54, 540, 972, 64),
	^"SeparadorPedido": Rect2(54, 615, 972, 2),
	^"Lectura": Rect2(54, 635, 972, 440),
	^"PanelCobro": Rect2(30, 1115, 1020, 700),
	^"Cobro": Rect2(54, 1130, 972, 64),
	^"SeparadorCobro": Rect2(54, 1205, 972, 2),
	^"Estado": Rect2(54, 1225, 972, 230),
	^"Cobrar": Rect2(54, 1475, 972, 140),
	^"Despachar": Rect2(54, 1645, 972, 140),
	^"Salida": Rect2(40, 1840, 1000, 60),
}
## Lo que en vertical no tiene lugar.
const DECORACION_APAISADA: Array[NodePath] = [^"Linea", ^"Solapa"]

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
	LienzoDeManada.admitir_vertical(_marco)
	LienzoDeManada.admitir_vertical(_fisico)
	get_viewport().size_changed.connect(_ajustar_al_viewport)
	_ajustar_al_viewport()
	_cobrar.text = TEXTO_DE_COBRAR
	_despachar.text = TEXTO_DE_DESPACHAR
	_cobrar.pressed.connect(cobro_pedido.emit)
	_despachar.pressed.connect(despacho_pedido.emit)
	_blanco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texto.mouse_filter = Control.MOUSE_FILTER_STOP
	_texto.meta_underlined = false
	_texto.meta_clicked.connect(func(identidad: Variant) -> void: pista_pedida.emit(str(identidad)))
	_texto.meta_hover_started.connect(func(_identidad: Variant) -> void: _sobre_un_fragmento = true)
	_texto.meta_hover_ended.connect(func(_identidad: Variant) -> void: _sobre_un_fragmento = false)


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


func fragmento_bajo_el_cursor() -> bool:
	return visible and _burbuja.visible and _sobre_un_fragmento


func _mostrar_comprador(atencion: Atencion) -> void:
	if atencion.despachada():
		mostrar_sin_nadie()
		return
	_blanco.hide()
	_burbuja.visible = atencion.abre_la_ventanilla()
	if _burbuja.visible:
		_sobre_un_fragmento = false
		_texto.text = atencion.dialogo().entrada_actual()
		_acomodar_dialogo.call_deferred()
	visible = true


func _acomodar_dialogo() -> void:
	var vertical := _fisico.size == LienzoDeManada.TAMANO_VERTICAL
	_burbuja.size.y = maxf(136.0, float(_texto.get_content_height()) + 30.0)
	# El contenedor no baja de su contenido: se apoya con el alto que le quedó.
	_burbuja.position.y = (
		(PIE_DEL_DIALOGO_EN_VERTICAL if vertical else PIE_DEL_DIALOGO) - _burbuja.size.y
	)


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


## Los botones sólo tienen sentido con alguien del otro lado del vidrio.
func _botones(hay_alguien: bool) -> void:
	_cobrar.visible = hay_alguien
	_despachar.visible = hay_alguien


func _ajustar_al_viewport() -> void:
	var pantalla := get_viewport().get_visible_rect().size
	LienzoDeManada.ajustar(_marco, pantalla)
	LienzoDeManada.ajustar(_fisico, pantalla)
	for nombre: NodePath in EN_VERTICAL:
		LienzoDeManada.colocar_en_vertical(
			_marco.get_node(nombre) as Control, pantalla, EN_VERTICAL[nombre]
		)
	var vertical := LienzoDeManada.tamano_del_diseno(pantalla) == LienzoDeManada.TAMANO_VERTICAL
	for nombre in DECORACION_APAISADA:
		(_marco.get_node(nombre) as Control).visible = not vertical
	LienzoDeManada.colocar_en_vertical(_burbuja, pantalla, DIALOGO_EN_VERTICAL)
	_acomodar_dialogo.call_deferred()
