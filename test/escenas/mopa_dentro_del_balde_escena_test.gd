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
	assert_array(rechazos).is_empty()
	assert_int(limpiador.piso().mopa().agua()).is_equal(ReglasDeLaLimpieza.Agua.LIMPIA)
	assert_float(limpiador.piso().mopa().carga_restante()).is_equal(carga_antes)


func test_mojar_en_balde_con_agua_por_clic_no_la_mete() -> void:  # AC-CLN-081 AC-CLN-022
	var almacen := await _abrir()
	var par := _mopa_y_balde(almacen)
	var mopa: Node3D = par[0]
	var balde: Node3D = par[1]
	var agarre: Agarre = almacen.get("_agarre")
	var limpiador: Limpiador = almacen.get("_limpiador")
	_clic(almacen, mopa)
	limpiador.piso().balde().llenar()
	limpiador.piso().balde().tenir(ReglasDeLaLimpieza.Agua.ROSA)
	_clic(almacen, balde)
	assert_object(agarre.cuerpo_sostenido()).is_same(mopa)
	assert_bool(limpiador.piso().balde().tiene_mopa()).is_false()
	assert_bool(balde.call("lleva_a", mopa)).is_false()
	assert_int(limpiador.piso().mopa().agua()).is_equal(ReglasDeLaLimpieza.Agua.ROSA)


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
	_clic(almacen, balde)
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
				ReglasDeLaLimpieza.Resultado.SIN_EFECTO,
			]
		)
	)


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
	_clic(almacen, balde)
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
func test_referencia_en_escena_muestra_meter_o_mojar_y_agarrar() -> void:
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
	assert_str(label.text).not_contains("Meter")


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
