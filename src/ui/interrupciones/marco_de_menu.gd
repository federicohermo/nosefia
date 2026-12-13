## El menú en vertical llena el área segura del teléfono. Cada bloque declara en la escena sus
## márgenes verticales y, si cambia de borde, las anclas desde las que se miden.
##
## Los bloques anclados arriba forman una columna, y la columna va centrada en el alto: el
## contenido no queda tirado hacia un borde. Un bloque estirado de arriba abajo, como una lista
## que se desplaza, ya llena el alto, y entonces no hay nada que centrar. Los anclados abajo, como
## VOLVER, quedan fijos en el pie. Un bloque con `a_sangre` es fondo: llega a los bordes de la
## pantalla, fuera del área segura.
class_name MarcoDeMenu
extends RefCounted

## Lo que ocupan arriba la pausa o la X y el celular de los controles táctiles, con aire, en el
## lienzo vertical. Ningún contenido empieza más arriba.
const FRANJA_TACTIL := 240.0


## `centrar` en falso deja la columna como la declara la escena: quien la retoca la centra después
## con `centrar_la_columna`.
static func ajustar(marco: Control, disponible: Vector2, centrar: bool = true) -> void:
	LienzoDeManada.ajustar(marco, disponible)
	var vertical := LienzoDeManada.tamano_del_diseno(disponible) == LienzoDeManada.TAMANO_VERTICAL
	if vertical:
		var lugar := LienzoDeManada.area_segura(disponible)
		marco.size = lugar.size / marco.scale
		marco.position = lugar.position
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
	if vertical and centrar:
		centrar_la_columna(marco)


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
