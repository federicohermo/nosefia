## La pantalla de logros: tres columnas —pistas, finales y logros— que dibuja lo que contesta
## `Logros`. Una entrada alcanzada muestra su imagen y su nombre —el de una pista es el título de
## su hipótesis—; una que no, el signo de pregunta y «?????». No decide nada ni escribe nada.
##
## En vertical se ve una sola columna por vez, y se pasa a la vecina deslizando el dedo hacia un
## costado o tocando las flechas de arriba. El orden es circular. En apaisado táctil también se ve
## una por vez, pero las secciones van en una columna fija a la izquierda, «Volver» abajo a la
## derecha, y la sección se reparte en una grilla de 2 o 3 columnas que se desplaza con el dedo.
## Cada pista de la grilla es una tarjeta del mismo tamaño, esté o no desbloqueada.
##
## Corre también con el árbol en pausa: se abre desde el menú de pausa. Esc la cierra; en la pausa
## lo atiende primero el control de la pausa, que la cierra sin reanudar.
class_name PantallaDeLogros
extends CanvasLayer

signal cerrada

const TEXTO_DEL_TITULO := "/ LOGROS:"
const TEXTO_DE_VOLVER := "VOLVER"
const TEXTO_DE_LAS_PISTAS := "PISTAS"
const TEXTO_DE_LOS_FINALES := "FINALES"
const TEXTO_DE_LOS_LOGROS := "LOGROS"
const TEXTO_BLOQUEADO := "?????"

const FLECHA_IZQUIERDA := preload("res://assets/ui/manada/tactil/flecha_izquierda.svg")
const FLECHA_DERECHA := preload("res://assets/ui/manada/tactil/flecha_derecha.svg")
const IMAGEN_BLOQUEADA := preload("res://assets/ui/manada/logros/bloqueado.png")

const _IMAGEN_DE_LOS_LOGROS: Dictionary[Logros.Logro, Texture2D] = {
	Logros.Logro.OBELISCO_DE_CARTON:
	preload("res://assets/ui/manada/logros/obelisco_de_carton.png"),
	Logros.Logro.ELEMENTAL: preload("res://assets/ui/manada/logros/elemental.png"),
	Logros.Logro.REBELDE: preload("res://assets/ui/manada/logros/rebelde.png"),
	Logros.Logro.Y_SE_MARCHO: preload("res://assets/ui/manada/logros/y_se_marcho.png"),
	Logros.Logro.A_LA_BASURA: preload("res://assets/ui/manada/logros/a_la_basura.png"),
	Logros.Logro.ESTAMOS_AL_PEDO: preload("res://assets/ui/manada/logros/estamos_al_pedo.png"),
	Logros.Logro.EMPLEADO_EJEMPLAR: preload("res://assets/ui/manada/logros/empleado_ejemplar.png"),
	Logros.Logro.PESIMA_PRIMERA_IMPRESION:
	preload("res://assets/ui/manada/logros/pesima_primera_impresion.png"),
	Logros.Logro.MI_TALON_DE_AQUILES:
	preload("res://assets/ui/manada/logros/mi_talon_de_aquiles.png"),
}
const _IMAGEN_DE_LOS_FINALES: Dictionary[Partida.Final, Texture2D] = {
	Partida.Final.LOCURA_PARANOICA:
	preload("res://assets/ui/manada/logros/final_locura_paranoica.png"),
	Partida.Final.JEFE_SABOTEADOR:
	preload("res://assets/ui/manada/logros/final_jefe_saboteador.png"),
	Partida.Final.JEFE_INCOMPETENTE:
	preload("res://assets/ui/manada/logros/final_jefe_incompetente.png"),
	Partida.Final.DESPEDIDO: preload("res://assets/ui/manada/logros/final_despedido.png"),
	Partida.Final.CONTRATO_CUMPLIDO:
	preload("res://assets/ui/manada/logros/final_contrato_cumplido.png"),
}

## Medidas del lienzo de 1920 × 1080.
const LADO_DE_LA_IMAGEN := 72.0
const ANCHO_DE_LA_COLUMNA := 480.0
## Las medidas del diseño vertical, en píxeles de su lienzo.
const ANCHO_DE_LA_COLUMNA_VERTICAL := 960.0
const LADO_DE_LA_IMAGEN_VERTICAL := 120.0
## Con la foto al ancho, el nombre de una pista se lee junto a la suya y no a la siguiente.
const SEPARACION_DE_LAS_ENTRADAS_VERTICAL := 56
## Dónde queda, en el lienzo vertical, la fila con las flechas: abajo del título de la pantalla.
const ARRIBA_DE_LA_FILA_VERTICAL := 140.0
const LADO_DE_LA_FLECHA := Vector2(36, 63)
## Ancho sobre alto del lugar de la imagen de cada pista en la grilla de apaisado táctil.
const PROPORCION_DE_LA_TARJETA := 1.5
const ALTO_MAXIMO_DE_LA_TARJETA := 320.0
const RADIO_DE_LOS_PUNTOS := 12.0
const SEPARACION_DE_LOS_PUNTOS := 48.0
## La opacidad del punto de una sección que no se ve.
const OPACIDAD_DE_UN_PUNTO_APAGADO := 0.3
const _SECCIONES: Array[String] = [TEXTO_DE_LAS_PISTAS, TEXTO_DE_LOS_FINALES, TEXTO_DE_LOS_LOGROS]

@export var _marco: Control
@export var _titulo: Label
@export var _desplazador: ScrollContainer
@export var _columnas: BoxContainer
@export var _volver: Button

var _logros := Logros.new()
var _caso: CasoDeInvestigacion = null
var _listas: Dictionary[StringName, GridContainer] = {}
var _en_vertical := false
var _en_apaisado := false
## Dónde estaba la lista en vertical: en apaisado entra entera y ese lugar se pierde.
var _lugar_de_la_lista := 0
var _seccion := 0
## La fila de arriba: la flecha a la sección anterior, el nombre de la actual y la flecha a la
## siguiente. Debajo, un punto por sección.
var _fila: HBoxContainer
var _anterior: Button
var _siguiente: Button
var _nombre: Label
var _nombre_anterior: Label
var _nombre_siguiente: Label
var _puntos: HBoxContainer
## La columna fija de apaisado táctil: un botón por sección.
var _barra: VBoxContainer
var _dedo := -1
var _apoyo := Vector2.ZERO
## De qué lado entra la sección que acaba de llegar: 1 por la derecha, -1 por la izquierda.
var _entrada := 0
var _transcurrido := 0.0


func _ready() -> void:
	visible = false
	_titulo.text = TEXTO_DEL_TITULO
	_volver.text = TEXTO_DE_VOLVER
	_volver.pressed.connect(cerrar)
	for titulo: String in _SECCIONES:
		_columnas.add_child(_columna(titulo))
	_armar_la_navegacion()
	set_process(false)
	_desplazador.gui_input.connect(_al_tocar)
	_columnas.sort_children.connect(_correr_la_entrada)
	LienzoDeManada.admitir_diseno_tactil(_marco)
	get_viewport().size_changed.connect(_ajustar_al_viewport)
	_ajustar_al_viewport()


## Lo que muestra al abrirse: los logros que leyó quien la abre, y las pistas del caso. Se pasa
## la misma instancia que el juego va actualizando: la pantalla la vuelve a leer al abrir.
func preparar(logros: Logros, caso: CasoDeInvestigacion) -> void:
	_logros = logros
	_caso = caso


func abrir() -> void:
	_pintar()
	_acomodar_las_entradas(get_viewport().get_visible_rect().size)
	visible = true
	_seccion = 0
	_terminar_la_entrada()
	_mostrar_la_seccion(_en_vertical)
	_lugar_de_la_lista = 0
	_desplazador.scroll_vertical = 0
	_volver.grab_focus(true)


func cerrar() -> void:
	if not visible:
		return
	visible = false
	cerrada.emit()


## Las entradas de una columna, en el orden en que se ven.
func entradas(columna: StringName) -> Array[BoxContainer]:
	var todas: Array[BoxContainer] = []
	for entrada: BoxContainer in _listas[columna].get_children():
		todas.append(entrada)
	return todas


func columnas() -> Array[StringName]:
	var nombres: Array[StringName] = []
	for columna: Control in _columnas.get_children():
		nombres.append(columna.name)
	return nombres


func marco() -> Control:
	return _marco


func seccion_actual() -> StringName:
	return StringName(_SECCIONES[_seccion])


func _input(evento: InputEvent) -> void:
	if not visible or not _en_vertical:
		return
	var sentido := 0
	if evento.is_action_pressed(&"ui_right"):
		sentido = 1
	elif evento.is_action_pressed(&"ui_left"):
		sentido = -1
	if sentido != 0:
		get_viewport().set_input_as_handled()
		_cambiar_de_seccion(sentido)


func _process(delta: float) -> void:
	_transcurrido += minf(delta, CabeceraConSolapa.PASO_MAXIMO)
	if _transcurrido >= PantallaDeInstrucciones.DURACION_DEL_DESLIZAMIENTO:
		_terminar_la_entrada()
	else:
		_correr_la_entrada()


func _unhandled_input(evento: InputEvent) -> void:
	if visible and evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		cerrar()


## Deslizar el dedo sobre la lista cambia de sección, igual que las flechas.
func _al_tocar(evento: InputEvent) -> void:
	if not _en_vertical or evento is not InputEventScreenTouch:
		return
	var toque := evento as InputEventScreenTouch
	if toque.pressed and _dedo == -1:
		_dedo = toque.index
		_apoyo = toque.position
	elif not toque.pressed and toque.index == _dedo:
		_dedo = -1
		if not toque.canceled:
			_cambiar_de_seccion(
				GestoDeDeslizamiento.sentido(
					toque.position - _apoyo, LienzoDelTelefono.LADO_TOCABLE
				)
			)


## `sentido` es hacia dónde se avanza: 1 pasa a la siguiente sección y -1 a la anterior.
func _cambiar_de_seccion(sentido: int) -> void:
	if sentido == 0 or not _en_vertical:
		return
	var cantidad := _SECCIONES.size()
	_seccion = (
		RuedaDeSecciones.siguiente(_seccion, cantidad)
		if sentido > 0
		else RuedaDeSecciones.anterior(_seccion, cantidad)
	)
	_entrar_a_la_seccion(sentido)


## Tocar una sección de la columna de la izquierda la hace entrar deslizándose, desde el lado en
## que está en la lista.
func _ir_a_la_seccion(indice: int) -> void:
	if indice == _seccion:
		return
	var sentido := signi(indice - _seccion)
	_seccion = indice
	_entrar_a_la_seccion(sentido)


## Muestra la sección actual y la desliza desde el costado `sentido`.
func _entrar_a_la_seccion(sentido: int) -> void:
	_terminar_la_entrada()
	_desplazador.scroll_vertical = 0
	_mostrar_la_seccion(true)
	_entrada = sentido
	_transcurrido = 0.0
	set_process(true)
	_correr_la_entrada()


## La sección que llega se desliza desde su costado con la curva de las instrucciones del jefe.
func _correr_la_entrada() -> void:
	if not is_processing():
		return
	var avance := PantallaDeInstrucciones.avance_del_resorte(
		_transcurrido / PantallaDeInstrucciones.DURACION_DEL_DESLIZAMIENTO
	)
	_columnas.get_child(_seccion).position.x = _entrada * _desplazador.size.x * (1.0 - avance)


func _terminar_la_entrada() -> void:
	set_process(false)
	for columna: Control in _columnas.get_children():
		columna.position.x = 0.0


## En vertical sólo se ve la sección actual; en apaisado, las tres.
func _mostrar_la_seccion(vertical: bool) -> void:
	for columna: Control in _columnas.get_children():
		columna.visible = not vertical or columna.name == _SECCIONES[_seccion]
	var cantidad := _SECCIONES.size()
	_nombre.text = _SECCIONES[_seccion]
	_nombre_anterior.text = _SECCIONES[RuedaDeSecciones.anterior(_seccion, cantidad)]
	_nombre_siguiente.text = _SECCIONES[RuedaDeSecciones.siguiente(_seccion, cantidad)]
	for indice: int in _puntos.get_child_count():
		(_puntos.get_child(indice) as Control).modulate.a = (
			1.0 if indice == _seccion else OPACIDAD_DE_UN_PUNTO_APAGADO
		)
		(_barra.get_child(indice) as Button).set_pressed_no_signal(indice == _seccion)


func _armar_la_navegacion() -> void:
	_fila = HBoxContainer.new()
	_fila.name = "Navegacion"
	_fila.add_theme_constant_override(&"separation", 0)
	_nombre = Label.new()
	_nombre.name = "Seccion"
	_nombre.theme_type_variation = &"TextoDelMenu"
	_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nombre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_anterior = _flecha("Anterior", FLECHA_IZQUIERDA, true, -1)
	_siguiente = _flecha("Siguiente", FLECHA_DERECHA, false, 1)
	_nombre_anterior = _anterior.get_node("Contenido/Nombre")
	_nombre_siguiente = _siguiente.get_node("Contenido/Nombre")
	_fila.add_child(_anterior)
	_fila.add_child(_nombre)
	_fila.add_child(_siguiente)
	_puntos = HBoxContainer.new()
	_puntos.name = "Puntos"
	_puntos.alignment = BoxContainer.ALIGNMENT_CENTER
	_puntos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_puntos.add_theme_constant_override(
		&"separation", int(SEPARACION_DE_LOS_PUNTOS - 2.0 * RADIO_DE_LOS_PUNTOS)
	)
	_marco.add_child(_fila)
	_marco.add_child(_puntos)
	_armar_la_barra()
	for flecha: Button in [_anterior, _siguiente]:
		(flecha.get_node("Contenido/Figura") as TextureRect).self_modulate = (
			_nombre.get_theme_color(&"font_color")
		)
	_armar_los_puntos()


## La columna fija de apaisado táctil: una sección por botón, y la que se ve queda apretada.
func _armar_la_barra() -> void:
	_barra = VBoxContainer.new()
	_barra.name = "Secciones"
	_barra.add_theme_constant_override(&"separation", int(LienzoDelTelefono.SEPARACION))
	var grupo := ButtonGroup.new()
	for indice: int in _SECCIONES.size():
		var boton := Button.new()
		boton.text = _SECCIONES[indice]
		boton.theme_type_variation = &"BotonDelMenu"
		boton.toggle_mode = true
		boton.button_group = grupo
		boton.pressed.connect(_ir_a_la_seccion.bind(indice))
		_barra.add_child(boton)
	_marco.add_child(_barra)


## Un botón con la flecha al costado y, del otro lado, el nombre de la sección a la que lleva.
func _flecha(nombre: String, imagen: Texture2D, a_la_izquierda: bool, sentido: int) -> Button:
	var boton := Button.new()
	boton.name = nombre
	boton.theme_type_variation = &"BotonDelMenu"
	boton.focus_mode = Control.FOCUS_NONE
	boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boton.custom_minimum_size.y = LienzoDelTelefono.LADO_TOCABLE
	boton.pressed.connect(_cambiar_de_seccion.bind(sentido))
	var contenido := HBoxContainer.new()
	contenido.name = "Contenido"
	contenido.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	contenido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contenido.alignment = BoxContainer.ALIGNMENT_CENTER
	var figura := TextureRect.new()
	figura.name = "Figura"
	figura.texture = imagen
	figura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	figura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	figura.custom_minimum_size = LADO_DE_LA_FLECHA
	figura.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var texto := Label.new()
	texto.name = "Nombre"
	texto.theme_type_variation = &"TextoDelMenu"
	texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	contenido.add_child(figura if a_la_izquierda else texto)
	contenido.add_child(texto if a_la_izquierda else figura)
	boton.add_child(contenido)
	return boton


## Un punto por sección: el de la que se ve queda opaco y los demás, apagados.
func _armar_los_puntos() -> void:
	var circulo := StyleBoxFlat.new()
	circulo.set_corner_radius_all(int(RADIO_DE_LOS_PUNTOS))
	circulo.bg_color = _nombre.get_theme_color(&"font_color")
	for _titulo_de_la_seccion: String in _SECCIONES:
		var punto := Panel.new()
		punto.name = "Punto"
		punto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		punto.custom_minimum_size = Vector2.ONE * 2.0 * RADIO_DE_LOS_PUNTOS
		punto.add_theme_stylebox_override(&"panel", circulo)
		_puntos.add_child(punto)


func _columna(titulo: String) -> VBoxContainer:
	var columna := VBoxContainer.new()
	columna.name = titulo
	columna.custom_minimum_size.x = ANCHO_DE_LA_COLUMNA
	var encabezado := Label.new()
	encabezado.text = titulo
	encabezado.theme_type_variation = &"TextoDelMenu"
	columna.add_child(encabezado)
	var desplazable := ScrollContainer.new()
	desplazable.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desplazable.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# En vertical el arrastre tiene que llegar a la lista de las tres columnas.
	desplazable.mouse_filter = Control.MOUSE_FILTER_PASS
	var lista := GridContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desplazable.add_child(lista)
	columna.add_child(desplazable)
	_listas[StringName(titulo)] = lista
	return columna


func _pintar() -> void:
	for lista: GridContainer in _listas.values():
		for entrada: Node in lista.get_children():
			lista.remove_child(entrada)
			entrada.free()
	if _caso != null:
		for pista: Pista in _caso.pistas.filter(func(p: Pista) -> bool: return p.deja_nota()):
			var descubierta := _logros.pista_descubierta(pista.identidad)
			_agregar(
				TEXTO_DE_LAS_PISTAS,
				descubierta,
				pista.foto,
				_caso.titulo_de_la_pista(pista.identidad)
			)
	for final: Partida.Final in Logros.finales():
		_agregar(
			TEXTO_DE_LOS_FINALES,
			_logros.final_alcanzado(final),
			_IMAGEN_DE_LOS_FINALES.get(final),
			Logros.nombre_del_final(final)
		)
	for logro: Logros.Logro in Logros.Logro.values():
		_agregar(
			TEXTO_DE_LOS_LOGROS,
			_logros.desbloqueado(logro),
			_IMAGEN_DE_LOS_LOGROS.get(logro),
			Logros.nombre(logro)
		)


func _agregar(columna: StringName, alcanzada: bool, imagen: Texture2D, nombre: String) -> void:
	var entrada := BoxContainer.new()
	entrada.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var figura := TextureRect.new()
	figura.texture = imagen if alcanzada else IMAGEN_BLOQUEADA
	figura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	figura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	figura.custom_minimum_size = Vector2.ONE * LADO_DE_LA_IMAGEN
	entrada.add_child(figura)
	var texto := Label.new()
	texto.text = nombre if alcanzada else TEXTO_BLOQUEADO
	texto.theme_type_variation = &"TextoDelMenu"
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	entrada.add_child(texto)
	_listas[columna].add_child(entrada)
	if not alcanzada or columna != TEXTO_DE_LAS_PISTAS:
		figura.self_modulate = texto.get_theme_color(&"font_color")


func _ajustar_al_viewport() -> void:
	var disponible := get_viewport().get_visible_rect().size
	var vertical := LienzoDelTelefono.con_diseno_tactil(disponible)
	if _en_vertical and not vertical:
		_lugar_de_la_lista = _desplazador.scroll_vertical
	MarcoDeMenu.ajustar(_marco, disponible)
	_en_apaisado = LienzoDelTelefono.es_apaisada_tactil(disponible)
	if _en_apaisado:
		_repartir_en_la_barra_lateral()
	_acomodar(disponible, vertical)
	if vertical and not _en_vertical:
		_volver_al_lugar()
	_en_vertical = vertical


## En apaisado táctil las secciones van en una columna a la izquierda, y el contenido ocupa el
## resto, dentro de los márgenes del marco, encima de «Volver», que queda abajo a la derecha.
func _repartir_en_la_barra_lateral() -> void:
	MarcoDeMenu.repartir_con_barra_lateral(_marco, _desplazador, _volver, INF, true)
	var izquierda := LienzoDelTelefono.MARGEN_DEL_CONTENIDO
	var alto := _SECCIONES.size() * LienzoDelTelefono.LADO_TOCABLE
	alto += (_SECCIONES.size() - 1) * LienzoDelTelefono.SEPARACION
	_barra.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_barra.offset_left = izquierda
	_barra.offset_top = _desplazador.offset_top
	_barra.offset_right = izquierda + LienzoDelTelefono.ANCHO_DE_LA_BARRA_LATERAL
	_barra.offset_bottom = _barra.offset_top + alto


## En vertical las columnas se apilan y dejan de desplazarse solas: se desplaza la lista entera.
func _acomodar(disponible: Vector2, vertical: bool) -> void:
	_columnas.vertical = vertical
	# En vertical la sección empieza arriba, pegada a la fila de las flechas.
	_columnas.alignment = (
		BoxContainer.ALIGNMENT_BEGIN if vertical else BoxContainer.ALIGNMENT_CENTER
	)
	var ancho := ANCHO_DE_LA_COLUMNA_VERTICAL if vertical else ANCHO_DE_LA_COLUMNA
	for columna: Control in _columnas.get_children():
		columna.custom_minimum_size.x = ancho
		var encabezado := columna.get_child(0) as Label
		encabezado.visible = not vertical
		LienzoDeManada.agrandar_al_tacto(
			encabezado, disponible, Vector2.ZERO, LienzoDelTelefono.LETRA_DE_TITULO
		)
		var desplazable := columna.get_child(1) as ScrollContainer
		desplazable.vertical_scroll_mode = (
			ScrollContainer.SCROLL_MODE_DISABLED if vertical else ScrollContainer.SCROLL_MODE_AUTO
		)
	_acomodar_las_entradas(disponible)
	_acomodar_la_navegacion(disponible, vertical)
	LienzoDeManada.agrandar_al_tacto(
		_volver,
		disponible,
		Vector2(0, LienzoDelTelefono.LADO_TOCABLE),
		LienzoDelTelefono.LETRA_DE_LECTURA
	)
	LienzoDeManada.agrandar_al_tacto(
		_titulo, disponible, Vector2.ZERO, LienzoDelTelefono.LETRA_DE_TITULO
	)


func _acomodar_la_navegacion(disponible: Vector2, vertical: bool) -> void:
	_mostrar_la_seccion(vertical)
	if not vertical:
		_terminar_la_entrada()
	_fila.visible = vertical and not _en_apaisado
	_puntos.visible = _fila.visible
	_barra.visible = _en_apaisado
	for boton: Button in _barra.get_children():
		LienzoDeManada.agrandar_al_tacto(
			boton,
			disponible,
			Vector2(0, LienzoDelTelefono.LADO_TOCABLE),
			LienzoDelTelefono.LETRA_DE_LECTURA
		)
	var ancho := _marco.size.x - _desplazador.offset_left + _desplazador.offset_right
	_fila.position = Vector2(_desplazador.offset_left, ARRIBA_DE_LA_FILA_VERTICAL)
	_fila.size = Vector2(ancho, LienzoDelTelefono.LADO_TOCABLE)
	_puntos.position = _fila.position + Vector2(0, _fila.size.y + LienzoDelTelefono.SEPARACION)
	_puntos.size = Vector2(_fila.size.x, 2.0 * RADIO_DE_LOS_PUNTOS)
	LienzoDeManada.agrandar_al_tacto(
		_nombre, disponible, Vector2.ZERO, LienzoDelTelefono.LETRA_DE_TITULO
	)
	for texto: Label in [_nombre_anterior, _nombre_siguiente]:
		LienzoDeManada.agrandar_al_tacto(
			texto, disponible, Vector2.ZERO, LienzoDelTelefono.LETRA_DE_LECTURA
		)


func _acomodar_las_entradas(disponible: Vector2) -> void:
	var vertical := LienzoDelTelefono.con_diseno_tactil(disponible)
	var lado := LADO_DE_LA_IMAGEN_VERTICAL if vertical else LADO_DE_LA_IMAGEN
	var ancho := ANCHO_DE_LA_COLUMNA_VERTICAL
	var columnas := 1
	# Una foto entera, con su nombre debajo, entra en lo que se ve de la lista.
	var alto_de_la_lista := _marco.size.y + _desplazador.offset_bottom - _desplazador.offset_top
	var alto_de_la_foto := maxf(0.0, alto_de_la_lista - LienzoDelTelefono.LADO_TOCABLE)
	if _en_apaisado:
		var libre := _ancho_de_la_lista()
		columnas = LienzoDelTelefono.columnas_de_la_grilla(libre)
		ancho = (libre - (columnas - 1) * LienzoDelTelefono.SEPARACION) / columnas
	for lista: GridContainer in _listas.values():
		lista.columns = columnas
		if vertical:
			lista.add_theme_constant_override(&"v_separation", SEPARACION_DE_LAS_ENTRADAS_VERTICAL)
			lista.add_theme_constant_override(&"h_separation", int(LienzoDelTelefono.SEPARACION))
		else:
			lista.remove_theme_constant_override(&"v_separation")
			lista.remove_theme_constant_override(&"h_separation")
		for entrada: BoxContainer in lista.get_children():
			var imagen := entrada.get_child(0) as TextureRect
			var de_pistas := lista == _listas[TEXTO_DE_LAS_PISTAS]
			var tarjeta := _en_apaisado and de_pistas
			var foto := (
				tarjeta
				or (
					vertical
					and de_pistas
					and imagen.texture != IMAGEN_BLOQUEADA
					and imagen.texture != null
				)
			)
			entrada.vertical = foto
			# En una tablet la foto queda al medio de una columna ancha: su leyenda la sigue.
			(entrada.get_child(1) as Label).horizontal_alignment = (
				HORIZONTAL_ALIGNMENT_CENTER if foto else HORIZONTAL_ALIGNMENT_LEFT
			)
			if tarjeta:
				var alto_tarjeta := minf(
					ancho / PROPORCION_DE_LA_TARJETA,
					minf(alto_de_la_foto, ALTO_MAXIMO_DE_LA_TARJETA)
				)
				imagen.custom_minimum_size = Vector2(0, alto_tarjeta)
			elif foto:
				var proporcion := imagen.texture.get_size().aspect()
				imagen.custom_minimum_size = Vector2(0, ancho / proporcion)
			else:
				imagen.custom_minimum_size = Vector2.ONE * lado
			LienzoDeManada.agrandar_al_tacto(
				entrada.get_child(1) as Label,
				disponible,
				Vector2.ZERO,
				LienzoDelTelefono.LETRA_DE_LECTURA
			)


## Lo que mide de ancho la lista en apaisado táctil, sin la barra de desplazamiento.
func _ancho_de_la_lista() -> float:
	var barra := _desplazador.get_v_scroll_bar().get_combined_minimum_size().x
	return _marco.size.x + _desplazador.offset_right - _desplazador.offset_left - barra


## La lista tarda dos cuadros en medir sus entradas: antes, el lugar se recorta.
func _volver_al_lugar() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	await get_tree().process_frame
	_desplazador.scroll_vertical = _lugar_de_la_lista
