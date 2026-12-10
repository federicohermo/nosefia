## El transporte real no se ejerce contra la red en ningún test: acá se afirma lo que no la
## necesita. Qué hace el traductor con cada respuesta lo ejerce el doble de `test/`.
extends GdUnitTestSuite


func test_un_pedido_que_no_contesta_se_corta_antes_de_colgar_al_jugador() -> void:  # AC-CLD-020
	assert_float(TransporteDeLaNube.TIEMPO_MAXIMO).is_greater(0.0)
	assert_float(TransporteDeLaNube.TIEMPO_MAXIMO).is_less(30.0)


func test_el_transporte_es_un_nodo_que_cada_pedido_cuelga_de_si() -> void:
	var transporte: TransporteDeLaNube = auto_free(TransporteDeLaNube.new())
	assert_bool(transporte is Node).is_true()
	assert_int(transporte.get_child_count()).is_equal(0)
