## Qué hace el juego con la partida según el estado de los dos lados, sin red y sin disco.
extends GdUnitTestSuite

const A := SincronizacionDeLaNube.Accion
const N := SincronizacionDeLaNube.EstadoDeLaNube


func test_al_iniciar_sesion_las_seis_combinaciones() -> void:  # AC-CLD-006
	assert_int(SincronizacionDeLaNube.al_iniciar_sesion(false, N.SIN_FILA)).is_equal(A.NADA)
	assert_int(SincronizacionDeLaNube.al_iniciar_sesion(false, N.FILA_SIN_PARTIDA)).is_equal(A.NADA)
	assert_int(SincronizacionDeLaNube.al_iniciar_sesion(false, N.FILA_CON_PARTIDA)).is_equal(
		A.BAJAR
	)
	assert_int(SincronizacionDeLaNube.al_iniciar_sesion(true, N.SIN_FILA)).is_equal(A.SUBIR)
	assert_int(SincronizacionDeLaNube.al_iniciar_sesion(true, N.FILA_SIN_PARTIDA)).is_equal(A.SUBIR)
	assert_int(SincronizacionDeLaNube.al_iniciar_sesion(true, N.FILA_CON_PARTIDA)).is_equal(
		A.PREGUNTAR
	)


func test_al_abrir_con_pendientes_manda_el_dispositivo() -> void:  # AC-CLD-017
	for nube: N in N.values():
		assert_int(SincronizacionDeLaNube.al_abrir(true, true, nube)).is_equal(A.SUBIR)
	assert_int(SincronizacionDeLaNube.al_abrir(true, false, N.FILA_CON_PARTIDA)).is_equal(
		A.BORRAR_LA_NUBE
	)
	assert_int(SincronizacionDeLaNube.al_abrir(true, false, N.FILA_SIN_PARTIDA)).is_equal(A.NADA)
	assert_int(SincronizacionDeLaNube.al_abrir(true, false, N.SIN_FILA)).is_equal(A.NADA)


func test_al_abrir_sin_pendientes_manda_la_nube() -> void:  # AC-CLD-017
	assert_int(SincronizacionDeLaNube.al_abrir(false, true, N.SIN_FILA)).is_equal(A.SUBIR)
	assert_int(SincronizacionDeLaNube.al_abrir(false, true, N.FILA_SIN_PARTIDA)).is_equal(
		A.BORRAR_LO_LOCAL
	)
	assert_int(SincronizacionDeLaNube.al_abrir(false, true, N.FILA_CON_PARTIDA)).is_equal(A.BAJAR)
	assert_int(SincronizacionDeLaNube.al_abrir(false, false, N.FILA_CON_PARTIDA)).is_equal(A.BAJAR)
	assert_int(SincronizacionDeLaNube.al_abrir(false, false, N.FILA_SIN_PARTIDA)).is_equal(A.NADA)
	assert_int(SincronizacionDeLaNube.al_abrir(false, false, N.SIN_FILA)).is_equal(A.NADA)


func test_una_partida_que_termino_en_otro_dispositivo_se_borra_y_no_se_sube() -> void:  # AC-CLD-018
	var accion := SincronizacionDeLaNube.al_abrir(false, true, N.FILA_SIN_PARTIDA)
	assert_int(accion).is_equal(A.BORRAR_LO_LOCAL)
	assert_int(accion).is_not_equal(A.SUBIR)
