## La cámara del jugador sigue a la forma de su pantalla: se abre en vertical y vuelve al girar.
extends GdUnitTestSuite

const JUGADOR := preload("res://src/escenas/jugador.tscn")


func test_girar_la_pantalla_abre_la_vista_y_la_devuelve() -> void:  # AC-PLY-211
	var ventana: SubViewport = auto_free(SubViewport.new())
	ventana.size = Vector2i(844, 390)
	add_child(ventana)
	var jugador: Node3D = JUGADOR.instantiate()
	ventana.add_child(jugador)
	var camara: Camera3D = jugador.get_node("Giro/Camara")
	var de_la_escena := camara.fov
	ventana.size = Vector2i(390, 844)
	assert_float(camara.fov).is_greater(de_la_escena)
	assert_float(camara.fov).is_equal_approx(
		CampoDeVision.vertical(de_la_escena, Vector2(390, 844)), 0.001
	)
	ventana.size = Vector2i(844, 390)
	assert_float(camara.fov).is_equal_approx(de_la_escena, 0.001)


func test_la_camara_que_nace_en_vertical_ya_abre_la_vista() -> void:  # AC-PLY-211
	var ventana: SubViewport = auto_free(SubViewport.new())
	ventana.size = Vector2i(390, 844)
	add_child(ventana)
	var camara := CamaraSegunLaPantalla.new()
	var de_la_escena := camara.fov
	ventana.add_child(camara)
	assert_float(camara.fov).is_greater(de_la_escena)
