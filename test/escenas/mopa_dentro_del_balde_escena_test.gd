## Integración en almacen.tscn de la mopa dentro del balde: arranque, meter, sacar, llevar y cierre.
extends GdUnitTestSuite

const AvanceDeDevolucion := preload("res://test/avance_de_devolucion.gd")
const RelojDePrueba := preload("res://test/reloj_de_prueba.gd")
const ReglasDelCierre := preload("res://src/dominio/almacen/reglas_del_cierre.gd")
const ESCENA := "res://src/escenas/almacen.tscn"
const DELTA := 1.0 / 60.0


func before_test() -> void:
	Guardado.new().borrar()


func after_test() -> void:
	Guardado.new().borrar()
	get_tree().paused = false


func _abrir(
	jornada: int = ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA, desde_guardado := false
) -> Node3D:
	var almacen: Node3D = auto_free(load(ESCENA).instantiate())
	almacen.set("compradores_de_la_apertura", func(_n: int) -> Array[Comprador]: return [])
	if not desde_guardado:
		almacen.set("_partida", Partida.desde({"jornada": jornada}))
	add_child(almacen)
	for _i in 4:
		await get_tree().physics_frame
	var persiana: PersianaDeLaNoche = almacen.get_node("Interfaz/PersianaDeLaNoche")
	persiana.terminar()
	almacen.get("_jugador").set_physics_process(false)
	almacen.get("_jugador").set_process(false)
	almacen.get("_limpieza").set_physics_process(false)
	return almacen


func _clic(almacen: Node3D, objetivo: Node3D, primario: bool = true) -> void:
	var jugador: Node3D = almacen.get("_jugador")
	jugador.set("_enfocado", objetivo)
	var evento := InputEventAction.new()
	evento.action = ReglasDeLosObjetos.ACCION_AGARRAR if primario else ReglasDelJugador.ACCION_USAR
	evento.pressed = true
	jugador.call("_unhandled_input", evento)


func _mopa_y_balde(almacen: Node3D) -> Array[Node3D]:
	return [almacen.get_node("Objetos/Mopa"), almacen.get_node("Objetos/Balde")]


func test_arranque_en_escena_y_entre_noches_deja_mopa_quieta_adentro() -> void:  # AC-CLN-080
	var almacen := await _abrir(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA)
	var par := _mopa_y_balde(almacen)
	var mopa: RigidBody3D = par[0]
	var balde: RigidBody3D = par[1]
	var limpiador: Limpiador = almacen.get("_limpiador")
	var agarre: Agarre = almacen.get("_agarre")
	for jornada: int in [
		ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA,
		AnomaliasDeLaJornada.JORNADA_SIN_AZUL,
		AnomaliasDeLaJornada.JORNADA_SIN_AZUL + 1,
	]:
		almacen.call("_al_abrir_la_jornada", jornada)
		assert_object(agarre.cuerpo_sostenido()).is_null()
		assert_bool(limpiador.piso().balde().tiene_mopa()).is_true()
		assert_bool(limpiador.piso().balde().tiene_agua()).is_false()
		assert_bool(limpiador.piso().mopa().esta_mojada()).is_false()
		assert_bool(balde.call("lleva_a", mopa)).is_true()
		assert_bool(mopa.freeze).is_true()
		var balde_inicio := balde.global_position
		var mopa_inicio := mopa.global_position
		for _i in 30:
			await get_tree().physics_frame
		assert_float(balde.global_position.distance_to(balde_inicio)).is_less(0.01)
		assert_float(mopa.global_position.distance_to(mopa_inicio)).is_less(0.01)
		assert_float(mopa.global_position.y).is_greater(balde.global_position.y)
		# Dejarla afuera, en la mano y mojada antes de la noche siguiente.
		_clic(almacen, mopa)
		limpiador.piso().mopa().enjuagar()
		assert_object(agarre.cuerpo_sostenido()).is_same(mopa)
		limpiador.piso().balde().llenar()
		limpiador.piso().balde().tenir(ReglasDeLaLimpieza.Agua.AMARILLO)
	# Transición real entre noches en la misma escena.
	var reloj: RelojDelTurno = almacen.get("_reloj")
	var partida: Partida = almacen.get("_partida")
	var pantalla: PantallaDeDevolucion = almacen.get_node("Interfaz/PantallaDeDevolucion")
	for tarea: Tarea in partida.obligatorias():
		tarea.completar()
	RelojDePrueba.avanzar_turno(reloj, Reglas.DURACION_DEL_TURNO)
	AvanceDeDevolucion.entregar(pantalla)
	pantalla.elegir()
	AvanceDeDevolucion.pasar_la_reflexion(pantalla)
	AvanceDeDevolucion.terminar_movimiento(pantalla)
	assert_bool(await AvanceDeDevolucion.esperar_la_noche_siguiente(almacen)).is_true()
	assert_object(agarre.cuerpo_sostenido()).is_null()
	assert_bool(limpiador.piso().balde().tiene_mopa()).is_true()
	assert_bool(limpiador.piso().balde().tiene_agua()).is_false()
	assert_bool(limpiador.piso().mopa().esta_mojada()).is_false()
	assert_bool(balde.call("lleva_a", mopa)).is_true()


func test_arranque_desde_guardado_en_jornada_con_limpieza_deja_mopa_adentro() -> void:  # AC-CLN-080
	(
		assert_bool(
			Guardado.new().escribir(
				PoliticaDeGuardado.datos(
					Partida.desde({"jornada": AnomaliasDeLaJornada.JORNADA_SIN_AZUL})
				)
			)
		)
		. is_true()
	)
	var almacen := await _abrir(AnomaliasDeLaJornada.JORNADA_SIN_AZUL, true)
	var par := _mopa_y_balde(almacen)
	var limpiador: Limpiador = almacen.get("_limpiador")
	assert_bool(limpiador.piso().balde().tiene_mopa()).is_true()
	assert_bool(limpiador.piso().balde().tiene_agua()).is_false()
	assert_bool(limpiador.piso().mopa().esta_mojada()).is_false()
	assert_bool(par[1].call("lleva_a", par[0])).is_true()


# AC-CLN-081 AC-CLN-022
func test_meter_mopa_en_balde_vacio_conserva_humedad_y_no_rechaza() -> void:
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa: Node3D = par[0]
	var balde: Node3D = par[1]
	var agarre: Agarre = almacen.get("_agarre")
	var limpiador: Limpiador = almacen.get("_limpiador")
	var guardadas: Array[int] = [0]
	limpiador.mopa_guardada.connect(func() -> void: guardadas[0] += 1)
	var rechazos: Array[ReglasDeLaLimpieza.Resultado] = []
	limpiador.uso_rechazado.connect(
		func(motivo: ReglasDeLaLimpieza.Resultado) -> void: rechazos.append(motivo)
	)
	_clic(almacen, mopa)
	assert_object(agarre.cuerpo_sostenido()).is_same(mopa)
	assert_bool(limpiador.piso().balde().tiene_mopa()).is_false()
	limpiador.piso().mopa().enjuagar()
	limpiador.piso().mopa().desgastar(2.0, 0.0)
	var carga_antes := limpiador.piso().mopa().carga_restante()
	_clic(almacen, balde)
	assert_object(agarre.cuerpo_sostenido()).is_null()
	assert_bool(limpiador.piso().balde().tiene_mopa()).is_true()
	assert_bool(balde.call("lleva_a", mopa)).is_true()
	assert_int(guardadas[0]).is_equal(1)
	assert_array(rechazos).is_empty()
	assert_int(limpiador.piso().mopa().agua()).is_equal(ReglasDeLaLimpieza.Agua.LIMPIA)
	assert_float(limpiador.piso().mopa().carga_restante()).is_equal(carga_antes)
	# También por la vía directa de `Limpiador.usar()` emite `mopa_guardada` y no rechazo.
	_clic(almacen, mopa)
	assert_bool(limpiador.piso().balde().tiene_mopa()).is_false()
	var resultado := limpiador.usar(mopa.get("datos").id, balde.get("datos").id)
	assert_int(resultado).is_equal(PisoDelLocal.MOPA_GUARDADA)
	assert_int(guardadas[0]).is_equal(2)
	assert_array(rechazos).is_empty()


# AC-CLN-022 AC-CLN-081 AC-CLN-085
func test_con_agua_el_izquierdo_la_mete_y_la_moja_y_sale_cargada() -> void:
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa: Node3D = par[0]
	var balde: Node3D = par[1]
	var agarre: Agarre = almacen.get("_agarre")
	var limpiador: Limpiador = almacen.get("_limpiador")
	var limpieza: Node3D = almacen.get("_limpieza")
	var jugador: Node3D = almacen.get("_jugador")
	_clic(almacen, mopa)
	limpiador.piso().balde().llenar()
	limpiador.piso().balde().tenir(ReglasDeLaLimpieza.Agua.AZUL)
	_clic(almacen, balde, false)
	limpiador.piso().balde().vaciar()
	limpiador.piso().balde().llenar()
	limpiador.piso().balde().tenir(ReglasDeLaLimpieza.Agua.ROSA)
	_clic(almacen, balde)
	assert_object(agarre.cuerpo_sostenido()).is_null()
	assert_bool(limpiador.piso().balde().tiene_mopa()).is_true()
	assert_bool(balde.call("lleva_a", mopa)).is_true()
	assert_int(limpiador.piso().balde().agua()).is_equal(ReglasDeLaLimpieza.Agua.ROSA)
	assert_int(limpiador.piso().mopa().agua()).is_equal(ReglasDeLaLimpieza.Agua.ROSA)
	assert_float(limpiador.piso().mopa().carga_restante()).is_equal(1.0)
	assert_that(mopa.call("color_de_la_carga")).is_equal(limpiador.piso().mopa().color())
	limpieza.call("_physics_process", ReglasDeLaLimpieza.DURACION_DE_LA_CARGA)
	assert_float(limpiador.piso().mopa().carga_restante()).is_equal(1.0)
	# Lo caminado mientras estaba adentro no se descuenta al sacarla.
	jugador.global_position += Vector3.RIGHT * ReglasDeLaLimpieza.RECORRIDO_DE_LA_CARGA
	_clic(almacen, mopa)
	limpieza.call("_physics_process", 0.0)
	assert_object(agarre.cuerpo_sostenido()).is_same(mopa)
	assert_bool(limpiador.piso().balde().tiene_mopa()).is_false()
	assert_bool(balde.call("lleva_a", mopa)).is_false()
	assert_int(limpiador.piso().balde().agua()).is_equal(ReglasDeLaLimpieza.Agua.ROSA)
	assert_int(limpiador.piso().mopa().agua()).is_equal(ReglasDeLaLimpieza.Agua.ROSA)
	assert_float(limpiador.piso().mopa().carga_restante()).is_equal(1.0)
	assert_that(mopa.call("color_de_la_carga")).is_equal(limpiador.piso().mopa().color())
	limpieza.call("_physics_process", ReglasDeLaLimpieza.DURACION_DE_LA_CARGA * 0.5)
	assert_float(limpiador.piso().mopa().carga_restante()).is_less(1.0)


## Cuántas veces se pide, de acá en más, el sonido de mojar la mopa.
func _mojadas_que_suenan(almacen: Node3D) -> Array[int]:
	var veces: Array[int] = [0]
	var reproductor: ReproductorDeSonidos = almacen.get_node(
		"Servicios/AudioDelAlmacen/Reproductor"
	)
	reproductor.sonido_pedido.connect(
		func(evento: EntradaSonora.Evento) -> void:
			if evento == EntradaSonora.Evento.MOPA_MOJADA:
				veces[0] += 1
	)
	return veces


# AC-AMB-025 AC-CLN-085
func test_meter_con_agua_suena_el_mojar_una_vez_sin_mojada_en_mano() -> void:
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa: Node3D = par[0]
	var balde: Node3D = par[1]
	var limpiador: Limpiador = almacen.get("_limpiador")
	var veces := _mojadas_que_suenan(almacen)
	_clic(almacen, mopa)
	limpiador.piso().balde().llenar()
	# La mojada en mano reacomoda el punto de carga del jugador; entrar al balde, no.
	var jugador: Node3D = almacen.get("_jugador")
	jugador.set("_largo_de_carga", -1.0)
	_clic(almacen, balde)
	assert_bool(limpiador.piso().balde().tiene_mopa()).is_true()
	assert_int(veces[0]).is_equal(1)
	assert_float(jugador.get("_largo_de_carga")).is_equal(-1.0)


# AC-AMB-025
func test_meter_en_balde_vacio_o_sin_lugar_no_suena_el_mojar() -> void:
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa: Node3D = par[0]
	var balde: Node3D = par[1]
	var agarre: Agarre = almacen.get("_agarre")
	var limpiador: Limpiador = almacen.get("_limpiador")
	var veces := _mojadas_que_suenan(almacen)
	_clic(almacen, mopa)
	_clic(almacen, balde)
	assert_bool(limpiador.piso().balde().tiene_mopa()).is_true()
	assert_int(veces[0]).is_equal(0)
	_clic(almacen, mopa)
	limpiador.piso().balde().llenar()
	var encierro: StaticBody3D = auto_free(StaticBody3D.new())
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3.ONE * 3.0
	forma.shape = caja
	encierro.add_child(forma)
	almacen.add_child(encierro)
	encierro.global_position = balde.global_position
	await get_tree().physics_frame
	_clic(almacen, balde)
	assert_object(agarre.cuerpo_sostenido()).is_same(mopa)
	assert_int(veces[0]).is_equal(0)


## La mayor amplitud de las ondas del balde en los próximos cuadros.
func _agitacion(agua: MeshInstance3D) -> float:
	var ondas: RefCounted = agua.get("_ondas")
	var mayor := float(ondas.call("amplitud"))
	for _i in 20:
		await get_tree().physics_frame
		mayor = maxf(mayor, float(ondas.call("amplitud")))
	return mayor


## Deja el agua quieta, y con la posición del balde ya muestreada.
func _calmar(agua: MeshInstance3D) -> void:
	agua.call("reiniciar")
	for _i in 5:
		await get_tree().physics_frame


# AC-CLN-085
func test_meter_y_sacar_la_mopa_agita_el_agua_del_balde() -> void:
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa: Node3D = par[0]
	var balde: Node3D = par[1]
	var agua: MeshInstance3D = balde.get("carga")
	var limpiador: Limpiador = almacen.get("_limpiador")
	_clic(almacen, mopa)
	limpiador.piso().balde().llenar()
	almacen.get("_limpieza").call("repintar")
	await _calmar(agua)
	assert_float(await _agitacion(agua)).is_zero()
	_clic(almacen, balde)
	assert_bool(limpiador.piso().balde().tiene_mopa()).is_true()
	assert_float(await _agitacion(agua)).is_greater(0.005)
	await _calmar(agua)
	assert_float(await _agitacion(agua)).is_zero()
	_clic(almacen, mopa)
	assert_bool(limpiador.piso().balde().tiene_mopa()).is_false()
	assert_float(await _agitacion(agua)).is_greater(0.005)


# AC-CLN-085
func test_sin_agua_o_sin_lugar_la_mopa_no_agita_el_balde() -> void:
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa: Node3D = par[0]
	var balde: Node3D = par[1]
	var agua: MeshInstance3D = balde.get("carga")
	var agarre: Agarre = almacen.get("_agarre")
	var limpiador: Limpiador = almacen.get("_limpiador")
	# La jornada arranca con la mopa adentro del balde vacío.
	assert_float(await _agitacion(agua)).is_zero()
	_clic(almacen, mopa)
	assert_float(await _agitacion(agua)).is_zero()
	_clic(almacen, balde)
	assert_bool(limpiador.piso().balde().tiene_mopa()).is_true()
	assert_float(await _agitacion(agua)).is_zero()
	assert_bool(agua.visible).is_false()
	_clic(almacen, mopa)
	limpiador.piso().balde().llenar()
	almacen.get("_limpieza").call("repintar")
	var encierro: StaticBody3D = auto_free(StaticBody3D.new())
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3.ONE * 3.0
	forma.shape = caja
	encierro.add_child(forma)
	almacen.add_child(encierro)
	# El encierro no empuja al balde: moverlo agitaría el agua.
	(balde as PhysicsBody3D).add_collision_exception_with(encierro)
	encierro.global_position = balde.global_position
	await _calmar(agua)
	_clic(almacen, balde)
	assert_object(agarre.cuerpo_sostenido()).is_same(mopa)
	assert_float(await _agitacion(agua)).is_zero()


# AC-CLN-085
func test_meter_la_mopa_mientras_el_balde_se_vacia_no_agita_el_agua() -> void:
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa: Node3D = par[0]
	var balde: Node3D = par[1]
	var agua: MeshInstance3D = balde.get("carga")
	var limpiador: Limpiador = almacen.get("_limpiador")
	_clic(almacen, mopa)
	limpiador.piso().balde().llenar()
	almacen.get("_limpieza").call("repintar")
	await _calmar(agua)
	limpiador.usar(ReglasDeLaLimpieza.ID_DEL_BALDE, ReglasDeLaLimpieza.ID_DEL_INODORO)
	assert_bool(limpiador.piso().balde().tiene_agua()).is_false()
	assert_bool(agua.visible).is_true()
	# El vaciado también mueve el agua: se mira el golpe del clic, sin avanzar un cuadro.
	var ondas: RefCounted = agua.get("_ondas")
	var antes: PackedFloat32Array = ondas.get("_velocidades").duplicate()
	_clic(almacen, balde)
	assert_bool(limpiador.piso().balde().tiene_mopa()).is_true()
	assert_array(ondas.get("_velocidades")).is_equal(antes)


# AC-CLN-082 AC-CLN-068
func test_bloqueos_con_mopa_adentro_por_clic_no_suenan_ni_sueltan() -> void:
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa: Node3D = par[0]
	var balde: Node3D = par[1]
	var jabon: Node3D = almacen.get_node("Objetos/JabonAmarillo")
	var lavatorio: Node3D = almacen.get_node("Estructura/vanitory/StaticBody3D")
	var inodoro: Node3D = almacen.get_node("Estructura/inodoro/StaticBody3D")
	var agarre: Agarre = almacen.get("_agarre")
	var limpiador: Limpiador = almacen.get("_limpiador")
	var aceptados: Array[String] = []
	limpiador.balde_llenado.connect(func() -> void: aceptados.append("llenar"))
	limpiador.balde_tenido.connect(
		func(_a: ReglasDeLaLimpieza.Agua) -> void: aceptados.append("tenir")
	)
	limpiador.balde_vaciado.connect(func() -> void: aceptados.append("vaciar"))
	var rechazos: Array[ReglasDeLaLimpieza.Resultado] = []
	limpiador.uso_rechazado.connect(
		func(r: ReglasDeLaLimpieza.Resultado) -> void: rechazos.append(r)
	)
	_clic(almacen, balde)
	assert_object(agarre.cuerpo_sostenido()).is_same(balde)
	_clic(almacen, lavatorio)
	assert_object(agarre.cuerpo_sostenido()).is_same(balde)
	assert_bool(limpiador.piso().balde().tiene_agua()).is_false()
	_clic(almacen, inodoro)
	assert_object(agarre.cuerpo_sostenido()).is_same(balde)
	assert_bool(limpiador.piso().balde().tiene_agua()).is_false()
	agarre.soltar(false)
	assert_bool(agarre.pedir_agarrar(jabon.get("datos"), jabon)).is_true()
	assert_object(agarre.cuerpo_sostenido()).is_same(jabon)
	_clic(almacen, balde, false)
	assert_object(agarre.cuerpo_sostenido()).is_same(jabon)
	assert_bool(limpiador.piso().balde().tiene_agua()).is_false()
	assert_bool(limpiador.piso().balde().tiene_mopa()).is_true()
	assert_bool(balde.call("lleva_a", mopa)).is_true()
	assert_array(aceptados).is_empty()
	(
		assert_array(rechazos)
		. contains_exactly(
			[
				ReglasDeLaLimpieza.Resultado.SIN_EFECTO,
				ReglasDeLaLimpieza.Resultado.SIN_EFECTO,
				ReglasDeLaLimpieza.Resultado.BALDE_VACIO,
			]
		)
	)


# AC-CLN-020 AC-CLN-033 AC-CLN-068 AC-CLN-085
func test_verter_jabon_con_mopa_adentro_tine_balde_y_mopa() -> void:
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa: Node3D = par[0]
	var balde: Node3D = par[1]
	var amarillo: Node3D = almacen.get_node("Objetos/JabonAmarillo")
	var rosa: Node3D = almacen.get_node("Objetos/JabonRosa")
	var agarre: Agarre = almacen.get("_agarre")
	var limpiador: Limpiador = almacen.get("_limpiador")
	_clic(almacen, mopa)
	limpiador.piso().balde().llenar()
	_clic(almacen, balde)
	assert_bool(limpiador.piso().balde().tiene_mopa()).is_true()
	assert_int(limpiador.piso().mopa().agua()).is_equal(ReglasDeLaLimpieza.Agua.LIMPIA)
	var tenidos: Array[ReglasDeLaLimpieza.Agua] = []
	var rechazos: Array[ReglasDeLaLimpieza.Resultado] = []
	var mojadas := _mojadas_que_suenan(almacen)
	limpiador.balde_tenido.connect(
		func(agua: ReglasDeLaLimpieza.Agua) -> void: tenidos.append(agua)
	)
	limpiador.uso_rechazado.connect(
		func(motivo: ReglasDeLaLimpieza.Resultado) -> void: rechazos.append(motivo)
	)
	assert_bool(agarre.pedir_agarrar(amarillo.get("datos"), amarillo)).is_true()
	_clic(almacen, balde, false)
	assert_object(agarre.cuerpo_sostenido()).is_same(amarillo)
	assert_bool(limpiador.piso().balde().tiene_mopa()).is_true()
	assert_bool(balde.call("lleva_a", mopa)).is_true()
	assert_int(limpiador.piso().balde().agua()).is_equal(ReglasDeLaLimpieza.Agua.AMARILLO)
	assert_int(limpiador.piso().mopa().agua()).is_equal(ReglasDeLaLimpieza.Agua.AMARILLO)
	assert_float(limpiador.piso().mopa().carga_restante()).is_equal(1.0)
	assert_that(mopa.call("color_de_la_carga")).is_equal(limpiador.piso().mopa().color())
	assert_that(balde.get("carga").call("color_de_la_superficie")).is_equal(
		limpiador.piso().balde().color()
	)
	assert_array(tenidos).contains_exactly([ReglasDeLaLimpieza.Agua.AMARILLO])
	assert_int(mojadas[0]).is_equal(0)
	agarre.soltar(false)
	assert_bool(agarre.pedir_agarrar(rosa.get("datos"), rosa)).is_true()
	_clic(almacen, balde, false)
	assert_array(rechazos).contains_exactly([ReglasDeLaLimpieza.Resultado.BALDE_YA_TENIDO])
	assert_int(limpiador.piso().balde().agua()).is_equal(ReglasDeLaLimpieza.Agua.AMARILLO)
	assert_int(limpiador.piso().mopa().agua()).is_equal(ReglasDeLaLimpieza.Agua.AMARILLO)
	agarre.soltar(false)
	_clic(almacen, mopa)
	assert_object(agarre.cuerpo_sostenido()).is_same(mopa)
	assert_int(limpiador.piso().mopa().agua()).is_equal(ReglasDeLaLimpieza.Agua.AMARILLO)
	assert_float(limpiador.piso().mopa().carga_restante()).is_equal(1.0)


func test_sacar_mopa_permite_llenar_tenir_y_vaciar() -> void:  # AC-CLN-083 AC-PLY-310
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa: Node3D = par[0]
	var balde: Node3D = par[1]
	var jabon: Node3D = almacen.get_node("Objetos/JabonAmarillo")
	var lavatorio: Node3D = almacen.get_node("Estructura/vanitory/StaticBody3D")
	var inodoro: Node3D = almacen.get_node("Estructura/inodoro/StaticBody3D")
	var agarre: Agarre = almacen.get("_agarre")
	var limpiador: Limpiador = almacen.get("_limpiador")
	var balde_antes := balde.global_position
	_clic(almacen, mopa)
	assert_object(agarre.cuerpo_sostenido()).is_same(mopa)
	assert_float(balde.global_position.distance_to(balde_antes)).is_less(0.01)
	assert_bool(limpiador.piso().balde().tiene_mopa()).is_false()
	assert_bool(balde.call("lleva_a", mopa)).is_false()
	agarre.soltar(false)
	assert_bool(agarre.pedir_agarrar(balde.get("datos"), balde)).is_true()
	_clic(almacen, lavatorio)
	assert_int(limpiador.piso().balde().agua()).is_equal(ReglasDeLaLimpieza.Agua.LIMPIA)
	agarre.soltar(false)
	assert_bool(agarre.pedir_agarrar(jabon.get("datos"), jabon)).is_true()
	_clic(almacen, balde, false)
	assert_int(limpiador.piso().balde().agua()).is_equal(ReglasDeLaLimpieza.Agua.AMARILLO)
	agarre.soltar(false)
	assert_bool(agarre.pedir_agarrar(balde.get("datos"), balde)).is_true()
	_clic(almacen, inodoro)
	assert_bool(limpiador.piso().balde().tiene_agua()).is_false()


func test_llevar_y_dejar_balde_con_mopa_adentro_y_cierre() -> void:  # AC-CLN-084 AC-PLY-310
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa: RigidBody3D = par[0]
	var balde: RigidBody3D = par[1]
	var jugador: CharacterBody3D = almacen.get("_jugador")
	var agarre: Agarre = almacen.get("_agarre")
	_clic(almacen, balde)
	assert_object(agarre.cuerpo_sostenido()).is_same(balde)
	var jabon: Node3D = almacen.get_node("Objetos/JabonAmarillo")
	assert_bool(agarre.pedir_agarrar(jabon.get("datos"), jabon)).is_false()
	var destino := Vector3(0.0, 0.09, 2.0)
	jugador.ubicar(Transform3D(Basis.IDENTITY, destino))
	jugador.call("_acomodar_las_manos", DELTA)
	await get_tree().physics_frame
	assert_float(mopa.global_position.distance_to(balde.global_position)).is_less(1.0)
	assert_int(mopa.collision_layer).is_zero()
	# Al cerrar con el balde y la mopa adentro en la mano, ambos cuentan como guardados.
	var estados_en_mano: Array[ReglasDelCierre.Estado] = almacen.call("_estados_del_cierre")
	var jornada := ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA
	assert_bool(ReglasDelCierre.hay_desorden(estados_en_mano, jornada)).is_false()
	assert_bool(ReglasDelCierre.hay_objetos_afuera(estados_en_mano)).is_false()
	# Al dejarlo en el local, ambos quedan juntos fuera del cuartito.
	agarre.soltar(false)
	for _i in 15:
		await get_tree().physics_frame
	assert_bool(balde.call("lleva_a", mopa)).is_true()
	assert_int(mopa.collision_layer).is_not_equal(0)
	assert_float(mopa.global_position.distance_to(balde.global_position)).is_less(1.0)
	assert_float(mopa.global_position.y).is_greater(balde.global_position.y)
	var estados_fuera: Array[ReglasDelCierre.Estado] = almacen.call("_estados_del_cierre")
	assert_array(ReglasDelCierre.clases_de_desorden(estados_fuera, jornada)).contains_exactly(
		[ReglasDelCierre.Clase.UTIL_DE_LIMPIEZA]
	)
	var utiles_en_local := 0
	for e: ReglasDelCierre.Estado in estados_fuera:
		if (
			e.clase == ReglasDelCierre.Clase.UTIL_DE_LIMPIEZA
			and e.habitacion != ReglasDelCierre.Habitacion.CUARTITO
		):
			utiles_en_local += 1
	assert_int(utiles_en_local).is_equal(2)


# AC-PLY-309 AC-PLY-310 AC-PLY-084
func test_referencia_en_escena_muestra_meter_y_mojar_y_agarrar() -> void:
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa: Node3D = par[0]
	var balde: Node3D = par[1]
	var jugador: Node3D = almacen.get("_jugador")
	var limpiador: Limpiador = almacen.get("_limpiador")
	var label: Label = almacen.get("_hud").get_node("Controles")
	jugador.set("_enfocado", mopa)
	jugador.call("_publicar_la_referencia")
	assert_str(label.text).contains("Agarrar")
	jugador.set("_enfocado", balde)
	jugador.call("_publicar_la_referencia")
	assert_str(label.text).contains("Agarrar")
	_clic(almacen, mopa)
	jugador.set("_enfocado", balde)
	jugador.call("_publicar_la_referencia")
	assert_str(label.text).contains("Meter")
	assert_str(label.text).not_contains("Mojar")
	assert_str(label.text).not_contains("Dejar")
	limpiador.piso().balde().llenar()
	jugador.call("_publicar_la_referencia")
	assert_str(label.text).contains("Mojar")
	assert_str(label.text).contains("Meter")


func test_balde_con_mopa_adentro_en_la_mano_se_resguarda_sin_expulsion() -> void:  # AC-CLN-084
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa: RigidBody3D = par[0]
	var balde: RigidBody3D = par[1]
	var jugador: CharacterBody3D = almacen.get("_jugador")
	_clic(almacen, balde)
	var inicio_balde := balde.global_position
	jugador.call("_acomodar_las_manos", DELTA)
	assert_bool(jugador.call("_cabe_el_util", balde)).is_true()
	assert_float(balde.global_position.distance_to(inicio_balde)).is_less(0.35)
	assert_float(mopa.global_position.distance_to(balde.global_position)).is_less(1.0)
	assert_bool(mopa.freeze).is_true()


func test_foco_real_distingue_mango_de_mopa_y_cuerpo_de_balde() -> void:  # AC-PLY-310
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa: Node3D = par[0]
	var balde: Node3D = par[1]
	var jugador: CharacterBody3D = almacen.get("_jugador")
	var camara: Camera3D = jugador.get_node("Giro/Camara")
	var pie := Vector3(balde.global_position.x - 1.1, 0.09, balde.global_position.z)
	jugador.ubicar(Transform3D(Basis.IDENTITY, pie))
	await get_tree().physics_frame
	await get_tree().physics_frame
	camara.look_at(balde.global_position + Vector3.UP * 0.05)
	await get_tree().physics_frame
	jugador.call("_leer_la_mira")
	assert_object(jugador.enfocado()).is_same(balde)
	camara.look_at(balde.global_position + Vector3.UP * 0.90)
	await get_tree().physics_frame
	jugador.call("_leer_la_mira")
	assert_object(jugador.enfocado()).is_same(mopa)


# AC-CLN-083 AC-CLN-084 AC-PLY-310
func test_cancelar_agarre_restaura_foco_de_la_mopa_y_permite_llenar() -> void:
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa: RigidBody3D = par[0]
	var balde: RigidBody3D = par[1]
	var lavatorio: Node3D = almacen.get_node("Estructura/vanitory/StaticBody3D")
	var jugador: CharacterBody3D = almacen.get("_jugador")
	var camara: Camera3D = jugador.get_node("Giro/Camara")
	var agarre: Agarre = almacen.get("_agarre")
	var limpiador: Limpiador = almacen.get("_limpiador")
	var limpieza: Node = almacen.get("_limpieza")
	_clic(almacen, balde)
	assert_object(agarre.cuerpo_sostenido()).is_same(balde)
	assert_int(mopa.collision_layer).is_zero()
	assert_bool(bool(balde.get("_contenido_oculto"))).is_true()
	jugador.call("_cancelar_agarre_actual")
	await get_tree().physics_frame
	assert_object(agarre.cuerpo_sostenido()).is_null()
	assert_int(mopa.collision_layer).is_not_equal(0)
	assert_bool(bool(balde.get("_contenido_oculto"))).is_false()
	var pie := Vector3(balde.global_position.x - 1.1, 0.09, balde.global_position.z)
	jugador.ubicar(Transform3D(Basis.IDENTITY, pie))
	await get_tree().physics_frame
	await get_tree().physics_frame
	camara.look_at(balde.global_position + Vector3.UP * 0.90)
	await get_tree().physics_frame
	jugador.call("_leer_la_mira")
	assert_object(jugador.enfocado()).is_same(mopa)
	_clic(almacen, mopa)
	assert_object(agarre.cuerpo_sostenido()).is_same(mopa)
	assert_bool(limpiador.piso().balde().tiene_mopa()).is_false()
	agarre.soltar(false)
	assert_bool(agarre.pedir_agarrar(balde.get("datos"), balde)).is_true()
	_clic(almacen, lavatorio)
	assert_bool(limpiador.piso().balde().tiene_agua()).is_true()
	# Reiniciar también limpia el indicador `_contenido_oculto`.
	balde.set("_contenido_oculto", true)
	limpieza.call("reiniciar")
	assert_bool(bool(balde.get("_contenido_oculto"))).is_false()


func _mallas_delante_de_camara(camara: Camera3D, mallas: Array[MeshInstance3D]) -> bool:
	for parte: MeshInstance3D in mallas:
		if parte == null or parte.mesh == null:
			continue
		var limites := parte.get_aabb()
		for indice in 8:
			if camara.to_local(parte.to_global(limites.get_endpoint(indice))).z >= -camara.near:
				return false
	return true


# AC-CLN-084 AC-PLY-310
func test_cancelar_descarta_apoyo_con_solo_mango_visible_y_permite_reagarrar() -> void:
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa: RigidBody3D = par[0]
	var balde: RigidBody3D = par[1]
	var jugador: CharacterBody3D = almacen.get("_jugador")
	var camara: Camera3D = jugador.get_node("Giro/Camara")
	var agarre: Agarre = almacen.get("_agarre")
	var centro := balde.global_position
	var pose_encerrada := balde.global_transform
	var pie := Vector3(centro.x, 0.103, centro.z - 1.0)
	jugador.ubicar(Transform3D(Basis.IDENTITY, pie))
	await get_tree().physics_frame
	var mascara := int(jugador.call("_mascara_de_cancelacion", balde))
	_clic(almacen, balde)
	assert_object(agarre.cuerpo_sostenido()).is_same(balde)
	# Rodear la pose original con paredes de ~1.17 m que tapan el balde (tope ~0.61 m)
	# desde todo puesto alcanzable, pero dejan asomar el mango de la mopa (tope ~1.38 m).
	for offset: Vector3 in [
		Vector3(0.30, 0.39, 0.0),
		Vector3(-0.30, 0.39, 0.0),
		Vector3(0.0, 0.39, 0.30),
		Vector3(0.0, 0.39, -0.30),
	]:
		var pared: StaticBody3D = auto_free(StaticBody3D.new())
		pared.collision_layer = 1
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(0.08, 1.05, 0.68) if absf(offset.x) > 0.1 else Vector3(0.68, 1.05, 0.08)
		forma.shape = caja
		pared.add_child(forma)
		almacen.add_child(pared)
		pared.global_position = centro + offset
	await get_tree().physics_frame
	# El mango queda visible por encima de la barrera.
	var ojo := camara.global_position
	var punta_mango := centro + Vector3(0.0, 1.05, 0.0)
	var rayo_mango := PhysicsRayQueryParameters3D.create(
		ojo, punta_mango, 1, [jugador.get_rid(), balde.get_rid(), mopa.get_rid()]
	)
	(
		assert_bool(jugador.get_world_3d().direct_space_state.intersect_ray(rayo_mango).is_empty())
		. is_true()
	)
	var estado_bfs: Dictionary = jugador.call("_nuevo_estado_alcanzable")
	(
		assert_bool(
			jugador.call(
				"_pose_de_cancelacion_valida", balde, pose_encerrada, mascara, estado_bfs, true
			)
		)
		. is_false()
	)
	jugador.call("_cancelar_agarre_actual")
	await get_tree().physics_frame
	assert_object(agarre.cuerpo_sostenido()).is_null()
	assert_float(balde.global_position.distance_to(pose_encerrada.origin)).is_greater(0.35)
	assert_bool(balde.call("lleva_a", mopa)).is_true()
	camara.look_at(balde.to_global(Vector3(0.15, 0.0, 0.0)))
	await get_tree().physics_frame
	jugador.call("_leer_la_mira")
	assert_object(jugador.enfocado()).is_same(balde)
	_clic(almacen, balde)
	assert_object(agarre.cuerpo_sostenido()).is_same(balde)


# AC-CLN-084
func test_giro_retraccion_y_apoyo_respetan_el_mango_bajo_obstaculo() -> void:
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa: RigidBody3D = par[0]
	var balde: RigidBody3D = par[1]
	var jugador: CharacterBody3D = almacen.get("_jugador")
	var camara: Camera3D = jugador.get_node("Giro/Camara")
	var control: ControlDelJugador = jugador.get("_control")
	var agarre: Agarre = almacen.get("_agarre")
	var padre_mopa := mopa.get_parent()
	var mallas: Array[MeshInstance3D] = [
		balde.get("malla") as MeshInstance3D, mopa.get("malla") as MeshInstance3D
	]
	_clic(almacen, balde)
	jugador.ubicar(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.09, 2.0)))
	jugador.call("_acomodar_las_manos", DELTA)
	await get_tree().physics_frame
	assert_object(mopa.get_parent()).is_same(padre_mopa)
	# Estante fino que solo corta el mango (muy arriba del borde del balde: +0.348 m).
	var estante: StaticBody3D = auto_free(StaticBody3D.new())
	estante.collision_layer = 1
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(1.6, 0.08, 1.4)
	forma.shape = caja
	estante.add_child(forma)
	almacen.add_child(estante)
	estante.global_position = balde.global_position + Vector3(0.0, 0.85, 0.0)
	await get_tree().physics_frame
	assert_bool(jugador.call("_cabe_el_util", balde)).is_false()
	# Con base vertical y la mirada abajo, el mango se acerca más al near que el balde solo.
	camara.rotation.x = -0.65
	camara.force_update_transform()
	var vertical: Basis = balde.call("_base_vertical", camara)
	var d_con_mopa := float(balde.call("distancia_minima_de_camara", camara, vertical))
	balde.call("sacar_util", false)
	var d_sin_mopa := float(balde.call("distancia_minima_de_camara", camara, vertical))
	assert_bool(balde.call("guardar_util", mopa)).is_true()
	assert_float(d_con_mopa).is_greater(d_sin_mopa)
	camara.rotation.x = 0.0
	camara.force_update_transform()
	# Girar con el obstáculo: conserva agarre, ambas mallas delante del near y sin penetración.
	control.girar(Vector2(180.0, 0.0))
	control.avanzar_el_dibujo(1.0)
	jugador.call("_aplicar_la_rotacion")
	jugador.call("_acomodar_las_manos", DELTA)
	await get_tree().physics_frame
	assert_object(agarre.cuerpo_sostenido()).is_same(balde)
	assert_bool(balde.call("lleva_a", mopa)).is_true()
	assert_object(mopa.get_parent()).is_same(padre_mopa)
	assert_bool(balde.call("cabe_delante_de_la_camara", camara)).is_true()
	assert_bool(_mallas_delante_de_camara(camara, mallas)).is_true()
	assert_bool(jugador.call("_cabe_el_util", balde)).is_true()
	# Al apoyar debajo del estante con la máscara restaurada, mirar bajo el borde al mismo piso.
	estante.global_position = Vector3(0.0, 0.90, 0.6)
	var piso_bajo := Vector3(0.0, 0.102, 0.6)
	jugador.ubicar(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.103, 1.8)))
	camara.position.y = 0.60
	await get_tree().physics_frame
	camara.look_at(piso_bajo)
	await get_tree().physics_frame
	var mascara_previa := balde.collision_mask
	balde.collision_mask = int(balde.get("_mascara_de_origen"))
	var golpe: Dictionary = jugador.call("_golpe_de_la_mira", balde)
	assert_bool(golpe.is_empty()).is_false()
	assert_float(float(golpe["position"].y)).is_less(estante.global_position.y)
	assert_bool(jugador.call("_apoyar_derecho_sobre_lo_mirado", balde)).is_false()
	# Sin la mopa adentro, el balde solo cabe sobre el mismo piso enfocado.
	balde.call("sacar_util", false)
	assert_bool(jugador.call("_apoyar_derecho_sobre_lo_mirado", balde)).is_true()
	balde.collision_mask = mascara_previa


# AC-CLN-084
func test_validar_devolucion_con_unico_apoyo_no_bloquea_por_la_mopa() -> void:
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa: RigidBody3D = par[0]
	var balde: RigidBody3D = par[1]
	var jugador: CharacterBody3D = almacen.get("_jugador")
	assert_int(mopa.collision_layer).is_not_equal(0)
	var pose_origen := balde.global_transform
	var mascara := int(jugador.call("_mascara_de_cancelacion", balde))
	var pie := Vector3(balde.global_position.x, 0.103, balde.global_position.z - 1.0)
	jugador.ubicar(Transform3D(Basis.IDENTITY, pie))
	await get_tree().physics_frame
	# Con la mopa enfocable y el apoyo libre, la pose original se acepta.
	var estado_libre: Dictionary = jugador.call("_nuevo_estado_alcanzable")
	(
		assert_bool(
			jugador.call(
				"_pose_de_cancelacion_valida", balde, pose_origen, mascara, estado_libre, true
			)
		)
		. is_true()
	)
	# Al bloquear directamente el apoyo original, se rechaza aunque existan otros lugares.
	var bloqueo: StaticBody3D = auto_free(StaticBody3D.new())
	bloqueo.collision_layer = 1
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.50, 0.80, 0.50)
	forma.shape = caja
	bloqueo.add_child(forma)
	almacen.add_child(bloqueo)
	bloqueo.global_position = pose_origen.origin + Vector3(0.0, 0.20, 0.0)
	await get_tree().physics_frame
	var estado_bloqueado: Dictionary = jugador.call("_nuevo_estado_alcanzable")
	(
		assert_bool(
			jugador.call(
				"_pose_de_cancelacion_valida", balde, pose_origen, mascara, estado_bloqueado, true
			)
		)
		. is_false()
	)
	# Al liberar el apoyo original, vuelve a aceptarse con la mopa enfocable.
	forma.disabled = true
	await get_tree().physics_frame
	assert_int(mopa.collision_layer).is_not_equal(0)
	var estado_restaurado: Dictionary = jugador.call("_nuevo_estado_alcanzable")
	(
		assert_bool(
			jugador.call(
				"_pose_de_cancelacion_valida", balde, pose_origen, mascara, estado_restaurado, true
			)
		)
		. is_true()
	)


# AC-PLY-275
func test_icono_tactil_de_meter_y_mojar_muestra_la_mopa() -> void:
	var icono_meter := BotonesTactiles.icono(
		BotonesTactiles.Boton.AGARRAR,
		[ReferenciaDeControles.Linea.METER],
		ReferenciaDeControles.Familia.MOPA,
		ReferenciaDeControles.Familia.BALDE
	)
	var icono_mojar := BotonesTactiles.icono(
		BotonesTactiles.Boton.INTERACTUAR,
		[ReferenciaDeControles.Linea.MOJAR],
		ReferenciaDeControles.Familia.MOPA,
		ReferenciaDeControles.Familia.BALDE
	)
	assert_int(icono_meter).is_equal(BotonesTactiles.Icono.MOPA)
	assert_int(icono_mojar).is_equal(BotonesTactiles.Icono.MOPA)


# AC-CLN-042 AC-CLN-084
func test_cierre_en_umbral_del_cuartito_usa_habitacion_del_balde_para_la_mopa() -> void:
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa: RigidBody3D = par[0]
	var balde: RigidBody3D = par[1]
	var habitaciones: Node3D = almacen.get("_habitaciones")
	var jornada := ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA
	var umbral := Vector3(8.002773, 0.26, -13.960002)
	var cruzo_al_deposito := false
	for giro_y: float in [PI / 2.0, -PI / 2.0]:
		balde.global_transform = Transform3D(Basis(Vector3.UP, giro_y), umbral)
		balde.call("sincronizar_contenido")
		assert_int(habitaciones.call("de", balde.global_position)).is_equal(
			ReglasDelCierre.Habitacion.CUARTITO
		)
		if habitaciones.call("de", mopa.global_position) == ReglasDelCierre.Habitacion.DEPOSITO:
			cruzo_al_deposito = true
		var estados: Array[ReglasDelCierre.Estado] = almacen.call("_estados_del_cierre")
		assert_bool(ReglasDelCierre.hay_desorden(estados, jornada)).is_false()
		assert_bool(ReglasDelCierre.hay_objetos_afuera(estados)).is_false()
		for estado: ReglasDelCierre.Estado in estados:
			if estado.clase == ReglasDelCierre.Clase.UTIL_DE_LIMPIEZA:
				assert_int(estado.habitacion).is_equal(ReglasDelCierre.Habitacion.CUARTITO)
	assert_bool(cruzo_al_deposito).is_true()
	# Al sacar la mopa y dejarla del lado del depósito, vuelve a contar su propia posición.
	balde.call("sacar_util")
	mopa.global_position = Vector3(7.78, 0.96, -13.960002)
	assert_int(habitaciones.call("de", mopa.global_position)).is_equal(
		ReglasDelCierre.Habitacion.DEPOSITO
	)
	var estados_suelta: Array[ReglasDelCierre.Estado] = almacen.call("_estados_del_cierre")
	assert_bool(ReglasDelCierre.hay_desorden(estados_suelta, jornada)).is_true()
	assert_array(ReglasDelCierre.clases_de_desorden(estados_suelta, jornada)).contains_exactly(
		[ReglasDelCierre.Clase.UTIL_DE_LIMPIEZA]
	)
