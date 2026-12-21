## Las esperas de la noche en el almacén cuentan el tiempo real con el reloj de pared inyectado,
## respetan la pausa manual, y una ausencia que cubre la noche cierra una sola vez.
extends GdUnitTestSuite

const AvanceDeDevolucion := preload("res://test/avance_de_devolucion.gd")
const RelojDePrueba := preload("res://test/reloj_de_prueba.gd")

const ESCENA_DEL_ALMACEN := "res://src/escenas/almacen.tscn"
const COMPLETA := ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA
const JORNADA_DEL_PEDIDO := COMPLETA + 3

var _ruta_guardado: String


func before_test() -> void:
	_ruta_guardado = Guardado.ruta_por_defecto
	Guardado.ruta_por_defecto = "user://ausencia_en_el_almacen_983.guardado"
	Guardado.new().borrar()


func after_test() -> void:
	get_tree().paused = false
	Guardado.new().borrar()
	Guardado.ruta_por_defecto = _ruta_guardado


func _abrir(jornada: int) -> Dictionary:
	var almacen: Node3D = auto_free(load(ESCENA_DEL_ALMACEN).instantiate())
	almacen.set("_partida", Partida.desde({"jornada": jornada}))
	var reloj_pared := [1000000]
	almacen.set("_ahora", func() -> int: return reloj_pared[0])
	add_child(almacen)
	await get_tree().process_frame
	almacen.set_process(false)
	almacen.set("_ultimo_cuadro_usec", reloj_pared[0])
	return {"almacen": almacen, "reloj": reloj_pared}


func _avanzar_pared(ctx: Dictionary, segundos: float) -> void:
	var reloj_pared: Array = ctx["reloj"]
	reloj_pared[0] += roundi(segundos * 1000000.0)
	(ctx["almacen"] as Node3D).call("_process", 0.0)


func _enviar_pedido(almacen: Node3D) -> void:
	var pedido: PedidoAlProveedor = almacen.get("_pedido")
	assert_object(pedido).is_not_null()
	pedido.abrir_lista()
	pedido.marcar(pedido.productos_de_la_lista()[0].id)
	var mensaje := pedido.enviar(true, "00:00")
	assert_object(mensaje).is_not_null()


func _respuestas_del_proveedor(almacen: Node3D) -> Array[Mensaje]:
	var celular: CelularDelEmpleado = almacen.get_node("Interfaz/CelularDelEmpleado")
	var mensajes: Array[Mensaje] = []
	for mensaje: Mensaje in celular.bandeja().mensajes_de(Conversacion.Interlocutor.PROVEEDOR):
		if mensaje.de_quien == PedidoAlProveedor.NOMBRE_DEL_PROVEEDOR:
			mensajes.append(mensaje)
	return mensajes


func test_ausencia_entrega_solo_la_respuesta_vencida_del_proveedor() -> void:
	var ctx := await _abrir(JORNADA_DEL_PEDIDO)
	var almacen: Node3D = ctx["almacen"]
	_enviar_pedido(almacen)
	_avanzar_pared(ctx, PedidoAlProveedor.SEGUNDOS_HASTA_LA_PRIMERA + 0.25)
	assert_array(_respuestas_del_proveedor(almacen)).has_size(1)
	_avanzar_pared(ctx, PedidoAlProveedor.SEGUNDOS_ENTRE_RESPUESTAS)
	assert_array(_respuestas_del_proveedor(almacen)).has_size(2)


func test_ausencia_larga_entrega_todas_las_respuestas_sin_duplicarlas() -> void:
	var ctx := await _abrir(JORNADA_DEL_PEDIDO)
	var almacen: Node3D = ctx["almacen"]
	_enviar_pedido(almacen)
	var total := (
		PedidoAlProveedor.SEGUNDOS_HASTA_LA_PRIMERA
		+ PedidoAlProveedor.SEGUNDOS_ENTRE_RESPUESTAS * PedidoAlProveedor.RESPUESTAS.size()
	)
	_avanzar_pared(ctx, total + 10.0)
	assert_array(_respuestas_del_proveedor(almacen)).has_size(PedidoAlProveedor.RESPUESTAS.size())
	_avanzar_pared(ctx, 10.0)
	assert_array(_respuestas_del_proveedor(almacen)).has_size(PedidoAlProveedor.RESPUESTAS.size())


func test_ausencia_en_pausa_no_adelanta_la_respuesta_del_proveedor() -> void:
	var ctx := await _abrir(JORNADA_DEL_PEDIDO)
	var almacen: Node3D = ctx["almacen"]
	_enviar_pedido(almacen)
	get_tree().paused = true
	var reloj_pared: Array = ctx["reloj"]
	reloj_pared[0] += roundi((PedidoAlProveedor.SEGUNDOS_HASTA_LA_PRIMERA + 5.0) * 1000000.0)
	get_tree().paused = false
	_avanzar_pared(ctx, 0.0)
	assert_array(_respuestas_del_proveedor(almacen)).is_empty()


func test_ausencia_completa_la_espera_del_celular_tras_la_persiana() -> void:
	var ctx := await _abrir(COMPLETA)
	var almacen: Node3D = ctx["almacen"]
	RelojDePrueba.avanzar_turno(
		almacen.get_node("Servicios/RelojDelTurno"), Reglas.DURACION_DEL_TURNO
	)
	var persiana: PersianaDeLaNoche = almacen.get_node("Interfaz/PersianaDeLaNoche")
	AvanceDeDevolucion.terminar_la_bajada(persiana)
	var reloj_pared: Array = ctx["reloj"]
	almacen.set("_ultimo_cuadro_usec", reloj_pared[0])
	_avanzar_pared(ctx, DevolucionDelJefe.SEGUNDOS_DE_ESPERA_DEL_CELULAR + 5.0)
	var pantalla: PantallaDeDevolucion = almacen.get("_pantalla")
	assert_bool(pantalla.visible).is_true()


func test_ausencia_completa_la_espera_de_la_reflexion_de_cierre() -> void:
	var ctx := await _abrir(COMPLETA)
	var almacen: Node3D = ctx["almacen"]
	var partida: Partida = almacen.get("_partida")
	RelojDePrueba.avanzar_turno(
		almacen.get_node("Servicios/RelojDelTurno"), Reglas.DURACION_DEL_TURNO
	)
	var reflexion := partida.reflexion
	assert_object(reflexion).is_not_null()
	reflexion.empezar()
	while reflexion.etapa() == ReflexionDeCierre.Etapa.TEXTOS:
		reflexion.continuar(reflexion.identidad_del_texto())
	assert_int(reflexion.etapa()).is_equal(ReflexionDeCierre.Etapa.ESPERA)
	_avanzar_pared(ctx, reflexion.restante() + 5.0)
	assert_int(reflexion.etapa()).is_equal(ReflexionDeCierre.Etapa.TERMINADA)


func test_ausencia_en_la_entrada_no_descuenta_turno() -> void:  # BR-SHF-003
	var ctx := await _abrir(COMPLETA)
	var almacen: Node3D = ctx["almacen"]
	var reloj: RelojDelTurno = almacen.get_node("Servicios/RelojDelTurno")
	reloj.retener()
	var antes := reloj.tiempo_restante()
	_avanzar_pared(ctx, 30.0)
	reloj._process(0.0)
	assert_float(reloj.tiempo_restante()).is_equal_approx(antes, 0.001)


func test_cierre_por_ausencia_larga_se_ejecuta_una_sola_vez_en_la_escena() -> void:  # AC-SHF-021
	var ctx := await _abrir(COMPLETA)
	var almacen: Node3D = ctx["almacen"]
	var reloj: RelojDelTurno = almacen.get_node("Servicios/RelojDelTurno")
	var cierres: Array[int] = []
	reloj.turno_cerrado.connect(func(cumplidas: int) -> void: cierres.append(cumplidas))
	reloj.avanzar(Reglas.DURACION_DEL_TURNO / reloj.ritmo() + 60.0)
	reloj.avanzar(60.0)
	assert_array(cierres).has_size(1)
	assert_bool(reloj.corriendo()).is_false()
	assert_float(reloj.tiempo_restante()).is_zero()
	var persiana: PersianaDeLaNoche = almacen.get_node("Interfaz/PersianaDeLaNoche")
	assert_bool(persiana.en_pantalla()).is_true()
