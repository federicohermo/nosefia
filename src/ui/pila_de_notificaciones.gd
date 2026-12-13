class_name PilaDeNotificaciones
extends CanvasLayer

## Entró o salió algún cartel. Una sola vez por cuadro, aunque entren o salgan varios, y nunca al
## vaciar la pila de golpe.
signal cartel_entrado
signal cartel_salido

const TEXTOS := {
	Notificaciones.Tipo.CLIENTE: "¡HAY UN CLIENTE!",
	Notificaciones.Tipo.LECTURA_FALLIDA: "NO SE PUDO LEER",
	Notificaciones.Tipo.CLIENTE_CANSADO: "EL CLIENTE SE CANSÓ DE ESPERAR.",
	Notificaciones.Tipo.CIERRE_PROXIMO: "QUEDA POCO TIEMPO PARA QUE\nSE TERMINE LA JORNADA.",
	Notificaciones.Tipo.PISTA: "Nueva pista desbloqueada",
	Notificaciones.Tipo.TAREAS_TERMINADAS: "YA PODÉS RETIRARTE\nPOR LA PUERTA PRINCIPAL.",
	Notificaciones.Tipo.CLIENTE_CANSADO_CON_PRODUCTOS:
	"EL CLIENTE SE CANSÓ DE ESPERAR Y DEJÓ LOS PRODUCTOS.",
}
const TITULOS := {
	Notificaciones.Tipo.CIERRE_PROXIMO: "¡HORA DE CIERRE!",
	Notificaciones.Tipo.TAREAS_TERMINADAS: "¡TAREAS COMPLETADAS!",
}
const PREFIJO_DEL_LOGRO := "NUEVO LOGRO: "
const SIMBOLO_DEL_CLIENTE := preload("res://assets/ui/manada/notificacion_cliente.svg")
const SIMBOLO_DE_LA_SALIDA := preload("res://assets/ui/manada/notificacion_salida.svg")
const SIMBOLOS := {
	Notificaciones.Tipo.CLIENTE: SIMBOLO_DEL_CLIENTE,
	Notificaciones.Tipo.LECTURA_FALLIDA: preload("res://assets/ui/manada/notificacion_lectura.svg"),
	Notificaciones.Tipo.CLIENTE_CANSADO: SIMBOLO_DE_LA_SALIDA,
	Notificaciones.Tipo.CIERRE_PROXIMO: preload("res://assets/ui/manada/notificacion_cierre.svg"),
	Notificaciones.Tipo.PISTA: preload("res://assets/ui/manada/notificacion_pista.svg"),
	Notificaciones.Tipo.TAREAS_TERMINADAS:
	preload("res://assets/ui/manada/notificacion_tareas_completadas.svg"),
	Notificaciones.Tipo.CLIENTE_CANSADO_CON_PRODUCTOS: SIMBOLO_DE_LA_SALIDA,
	Notificaciones.Tipo.LOGRO: preload("res://assets/ui/manada/notificacion_logro.svg"),
}
const ESCALA_DEL_CARTEL := 0.4
const PROPORCION_DEL_TITULO := 32.0 / 56.0
const DURACION_DE_ENTRADA := 0.2
const DURACION_DE_SALIDA := 0.2
const CURVA_DE_ENTRADA := 0.3
const CURVA_DE_SALIDA := 3.0
const VELOCIDAD_DE_ACOMODO := 18.0
const UMBRAL_DE_ACOMODO := 0.5
const SEPARACION_DEL_SIMBOLO := 22
## Entre la pila y el borde de la pantalla.
const MARGEN := 24.0
## Lo que ocupan arriba los botones táctiles de las esquinas, como parte del lado corto de la
## pantalla: el más alto termina a 88 puntos de 430, más el aire.
const FRANJA_DE_LAS_ESQUINAS := 96.0 / 430.0
const GRUPO := &"pila_de_notificaciones"
## Lo que en vertical empieza debajo de la pila: cuando la pila cambia de alto, se acomoda de nuevo.
const GRUPO_DE_ABAJO := &"debajo_de_los_avisos"
const METODO_DE_ABAJO := &"_al_cambiar_los_avisos"


class AvisoEnPantalla:
	extends RefCounted

	var cartel: PanelContainer
	var entrada := 0.0
	var desvio_y := 0.0
	var y_en_la_pila := NAN
	var salida := 0.0
	var x_de_partida := 0.0
	var recorrido := 0.0

	func _init(nodo: PanelContainer) -> void:
		cartel = nodo


@export var _marco: Control
@export var _pila: VBoxContainer
@export var _estilo: StyleBoxFlat

var _estado := Notificaciones.new()
## Cada aviso por su clave: un logro es un aviso por logro, no uno por tipo.
var _dibujadas: Array[int] = []
var _activos: Dictionary[int, AvisoEnPantalla] = {}
var _saliendo: Array[AvisoEnPantalla] = []
var _entro := false
var _salio := false
var _avisando := false
var _tactil := false
## Los márgenes de arriba y de los costados que trae la escena.
var _arriba := 0.0
var _costados := Vector2.ZERO
## El margen de arriba que piden los controles táctiles.
var _pedido := 0.0
## Lo que mide en el marco un cartel de un renglón: lo menos que la pila reserva.
var _un_renglon := 0.0
var _pie_avisado := NAN


func _ready() -> void:
	add_to_group(GRUPO)
	_arriba = _marco.offset_top
	_costados = Vector2(_marco.offset_left, _marco.offset_right)
	get_viewport().size_changed.connect(_ajustar_al_viewport)
	_pila.sort_children.connect(_desplazar_carteles)
	_ajustar_al_viewport()


func _process(delta: float) -> void:
	if DetectorDeModoDeEntrada.tactil_activo() != _tactil:
		_ajustar_al_viewport()
	_animar(delta)
	_estado.avanzar(delta)
	_pintar()
	_avisar_el_pie()


## Hasta dónde baja la pila en `pantalla`, en sus píxeles. Sin una pila en esa pantalla, cero.
static func pie_en(pantalla: Vector2) -> float:
	var hasta := 0.0
	var arbol := Engine.get_main_loop() as SceneTree
	for pila: PilaDeNotificaciones in arbol.get_nodes_in_group(GRUPO):
		if pila.get_viewport().get_visible_rect().size == pantalla:
			hasta = maxf(hasta, pila.pie())
	return hasta


## Hasta dónde baja lo que la pila ocupa, en píxeles de la pantalla: los carteles a la vista y los
## que salen, y nunca menos que un cartel de un renglón.
func pie() -> float:
	var caja := _pila.get_global_rect()
	var renglon := _un_renglon * _pila.get_global_transform().get_scale().y
	var hasta := caja.position.y + maxf(caja.size.y, renglon)
	for aviso: AvisoEnPantalla in _saliendo:
		hasta = maxf(hasta, aviso.cartel.get_global_rect().end.y)
	return hasta


## En vertical lo de abajo empieza al pie de la pila: si cambió, se acomoda.
func _avisar_el_pie() -> void:
	var pantalla := get_viewport().get_visible_rect().size
	if pantalla.x >= pantalla.y:
		return
	var hasta := pie()
	if is_equal_approx(hasta, _pie_avisado):
		return
	_pie_avisado = hasta
	get_tree().call_group(GRUPO_DE_ABAJO, METODO_DE_ABAJO)


## La pila empieza a `margen` píxeles del borde de arriba, o más abajo si la escena o las
## esquinas lo piden. En modo táctil, arriba está el botón del celular.
func bajar(margen: float) -> void:
	_pedido = margen
	_ubicar()


func subir() -> void:
	_pedido = 0.0
	_ubicar()


func avisar_llegada(comprador: Comprador) -> void:
	_estado.llego(comprador)
	_pintar()


func avisar_salida(comprador: Comprador, dejo_productos := false) -> void:
	_estado.se_fue(comprador, dejo_productos)
	_pintar()


func iniciar_conversacion(comprador: Comprador) -> void:
	_estado.atendido(comprador)
	_pintar()


func avisar_lectura_rechazada(motivo: GeneradorDeTickets.Resultado) -> void:
	_estado.lectura_rechazada(motivo)
	_pintar()


func avisar_pista() -> void:
	_estado.pista_anotada()
	_pintar()


func avisar_logro(logro: Logros.Logro) -> void:
	_estado.logro_desbloqueado(logro)
	_pintar()


func actualizar_salida(disponible: bool) -> void:
	_estado.actualizar_salida(disponible)
	_pintar()


func actualizar_computadora(abierta: bool) -> void:
	_estado.actualizar_computadora(abierta)
	_pintar()


func actualizar_tiempo(restante: float) -> void:
	_estado.actualizar_tiempo(restante)
	_pintar()


func vaciar() -> void:
	_estado.vaciar()
	_pintar(false)
	for aviso in _saliendo:
		aviso.cartel.free()
	_saliendo.clear()


func _pintar(con_aviso_de_salida := true) -> void:
	var actuales := _estado.avisos()
	if actuales == _dibujadas:
		return
	var salio := false
	for clave: int in _activos.keys():
		if not actuales.has(clave):
			_despedir(clave)
			salio = true
	var entro := false
	for indice in actuales.size():
		var clave := actuales[indice]
		if not _activos.has(clave):
			var aviso := AvisoEnPantalla.new(_cartel(clave))
			if get_tree().paused:
				aviso.entrada = 1.0
			_activos[clave] = aviso
			_pila.add_child(aviso.cartel)
			_partir_el_texto(aviso.cartel)
			entro = true
		_pila.move_child(_activos[clave].cartel, indice)
	_dibujadas = actuales
	_salio = _salio or (salio and con_aviso_de_salida)
	_entro = _entro or entro
	if (_entro or _salio) and not _avisando:
		_avisando = true
		_avisar_al_final_del_cuadro.call_deferred()


## Junta lo que entró y salió en el cuadro: varios carteles seguidos suenan una sola vez.
func _avisar_al_final_del_cuadro() -> void:
	_avisando = false
	var salio := _salio
	var entro := _entro
	_salio = false
	_entro = false
	if salio:
		cartel_salido.emit()
	if entro:
		cartel_entrado.emit()


func _despedir(clave: int) -> void:
	var aviso := _activos[clave]
	_activos.erase(clave)
	var cartel := aviso.cartel
	aviso.recorrido = _recorrido_hasta_el_borde(cartel)
	var posicion := cartel.position + _pila.position
	_pila.remove_child(cartel)
	_marco.add_child(cartel)
	cartel.position = posicion
	aviso.x_de_partida = posicion.x
	_saliendo.append(aviso)


func _animar(delta: float) -> void:
	var en_movimiento := false
	for aviso: AvisoEnPantalla in _activos.values():
		if aviso.entrada < 1.0:
			aviso.entrada = minf(aviso.entrada + delta / DURACION_DE_ENTRADA, 1.0)
			en_movimiento = true
		if aviso.desvio_y != 0.0:
			aviso.desvio_y = lerpf(aviso.desvio_y, 0.0, 1.0 - exp(-VELOCIDAD_DE_ACOMODO * delta))
			if absf(aviso.desvio_y) < UMBRAL_DE_ACOMODO:
				aviso.desvio_y = 0.0
			en_movimiento = true
	if en_movimiento:
		_pila.queue_sort()
	for aviso: AvisoEnPantalla in _saliendo.duplicate():
		aviso.salida = minf(aviso.salida + delta / DURACION_DE_SALIDA, 1.0)
		aviso.cartel.position.x = (
			aviso.x_de_partida + aviso.recorrido * ease(aviso.salida, CURVA_DE_SALIDA)
		)
		if aviso.salida >= 1.0:
			_saliendo.erase(aviso)
			aviso.cartel.free()


func _desplazar_carteles() -> void:
	for aviso: AvisoEnPantalla in _activos.values():
		var cartel := aviso.cartel
		var falta_entrar := 1.0 - ease(aviso.entrada, CURVA_DE_ENTRADA)
		cartel.position.x += _recorrido_hasta_el_borde(cartel) * falta_entrar
		if not is_nan(aviso.y_en_la_pila):
			aviso.desvio_y += aviso.y_en_la_pila - cartel.position.y
		aviso.y_en_la_pila = cartel.position.y
		cartel.position.y += aviso.desvio_y


func _recorrido_hasta_el_borde(cartel: Control) -> float:
	var borde := get_viewport().get_visible_rect().size.x
	return (borde - cartel.get_global_rect().position.x) / _marco.scale.x


func _cartel(clave: int) -> PanelContainer:
	var tipo := Notificaciones.tipo_de(clave)
	var cartel := PanelContainer.new()
	cartel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cartel.size_flags_horizontal = Control.SIZE_SHRINK_END
	cartel.add_theme_stylebox_override("panel", _estilo)
	var fila := HBoxContainer.new()
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_theme_constant_override("separation", SEPARACION_DEL_SIMBOLO)
	cartel.add_child(fila)
	var simbolo := TextureRect.new()
	simbolo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	simbolo.texture = SIMBOLOS[tipo]
	simbolo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	simbolo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	simbolo.custom_minimum_size = simbolo.texture.get_size() * ESCALA_DEL_CARTEL
	fila.add_child(simbolo)
	var texto := _etiqueta(_texto_de(clave))
	if TITULOS.has(tipo):
		var titulo := _etiqueta(TITULOS[tipo])
		titulo.name = &"Titulo"
		titulo.add_theme_font_size_override(
			"font_size", roundi(_marco.get_theme_default_font_size() * PROPORCION_DEL_TITULO)
		)
		var columna := VBoxContainer.new()
		columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
		columna.add_theme_constant_override("separation", 0)
		columna.add_child(titulo)
		columna.add_child(texto)
		fila.add_child(columna)
	else:
		fila.add_child(texto)
	return cartel


func _texto_de(clave: int) -> String:
	if Notificaciones.tipo_de(clave) == Notificaciones.Tipo.LOGRO:
		return PREFIJO_DEL_LOGRO + Logros.nombre(Notificaciones.logro_de(clave)).to_upper()
	return TEXTOS[Notificaciones.tipo_de(clave)]


func _etiqueta(contenido: String) -> Label:
	var etiqueta := Label.new()
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	etiqueta.text = contenido
	etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	etiqueta.add_theme_color_override("font_color", Color("04060c"))
	return etiqueta


func _ajustar_al_viewport() -> void:
	var disponible := get_viewport().get_visible_rect().size
	var referencia := LienzoDeManada.tamano_del_diseno(disponible)
	var factor := minf(disponible.x / referencia.x, disponible.y / referencia.y)
	_marco.scale = Vector2.ONE * factor
	_tactil = DetectorDeModoDeEntrada.tactil_activo()
	_ubicar()
	_medir_un_renglon()
	for aviso: AvisoEnPantalla in _activos.values():
		_partir_el_texto(aviso.cartel)


## El único que escribe dónde empieza la pila. Va adentro del área segura y, en vertical o con
## los botones táctiles, baja por debajo de las esquinas. En apaisado con los botones táctiles
## sube a la franja de arriba, a la izquierda del celular: debajo está el contenido de los puestos.
func _ubicar() -> void:
	var disponible := get_viewport().get_visible_rect().size
	var vertical := LienzoDeManada.tamano_del_diseno(disponible) == LienzoDeManada.TAMANO_VERTICAL
	if _en_la_franja():
		var zona := ControlesTactiles.zona_de_los_avisos(disponible)
		_marco.offset_right = zona.end.x - disponible.x
		_marco.offset_left = _marco.offset_right - (_costados.y - _costados.x)
		_marco.position.y = zona.position.y
		return
	var segura := LienzoDeManada.area_segura(disponible)
	var esquinas := 0.0
	if _tactil or vertical:
		esquinas = FRANJA_DE_LAS_ESQUINAS * minf(disponible.x, disponible.y)
	var corrido := disponible.x - segura.end.x
	_marco.offset_left = _costados.x - corrido
	_marco.offset_right = _costados.y - corrido
	_marco.position.y = maxf(
		segura.position.y + _arriba, maxf(_pedido, segura.position.y + esquinas)
	)


## Arma un cartel de un renglón, lo mide como se vería y lo saca en el acto.
func _medir_un_renglon() -> void:
	var molde := _cartel(Notificaciones.Tipo.CLIENTE)
	_marco.add_child(molde)
	_partir_el_texto(molde)
	_un_renglon = molde.get_combined_minimum_size().y
	_marco.remove_child(molde)
	molde.free()


func _en_la_franja() -> bool:
	var disponible := get_viewport().get_visible_rect().size
	return _tactil and disponible.x >= disponible.y


## En vertical o en la franja, el texto que no entra a lo ancho sigue en otro renglón.
func _partir_el_texto(cartel: PanelContainer) -> void:
	var disponible := get_viewport().get_visible_rect().size
	var vertical := LienzoDeManada.tamano_del_diseno(disponible) == LienzoDeManada.TAMANO_VERTICAL
	var simbolo := cartel.get_child(0).get_child(0) as Control
	var ancho := LienzoDeManada.area_segura(disponible).size.x - 2.0 * MARGEN
	if _en_la_franja():
		ancho = ControlesTactiles.zona_de_los_avisos(disponible).size.x
	var libre := ancho / _marco.scale.x - _estilo.get_minimum_size().x
	libre -= simbolo.custom_minimum_size.x + SEPARACION_DEL_SIMBOLO
	for etiqueta: Label in cartel.find_children("*", "Label", true, false):
		if vertical:
			etiqueta.add_theme_font_size_override(
				"font_size", 50 if etiqueta.name == &"Titulo" else 48
			)
		elif etiqueta.name == &"Titulo":
			etiqueta.add_theme_font_size_override(
				"font_size", roundi(_marco.get_theme_default_font_size() * PROPORCION_DEL_TITULO)
			)
		else:
			etiqueta.remove_theme_font_size_override("font_size")
		etiqueta.autowrap_mode = TextServer.AUTOWRAP_OFF
		etiqueta.custom_minimum_size.x = 0.0
		if (vertical or _en_la_franja()) and etiqueta.get_minimum_size().x > libre:
			etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			etiqueta.custom_minimum_size.x = libre
