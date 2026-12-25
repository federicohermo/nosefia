## El dibujo conserva el scroll al ampliar: la foto se superpone al chat, no lo reconstruye.
##
## El chat entra y sale deslizándose por la derecha. La vista de destino se arma de una vez en los
## nodos reales; lo que se desliza es el chat, y lo que queda quieto debajo es la lista. Una copia
## congelada de la vista que se va ocupa el lugar que los nodos reales ya no pueden tener.
##
## Con el diseño táctil el teléfono es una app: ocupa la pantalla entera, con la barra de estado en
## la franja de los botones táctiles y el resto debajo. En vertical muestra una vista a la vez. En
## apaisado táctil muestra dos columnas: la lista a la izquierda y el chat a la derecha.
class_name PantallaDelCelular
extends CanvasLayer

signal chat_pedido(quien: Conversacion.Interlocutor)
signal volver_pedido
signal foto_pedida(indice: int)
signal tramo_pedido(identidad: String, tramo: String)
signal cierre_de_foto_pedido
## La opción que se ofrece debajo del último mensaje del chat, como la de la devolución.
signal opcion_elegida
signal celular_bajado
## Llegó a la mitad izquierda del encuadre, para la reflexión de cierre.
signal celular_desplazado
## El jugador pulsó uno de los dos botones de una queja: darle la razón o rechazarla.
signal respuesta_pedida(da_la_razon: bool)

## El jugador pulsó «Enviar» en la lista del pedido. Quien escucha lo envía, y la pantalla se
## repinta sola.
signal envio_del_pedido_pedido

enum Vista { NINGUNA, MENU, CHAT, CHAT_FIJO }

const RECORRIDO_COMPLETO := RecorridoDelCelular.DURACION
const PASO_MAXIMO := CabeceraConSolapa.PASO_MAXIMO
const TAMANO := Vector2(522.0, 928.0)
const CENTRO := Vector2(960.0, 540.0)
const CENTRO_A_LA_IZQUIERDA := Vector2(356.0, 540.0)
## Dónde queda el celular al lado del registro, en la pantalla conjunta.
const CENTRO_A_LA_DERECHA := Vector2(1624.0, 540.0)
## Cuánto sobresale la funda del teléfono por la izquierda y por la derecha.
const SOBRESALE_LA_FUNDA := 24.5
const SOBRESALE_LA_FUNDA_ARRIBA := 24.0
const RADIO_DEL_MARCO := 26
const MARGEN_DEL_MARCO := 12
const SOMBRA_DEL_MARCO := 24
const RADIO_DE_LA_FOTO := 23
## En vertical, lo que separa a la app de los costados, en puntos: el margen del lienzo vertical.
const MARGEN_LATERAL_EN_VERTICAL := LienzoDelTelefono.MARGEN / LienzoDelTelefono.UNIDADES_POR_PUNTO
const LATERAL_DEL_CHAT_EN_VERTICAL := 6
## En dos columnas la lista ocupa una parte de cada tres del ancho; el chat, el resto.
const PARTES_DEL_ANCHO := 3.0
## La fila del chat abierto, en la lista de dos columnas.
const FILA_MARCADA := BURBUJA_RECIBIDA
const RADIO_DE_LA_LISTA := 12
## Lo que separa a las dos columnas, en las unidades del teléfono.
const SEPARACION_DE_LAS_COLUMNAS := 24.0
## Lo que una foto deja libre en el historial de la columna del chat: el aire de la burbuja y la
## barra de desplazamiento.
const AIRE_DE_LA_FOTO_EN_COLUMNA := 48.0
const MARGEN_DE_LA_CABECERA_EN_COLUMNAS := 8
## Lo que separa a la X de salida y al botón del celular de lo que tienen al lado, en unidades del
## diseño de los controles táctiles.
const AIRE_DE_LOS_BOTONES := 8.0
## En vertical una unidad del teléfono son dos del lienzo vertical: su letra y su lado tocable salen
## de los de `LienzoDelTelefono`.
const LIENZO_POR_UNIDAD := 2.0
## Lo que mide por lado, como mínimo, lo que se aprieta en vertical, en las unidades del teléfono.
const LADO_PARA_UN_DEDO := LienzoDelTelefono.LADO_TOCABLE / LIENZO_POR_UNIDAD
const MINIMO_DE_DISENO := &"minimo_de_diseno"
const LETRA_DE_DISENO := &"letra_de_diseno"
## La letra más chica en vertical, en las unidades del teléfono.
const LETRA_MINIMA_EN_VERTICAL := int(LienzoDelTelefono.LETRA_DE_LECTURA / LIENZO_POR_UNIDAD)
## Una foto del chat en vertical llena el historial: su ancho en un teléfono del ancho de diseño, y
## la proporción de su imagen.
const ANCHO_DE_LA_FOTO_EN_VERTICAL := 420.0
const PROPORCION_DE_LA_FOTO := &"proporcion_de_la_foto"
const TEXTO_DE_DAR_LA_RAZON := "DARLE LA RAZÓN"
const TEXTO_DE_RECHAZAR := "RECHAZAR QUEJA"
## El borde izquierdo del teléfono con su funda, en el lienzo, junto al registro.
const BORDE_IZQUIERDO_EN_LA_CONJUNTA := CENTRO_A_LA_DERECHA.x - TAMANO.x / 2.0 - SOBRESALE_LA_FUNDA
## La captura de la transferencia: el tamaño del diseño y dónde va cada texto sobre la imagen.
const TAMANO_DE_LA_CAPTURA := Vector2i(736, 922)
const ZONA_DEL_IMPORTE := Rect2(0.0, 295.0, 736.0, 187.0)
const ZONA_DEL_DESTINO := Rect2(173.0, 511.0, 487.0, 113.0)
const ZONA_DEL_ORIGEN := Rect2(173.0, 742.0, 487.0, 113.0)
const TAMANO_DEL_IMPORTE := 96
const TAMANO_DE_LA_CUENTA := 36
const ALTO_DE_LA_CAPTURA_EN_EL_CHAT := 420.0
const FONDO_DE_NOTAS := Color("f0f4d1")
const TEXTO_DEL_MENU := "CHATS"
const TEXTO_DEL_RECORDATORIO := "Q"
const TINTA := Color("1a1a1a")
const PAPEL := Color("ffffff")
const BURBUJA := Color("0b343d")
const BURBUJA_RECIBIDA := Color("e0f3f4")
const BURBUJA_PROPIA := Color("f3f3ef")
const GRIS := Color("787878")
const GRIS_DE_LA_HORA := Color("7d8280")
const FONDO_DE_LA_FUNDA := Color("1a2426")
const BORDE_DE_LA_FUNDA := Color("3b4a4a")
const FONDO_DE_LA_PANTALLA := Color("c8c8c8")
const TAMANO_DEL_TEXTO := 28
const TAMANO_DE_LA_HORA := 20
const INTERLINEADO := 6
const ANCHO_MAXIMO_DEL_TEXTO := 336.0
## Guarda en el texto de una burbuja lo que dice, para medirlo otra vez cuando cambia la letra.
const TEXTO_DE_LA_BURBUJA := &"texto_de_la_burbuja"
const MASCARA_DEL_AVATAR := preload("res://assets/ui/manada/celular/avatar.tres")
const AVATAR_ENRIQUE := preload("res://assets/ui/manada/celular/enrique.png")
const AVATAR_ENRIQUE_MENU := preload("res://assets/ui/manada/celular/enrique_menu.png")
const SIMBOLOS_DE_CHAT := preload("res://assets/ui/manada/celular/simbolos_de_chat.ttf")
const RETRATO_ENRIQUE := "res://assets/ui/manada/enrique.png"
const BUSCAR := "Buscar contacto..."
const ROJO := Color("cc0d08")
const BURBUJA_CON_ERROR := Color("f7c9cc")
const TEXTO_DE_HACER_PEDIDO := "Hacer pedido"
const TEXTO_DE_ENVIAR := "Enviar"
const NARANJA_DEL_AVISO := Color("ffa024")
const DIAMETRO_DEL_AVISO := 40.0
const TAMANO_DEL_NUMERO_DEL_AVISO := 26
## Lo que separa al ícono del recordatorio del borde izquierdo y del borde de abajo.
const MARGEN_DEL_RECORDATORIO := 36.0
## El botón del modo táctil, en las unidades del diseño: el redondel, el alto del ícono adentro y
## el borde. El aviso crece porque el ícono es chico.
const LADO_DEL_BOTON := 72.0
const ALTO_DEL_ICONO_EN_EL_BOTON := 38.0
const BORDE_DEL_BOTON := 3.0
const FONDO_DEL_BOTON := Color(0.0, 0.0, 0.0, 0.45)
const AVISO_EN_EL_BOTON := 1.6
const FOTO := "Foto"
const MENSAJE := "Mensaje..."
const AYUDA := "ARRASTRÁ EL FONDO O USÁ LA RUEDA"
const AYUDA_TACTIL := "ARRASTRÁ EL FONDO"
const UMBRAL_DEL_ARRASTRE := 6.0
const DIAS: Array[String] = [
	"HOY",
	"AYER",
	"HACE DOS DÍAS",
	"HACE TRES DÍAS",
	"HACE CUATRO DÍAS",
	"HACE CINCO DÍAS",
	"HACE SEIS DÍAS",
]

@export var _velo: Control
@export var _lienzo: Control
@export var _telefono: PanelContainer
@export var _titulo: Label
@export var _volver: Button
@export var _scroll: ScrollContainer
@export var _mensajes: VBoxContainer
@export var _foto_ampliada: PanelContainer
@export var _imagen: TextureRect
@export var _adjunto: RichTextLabel
@export var _recordatorio: HBoxContainer
@export var _cabecera: PanelContainer
@export var _avatar_del_chat: TextureRect
@export var _subtitulo: Label
@export var _opciones: Label
@export var _busqueda: LineEdit
@export var _pie: VBoxContainer
@export var _entrada: LineEdit
@export var _ayuda: Label
@export var _capa: Control
@export var _contenido: VBoxContainer
## El pedido de la noche: lo que el jugador marca en la lista de Hernán vive en él. Cambiarlo
## empieza de nuevo el chat.
var pedido: PedidoAlProveedor:
	set(valor):
		pedido = valor
		_chat_del_pedido = false
		_pintar_el_pedido()

## En modo táctil el recordatorio es un botón en este rectángulo de la pantalla, sin la tecla.
## Vacío, vuelve abajo a la izquierda. Con él, sigue a la vista con la computadora abierta: es el
## único modo de llegar a la pantalla conjunta.
var zona_del_boton := Rect2():
	set(valor):
		if valor == zona_del_boton:
			return
		zona_del_boton = valor
		_acomodar_el_boton()

## En modo táctil el menú de pausa oculta el botón: lo pide quien arma los controles.
var oculto_en_pausa := false:
	set(valor):
		if valor == oculto_en_pausa:
			return
		oculto_en_pausa = valor
		_pintar_el_recordatorio()

var recordatorio_a_la_vista: bool:
	get:
		return _recordatorio.visible

var _redondel: Panel
var _recorrido := RecorridoDelCelular.new()
var _lateral: float = 0.0
var _destino_lateral: float = 0.0
var _ultimo: int = 0
var _ahora: Callable = Time.get_ticks_usec
var _bandeja: Bandeja
var _texto_de_la_opcion: String = ""
var _opcion: Button
var _basurero: Control
var _fuente_del_chat: FontVariation
var _jornada_de_referencia: int = 0
var _chat_de_notas: bool = false
var _historial: Array[Mensaje] = []
var _ancla: int = Celular.AL_FINAL
var _relleno: Control
var _burbujas: Array[PanelContainer] = []
var _recordatorio_pedido: bool = false
var _recordatorio_cubierto: bool = false
var _aviso: PanelContainer
var _estado_del_aviso := AvisoDeMensajesNuevos.new()
var _vibracion: Tween
var _duracion_de_la_vibracion: float = -1.0
var _base_del_recordatorio := Vector2.ZERO
var _desplazamiento_de_la_vibracion := Vector2.ZERO
var _chat_del_pedido: bool = false
var _lista_del_pedido: ListaDelPedido
var _hacer_pedido: Button
var _enviar_pedido: Button
var _barra_de_estado: BarraDeEstadoDelCelular
## Debajo de la barra de estado, en vertical, lo que ocupan los avisos: la barra queda entre los
## botones táctiles y el resto empieza al pie de la pila.
var _hueco_de_los_avisos: Control
var _arrastrando: bool = false
var _posicion_del_arrastre: float = 0.0
var _desplazamiento_del_arrastre: float = 0.0
var _umbral_de_arrastre_superado: bool = false
var _inercia := InerciaDelArrastre.new()
## El último toque fue un arrastre: no vale como pulsación de un tramo de pista.
var _se_deslizo: bool = false
var _con_velo: bool = true
var _respuestas: BoxContainer = null
var _carril_de_respuestas: ScrollContainer = null
## El alto con el que la escena declara la cabecera, para devolvérselo al salir de dos columnas.
var _alto_de_la_cabecera: float = 0.0
var _capturas: Dictionary[String, Texture2D] = {}
var _vista: Vista = Vista.NINGUNA
## Con la misma curva y duración que sube el celular. Su avance es cuánto del chat se ve:
## 0 es fuera del borde derecho y 1, en su lugar.
var _deslizamiento := RecorridoDelCelular.new()
var _lista_quieta: Control
var _chat_saliente: Control
## Las dos columnas del apaisado táctil. Las arma `_ready` y las usa sólo ese diseño: en los demás
## la lista izquierda queda oculta y el chat llena la derecha.
var _columnas: HBoxContainer
var _izquierda: PanelContainer
var _cuerpo_izquierdo: VBoxContainer
var _derecha: VBoxContainer
var _titulo_de_la_lista: Label
## La fila de arriba de la lista: el lugar de la X de salida, el título y la hora. Con el chat fijo
## no hay lista y el lugar de la X y la hora pasan a la cabecera. Al final de la cabecera queda el
## lugar del botón del celular.
var _fila_de_la_lista: HBoxContainer
var _hueco_de_la_salida: Control
var _hueco_del_celular: Control
var _scroll_de_la_lista: ScrollContainer
var _filas: VBoxContainer
var _flecha: Line2D
var _cruz: Node2D
var _con_columnas: bool = false
## El chat que se ve en la columna derecha, o -1 sin chat.
var _abierto: int = -1
## Llegó un cambio a la lista con el dedo apoyado: se pinta al soltarlo.
var _lista_pendiente: bool = false
## El historial que sigue el dedo: el del chat o el de la lista.
var _scroll_arrastrado: ScrollContainer
## Tramos de pista ya emitidos en el chat abierto para no repetir la señal en cada paso de scroll.
var _tramos_registrados: Dictionary[String, bool] = {}


func _ready() -> void:
	_alto_de_la_cabecera = _cabecera.custom_minimum_size.y
	# El respaldo pertenece a este celular; el FontFile del tema compartido no se modifica.
	_fuente_del_chat = FontVariation.new()
	_fuente_del_chat.base_font = _adjunto.get_theme_font("normal_font")
	_fuente_del_chat.fallbacks = [SIMBOLOS_DE_CHAT]
	_volver.text = ""
	_volver.tooltip_text = "Volver al menú"
	_flecha = Line2D.new()
	_flecha.name = "Flecha"
	_flecha.points = PackedVector2Array([Vector2(6, -12), Vector2(-6, 0), Vector2(6, 12)])
	_flecha.width = 3.0
	_flecha.default_color = TINTA
	_flecha.antialiased = true
	_flecha.position = _volver.size / 2.0
	_volver.add_child(_flecha)
	_cruz = Node2D.new()
	_cruz.name = "Cruz"
	_cruz.position = _volver.size / 2.0
	_cruz.hide()
	for extremos: PackedVector2Array in [
		PackedVector2Array([Vector2(-9, -9), Vector2(9, 9)]),
		PackedVector2Array([Vector2(-9, 9), Vector2(9, -9)]),
	]:
		var trazo := Line2D.new()
		trazo.points = extremos
		trazo.width = 3.0
		trazo.default_color = TINTA
		trazo.antialiased = true
		_cruz.add_child(trazo)
	_volver.add_child(_cruz)
	_volver.resized.connect(
		func() -> void:
			_flecha.position = _volver.size / 2.0
			_cruz.position = _volver.size / 2.0
	)
	_volver.pressed.connect(func() -> void: volver_pedido.emit())
	_busqueda.placeholder_text = BUSCAR
	_busqueda.text_changed.connect(_filtrar)
	_opciones.text = "..."
	_entrada.placeholder_text = MENSAJE
	_agregar_la_flecha_del_campo()
	_agregar_los_botones_del_pedido()
	_agregar_la_funda()
	_agregar_la_barra_de_estado()
	_armar_las_columnas()
	LienzoDeManada.admitir_vertical(_lienzo)
	_mensajes.child_entered_tree.connect(_acomodar_a_la_orientacion)
	_mensajes.child_entered_tree.connect(_escuchar_el_dedo)
	_filas.child_entered_tree.connect(_acomodar_a_la_orientacion)
	_filas.child_entered_tree.connect(
		func(hijo: Node) -> void: _escuchar_el_dedo(hijo, _scroll_de_la_lista)
	)
	_pie.child_entered_tree.connect(_acomodar_a_la_orientacion)
	for panel: Control in [_telefono, _foto_ampliada]:
		panel.add_theme_stylebox_override(&"panel", panel.get_theme_stylebox(&"panel").duplicate())
	_pintar_la_ayuda()
	_scroll.gui_input.connect(_al_tocar_el_historial.bind(_scroll))
	_scroll_de_la_lista.gui_input.connect(_al_tocar_el_historial.bind(_scroll_de_la_lista))
	_scroll.get_v_scroll_bar().changed.connect(_actualizar_desplazamiento)
	_scroll.get_v_scroll_bar().value_changed.connect(_al_cambiar_scroll_del_chat)
	_scroll_arrastrado = _scroll
	_telefono.visibility_changed.connect(
		func() -> void:
			if _telefono.is_visible_in_tree():
				_enfocar_el_primero.call_deferred()
				_revisar_pistas_visibles.call_deferred()
			else:
				_terminar_arrastre()
	)
	(_recordatorio.get_node("Tecla") as Label).text = TEXTO_DEL_RECORDATORIO
	_crear_el_aviso()
	_foto_ampliada.hide()
	_recordatorio.hide()
	_telefono.hide()
	_velo.hide()
	set_process(false)
	get_viewport().size_changed.connect(_ajustar)
	add_to_group(PilaDeNotificaciones.GRUPO_DE_ABAJO)
	_ajustar()


func _al_cambiar_los_avisos() -> void:
	_pintar_posicion()


func _notification(que: int) -> void:
	if que == NOTIFICATION_UNPAUSED:
		_ultimo = _ahora.call()
	elif que == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_terminar_arrastre()


func _process(_delta: float) -> void:
	var ahora: int = _ahora.call()
	var segundos := clampf((ahora - _ultimo) / 1000000.0, 0.0, PASO_MAXIMO)
	_ultimo = ahora
	var llegaba := is_equal_approx(_lateral, _destino_lateral)
	var puede_correrse := _sube_antes_de_correrse()
	_recorrido.avanzar(segundos)
	_deslizamiento.avanzar(segundos)
	if _inercia.en_curso() and not _correr_el_historial(_inercia.avanzar(segundos)):
		_inercia.detener()
	_pintar_la_lista_pendiente()
	if puede_correrse:
		_lateral = move_toward(_lateral, _destino_lateral, segundos / RECORRIDO_COMPLETO)
	_pintar_posicion()
	_pintar_deslizamiento()
	if _desliza() and _deslizamiento.llego():
		_asentar(_hay_chat())
	if not llegaba and is_equal_approx(_lateral, 1.0):
		celular_desplazado.emit()
	if _recorrido.llego() and is_equal_approx(_lateral, _destino_lateral) and not _desliza():
		var abajo := _recorrido.destino() == 0.0
		if abajo:
			_inercia.detener()
		set_process(_inercia.en_curso())
		if abajo:
			_lateral = 0.0
			_destino_lateral = 0.0
			_con_velo = true
			_telefono.hide()
			_velo.hide()
			celular_bajado.emit()


func subir() -> void:
	_mover_hacia(1.0)


func bajar() -> void:
	_inercia.detener()
	# Con el buscador sin foco se cierra también el teclado en pantalla.
	_busqueda.release_focus()
	if _en_dos_columnas() and not _busqueda.text.is_empty():
		_busqueda.text = ""
	if _desliza():
		_asentar(_hay_chat())
	_mover_hacia(0.0)


func centrado() -> bool:
	return _recorrido.destino() == 1.0 and _recorrido.llego() and _destino_lateral == 0.0


## Sube el celular a la derecha, al lado del registro, sin velo que lo tape ni lo desenfoque.
func abrir_en_la_conjunta() -> void:
	_con_velo = false
	_lateral = -1.0
	_destino_lateral = -1.0
	subir()


## Lleva el teléfono, ya arriba o subiendo, hasta la mitad izquierda sin bajarlo.
func desplazar_a_la_izquierda() -> void:
	_destino_lateral = 1.0
	_ultimo = _ahora.call()
	set_process(true)


func mostrar_menu(bandeja: Bandeja) -> void:
	if _vista == Vista.CHAT and _puede_deslizar():
		_empezar_salida()
	elif _vista != Vista.MENU:
		_asentar(false)
	_vista = Vista.MENU
	_abierto = -1
	_bandeja = bandeja
	_foto_ampliada.hide()
	_volver.hide()
	_titulo.text = TEXTO_DEL_MENU
	_titulo.add_theme_font_size_override("font_size", 38)
	_avatar_del_chat.hide()
	_subtitulo.hide()
	_opciones.show()
	_busqueda.show()
	# En dos columnas el buscador sigue a la vista al cambiar de chat: se vacía al cerrar.
	if not _en_dos_columnas():
		_busqueda.text = ""
	_pie.hide()
	_acomodar_las_columnas()
	_componer(true)
	_filtrar(_busqueda.text)
	_enfocar_el_primero.call_deferred()


## `primer_nuevo` es el lugar del mensaje con el que empieza el chat; sin él, abre en el último.
func mostrar_chat(
	conversacion: Conversacion,
	mensajes: Array[Mensaje],
	fijo: bool,
	jornada: int,
	primer_nuevo: int = Celular.AL_FINAL,
	con_respuestas: bool = false
) -> void:
	if _vista == Vista.MENU and not fijo and _puede_deslizar():
		_empezar_entrada()
	else:
		_asentar(true)
	_vista = Vista.CHAT_FIJO if fijo else Vista.CHAT
	_abierto = conversacion.interlocutor
	_jornada_de_referencia = jornada
	_foto_ampliada.hide()
	_volver.visible = not fijo
	_titulo.text = conversacion.nombre.to_upper()
	_titulo.add_theme_font_size_override("font_size", 36)
	_avatar_del_chat.texture = _imagen_del_contacto(conversacion, false)
	_avatar_del_chat.show()
	_subtitulo.text = conversacion.rol
	_subtitulo.visible = not conversacion.rol.is_empty()
	_avatar_del_chat.material = (
		null if _avatar_del_chat.texture == AVATAR_ENRIQUE else MASCARA_DEL_AVATAR
	)
	if _avatar_del_chat.texture == null:
		var lisa := GradientTexture2D.new()
		var gradiente := Gradient.new()
		gradiente.colors = PackedColorArray([BURBUJA, BURBUJA])
		lisa.gradient = gradiente
		_avatar_del_chat.texture = lisa
	_opciones.hide()
	_busqueda.visible = _en_dos_columnas()
	if not _en_dos_columnas():
		_busqueda.release_focus()
	_pie.show()
	_chat_de_notas = conversacion.interlocutor == Conversacion.Interlocutor.NOTAS
	_chat_del_pedido = conversacion.ofrece_pedido and pedido != null
	_acomodar_las_columnas()
	_componer(false, _chat_de_notas)
	_pintar_la_lista(_busqueda.text, true)
	_limpiar()
	_ancla = primer_nuevo
	_historial = mensajes.duplicate()
	for indice in mensajes.size():
		var burbuja := _burbuja_de(mensajes[indice], indice)
		_burbujas.append(burbuja)
		_mensajes.add_child(burbuja)
	_ordenar_el_historial()
	_agregar_la_opcion()
	_pintar_el_pedido()
	_ofrecer_las_respuestas(con_respuestas)
	_acomodar_la_lectura.call_deferred(false)
	_enfocar_el_primero.call_deferred()


## Deja el foco en el primer control apretable del teléfono: un chat del menú, una respuesta, la
## opción o el botón de volver. Sin foco, la cruceta no tiene por dónde empezar.
func _enfocar_el_primero() -> void:
	if not _telefono.is_visible_in_tree():
		return
	if is_instance_valid(_respuestas) and FocoDeLaInterfaz.en_el_primero(_respuestas) != null:
		return
	var raiz: Control = _derecha if _en_dos_columnas() and _hay_chat() else _telefono
	FocoDeLaInterfaz.en_el_primero(raiz)


## Ofrece una opción debajo del último mensaje. Sobrevive a que el chat se vuelva a dibujar.
func mostrar_opcion(texto: String) -> void:
	_texto_de_la_opcion = texto
	_agregar_la_opcion()
	if not _foto_ampliada.visible:
		_acomodar_la_lectura.call_deferred(true)


## La llegada no reconstruye el historial: conserva la foto ampliada y lo que se estaba leyendo.
func recibir(mensaje: Mensaje, indice: int, primer_nuevo: int = Celular.AL_FINAL) -> void:
	var barra := _scroll.get_v_scroll_bar()
	var al_final := _scroll.scroll_vertical >= int(barra.max_value - barra.page) - 1
	if primer_nuevo != Celular.AL_FINAL:
		_ancla = primer_nuevo
	var burbuja := _burbuja_de(mensaje, indice)
	var lugar := clampi(indice, 0, _historial.size())
	_historial.insert(lugar, mensaje)
	_burbujas.insert(lugar, burbuja)
	_mensajes.add_child(burbuja)
	_ordenar_el_historial()
	if opcion() != null and _opcion.get_parent() == _mensajes:
		_mensajes.move_child(_opcion, _mensajes.get_child_count() - 1)
	_pintar_el_pedido()
	var quieto := not _arrastrando and not _inercia.en_curso()
	if al_final and quieto and not _foto_ampliada.visible:
		_acomodar_la_lectura.call_deferred(true)
	else:
		_revisar_pistas_visibles.call_deferred()


func quitar_opcion() -> void:
	_texto_de_la_opcion = ""
	if is_instance_valid(_opcion):
		_opcion.queue_free()
	_opcion = null
	_pintar_la_entrada()
	_actualizar_desplazamiento.call_deferred()


## El botón de la opción, si hay una a la vista.
func opcion() -> Button:
	return _opcion if is_instance_valid(_opcion) and not _opcion.is_queued_for_deletion() else null


func _agregar_la_opcion() -> void:
	if _texto_de_la_opcion.is_empty() or opcion() != null:
		return
	_opcion = Button.new()
	_opcion.text = _texto_de_la_opcion
	_opcion.theme_type_variation = &"BotonContinuar"
	_opcion.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_opcion.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_opcion.pressed.connect(func() -> void: opcion_elegida.emit())
	_escuchar_el_dedo(_opcion)
	_ubicar_la_opcion()
	_pintar_la_entrada()
	_actualizar_desplazamiento.call_deferred()
	if not _foto_ampliada.visible:
		_opcion.grab_focus(true)


## Con el diseño táctil la opción queda fija abajo, en la zona del pulgar, sobre el campo del
## mensaje; en dos columnas, al pie de la derecha. En apaisado de escritorio es lo último del
## historial.
func _ubicar_la_opcion() -> void:
	if opcion() == null:
		return
	var destino := _pie if _con_diseno_tactil() else _mensajes
	if _opcion.get_parent() == null:
		destino.add_child(_opcion)
	elif _opcion.get_parent() != destino:
		_opcion.reparent(destino, false)
	destino.move_child(_opcion, 0 if destino == _pie else -1)
	_vestir_la_opcion()


func ampliar(foto: Mensaje, adjunto: Mensaje) -> void:
	_imagen.texture = _textura_de(foto)
	# La primera leyenda se mide con su ancho final aun cuando el panel sigue oculto.
	# Medirla con ancho cero agrandaba el teléfono y recortaba el scroll del chat.
	var marco := _telefono.get_theme_stylebox("panel").get_minimum_size()
	var interior := _foto_ampliada.get_theme_stylebox("panel").get_minimum_size()
	_adjunto.size.x = maxf(1.0, _telefono.size.x - marco.x - interior.x)
	_adjunto.text = adjunto.texto if adjunto != null else ""
	_adjunto.visible = adjunto != null
	_foto_ampliada.show()
	_actualizar_desplazamiento()


func cerrar_foto() -> void:
	_foto_ampliada.hide()
	_actualizar_desplazamiento()


## La hora y el wifi de la barra de estado de arriba del teléfono.
func barra_de_estado() -> BarraDeEstadoDelCelular:
	return _barra_de_estado


func mostrar_recordatorio(se_ve: bool) -> void:
	_recordatorio_pedido = se_ve
	_pintar_el_recordatorio()


func cubrir_recordatorio(cubierto: bool) -> void:
	_recordatorio_cubierto = cubierto
	_pintar_el_recordatorio()


func _pintar_el_recordatorio() -> void:
	var tapado := _recordatorio_cubierto and not zona_del_boton.has_area()
	_recordatorio.visible = _recordatorio_pedido and not tapado and not oculto_en_pausa


func _acomodar_el_boton() -> void:
	var como_boton := zona_del_boton.has_area()
	(_recordatorio.get_node("Tecla") as Label).visible = not como_boton
	if como_boton and _redondel == null:
		_crear_el_redondel()
	if _redondel != null:
		_redondel.visible = como_boton
	_aviso.scale = Vector2.ONE * (AVISO_EN_EL_BOTON if como_boton else 1.0)
	_pintar_el_recordatorio()
	_ubicar_el_recordatorio()
	# En vertical el teléfono empieza debajo del botón.
	_pintar_posicion()


func _crear_el_redondel() -> void:
	var icono: Control = _recordatorio.get_node("Icono")
	# Las medidas del redondel, en las unidades del ícono.
	var unidad := icono.custom_minimum_size.y / ALTO_DEL_ICONO_EN_EL_BOTON
	var lado := LADO_DEL_BOTON * unidad
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = FONDO_DEL_BOTON
	estilo.border_color = PAPEL
	estilo.set_border_width_all(roundi(BORDE_DEL_BOTON * unidad))
	estilo.set_corner_radius_all(roundi(lado / 2.0))
	_redondel = Panel.new()
	_redondel.name = "Redondel"
	_redondel.show_behind_parent = true
	_redondel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_redondel.add_theme_stylebox_override(&"panel", estilo)
	_redondel.size = Vector2.ONE * lado
	_redondel.position = icono.custom_minimum_size / 2.0 - _redondel.size / 2.0
	icono.add_child(_redondel)


func _ubicar_el_recordatorio() -> void:
	var icono: Control = _recordatorio.get_node("Icono")
	var tamano := icono.custom_minimum_size
	if zona_del_boton.has_area():
		var escala := zona_del_boton.size.y * ALTO_DEL_ICONO_EN_EL_BOTON / LADO_DEL_BOTON / tamano.y
		_recordatorio.scale = Vector2.ONE * escala
		_base_del_recordatorio = zona_del_boton.get_center() - tamano * escala / 2.0
	else:
		var encuadre := get_viewport().get_visible_rect().size
		# El recordatorio pertenece al borde de la ventana, no al lienzo centrado del teléfono.
		_recordatorio.scale = _lienzo.scale
		_base_del_recordatorio = (
			(
				Vector2(MARGEN_DEL_RECORDATORIO, -(MARGEN_DEL_RECORDATORIO + tamano.y))
				* _lienzo.scale
			)
			+ Vector2(0, encuadre.y)
		)
	_posar_el_recordatorio()


## El total de mensajes sin leer, tal como lo cuenta la bandeja. Sube: el ícono vibra.
func mostrar_no_leidos(cuantos: int) -> void:
	var vibra := _estado_del_aviso.cambiar(cuantos)
	_pintar_el_aviso()
	# Un mensaje nuevo, de cualquier contacto, cambia una fila de la lista de dos columnas.
	_actualizar_la_lista()
	if vibra and _recordatorio.is_visible_in_tree():
		_vibrar()


## Mientras la persiana está baja, el total se junta y no se pinta.
func retener_los_no_leidos() -> void:
	_estado_del_aviso.retener()


func soltar_los_no_leidos() -> void:
	var vibra := _estado_del_aviso.soltar()
	_pintar_el_aviso()
	if vibra and _recordatorio.is_visible_in_tree():
		_vibrar()


func vibrando() -> bool:
	return _vibracion != null and _vibracion.is_valid()


func _pintar_la_vibracion(transcurrido: float) -> void:
	_desplazamiento_de_la_vibracion = AvisoDeMensajesNuevos.desplazamiento(
		transcurrido, _duracion_del_sonido()
	)
	_posar_el_recordatorio()


func _terminar_la_vibracion() -> void:
	if _vibracion != null:
		_vibracion.kill()
	_desplazamiento_de_la_vibracion = Vector2.ZERO
	_posar_el_recordatorio()


func _vibrar() -> void:
	var duracion := _duracion_del_sonido()
	if duracion <= 0.0:
		return
	if _vibracion != null:
		_vibracion.kill()
	_vibracion = create_tween()
	_vibracion.tween_method(_pintar_la_vibracion, 0.0, duracion, duracion)
	_vibracion.tween_callback(_terminar_la_vibracion)


func _duracion_del_sonido() -> float:
	if _duracion_de_la_vibracion < 0.0:
		_duracion_de_la_vibracion = AvisoDeMensajesNuevos.duracion_de_la_vibracion(
			TablaDeSonidos.desde_disco()
		)
	return _duracion_de_la_vibracion


func _posar_el_recordatorio() -> void:
	_recordatorio.position = (
		_base_del_recordatorio + _desplazamiento_de_la_vibracion * _recordatorio.scale
	)


func _pintar_el_aviso() -> void:
	_aviso.visible = _estado_del_aviso.se_ve()
	(_aviso.get_node("Numero") as Label).text = str(_estado_del_aviso.numero())


## El círculo cuelga del ícono y no del contenedor: un hijo de `HBoxContainer` se reacomoda.
func _crear_el_aviso() -> void:
	var icono: Control = _recordatorio.get_node("Icono")
	_aviso = PanelContainer.new()
	_aviso.name = "Aviso"
	_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aviso.custom_minimum_size = Vector2(DIAMETRO_DEL_AVISO, DIAMETRO_DEL_AVISO)
	_aviso.size = _aviso.custom_minimum_size
	_aviso.position = Vector2(icono.custom_minimum_size.x, 0.0) - _aviso.size / 2.0
	_aviso.add_theme_stylebox_override(
		"panel", _estilo(NARANJA_DEL_AVISO, int(DIAMETRO_DEL_AVISO / 2.0))
	)
	var numero := _etiqueta("0", TINTA, TAMANO_DEL_NUMERO_DEL_AVISO)
	numero.name = "Numero"
	numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	numero.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_aviso.add_child(numero)
	icono.add_child(_aviso)
	_aviso.hide()


func _input(evento: InputEvent) -> void:
	_pintar_la_ayuda()
	var clic := evento as InputEventMouseButton
	if clic != null and clic.pressed:
		_inercia.detener()
		_se_deslizo = false
	if _arrastrando:
		_arrastrar(evento)
		return
	if not _telefono.visible:
		return
	if clic == null or not clic.pressed or clic.button_index != MOUSE_BUTTON_LEFT:
		return
	if _foto_ampliada.visible:
		get_viewport().set_input_as_handled()
		cierre_de_foto_pedido.emit()


func _al_tocar_el_historial(evento: InputEvent, historial: ScrollContainer) -> void:
	# Aceptar también impide que el motor desplace el historial por su cuenta.
	if _es_un_clic(evento) and _empezar_arrastre(historial):
		historial.accept_event()


## Lo que se queda con el toque no se lo pasa al historial: con el dedo se arrastra igual desde
## una fila, una foto, una casilla o un tramo, así que se escucha en cada uno.
func _escuchar_el_dedo(raiz: Node, historial: ScrollContainer = null) -> void:
	var controles := raiz.find_children("*", "Control", true, false)
	controles.append(raiz)
	var destino := _al_tocar_lo_apretable.bind(historial if historial != null else _scroll)
	for control: Control in controles:
		var apretable := control.mouse_filter == Control.MOUSE_FILTER_STOP
		if apretable and not control.gui_input.is_connected(destino):
			control.gui_input.connect(destino)


## No acepta el toque: quien lo tiene debajo lo recibe entero y recién deja de apretarse si el
## dedo se mueve.
func _al_tocar_lo_apretable(evento: InputEvent, historial: ScrollContainer) -> void:
	if DetectorDeModoDeEntrada.tactil_activo() and _es_un_clic(evento):
		_empezar_arrastre(historial)


static func _es_un_clic(evento: InputEvent) -> bool:
	var clic := evento as InputEventMouseButton
	return clic != null and clic.pressed and clic.button_index == MOUSE_BUTTON_LEFT


## Con el dedo empieza aunque no haya qué desplazar: un arrastre tampoco aprieta nada ahí.
func _empezar_arrastre(historial: ScrollContainer) -> bool:
	if not _telefono.is_visible_in_tree() or _foto_ampliada.visible:
		return false
	if not _hay_historial_desplazable() and not DetectorDeModoDeEntrada.tactil_activo():
		return false
	_arrastrando = true
	_scroll_arrastrado = historial
	_umbral_de_arrastre_superado = false
	_posicion_del_arrastre = historial.scroll_vertical
	_desplazamiento_del_arrastre = 0.0
	_pintar_cursor(Control.CURSOR_DRAG)
	return true


func _arrastrar(evento: InputEvent) -> void:
	var tactil := DetectorDeModoDeEntrada.tactil_activo()
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		if not evento.pressed:
			if _umbral_de_arrastre_superado:
				# Con el dedo el soltado sigue su camino: quien tomó el toque tiene que enterarse
				# de que terminó, o el toque siguiente va otra vez a él.
				if tactil:
					_empezar_la_inercia()
				else:
					get_viewport().set_input_as_handled()
			_terminar_arrastre()
	elif evento is InputEventMouseMotion:
		var escala := _scroll_arrastrado.get_global_transform_with_canvas().get_scale().y
		var desplazamiento: float = evento.relative.y / escala
		if not _umbral_de_arrastre_superado:
			_desplazamiento_del_arrastre += desplazamiento
			if absf(_desplazamiento_del_arrastre) < UMBRAL_DEL_ARRASTRE:
				return
			desplazamiento = _desplazamiento_del_arrastre
			_umbral_de_arrastre_superado = true
			if tactil:
				_se_deslizo = true
				# El aviso con el que el motor deja de dar por apretado lo que hay bajo el dedo.
				_telefono.propagate_notification(Control.NOTIFICATION_SCROLL_BEGIN)
		_correr_el_historial(-desplazamiento)
		_inercia.anotar(-desplazamiento, _segundos())
		get_viewport().set_input_as_handled()


## Contesta `false` si no entraba entero: llegó a un extremo.
func _correr_el_historial(cuanto: float) -> bool:
	var barra := _scroll_arrastrado.get_v_scroll_bar()
	var destino := _posicion_del_arrastre + cuanto
	_posicion_del_arrastre = clampf(
		destino, barra.min_value, maxf(barra.min_value, barra.max_value - barra.page)
	)
	_scroll_arrastrado.scroll_vertical = roundi(_posicion_del_arrastre)
	return is_equal_approx(destino, _posicion_del_arrastre)


func _empezar_la_inercia() -> void:
	_inercia.soltar(_segundos())
	if _inercia.en_curso():
		_ultimo = _ahora.call()
		set_process(true)


func _segundos() -> float:
	var microsegundos: int = _ahora.call()
	return microsegundos / 1000000.0


func _terminar_arrastre() -> void:
	if not _arrastrando:
		return
	_arrastrando = false
	_umbral_de_arrastre_superado = false
	_desplazamiento_del_arrastre = 0.0
	_actualizar_desplazamiento()
	_pintar_la_lista_pendiente()


## Con el dedo se desplaza también la lista de conversaciones, que no tiene pie.
func _hay_historial_desplazable() -> bool:
	var barra := _scroll.get_v_scroll_bar()
	var con_arrastre := _pie.visible or DetectorDeModoDeEntrada.tactil_activo()
	return con_arrastre and barra.max_value - barra.page > barra.min_value


func _pintar_la_ayuda() -> void:
	_ayuda.text = AYUDA_TACTIL if DetectorDeModoDeEntrada.tactil_activo() else AYUDA


func _actualizar_desplazamiento() -> void:
	var desplazable := _hay_historial_desplazable() and not _foto_ampliada.visible
	var sigue := desplazable
	if DetectorDeModoDeEntrada.tactil_activo():
		sigue = not _foto_ampliada.visible
	if _arrastrando and (not sigue or not _telefono.is_visible_in_tree()):
		_terminar_arrastre()
		return
	_pintar_la_ayuda()
	_ayuda.modulate.a = 1.0 if desplazable else 0.0
	var forma: Control.CursorShape = (
		Control.CURSOR_POINTING_HAND if desplazable else Control.CURSOR_ARROW
	)
	if _arrastrando:
		forma = Control.CURSOR_DRAG
	_pintar_cursor(forma)


## Con el dedo no hay cursor. Además, cambiar su forma bajo el puntero mete un movimiento en medio
## del evento en curso, y el soltado ya no le llega a quien está debajo.
func _pintar_cursor(forma: Control.CursorShape) -> void:
	if DetectorDeModoDeEntrada.tactil_activo():
		return
	_scroll.mouse_default_cursor_shape = forma
	for hijo: Node in _mensajes.find_children("*", "Control", true, false):
		var control := hijo as Control
		if control.mouse_filter == Control.MOUSE_FILTER_PASS:
			control.mouse_default_cursor_shape = forma


func _sube_antes_de_correrse() -> bool:
	return _recorrido.destino() == 0.0 or _recorrido.llego()


func _mover_hacia(destino: float) -> void:
	_recorrido.ir_a(destino)
	_ultimo = _ahora.call()
	if destino == 1.0:
		_telefono.show()
		_velo.visible = _con_velo
	set_process(true)
	_pintar_posicion()


## Con el celular arriba y quieto, cambiar de vista se desliza. Si sube o baja, es inmediato. En
## dos columnas el chat aparece en su columna y no se desliza.
func _puede_deslizar() -> bool:
	return (
		_recorrido.destino() == 1.0
		and _recorrido.llego()
		and _telefono.is_visible_in_tree()
		and not _en_dos_columnas()
	)


func _desliza() -> bool:
	return _lista_quieta != null or _chat_saliente != null


func _hay_chat() -> bool:
	return _vista == Vista.CHAT or _vista == Vista.CHAT_FIJO


## El chat entra sobre la lista, que queda quieta debajo en una copia.
func _empezar_entrada() -> void:
	_asentar(false)
	_lista_quieta = _copiar_contenido()
	_capa.add_child(_lista_quieta)
	_capa.move_child(_lista_quieta, 0)
	_deslizamiento.ir_a(1.0)
	_comenzar_a_deslizar()


## El chat sale sobre la lista, que ya es la vista real. Parte de donde estaba el chat.
func _empezar_salida() -> void:
	_quitar_las_copias()
	_chat_saliente = _copiar_contenido()
	_contenido.offset_left = 0.0
	_contenido.offset_right = 0.0
	_capa.add_child(_chat_saliente)
	_deslizamiento.ir_a(0.0)
	_comenzar_a_deslizar()


func _comenzar_a_deslizar() -> void:
	_pintar_deslizamiento()
	_ultimo = _ahora.call()
	set_process(true)


## Termina cualquier deslizamiento en su estado final: el chat en su lugar, o la lista sola.
func _asentar(hay_chat: bool) -> void:
	_quitar_las_copias()
	_contenido.offset_left = 0.0
	_contenido.offset_right = 0.0
	_deslizamiento.ir_a(1.0 if hay_chat else 0.0)
	_deslizamiento.avanzar(RecorridoDelCelular.DURACION)


func _quitar_las_copias() -> void:
	if _lista_quieta != null:
		_lista_quieta.free()
		_lista_quieta = null
	if _chat_saliente != null:
		_chat_saliente.free()
		_chat_saliente = null


func _pintar_deslizamiento() -> void:
	if not _desliza():
		return
	var avance := clampf(_deslizamiento.posicion(), 0.0, 1.0)
	var corrimiento := (1.0 - avance) * _telefono.size.x
	var deslizante: Control = _chat_saliente if _chat_saliente != null else _contenido
	deslizante.offset_left = corrimiento
	deslizante.offset_right = corrimiento


## Una foto fija de lo que se ve ahora. No recibe clics ni foco: la vista real queda debajo.
func _copiar_contenido() -> Control:
	var copia := _contenido.duplicate(0) as Control
	copia.name = "Copia"
	copia.offset_left = 0.0
	copia.offset_right = 0.0
	copia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for hijo: Node in copia.find_children("*", "Control", true, false):
		var control := hijo as Control
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
		control.focus_mode = Control.FOCUS_NONE
	# El scroll no se aplica hasta que el contenedor mide; se pide para ese mismo cuadro.
	var historial := copia.find_child("Scroll", true, false) as ScrollContainer
	historial.set_deferred("scroll_vertical", _scroll.scroll_vertical)
	return copia


func _ajustar() -> void:
	var encuadre := get_viewport().get_visible_rect().size
	LienzoDeManada.ajustar(_lienzo, encuadre)
	_acomodar_las_columnas()
	_acomodar_a_la_orientacion(_telefono)
	_ubicar_la_opcion()
	_ubicar_el_recordatorio()
	_pintar_posicion()


## El ancho del teléfono con el diseño táctil, en sus unidades: el de la pantalla a la escala del
## lienzo.
func _ancho_del_telefono() -> float:
	var encuadre := get_viewport().get_visible_rect().size
	return encuadre.x / (LIENZO_POR_UNIDAD * LienzoDelTelefono.escala_en(encuadre))


## Lo que mide el historial del chat, en las unidades del teléfono. En dos columnas es el de la
## columna derecha: lo que deja la lista, que en una pantalla chica es más que su parte.
func _ancho_del_historial_en_dos_columnas() -> float:
	var aire := _aire_de_los_costados()
	var ancho := _ancho_del_telefono() - aire.x - aire.y
	if _vista != Vista.CHAT_FIJO:
		ancho -= SEPARACION_DE_LAS_COLUMNAS
		ancho -= maxf(ancho / PARTES_DEL_ANCHO, _izquierda.get_combined_minimum_size().x)
	return ancho - 2.0 * LATERAL_DEL_CHAT_EN_VERTICAL


## Lo que separa al teléfono de cada costado de la pantalla: el aire de siempre más lo que tapa el
## hardware.
func _aire_de_los_costados() -> Vector2:
	var encuadre := get_viewport().get_visible_rect().size
	var escala := LIENZO_POR_UNIDAD * LienzoDelTelefono.escala_en(encuadre)
	var segura := LienzoDeManada.area_segura(encuadre)
	var lateral := LienzoDelTelefono.MARGEN / LIENZO_POR_UNIDAD
	return Vector2(
		segura.position.x / escala + lateral, (encuadre.x - segura.end.x) / escala + lateral
	)


## Si la pantalla usa el diseño táctil: el vertical, o el apaisado con el modo táctil.
func _con_diseno_tactil() -> bool:
	return LienzoDelTelefono.con_diseno_tactil(get_viewport().get_visible_rect().size)


## Si la pantalla es apaisada y está en modo táctil: la lista y el chat van lado a lado.
func _en_dos_columnas() -> bool:
	return LienzoDelTelefono.es_apaisada_tactil(get_viewport().get_visible_rect().size)


## Con el diseño táctil lo apretable de `raiz` crece hasta donde un dedo acierta, la letra hasta
## donde se lee y las fotos del chat hasta el ancho del historial. En apaisado de escritorio todo
## vuelve al diseño.
func _acomodar_a_la_orientacion(raiz: Node) -> void:
	var tactil := _con_diseno_tactil()
	var controles := raiz.find_children("*", "Control", true, false)
	if raiz is Control:
		controles.append(raiz)
	for control: Control in controles:
		var apretable: bool = control is BaseButton or control is LineEdit and control.editable
		if apretable:
			if not control.has_meta(MINIMO_DE_DISENO):
				control.set_meta(MINIMO_DE_DISENO, control.custom_minimum_size)
			var minimo: Vector2 = control.get_meta(MINIMO_DE_DISENO)
			var al_tacto := minimo.max(Vector2.ONE * LADO_PARA_UN_DEDO)
			if control.has_meta(PROPORCION_DE_LA_FOTO):
				var proporcion: float = control.get_meta(PROPORCION_DE_LA_FOTO)
				var ancho := _ancho_de_la_foto()
				al_tacto = Vector2(ancho, ancho)
				al_tacto.y *= proporcion
			control.custom_minimum_size = al_tacto if tactil else minimo
		if control is Label or control is Button or control is LineEdit:
			_letra_legible(control, [&"font_size"], tactil)
		elif control is RichTextLabel:
			_letra_legible(control, [&"normal_font_size", &"bold_font_size"], tactil)
			if control.has_meta(TEXTO_DE_LA_BURBUJA):
				var dicho: String = control.get_meta(TEXTO_DE_LA_BURBUJA)
				var tamano := control.get_theme_font_size(&"normal_font_size")
				control.custom_minimum_size.x = _ancho_del_texto(dicho, tamano)


## El ancho de una foto del chat con el diseño táctil. En vertical, el de un teléfono del ancho de
## diseño a la escala de la pantalla; en dos columnas, el historial de la columna derecha, menos el
## aire de la burbuja.
func _ancho_de_la_foto() -> float:
	if _en_dos_columnas():
		return maxf(0.0, _ancho_del_historial_en_dos_columnas() - AIRE_DE_LA_FOTO_EN_COLUMNA)
	return ANCHO_DE_LA_FOTO_EN_VERTICAL * _ancho_del_telefono() / TAMANO.x


func _letra_legible(control: Control, letras: Array[StringName], vertical: bool) -> void:
	if not control.has_meta(LETRA_DE_DISENO):
		control.set_meta(LETRA_DE_DISENO, control.get_theme_font_size(letras[0]))
	var de_diseno: int = control.get_meta(LETRA_DE_DISENO)
	if de_diseno >= LETRA_MINIMA_EN_VERTICAL:
		for letra: StringName in letras:
			control.add_theme_font_size_override(letra, de_diseno)
		return
	for letra: StringName in letras:
		control.add_theme_font_size_override(
			letra, LETRA_MINIMA_EN_VERTICAL if vertical else de_diseno
		)


## La app ocupa la pantalla entera y entra y sale por abajo, a la escala del lienzo táctil: su
## ancho llena el ancho de la pantalla, y su alto, todo el alto; lo que muestra queda dentro del
## área segura. La barra de estado baja hasta el borde de los botones táctiles, y lo demás empieza
## debajo de los avisos.
func _posar_con_diseno_tactil() -> void:
	var encuadre := get_viewport().get_visible_rect().size
	var escala := LIENZO_POR_UNIDAD * LienzoDelTelefono.escala_en(encuadre)
	_telefono.size = encuadre / escala
	_telefono.scale = Vector2.ONE * escala / _lienzo.scale
	var y := lerpf(encuadre.y, 0.0, _recorrido.posicion())
	_telefono.position = (Vector2(0.0, y) - _lienzo.position) / _lienzo.scale
	var segura := LienzoDeManada.area_segura(encuadre)
	var marco := _telefono.get_theme_stylebox(&"panel") as StyleBoxFlat
	var aire := _aire_de_los_costados()
	marco.content_margin_left = aire.x
	marco.content_margin_right = aire.y
	marco.content_margin_top = segura.position.y / escala
	# Abajo va el mismo aire que a los costados, además del área segura.
	marco.content_margin_bottom = (
		(encuadre.y - segura.end.y) / escala + LienzoDelTelefono.MARGEN / LIENZO_POR_UNIDAD
	)
	var botones := 0.0
	var franja := 0.0
	if zona_del_boton.has_area():
		botones = ControlesTactiles.franja_de_arriba(encuadre).end.y / escala
		franja = ControlesTactiles.franja_con_los_avisos(encuadre).end.y / escala
	var dos := _en_dos_columnas()
	if dos:
		# En dos columnas no hay franja: la X y el botón del celular tienen su lugar en el
		# renglón de arriba, y la foto ampliada los deja libres.
		botones = 0.0
		franja = _fondo_de_los_botones(encuadre) / escala
		_medir_los_huecos_de_los_botones(encuadre, escala)
	var arriba := marco.content_margin_top
	_barra_de_estado.custom_minimum_size.y = maxf(
		BarraDeEstadoDelCelular.TAMANO_DEL_ICONO.y, botones - arriba
	)
	var hueco := franja - arriba - _barra_de_estado.custom_minimum_size.y
	_hueco_de_los_avisos.custom_minimum_size.y = maxf(0.0, hueco)
	_hueco_de_los_avisos.visible = hueco > 0.0 and not dos
	var foto := _foto_ampliada.get_theme_stylebox(&"panel") as StyleBoxFlat
	foto.content_margin_top = foto.content_margin_bottom + franja
	foto.expand_margin_left = marco.content_margin_left
	foto.expand_margin_right = marco.content_margin_right
	foto.expand_margin_bottom = marco.content_margin_bottom
	_columnas.add_theme_constant_override(
		&"separation", roundi(SEPARACION_DE_LAS_COLUMNAS) if _izquierda.visible else 0
	)


## Hasta dónde llega, desde arriba de la pantalla, el más bajo de los botones táctiles que quedan
## con el celular abierto: la X de salida y el botón del celular.
func _fondo_de_los_botones(encuadre: Vector2) -> float:
	if not zona_del_boton.has_area():
		return 0.0
	var salida := ControlesTactiles.zona_de_la_salida(encuadre)
	return maxf(salida.end.y, zona_del_boton.end.y) + _aire_de_los_botones(encuadre)


func _aire_de_los_botones(encuadre: Vector2) -> float:
	return AIRE_DE_LOS_BOTONES * ControlesTactiles.unidad_de(encuadre)


## Cada hueco ocupa, en el renglón de arriba, lo que su botón ocupa en la pantalla: así ni el
## título ni el nombre ni la hora quedan debajo de un botón, ni el historial debajo del botón del
## celular.
func _medir_los_huecos_de_los_botones(encuadre: Vector2, escala: float) -> void:
	var aire := _aire_de_los_botones(encuadre)
	var salida := ControlesTactiles.zona_de_la_salida(encuadre)
	var izquierdo := Vector2(salida.end.x + aire, salida.end.y + aire)
	var derecho := Vector2(zona_del_boton.position.x - aire, zona_del_boton.end.y + aire)
	_hueco_de_la_salida.custom_minimum_size = _lo_que_falta_hasta(
		_hueco_de_la_salida, izquierdo, escala, true
	)
	_hueco_del_celular.custom_minimum_size = _lo_que_falta_hasta(
		_hueco_del_celular, derecho, escala, false
	)


## Lo que mide `hueco` para llegar a `punto`, en las unidades del teléfono: desde el borde izquierdo
## de su fila, o hasta el derecho. Sin botones, nada.
func _lo_que_falta_hasta(
	hueco: Control, punto: Vector2, escala: float, desde_la_izquierda: bool
) -> Vector2:
	var fila := hueco.get_parent() as Control
	if fila == null or not zona_del_boton.has_area():
		return Vector2.ZERO
	var origen := (
		fila.get_global_transform_with_canvas().origin
		- _telefono.get_global_transform_with_canvas().origin
	)
	var ancho := punto.x - origen.x
	if not desde_la_izquierda:
		ancho = origen.x + fila.size.x * escala - punto.x
	return Vector2(maxf(ancho, 0.0), maxf(punto.y - origen.y, 0.0)) / escala


func _pintar_posicion() -> void:
	_pintar_el_marco()
	if _con_diseno_tactil():
		_posar_con_diseno_tactil()
		return
	_telefono.size = TAMANO
	_barra_de_estado.custom_minimum_size.y = BarraDeEstadoDelCelular.TAMANO_DEL_ICONO.y
	_hueco_de_los_avisos.hide()
	var foto := _foto_ampliada.get_theme_stylebox(&"panel") as StyleBoxFlat
	foto.content_margin_top = foto.content_margin_bottom
	foto.expand_margin_left = 0.0
	foto.expand_margin_right = 0.0
	_telefono.scale = Vector2.ONE
	var arriba := CENTRO.y - TAMANO.y / 2.0
	var centro := (
		lerpf(CENTRO.x, CENTRO_A_LA_IZQUIERDA.x, _lateral)
		if _lateral >= 0.0
		else lerpf(CENTRO.x, CENTRO_A_LA_DERECHA.x, -_lateral)
	)
	_telefono.position = Vector2(
		centro - TAMANO.x / 2.0, lerpf(1080.0, arriba, _recorrido.posicion())
	)


## Con el diseño táctil el teléfono no es un aparato: sin funda, sin esquinas, sin sombra y sin
## marco a los costados. La barra de estado se centra entre los botones táctiles.
func _pintar_el_marco() -> void:
	var tactil := _con_diseno_tactil()
	(_telefono.get_node("Funda") as Control).visible = not tactil
	_barra_de_estado.alignment = (
		BoxContainer.ALIGNMENT_CENTER if tactil else BoxContainer.ALIGNMENT_END
	)
	# El teléfono táctil es más ancho que el diseño: la búsqueda llena su ancho.
	_busqueda.size_flags_horizontal = Control.SIZE_FILL if tactil else Control.SIZE_SHRINK_CENTER
	var marco := _telefono.get_theme_stylebox(&"panel") as StyleBoxFlat
	# La lista sola va sobre papel; con el chat a la vista, la pantalla es la del chat.
	marco.bg_color = (
		PAPEL if _vista == Vista.MENU and not _en_dos_columnas() else FONDO_DE_LA_PANTALLA
	)
	marco.set_corner_radius_all(0 if tactil else RADIO_DEL_MARCO)
	marco.shadow_size = 0 if tactil else SOMBRA_DEL_MARCO
	marco.set_content_margin_all(0.0 if tactil else MARGEN_DEL_MARCO)
	# Antes de la primera vista el historial lleva el panel del tema, que no es de este celular.
	if _scroll.has_theme_stylebox_override(&"panel"):
		var historial := _scroll.get_theme_stylebox(&"panel") as StyleBoxFlat
		historial.content_margin_left = _lateral_del_historial()
		historial.content_margin_right = historial.content_margin_left
	var foto := _foto_ampliada.get_theme_stylebox(&"panel") as StyleBoxFlat
	foto.set_corner_radius_all(0 if tactil else RADIO_DE_LA_FOTO)
	foto.expand_margin_bottom = 0.0
	_flecha.visible = not _en_dos_columnas()
	_cruz.visible = _en_dos_columnas()
	_vestir_la_opcion()


## Con el diseño táctil el marco ya deja el aire de los costados: el historial casi no suma.
func _lateral_del_historial() -> int:
	if _con_diseno_tactil():
		var lista_sola := _vista == Vista.MENU and not _en_dos_columnas()
		return 0 if lista_sola else LATERAL_DEL_CHAT_EN_VERTICAL
	return 12 if _vista == Vista.MENU else 22


## Fija abajo, la opción es el botón principal: todo el ancho y el color de «Darle la razón».
func _vestir_la_opcion() -> void:
	if opcion() == null:
		return
	var tactil := _con_diseno_tactil()
	_opcion.size_flags_horizontal = Control.SIZE_FILL if tactil else Control.SIZE_SHRINK_CENTER
	for estado: StringName in [&"normal", &"hover", &"pressed", &"focus"]:
		var fondo := BURBUJA.darkened(0.12) if estado == &"focus" else BURBUJA
		if tactil:
			_opcion.add_theme_stylebox_override(estado, _estilo(fondo, 12, 16))
		else:
			_opcion.remove_theme_stylebox_override(estado)
	for color: StringName in [
		&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"
	]:
		if tactil:
			_opcion.add_theme_color_override(color, PAPEL)
		else:
			_opcion.remove_theme_color_override(color)


func _componer(menu: bool, notas: bool = false) -> void:
	var fondo := PAPEL if menu else FONDO_DE_LA_PANTALLA
	var marco := _estilo(fondo, RADIO_DEL_MARCO, MARGEN_DEL_MARCO)
	marco.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	marco.shadow_size = SOMBRA_DEL_MARCO
	marco.shadow_offset = Vector2(0.0, 12.0)
	_telefono.add_theme_stylebox_override("panel", marco)
	_pintar_posicion()
	_cabecera.add_theme_stylebox_override(
		"panel", _estilo(FONDO_DE_NOTAS if notas else PAPEL, 16, _margen_de_la_cabecera())
	)
	var historial := _estilo(FONDO_DE_NOTAS if notas else PAPEL, 12, _lateral_del_historial())
	if menu and not _en_dos_columnas():
		historial.content_margin_top = 4
		historial.content_margin_bottom = 4
	_scroll.add_theme_stylebox_override("panel", historial)
	_mensajes.add_theme_constant_override(
		"separation", 0 if menu and not _en_dos_columnas() else 16
	)
	var buscar := _estilo(Color("ebebeb"), 8, 18)
	buscar.content_margin_top = 0
	buscar.content_margin_bottom = 0
	_busqueda.add_theme_stylebox_override("normal", buscar)
	_busqueda.add_theme_stylebox_override("focus", buscar)
	_volver.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_entrada.add_theme_stylebox_override("read_only", _estilo(Color("f3f3ef"), 12, 16))
	var barra := _scroll.get_v_scroll_bar()
	barra.add_theme_stylebox_override("scroll", _estilo(PAPEL, 0, 5))
	for estado: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		barra.add_theme_stylebox_override(estado, _estilo(Color("7d8280"), 9, 5))
	_actualizar_desplazamiento.call_deferred()


## Las dos columnas del apaisado táctil. El chat conserva sus nodos, que pasan a la derecha; la
## lista izquierda tiene los suyos. Con otro diseño la izquierda queda oculta y la derecha llena el
## teléfono, como antes.
func _armar_las_columnas() -> void:
	_columnas = HBoxContainer.new()
	_columnas.name = "Columnas"
	_columnas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_columnas.add_theme_constant_override(&"separation", 0)
	_contenido.add_child(_columnas)
	_izquierda = PanelContainer.new()
	_izquierda.name = "Izquierda"
	_izquierda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_izquierda.size_flags_stretch_ratio = 1.0
	_izquierda.add_theme_stylebox_override(&"panel", _estilo(PAPEL, RADIO_DE_LA_LISTA, 12))
	_izquierda.hide()
	_columnas.add_child(_izquierda)
	_cuerpo_izquierdo = VBoxContainer.new()
	_cuerpo_izquierdo.name = "Cuerpo"
	_cuerpo_izquierdo.add_theme_constant_override(&"separation", 10)
	_izquierda.add_child(_cuerpo_izquierdo)
	_fila_de_la_lista = HBoxContainer.new()
	_fila_de_la_lista.name = "FilaDelTitulo"
	_cuerpo_izquierdo.add_child(_fila_de_la_lista)
	_hueco_de_la_salida = Control.new()
	_hueco_de_la_salida.name = "HuecoDeLaSalida"
	_hueco_de_la_salida.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fila_de_la_lista.add_child(_hueco_de_la_salida)
	_hueco_del_celular = Control.new()
	_hueco_del_celular.name = "HuecoDelCelular"
	_hueco_del_celular.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_titulo_de_la_lista = _etiqueta(TEXTO_DEL_MENU, TINTA, 38)
	_titulo_de_la_lista.name = "Titulo"
	_titulo_de_la_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_titulo_de_la_lista.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fila_de_la_lista.add_child(_titulo_de_la_lista)
	_scroll_de_la_lista = ScrollContainer.new()
	_scroll_de_la_lista.name = "ScrollDeLaLista"
	_scroll_de_la_lista.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll_de_la_lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cuerpo_izquierdo.add_child(_scroll_de_la_lista)
	_filas = VBoxContainer.new()
	_filas.name = "Filas"
	_filas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_filas.add_theme_constant_override(&"separation", 0)
	_scroll_de_la_lista.add_child(_filas)
	var barra := _scroll_de_la_lista.get_v_scroll_bar()
	barra.add_theme_stylebox_override(&"scroll", _estilo(PAPEL, 0, 5))
	for estado: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		barra.add_theme_stylebox_override(estado, _estilo(Color("7d8280"), 9, 5))
	_derecha = VBoxContainer.new()
	_derecha.name = "Derecha"
	_derecha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_derecha.size_flags_stretch_ratio = PARTES_DEL_ANCHO - 1.0
	_derecha.add_theme_constant_override(&"separation", 10)
	_columnas.add_child(_derecha)
	for nodo: Control in [_cabecera, _busqueda, _scroll, _pie]:
		nodo.reparent(_derecha, false)
	_cabecera.get_node("Fila").add_child(_hueco_del_celular)


## Pone cada cosa en su columna según el diseño. Al cambiar de diseño, la lista pasa de un historial
## al otro y el chat abierto se queda donde estaba.
func _acomodar_las_columnas() -> void:
	var dos := _en_dos_columnas()
	var cambio := dos != _con_columnas
	_con_columnas = dos
	if dos and _desliza():
		_asentar(_hay_chat())
	_izquierda.visible = dos and _vista != Vista.CHAT_FIJO
	var del_buscador: Control = _cuerpo_izquierdo if dos else _derecha
	if _busqueda.get_parent() != del_buscador:
		_busqueda.reparent(del_buscador, false)
		del_buscador.move_child(_busqueda, 1)
	if dos:
		_busqueda.show()
		_cabecera.visible = _hay_chat()
		_scroll.visible = _hay_chat()
	else:
		_busqueda.visible = not _hay_chat()
		_cabecera.show()
		_scroll.show()
	_poner_la_cabecera_en_un_renglon(dos)
	_ubicar_la_hora_y_los_huecos_de_los_botones(dos)
	# Los huecos se miden sobre el ancho de su fila, que recién queda al armarse el cuadro.
	_pintar_posicion.call_deferred()
	_ayuda.visible = not dos
	_pintar_la_entrada()
	_pintar_las_respuestas()
	if not cambio or _bandeja == null:
		return
	if dos:
		if _vista == Vista.MENU:
			_limpiar()
		_pintar_la_lista(_busqueda.text, true)
	else:
		_vaciar(_filas)
		if _vista == Vista.MENU:
			_filtrar(_busqueda.text)


func _margen_de_la_cabecera() -> int:
	return MARGEN_DE_LA_CABECERA_EN_COLUMNAS if _en_dos_columnas() else 16


## En dos columnas la cabecera de un chat es un renglón: la foto y el nombre, sin el rol.
func _poner_la_cabecera_en_un_renglon(dos: bool) -> void:
	_cabecera.custom_minimum_size.y = 0.0 if dos else _alto_de_la_cabecera
	if _cabecera.has_theme_stylebox_override(&"panel"):
		var estilo := _cabecera.get_theme_stylebox(&"panel") as StyleBoxFlat
		estilo.set_content_margin_all(_margen_de_la_cabecera())
	var con_rol := not _subtitulo.text.is_empty() and _vista != Vista.MENU
	_subtitulo.visible = con_rol and not dos


## En dos columnas el celular no reserva una franja arriba para los botones táctiles: la X de salida
## queda sobre la esquina de arriba de la lista y el botón del celular, sobre la de la cabecera. Sus
## lugares y la hora van en el renglón de arriba de cada columna: la hora, en el de la lista o, con
## el chat fijo, en el de la cabecera. Con otro diseño todo vuelve a la barra de estado de arriba.
func _ubicar_la_hora_y_los_huecos_de_los_botones(dos: bool) -> void:
	_hueco_de_la_salida.visible = dos
	_hueco_del_celular.visible = dos
	if not dos:
		if _barra_de_estado.get_parent() != _contenido:
			_barra_de_estado.reparent(_contenido, false)
			_contenido.move_child(_barra_de_estado, 0)
		return
	var cabecera: Control = _cabecera.get_node("Fila")
	var fila: Control = _fila_de_la_lista if _izquierda.visible else cabecera
	if _hueco_de_la_salida.get_parent() != fila:
		_hueco_de_la_salida.reparent(fila, false)
		fila.move_child(_hueco_de_la_salida, 0)
	if _barra_de_estado.get_parent() != fila:
		_barra_de_estado.reparent(fila, false)
	_hueco_del_celular.get_parent().move_child(_hueco_del_celular, -1)
	_barra_de_estado.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _filtrar(busqueda: String) -> void:
	if _bandeja == null:
		return
	if _en_dos_columnas():
		_pintar_la_lista(busqueda, false)
		return
	_limpiar()
	_agregar_las_filas(_mensajes, busqueda)
	_scroll.scroll_vertical = 0


## En dos columnas la lista tiene su propio historial: pintarla no toca el chat. Con
## `conservar_lugar` sigue donde estaba, como al llegar un mensaje.
func _pintar_la_lista(busqueda: String, conservar_lugar: bool) -> void:
	if _bandeja == null or not _en_dos_columnas() or _vista == Vista.CHAT_FIJO:
		return
	var lugar := _scroll_de_la_lista.scroll_vertical
	_vaciar(_filas)
	_agregar_las_filas(_filas, busqueda)
	_scroll_de_la_lista.scroll_vertical = 0
	if conservar_lugar:
		_conservar_el_lugar_de_la_lista.call_deferred(lugar)


func _conservar_el_lugar_de_la_lista(lugar: int) -> void:
	await get_tree().process_frame
	_scroll_de_la_lista.scroll_vertical = lugar


## Repinta las filas de la lista de dos columnas: llegó un mensaje, o cambió el chat abierto. Con el
## dedo apoyado o con inercia espera a que termine. Con una sola columna no hace nada.
func _actualizar_la_lista() -> void:
	if not _en_dos_columnas() or _bandeja == null or not _telefono.is_visible_in_tree():
		return
	if _arrastrando or _inercia.en_curso():
		_lista_pendiente = true
		return
	_pintar_la_lista(_busqueda.text, true)


func _pintar_la_lista_pendiente() -> void:
	if _lista_pendiente and not _arrastrando and not _inercia.en_curso():
		_lista_pendiente = false
		_actualizar_la_lista()


func _agregar_las_filas(destino: Control, busqueda: String) -> void:
	for conversacion in _bandeja.conversaciones():
		if (
			not busqueda.is_empty()
			and not conversacion.nombre.to_lower().contains(busqueda.to_lower())
		):
			continue
		var mensajes := _bandeja.mensajes_de(conversacion.interlocutor)
		var resumen := ""
		if not mensajes.is_empty():
			resumen = (
				_sin_etiquetas(mensajes[-1].texto) if not mensajes[-1].texto.is_empty() else FOTO
			)
		var marcada := conversacion.interlocutor == _abierto
		var sin_leer := 0 if marcada else _bandeja.no_leidos(conversacion.interlocutor)
		destino.add_child(_boton_de(conversacion, sin_leer, resumen, marcada))


## La vista previa es un `Label` y no interpreta BBCode: se quitan las etiquetas y queda el texto.
static func _sin_etiquetas(texto: String) -> String:
	var limpio := ""
	var resto := texto
	while true:
		var abre := resto.find("[")
		var cierra := resto.find("]", abre + 1) if abre >= 0 else -1
		if cierra < 0:
			return limpio + resto
		var nombre := resto.substr(abre + 1, cierra - abre - 1).lstrip("/")
		var es_etiqueta := not nombre.is_empty() and nombre[0].to_lower() != nombre[0].to_upper()
		limpio += resto.substr(0, abre if es_etiqueta else cierra + 1)
		resto = resto.substr(cierra + 1)
	return limpio


func _boton_de(
	conversacion: Conversacion, sin_leer: int, resumen: String, marcada: bool = false
) -> Button:
	var boton := Button.new()
	boton.custom_minimum_size = Vector2(0, 132)
	boton.tooltip_text = conversacion.nombre
	boton.add_theme_stylebox_override("normal", _estilo(FILA_MARCADA if marcada else PAPEL, 8))
	boton.add_theme_stylebox_override(
		"hover", _estilo(FILA_MARCADA if marcada else Color("ebebeb"), 8)
	)
	boton.add_theme_stylebox_override("pressed", _estilo(Color("c8c8c8"), 8))
	boton.add_theme_stylebox_override(
		"focus", _estilo(FILA_MARCADA if marcada else Color("ebebeb"), 8)
	)
	var fila := HBoxContainer.new()
	fila.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fila.offset_left = 12
	fila.offset_right = -12
	fila.add_theme_constant_override("separation", 18)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boton.add_child(fila)
	fila.add_child(_avatar(_imagen_del_contacto(conversacion, true)))
	var contacto := VBoxContainer.new()
	contacto.name = "Contacto"
	contacto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contacto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	contacto.add_theme_constant_override("separation", 10)
	contacto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(contacto)
	var nombre := _etiqueta(conversacion.nombre.to_upper(), TINTA, 26)
	nombre.name = "Nombre"
	contacto.add_child(nombre)
	var vista_previa := _etiqueta(resumen, GRIS, 24)
	vista_previa.name = "VistaPrevia"
	vista_previa.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vista_previa.max_lines_visible = 2
	vista_previa.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	contacto.add_child(vista_previa)
	if sin_leer > 0:
		var badge := PanelContainer.new()
		badge.name = "NoLeidos"
		badge.custom_minimum_size = Vector2(36, 36)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.add_theme_stylebox_override("panel", _estilo(Color("093338"), 18, 4))
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cuenta := _etiqueta(str(sin_leer), PAPEL, 20)
		cuenta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.add_child(cuenta)
		fila.add_child(badge)
	var quien := conversacion.interlocutor
	boton.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	boton.pressed.connect(func() -> void: _al_pedir_el_chat(quien))
	return boton


## En dos columnas la lista sigue a la vista con un chat abierto: tocar otra fila vuelve al menú y
## abre el otro, como en vertical. Tocar la del chat abierto no hace nada.
func _al_pedir_el_chat(quien: Conversacion.Interlocutor) -> void:
	if _en_dos_columnas() and _vista == Vista.CHAT:
		if quien == _abierto:
			return
		volver_pedido.emit()
	chat_pedido.emit(quien)


func _imagen_del_contacto(conversacion: Conversacion, menu: bool) -> Texture2D:
	# El retrato de introducción conserva su composición propia; el celular usa sus exports Figma.
	if conversacion.imagen != null and conversacion.imagen.resource_path == RETRATO_ENRIQUE:
		return AVATAR_ENRIQUE_MENU if menu else AVATAR_ENRIQUE
	return conversacion.imagen


func _avatar(imagen: Texture2D) -> PanelContainer:
	var avatar := PanelContainer.new()
	avatar.custom_minimum_size = Vector2(66, 66)
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avatar.add_theme_stylebox_override("panel", _estilo(BURBUJA, 33))
	if imagen != null:
		var textura := TextureRect.new()
		textura.texture = imagen
		textura.material = MASCARA_DEL_AVATAR
		textura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		textura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		textura.mouse_filter = Control.MOUSE_FILTER_IGNORE
		avatar.add_child(textura)
	return avatar


func _burbuja_de(mensaje: Mensaje, indice: int) -> PanelContainer:
	var propia := _chat_de_notas or mensaje.propio
	var color := BURBUJA_PROPIA if propia else BURBUJA_RECIBIDA
	if mensaje.con_error:
		color = BURBUJA_CON_ERROR
	var panel := PanelContainer.new()
	panel.set_meta("indice_de_mensaje", indice)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_END if propia else Control.SIZE_SHRINK_BEGIN
	panel.add_theme_stylebox_override("panel", _estilo(color, 16, 16))
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.mouse_default_cursor_shape = _scroll.mouse_default_cursor_shape
	var contenido := VBoxContainer.new()
	contenido.add_theme_constant_override("separation", 8)
	contenido.mouse_filter = Control.MOUSE_FILTER_PASS
	contenido.mouse_default_cursor_shape = _scroll.mouse_default_cursor_shape
	panel.add_child(contenido)
	if mensaje.foto != null:
		var foto := TextureButton.new()
		foto.texture_normal = _textura_de(mensaje)
		foto.ignore_texture_size = true
		foto.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		foto.custom_minimum_size = Vector2(
			ANCHO_MAXIMO_DEL_TEXTO,
			ALTO_DE_LA_CAPTURA_EN_EL_CHAT if mensaje.tiene_captura() else 240
		)
		var imagen := foto.texture_normal.get_size()
		if imagen.x > 0.0:
			foto.set_meta(PROPORCION_DE_LA_FOTO, imagen.y / imagen.x)
		foto.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		foto.pressed.connect(
			func() -> void: foto_pedida.emit(int(panel.get_meta("indice_de_mensaje")))
		)
		contenido.add_child(foto)
	if not mensaje.texto.is_empty():
		var texto := _texto(mensaje.texto, TINTA, TAMANO_DEL_TEXTO)
		texto.add_theme_constant_override("line_separation", INTERLINEADO)
		texto.set_meta(TEXTO_DE_LA_BURBUJA, mensaje.texto)
		texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if not mensaje.pista_del_tramo(mensaje.tramo_de_pista).is_empty():
			texto.clear()
			var inicio := mensaje.texto.find(mensaje.texto_del_tramo)
			texto.add_text(mensaje.texto.left(inicio))
			texto.push_meta(mensaje.tramo_de_pista)
			texto.push_color(ROJO)
			texto.add_text(mensaje.texto_del_tramo)
			texto.pop()
			texto.pop()
			texto.add_text(mensaje.texto.substr(inicio + mensaje.texto_del_tramo.length()))
			texto.meta_underlined = false
			texto.mouse_filter = Control.MOUSE_FILTER_STOP
			texto.meta_clicked.connect(
				func(tramo: Variant) -> void:
					if not _se_deslizo:
						tramo_pedido.emit(mensaje.identidad, str(tramo))
			)
		contenido.add_child(texto)
	if mensaje.con_error:
		var aviso := _etiqueta(PedidoAlProveedor.ERROR_DE_RED, ROJO, TAMANO_DE_LA_HORA)
		aviso.name = "ErrorDeRed"
		contenido.add_child(aviso)
	if not mensaje.hora.is_empty():
		var hora := _etiqueta(mensaje.hora, GRIS_DE_LA_HORA, TAMANO_DE_LA_HORA)
		hora.name = "Hora"
		hora.size_flags_horizontal = Control.SIZE_SHRINK_END
		contenido.add_child(hora)
	return panel


## La foto que se dibuja: la de la transferencia lleva escritos el importe y la cuenta de origen.
func _textura_de(mensaje: Mensaje) -> Texture2D:
	if not mensaje.tiene_captura():
		return mensaje.foto
	var clave := mensaje.identidad + mensaje.importe_de_la_captura
	if not _capturas.has(clave):
		_capturas[clave] = _componer_la_captura(mensaje)
	return _capturas[clave]


## La imagen base y tres textos, dibujados una sola vez en un `SubViewport`.
func _componer_la_captura(mensaje: Mensaje) -> Texture2D:
	var lienzo := SubViewport.new()
	lienzo.size = TAMANO_DE_LA_CAPTURA
	lienzo.disable_3d = true
	lienzo.render_target_update_mode = SubViewport.UPDATE_ONCE
	var base := TextureRect.new()
	base.texture = mensaje.foto
	base.size = Vector2(TAMANO_DE_LA_CAPTURA)
	base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lienzo.add_child(base)
	var importe := _texto_de_la_captura(
		mensaje.importe_de_la_captura, ZONA_DEL_IMPORTE, TAMANO_DEL_IMPORTE
	)
	importe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lienzo.add_child(importe)
	lienzo.add_child(
		_texto_de_la_captura(
			QuejasDeLaJornada.DESTINO.replace(" ****", "\n****"),
			ZONA_DEL_DESTINO,
			TAMANO_DE_LA_CUENTA
		)
	)
	lienzo.add_child(
		_texto_de_la_captura(
			QuejasDeLaJornada.ORIGEN.replace(" ****", "\n****") + mensaje.origen_de_la_captura,
			ZONA_DEL_ORIGEN,
			TAMANO_DE_LA_CUENTA
		)
	)
	add_child(lienzo)
	return lienzo.get_texture()


func _texto_de_la_captura(texto: String, zona: Rect2, tamano: int) -> Label:
	var etiqueta := _etiqueta(texto, TINTA, tamano)
	etiqueta.position = zona.position
	etiqueta.size = zona.size
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return etiqueta


## Los dos botones de una queja sin responder toman el lugar del campo del mensaje.
func _ofrecer_las_respuestas(se_ofrecen: bool) -> void:
	if is_instance_valid(_carril_de_respuestas):
		_pie.remove_child(_carril_de_respuestas)
		_carril_de_respuestas.queue_free()
	_respuestas = null
	_carril_de_respuestas = null
	if se_ofrecen:
		_carril_de_respuestas = ScrollContainer.new()
		_carril_de_respuestas.name = "CarrilDeRespuestas"
		ArrastreDeLista.en(_carril_de_respuestas, true)
		_respuestas = BoxContainer.new()
		_respuestas.name = "Respuestas"
		_respuestas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_respuestas.add_theme_constant_override("separation", 10)
		_respuestas.add_child(_boton_de_respuesta(TEXTO_DE_DAR_LA_RAZON, true, BURBUJA, PAPEL))
		_respuestas.add_child(_boton_de_respuesta(TEXTO_DE_RECHAZAR, false, PAPEL, BURBUJA))
		_carril_de_respuestas.add_child(_respuestas)
		_pie.add_child(_carril_de_respuestas)
		_pie.move_child(_carril_de_respuestas, 0)
	_pintar_las_respuestas()
	_pintar_la_entrada()


## En dos columnas las respuestas van en un renglón, una al lado de la otra; si no entran, el
## renglón se desplaza en horizontal y no crece en alto. Con otro diseño van una sobre otra.
func _pintar_las_respuestas() -> void:
	if not is_instance_valid(_respuestas):
		return
	var en_fila := _en_dos_columnas()
	_respuestas.vertical = not en_fila
	_carril_de_respuestas.horizontal_scroll_mode = (
		ScrollContainer.SCROLL_MODE_SHOW_NEVER if en_fila else ScrollContainer.SCROLL_MODE_DISABLED
	)
	_carril_de_respuestas.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	for boton: Node in _respuestas.get_children():
		(boton as Button).size_flags_horizontal = (
			Control.SIZE_EXPAND_FILL if en_fila else Control.SIZE_FILL
		)


## El campo del mensaje se ve cuando el pie no ofrece otra cosa. En dos columnas, donde el alto es
## poco, una opción también lo reemplaza: el pie es un renglón.
func _pintar_la_entrada() -> void:
	var ocupado := is_instance_valid(_respuestas) or _chat_del_pedido
	_entrada.visible = not ocupado and not (_en_dos_columnas() and opcion() != null)


func _boton_de_respuesta(texto: String, da_la_razon: bool, fondo: Color, letra: Color) -> Button:
	var boton := Button.new()
	boton.name = "DarLaRazon" if da_la_razon else "Rechazar"
	boton.text = texto
	boton.custom_minimum_size = Vector2(0, 58)
	boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	boton.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	boton.add_theme_font_override("font", _fuente_del_chat)
	boton.add_theme_font_size_override("font_size", 26)
	for estado: String in [
		"font_color", "font_hover_color", "font_pressed_color", "font_focus_color"
	]:
		boton.add_theme_color_override(estado, letra)
	for estado: String in ["normal", "hover", "pressed"]:
		boton.add_theme_stylebox_override(estado, _estilo(fondo, 12, 16))
	boton.add_theme_stylebox_override("focus", _estilo(fondo.darkened(0.12), 12, 16))
	boton.pressed.connect(func() -> void: respuesta_pedida.emit(da_la_razon))
	return boton


## El ancho que pide el texto en una línea con su letra, sin pasar del máximo: la burbuja se ajusta
## al texto. En dos columnas el máximo es el ancho de las fotos, el de la columna del chat.
func _ancho_del_texto(texto: String, tamano: int) -> float:
	var ancho := 0.0
	for linea: String in texto.replace("[b]", "").replace("[/b]", "").split("\n"):
		var medida := _fuente_del_chat.get_string_size(linea, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano)
		ancho = maxf(ancho, medida.x)
	var maximo := _ancho_de_la_foto() if _en_dos_columnas() else ANCHO_MAXIMO_DEL_TEXTO
	return minf(ceilf(ancho) + 2.0, maximo)


func _agregar_la_flecha_del_campo() -> void:
	var flecha := _etiqueta(">", GRIS_DE_LA_HORA, 30)
	flecha.name = "Enviar"
	flecha.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	flecha.offset_left = -48.0
	flecha.offset_right = -14.0
	flecha.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	flecha.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_entrada.add_child(flecha)


## La funda se dibuja detrás de la pantalla y sobresale de ella, así que sigue al teléfono.
func _agregar_la_funda() -> void:
	var estilo := _estilo(FONDO_DE_LA_FUNDA, 38)
	estilo.set_border_width_all(2)
	estilo.border_color = BORDE_DE_LA_FUNDA
	estilo.expand_margin_left = SOBRESALE_LA_FUNDA
	estilo.expand_margin_right = SOBRESALE_LA_FUNDA
	estilo.expand_margin_top = SOBRESALE_LA_FUNDA_ARRIBA
	estilo.expand_margin_bottom = SOBRESALE_LA_FUNDA_ARRIBA
	estilo.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	estilo.shadow_size = 22
	estilo.shadow_offset = Vector2(0.0, 12.0)
	var funda := Panel.new()
	funda.name = "Funda"
	funda.show_behind_parent = true
	funda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	funda.add_theme_stylebox_override("panel", estilo)
	_telefono.add_child(funda)
	_telefono.move_child(funda, 0)


## La barra de estado ocupa la fila de arriba del teléfono, sobre la cabecera.
func _agregar_la_barra_de_estado() -> void:
	_barra_de_estado = BarraDeEstadoDelCelular.new(_fuente_del_chat)
	_contenido.add_child(_barra_de_estado)
	_contenido.move_child(_barra_de_estado, 0)
	_hueco_de_los_avisos = Control.new()
	_hueco_de_los_avisos.name = "HuecoDeLosAvisos"
	_hueco_de_los_avisos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hueco_de_los_avisos.hide()
	_contenido.add_child(_hueco_de_los_avisos)
	_contenido.move_child(_hueco_de_los_avisos, 1)


func _ordenar_el_historial() -> void:
	# Reordenar sólo la composición conserva las burbujas y la foto que se esté leyendo.
	for hijo: Node in _mensajes.get_children():
		if hijo.has_meta("separador_de_jornada"):
			hijo.reparent(_basurero, false)
			hijo.queue_free()
	var posicion := 0
	var anterior := -1
	for indice: int in _historial.size():
		var mensaje := _historial[indice]
		var tanda := mensaje.tanda()
		var diferencia := _jornada_de_referencia - mensaje.jornada
		if tanda >= 0 and tanda != anterior and diferencia >= 0 and diferencia < DIAS.size():
			var rotulo := DIAS[maxi(0, _jornada_de_referencia - mensaje.dia())]
			if not mensaje.hora.is_empty():
				rotulo += "\n" + mensaje.hora
			var separador := _etiqueta(rotulo, GRIS, 24)
			separador.set_meta("separador_de_jornada", tanda)
			separador.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_mensajes.add_child(separador)
			_mensajes.move_child(separador, posicion)
			posicion += 1
		var burbuja := _burbujas[indice]
		burbuja.set_meta("indice_de_mensaje", indice)
		_mensajes.move_child(burbuja, posicion)
		posicion += 1
		anterior = tanda
	_actualizar_desplazamiento.call_deferred()


## Sin primer mensaje nuevo, lleva la lista al último mensaje. Con uno, lo deja en el borde
## superior; `siguiendo` baja además lo necesario para que el último quede a la vista.
func _acomodar_la_lectura(siguiendo: bool) -> void:
	# El contenedor debe terminar de medir los mensajes antes de pedir el extremo del scroll.
	await get_tree().process_frame
	var barra := _scroll.get_v_scroll_bar()
	if _ancla < 0 or _ancla >= _burbujas.size():
		_scroll.scroll_vertical = int(barra.max_value)
		_revisar_pistas_visibles.call_deferred()
		return
	var inicio := _burbujas[_ancla].position.y
	var fin := _fin_de_los_mensajes()
	var falta := barra.page - (fin - inicio) - float(_mensajes.get_theme_constant("separation"))
	_poner_el_relleno(falta if fin > barra.page else 0.0)
	await get_tree().process_frame
	var destino := maxf(inicio, fin - barra.page) if siguiendo else inicio
	_scroll.scroll_vertical = int(destino)
	_revisar_pistas_visibles.call_deferred()


func _al_cambiar_scroll_del_chat(_valor: float) -> void:
	_revisar_pistas_visibles()


## Registra automáticamente los tramos de pista cuyos mensajes aparecen dentro de la zona visible
## del chat, sin exigir clic sobre el texto resaltado.
func _revisar_pistas_visibles() -> void:
	if not _hay_chat() or not _telefono.is_visible_in_tree() or _foto_ampliada.visible:
		return
	var barra := _scroll.get_v_scroll_bar()
	var alto_visible: float = barra.page if barra.page > 0.0 else _scroll.size.y
	if alto_visible <= 0.0:
		return
	var inicio_visible := float(_scroll.scroll_vertical)
	var fin_visible := inicio_visible + alto_visible
	var total := mini(_historial.size(), _burbujas.size())
	for indice in total:
		var mensaje := _historial[indice]
		if mensaje.pista_del_tramo(mensaje.tramo_de_pista).is_empty():
			continue
		var clave := "%s|%s" % [mensaje.identidad, mensaje.tramo_de_pista]
		if _tramos_registrados.has(clave):
			continue
		var burbuja := _burbujas[indice]
		if not is_instance_valid(burbuja) or burbuja.size.y <= 0.0:
			continue
		var arriba := burbuja.position.y
		var abajo := arriba + burbuja.size.y
		var solape := minf(abajo, fin_visible) - maxf(arriba, inicio_visible)
		if solape >= minf(24.0, burbuja.size.y * 0.5):
			_tramos_registrados[clave] = true
			tramo_pedido.emit(mensaje.identidad, mensaje.tramo_de_pista)


func _fin_de_los_mensajes() -> float:
	var fin := 0.0
	for hijo: Node in _mensajes.get_children():
		var control := hijo as Control
		if control != _relleno and control.visible:
			fin = maxf(fin, control.position.y + control.size.y)
	return fin


## Deja bajo el último mensaje el espacio que hace falta para poder subir el primer nuevo hasta el
## borde superior.
func _poner_el_relleno(alto: float) -> void:
	if _relleno == null or _relleno.get_parent() != _mensajes:
		_relleno = Control.new()
		_relleno.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mensajes.add_child(_relleno)
	_mensajes.move_child(_relleno, -1)
	_relleno.custom_minimum_size.y = maxf(alto, 0.0)
	_relleno.visible = alto > 0.0


func _limpiar() -> void:
	_terminar_arrastre()
	_inercia.detener()
	_ancla = Celular.AL_FINAL
	_relleno = null
	_historial.clear()
	_burbujas.clear()
	_tramos_registrados.clear()
	_vaciar(_mensajes)


## Lo viejo espera su liberación dentro del árbol, en un nodo oculto: sacado del árbol y liberado
## al final del cuadro, cada mensaje que llega dejaba huérfano todo el chat anterior.
func _vaciar(contenedor: Node) -> void:
	if _basurero == null:
		_basurero = Control.new()
		_basurero.visible = false
		add_child(_basurero)
	for viejo in contenedor.get_children():
		viejo.reparent(_basurero, false)
		viejo.queue_free()


func _etiqueta(texto: String, color: Color, tamano: int) -> Label:
	var etiqueta := Label.new()
	etiqueta.add_theme_font_override("font", _fuente_del_chat)
	etiqueta.text = texto
	etiqueta.add_theme_color_override("font_color", color)
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return etiqueta


func _estilo(color: Color, radio: int, margen: int = 0) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = color
	estilo.set_corner_radius_all(radio)
	estilo.content_margin_left = margen
	estilo.content_margin_right = margen
	estilo.content_margin_top = margen
	estilo.content_margin_bottom = margen
	return estilo


func _texto(texto: String, color: Color, tamano: int) -> RichTextLabel:
	var etiqueta := RichTextLabel.new()
	etiqueta.add_theme_font_override("normal_font", _fuente_del_chat)
	etiqueta.bbcode_enabled = true
	etiqueta.fit_content = true
	etiqueta.scroll_active = false
	etiqueta.text = texto
	etiqueta.add_theme_color_override("default_color", color)
	etiqueta.add_theme_font_size_override("normal_font_size", tamano)
	etiqueta.add_theme_font_size_override("bold_font_size", tamano)
	etiqueta.add_theme_font_override("bold_font", _adjunto.get_theme_font("bold_font"))
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return etiqueta


## «Hacer pedido» y «Enviar» ocupan el lugar de la entrada de mensaje en el chat de Hernán.
func _agregar_los_botones_del_pedido() -> void:
	_hacer_pedido = _boton_del_pie(TEXTO_DE_HACER_PEDIDO, Color("f3f3ef"), TINTA)
	_hacer_pedido.name = "HacerPedido"
	_hacer_pedido.pressed.connect(
		func() -> void:
			pedido.abrir_lista()
			_pintar_el_pedido()
	)
	_enviar_pedido = _boton_del_pie(TEXTO_DE_ENVIAR, Color("0b343d"), PAPEL)
	_enviar_pedido.name = "EnviarPedido"
	_enviar_pedido.pressed.connect(
		func() -> void:
			envio_del_pedido_pedido.emit()
			_pintar_el_pedido()
	)
	for boton: Button in [_hacer_pedido, _enviar_pedido]:
		boton.hide()
		_pie.add_child(boton)
		_pie.move_child(boton, 0)


func _boton_del_pie(texto: String, fondo: Color, tinta: Color) -> Button:
	var boton := Button.new()
	boton.text = texto
	boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	boton.custom_minimum_size = Vector2(0.0, 62.0)
	boton.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	boton.add_theme_font_override("font", _fuente_del_chat)
	boton.add_theme_font_size_override("font_size", TAMANO_DEL_TEXTO)
	for color: String in [
		"font_color", "font_hover_color", "font_pressed_color", "font_focus_color"
	]:
		boton.add_theme_color_override(color, tinta)
	boton.add_theme_color_override("font_disabled_color", GRIS)
	for estado: String in ["normal", "hover", "pressed", "focus"]:
		boton.add_theme_stylebox_override(estado, _estilo(fondo, 12, 16))
	boton.add_theme_stylebox_override("disabled", _estilo(fondo.darkened(0.15), 12, 16))
	var flecha := _etiqueta(">", tinta, 30)
	flecha.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	flecha.offset_left = -48.0
	flecha.offset_right = -14.0
	flecha.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	flecha.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	boton.add_child(flecha)
	return boton


## El chat de Hernán cambia el pie: con la lista cerrada ofrece «Hacer pedido», y con la lista
## abierta, «Enviar», que sólo se habilita con algo marcado. En los demás chats todo queda como
## estaba. La lista se arma de nuevo cada vez que se abre.
func _pintar_el_pedido() -> void:
	if _hacer_pedido == null:
		return
	var abierta := _chat_del_pedido and pedido != null and pedido.lista_abierta()
	_pintar_la_entrada()
	_hacer_pedido.visible = _chat_del_pedido and not abierta
	_enviar_pedido.visible = abierta
	if abierta:
		_enviar_pedido.disabled = not pedido.puede_enviar()
		if not is_instance_valid(_lista_del_pedido) or _lista_del_pedido.get_parent() != _mensajes:
			_lista_del_pedido = ListaDelPedido.new()
			_lista_del_pedido.armar(pedido, BURBUJA_PROPIA, TINTA, _fuente_del_chat)
			_lista_del_pedido.seleccion_cambiada.connect(_pintar_el_pedido)
			_mensajes.add_child(_lista_del_pedido)
			_acomodar_a_la_orientacion(_lista_del_pedido)
			_acomodar_la_lectura.call_deferred(true)
		else:
			_mensajes.move_child(_lista_del_pedido, _mensajes.get_child_count() - 1)
	elif is_instance_valid(_lista_del_pedido):
		_lista_del_pedido.queue_free()
		_lista_del_pedido = null
