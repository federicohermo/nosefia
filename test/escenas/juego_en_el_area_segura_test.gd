## La capa táctil del local en un teléfono con isla, en vertical y apaisado: los botones van
## dentro del área segura, la pausa y el celular arriba, y los avisos y el subtítulo no tapan los
## botones ni el cartel «DESLIZAR». La pausa abierta sobre un diálogo no lo deja a la vista.
extends "res://test/escenas/local_tactil.gd"

const Telefono := preload("res://test/area_segura_del_telefono.gd")
const VERTICAL := Vector2i(390, 844)
const BOTONES: Array[StringName] = [
	ControlesTactiles.SALIDA,
	ControlesTactiles.CELULAR,
	ControlesTactiles.AGARRAR,
	ControlesTactiles.AGACHARSE,
	ControlesTactiles.EXAMINAR,
	ControlesTactiles.INTERACTUAR,
]
const DICHO_LARGO := (
	"Gracias. Falta que me des una caja de fideos, dos de galletitas y la gaseosa grande, "
	+ "que la necesito para esta noche sin falta."
)


func before_test() -> void:
	super()
	Telefono.simular()


func after_test() -> void:
	AreaSegura.olvidar()
	super()


func _abrir_en(tamano: Vector2i) -> void:
	get_window().size = tamano
	await _abrir()
	(_almacen.get("_partida") as Partida).vista_deslizada = false
	await _enfocar(_balde)
	await _cuadros()


func _deslizar() -> Control:
	return _controles.get_node("Marco/Deslizar")


## Lo que ocupa el texto de un subtítulo que apoya abajo: sus renglones, no la caja entera.
func _texto_del_subtitulo(subtitulo: Label) -> Rect2:
	var caja := _rect(subtitulo)
	var renglones := subtitulo.get_line_count()
	var alto := (
		renglones * subtitulo.get_line_height() * subtitulo.get_global_transform().get_scale().y
	)
	return Rect2(caja.position.x, caja.end.y - alto, caja.size.x, alto)


func test_los_botones_van_dentro_del_area_segura_y_la_pausa_y_el_celular_arriba() -> void:
	for tamano: Vector2i in Telefono.TAMANOS + [TABLET_APAISADA]:
		await _abrir_en(tamano)
		var segura := Telefono.area(tamano).grow(0.5)
		for nombre: StringName in BOTONES:
			var caja := _rect(_control(nombre))
			(
				assert_bool(segura.encloses(caja))
				. override_failure_message("%s %s en %s" % [tamano, nombre, caja])
				. is_true()
			)
		for arriba: StringName in [ControlesTactiles.SALIDA, ControlesTactiles.CELULAR]:
			assert_float(_rect(_control(arriba)).get_center().y).is_less(tamano.y / 4.0)
		var deslizar := _rect(_deslizar())
		assert_bool(_deslizar().is_visible_in_tree()).is_true()
		assert_bool(segura.encloses(deslizar)).is_true()
		for nombre: StringName in BOTONES:
			assert_bool(_rect(_control(nombre)).intersects(deslizar)).is_false()
		_almacen.queue_free()
		await _cuadros()


func test_los_avisos_el_subtitulo_y_el_dialogo_no_tapan_los_botones_ni_deslizar() -> void:
	for tamano: Vector2i in Telefono.TAMANOS + [TABLET_APAISADA]:
		await _abrir_en(tamano)
		var avisos: PilaDeNotificaciones = _almacen.get_node("Interfaz/PilaDeNotificaciones")
		var hud: Hud = _almacen.get_node("Interfaz/Hud")
		avisos.avisar_pista()
		avisos.avisar_logro(Logros.Logro.values()[0])
		hud.pensar(DICHO_LARGO)
		for _cuadro: int in 30:
			await get_tree().process_frame
		var ocupado: Array[Rect2] = [_rect(_deslizar())]
		for nombre: StringName in BOTONES:
			if _control(nombre).is_visible_in_tree():
				ocupado.append(_rect(_control(nombre)))
		var tapan: Array[Rect2] = [_texto_del_subtitulo(hud.get_node("Subtitulo"))]
		hud.decir_comprador(DICHO_LARGO)
		await _cuadros()
		tapan.append(_rect(hud.get_node("Comprador")))
		for cartel: Control in avisos.find_children("*", "PanelContainer", true, false):
			if cartel.is_visible_in_tree():
				tapan.append(_rect(cartel))
		assert_int(tapan.size()).is_greater(1)
		var segura := Telefono.area(tamano).grow(0.5)
		for caja: Rect2 in tapan:
			(
				assert_bool(segura.encloses(caja))
				. override_failure_message("%s %s fuera de %s" % [tamano, caja, segura])
				. is_true()
			)
			for control: Rect2 in ocupado:
				(
					assert_bool(caja.intersects(control))
					. override_failure_message("%s %s tapa %s" % [tamano, caja, control])
					. is_false()
				)
		_almacen.queue_free()
		await _cuadros()


func test_la_pausa_sobre_un_dialogo_lo_oculta_y_al_reanudar_vuelve() -> void:
	await _abrir_en(VERTICAL)
	var hud: Hud = _almacen.get_node("Interfaz/Hud")
	var comprador: Control = hud.get_node("Comprador")
	hud.decir_comprador(DICHO_LARGO)
	await _cuadros()
	assert_bool(comprador.is_visible_in_tree()).is_true()
	var pausa: ControlDePausa = _almacen.get_node("Interfaz/ControlDePausa")
	pausa.pedir_esc()
	await _cuadros()
	assert_bool(get_tree().paused).is_true()
	assert_bool(comprador.is_visible_in_tree()).is_false()
	var menu: MenuDePausa = _almacen.get_node("Interfaz/MenuDePausa")
	var fallas := Telefono.fuera_del_area(menu, VERTICAL)
	assert_array(fallas).is_empty()
	pausa.reanudar()
	await _cuadros()
	assert_bool(comprador.is_visible_in_tree()).is_true()
