## La franja que los puestos dejan libre arriba en vertical: sólo los botones, más los carteles
## mientras se ven.
extends GdUnitTestSuite

const ESCENA := "res://src/ui/pila_de_notificaciones.tscn"


func _pila_en(viewport: SubViewport) -> PilaDeNotificaciones:
	add_child(viewport)
	var pila: PilaDeNotificaciones = load(ESCENA).instantiate()
	viewport.add_child(pila)
	pila.set_process(false)
	return pila


func test_sin_carteles_la_pila_no_reserva_franja() -> void:  # AC-NTF-049
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = Vector2i(390, 844)
	var pantalla := Vector2(viewport.size)
	var pila := _pila_en(viewport)
	await get_tree().process_frame
	var botones := ControlesTactiles.franja_de_arriba(pantalla)
	assert_float(ControlesTactiles.franja_con_los_avisos(pantalla).end.y).is_equal(botones.end.y)
	pila.avisar_pista()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(ControlesTactiles.franja_con_los_avisos(pantalla).end.y).is_greater(botones.end.y)
	pila.vaciar()
	await get_tree().process_frame
	assert_float(ControlesTactiles.franja_con_los_avisos(pantalla).end.y).is_equal(botones.end.y)
