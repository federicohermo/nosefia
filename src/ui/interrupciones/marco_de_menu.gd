## El menú con diseño táctil va dentro del área segura del teléfono, con aire arriba y abajo. Cada
## bloque declara en la escena sus márgenes verticales y, si cambia de borde, las anclas desde las
## que se miden.
##
## Los bloques anclados arriba forman una columna, y la columna va centrada en el alto: el
## contenido no queda tirado hacia un borde. Un bloque estirado de arriba abajo, como una lista
## que se desplaza, ya llena el alto, y entonces no hay nada que centrar. Los anclados abajo, como
## VOLVER, quedan fijos en el pie. Un bloque con `a_sangre` es fondo: llega a los bordes de la
## pantalla, fuera del área segura.
##
## En apaisado táctil el lienzo es más ancho que alto, y las medidas verticales lo estiran: un
## bloque con `ancho_de_lectura` no pasa de `ANCHO_DE_LECTURA` y queda centrado.
class_name MarcoDeMenu
extends RefCounted

## Lo que ocupan arriba la pausa o la X y el celular de los controles táctiles, con aire, en el
## lienzo vertical. Ningún contenido empieza más arriba.
const FRANJA_TACTIL := 240.0


## `centrar` en falso deja la columna como la declara la escena: quien la retoca la centra después
## con `centrar_la_columna`.
static func ajustar(marco: Control, disponible: Vector2, centrar: bool = true) -> void:
	LienzoDeManada.ajustar(marco, disponible)
	var vertical := LienzoDelTelefono.con_diseno_tactil(disponible)
	var apaisado := LienzoDelTelefono.es_apaisada_tactil(disponible)
	dar_aire(marco, disponible)
	for bloque: Control in marco.get_children():
		if bloque.has_meta(&"solo_vertical"):
			bloque.visible = vertical
		if bloque.has_meta(&"a_sangre"):
			_llevar_a_los_bordes(bloque, marco, disponible)
		if not bloque.has_meta(&"margenes_verticales"):
			continue
		if not bloque.has_meta(&"margenes_apaisados"):
			bloque.set_meta(
				&"anclas_apaisadas",
				Vector4(
					bloque.anchor_left, bloque.anchor_top, bloque.anchor_right, bloque.anchor_bottom
				)
			)
			bloque.set_meta(
				&"margenes_apaisados",
				Vector4(
					bloque.offset_left, bloque.offset_top, bloque.offset_right, bloque.offset_bottom
				)
			)
		var anclas: Vector4 = bloque.get_meta(&"anclas_apaisadas")
		var margenes: Vector4 = bloque.get_meta(&"margenes_apaisados")
		if vertical:
			anclas = bloque.get_meta(&"anclas_verticales", anclas)
			margenes = bloque.get_meta(&"margenes_verticales")
		for lado: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			bloque.set_anchor(lado, anclas[lado], false, true)
		for lado: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			bloque.set_offset(lado, margenes[lado])
		if apaisado and bloque.has_meta(&"ancho_de_lectura"):
			_limitar_el_ancho(bloque, marco)
	if vertical and centrar:
		centrar_la_columna(marco)


## En apaisado táctil, «Volver» queda al pie de una columna fija a la izquierda, y `lista` ocupa el
## resto, dentro de los márgenes del marco y sin pasar de `ancho_maximo`: si sobra lugar, queda
## centrada en él. Va después de `ajustar`.
static func repartir_con_barra_lateral(
	marco: Control, lista: Control, volver: Control, ancho_maximo: float = INF
) -> void:
	var izquierda := LienzoDelTelefono.MARGEN_DEL_CONTENIDO
	var derecha := izquierda + LienzoDelTelefono.ANCHO_DE_LA_BARRA_LATERAL
	var abajo := LienzoDelTelefono.ABAJO_DEL_CONTENIDO
	var libre := marco.size.x - derecha - LienzoDelTelefono.MARGEN - izquierda
	var corrido := (libre - minf(libre, ancho_maximo)) / 2.0
	lista.offset_left = derecha + LienzoDelTelefono.MARGEN + corrido
	lista.offset_top = LienzoDelTelefono.ARRIBA_DEL_CONTENIDO
	lista.offset_right = -(izquierda + corrido)
	lista.offset_bottom = -abajo
	volver.anchor_left = 0.0
	volver.anchor_right = 0.0
	volver.offset_left = izquierda
	volver.offset_right = derecha
	volver.offset_top = -(abajo + LienzoDelTelefono.LADO_TOCABLE)
	volver.offset_bottom = -abajo


## `bloque` anclado a los dos costados no pasa de `ANCHO_DE_LECTURA`: queda centrado donde estaba.
static func _limitar_el_ancho(bloque: Control, marco: Control) -> void:
	var ancho := marco.size.x + bloque.offset_right - bloque.offset_left
	if bloque.anchor_left != 0.0 or bloque.anchor_right != 1.0:
		return
	if ancho <= LienzoDelTelefono.ANCHO_DE_LECTURA:
		return
	var corrido := (bloque.offset_left + bloque.offset_right) / 2.0
	var mitad := LienzoDelTelefono.ANCHO_DE_LECTURA / 2.0
	bloque.set_anchor(SIDE_LEFT, 0.5, false, true)
	bloque.set_anchor(SIDE_RIGHT, 0.5, false, true)
	bloque.offset_left = corrido - mitad
	bloque.offset_right = corrido + mitad


## Con el diseño táctil, `marco` deja libre `AIRE` arriba y abajo. Va después de
## `LienzoDeManada.ajustar`.
static func dar_aire(marco: Control, disponible: Vector2) -> void:
	if not LienzoDelTelefono.con_diseno_tactil(disponible):
		return
	marco.size.y -= 2.0 * LienzoDelTelefono.AIRE
	marco.position.y += LienzoDelTelefono.AIRE * marco.scale.y


## Con el contenido ya medido y después de `ajustar`: con el diseño táctil, `marco` mide lo que
## piden sus bloques y queda centrado, así que el título, el contenido y el pie van juntos. Lo que
## no entra deja el marco como estaba. `arriba`, en unidades del marco, es lo que tiene que quedar
## en la mitad de arriba de la pantalla.
static func compactar(marco: Control, disponible: Vector2, arriba: float = 0.0) -> void:
	if not LienzoDelTelefono.con_diseno_tactil(disponible):
		return
	var segura := LienzoDeManada.area_segura(disponible)
	var escala := marco.scale.y
	var maximo := segura.size.y / escala - 2.0 * LienzoDelTelefono.AIRE
	marco.size.y = minf(_alto_pedido(marco), maximo)
	var y := segura.position.y + (segura.size.y - marco.size.y * escala) / 2.0
	if arriba > 0.0:
		y = minf(y, disponible.y / 2.0 - arriba * escala)
	marco.position.y = y
	for bloque: Control in marco.get_children():
		if bloque.has_meta(&"a_sangre"):
			_llevar_a_los_bordes(bloque, marco, disponible)


## El alto que necesitan los bloques: lo que va arriba más lo del pie, o una lista estirada con
## todo su contenido.
static func _alto_pedido(marco: Control) -> float:
	var arriba := 0.0
	var lista := 0.0
	var pie := 0.0
	for bloque: Control in marco.get_children():
		if not bloque.visible or not bloque.has_meta(&"margenes_verticales"):
			continue
		if bloque.anchor_top == 1.0:
			pie = maxf(pie, -bloque.offset_top)
		elif bloque.anchor_bottom == 1.0:
			var contenido: Control = bloque.get_child(0) if bloque is ScrollContainer else bloque
			var alto := contenido.get_combined_minimum_size().y
			lista = maxf(lista, bloque.offset_top + alto - bloque.offset_bottom)
		else:
			var alto := maxf(
				bloque.offset_bottom - bloque.offset_top, bloque.get_combined_minimum_size().y
			)
			arriba = maxf(arriba, bloque.offset_top + alto)
	return maxf(lista, arriba + LienzoDelTelefono.SEPARACION + pie)


## Centra en el alto de `marco` los bloques visibles anclados arriba. Lo que mide cada uno es lo
## que declara la escena o lo que pide su contenido, si pide más.
static func centrar_la_columna(marco: Control) -> void:
	var columna: Array[Control] = []
	var arriba := INF
	var abajo := -INF
	for bloque: Control in marco.get_children():
		if not bloque.visible or not bloque.has_meta(&"margenes_verticales"):
			continue
		if bloque.anchor_top != bloque.anchor_bottom:
			return
		if bloque.anchor_top != 0.0:
			continue
		columna.append(bloque)
		var alto := maxf(
			bloque.offset_bottom - bloque.offset_top, bloque.get_combined_minimum_size().y
		)
		arriba = minf(arriba, bloque.offset_top)
		abajo = maxf(abajo, bloque.offset_top + alto)
	if columna.is_empty():
		return
	var corrimiento := (marco.size.y - (abajo - arriba)) / 2.0 - arriba
	for bloque: Control in columna:
		bloque.offset_top += corrimiento
		bloque.offset_bottom += corrimiento


## `bloque` va anclado a los cuatro bordes del marco; los márgenes lo estiran hasta los de la
## pantalla.
static func _llevar_a_los_bordes(bloque: Control, marco: Control, disponible: Vector2) -> void:
	var escala := marco.scale
	bloque.offset_left = -marco.position.x / escala.x
	bloque.offset_top = -marco.position.y / escala.y
	bloque.offset_right = (disponible.x - marco.position.x) / escala.x - marco.size.x
	bloque.offset_bottom = (disponible.y - marco.position.y) / escala.y - marco.size.y
