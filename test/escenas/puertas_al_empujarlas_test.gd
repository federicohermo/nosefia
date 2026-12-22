## El jugador camina contra las puertas del local: cuáles ceden, desde qué lado y cuáles no.
extends GdUnitTestSuite

const ALMACEN := preload("res://src/escenas/almacen.tscn")
const PASO: Array[String] = [
	"puerta", "puerta2", "puerta_limpieza", "bano_puerta_1", "bano_puerta_2"
]
const NO_CEDEN: Array[String] = [
	"puertaentrada",
	"puertaentrada_derecha",
	"porton",
	"puertajefe",
	"heladeranueva/puerta_heladera_0",
	"heladeranueva_001/puerta_heladera_1",
	"heladera_fuera_de_servicio/puerta_heladera_2",
]
const COMPUERTA := "compuerta_mostrador"
## Metros desde la hoja cerrada: fuera del sensor y con lugar para la cápsula.
const ARRANQUE := 0.9
## Metros. Más cerca que esto, el cuerpo llegó a la hoja.
const CONTRA_LA_HOJA := 0.6
## Metros. Dentro del sensor y sin tocar la hoja.
const PEGADO := 0.55
const CUADROS_CAMINANDO := 45
const CUADROS_DEL_GIRO := 40
## Entra al sensor con la hoja todavía girando.
const CUADROS_HASTA_EL_VANO := 12

var _ruta_guardado: String
## La altura del piso del local: del otro lado del portón no hay piso y el cuerpo cae.
var _altura_del_piso: float


func before_test() -> void:
	_ruta_guardado = Guardado.ruta_por_defecto
	Guardado.ruta_por_defecto = "user://puertas_1064.guardado"
	Guardado.new().borrar()


func after_test() -> void:
	Input.action_release(ReglasDelJugador.ACCION_ADELANTE)
	get_tree().paused = false
	Guardado.new().borrar()
	Guardado.ruta_por_defecto = _ruta_guardado


func _jornada(trabado: bool) -> int:
	var jornada := ReglasDeLaPartida.PRIMERA_JORNADA
	while PuertasTrabadas.cuartito_trabado(jornada) != trabado:
		jornada += 1
	return jornada


func _abrir(jornada: int) -> Node3D:
	var almacen: Node3D = auto_free(ALMACEN.instantiate())
	almacen.set("_partida", Partida.desde({"jornada": jornada}))
	almacen.set("compradores_de_la_apertura", func(_n: int) -> Array[Comprador]: return [])
	add_child(almacen)
	(almacen.get("_reloj") as RelojDelTurno).set_process(false)
	await get_tree().process_frame
	(almacen.get_node("Interfaz/PersianaDeLaNoche") as PersianaDeLaNoche).terminar()
	almacen.get("_jugador").call("reanudar")
	await _esperar(4)
	_altura_del_piso = (almacen.get("_jugador") as CharacterBody3D).global_position.y
	return almacen


func _esperar(cuadros: int) -> void:
	for _i in cuadros:
		await get_tree().physics_frame


func _cuerpo(almacen: Node3D, puerta: String) -> AnimatableBody3D:
	return almacen.get_node("Estructura/%s/CuerpoDeLaHoja" % puerta)


## El centro de la hoja y su normal horizontal. Se lee con la puerta cerrada.
func _vano(cuerpo: AnimatableBody3D) -> Array[Vector3]:
	var hoja: MeshInstance3D = cuerpo.get("hoja")
	var caja := hoja.get_aabb()
	var espesor: Vector3
	var tamano := caja.size * hoja.global_basis.get_scale()
	espesor = Vector3.RIGHT if tamano.x < tamano.z else Vector3.BACK
	var normal := hoja.global_basis * espesor
	normal.y = 0.0
	return [hoja.global_transform * caja.get_center(), normal.normalized()]


## El vector que sale de la hoja hacia el lado de sus bisagras: hacia donde la lleva abrirse.
func _lado_de_las_bisagras(cuerpo: AnimatableBody3D) -> Vector3:
	var cerrada := _vano(cuerpo)
	var hoja: MeshInstance3D = cuerpo.get("hoja")
	var caja := hoja.get_aabb()
	cuerpo.call("alternar")
	await _esperar(CUADROS_DEL_GIRO)
	var abierta := hoja.global_transform * caja.get_center()
	cuerpo.call("cerrar_de_golpe")
	await _esperar(2)
	return cerrada[1] * signf(cerrada[1].dot(abierta - cerrada[0]))


## Pone al jugador a `metros` de la hoja, del lado `lado`, mirándola.
func _pararse(almacen: Node3D, centro: Vector3, lado: Vector3, metros: float) -> void:
	var jugador: CharacterBody3D = almacen.get("_jugador")
	var punto := centro + lado * metros
	punto.y = _altura_del_piso
	var yaw := atan2(lado.x, lado.z)
	jugador.ubicar(Transform3D(Basis.IDENTITY, punto))
	(jugador.get("_control") as ControlDelJugador).orientar(yaw)
	(jugador.get("_giro") as Node3D).rotation.y = yaw
	jugador.velocity = Vector3.ZERO
	await _esperar(2)


func _caminar(cuadros: int = CUADROS_CAMINANDO) -> void:
	Input.action_press(ReglasDelJugador.ACCION_ADELANTE)
	await _esperar(cuadros)
	Input.action_release(ReglasDelJugador.ACCION_ADELANTE)
	await _esperar(CUADROS_DEL_GIRO)


## A qué distancia del plano de la hoja cerrada quedó, positiva del lado `lado`.
func _distancia(almacen: Node3D, centro: Vector3, lado: Vector3) -> float:
	var jugador: Node3D = almacen.get("_jugador")
	return lado.dot(jugador.global_position - centro)


func _avisos(cuerpo: AnimatableBody3D) -> Array[StringName]:
	var avisos: Array[StringName] = []
	for senal: StringName in [&"puerta_abierta", &"puerta_cerrada", &"puerta_trabada"]:
		cuerpo.connect(senal, func(_p: Node3D) -> void: avisos.append(senal))
	cuerpo.connect(&"porton_trabado", func(_p: Node3D) -> void: avisos.append(&"porton_trabado"))
	return avisos


func test_chocar_una_puerta_la_abre_y_queda_abierta() -> void:  # AC-PLY-332, AC-PLY-162
	var almacen := await _abrir(_jornada(false))
	for nombre: String in PASO + [COMPUERTA]:
		var cuerpo := _cuerpo(almacen, nombre)
		var centro := _vano(cuerpo)[0]
		var bisagras := await _lado_de_las_bisagras(cuerpo)
		var avisos := _avisos(cuerpo)
		await _pararse(almacen, centro, -bisagras, ARRANQUE)
		await _caminar()
		var puerta: Puerta = cuerpo.call("puerta")
		assert_bool(puerta.abierta()).override_failure_message(nombre).is_true()
		assert_float(puerta.angulo()).is_equal_approx(Puerta.ANGULO_ABIERTA, 1e-3)
		assert_array(avisos).override_failure_message(nombre).is_equal([&"puerta_abierta"])
		(
			assert_float(_distancia(almacen, centro, bisagras))
			. override_failure_message("no pasó por %s" % nombre)
			. is_greater(0.0)
		)
		cuerpo.call("accionar")
		assert_bool(puerta.abierta()).override_failure_message(nombre).is_false()
		cuerpo.call("cerrar_de_golpe")


func test_desde_las_bisagras_la_puerta_no_cede() -> void:  # AC-PLY-333, AC-PLY-164
	var almacen := await _abrir(_jornada(false))
	for nombre: String in PASO + [COMPUERTA]:
		var cuerpo := _cuerpo(almacen, nombre)
		var centro := _vano(cuerpo)[0]
		var bisagras := await _lado_de_las_bisagras(cuerpo)
		var avisos := _avisos(cuerpo)
		await _pararse(almacen, centro, bisagras, ARRANQUE)
		await _caminar()
		(
			assert_float(_distancia(almacen, centro, bisagras))
			. override_failure_message("no llegó a %s" % nombre)
			. is_between(0.0, CONTRA_LA_HOJA)
		)
		assert_bool(cuerpo.call("puerta").abierta()).override_failure_message(nombre).is_false()
		assert_array(avisos).override_failure_message(nombre).is_empty()


func test_el_cuartito_se_empuja_solo_sin_traba() -> void:  # AC-PLY-334
	var almacen := await _abrir(_jornada(true))
	var cuerpo := _cuerpo(almacen, "puerta_limpieza")
	var vano := _vano(cuerpo)
	var avisos := _avisos(cuerpo)
	for lado: Vector3 in [vano[1], -vano[1]]:
		await _pararse(almacen, vano[0], lado, ARRANQUE)
		await _caminar()
		assert_float(_distancia(almacen, vano[0], lado)).is_between(0.0, CONTRA_LA_HOJA)
		assert_bool(cuerpo.call("puerta").abierta()).is_false()
	assert_array(avisos).is_empty()

	almacen.call("_al_abrir_la_jornada", _jornada(false))
	(almacen.get("_reloj") as RelojDelTurno).set_process(false)
	almacen.get("_jugador").call("reanudar")
	await _esperar(4)
	var bisagras := await _lado_de_las_bisagras(cuerpo)
	await _pararse(almacen, vano[0], -bisagras, ARRANQUE)
	await _caminar()
	assert_bool(cuerpo.call("puerta").abierta()).is_true()


func test_las_demas_puertas_no_ceden_al_chocarlas() -> void:  # AC-PLY-335
	var almacen := await _abrir(_jornada(false))
	for nombre: String in NO_CEDEN:
		var cuerpo := _cuerpo(almacen, nombre)
		var vano := _vano(cuerpo)
		var avisos := _avisos(cuerpo)
		var llegadas := 0
		for lado: Vector3 in [vano[1], -vano[1]]:
			await _pararse(almacen, vano[0], lado, ARRANQUE)
			await _caminar()
			var distancia := _distancia(almacen, vano[0], lado)
			if distancia > 0.0 and distancia < CONTRA_LA_HOJA:
				llegadas += 1
			assert_bool(cuerpo.call("puerta").abierta()).override_failure_message(nombre).is_false()
		assert_int(llegadas).override_failure_message("no se chocó %s" % nombre).is_greater(0)
		assert_array(avisos).override_failure_message(nombre).is_empty()


func test_empuja_el_jugador_y_no_lo_que_suelta() -> void:  # AC-PLY-336
	var almacen := await _abrir(_jornada(false))
	var cuerpo := _cuerpo(almacen, "puerta")
	var centro := _vano(cuerpo)[0]
	var bisagras := await _lado_de_las_bisagras(cuerpo)
	var caja: RigidBody3D = (almacen.get("_cajas_de_productos") as Array[Node3D])[0]

	caja.global_position = centro - bisagras * 0.3
	caja.freeze = false
	caja.linear_velocity = Vector3.ZERO
	await _esperar(CUADROS_DEL_GIRO)
	assert_float(absf(bisagras.dot(caja.global_position - centro))).is_less(0.6)
	assert_bool(cuerpo.call("puerta").abierta()).is_false()

	var jugador: CharacterBody3D = almacen.get("_jugador")
	var agarre: Agarre = jugador.get("agarre")
	await _pararse(almacen, centro, -bisagras, ARRANQUE + 0.6)
	assert_bool(agarre.pedir_agarrar(caja.get("datos"), caja)).is_true()
	jugador.ocupar_el_frente(true)
	await _caminar()
	assert_bool(cuerpo.call("puerta").abierta()).is_true()
	assert_object(agarre.cuerpo_sostenido()).is_same(caja)


func test_cerrarla_quieto_junto_al_vano_no_la_reabre() -> void:  # AC-PLY-337
	var almacen := await _abrir(_jornada(false))
	for nombre: String in PASO + [COMPUERTA]:
		var cuerpo := _cuerpo(almacen, nombre)
		var centro := _vano(cuerpo)[0]
		var bisagras := await _lado_de_las_bisagras(cuerpo)
		cuerpo.call("alternar")
		await _esperar(CUADROS_DEL_GIRO)
		await _pararse(almacen, centro, -bisagras, PEGADO)
		cuerpo.call("accionar")
		await _esperar(CUADROS_DEL_GIRO)
		var puerta: Puerta = cuerpo.call("puerta")
		assert_bool(puerta.abierta()).override_failure_message(nombre).is_false()
		assert_float(puerta.angulo()).override_failure_message(nombre).is_equal(0.0)


func test_quien_vuelve_a_avanzar_desde_el_vano_la_abre() -> void:  # AC-PLY-332, AC-PLY-337
	var almacen := await _abrir(_jornada(false))
	for nombre: String in PASO + [COMPUERTA]:
		var cuerpo := _cuerpo(almacen, nombre)
		var centro := _vano(cuerpo)[0]
		var bisagras := await _lado_de_las_bisagras(cuerpo)
		cuerpo.call("alternar")
		await _esperar(CUADROS_DEL_GIRO)
		await _pararse(almacen, centro, -bisagras, PEGADO)
		cuerpo.call("accionar")
		await _esperar(CUADROS_DEL_GIRO)
		var avisos := _avisos(cuerpo)
		await _caminar()
		assert_bool(cuerpo.call("puerta").abierta()).override_failure_message(nombre).is_true()
		assert_array(avisos).override_failure_message(nombre).is_equal([&"puerta_abierta"])
		cuerpo.call("cerrar_de_golpe")


func test_entrar_al_vano_no_interrumpe_el_cierre() -> void:  # AC-PLY-337
	var almacen := await _abrir(_jornada(false))
	for nombre: String in PASO + [COMPUERTA]:
		var cuerpo := _cuerpo(almacen, nombre)
		var centro := _vano(cuerpo)[0]
		var bisagras := await _lado_de_las_bisagras(cuerpo)
		cuerpo.call("alternar")
		await _esperar(CUADROS_DEL_GIRO)
		await _pararse(almacen, centro, -bisagras, ARRANQUE)
		var avisos := _avisos(cuerpo)
		cuerpo.call("accionar")
		await _caminar(CUADROS_HASTA_EL_VANO)
		var puerta: Puerta = cuerpo.call("puerta")
		(
			assert_float(_distancia(almacen, centro, -bisagras))
			. override_failure_message("no entró al sensor de %s" % nombre)
			. is_less(PEGADO)
		)
		assert_float(puerta.angulo()).override_failure_message(nombre).is_equal(0.0)
		assert_array(avisos).override_failure_message(nombre).is_equal([&"puerta_cerrada"])
