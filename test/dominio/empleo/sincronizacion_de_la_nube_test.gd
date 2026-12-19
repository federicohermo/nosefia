## Qué hace el juego con la partida según el estado de los dos lados, sin red y sin disco.
extends GdUnitTestSuite

const A := SincronizacionDeLaNube.Accion
const N := SincronizacionDeLaNube.EstadoDeLaNube
const C := PartidaSerializada.Campo


func _clave(campo: C) -> String:
	return PartidaSerializada.clave(campo)


## Una partida con campos de todo tipo: números, listas y diccionarios anidados.
func _partida() -> Dictionary:
	return (
		PartidaSerializada
		. sanear(
			{
				_clave(C.JORNADA): 3,
				_clave(C.MEDIOS): 2,
				_clave(C.FALLAS): {"limpiar": 1, "reponer": 2},
				_clave(C.EXPEDIENTE): ["pista-1", "pista-2"],
				_clave(C.ELECCIONES): {"2": {"camino": "a", "hora": 4}},
				_clave(C.SEMILLA): 99,
			}
		)
	)


func _con(campo: C, valor: Variant) -> Dictionary:
	var partida := _partida()
	partida[_clave(campo)] = valor
	return partida


func test_al_iniciar_sesion_las_siete_combinaciones() -> void:  # AC-CLD-006
	assert_int(SincronizacionDeLaNube.al_iniciar_sesion(false, N.SIN_FILA)).is_equal(A.NADA)
	assert_int(SincronizacionDeLaNube.al_iniciar_sesion(false, N.FILA_SIN_PARTIDA)).is_equal(A.NADA)
	assert_int(SincronizacionDeLaNube.al_iniciar_sesion(false, N.FILA_CON_PARTIDA)).is_equal(
		A.BAJAR
	)
	assert_int(SincronizacionDeLaNube.al_iniciar_sesion(true, N.SIN_FILA)).is_equal(A.SUBIR)
	assert_int(SincronizacionDeLaNube.al_iniciar_sesion(true, N.FILA_SIN_PARTIDA)).is_equal(A.SUBIR)
	assert_int(SincronizacionDeLaNube.al_iniciar_sesion(true, N.FILA_CON_PARTIDA, true)).is_equal(
		A.NADA
	)
	assert_int(SincronizacionDeLaNube.al_iniciar_sesion(true, N.FILA_CON_PARTIDA, false)).is_equal(
		A.PREGUNTAR
	)


func test_la_misma_partida_no_mira_el_orden_los_defectos_ni_lo_ajeno() -> void:  # AC-CLD-009
	var local := _partida()
	var nube := {}
	var claves := local.keys()
	claves.reverse()
	for clave: String in claves:
		nube[clave] = local[clave]
	nube[_clave(C.FALLAS)] = {"reponer": 2, "limpiar": 1}
	nube.erase(_clave(C.MOPA_SECADA))
	nube.erase(_clave(C.NOTAS))
	nube["actualizada"] = "2026-12-18T03:00:00Z"
	assert_bool(SincronizacionDeLaNube.misma_partida(local, nube)).is_true()
	assert_bool(SincronizacionDeLaNube.misma_partida(nube, local)).is_true()


func test_en_la_misma_jornada_un_campo_distinto_es_otra_partida() -> void:  # AC-CLD-009
	var local := _partida()
	assert_bool(SincronizacionDeLaNube.misma_partida(local, _con(C.MEDIOS, 3))).is_false()
	assert_bool(SincronizacionDeLaNube.misma_partida(local, _con(C.SEMILLA, 100))).is_false()
	(
		assert_bool(SincronizacionDeLaNube.misma_partida(local, _con(C.EXPEDIENTE, ["pista-1"])))
		. is_false()
	)
	(
		assert_bool(
			SincronizacionDeLaNube.misma_partida(
				local, _con(C.ELECCIONES, {"2": {"camino": "b", "hora": 4}})
			)
		)
		. is_false()
	)
	assert_bool(SincronizacionDeLaNube.misma_partida(local, _con(C.JORNADA, 5))).is_false()


func test_sin_partida_de_un_lado_no_es_la_misma() -> void:  # AC-CLD-009
	assert_bool(SincronizacionDeLaNube.misma_partida({}, _partida())).is_false()
	assert_bool(SincronizacionDeLaNube.misma_partida(_partida(), {})).is_false()
	assert_bool(SincronizacionDeLaNube.misma_partida({}, {})).is_false()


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
	assert_int(SincronizacionDeLaNube.al_abrir(false, true, N.FILA_CON_PARTIDA)).is_equal(A.BAJAR)
	assert_int(SincronizacionDeLaNube.al_abrir(false, false, N.FILA_CON_PARTIDA)).is_equal(A.BAJAR)
	assert_int(SincronizacionDeLaNube.al_abrir(false, false, N.FILA_SIN_PARTIDA)).is_equal(A.NADA)
	assert_int(SincronizacionDeLaNube.al_abrir(false, false, N.SIN_FILA)).is_equal(A.NADA)


func test_una_partida_que_termino_en_otro_dispositivo_se_borra_y_no_se_sube() -> void:  # AC-CLD-018
	var accion := SincronizacionDeLaNube.al_abrir(false, true, N.FILA_SIN_PARTIDA)
	assert_int(accion).is_equal(A.BORRAR_LO_LOCAL)
