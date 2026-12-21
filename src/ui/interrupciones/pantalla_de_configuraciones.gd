## Configuraciones: una barra por preferencia, con su − y su +, el idioma, los controles y el
## modo de entrada.
## Dibuja lo que contesta `Preferencias` y avisa cada gesto que cambió un valor. No escribe ni
## aplica nada: eso lo cablea quien la abre.
##
## En apaisado táctil las filas se reparten en dos o tres columnas, con el nombre a la izquierda de
## sus controles, para que entren sin desplazarse; si no entran, quedan en una columna con el
## nombre arriba y se desplazan con el dedo. «Volver» queda abajo a la derecha.
##
## Corre también con el árbol en pausa: se abre desde el menú de pausa. Esc la cierra; en la
## pausa lo atiende primero el control de la pausa, que la cierra sin reanudar. Con la pantalla de
## controles abierta, Esc cierra primero ésa.
class_name PantallaDeConfiguraciones
extends CanvasLayer

## Una vez por gesto que cambia un valor, con una copia: quien la recibe puede guardarla.
signal preferencias_cambiadas(preferencias: Preferencias)
signal preferencias_confirmadas(preferencias: Preferencias)
## Una asignación de controles cambió algo. Va aparte de `preferencias_cambiadas`: ésa recalcula
## el volumen, el brillo y las letras de lo ya dibujado, y reasignar no toca nada de eso.
signal controles_cambiados(preferencias: Preferencias)
signal cerrada

const TEXTO_DEL_TITULO := "/ CONFIGURACIONES:"
const TEXTO_DE_MENOS := "−"
const TEXTO_DE_MAS := "+"
const TEXTO_ANTERIOR := "<"
const TEXTO_SIGUIENTE := ">"
const TEXTO_DE_LENGUAJE := "LENGUAJE"
const TEXTO_DE_VOLVER := "VOLVER"
const TEXTO_DE_CONTROLES := "CONTROLES"
const TEXTO_DE_AJUSTAR := "AJUSTAR"
const TEXTO_DE_ENTRADA := "ENTRADA"
const MODOS_DE_ENTRADA: Dictionary[ModoDeEntrada.Modo, String] = {
	ModoDeEntrada.Modo.AUTOMATICO: "AUTOMÁTICO",
	ModoDeEntrada.Modo.TACTIL: "TÁCTIL",
	ModoDeEntrada.Modo.TECLADO_Y_MOUSE: "TECLADO Y MOUSE",
}
const IDIOMAS: Array[String] = ["ESPAÑOL"]
const TEXTOS: Dictionary[Preferencias.Campo, String] = {
	Preferencias.Campo.EFECTOS: "EFECTOS",
	Preferencias.Campo.MUSICA: "MÚSICA",
	Preferencias.Campo.BRILLO: "BRILLO",
	Preferencias.Campo.SENSIBILIDAD: "SENSIBILIDAD",
	Preferencias.Campo.TEXTOS: "TEXTOS",
}

## Medidas del lienzo de 1920 × 1080: el nombre de cada fila y el ancho de cada botón. El alto,
## la letra y los márgenes son los de los botones del menú de inicio.
const ANCHO_DEL_NOMBRE := 420.0
const ANCHO_DEL_BOTON := 72.0
## Cuánto hay que inclinar un eje del joystick para que cuente como una entrada: en reposo no.
const INCLINACION_QUE_CUENTA := 0.5

## En vertical el nombre ocupa su renglón: con esto menos que el ancho del marco, que en una tablet
## supera el del lienzo, no entra ningún control a su lado.
const MARGEN_DEL_NOMBRE_VERTICAL := 180.0
## Separación horizontal entre columnas en apaisado táctil: el doble que entre controles.
const SEPARACION_DE_COLUMNAS_APAISADA := 48.0

@export var _marco: Control
@export var _titulo: Label
@export var _desplazador: ScrollContainer
@export var _filas: VBoxContainer
@export var _volver: Button
@export var _controles: PantallaDeControles

var _preferencias := Preferencias.new()
var _barras: Dictionary[Preferencias.Campo, HSlider] = {}
var _primer_boton: Control
var _ajustar_controles: Button
var _modo_de_entrada: Label
var _entrada_anterior: Button
var _entrada_siguiente: Button
var _con_el_joystick: bool = false
var _en_vertical: bool = false
var _en_apaisado: bool = false
## Dónde estaba la lista en vertical: en apaisado entra entera y ese lugar se pierde.
var _lugar_de_la_lista: int = 0
## Las filas van en una grilla: una columna en vertical y en escritorio, y dos o tres en apaisado
## táctil.
var _grilla: GridContainer
## Lo que dicen los valores de las filas con flechas: en columnas angostas parten sus palabras.
var _valores: Array[Label] = []
var _separacion_de_las_filas: int = 0
var _separacion_de_la_fila: int = 0
var _columnas: int = 1
var _aviso_de_carga: AvisoDeCargaDeEntrada
var _contenido_oculto_por_carga := false
var _esperando_ocultar_por_carga := false
var _foco_previo: Control


func _enter_tree() -> void:
	DetectorDeModoDeEntrada.suscribir_carga(_al_cambiar_la_carga)
	if _desplazador != null:
		_sincronizar_vista_de_carga(DetectorDeModoDeEntrada.cargando(), true)


func _exit_tree() -> void:
	DetectorDeModoDeEntrada.desuscribir_carga(_al_cambiar_la_carga)
	_restaurar_vista_de_carga(false)


func _ready() -> void:
	visible = false
	set_process(false)
	_titulo.text = TEXTO_DEL_TITULO
	_volver.text = TEXTO_DE_VOLVER
	_volver.pressed.connect(cerrar)
	_separacion_de_las_filas = _filas.get_theme_constant(&"separation")
	_separacion_de_la_fila = _filas.get_theme_constant(&"separation", &"FilaDeConfiguraciones")
	_grilla = GridContainer.new()
	_grilla.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_filas.add_child(_grilla)
	for campo: Preferencias.Campo in Preferencias.CAMPOS:
		_grilla.add_child(_fila_de(campo))
	_grilla.add_child(_fila_del_lenguaje())
	_grilla.add_child(_fila_de_los_controles())
	_grilla.add_child(_fila_de_la_entrada())
	_controles.controles_cambiados.connect(_al_cambiar_los_controles)
	_controles.cerrada.connect(_al_cerrar_los_controles)
	_filas.minimum_size_changed.connect(_centrar_el_bloque)
	LienzoDeManada.admitir_diseno_tactil(_marco)
	get_viewport().size_changed.connect(_ajustar_al_viewport)
	_ajustar_al_viewport()
	_aviso_de_carga = AvisoDeCargaDeEntrada.new()
	add_child(_aviso_de_carga)
	visibility_changed.connect(_al_cambiar_visibilidad)
	_sincronizar_vista_de_carga(DetectorDeModoDeEntrada.cargando())


## Los valores que muestra al abrirse. Quien la abre los leyó del disco.
func preparar(preferencias: Preferencias) -> void:
	_preferencias = preferencias.copia()
	_controles.preparar(_preferencias.controles())
	_pintar()


func abrir() -> void:
	_pintar()
	_restaurar_vista_de_carga(false)
	_lugar_de_la_lista = 0
	_desplazador.scroll_vertical = 0
	var cargando := DetectorDeModoDeEntrada.cargando()
	if cargando:
		_foco_previo = _primer_boton
	visible = true
	if cargando:
		_sincronizar_vista_de_carga(true, true)
	else:
		_primer_boton.grab_focus(true)


## Con los controles abiertos, cierra ésos y vuelve acá: Esc y la pausa dan un paso atrás.
func cerrar() -> void:
	if not visible:
		return
	if _controles.visible:
		_controles.retroceder()
		return
	visible = false
	_restaurar_vista_de_carga(false)
	preferencias_confirmadas.emit(_preferencias.copia())
	cerrada.emit()


func filas() -> Array[Container]:
	var todas: Array[Container] = []
	for fila: Container in _grilla.get_children():
		todas.append(fila)
	return todas


func marco() -> Control:
	return _marco


func aviso_de_carga() -> AvisoDeCargaDeEntrada:
	return _aviso_de_carga


## Anota el último dispositivo que usó el jugador: el joystick con un botón o un eje inclinado, el
## teclado y el mouse con una tecla, un clic o un movimiento. Con él se abre la pantalla de
## controles, en la pestaña que corresponde.
func anotar_el_dispositivo(evento: InputEvent) -> void:
	if evento is InputEventJoypadButton:
		_con_el_joystick = true
	elif evento is InputEventJoypadMotion:
		var eje := evento as InputEventJoypadMotion
		if absf(eje.axis_value) >= INCLINACION_QUE_CUENTA:
			_con_el_joystick = true
	elif (
		evento is InputEventKey
		or evento is InputEventMouseButton
		or evento is InputEventMouseMotion
	):
		_con_el_joystick = false


func _input(evento: InputEvent) -> void:
	anotar_el_dispositivo(evento)


func _unhandled_input(evento: InputEvent) -> void:
	if visible and ControlDePausa.es_volver(evento):
		get_viewport().set_input_as_handled()
		cerrar()


func _fila_de(campo: Preferencias.Campo) -> Container:
	var fila := _fila_con_nombre(TEXTOS[campo])
	var menos := _boton(TEXTO_DE_MENOS)
	var barra := HSlider.new()
	var mas := _boton(TEXTO_DE_MAS)
	barra.min_value = Preferencias.minimo(campo)
	barra.max_value = Preferencias.maximo(campo)
	barra.step = Preferencias.paso(campo)
	barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# Las piezas de la barra son de píxeles: filtradas, las puntas se ven borroneadas.
	barra.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	menos.pressed.connect(_restar.bind(campo))
	mas.pressed.connect(_sumar.bind(campo))
	barra.value_changed.connect(_arrastrar.bind(campo))
	_barras[campo] = barra
	fila.add_child(menos)
	fila.add_child(barra)
	fila.add_child(mas)
	# Con el joystick se elige la barra: la izquierda y la derecha mueven un paso. Los botones − y +
	# siguen siendo del clic.
	menos.focus_mode = Control.FOCUS_NONE
	mas.focus_mode = Control.FOCUS_NONE
	if _primer_boton == null:
		_primer_boton = barra
	return fila


## Con un solo idioma no hay a cuál pasar, y las flechas quedan deshabilitadas.
func _fila_del_lenguaje() -> Container:
	var anterior := _boton(TEXTO_ANTERIOR)
	var siguiente := _boton(TEXTO_SIGUIENTE)
	anterior.disabled = IDIOMAS.size() < 2
	siguiente.disabled = anterior.disabled
	var idioma := Label.new()
	idioma.text = IDIOMAS[0]
	return _fila_con_flechas(TEXTO_DE_LENGUAJE, anterior, idioma, siguiente)


## El texto del modo y si las flechas se habilitan lo pone `_pintar_la_entrada`.
func _fila_de_la_entrada() -> Container:
	_entrada_anterior = _boton(TEXTO_ANTERIOR)
	_entrada_siguiente = _boton(TEXTO_SIGUIENTE)
	_entrada_anterior.pressed.connect(_cambiar_la_entrada.bind(-1))
	_entrada_siguiente.pressed.connect(_cambiar_la_entrada.bind(1))
	_modo_de_entrada = Label.new()
	return _fila_con_flechas(
		TEXTO_DE_ENTRADA, _entrada_anterior, _modo_de_entrada, _entrada_siguiente
	)


## Un valor entre un < y un >, como las barras entre su − y su +.
func _fila_con_flechas(
	texto: String, anterior: Button, valor: Label, siguiente: Button
) -> Container:
	var fila := _fila_con_nombre(texto)
	valor.theme_type_variation = &"TextoDelMenu"
	valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	valor.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	valor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_valores.append(valor)
	_sin_costados(anterior)
	_sin_costados(siguiente)
	fila.add_child(anterior)
	fila.add_child(valor)
	fila.add_child(siguiente)
	return fila


func _fila_de_los_controles() -> Container:
	var fila := _fila_con_nombre(TEXTO_DE_CONTROLES)
	_ajustar_controles = _boton(TEXTO_DE_AJUSTAR)
	_ajustar_controles.custom_minimum_size.x = 0.0
	_ajustar_controles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ajustar_controles.pressed.connect(_abrir_los_controles)
	_sin_costados(_ajustar_controles)
	fila.add_child(_ajustar_controles)
	return fila


## Los controles reemplazan a Configuraciones mientras están abiertos, sobre la misma vista de
## fondo. La capa va encima de ésta: una capa hija no hereda el orden de la madre.
func _abrir_los_controles() -> void:
	_marco.hide()
	_controles.layer = layer + 1
	_controles.abrir(_con_el_joystick)
	_sincronizar_vista_de_carga(DetectorDeModoDeEntrada.cargando())


func _al_cerrar_los_controles() -> void:
	_marco.show()
	if DetectorDeModoDeEntrada.cargando():
		_foco_previo = _ajustar_controles
		_sincronizar_vista_de_carga(true, true)
		return
	_sincronizar_vista_de_carga(false)
	_ajustar_controles.grab_focus(true)


func _al_cambiar_los_controles(asignacion: AsignacionDeControles) -> void:
	_preferencias.poner_controles(asignacion)
	controles_cambiados.emit(_preferencias.copia())


## En una fila sin + ni −, la izquierda y la derecha no hacen nada: tampoco llevan el foco a otra
## fila.
static func _sin_costados(control: Control) -> void:
	control.focus_neighbor_left = NodePath(".")
	control.focus_neighbor_right = NodePath(".")


## La fila parte en renglones lo que no le entra: en vertical, el nombre queda arriba.
func _fila_con_nombre(texto: String) -> Container:
	var fila := HFlowContainer.new()
	fila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_theme_constant_override(&"h_separation", _separacion_de_la_fila)
	var nombre := Label.new()
	nombre.text = texto
	nombre.theme_type_variation = &"TextoDelMenu"
	nombre.custom_minimum_size.x = ANCHO_DEL_NOMBRE
	nombre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fila.add_child(nombre)
	return fila


func _boton(texto: String) -> Button:
	var boton := Button.new()
	boton.text = texto
	boton.custom_minimum_size.x = ANCHO_DEL_BOTON
	boton.theme_type_variation = &"BotonDelMenu"
	# El arrastre que empieza sobre un botón tiene que llegar a la lista.
	boton.mouse_filter = Control.MOUSE_FILTER_PASS
	return boton


func _sumar(campo: Preferencias.Campo) -> void:
	_avisar_si(_preferencias.sumar(campo))


func _restar(campo: Preferencias.Campo) -> void:
	_avisar_si(_preferencias.restar(campo))


func _cambiar_la_entrada(pasos: int) -> void:
	if not DetectorDeModoDeEntrada.cambio_de_entrada_habilitado():
		return
	if DetectorDeModoDeEntrada.cargando():
		return
	var modo := ModoDeEntrada.siguiente(_preferencias.modo_de_entrada(), pasos)
	_preferencias.poner_modo_de_entrada(modo)
	_avisar_si(true)


## La barra cae en el paso más cercano: el que contesta el dominio, no el que dejó el mouse.
func _arrastrar(arrastrado: float, campo: Preferencias.Campo) -> void:
	var antes := _preferencias.valor(campo)
	var ahora := _preferencias.poner(campo, arrastrado)
	_barras[campo].set_value_no_signal(ahora)
	_avisar_si(not is_equal_approx(antes, ahora))


func _avisar_si(cambio: bool) -> void:
	_pintar()
	if cambio:
		preferencias_cambiadas.emit(_preferencias.copia())


func _pintar() -> void:
	for campo: Preferencias.Campo in _barras:
		_barras[campo].set_value_no_signal(_preferencias.valor(campo))
	_pintar_la_entrada()


func _pintar_la_entrada() -> void:
	var habilitado := DetectorDeModoDeEntrada.cambio_de_entrada_habilitado()
	_entrada_anterior.disabled = not habilitado
	_entrada_siguiente.disabled = not habilitado
	var modo := (
		_preferencias.modo_de_entrada()
		if habilitado
		else (
			ModoDeEntrada.Modo.TACTIL
			if DetectorDeModoDeEntrada.tactil_activo()
			else ModoDeEntrada.Modo.TECLADO_Y_MOUSE
		)
	)
	_modo_de_entrada.text = MODOS_DE_ENTRADA[modo]


func _al_cambiar_la_carga(activa: bool) -> void:
	_sincronizar_vista_de_carga(activa, false)


func _al_cambiar_visibilidad() -> void:
	_sincronizar_vista_de_carga(DetectorDeModoDeEntrada.cargando(), true)


func _en_configuraciones() -> bool:
	return visible and (_controles == null or not _controles.visible)


func _process(_delta: float) -> void:
	if not DetectorDeModoDeEntrada.cargando() or not _en_configuraciones():
		_esperando_ocultar_por_carga = false
		set_process(false)
		return
	if not _esperando_ocultar_por_carga:
		set_process(false)
		return
	if DetectorDeModoDeEntrada.hay_entrada_apoyada():
		return
	_aplicar_ocultamiento_por_carga()


func _sincronizar_vista_de_carga(activa: bool, ocultar_ya: bool = false) -> void:
	if activa and _en_configuraciones():
		if _aviso_de_carga != null and _desplazador != null:
			_aviso_de_carga.configurar_fondo(true, _desplazador.get_global_rect())
		if _contenido_oculto_por_carga:
			return
		if ocultar_ya:
			_aplicar_ocultamiento_por_carga()
		else:
			_esperando_ocultar_por_carga = true
			set_process(true)
		return
	_restaurar_vista_de_carga(true)


func _aplicar_ocultamiento_por_carga() -> void:
	_esperando_ocultar_por_carga = false
	set_process(false)
	_guardar_foco_si_corresponde()
	_contenido_oculto_por_carga = true
	if _desplazador != null:
		_desplazador.visible = false
	if _volver != null:
		_volver.disabled = true
	if _aviso_de_carga != null and _desplazador != null:
		_aviso_de_carga.configurar_fondo(true, _desplazador.get_global_rect())


func _restaurar_vista_de_carga(restaurar_foco: bool = true) -> void:
	var debe_restaurar_foco := (
		restaurar_foco and (_contenido_oculto_por_carga or _foco_previo != null)
	)
	var candidato := _foco_previo
	_esperando_ocultar_por_carga = false
	set_process(false)
	_contenido_oculto_por_carga = false
	_foco_previo = null
	if _desplazador != null:
		_desplazador.visible = true
	if _volver != null:
		_volver.disabled = false
	if _aviso_de_carga != null:
		_aviso_de_carga.configurar_fondo(false)
	if debe_restaurar_foco and is_inside_tree() and _en_configuraciones():
		var destino := _resolver_foco_al_restaurar(candidato)
		if destino != null:
			destino.grab_focus(true)


func _guardar_foco_si_corresponde() -> void:
	if not is_inside_tree():
		return
	var viewport := get_viewport()
	if viewport == null:
		return
	var actual := viewport.gui_get_focus_owner()
	if _es_foco_valido(actual):
		_foco_previo = actual


func _resolver_foco_al_restaurar(candidato: Control) -> Control:
	if _es_foco_valido(candidato):
		return candidato
	if _es_foco_valido(_primer_boton):
		return _primer_boton
	return null


func _es_foco_valido(control: Control) -> bool:
	if control == null or not is_instance_valid(control):
		return false
	if not control.is_inside_tree() or not control.is_visible_in_tree():
		return false
	if control.focus_mode == Control.FOCUS_NONE:
		return false
	if _marco == null or not _marco.is_ancestor_of(control):
		return false
	if control is BaseButton and (control as BaseButton).disabled:
		return false
	return true


func _ajustar_al_viewport() -> void:
	var oculto := _contenido_oculto_por_carga
	if oculto:
		_desplazador.visible = true
	var disponible := get_viewport().get_visible_rect().size
	var vertical := LienzoDelTelefono.con_diseno_tactil(disponible)
	if _en_vertical and not vertical:
		_lugar_de_la_lista = _desplazador.scroll_vertical
	MarcoDeMenu.ajustar(_marco, disponible)
	_en_apaisado = LienzoDelTelefono.es_apaisada_tactil(disponible)
	_columnas = 1
	if _en_apaisado:
		_columnas = _columnas_que_entran(disponible, vertical)
		_repartir_la_lista()
	_pintar_la_entrada()
	_acomodar(disponible, vertical)
	_centrar_el_bloque()
	if vertical and not _en_vertical:
		_volver_al_lugar()
	_en_vertical = vertical
	if oculto:
		_desplazador.visible = false
		if _aviso_de_carga != null:
			_aviso_de_carga.configurar_fondo(true, _desplazador.get_global_rect())


func _acomodar(disponible: Vector2, vertical: bool) -> void:
	_grilla.columns = _columnas
	# En columnas la grilla mide lo que suman sus celdas, y deja libre el borde de la derecha.
	_grilla.size_flags_horizontal = (
		Control.SIZE_SHRINK_BEGIN if _columnas > 1 else Control.SIZE_EXPAND_FILL
	)
	_grilla.add_theme_constant_override(
		&"v_separation", int(LienzoDelTelefono.SEPARACION) if vertical else _separacion_de_las_filas
	)
	_grilla.add_theme_constant_override(
		&"h_separation",
		int(SEPARACION_DE_COLUMNAS_APAISADA) if _columnas > 1 else int(LienzoDelTelefono.SEPARACION)
	)
	_filas.alignment = (
		BoxContainer.ALIGNMENT_BEGIN
		if (_en_apaisado and _columnas == 1)
		else BoxContainer.ALIGNMENT_CENTER
	)
	var letra := LienzoDelTelefono.LETRA_DE_LECTURA
	var tocable := Vector2.ONE * LienzoDelTelefono.LADO_TOCABLE
	var tamano_del_nombre := Vector2(_marco.size.x - MARGEN_DEL_NOMBRE_VERTICAL, 0)
	var ancho_libre := 0.0
	if _en_apaisado:
		var barra := _desplazador.get_v_scroll_bar().get_combined_minimum_size().x
		tamano_del_nombre.x = _desplazador.offset_right - _desplazador.offset_left
		tamano_del_nombre.x += _marco.size.x - barra
		# La lista recorta en píxeles enteros: sin un borde libre a la derecha, el último botón
		# pierde el suyo.
		var borde := float(LienzoDelTelefono.borde_en(_marco.scale.x))
		ancho_libre = tamano_del_nombre.x - borde
	if _columnas > 1:
		tamano_del_nombre.x = 0.0
	for valor: Label in _valores:
		valor.autowrap_mode = (
			TextServer.AUTOWRAP_WORD_SMART if _columnas > 1 else TextServer.AUTOWRAP_OFF
		)
	var todas := filas()
	for fila: Container in todas:
		fila.custom_minimum_size.x = 0.0
		# En una celda angosta los controles de la fila van más juntos.
		fila.add_theme_constant_override(
			&"h_separation",
			int(LienzoDelTelefono.SEPARACION / 3.0) if _columnas > 1 else _separacion_de_la_fila
		)
		var nombre := fila.get_child(0) as Label
		LienzoDeManada.agrandar_al_tacto(nombre, disponible, tamano_del_nombre, letra)
		for hijo: Control in fila.get_children().slice(1):
			var tamano := Vector2.ZERO if hijo is Label else tocable
			LienzoDeManada.agrandar_al_tacto(hijo, disponible, tamano, letra)
	if _columnas > 1:
		_alinear_columnas(todas, ancho_libre)
	LienzoDeManada.agrandar_al_tacto(_volver, disponible, Vector2(0, tocable.y), letra)
	LienzoDeManada.agrandar_al_tacto(
		_titulo, disponible, Vector2.ZERO, LienzoDelTelefono.LETRA_DE_TITULO
	)


## Alinea los controles de cada columna en el mismo borde izquierdo y reparte el ancho restante en
## partes iguales para que todas las barras midan lo mismo.
func _alinear_columnas(todas: Array[Container], ancho_libre: float) -> void:
	var nombres_por_columna: Array[float] = []
	nombres_por_columna.resize(_columnas)
	nombres_por_columna.fill(0.0)
	for indice: int in todas.size():
		var col := indice % _columnas
		var nombre := todas[indice].get_child(0) as Label
		nombres_por_columna[col] = maxf(
			nombres_por_columna[col], nombre.get_combined_minimum_size().x
		)
	var total_nombres := 0.0
	for ancho: float in nombres_por_columna:
		total_nombres += ancho
	var separaciones := (_columnas - 1) * SEPARACION_DE_COLUMNAS_APAISADA
	var ancho_de_controles := (ancho_libre - separaciones - total_nombres) / _columnas
	for indice: int in todas.size():
		var col := indice % _columnas
		var fila := todas[indice]
		var nombre := fila.get_child(0) as Label
		nombre.custom_minimum_size.x = nombres_por_columna[col]
		fila.custom_minimum_size.x = nombres_por_columna[col] + ancho_de_controles


## La lista, con `_columnas`: siempre termina encima de «Volver», que vive en la solapa del pie.
func _repartir_la_lista() -> void:
	var ancho_de_la_lista := INF if _columnas > 1 else LienzoDelTelefono.ANCHO_DE_LECTURA
	MarcoDeMenu.repartir_con_barra_lateral(
		_marco, _desplazador, _volver, ancho_de_la_lista, true, false
	)


## En apaisado táctil, cuántas columnas hacen falta para que las filas entren sin desplazarse, con
## «Volver» abajo a la derecha. Cada fila se mide con el ancho de su celda, que parte sus controles
## en renglones. Una sola, con el nombre arriba, si no entran en tres.
func _columnas_que_entran(disponible: Vector2, vertical: bool) -> int:
	for columnas: int in range(
		LienzoDelTelefono.COLUMNAS_MINIMAS, LienzoDelTelefono.COLUMNAS_MAXIMAS + 1
	):
		_columnas = columnas
		_repartir_la_lista()
		_acomodar(disponible, vertical)
		var alto := _marco.size.y + _desplazador.offset_bottom - _desplazador.offset_top
		var entran := LienzoDelTelefono.columnas_que_entran(
			_grilla.get_child_count(), _alto_de_la_fila_mas_alta(), alto, 0.0
		)
		if entran == columnas:
			return columnas
	return 1


## Lo que mide la fila más alta con su celda ya puesta. Mientras la pantalla está oculta los
## contenedores no acomodan a sus hijos: el reparto en renglones se calcula con lo que miden.
func _alto_de_la_fila_mas_alta() -> float:
	var mas_alta := 0.0
	for fila: Container in filas():
		mas_alta = maxf(mas_alta, _alto_en_renglones(fila, fila.custom_minimum_size.x))
	return mas_alta


## Lo que mide `fila` en `ancho`: sus hijos van en un renglón hasta que el siguiente no entra.
func _alto_en_renglones(fila: Container, ancho: float) -> float:
	var entre_controles := float(fila.get_theme_constant(&"h_separation"))
	var entre_renglones := float(fila.get_theme_constant(&"v_separation"))
	var alto := 0.0
	var largo := 0.0
	var del_renglon := 0.0
	for hijo: Control in fila.get_children():
		var minimo := _minimo_de(hijo)
		if del_renglon > 0.0 and largo + entre_controles + minimo.x > ancho:
			alto += del_renglon + entre_renglones
			largo = 0.0
			del_renglon = 0.0
		largo += minimo.x if del_renglon == 0.0 else entre_controles + minimo.x
		del_renglon = maxf(del_renglon, minimo.y)
	return alto + del_renglon


## Lo que pide `hijo`. El alto de un texto que parte sus palabras depende del ancho que le toque:
## acá cuenta como un renglón, y comparte el suyo con los botones de la fila.
func _minimo_de(hijo: Control) -> Vector2:
	var minimo := hijo.get_combined_minimum_size()
	var texto := hijo as Label
	if texto != null and texto.autowrap_mode != TextServer.AUTOWRAP_OFF:
		var letra := texto.get_theme_font_size(&"font_size")
		minimo.y = texto.get_theme_font(&"font").get_height(letra)
	return minimo


## En vertical, el título, las filas y «Volver» son un bloque centrado.
func _centrar_el_bloque() -> void:
	if _en_apaisado:
		return
	MarcoDeMenu.compactar(_marco, get_viewport().get_visible_rect().size)


## La lista tarda dos cuadros en medir sus filas: antes, el lugar se recorta.
func _volver_al_lugar() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	await get_tree().process_frame
	_desplazador.scroll_vertical = _lugar_de_la_lista
