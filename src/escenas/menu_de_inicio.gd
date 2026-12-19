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
const LLENADO_FINAL := 0.24
## Un cuadro trabado no saltea el llenado: dura también al menos estos cuadros.
const CUADROS_DEL_LLENADO := 8
## En segundos: la barra llena se ve antes de pasar a la partida.
const BARRA_LLENA := 0.1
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
const TEXTO_DE_SINCRONIZANDO := "SINCRONIZANDO CON LA NUBE"

## El frame de Figma pone estas dos en una fila debajo de la columna.
const EN_LA_FILA: Array[MenuDeInicio.Opcion] = [
	MenuDeInicio.Opcion.CONFIGURACIONES,
	MenuDeInicio.Opcion.SALIR,
]

@export var _opciones: VBoxContainer
@export var _pedidos: PedidosDelMenu
@export var _marco: Control
@export var _fila: HBoxContainer
@export var _configuraciones: PantallaDeConfiguraciones
@export var _logros_pantalla: PantallaDeLogros
@export var _cuenta_pantalla: PantallaDeCuenta

## Un test la prende antes de entrar al árbol para ver las opciones que sólo tiene la web.
var _menu_de_la_web := OS.has_feature("web")
var _guardado := Guardado.new()
var _menu: MenuDeInicio
var _nube: TraductorDeLaNube
var _aviso: Label
var _puntos: Array[ColorRect] = []
var _latiendo: bool = false
var _tiempo_del_latido: float = 0.0
var _clave_del_latido: Array = []
var _inicio_del_latido: Vector2 = Vector2.ZERO
var _lado_del_latido: float = 0.0
var _ajuste: AjusteDePreferencias
var _botones: Dictionary[MenuDeInicio.Opcion, Button] = {}

var _carga: CargaEnSegundoPlano
var _pantalla: PantallaDeCarga
var _almacen: PackedScene
var _espera: EsperaDeLaCarga
var _calentamiento: CalentamientoDeShaders
var _nuevo_juego: bool = false
var _fundiendo: bool = false
var _fundido: ColorRect
var _musica: AudioStreamPlayer
var _inicio_del_fundido: int = 0
var _lectura_inicial := 0.0
var _parte_de_la_lectura := PARTE_DE_LA_LECTURA
var _ahora: Callable = Time.get_ticks_usec


func _notification(que: int) -> void:
	if que == NOTIFICATION_RESIZED:
		LienzoDeManada.ajustar(_marco, size)


## Las preferencias se aplican antes que nada: el menú no suena ni se dibuja con las de fábrica.
func _ready() -> void:
	_ajuste = AjusteDePreferencias.new()
	add_child(_ajuste)
	_configuraciones.preparar(_ajuste.cargar_y_aplicar())
	_configuraciones.preferencias_cambiadas.connect(_ajuste.previsualizar)
	_configuraciones.preferencias_confirmadas.connect(_ajuste.cambiar)
	_configuraciones.controles_cambiados.connect(_ajuste.previsualizar)
	_configuraciones.cerrada.connect(_al_cerrar_las_configuraciones)
	var caso := CasoDeInvestigacion.de_la_partida()
	var prueba := PartidaDePrueba.desde_busqueda(ArranqueDePrueba.busqueda_de_la_pagina())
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
			boton.custom_minimum_size.x = _opciones.size.x
			_fila.add_child(boton)
		else:
			_opciones.add_child(boton)
	_aviso = _aviso_de_pendientes()
	_pintar_los_botones()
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
	aviso.theme_type_variation = &"DetalleDeCarga"
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marco.add_child(aviso)
	aviso.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	aviso.offset_left = 104.0
	aviso.offset_right = -104.0
	aviso.offset_top = -180.0
	aviso.offset_bottom = -130.0
	var color := aviso.get_theme_color("font_color")
	for indice: int in range(3):
		var punto := ColorRect.new()
		punto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		punto.color = color
		punto.hide()
		aviso.add_child(punto)
		_puntos.append(punto)
	return aviso


## Los botones muestran lo que contesta el menú: el texto de la sesión, qué está habilitado, y el
## aviso de sincronización o de lo que falta subir.
func _pintar_los_botones() -> void:
	for opcion: MenuDeInicio.Opcion in _botones:
		var boton := _botones[opcion]
		boton.text = (
			_menu.texto_de_la_sesion() if opcion == MenuDeInicio.Opcion.SESION else TEXTOS[opcion]
		)
		boton.disabled = not _menu.habilitada(opcion)
	var aviso := _menu.aviso()
	var sincronizando := aviso == MenuDeInicio.Aviso.SINCRONIZANDO
	if sincronizando and not _latiendo:
		_tiempo_del_latido = 0.0
	_latiendo = sincronizando
	_aviso.visible = aviso != MenuDeInicio.Aviso.NINGUNO
	_aviso.text = TEXTO_DE_SINCRONIZANDO if sincronizando else TEXTO_DEL_AVISO
	for punto: ColorRect in _puntos:
		punto.visible = sincronizando
	if sincronizando:
		_latir()


## Los puntos van al final del último renglón del aviso centrado; si no caben a la derecha en esa
## línea (por ejemplo con texto envuelto en un ancho angosto), quedan centrados debajo del texto.
func _latir() -> void:
	var letra := _aviso.get_theme_font_size("font_size")
	var fuente := _aviso.get_theme_font("font")
	var interlineado := _aviso.get_theme_constant("line_spacing")
	var clave: Array = [
		_aviso.text,
		_aviso.size,
		fuente,
		letra,
		interlineado,
		_aviso.horizontal_alignment,
		_aviso.vertical_alignment,
		_aviso.autowrap_mode,
	]
	if clave != _clave_del_latido:
		var lado := letra * PantallaDeCarga.LADO_DEL_PUNTO
		var ancho_puntos := (maxi(_puntos.size(), 1) - 1) * lado * 1.6 + lado
		var parrafo := TextParagraph.new()
		parrafo.alignment = _aviso.horizontal_alignment
		parrafo.break_flags = _banderas_de_corte(_aviso.autowrap_mode)
		var con_envoltura := _aviso.autowrap_mode != TextServer.AUTOWRAP_OFF and _aviso.size.x > 0.0
		parrafo.width = _aviso.size.x if con_envoltura else -1.0
		parrafo.add_string(_aviso.text, fuente, letra)
		var renglones := parrafo.get_line_count()
		if renglones == 0:
			_clave_del_latido = []
			return
		var ultimo := renglones - 1
		var alto_texto := 0.0
		for indice: int in renglones:
			if indice > 0:
				alto_texto += interlineado
			alto_texto += parrafo.get_line_size(indice).y
		var y_ultimo := _inicio_vertical(_aviso.vertical_alignment, _aviso.size.y, alto_texto)
		for indice: int in ultimo:
			y_ultimo += parrafo.get_line_size(indice).y + interlineado
		var tamano_ultimo := parrafo.get_line_size(ultimo)
		var fin_del_ultimo := _fin_del_renglon(
			_aviso.horizontal_alignment, _aviso.size.x, tamano_ultimo.x
		)
		var base := y_ultimo + parrafo.get_line_ascent(ultimo) - lado
		var inicio := Vector2(fin_del_ultimo + lado * 0.6, base - lado / 2.0)
		if inicio.x + ancho_puntos > _aviso.size.x:
			inicio = Vector2(
				maxf(0.0, (_aviso.size.x - ancho_puntos) / 2.0),
				y_ultimo + tamano_ultimo.y + lado * 0.4
			)
		_clave_del_latido = clave
		_inicio_del_latido = inicio
		_lado_del_latido = lado
	PantallaDeCarga.hacer_latir(_puntos, _inicio_del_latido, _lado_del_latido, _tiempo_del_latido)


func _banderas_de_corte(envoltura: TextServer.AutowrapMode) -> int:
	match envoltura:
		TextServer.AUTOWRAP_ARBITRARY:
			return TextServer.BREAK_MANDATORY | TextServer.BREAK_GRAPHEME_BOUND
		TextServer.AUTOWRAP_WORD:
			return TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
		TextServer.AUTOWRAP_WORD_SMART:
			return (
				TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
			)
		_:
			return TextServer.BREAK_MANDATORY


func _fin_del_renglon(
	alineacion: HorizontalAlignment, ancho_total: float, ancho_linea: float
) -> float:
	match alineacion:
		HORIZONTAL_ALIGNMENT_CENTER:
			return (ancho_total + ancho_linea) / 2.0
		HORIZONTAL_ALIGNMENT_RIGHT:
			return ancho_total
		_:
			return ancho_linea


func _inicio_vertical(alineacion: VerticalAlignment, alto_total: float, alto_texto: float) -> float:
	match alineacion:
		VERTICAL_ALIGNMENT_CENTER:
			return (alto_total - alto_texto) / 2.0
		VERTICAL_ALIGNMENT_BOTTOM:
			return alto_total - alto_texto
		_:
			return 0.0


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
	_terminar_de_sincronizar()


func _al_fallar_la_sincronizacion() -> void:
	_terminar_de_sincronizar()


func _terminar_de_sincronizar() -> void:
	# También una sincronización que falló pudo dejar logros unidos en el dispositivo.
	var logros := ArchivoDeLogros.new().cargar()
	_logros_pantalla.preparar(logros, CasoDeInvestigacion.de_la_partida())
	_menu.hay_guardado = _guardado.hay_guardado()
	_menu.sincronizando = false
	_menu.hay_sesion = _nube.hay_sesion()
	_menu.hay_cambios_pendientes = _nube.hay_pendiente()
	_pintar_los_botones()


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
	if _latiendo:
		_tiempo_del_latido += delta
		_latir()
	if _fundiendo:
		_pintar_el_fundido()
		return
	if _espera == null:
		return
	if _lectura_inicial < 1.0:
		var leido := (_carga.progreso() - _lectura_inicial) / (1.0 - _lectura_inicial)
		_pantalla.pintar(_parte_de_la_lectura * clampf(leido, 0.0, 1.0))
		_pantalla.contar_lectura(_carga.progreso())
	_espera.avanzar(delta)
	if _espera.puede_entrar():
		_espera = null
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
	_pantalla.pintar(_parte_de_la_lectura + progreso * (1.0 - _parte_de_la_lectura))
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


## Una carga fallida no deja al jugador colgado en la pantalla de carga: vuelve al menú, y el
## próximo «Nuevo juego» pide el almacén otra vez.
func _al_fallar_la_carga() -> void:
	_fundiendo = false
	_nuevo_juego = false
	_fundido.hide()
	_espera = null
	_pantalla.ocultar()
	_pedidos.rearmar()
