class_name PantallaDeInstrucciones
extends CanvasLayer

signal comenzar_pedido

enum Etapa { OCULTA, ENTRANDO, LEYENDO, SALIENDO }

const DURACION_DEL_MOVIMIENTO := 0.3
const DURACION_DEL_DESLIZAMIENTO := 0.8
## Radianes por segundo de un resorte críticamente amortiguado: suave y sin rebote.
const FRECUENCIA_DEL_RESORTE := 10.0
const TEXTO_DE_SIGUIENTE := "Siguiente"
const TEXTO_DE_VOLVER := "Volver"
const TEXTO_DE_COMENZAR := "OK"
const COLOR_DE_RESALTE := Color("e4f850")
const COLOR_DE_SECTOR := Color("f0f4d1")
const SEPARADOR := preload("res://assets/ui/manada/instrucciones/separador.svg")
const CAJA := preload("res://assets/ui/manada/instrucciones/caja.png")
const TICKET := preload("res://assets/ui/manada/instrucciones/ticket.png")
const ANCHO_DEL_TEXTO := 1007.0
const SEPARACION_VERTICAL := 40.0
const SEPARACION_HORIZONTAL := 32.0
const SEPARACION_DEL_SECTOR := 64.0
const TAMANO_DE_LA_CAJA := Vector2(136, 316)
const TAMANO_DEL_TICKET := Vector2(109, 186)
const FOTO_DEL_LECTOR := "J1_Foto04"
const ALTO_DEL_BLOQUE_EN_PAR := 233.0
const ANCHO_DE_LA_LEYENDA := 350.0
## El diseño vertical, sobre el lienzo de 1080 × 1920: el retrato achicado arriba, los
## mensajes en el medio y los botones abajo.
const ESCALA_DEL_RETRATO_EN_VERTICAL := 0.45
const RETRATO_EN_VERTICAL := Vector2(46, 36)
const PIE_EN_VERTICAL := Rect2(320, 310, 720, 140)
const CONTADOR_EN_VERTICAL := Rect2(850, 40, 190, 60)
const MENSAJES_EN_VERTICAL := Rect2(30, 480, 1020, 1210)
const CONTENIDO_EN_VERTICAL := Rect2(80, 520, 920, 1130)
const BOTONES_EN_VERTICAL := Rect2(30, 1730, 1020, 140)
const VOLVER_EN_VERTICAL := Rect2(0, 0, 500, 140)
const SIGUIENTE_EN_VERTICAL := Rect2(520, 0, 500, 140)
const LETRA_DE_BOTON_EN_VERTICAL := 52
const LETRA_DEL_PIE_EN_VERTICAL := 36
const LETRA_DEL_TEXTO := 40
const LETRA_DE_LA_LEYENDA := 30
const LETRA_DE_LA_LEYENDA_EN_VERTICAL := 40
## Entre una foto y su leyenda, y entre una foto y la siguiente, en la columna.
const SEPARACION_DE_LA_COLUMNA := 20.0
## Lo que miden el borde de una foto, de los dos lados.
const BORDE_DE_LA_FOTO := 12.0
## Cada foto lleva su leyenda; la pantalla en que cae depende de la jornada.
const FOTOS := {
	"J1_FotoReloj": {"titulo": "Reloj", "sector": "Sector de ventas"},
	"J1_Foto02": {"titulo": "Listas de tareas a realizar", "sector": "Sector de ventas"},
	"J1_Foto03":
	{
		"tamano": Vector2(279, 201),
		"titulo": "Ventanilla de recepción",
		"sector": "Sector de ventas"
	},
	"J1_Foto04":
	{
		"tamano": Vector2(426, 258),
		"titulo": "Lector y la caja registradora",
		"sector": "Sector de ventas"
	},
	"J1_Foto06":
	{"tamano": Vector2(249, 200), "titulo": "Computadora", "sector": "Sector de ventas"},
	"J2_FotoGondolas": {"titulo": "Góndolas", "sector": "Sector de ventas"},
	"J1_Foto07": {"titulo": "Estantería con cajas contenedoras", "sector": "Sector de depósito"},
	"J1_Foto09":
	{
		"tamano": Vector2(548, 315),
		"titulo": "1 Mopa\n2 Balde\n3 Productos de limpieza",
		"sector": "Sector de baño"
	},
	"J1_Foto11":
	{"tamano": Vector2(480, 270), "titulo": "Cajas del proveedor", "sector": "Sector de depósito"},
}

@export var _marco: Control
@export var _contenido: Control
@export var _botones: Control
@export var _volver: Button
@export var _siguiente: Button
@export var _contador: Label
@export var _retrato: Control
@export var _enrique: AnimatedSprite2D
@export var _fondo: TextureRect
@export var _panel_de_mensajes: Control
@export var _pie: Control

var _etapa: Etapa = Etapa.OCULTA
var _avance_al_salir: float = 1.0
var _pasos: Array[InstruccionesDelJefe.Paso] = []
var _instrucciones: InstruccionesDelJefe
var _ahora: Callable = Time.get_ticks_usec
var _ultimo: int = 0
## En microsegundos. Cada cuadro suma a lo sumo el paso máximo de la cabecera: el cuadro que abre
## la partida tarda, y con el tiempo entero la entrada se iba de un salto.
var _transcurrido: int = 0
var _avance: float = 0.0
var _recuadro: Control
## Guarda la placa que sale mientras la nueva entra.
var _saliente: Control
var _deslizando: bool = false
## 1 si la placa nueva entra por la derecha, -1 si entra por la izquierda.
var _sentido: int = 1
var _transcurrido_del_deslizamiento: int = 0
var _numeracion: String = ""
var _vertical: bool = false
## Dónde va cada control en apaisado y con qué letra, que es como lo trae la escena.
var _lugares_apaisados: Dictionary[Control, Rect2] = {}
var _letras_apaisadas: Dictionary[Control, int] = {}


func _ready() -> void:
	visible = false
	set_process(false)
	_recortar_el_contenido()
	_volver.text = TEXTO_DE_VOLVER
	_volver.pressed.connect(_al_volver)
	_siguiente.pressed.connect(_al_avanzar)
	_recordar_el_apaisado()
	LienzoDeManada.admitir_vertical(_marco)
	get_viewport().size_changed.connect(_ajustar)
	_ajustar()


func _notification(que: int) -> void:
	if que == NOTIFICATION_UNPAUSED:
		_ultimo = _ahora.call()


func _process(_delta: float) -> void:
	var ahora: int = _ahora.call()
	var paso := clampi(ahora - _ultimo, 0, roundi(CabeceraConSolapa.PASO_MAXIMO * 1000000.0))
	_ultimo = ahora
	if _deslizando:
		_transcurrido_del_deslizamiento += paso
		if _transcurrido_del_deslizamiento >= DURACION_DEL_DESLIZAMIENTO * 1000000.0:
			_terminar_el_deslizamiento()
			set_process(_etapa in [Etapa.ENTRANDO, Etapa.SALIENDO])
		else:
			_deslizar()
	if _etapa not in [Etapa.ENTRANDO, Etapa.SALIENDO]:
		return
	_transcurrido += paso
	_avance = minf(1.0, _transcurrido / (DURACION_DEL_MOVIMIENTO * 1000000.0))
	_ajustar()
	if _avance == 1.0:
		set_process(_deslizando)
		if _etapa == Etapa.SALIENDO:
			_etapa = Etapa.OCULTA
			visible = false
			_enrique.stop()
			comenzar_pedido.emit()
		else:
			_etapa = Etapa.LEYENDO


func mostrar(mensajes: Array[Mensaje]) -> void:
	_pasos = InstruccionesDelJefe.pasos_de(mensajes)
	_instrucciones = InstruccionesDelJefe.new(_pasos.size())
	_etapa = Etapa.ENTRANDO
	_avance = 0.0
	_transcurrido = 0
	_ultimo = _ahora.call()
	visible = true
	_enrique.set_frame_and_progress(0, 0.0)
	_enrique.play(&"idle")
	_siguiente.disabled = false
	set_process(true)
	_pintar()
	_ajustar()


func _al_avanzar() -> void:
	if _instrucciones == null or _instrucciones.terminadas():
		return
	_instrucciones.avanzar()
	if _instrucciones.terminadas():
		_terminar_el_deslizamiento()
		_avance_al_salir = _avance if _etapa == Etapa.ENTRANDO else 1.0
		_etapa = Etapa.SALIENDO
		_avance = 0.0
		_transcurrido = 0
		_ultimo = _ahora.call()
		_volver.disabled = true
		_siguiente.disabled = true
		set_process(true)
		return
	_pintar(1)


func _al_volver() -> void:
	if _instrucciones != null and _instrucciones.volver():
		_pintar(-1)


## El sentido es hacia dónde avanza la lectura: 0 pinta sin movimiento.
func _pintar(sentido: int = 0) -> void:
	_terminar_el_deslizamiento()
	for anterior in _contenido.get_children():
		if sentido == 0:
			_contenido.remove_child(anterior)
			anterior.queue_free()
		else:
			anterior.reparent(_saliente, false)
	var numero := _instrucciones.paso_actual()
	_componer(_pasos[numero - 1])
	_retrato.visible = true
	_volver.disabled = not _instrucciones.se_puede_volver()
	_siguiente.text = (TEXTO_DE_COMENZAR if _instrucciones.en_el_ultimo() else TEXTO_DE_SIGUIENTE)
	FocoDeLaInterfaz.en_el_primero(self)
	_numeracion = "%d/%d" % [numero, _pasos.size()]
	if sentido == 0:
		_contador.text = _numeracion
		return
	_sentido = sentido
	_deslizando = true
	_transcurrido_del_deslizamiento = 0
	if not is_processing():
		_ultimo = _ahora.call()
	set_process(true)
	_deslizar()


## Pone en el contenido los textos y las fotos de un paso, según la orientación.
func _componer(paso: InstruccionesDelJefe.Paso) -> void:
	var altura := 0.0
	for mensaje in paso.textos:
		var cuerpo := _texto(
			_resaltar(mensaje.texto), Vector2(0, altura), _contenido.size.x, LETRA_DEL_TEXTO
		)
		altura += cuerpo.get_content_height() + SEPARACION_VERTICAL
	_imagen(SEPARADOR, Rect2(0, altura, 510, 2))
	var altura_de_la_foto := altura + 2.0 + SEPARACION_VERTICAL
	if _vertical:
		_fotos_en_columna(paso.fotos, altura_de_la_foto)
		return
	var ancho_de_la_leyenda := ANCHO_DE_LA_LEYENDA
	var x_del_ticket := ANCHO_DEL_TEXTO - TAMANO_DEL_TICKET.x
	var x_de_la_caja := x_del_ticket - SEPARACION_HORIZONTAL - TAMANO_DE_LA_CAJA.x
	var foto: Mensaje = paso.fotos[0] if paso.fotos.size() == 1 else null
	var con_caja := foto != null and foto.identidad == FOTO_DEL_LECTOR
	if con_caja:
		var tamano_de_la_foto: Vector2 = FOTOS[FOTO_DEL_LECTOR]["tamano"]
		ancho_de_la_leyenda = x_de_la_caja - tamano_de_la_foto.x - 2.0 * SEPARACION_HORIZONTAL
	if paso.fotos.size() > 1:
		_fotos_en_fila(paso.fotos, altura_de_la_foto)
	elif foto != null:
		_foto(foto.foto, FOTOS[foto.identidad], altura_de_la_foto, ancho_de_la_leyenda)
	if con_caja:
		_caja_y_ticket(Vector2(x_de_la_caja, altura_de_la_foto), x_del_ticket, LETRA_DE_LA_LEYENDA)


func _caja_y_ticket(de_la_caja: Vector2, x_del_ticket: float, letra: int) -> void:
	_imagen(CAJA, Rect2(de_la_caja, TAMANO_DE_LA_CAJA))
	var titulo := _texto(
		"ticket",
		Vector2(x_del_ticket, de_la_caja.y),
		TAMANO_DEL_TICKET.x * letra / LETRA_DE_LA_LEYENDA,
		letra,
		COLOR_DE_RESALTE
	)
	var del_ticket := Vector2(
		x_del_ticket, de_la_caja.y + titulo.get_content_height() + SEPARACION_VERTICAL
	)
	_imagen(TICKET, Rect2(del_ticket, TAMANO_DEL_TICKET))


## En vertical cada foto lleva su leyenda abajo, y la caja con el ticket van al final. Las
## fotos se reparten el alto que dejan las leyendas, sin salirse del ancho.
func _fotos_en_columna(fotos: Array[Mensaje], altura: float) -> void:
	if fotos.is_empty():
		return
	var ancho := _contenido.size.x
	var leyendas: Array[Array] = []
	var ocupado := 0.0
	for mensaje in fotos:
		var ficha: Dictionary = FOTOS[mensaje.identidad]
		var letra := LETRA_DE_LA_LEYENDA_EN_VERTICAL
		var titulo := _texto(ficha["titulo"], Vector2.ZERO, ancho, letra, COLOR_DE_RESALTE)
		var sector := _texto("-" + ficha["sector"], Vector2.ZERO, ancho, letra, COLOR_DE_SECTOR)
		leyendas.append([titulo, sector])
		ocupado += titulo.get_content_height() + sector.get_content_height()
		ocupado += 3.0 * SEPARACION_DE_LA_COLUMNA
	var con_caja := fotos.size() == 1 and fotos[0].identidad == FOTO_DEL_LECTOR
	if con_caja:
		ocupado += TAMANO_DE_LA_CAJA.y
	var alto := (_contenido.size.y - altura - ocupado) / fotos.size()
	var y := altura
	for indice in fotos.size():
		var textura: Texture2D = fotos[indice].foto
		var proporcion := float(textura.get_width()) / textura.get_height()
		var alto_de_foto := minf(alto, BORDE_DE_LA_FOTO + (ancho - BORDE_DE_LA_FOTO) / proporcion)
		var tamano := Vector2(
			BORDE_DE_LA_FOTO + (alto_de_foto - BORDE_DE_LA_FOTO) * proporcion, alto_de_foto
		)
		_marco_de_foto(textura, Rect2(Vector2(0, y), tamano))
		y += alto_de_foto + SEPARACION_DE_LA_COLUMNA
		for leyenda: RichTextLabel in leyendas[indice]:
			leyenda.position.y = y
			y += leyenda.get_content_height() + SEPARACION_DE_LA_COLUMNA
	if con_caja:
		var x_del_ticket := TAMANO_DE_LA_CAJA.x + SEPARACION_HORIZONTAL
		_caja_y_ticket(Vector2(0, y), x_del_ticket, LETRA_DE_LA_LEYENDA_EN_VERTICAL)


## El recuadro recorta las dos placas: la que sale y la que entra.
func _recortar_el_contenido() -> void:
	_recuadro = Control.new()
	_recuadro.clip_contents = true
	_recuadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_recuadro.position = _contenido.position
	_recuadro.size = _contenido.size
	var padre := _contenido.get_parent()
	padre.add_child(_recuadro)
	padre.move_child(_recuadro, _contenido.get_index())
	var tamano := _contenido.size
	_contenido.reparent(_recuadro, false)
	_contenido.position = Vector2.ZERO
	_contenido.size = tamano
	_saliente = Control.new()
	_saliente.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_recuadro.add_child(_saliente)


static func avance_del_resorte(fraccion: float) -> float:
	if fraccion >= 1.0:
		return 1.0
	var x := FRECUENCIA_DEL_RESORTE * DURACION_DEL_DESLIZAMIENTO * fraccion
	return 1.0 - (1.0 + x) * exp(-x)


func _deslizar() -> void:
	var avance := avance_del_resorte(
		_transcurrido_del_deslizamiento / (DURACION_DEL_DESLIZAMIENTO * 1000000.0)
	)
	var ancho := _contenido.size.x
	_contenido.position.x = _sentido * ancho * (1.0 - avance)
	_saliente.position.x = -_sentido * ancho * avance


func _terminar_el_deslizamiento() -> void:
	for anterior in _saliente.get_children():
		_saliente.remove_child(anterior)
		anterior.queue_free()
	_contenido.position.x = 0.0
	_saliente.position.x = 0.0
	_deslizando = false
	_contador.text = _numeracion


func _resaltar(texto: String) -> String:
	return texto.replace("[b]", "[color=#e4f850]").replace("[/b]", "[/color]")


func _texto(
	cuerpo: String, posicion: Vector2, ancho: float, puntos: int, color: Color = Color.WHITE
) -> RichTextLabel:
	var texto := RichTextLabel.new()
	texto.bbcode_enabled = true
	texto.fit_content = true
	texto.scroll_active = false
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.position = posicion
	texto.size = Vector2(ancho, 1)
	texto.text = cuerpo
	texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texto.add_theme_color_override("default_color", color)
	texto.add_theme_font_size_override("normal_font_size", puntos)
	texto.add_theme_font_size_override("bold_font_size", puntos)
	texto.add_theme_constant_override("line_separation", 4)
	_contenido.add_child(texto)
	return texto


func _imagen(textura: Texture2D, rectangulo: Rect2) -> TextureRect:
	var imagen := TextureRect.new()
	imagen.texture = textura
	imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	imagen.position = rectangulo.position
	imagen.size = rectangulo.size
	imagen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_contenido.add_child(imagen)
	return imagen


func _foto(textura: Texture2D, ficha: Dictionary, altura: float, ancho_de_leyenda: float) -> void:
	var rectangulo := Rect2(Vector2(0, altura), ficha["tamano"])
	_marco_de_foto(textura, rectangulo)
	var posicion := Vector2(rectangulo.size.x + SEPARACION_HORIZONTAL, altura)
	var titulo := _texto(
		ficha["titulo"], posicion, ancho_de_leyenda, LETRA_DE_LA_LEYENDA, COLOR_DE_RESALTE
	)
	_texto(
		"-" + ficha["sector"],
		posicion + Vector2(0, titulo.get_content_height() + SEPARACION_DEL_SECTOR),
		ancho_de_leyenda,
		LETRA_DE_LA_LEYENDA,
		COLOR_DE_SECTOR
	)


func _fotos_en_fila(fotos: Array[Mensaje], altura: float) -> void:
	var bloque := Rect2(
		0, altura, ANCHO_DEL_TEXTO, minf(ALTO_DEL_BLOQUE_EN_PAR, _contenido.size.y - altura)
	)
	var proporcion_total := 0.0
	for mensaje in fotos:
		proporcion_total += float(mensaje.foto.get_width()) / mensaje.foto.get_height()
	var ancho_de_fotos := bloque.size.x - ANCHO_DE_LA_LEYENDA - SEPARACION_HORIZONTAL * fotos.size()
	var alto_de_foto := minf(
		bloque.size.y, 12.0 + (ancho_de_fotos - 12.0 * fotos.size()) / proporcion_total
	)
	var posicion_de_foto := bloque.position
	var posicion_de_leyenda := Vector2(bloque.end.x - ANCHO_DE_LA_LEYENDA, bloque.position.y)
	for mensaje in fotos:
		var textura: Texture2D = mensaje.foto
		var ancho_de_foto := (
			12.0 + (alto_de_foto - 12.0) * textura.get_width() / textura.get_height()
		)
		var rectangulo := Rect2(posicion_de_foto, Vector2(ancho_de_foto, alto_de_foto))
		_marco_de_foto(textura, rectangulo)
		posicion_de_foto.x = rectangulo.end.x + SEPARACION_HORIZONTAL
		var ficha: Dictionary = FOTOS[mensaje.identidad]
		var titulo := _texto(
			ficha["titulo"],
			posicion_de_leyenda,
			ANCHO_DE_LA_LEYENDA,
			LETRA_DE_LA_LEYENDA,
			COLOR_DE_RESALTE
		)
		posicion_de_leyenda.y += titulo.get_content_height() + 12.0
		var sector := _texto(
			"-" + ficha["sector"],
			posicion_de_leyenda,
			ANCHO_DE_LA_LEYENDA,
			LETRA_DE_LA_LEYENDA,
			COLOR_DE_SECTOR
		)
		posicion_de_leyenda.y += sector.get_content_height() + 12.0


func _marco_de_foto(textura: Texture2D, rectangulo: Rect2) -> void:
	var borde := Panel.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("1f1e1e")
	estilo.set_border_width_all(6)
	estilo.border_color = COLOR_DE_SECTOR
	borde.add_theme_stylebox_override("panel", estilo)
	borde.position = rectangulo.position
	borde.size = rectangulo.size
	borde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_contenido.add_child(borde)
	var foto := _imagen(
		textura, Rect2(rectangulo.position + Vector2(6, 6), rectangulo.size - Vector2(12, 12))
	)
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED


func _recordar_el_apaisado() -> void:
	for control: Control in [
		_recuadro, _contador, _panel_de_mensajes, _pie, _botones, _volver, _siguiente, _retrato
	]:
		_lugares_apaisados[control] = Rect2(control.position, control.size)
	for control: Control in [_volver, _siguiente, _pie]:
		_letras_apaisadas[control] = control.get_theme_font_size("font_size")


## Pone cada control en el lugar de la orientación. El contenido va adentro del recuadro.
func _disponer() -> void:
	var lugares := _lugares_apaisados
	if _vertical:
		lugares = {
			_recuadro: CONTENIDO_EN_VERTICAL,
			_contador: CONTADOR_EN_VERTICAL,
			_panel_de_mensajes: MENSAJES_EN_VERTICAL,
			_pie: PIE_EN_VERTICAL,
			_botones: BOTONES_EN_VERTICAL,
			_volver: VOLVER_EN_VERTICAL,
			_siguiente: SIGUIENTE_EN_VERTICAL,
			_retrato: Rect2(RETRATO_EN_VERTICAL, _lugares_apaisados[_retrato].size),
		}
	for control: Control in _letras_apaisadas:
		var letra := _letras_apaisadas[control]
		if _vertical:
			letra = LETRA_DEL_PIE_EN_VERTICAL if control == _pie else LETRA_DE_BOTON_EN_VERTICAL
		control.add_theme_font_size_override("font_size", letra)
	for control: Control in lugares:
		control.position = lugares[control].position
		# El ancho va primero: el alto mínimo de un texto partido sale de su ancho.
		control.size = Vector2(lugares[control].size.x, 0.0)
		control.update_minimum_size()
		control.size = lugares[control].size
	_contenido.size = _recuadro.size
	_retrato.scale = Vector2.ONE * (ESCALA_DEL_RETRATO_EN_VERTICAL if _vertical else 1.0)


## Vuelve a componer lo que está a la vista, sin tocar en qué paso ni en qué punto de su
## movimiento está.
func _recomponer() -> void:
	for placa: Control in [_contenido, _saliente]:
		for anterior in placa.get_children():
			placa.remove_child(anterior)
			anterior.queue_free()
	var numero := _instrucciones.paso_actual()
	if _deslizando:
		_componer(_pasos[numero - _sentido - 1])
		for anterior in _contenido.get_children():
			anterior.reparent(_saliente, false)
	_componer(_pasos[numero - 1])
	if _deslizando:
		_deslizar()


func _ajustar() -> void:
	var disponible := get_viewport().get_visible_rect().size
	var diseno := LienzoDeManada.tamano_del_diseno(disponible)
	if (diseno == LienzoDeManada.TAMANO_VERTICAL) != _vertical:
		_vertical = not _vertical
		_disponer()
		if _etapa != Etapa.OCULTA and _instrucciones != null:
			_recomponer()
	_fondo.size = disponible
	_fondo.modulate.a = _avance if _etapa == Etapa.ENTRANDO else 1.0
	if _etapa == Etapa.SALIENDO:
		_fondo.modulate.a = minf(1.0, _avance_al_salir + _avance)
	LienzoDeManada.ajustar(_marco, disponible)
	var derecha := disponible.x - _marco.position.x
	if _etapa == Etapa.ENTRANDO:
		_marco.position.x += derecha * pow(1.0 - _avance, 2.0)
	elif _etapa == Etapa.SALIENDO:
		var izquierda := -_marco.position.x - _marco.size.x * _marco.scale.x
		var inicio := derecha * pow(1.0 - _avance_al_salir, 2.0)
		_marco.position.x += lerpf(inicio, izquierda, _avance * _avance)
