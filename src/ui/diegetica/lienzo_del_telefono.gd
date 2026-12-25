## El lienzo táctil de todas las pantallas: menús, lecturas, puestos y celular. Ocupa el área
## segura entera y no deja bandas. Vale en vertical y en apaisado con el modo táctil; en apaisado de
## escritorio es el lienzo de Manada de siempre.
##
## Es la única escala de la interfaz táctil. Una unidad del lienzo mide un tercio de punto. Cada
## medida conserva su tamaño mientras el lado corto llegue a `ANCHO` en vertical o a
## `ALTO_MINIMO_APAISADO` en apaisado táctil. En una pantalla más chica el lienzo se achica entero.
## Una pantalla más grande tiene un lienzo más grande, no letras más grandes. Las medidas de abajo
## son las de todas las pantallas y ninguna trae las suyas.
class_name LienzoDelTelefono
extends RefCounted

const UNIDADES_POR_PUNTO := 3.0
## Sobre un lado corto mayor al de un teléfono grande (430 pt), el lienzo escala suavemente hasta
## `TOPE_DE_ESCALA`, coherente con el tope de `ControlesTactiles.UNIDAD_MAXIMA`.
const LADO_CORTO_DE_BASE := 430.0
const TOPE_DE_ESCALA := 1.30
## Lado corto mínimo del lienzo en vertical, 320 puntos. En un teléfono más angosto el lienzo se
## achica entero para que entre.
const ANCHO := 960.0
## Lado corto mínimo del lienzo en apaisado táctil, 300 puntos. En apaisado un navegador móvil
## deja menos de 320 puntos de alto, así que el piso baja para no achicar la interfaz.
const ALTO_MINIMO_APAISADO := 900.0
## 16 puntos: la letra más chica que se lee sin zoom.
const LETRA_DE_LECTURA := 48
const LETRA_DE_TITULO := 64
const LETRA_DESTACADA := 80
## 44 puntos: lo que un dedo acierta.
const LADO_TOCABLE := 132.0
const MARGEN := 48.0
const SEPARACION := 24.0
## 24 puntos: lo que queda libre arriba y abajo de los menús y las lecturas, para que no toquen
## los bordes del dispositivo.
const AIRE := 72.0
## Lo más ancho que va una lectura en apaisado táctil: más ancha, sus renglones no se siguen.
const ANCHO_DE_LECTURA := 1800.0
## Dónde empieza el contenido de un marco en apaisado táctil: el marco dibuja sus líneas a 40
## unidades del borde, y el contenido deja el margen adentro de ellas. Arriba, debajo de la
## cabecera, y abajo, encima del pie.
const MARGEN_DEL_CONTENIDO := 88.0
const ARRIBA_DEL_CONTENIDO := 150.0
const ABAJO_DEL_CONTENIDO := 84.0
## Lo que mide la columna fija de las pantallas con lista en apaisado táctil: sus secciones o
## «Volver», a la izquierda, mientras el contenido se desplaza a la derecha.
const ANCHO_DE_LA_BARRA_LATERAL := 600.0
## Lo que mide por lo menos cada celda de una grilla en apaisado táctil. Una grilla lleva 2 o 3.
const ANCHO_MINIMO_DE_LA_CELDA := 640.0
const COLUMNAS_MINIMAS := 2
const COLUMNAS_MAXIMAS := 3
## El borde de un botón, un campo o un panel mide al menos un píxel de la pantalla: con menos, el
## motor lo pinta a tramos y el botón parece abierto.
const PIXELES_DEL_BORDE := 1.0
const TEMA := preload("res://assets/ui/manada/tema.tres")

const _LETRA_APAISADA := &"letra_apaisada"
const _LUGAR_APAISADO := &"lugar_apaisado_del_telefono"
const _BORDE_DE_ESCRITORIO := &"borde_de_escritorio"

## El ancho que llevan hoy los bordes del tema: 0 si son los de escritorio.
static var _borde_puesto: int = 0


static func es_vertical(pantalla: Vector2) -> bool:
	return pantalla.x > 0.0 and pantalla.x < pantalla.y


## El diseño que le toca a `pantalla`: la única decisión, que las pantallas no repiten.
static func diseno_de(pantalla: Vector2) -> DisenoDeLaPantalla.Diseno:
	return DisenoDeLaPantalla.de(pantalla, DetectorDeModoDeEntrada.tactil_en_pantalla())


## Si `pantalla` es apaisada y está en modo táctil.
static func es_apaisada_tactil(pantalla: Vector2) -> bool:
	return diseno_de(pantalla) == DisenoDeLaPantalla.Diseno.APAISADO_TACTIL


## Dónde va una lectura en un lienzo de `ancho_del_marco` unidades, entre márgenes de `margen`:
## `x` es donde empieza e `y`, cuánto mide. En apaisado táctil el lienzo es más ancho que lo que se
## sigue leyendo, y la lectura queda centrada y no pasa de `ANCHO_DE_LECTURA`.
static func carril_de_lectura(ancho_del_marco: float, margen: float = MARGEN) -> Vector2:
	var ancho := minf(ancho_del_marco - 2.0 * margen, ANCHO_DE_LECTURA)
	return Vector2((ancho_del_marco - ancho) / 2.0, ancho)


## Si `pantalla` usa el diseño táctil: el vertical, o el apaisado con el modo táctil.
static func con_diseno_tactil(pantalla: Vector2) -> bool:
	return DisenoDeLaPantalla.es_tactil(diseno_de(pantalla))


## Cuántas columnas lleva una grilla de `ancho` unidades en apaisado táctil: las que entran con la
## celda mínima, entre `COLUMNAS_MINIMAS` y `COLUMNAS_MAXIMAS`.
static func columnas_de_la_grilla(ancho: float, separacion: float = SEPARACION) -> int:
	var entran := floori((ancho + separacion) / (ANCHO_MINIMO_DE_LA_CELDA + separacion))
	return clampi(entran, COLUMNAS_MINIMAS, COLUMNAS_MAXIMAS)


## Cuántas columnas hacen falta para que `filas` filas de `alto_de_la_fila` entren en `alto` sin
## desplazarse, entre `COLUMNAS_MINIMAS` y `COLUMNAS_MAXIMAS`. Si la última fila deja libre su celda
## de la derecha, allí cabe lo que va abajo a la derecha; si no, ese `al_pie` va debajo de las
## filas. 0 si no entran en el máximo.
static func columnas_que_entran(
	filas: int, alto_de_la_fila: float, alto: float, al_pie: float, separacion: float = SEPARACION
) -> int:
	for columnas: int in range(COLUMNAS_MINIMAS, COLUMNAS_MAXIMAS + 1):
		var renglones := ceili(float(filas) / columnas)
		var ocupado := renglones * alto_de_la_fila + (renglones - 1) * separacion
		if al_pie > 0.0 and filas % columnas == 0:
			ocupado += separacion + al_pie
		if ocupado <= alto:
			return columnas
	return 0


## Un estilo con el borde como único margen cambiaría el tamaño mínimo de lo que lo lleva, y ese
## tamaño no se recalcula al volver al tema de escritorio.
static func _tiene_todos_los_margenes(estilo: StyleBox) -> bool:
	for lado: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		if estilo.get_content_margin(lado) < 0.0:
			return false
	return true


## Cuánto mide el borde de un botón en unidades del lienzo, para que llegue a un píxel.
static func borde_en(escala: float) -> int:
	return ceili(PIXELES_DEL_BORDE / escala - 0.001)


## Ajusta `marco` al área segura de `pantalla` y dice si quedó con el diseño táctil.
static func ajustar(marco: Control, pantalla: Vector2) -> bool:
	var tactil := con_diseno_tactil(pantalla)
	var escala := escala_en(pantalla)
	_poner_el_borde(es_apaisada_tactil(pantalla), escala)
	if not tactil:
		marco.size = LienzoDeManada.TAMANO_DEL_DISENO
		LienzoDeManada.ajustar(marco, pantalla)
		return false
	var segura := LienzoDeManada.area_segura(pantalla)
	marco.size = segura.size / escala
	marco.scale = Vector2.ONE * escala
	marco.position = segura.position
	return true


## Los bordes del tema vuelven a los de escritorio. Los usa un test al terminar.
static func restaurar_el_borde() -> void:
	_poner_el_borde(false, 1.0)


## En apaisado táctil, los bordes del tema llevan al menos un píxel; después vuelven a los de
## escritorio. Se escriben en el propio tema y no en una copia: `AjusteDePreferencias` reconoce
## las pantallas por ese tema, y la letra y el brillo se aplican sobre él. Cada escritura sin
## agrupar avisa a todos los controles del tema (~60 veces en un solo cuadro): se deduplican los
## estilos y se bloquean sus señales para emitir un único cambio al terminar.
static func _poner_el_borde(apaisada_tactil: bool, escala: float) -> void:
	var ancho := borde_en(escala) if apaisada_tactil else 0
	if ancho == _borde_puesto:
		return
	_borde_puesto = ancho
	var vistos: Dictionary[StyleBoxFlat, bool] = {}
	var cambio := false
	TEMA.set_block_signals(true)
	for tipo: StringName in TEMA.get_stylebox_type_list():
		for nombre: StringName in TEMA.get_stylebox_list(tipo):
			var estilo := TEMA.get_stylebox(nombre, tipo) as StyleBoxFlat
			if estilo == null or vistos.has(estilo) or not _tiene_todos_los_margenes(estilo):
				continue
			vistos[estilo] = true
			if not estilo.has_meta(_BORDE_DE_ESCRITORIO):
				estilo.set_meta(_BORDE_DE_ESCRITORIO, _bordes_de(estilo))
			var de_escritorio: Array = estilo.get_meta(_BORDE_DE_ESCRITORIO)
			estilo.set_block_signals(true)
			for lado: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
				var propio: int = de_escritorio[lado]
				var nuevo := maxi(propio, ancho) if propio > 0 else propio
				if estilo.get_border_width(lado) != nuevo:
					estilo.set_border_width(lado, nuevo)
					cambio = true
			estilo.set_block_signals(false)
	TEMA.set_block_signals(false)
	if cambio:
		TEMA.emit_changed()


static func _bordes_de(estilo: StyleBoxFlat) -> Array:
	return [
		estilo.get_border_width(SIDE_LEFT),
		estilo.get_border_width(SIDE_TOP),
		estilo.get_border_width(SIDE_RIGHT),
		estilo.get_border_width(SIDE_BOTTOM),
	]


## Los píxeles de `pantalla` que ocupa una unidad del lienzo táctil. El mínimo se mide sobre el
## lado corto de la pantalla y no del área segura. Así la isla o el indicador de inicio no achican
## las letras. En pantallas con lado corto mayor a 430 pt escala suavemente hasta `TOPE_DE_ESCALA`.
static func escala_en(pantalla: Vector2) -> float:
	var densidad := AreaSegura.pixeles_por_punto(pantalla)
	var lado_corto := minf(pantalla.x, pantalla.y)
	var lado_corto_en_puntos := lado_corto / densidad if densidad > 0.0 else lado_corto
	var aumento := clampf(lado_corto_en_puntos / LADO_CORTO_DE_BASE, 1.0, TOPE_DE_ESCALA)
	var por_punto := densidad * aumento / UNIDADES_POR_PUNTO
	var minimo := ANCHO if es_vertical(pantalla) else ALTO_MINIMO_APAISADO
	return minf(por_punto, lado_corto / minimo)


## Lo que en el lienzo de `marco` dejan libre la franja de arriba y los botones de acción, con
## los márgenes de los costados. Con un puesto abierto los botones de acción no se ven: abajo
## queda sólo el margen.
static func libre(marco: Control, pantalla: Vector2, con_botones: bool = false) -> Rect2:
	var escala := marco.scale.y
	var franja := ControlesTactiles.franja_con_los_avisos(pantalla).end.y
	var arriba := (franja - marco.position.y) / escala + SEPARACION
	var abajo := marco.size.y - MARGEN
	if con_botones:
		abajo = (ControlesTactiles.zona_libre(pantalla).end.y - marco.position.y) / escala
	return Rect2(MARGEN, arriba, marco.size.x - 2.0 * MARGEN, abajo - arriba)


## Con el diseño táctil `texto` lleva `letra_tactil`; si no, la que trae la escena. `propiedad` es
## la del tema: la de un `RichTextLabel` es `normal_font_size`.
static func letra(
	texto: Control, letra_tactil: int, tactil: bool, propiedad: StringName = &"font_size"
) -> void:
	if not texto.has_meta(_LETRA_APAISADA):
		if not tactil:
			return
		texto.set_meta(_LETRA_APAISADA, texto.get_theme_font_size(propiedad))
	var apaisada: int = texto.get_meta(_LETRA_APAISADA)
	texto.add_theme_font_size_override(propiedad, letra_tactil if tactil else apaisada)


## Mientras `pantalla` use el diseño táctil, `control` ocupa `lugar`; si no, vuelve a donde estaba.
## `control` va anclado arriba a la izquierda. Se ubica por sus márgenes y no por su tamaño: un
## tamaño se recorta con el mínimo que el control tenía en el cuadro anterior y queda recortado.
static func colocar(control: Control, pantalla: Vector2, lugar: Rect2) -> void:
	if not control.has_meta(_LUGAR_APAISADO):
		# De los offsets de la escena y no del tamaño: un texto con autoajuste lo estira antes de
		# que el contenedor mida.
		var desde := Vector2(control.offset_left, control.offset_top)
		var hasta := Vector2(control.offset_right, control.offset_bottom)
		control.set_meta(_LUGAR_APAISADO, Rect2(desde, hasta - desde))
	var destino: Rect2 = lugar if con_diseno_tactil(pantalla) else control.get_meta(_LUGAR_APAISADO)
	control.offset_left = destino.position.x
	control.offset_top = destino.position.y
	control.offset_right = destino.end.x
	control.offset_bottom = destino.end.y
