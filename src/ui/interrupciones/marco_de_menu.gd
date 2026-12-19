## El menú en vertical llega al pie del teléfono. Cada bloque declara en la escena sus
## márgenes verticales y, si cambia de borde, las anclas desde las que se miden.
class_name MarcoDeMenu
extends RefCounted

## Lo que ocupan arriba la pausa o la X y el celular de los controles táctiles, con aire, en el
## lienzo vertical. Ningún contenido empieza más arriba.
const FRANJA_TACTIL := 240.0


static func ajustar(marco: Control, disponible: Vector2) -> void:
	LienzoDeManada.ajustar(marco, disponible)
	var vertical := LienzoDeManada.tamano_del_diseno(disponible) == LienzoDeManada.TAMANO_VERTICAL
	if vertical:
		marco.size = disponible / marco.scale
		marco.position = Vector2.ZERO
	for bloque: Control in marco.get_children():
		if bloque.has_meta(&"solo_vertical"):
			bloque.visible = vertical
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
