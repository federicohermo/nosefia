## La unión de los logros de dos dispositivos: nada se pierde y unir con uno mismo no cambia nada.
extends GdUnitTestSuite

const L := Logros.Logro
const F := Partida.Final


func test_unir_junta_lo_ganado_en_los_dos_conjuntos() -> void:  # AC-CLD-011
	var del_dispositivo := Logros.new()
	del_dispositivo.desbloquear(L.REBELDE)
	del_dispositivo.descubrir_pista("P1")
	del_dispositivo.alcanzar_final(F.DESPEDIDO)
	var de_la_nube := Logros.new()
	de_la_nube.desbloquear(L.A_LA_BASURA)
	de_la_nube.descubrir_pista("P2")
	de_la_nube.alcanzar_final(F.LOCURA_PARANOICA)
	var unidos := del_dispositivo.unir(de_la_nube)
	assert_bool(unidos.desbloqueado(L.REBELDE)).is_true()
	assert_bool(unidos.desbloqueado(L.A_LA_BASURA)).is_true()
	assert_bool(unidos.pista_descubierta("P1")).is_true()
	assert_bool(unidos.pista_descubierta("P2")).is_true()
	assert_bool(unidos.final_alcanzado(F.DESPEDIDO)).is_true()
	assert_bool(unidos.final_alcanzado(F.LOCURA_PARANOICA)).is_true()
	assert_int(unidos.cantidad()).is_equal(6)
	# Ninguno de los dos cambia: la unión es una instancia aparte.
	assert_bool(del_dispositivo.desbloqueado(L.A_LA_BASURA)).is_false()
	assert_bool(de_la_nube.desbloqueado(L.REBELDE)).is_false()


func test_unir_un_conjunto_consigo_mismo_o_con_uno_vacio_lo_deja_igual() -> void:  # AC-CLD-011
	var logros := Logros.new()
	logros.desbloquear(L.REBELDE)
	logros.descubrir_pista("P1")
	logros.alcanzar_final(F.DESPEDIDO)
	assert_int(logros.unir(logros).cantidad()).is_equal(logros.cantidad())
	assert_int(logros.unir(Logros.new()).cantidad()).is_equal(logros.cantidad())
	assert_int(Logros.new().unir(logros).cantidad()).is_equal(logros.cantidad())
	assert_int(Logros.new().unir(Logros.new()).cantidad()).is_equal(0)
