## Lo que contestó la nube: sólo una respuesta 2xx con un cuerpo legible trae datos.
extends GdUnitTestSuite


func test_una_respuesta_2xx_es_exitosa() -> void:
	assert_bool(RespuestaDeLaNube.con(200, "{}").exitosa()).is_true()
	assert_bool(RespuestaDeLaNube.con(204, "").exitosa()).is_true()


func test_un_error_un_tiempo_agotado_y_una_ilegible_dan_el_mismo_resultado() -> void:  # AC-CLD-020
	assert_bool(RespuestaDeLaNube.con(500, "{}").exitosa()).is_false()
	assert_bool(RespuestaDeLaNube.con(401, "{}").exitosa()).is_false()
	assert_bool(RespuestaDeLaNube.fallida().exitosa()).is_false()
	assert_object(RespuestaDeLaNube.fallida().datos()).is_null()
	assert_object(RespuestaDeLaNube.con(500, "[1]").datos()).is_null()
	assert_object(RespuestaDeLaNube.con(200, "esto no es json {").datos()).is_null()


func test_el_cuerpo_legible_vuelve_leido() -> void:
	var datos: Variant = RespuestaDeLaNube.con(200, '[{"a": 1}]').datos()
	assert_bool(datos is Array).is_true()
	assert_int((datos as Array).size()).is_equal(1)
