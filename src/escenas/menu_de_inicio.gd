## El menú de inicio: dibuja las opciones que contesta el dominio y entra al almacén.
extends Control

const ESCENA_DEL_ALMACEN := "res://src/escenas/almacen.tscn"
const PANTALLA_DE_CARGA := preload("res://src/ui/interrupciones/pantalla_de_carga.tscn")
## Por encima de todas las capas del almacén: se lo arma detrás de la pantalla de carga.
const CAPA_DE_LA_CARGA := 10
## La barra se reparte entre leer el almacén y calentar sus shaders. Lo que ya se leyó mientras
## el menú estaba abierto no ocupa barra. Calentar es lo que tarda: ~12 s de 19 en la web.
const PARTE_DE_LA_LECTURA := 0.15
const DURACION_DEL_FUNDIDO := 0.3
## En segundos: la barra termina de llenarse antes de entrar, desde donde haya quedado.
const LLENADO_FINAL := 0.35
## Un cuadro trabado no saltea el llenado: dura también al menos estos cuadros.
const CUADROS_DEL_LLENADO := 10
## En segundos: la barra llena se ve antes de pasar a la partida.
const BARRA_LLENA := 0.3
const TEMA := preload("res://assets/audio/MUS_MenuPrincipal.ogg")
## A 0 dB tapaba todo lo demás de la intro.
const VOLUMEN_DEL_TEMA_DB := -8.0

const TEXTOS: Dictionary[MenuDeInicio.Opcion, String] = {
	MenuDeInicio.Opcion.NUEVO_JUEGO: "NUEVO JUEGO",
	MenuDeInicio.Opcion.CONTINUAR: "CONTINUAR",
	MenuDeInicio.Opcion.CONFIGURACIONES: MenuDePausa.TEXTO_DE_CONFIGURACIONES,
	MenuDeInicio.Opcion.LOGROS: MenuDePausa.TEXTO_DE_LOGROS,
	MenuDeInicio.Opcion.SALIR: "SALIR",
	MenuDeInicio.Opcion.SESION: "",
}

const TEXTO_DEL_AVISO := "HAY CAMBIOS SIN SUBIR A LA NUBE"

const ANCHO_DEL_BOTON_APAISADO := 427.0
## En vertical el título, el aviso, las opciones, la fila y el pie del marco van uno abajo del
## otro, y la columna entera queda centrada en el área segura. Píxeles del lienzo.
const AIRE_BAJO_EL_TITULO := 72.0
const AIRE_SOBRE_LA_FILA := 20.0
const AIRE_SOBRE_EL_PIE := 40.0
const ALTO_DEL_AVISO_VERTICAL := 150.0
const ALTO_DEL_PIE_VERTICAL := 38.0

## El frame de Figma pone estas dos en una fila debajo de la columna.
const EN_LA_FILA: Array[MenuDeInicio.Opcion] = [
	MenuDeInicio.Opcion.CONFIGURACIONES,
	MenuDeInicio.Opcion.SALIR,
]

@export var _opciones: VBoxContainer
@export var _pedidos: PedidosDelMenu
@export var _marco: Control
@export var _fila: BoxContainer
@export var _configuraciones: PantallaDeConfiguraciones
@export var _logros_pantalla: PantallaDeLogros
@export var _cuenta_pantalla: PantallaDeCuenta

## Un test la prende antes de entrar al árbol para ver las opciones que sólo tiene la web.
var _menu_de_la_web := OS.has_feature("web")
var _guardado := Guardado.new()
var _menu: MenuDeInicio
var _nube: TraductorDeLaNube
var _aviso: Label
## El almacén cargó mientras la nube se comparaba: se lo calienta cuando termine.
var _calentamiento_diferido := false
var _ajuste: AjusteDePreferencias
var _botones: Dictionary[MenuDeInicio.Opcion, Button] = {}
var _grilla: GridContainer

var _carga: CargaEnSegundoPlano
var _pantalla: PantallaDeCarga
var _almacen: PackedScene
var _espera: EsperaDeLaCarga
var _calentamiento: CalentamientoDeShaders
var _calentamiento_en_el_menu: CalentamientoDeShaders
var _copia: Node3D
var _capas_de_la_copia: Array[CanvasLayer] = []
var _siempre_de_la_copia: Array[Node] = []
var _copia_leyo_un_guardado := false
var _copia_con_las_preferencias := true
## Cuántos logros leyó la copia: la nube puede unir más después de armarla.
var _logros_de_la_copia := 0
var _nuevo_juego: bool = false
var _fundiendo: bool = false
var _fundido: ColorRect
var _musica: AudioStreamPlayer
var _inicio_del_fundido: int = 0
var _lectura_inicial := 0.0
var _parte_de_la_lectura := PARTE_DE_LA_LECTURA
var _inicio_de_la_barra: int = 0
var _cuadro_de_la_barra: int = 0
var _ahora: Callable = Time.get_ticks_usec


func _notification(que: int) -> void:
	if que == NOTIFICATION_RESIZED:
		_acomodar()


## Las preferencias se aplican antes que nada: el menú no suena ni se dibuja con las de fábrica.
func _ready() -> void:
	_ajuste = AjusteDePreferencias.new()
	add_child(_ajuste)
	_configuraciones.preparar(_ajuste.cargar_y_aplicar())
	_configuraciones.preferencias_cambiadas.connect(_ajuste.previsualizar)
	_configuraciones.preferencias_confirmadas.connect(_ajuste.cambiar)
	_configuraciones.controles_cambiados.connect(_ajuste.previsualizar)
	_configuraciones.preferencias_cambiadas.connect(
		func(_nuevas: Preferencias) -> void: _copia_con_las_preferencias = false
	)
	_configuraciones.controles_cambiados.connect(
		func(_nuevas: Preferencias) -> void: _copia_con_las_preferencias = false
	)
	_configuraciones.cerrada.connect(_al_cerrar_las_configuraciones)
	var caso := CasoDeInvestigacion.de_la_partida()
	var prueba := PartidaDePrueba.desde_busqueda(ArranqueDePrueba.busqueda_de_la_pagina())
	if prueba != null and prueba.con_zona_segura:
		ZonaSeguraSimulada.mostrar_en(get_tree())
	_logros_pantalla.preparar(
		ArranqueDePrueba.logros_a_mostrar(prueba, ArchivoDeLogros.new().cargar(), caso), caso
	)
	_logros_pantalla.cerrada.connect(_al_cerrar_los_logros)
	_cuenta_pantalla.cerrada.connect(_al_cerrar_la_cuenta)
	_sonar_el_tema()
	# Antes de preguntar si hay guardado: la partida de prueba de la URL lo reemplaza.
	ArranqueDePrueba.escribir_el_guardado(prueba, _guardado)
	_preparar_la_nube(prueba)
	var menu := MenuDeInicio.new(_menu_de_la_web, _guardado.hay_guardado())
	_menu = menu
	menu.hay_sesion = _nube.hay_sesion()
	menu.hay_cambios_pendientes = _nube.hay_pendiente()
	# Con cuenta, la nube se compara con el dispositivo antes de empezar o seguir una partida.
	menu.sincronizando = _nube.hay_sesion()
	_pedidos.preparar(menu, _guardado, _nube)
	for opcion: MenuDeInicio.Opcion in menu.opciones():
		var boton := Button.new()
		boton.pressed.connect(_pedidos.elegir.bind(opcion))
		boton.theme_type_variation = &"BotonDelMenu"
		_botones[opcion] = boton
		if opcion in EN_LA_FILA:
			boton.custom_minimum_size.x = ANCHO_DEL_BOTON_APAISADO
			_fila.add_child(boton)
		else:
			_opciones.add_child(boton)
	_aviso = _aviso_de_pendientes()
	_pintar_los_botones()
	LienzoDeManada.admitir_diseno_tactil(_marco)
	get_viewport().size_changed.connect(_acomodar)
	_acomodar()
	# El menú arranca con un botón elegido: con joystick no hay otro modo de empezar.
	FocoDeLaInterfaz.en_el_primero.bind(_marco).call_deferred()
	_pedidos.nuevo_juego_pedido.connect(empezar_partida_nueva)
	_pedidos.continuar_pedido.connect(entrar_al_almacen)
	_pedidos.configuraciones_pedida.connect(_abrir_las_configuraciones)
	_pedidos.logros_pedida.connect(_abrir_los_logros)
	_pedidos.sesion_pedida.connect(_abrir_la_cuenta)
	# Se crean acá y no al declararlos: una instancia que nunca entra al árbol los dejaría
	# colgados.
	_carga = CargaEnSegundoPlano.new()
	_pantalla = PANTALLA_DE_CARGA.instantiate()
	_calentamiento = CalentamientoDeShaders.new()
	var capa := CanvasLayer.new()
	capa.layer = CAPA_DE_LA_CARGA
	capa.add_child(_pantalla)
	_fundido = ColorRect.new()
	_fundido.color = Color.BLACK
	_fundido.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa.add_child(_fundido)
	_fundido.hide()
	add_child(_carga)
	add_child(capa)
	add_child(_calentamiento)
	_calentamiento.avanzo.connect(_pintar_el_calentamiento.bind(_calentamiento))
	_carga.lista.connect(_al_cargar_el_almacen)
	_carga.fallo.connect(_al_fallar_la_carga)
	_carga.pedir(ESCENA_DEL_ALMACEN)
	print("[carga] menú visible")
	_nube.al_abrir_el_juego()


## El traductor de la nube y la cuenta: sólo la web tiene cuenta, y el arranque de prueba de la
## URL no sube ni baja nada.
func _preparar_la_nube(prueba: PartidaDePrueba) -> void:
	var transporte := TransporteDeLaNube.new()
	add_child(transporte)
	_nube = TraductorDeLaNube.new()
	add_child(_nube)
	_nube.preparar(
		transporte,
		ArchivoDeSesion.new(),
		_guardado,
		ArchivoDeLogros.new(),
		OS.has_feature("web") and prueba == null
	)
	_cuenta_pantalla.conflicto_resuelto.connect(_nube.resolver_el_conflicto)
	_nube.conflicto_planteado.connect(_al_plantear_el_conflicto)
	_nube.sesion_iniciada.connect(_al_iniciar_la_sesion)
	_nube.sesion_cerrada.connect(_al_cambiar_la_cuenta)
	_nube.cuenta_borrada.connect(_al_cambiar_la_cuenta)
	_nube.sincronizado.connect(_al_sincronizar)
	_nube.sincronizacion_fallida.connect(_al_fallar_la_sincronizacion)
	_cuenta_pantalla.codigo_pedido.connect(_nube.pedir_el_codigo)
	_cuenta_pantalla.ingreso_pedido.connect(_nube.iniciar_sesion)
	_cuenta_pantalla.cierre_de_sesion_pedido.connect(_nube.cerrar_sesion)
	_cuenta_pantalla.borrado_de_cuenta_pedido.connect(_nube.borrar_la_cuenta)
	_nube.codigo_enviado.connect(_cuenta_pantalla.codigo_enviado)
	_nube.sesion_rechazada.connect(_cuenta_pantalla.sesion_rechazada)
	_nube.sesion_iniciada.connect(_cuenta_pantalla.sesion_iniciada)
	_nube.sesion_cerrada.connect(_cuenta_pantalla.sesion_cerrada)
	_nube.cuenta_borrada.connect(_cuenta_pantalla.cuenta_borrada)
	_nube.sincronizado.connect(_cuenta_pantalla.sincronizado)
	_nube.sincronizacion_fallida.connect(_cuenta_pantalla.sincronizacion_fallida)


func _aviso_de_pendientes() -> Label:
	var aviso := Label.new()
	aviso.text = TEXTO_DEL_AVISO
	aviso.theme_type_variation = &"TextoDelMenu"
	aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_marco.add_child(aviso)
	aviso.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	aviso.offset_left = 104.0
	aviso.offset_right = -104.0
	aviso.offset_top = -180.0
	aviso.offset_bottom = -130.0
	aviso.set_meta(&"anclas_verticales", Vector4(0, 0, 1, 0))
	aviso.set_meta(&"margenes_verticales", Vector4(44, 0, -44, ALTO_DEL_AVISO_VERTICAL))
	return aviso


## El lienzo vertical apila las opciones en el orden de siempre.
func _acomodar() -> void:
	MarcoDeMenu.ajustar(_marco, size, false)
	var vertical := LienzoDelTelefono.con_diseno_tactil(size)
	var apaisado := LienzoDelTelefono.es_apaisada_tactil(size)
	_repartir_opciones_en_grilla(apaisado)
	_opciones.alignment = (
		BoxContainer.ALIGNMENT_END if vertical else BoxContainer.ALIGNMENT_CENTER
	)
	_fila.vertical = vertical and not apaisado
	_fila.alignment = (
		BoxContainer.ALIGNMENT_BEGIN
		if (vertical and not apaisado)
		else BoxContainer.ALIGNMENT_CENTER
	)
	var letra := LienzoDelTelefono.LETRA_DE_LECTURA
	for opcion: MenuDeInicio.Opcion in _botones:
		var boton := _botones[opcion]
		LienzoDeManada.agrandar_al_tacto(
			boton, size, Vector2(0, LienzoDelTelefono.LADO_TOCABLE), letra
		)
		boton.size_flags_horizontal = (Control.SIZE_EXPAND_FILL if apaisado else Control.SIZE_FILL)
	if _aviso != null:
		LienzoDeManada.agrandar_al_tacto(_aviso, size, Vector2.ZERO, letra)
	if vertical:
		_apilar_en_vertical()
		if apaisado:
			_disponer_en_dos_columnas()
		else:
			MarcoDeMenu.centrar_la_columna(_marco)


## En apaisado táctil las opciones principales van en una grilla de dos columnas dentro de
## `_opciones`; en escritorio y vertical vuelven a ser hijas directas de la columna.
func _repartir_opciones_en_grilla(en_grilla: bool) -> void:
	if _grilla == null:
		if not en_grilla:
			return
		_grilla = GridContainer.new()
		_grilla.columns = 2
		_grilla.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_grilla.add_theme_constant_override(&"h_separation", int(LienzoDelTelefono.SEPARACION))
		_grilla.add_theme_constant_override(&"v_separation", int(LienzoDelTelefono.SEPARACION))
		_opciones.add_child(_grilla)
	var enfocado := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var destino: Control = _grilla if en_grilla else _opciones
	for opcion: MenuDeInicio.Opcion in _botones:
		if opcion in EN_LA_FILA:
			continue
		var boton := _botones[opcion]
		if boton.get_parent() != destino:
			boton.reparent(destino, false)
	_grilla.visible = en_grilla
	if enfocado is Button and enfocado in _botones.values():
		enfocado.grab_focus()


## Cada bloque empieza donde termina el anterior, con lo que mide su contenido.
func _apilar_en_vertical() -> void:
	var y := (_marco.get_node("Titulo") as Control).offset_bottom + AIRE_BAJO_EL_TITULO
	var bloques: Array[Control] = [_opciones, _fila]
	if _aviso != null and _aviso.visible:
		bloques.push_front(_aviso)
	for bloque: Control in bloques:
		if bloque == _fila:
			y += AIRE_SOBRE_LA_FILA
		var alto := maxf(
			bloque.offset_bottom - bloque.offset_top, bloque.get_combined_minimum_size().y
		)
		bloque.offset_top = y
		bloque.offset_bottom = y + alto
		y += alto
	var pie := _marco.get_node("BarraInferior") as Control
	pie.offset_top = y + AIRE_SOBRE_EL_PIE
	pie.offset_bottom = pie.offset_top + ALTO_DEL_PIE_VERTICAL


## En apaisado táctil el título queda a la izquierda y los botones en dos columnas a la derecha,
## centrados dentro del marco con aire entre sí y respecto de las barras superior e inferior.
func _disponer_en_dos_columnas() -> void:
	var barra_superior := _marco.get_node("BarraSuperior") as Control
	var pie := _marco.get_node("BarraInferior") as Control
	pie.anchor_top = 1.0
	pie.anchor_bottom = 1.0
	pie.offset_top = -ALTO_DEL_PIE_VERTICAL
	pie.offset_bottom = 0.0
	var tope_interior := barra_superior.offset_bottom
	var piso_interior := _marco.size.y - ALTO_DEL_PIE_VERTICAL
	var alto_interior := piso_interior - tope_interior
	var separacion := LienzoDelTelefono.SEPARACION
	var margen := LienzoDelTelefono.MARGEN_DEL_CONTENIDO
	var corte := _marco.size.x * 0.44
	var titulo := _marco.get_node("Titulo") as Control
	var alto_del_titulo := titulo.offset_bottom - titulo.offset_top
	titulo.anchor_left = 0.0
	titulo.anchor_right = 0.0
	titulo.offset_left = margen
	titulo.offset_right = corte - separacion
	titulo.offset_top = tope_interior + (alto_interior - alto_del_titulo) / 2.0
	titulo.offset_bottom = titulo.offset_top + alto_del_titulo
	var libre_derecha := _marco.size.x - corte - separacion - margen
	var ancho_derecha := minf(libre_derecha, LienzoDelTelefono.ANCHO_DE_LECTURA)
	var izquierda_botones := corte + separacion + (libre_derecha - ancho_derecha) / 2.0
	var bloques: Array[Control] = [_opciones, _fila]
	if _aviso != null and _aviso.visible:
		bloques.push_front(_aviso)
	var y := 0.0
	for indice: int in bloques.size():
		var bloque := bloques[indice]
		var alto := bloque.get_combined_minimum_size().y
		if indice > 0:
			y += separacion
		bloque.anchor_left = 0.0
		bloque.anchor_right = 0.0
		bloque.offset_left = izquierda_botones
		bloque.offset_right = izquierda_botones + ancho_derecha
		bloque.offset_top = y
		bloque.offset_bottom = y + alto
		y += alto
	var corrimiento := tope_interior + (alto_interior - y) / 2.0
	for bloque: Control in bloques:
		bloque.offset_top += corrimiento
		bloque.offset_bottom += corrimiento


## Los botones muestran lo que contesta el menú: el texto de la sesión, qué está habilitado, y el
## aviso de lo que falta subir.
func _pintar_los_botones() -> void:
	for opcion: MenuDeInicio.Opcion in _botones:
		var boton := _botones[opcion]
		boton.text = (
			_menu.texto_de_la_sesion() if opcion == MenuDeInicio.Opcion.SESION else TEXTOS[opcion]
		)
		boton.disabled = not _menu.habilitada(opcion)
	var con_aviso := _menu.muestra_el_aviso()
	if _aviso.visible != con_aviso:
		_aviso.visible = con_aviso
		_acomodar()


func _al_iniciar_la_sesion(_email: String) -> void:
	_menu.hay_sesion = true
	_menu.sincronizando = true
	_pintar_los_botones()


func _al_cambiar_la_cuenta() -> void:
	# Sin sesión no queda nada que comparar.
	_terminar_de_sincronizar()


## La pregunta es un paso de la pantalla de la cuenta. Si estaba cerrada se abre sola, y lo que el
## jugador tuviera abierto se cierra: las dos pantallas se dibujarían encimadas.
func _al_plantear_el_conflicto(jornada_local: int, jornada_de_la_nube: int) -> void:
	var desde_el_menu := not _cuenta_pantalla.visible
	_logros_pantalla.cerrar()
	# Con los controles abiertos, cada cierre da un solo paso atrás.
	while _configuraciones.visible:
		_configuraciones.cerrar()
	_marco.hide()
	_cuenta_pantalla.preguntar_conflicto(jornada_local, jornada_de_la_nube, desde_el_menu)


## La nube pudo bajar o borrar la partida del dispositivo: lo que el menú dice y lo que lee el
## almacén de abajo se ponen al día.
func _al_sincronizar() -> void:
	var cambio_lo_local := (
		_nube.ultima_accion == SincronizacionDeLaNube.Accion.BAJAR
		or _nube.ultima_accion == SincronizacionDeLaNube.Accion.BORRAR_LO_LOCAL
	)
	if cambio_lo_local and _copia != null:
		# La copia leyó otra partida: entrar la descarta y arma un almacén nuevo.
		_copia_con_las_preferencias = false
	_terminar_de_sincronizar()


func _al_fallar_la_sincronizacion() -> void:
	_terminar_de_sincronizar()


func _terminar_de_sincronizar() -> void:
	# También una sincronización que falló pudo dejar logros unidos en el dispositivo.
	var logros := ArchivoDeLogros.new().cargar()
	_logros_pantalla.preparar(logros, CasoDeInvestigacion.de_la_partida())
	if _copia != null and logros.cantidad() != _logros_de_la_copia:
		_copia_con_las_preferencias = false
	_menu.hay_guardado = _guardado.hay_guardado()
	_menu.sincronizando = false
	_menu.hay_sesion = _nube.hay_sesion()
	_menu.hay_cambios_pendientes = _nube.hay_pendiente()
	_pintar_los_botones()
	# El almacén de abajo se calienta después de comparar: lee la partida que quedó.
	if _calentamiento_diferido:
		_calentamiento_diferido = false
		_calentar_debajo_del_menu()


## Una sola voz para todo el menú y la carga: abrir configuraciones o reintentar no la tocan.
## Como los bucles del local, suena como stream también en la web.
func _sonar_el_tema() -> void:
	_musica = AudioStreamPlayer.new()
	_musica.name = "Musica"
	_musica.stream = TEMA
	_musica.volume_db = VOLUMEN_DEL_TEMA_DB
	_musica.bus = EntradaSonora.BUS_DE_MUSICA
	_musica.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(_musica)
	_musica.play()


func _process(delta: float) -> void:
	if _fundiendo:
		_pintar_el_fundido()
		return
	if _espera == null:
		return
	if _lectura_inicial < 1.0:
		var leido := (_carga.progreso() - _lectura_inicial) / (1.0 - _lectura_inicial)
		_pintar_la_barra(_parte_de_la_lectura * clampf(leido, 0.0, 1.0))
		_pantalla.contar_lectura(_carga.progreso())
	_espera.avanzar(delta)
	var camino := _camino_de_la_entrada()
	if _calentamiento_en_el_menu == null and camino != EntradaAlAlmacen.Camino.CALENTAR_UN_ALMACEN:
		_pintar_la_barra(_espera.avance() * (1.0 - _parte_de_la_lectura) + _parte_de_la_lectura)
	if _espera.puede_entrar() and _calentamiento_en_el_menu == null:
		_espera = null
		match camino:
			EntradaAlAlmacen.Camino.LA_COPIA:
				_entrar_con_la_copia()
			EntradaAlAlmacen.Camino.UN_ALMACEN_NUEVO:
				_entrar_con_un_almacen_nuevo()
			_:
				_descartar_la_copia()
				_calentar_el_almacen()


## Esc la cierra sola; el foco vuelve al botón que la abrió.
func _al_cerrar_las_configuraciones() -> void:
	_marco.show()
	_botones[MenuDeInicio.Opcion.CONFIGURACIONES].grab_focus(true)


## Esc la cierra sola; el foco vuelve al botón que la abrió.
func _al_cerrar_los_logros() -> void:
	_marco.show()
	_botones[MenuDeInicio.Opcion.LOGROS].grab_focus(true)


## Esc la cierra sola; el foco vuelve al botón que la abrió. Si se abrió para la pregunta no la
## abrió ningún botón, y el foco va al primero.
func _al_cerrar_la_cuenta() -> void:
	_marco.show()
	if _cuenta_pantalla.se_abrio_sola():
		FocoDeLaInterfaz.en_el_primero(_marco)
	else:
		_botones[MenuDeInicio.Opcion.SESION].grab_focus(true)


func _abrir_la_cuenta() -> void:
	_marco.hide()
	_cuenta_pantalla.abrir(_nube.email(), _nube.hay_sesion(), _nube.activa())


func _abrir_los_logros() -> void:
	_marco.hide()
	_logros_pantalla.abrir()


func _abrir_las_configuraciones() -> void:
	_marco.hide()
	_configuraciones.abrir()


## Nuevo juego conserva el borrado y la confirmación de PedidosDelMenu antes de llegar acá.
func empezar_partida_nueva() -> void:
	_nuevo_juego = true
	_fundiendo = true
	_inicio_del_fundido = _ahora.call()
	_fundido.modulate.a = 0.0
	_fundido.show()


## Continuar conserva la entrada directa a la jornada del archivo.
func entrar_al_almacen() -> void:
	_nuevo_juego = false
	_preparar_la_entrada()


func _pintar_el_fundido() -> void:
	var transcurrido := maxf(0.0, (_ahora.call() - _inicio_del_fundido) / 1000000.0)
	_fundido.modulate.a = minf(1.0, transcurrido / DURACION_DEL_FUNDIDO)
	if transcurrido >= DURACION_DEL_FUNDIDO:
		_fundiendo = false
		_preparar_la_entrada()
		_fundido.hide()


func _preparar_la_entrada() -> void:
	_espera = EsperaDeLaCarga.new()
	_lectura_inicial = 1.0 if _almacen != null else _carga.progreso()
	_parte_de_la_lectura = PARTE_DE_LA_LECTURA * (1.0 - _lectura_inicial)
	_pantalla.contar_lectura(1.0 if _almacen != null else _carga.progreso())
	if _almacen != null:
		_espera.terminar_carga()
	else:
		_carga.pedir(ESCENA_DEL_ALMACEN)
	_pantalla.mostrar()
	_inicio_de_la_barra = _ahora.call()
	_cuadro_de_la_barra = Engine.get_process_frames()


## La barra sale siempre de cero: lo ya hecho la recorre rápido, a lo sumo como el llenado final, y
## no aparece como un tramo ya lleno.
func _pintar_la_barra(objetivo: float) -> void:
	var transcurrido: float = (_ahora.call() - _inicio_de_la_barra) / 1000000.0
	var cuadros := Engine.get_process_frames() - _cuadro_de_la_barra
	var tope := minf(transcurrido / LLENADO_FINAL, float(cuadros) / CUADROS_DEL_LLENADO)
	_pantalla.pintar(minf(objetivo, tope))


## El almacén entra al árbol detenido, detrás de la pantalla de carga, y recién pasa a ser la
## escena cuando dibujó cada objeto una vez: en la web, cada shader se compila la primera vez que
## se dibuja, y cada uno frena el navegador alrededor de un segundo. Detenido, el reloj del turno
## no corre, el jugador no se mueve y no suena nada. Se lo detiene después de entrar: sólo así el
## motor pausa el sonido que ya arrancó su `_ready`.
func _calentar_el_almacen() -> void:
	set_process(false)
	var almacen := _almacen.instantiate()
	get_tree().root.add_child(almacen)
	almacen.process_mode = Node.PROCESS_MODE_DISABLED
	_calentamiento.terminado.connect(_llenar_y_entrar.bind(almacen))
	_calentamiento.calentar(almacen)


func _pintar_el_calentamiento(progreso: float, calentamiento: CalentamientoDeShaders) -> void:
	if not _pantalla.visible:
		return
	_pintar_la_barra(_parte_de_la_lectura + progreso * (1.0 - _parte_de_la_lectura))
	var total := calentamiento.objetos_a_preparar()
	var faltan := calentamiento.objetos_por_preparar()
	var cola: int = calentamiento.programas_en_cola.call()
	if faltan == 0 and cola > 0:
		_pantalla.contar_compilacion(cola)
	else:
		_pantalla.contar_preparacion(total - faltan, total)


func _llenar_y_entrar(almacen: Node) -> void:
	_pantalla.contar_entrada()
	var desde := _pantalla.progreso()
	var inicio: int = _ahora.call()
	var cuadros := 0
	while _pantalla.progreso() < 1.0:
		await get_tree().process_frame
		cuadros += 1
		var transcurrido: float = (_ahora.call() - inicio) / 1000000.0
		var avance := minf(transcurrido / LLENADO_FINAL, float(cuadros) / CUADROS_DEL_LLENADO)
		_pantalla.pintar(lerpf(desde, 1.0, minf(1.0, avance)))
	await get_tree().create_timer(BARRA_LLENA).timeout
	_entrar(almacen)


func _entrar(almacen: Node) -> void:
	if _musica != null:
		_musica.stop()
		_musica.stream = null
	almacen.call("empezar_partida_nueva" if _nuevo_juego else "retomar_la_partida")
	almacen.process_mode = Node.PROCESS_MODE_INHERIT
	get_tree().current_scene = almacen
	queue_free()
	print("[carga] almacén en pantalla")


func _al_cargar_el_almacen(escena: PackedScene) -> void:
	_almacen = escena
	if _espera != null:
		_espera.terminar_carga()
	elif OS.has_feature("web"):
		_calentamiento_diferido = _menu.sincronizando
		if not _calentamiento_diferido:
			_calentar_debajo_del_menu()


func _calentar_debajo_del_menu() -> void:
	_copia = _almacen.instantiate()
	_copia_leyo_un_guardado = _guardado.hay_guardado()
	_logros_de_la_copia = ArchivoDeLogros.new().cargar().cantidad()
	get_tree().root.add_child(_copia)
	_copia.process_mode = Node.PROCESS_MODE_DISABLED
	# Lo que corre siempre, como la pausa, escucharía Esc en el menú aunque la copia esté detenida.
	for nodo: Node in _copia.find_children("*", "Node", true, false):
		if nodo.process_mode == Node.PROCESS_MODE_ALWAYS:
			nodo.process_mode = Node.PROCESS_MODE_INHERIT
			_siempre_de_la_copia.append(nodo)
	for capa: CanvasLayer in _copia.find_children("*", "CanvasLayer", true, false):
		if capa.visible:
			capa.visible = false
			_capas_de_la_copia.append(capa)
	_calentamiento_en_el_menu = CalentamientoDeShaders.new()
	add_child(_calentamiento_en_el_menu)
	_calentamiento_en_el_menu.avanzo.connect(
		_pintar_el_calentamiento.bind(_calentamiento_en_el_menu)
	)
	_calentamiento_en_el_menu.terminado.connect(_al_calentar_debajo_del_menu)
	_calentamiento_en_el_menu.calentar(_copia)


func _al_calentar_debajo_del_menu() -> void:
	_calentamiento_en_el_menu.queue_free()
	_calentamiento_en_el_menu = null
	_copia.visible = false
	print("[carga] almacén calentado debajo del menú")


func _camino_de_la_entrada() -> EntradaAlAlmacen.Camino:
	return EntradaAlAlmacen.de(
		_copia != null, _copia_con_las_preferencias, _nuevo_juego, _copia_leyo_un_guardado
	)


func _entrar_con_la_copia() -> void:
	set_process(false)
	_copia.visible = true
	for capa: CanvasLayer in _capas_de_la_copia:
		capa.visible = true
	for nodo: Node in _siempre_de_la_copia:
		nodo.process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	while _calentamiento.programas_en_cola.call() > 0:
		await get_tree().process_frame
	await get_tree().process_frame
	_llenar_y_entrar(_copia)


## La copia leyó el guardado que «Nuevo juego» borró. Un almacén nuevo lee la partida nueva, y sus
## shaders ya están compilados: se lo arma detenido y se llena la barra, sin calentarlo.
func _entrar_con_un_almacen_nuevo() -> void:
	set_process(false)
	_llenar_y_entrar(_instanciar_un_almacen_nuevo())


func _instanciar_un_almacen_nuevo() -> Node:
	_descartar_la_copia()
	var almacen := _almacen.instantiate()
	get_tree().root.add_child(almacen)
	almacen.process_mode = Node.PROCESS_MODE_DISABLED
	return almacen


func _descartar_la_copia() -> void:
	if _copia != null:
		_copia.queue_free()
		_copia = null


## Una carga fallida no deja al jugador colgado en la pantalla de carga: vuelve al menú, y el
## próximo «Nuevo juego» pide el almacén otra vez.
func _al_fallar_la_carga() -> void:
	_fundiendo = false
	_nuevo_juego = false
	_fundido.hide()
	_espera = null
	_pantalla.ocultar()
	_pedidos.rearmar()
