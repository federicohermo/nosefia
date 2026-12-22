## El reloj del turno descuenta el tiempo real de ausencia sin duplicarlo, excluye la pausa manual
## y la retención, y cierra una sola vez aunque la ausencia cubra toda la noche.
extends GdUnitTestSuite


class RelojConTiempo:
	extends RelojDelTurno
	var ahora_usec: int = 1000000

	func _ahora_usec() -> int:
		return ahora_usec


var _turno: Turno


func after_test() -> void:
	get_tree().paused = false


func _reloj(segundos_reales: float) -> RelojConTiempo:
	var reloj: RelojConTiempo = auto_free(RelojConTiempo.new())
	reloj.set_process(false)
	add_child(reloj)
	_turno = Turno.new(Ritmo.escalar(segundos_reales), [])
	reloj.arrancar(_turno, [])
	return reloj


func test_diez_segundos_sin_cuadros_se_descuentan_sin_duplicarse() -> void:  # AC-SHF-021
	var reloj := _reloj(20.0)
	reloj.ahora_usec += 10000000
	reloj._process(0.0)
	assert_float(_turno.tiempo_restante()).is_equal_approx(Ritmo.escalar(10.0), 0.001)
	reloj.ahora_usec += 250000
	reloj._process(0.25)
	assert_float(_turno.tiempo_restante()).is_equal_approx(Ritmo.escalar(9.75), 0.001)


func test_ausencia_de_cero_no_descuenta_nada() -> void:  # AC-SHF-021
	var reloj := _reloj(20.0)
	reloj._process(0.0)
	assert_float(_turno.tiempo_restante()).is_equal_approx(Ritmo.escalar(20.0), 0.001)


func test_ausencias_repetidas_no_duplican_descuentos() -> void:  # AC-SHF-021
	var reloj := _reloj(30.0)
	reloj.ahora_usec += 4000000
	reloj._process(0.0)
	reloj.ahora_usec += 6000000
	reloj._process(0.0)
	reloj._process(0.0)
	assert_float(_turno.tiempo_restante()).is_equal_approx(Ritmo.escalar(20.0), 0.001)


func test_la_pausa_manual_excluye_la_ausencia_y_reanuda_el_reloj() -> void:  # AC-SHF-021
	var reloj := _reloj(20.0)
	get_tree().paused = true
	reloj.ahora_usec += 10000000
	get_tree().paused = false
	reloj.ahora_usec += 500000
	reloj._process(0.0)
	assert_float(_turno.tiempo_restante()).is_equal_approx(Ritmo.escalar(19.5), 0.001)


func test_ausencia_mientras_esta_retenido_no_descuenta() -> void:  # AC-SHF-023
	var reloj := _reloj(20.0)
	reloj.retener()
	reloj.ahora_usec += 15000000
	reloj._process(0.0)
	reloj.soltar()
	reloj.ahora_usec += 1000000
	reloj._process(0.0)
	assert_float(_turno.tiempo_restante()).is_equal_approx(Ritmo.escalar(19.0), 0.001)


func test_una_interfaz_detiene_el_turno_y_la_noche_sigue_en_curso() -> void:  # AC-SHF-169
	var reloj := _reloj(20.0)
	reloj.detener(true)
	reloj.ahora_usec += 10000000
	reloj._process(0.0)
	assert_bool(reloj.en_curso()).is_true()
	# Sin cuadros hasta cerrar la interfaz, como con la pestaña oculta.
	reloj.ahora_usec += 5000000
	reloj.detener(false)
	reloj.ahora_usec += 1000000
	reloj._process(0.0)
	assert_float(_turno.tiempo_restante()).is_equal_approx(Ritmo.escalar(19.0), 0.001)


func test_reanudar_sin_haber_detenido_no_pierde_tiempo() -> void:  # AC-SHF-021
	var reloj := _reloj(20.0)
	reloj.ahora_usec += 3000000
	reloj.detener(false)
	reloj._process(0.0)
	assert_float(_turno.tiempo_restante()).is_equal_approx(Ritmo.escalar(17.0), 0.001)


func test_abrir_una_interfaz_cobra_la_ausencia_previa() -> void:  # AC-SHF-021
	var reloj := _reloj(20.0)
	reloj.ahora_usec += 10000000
	reloj.detener(true)
	reloj.ahora_usec += 5000000
	reloj._process(0.0)
	reloj._process(0.0)
	assert_float(_turno.tiempo_restante()).is_equal_approx(Ritmo.escalar(10.0), 0.001)


func test_la_ausencia_previa_que_agota_el_turno_cierra_una_sola_vez() -> void:  # AC-SHF-021
	var reloj := _reloj(5.0)
	var cierres: Array[int] = []
	reloj.turno_cerrado.connect(func(cumplidas: int) -> void: cierres.append(cumplidas))
	reloj.ahora_usec += 10000000
	reloj.detener(true)
	reloj._process(0.0)
	reloj.detener(false)
	reloj.ahora_usec += 1000000
	reloj._process(0.0)
	assert_bool(_turno.cerrado()).is_true()
	assert_array(cierres).has_size(1)


func test_una_causa_no_reanuda_lo_que_detiene_otra() -> void:  # AC-SHF-168
	var reloj := _reloj(20.0)
	reloj.retener()
	reloj.detener(true)
	reloj.soltar()
	reloj.ahora_usec += 10000000
	reloj._process(0.0)
	reloj.retener()
	reloj.detener(false)
	reloj.ahora_usec += 10000000
	reloj._process(0.0)
	assert_float(_turno.tiempo_restante()).is_equal_approx(Ritmo.escalar(20.0), 0.001)
	reloj.soltar()
	reloj.ahora_usec += 1000000
	reloj._process(0.0)
	assert_float(_turno.tiempo_restante()).is_equal_approx(Ritmo.escalar(19.0), 0.001)


func test_ausencia_exacta_al_cierre_cierra_una_sola_vez() -> void:  # AC-SHF-021
	var reloj := _reloj(5.0)
	var cierres: Array[int] = []
	reloj.turno_cerrado.connect(func(cumplidas: int) -> void: cierres.append(cumplidas))
	reloj.ahora_usec += 5000000
	reloj._process(0.0)
	reloj.ahora_usec += 2000000
	reloj._process(0.0)
	assert_bool(_turno.cerrado()).is_true()
	assert_float(_turno.tiempo_restante()).is_zero()
	assert_array(cierres).has_size(1)


func test_una_ausencia_larga_cierra_una_sola_vez() -> void:  # AC-SHF-021
	var reloj := _reloj(5.0)
	var cierres: Array[int] = []
	reloj.turno_cerrado.connect(func(cumplidas: int) -> void: cierres.append(cumplidas))
	reloj.ahora_usec += 10000000
	reloj._process(0.0)
	reloj.ahora_usec += 1000000
	reloj._process(0.0)
	assert_bool(_turno.cerrado()).is_true()
	assert_float(_turno.tiempo_restante()).is_zero()
	assert_array(cierres).has_size(1)
