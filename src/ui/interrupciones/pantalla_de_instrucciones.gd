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
const Lectura := preload("res://src/ui/interrupciones/lectura_con_arrastre.gd")
## El diseño vertical, sobre el lienzo táctil. Arriba queda libre la franja de los
## botones táctiles.
const MARGEN := 44.0
const ANCHO_MAXIMO_DEL_CONJUNTO := (
	LienzoDelTelefono.ANCHO_DE_LA_BARRA_LATERAL + MARGEN + LienzoDelTelefono.ANCHO_DE_LECTURA
)
const ALTO_DEL_BOTON := 144.0
const ANCHO_DE_VOLVER := 300.0
const ARRIBA_DEL_RETRATO := 250.0
## En vertical el retrato muestra el busto: el escritorio queda abajo, fuera del recorte.
const ALTO_DEL_BUSTO := 640.0
const ESCALA_DEL_RETRATO_EN_VERTICAL := 0.42
const ALTO_DEL_PROGRESO := 14.0
## Lo menos que ocupan las fotos del paso, a lo ancho de la zona de lectura, junto al texto.
const FRACCION_MINIMA_DE_LAS_FOTOS := 0.25
const SEPARACION_DEL_PROGRESO := 12.0
const COLOR_DEL_BORDE := Color("c8c8c8")
const COLOR_DEL_GLOBO := Color("1f1e1e")
## El tono medio de la persiana, para fundir el pie de la lectura sobre ella.
const COLOR_DE_LA_PERSIANA := Color("3a3a3a")
const RELLENO_DEL_GLOBO := 36.0
const ESCALA_DE_LA_CAJA_EN_VERTICAL := 1.6
const LETRA_DEL_TEXTO := 40
const LETRA_DE_LA_LEYENDA := 30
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
@export var _pie: Label
@export var _nombre_del_jefe: Label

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
var _recuadro: Lectura
## Guarda la placa que sale mientras la nueva entra.
var _saliente: Control
var _deslizando: bool = false
## 1 si la placa nueva entra por la derecha, -1 si entra por la izquierda.
var _sentido: int = 1
var _transcurrido_del_deslizamiento: int = 0
var _numeracion: String = ""
var _vertical: bool = false
## Si el diseño táctil es el apaisado: el retrato, el nombre y el avance quedan en una columna
## angosta a la izquierda, y el texto y los botones ocupan el resto.
var _apaisado: bool = false
var _nota_del_celular: String
## Dónde va cada control en apaisado y con qué letra, que es como lo trae la escena.
var _lugares_apaisados: Dictionary[Control, Rect2] = {}
var _progreso: Control
var _letras_apaisadas: Dictionary[Control, int] = {}


func _ready() -> void:
	visible = false
	set_process(false)
	_recortar_el_contenido()
	_volver.text = TEXTO_DE_VOLVER
	_volver.pressed.connect(_al_volver)
	_siguiente.pressed.connect(_al_avanzar)
	_nota_del_celular = _pie.text
	_progreso = Control.new()
	_progreso.draw.connect(_dibujar_el_progreso)
	_progreso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progreso.visible = false
	_marco.add_child(_progreso)
	_recordar_el_apaisado()
	LienzoDeManada.admitir_diseno_tactil(_marco)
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


## Deslizar sobre el texto en vertical hace lo mismo que los botones.
func _al_deslizar(recorrido: Vector2) -> void:
	if _instrucciones == null:
		return
	match _instrucciones.sentido_del_gesto(recorrido, LienzoDelTelefono.LADO_TOCABLE):
		1:
			_al_avanzar()
		-1:
			_al_volver()


## El sentido es hacia dónde avanza la lectura: 0 pinta sin movimiento.
func _pintar(sentido: int = 0) -> void:
	_terminar_el_deslizamiento()
	for anterior in _contenido.get_children():
		if sentido == 0:
			_contenido.remove_child(anterior)
			anterior.queue_free()
		else:
			anterior.reparent(_saliente, false)
	_saliente.position.y = _contenido.position.y
	_recuadro.volver_al_inicio()
	var numero := _instrucciones.paso_actual()
	_componer(_pasos[numero - 1])
	_retrato.visible = true
	_volver.disabled = not _instrucciones.se_puede_volver()
	_siguiente.text = (TEXTO_DE_COMENZAR if _instrucciones.en_el_ultimo() else TEXTO_DE_SIGUIENTE)
	FocoDeLaInterfaz.en_el_primero(self)
	_numeracion = "%d/%d" % [numero, _pasos.size()]
	_progreso.queue_redraw()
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
	if _vertical:
		_componer_en_globos(paso)
		return
	var altura := 0.0
	for mensaje in paso.textos:
		var cuerpo := _texto(
			_resaltar(mensaje.texto), Vector2(0, altura), _contenido.size.x, LETRA_DEL_TEXTO
		)
		altura += cuerpo.get_content_height() + SEPARACION_VERTICAL
	_imagen(SEPARADOR, Rect2(0, altura, 510, 2))
	var altura_de_la_foto := altura + 2.0 + SEPARACION_VERTICAL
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


func _caja_y_ticket(
	de_la_caja: Vector2, x_del_ticket: float, letra: int, escala: float = 1.0
) -> void:
	_imagen(CAJA, Rect2(de_la_caja, TAMANO_DE_LA_CAJA * escala))
	var titulo := _texto(
		"ticket",
		Vector2(x_del_ticket, de_la_caja.y),
		TAMANO_DEL_TICKET.x * escala * letra / LETRA_DE_LA_LEYENDA,
		letra,
		COLOR_DE_RESALTE
	)
	var del_ticket := Vector2(
		x_del_ticket, de_la_caja.y + titulo.get_content_height() + SEPARACION_VERTICAL
	)
	_imagen(TICKET, Rect2(del_ticket, TAMANO_DEL_TICKET * escala))


## Cada foto al ancho de la columna, con su leyenda en un globo pegado debajo. La columna es toda la
## ventana de lectura, o la que empieza en `izquierda` y mide `ancho`.
func _fotos_en_columna(
	fotos: Array[Mensaje], altura: float, izquierda: float = 0.0, ancho: float = -1.0
) -> float:
	if ancho < 0.0:
		ancho = _contenido.size.x
	var relleno := RELLENO_DEL_GLOBO
	for mensaje in fotos:
		var textura := mensaje.foto
		var alto := (
			BORDE_DE_LA_FOTO
			+ (ancho - BORDE_DE_LA_FOTO) * textura.get_height() / textura.get_width()
		)
		_marco_de_foto(textura, Rect2(izquierda, altura, ancho, alto))
		altura += alto
		var arriba := altura
		altura += relleno * 0.75
		var ficha: Dictionary = FOTOS[mensaje.identidad]
		var titulo := _texto(
			ficha["titulo"],
			Vector2(izquierda + relleno, altura),
			ancho - 2.0 * relleno,
			LienzoDelTelefono.LETRA_DE_LECTURA,
			COLOR_DE_RESALTE
		)
		altura += titulo.get_content_height()
		var sector := _texto(
			ficha["sector"],
			Vector2(izquierda + relleno, altura),
			ancho - 2.0 * relleno,
			LienzoDelTelefono.LETRA_DE_LECTURA,
			COLOR_DE_SECTOR
		)
		altura += sector.get_content_height()
		if mensaje.identidad == FOTO_DEL_LECTOR:
			altura += SEPARACION_VERTICAL
			var escala := ESCALA_DE_LA_CAJA_EN_VERTICAL
			_caja_y_ticket(
				Vector2(izquierda + relleno, altura),
				izquierda + relleno + TAMANO_DE_LA_CAJA.x * escala + SEPARACION_HORIZONTAL,
				LienzoDelTelefono.LETRA_DE_LECTURA,
				escala
			)
			altura += TAMANO_DE_LA_CAJA.y * escala
		altura += relleno
		_globo(Rect2(izquierda, arriba, ancho, altura - arriba), titulo, false)
		altura += SEPARACION_VERTICAL
	return altura


## Los mensajes del jefe como globos de chat, sin la tarjeta del apaisado: son los mismos que
## después quedan en el celular.
func _componer_en_globos(paso: InstruccionesDelJefe.Paso) -> void:
	var ancho := _contenido.size.x
	var con_fotos_al_costado := _apaisado and not paso.fotos.is_empty()
	var ancho_de_las_fotos := _ancho_de_las_fotos(paso) if con_fotos_al_costado else 0.0
	if con_fotos_al_costado:
		ancho -= ancho_de_las_fotos + SEPARACION_HORIZONTAL
	var altura := 0.0
	for mensaje in paso.textos:
		var texto := _texto(
			_resaltar(mensaje.texto),
			Vector2(RELLENO_DEL_GLOBO, altura + RELLENO_DEL_GLOBO),
			ancho - 2.0 * RELLENO_DEL_GLOBO,
			LienzoDelTelefono.LETRA_DE_LECTURA
		)
		var fin := texto.position.y + texto.get_content_height() + RELLENO_DEL_GLOBO
		_globo(Rect2(0, altura, ancho, fin - altura), texto)
		altura = fin + SEPARACION_VERTICAL
	var fin_de_las_fotos := 0.0
	if con_fotos_al_costado:
		fin_de_las_fotos = _fotos_en_columna(
			paso.fotos, 0.0, ancho + SEPARACION_HORIZONTAL, ancho_de_las_fotos
		)
	else:
		altura = _fotos_en_columna(paso.fotos, altura)
	var nota := _texto(
		"[center]%s[/center]" % _nota_del_celular,
		Vector2(0, altura),
		ancho,
		LienzoDelTelefono.LETRA_DE_LECTURA,
		COLOR_DE_SECTOR
	)
	_contenido.size.y = maxf(nota.position.y + nota.get_content_height(), fin_de_las_fotos)


## En apaisado táctil las fotos van a la derecha del texto, todas del mismo ancho. Empieza por el
## que deja a la más alta entera en la ventana junto a su leyenda, sin pasar de la mitad de la
## zona, y lo achica hasta que el texto y su nota entren sin desplazar, sin bajar de su mínimo.
func _ancho_de_las_fotos(paso: InstruccionesDelJefe.Paso) -> float:
	var alto_de_la_leyenda := 4.0 * LienzoDelTelefono.LETRA_DE_LECTURA
	var alto_maximo := _recuadro.size.y - alto_de_la_leyenda - BORDE_DE_LA_FOTO
	var ancho_maximo := _contenido.size.x / 2.0
	for mensaje in paso.fotos:
		var proporcion := float(mensaje.foto.get_width()) / mensaje.foto.get_height()
		ancho_maximo = minf(ancho_maximo, BORDE_DE_LA_FOTO + alto_maximo * proporcion)
	var ancho := ancho_maximo
	var minimo := _contenido.size.x * FRACCION_MINIMA_DE_LAS_FOTOS
	var alto_libre := _recuadro.size.y - _recuadro.alto_del_fundido
	while ancho > minimo:
		if _alto_del_texto(paso, _contenido.size.x - ancho - SEPARACION_HORIZONTAL) <= alto_libre:
			break
		ancho = maxf(minimo, ancho - _contenido.size.x / 20.0)
	return ancho


## Lo que mide, a `ancho`, el texto de un paso con su nota: los globos y lo que va debajo.
func _alto_del_texto(paso: InstruccionesDelJefe.Paso, ancho: float) -> float:
	var alto := 0.0
	for mensaje in paso.textos:
		alto += (
			_alto_de(_resaltar(mensaje.texto), ancho - 2.0 * RELLENO_DEL_GLOBO)
			+ 2.0 * RELLENO_DEL_GLOBO
			+ SEPARACION_VERTICAL
		)
	return alto + _alto_de("[center]%s[/center]" % _nota_del_celular, ancho)


func _alto_de(cuerpo: String, ancho: float) -> float:
	var medida := _texto(cuerpo, Vector2.ZERO, ancho, LienzoDelTelefono.LETRA_DE_LECTURA)
	var alto := medida.get_content_height()
	_contenido.remove_child(medida)
	medida.queue_free()
	return alto


## Un globo detrás de `primera`, la pieza que abre lo que envuelve.
func _globo(rectangulo: Rect2, primera: Control, esquinas_de_arriba: bool = true) -> void:
	var globo := Panel.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = COLOR_DEL_GLOBO
	estilo.set_border_width_all(6)
	estilo.border_color = COLOR_DEL_BORDE
	estilo.set_corner_radius_all(24)
	if not esquinas_de_arriba:
		estilo.corner_radius_top_left = 0
		estilo.corner_radius_top_right = 0
		estilo.border_width_top = 0
	globo.add_theme_stylebox_override("panel", estilo)
	globo.position = rectangulo.position
	globo.size = rectangulo.size
	globo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_contenido.add_child(globo)
	_contenido.move_child(globo, primera.get_index())


## Un segmento por paso; los leídos, resaltados.
func _dibujar_el_progreso() -> void:
	if _instrucciones == null:
		return
	var cuantos := _pasos.size()
	var ancho := (_progreso.size.x - SEPARACION_DEL_PROGRESO * (cuantos - 1)) / cuantos
	for indice in cuantos:
		var color := COLOR_DE_RESALTE
		if indice >= _instrucciones.paso_actual():
			color = Color(COLOR_DEL_BORDE, 0.3)
		var x := indice * (ancho + SEPARACION_DEL_PROGRESO)
		_progreso.draw_rect(Rect2(x, 0, ancho, _progreso.size.y), color)


## El recuadro recorta las dos placas: la que sale y la que entra.
func _recortar_el_contenido() -> void:
	_recuadro = Lectura.new()
	_recuadro.hoja = _contenido
	_recuadro.soltado.connect(_al_deslizar)
	_recuadro.fondo = COLOR_DE_LA_PERSIANA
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
		_recuadro,
		_contador,
		_pie,
		_botones,
		_volver,
		_siguiente,
		_retrato,
		_enrique.get_parent(),
		_progreso,
	]:
		_lugares_apaisados[control] = Rect2(control.position, control.size)
	for control: Control in [_volver, _siguiente, _pie, _contador]:
		_letras_apaisadas[control] = control.get_theme_font_size("font_size")


## Pone cada control en el lugar de la orientación. El contenido va adentro del recuadro.
func _disponer() -> void:
	var lugares := _lugares_apaisados
	var escala_del_retrato := ESCALA_DEL_RETRATO_EN_VERTICAL if _vertical else 1.0
	_pie.text = _nombre_del_jefe.text if _vertical else _nota_del_celular
	for control: Control in _letras_apaisadas:
		var letra := _letras_apaisadas[control]
		if _vertical:
			letra = LienzoDelTelefono.LETRA_DE_LECTURA
		if _vertical and control == _pie:
			letra = LienzoDelTelefono.LETRA_DE_TITULO
		control.add_theme_font_size_override("font_size", letra)
	if _vertical:
		var pantalla := get_viewport().get_visible_rect().size
		var franja := ControlesTactiles.franja_de_arriba(pantalla).end.y - _marco.position.y
		var arriba := maxf(
			ARRIBA_DEL_RETRATO, franja / _marco.scale.y + LienzoDelTelefono.SEPARACION
		)
		var pie := _marco.size.y - LienzoDelTelefono.AIRE - ALTO_DEL_BOTON
		var carril := LienzoDelTelefono.carril_de_lectura(_marco.size.x, MARGEN)
		var izquierda := carril.x
		var ancho := carril.y
		var de_la_columna := Vector2(izquierda, ancho)
		if _apaisado:
			arriba = LienzoDelTelefono.AIRE
			var total := minf(_marco.size.x - 2.0 * MARGEN, ANCHO_MAXIMO_DEL_CONJUNTO)
			var inicio_bloque := (_marco.size.x - total) / 2.0
			de_la_columna = Vector2(inicio_bloque, LienzoDelTelefono.ANCHO_DE_LA_BARRA_LATERAL)
			izquierda = de_la_columna.x + de_la_columna.y + MARGEN
			ancho = total - de_la_columna.y - MARGEN
		var busto := Vector2(_lugares_apaisados[_retrato].size.x, ALTO_DEL_BUSTO)
		var abajo_del_busto := arriba + ALTO_DEL_BUSTO * ESCALA_DEL_RETRATO_EN_VERTICAL
		var x_del_nombre := de_la_columna.x + busto.x * ESCALA_DEL_RETRATO_EN_VERTICAL + 40.0
		var ancho_del_nombre := de_la_columna.x + de_la_columna.y - x_del_nombre
		var inicio := arriba if _apaisado else abajo_del_busto + 40.0
		var oficina := _enrique.get_parent() as Control
		lugares = {
			_recuadro: Rect2(izquierda, inicio, ancho, pie - inicio - 32),
			_pie: Rect2(x_del_nombre, arriba + 8, ancho_del_nombre, 80.0),
			_contador: Rect2(x_del_nombre, arriba + 100.0, ancho_del_nombre, 64),
			_progreso:
			Rect2(
				x_del_nombre,
				abajo_del_busto - ALTO_DEL_PROGRESO,
				ancho_del_nombre,
				ALTO_DEL_PROGRESO
			),
			_botones: Rect2(izquierda, pie, ancho, ALTO_DEL_BOTON),
			_volver: Rect2(0, 0, ANCHO_DE_VOLVER, ALTO_DEL_BOTON),
			_siguiente:
			Rect2(ANCHO_DE_VOLVER + 24, 0, ancho - ANCHO_DE_VOLVER - 24, ALTO_DEL_BOTON),
			_retrato: Rect2(Vector2(de_la_columna.x, arriba), busto),
			oficina: Rect2(_lugares_apaisados[oficina].position, busto - Vector2(4, 0)),
		}
		if _apaisado:
			escala_del_retrato = _columna_apaisada(lugares, busto, de_la_columna, arriba, pie)
	_contador.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_LEFT if _vertical else HORIZONTAL_ALIGNMENT_RIGHT
	)
	_panel_de_mensajes.visible = not _vertical
	_progreso.visible = _vertical
	_recuadro.mouse_filter = Control.MOUSE_FILTER_STOP if _vertical else Control.MOUSE_FILTER_IGNORE
	_recuadro.alto_del_fundido = LienzoDelTelefono.AIRE if _apaisado else Lectura.ALTO_DEL_FUNDIDO
	_recuadro.volver_al_inicio()
	for control: Control in lugares:
		control.position = lugares[control].position
		# El ancho va primero: el alto mínimo de un texto partido sale de su ancho.
		control.size = Vector2(lugares[control].size.x, 0.0)
		control.update_minimum_size()
		control.size = lugares[control].size
	_contenido.size = _recuadro.size
	_retrato.scale = Vector2.ONE * escala_del_retrato


## En apaisado táctil la columna de la izquierda va de arriba a abajo: el retrato, el nombre, el
## contador y el avance, al pie. El retrato crece hasta usar el ancho de la columna o el alto que
## dejan los demás, y queda centrado en ella, debajo del botón de pausa, que sigue a la vista.
## Devuelve su escala.
func _columna_apaisada(
	lugares: Dictionary, busto: Vector2, columna: Vector2, arriba: float, pie: float
) -> float:
	var fondo := pie + ALTO_DEL_BOTON
	var avance := Rect2(columna.x, fondo - ALTO_DEL_PROGRESO, columna.y, ALTO_DEL_PROGRESO)
	var numero := Rect2(
		columna.x, avance.position.y - SEPARACION_DEL_PROGRESO - 64.0, columna.y, 64.0
	)
	_pie.size = Vector2(columna.y, 0.0)
	_pie.update_minimum_size()
	var alto_del_nombre := _pie.get_minimum_size().y
	var nombre := Rect2(
		columna.x,
		numero.position.y - SEPARACION_DEL_PROGRESO - alto_del_nombre,
		columna.y,
		alto_del_nombre
	)
	var pausa := ControlesTactiles.zona_de_la_salida(get_viewport().get_visible_rect().size)
	var pausa_en_marco_der := (pausa.end.x - _marco.position.x) / _marco.scale.x
	if pausa_en_marco_der > columna.x:
		arriba = maxf(
			arriba,
			(pausa.end.y - _marco.position.y) / _marco.scale.y + LienzoDelTelefono.SEPARACION
		)
	var libre := nombre.position.y - LienzoDelTelefono.SEPARACION - arriba
	var escala := minf(columna.y / busto.x, libre / busto.y)
	var ancho_del_retrato := busto.x * escala
	lugares[_pie] = nombre
	lugares[_contador] = numero
	lugares[_progreso] = avance
	lugares[_retrato] = Rect2(
		Vector2(columna.x + (columna.y - ancho_del_retrato) / 2.0, arriba), busto
	)
	return escala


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
	var tactil := LienzoDelTelefono.con_diseno_tactil(disponible)
	var apaisado := LienzoDelTelefono.es_apaisada_tactil(disponible)
	var anterior := _marco.size
	LienzoDeManada.ajustar(_marco, disponible)
	if tactil != _vertical or apaisado != _apaisado or (_vertical and anterior != _marco.size):
		_vertical = tactil
		_apaisado = apaisado
		_disponer()
		if _etapa != Etapa.OCULTA and _instrucciones != null:
			_recomponer()
	_fondo.size = disponible
	_fondo.modulate.a = _avance if _etapa == Etapa.ENTRANDO else 1.0
	if _etapa == Etapa.SALIENDO:
		_fondo.modulate.a = minf(1.0, _avance_al_salir + _avance)
	var derecha := disponible.x - _marco.position.x
	if _etapa == Etapa.ENTRANDO:
		_marco.position.x += derecha * pow(1.0 - _avance, 2.0)
	elif _etapa == Etapa.SALIENDO:
		var izquierda := -_marco.position.x - _marco.size.x * _marco.scale.x
		var inicio := derecha * pow(1.0 - _avance_al_salir, 2.0)
		_marco.position.x += lerpf(inicio, izquierda, _avance * _avance)
