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


## En la web el navegador ya descomprimió, y la nube expone `Content-Encoding`: descomprimir de
## nuevo hace fallar cada lectura de la tabla.
func test_el_pedido_no_descomprime_lo_que_el_navegador_ya_descomprimio() -> void:  # AC-CLD-009
	var transporte: TransporteDeLaNube = auto_free(TransporteDeLaNube.new())
	var pedido: HTTPRequest = auto_free(transporte.pedido_nuevo())
	assert_bool(pedido.accept_gzip).is_false()
	assert_float(pedido.timeout).is_equal(TransporteDeLaNube.TIEMPO_MAXIMO)


func test_el_aviso_de_una_falla_dice_que_paso_y_ningun_secreto() -> void:  # AC-CLD-020
	var cuerpo := '{"msg": "email rate limit exceeded", "access_token": "secreto"}'
	var url := "https://proyecto.supabase.co/auth/v1/otp?apikey=secreto"
	var aviso := TransporteDeLaNube.aviso_de_falla(
		HTTPClient.METHOD_POST, url, HTTPRequest.RESULT_SUCCESS, 429, cuerpo
	)
	assert_str(aviso).contains("POST")
	assert_str(aviso).contains("/auth/v1/otp")
	assert_str(aviso).contains("429")
	assert_str(aviso).contains("email rate limit exceeded")
	assert_str(aviso).not_contains("secreto")


func test_el_aviso_de_un_pedido_que_no_llego_dice_el_resultado() -> void:  # AC-CLD-020
	var aviso := TransporteDeLaNube.aviso_de_falla(
		HTTPClient.METHOD_GET,
		"https://proyecto.supabase.co/rest/v1/tabla",
		HTTPRequest.RESULT_TIMEOUT
	)
	assert_str(aviso).contains("GET")
	assert_str(aviso).contains(str(HTTPRequest.RESULT_TIMEOUT))
