## Las esperas de la noche en el almacén cuentan el tiempo real con el reloj de pared inyectado,
## respetan la pausa manual, y una ausencia que cubre la noche cierra una sola vez.
extends GdUnitTestSuite

const AvanceDeDevolucion := preload("res://test/avance_de_devolucion.gd")
const RelojDePrueba := preload("res://test/reloj_de_prueba.gd")

const ESCENA_DEL_ALMACEN := "res://src/escenas/almacen.tscn"
const COMPLETA := ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA
const JORNADA_DEL_PEDIDO := COMPLETA + 3


class RelojConTiempo:
	extends RelojDelTurno
	var ahora_usec: int = 1000000

	func _ahora_usec() -> int:
		return ahora_usec


var _ruta_guardado: String


func before_test() -> void:
	_ruta_guardado = Guardado.ruta_por_defecto
	Guardado.ruta_por_defecto = "user://ausencia_en_el_almacen_983.guardado"
	Guardado.new().borrar()


func after_test() -> void:
	get_tree().paused = false
	Guardado.new().borrar()
	Guardado.ruta_por_defecto = _ruta_guardado


func _abrir(jornada: int, con_reloj_falso: bool = false) -> Dictionary:
	var almacen: Node3D = auto_free(load(ESCENA_DEL_ALMACEN).instantiate())
	almacen.set("_partida", Partida.desde({"jornada": jornada}))
	var reloj_pared := [1000000]
	almacen.set("_ahora", func() -> int: return reloj_pared[0])
	if con_reloj_falso:
		var nodo_reloj: RelojDelTurno = almacen.get_node("Servicios/RelojDelTurno")
		nodo_reloj.set_script(RelojConTiempo)
		nodo_reloj.set("ahora_usec", reloj_pared[0])
	add_child(almacen)
	await get_tree().process_frame
	if not con_reloj_falso:
		almacen.set_process(false)
		almacen.set("_ultimo_cuadro_usec", reloj_pared[0])
		almacen.set("_ultimo_pedido_usec", reloj_pared[0])
		almacen.set("_ultimo_reflexion_usec", reloj_pared[0])
	return {
		"almacen": almacen,
		"reloj": reloj_pared,
		"reloj_turno": almacen.get_node("Servicios/RelojDelTurno"),
	}


func _avanzar_pared(ctx: Dictionary, segundos: float) -> void:
	var reloj_pared: Array = ctx["reloj"]
	reloj_pared[0] += roundi(segundos * 1000000.0)
	(ctx["almacen"] as Node3D).call("_process", 0.0)


func _avanzar_ambos(ctx: Dictionary, segundos: float) -> void:
	var delta_usec := roundi(segundos * 1000000.0)
	var reloj_pared: Array = ctx["reloj"]
	reloj_pared[0] += delta_usec
	var reloj_turno: RelojDelTurno = ctx["reloj_turno"]
	reloj_turno.set("ahora_usec", int(reloj_turno.get("ahora_usec")) + delta_usec)


func _enviar_pedido(almacen: Node3D) -> void:
	var pedido: PedidoAlProveedor = almacen.get("_pedido")
	assert_object(pedido).is_not_null()
	pedido.abrir_lista()
	pedido.marcar(pedido.productos_de_la_lista()[0].id)
	var mensaje := pedido.enviar(true, "00:00")
	assert_object(mensaje).is_not_null()


func _enviar_por_almacen(almacen: Node3D) -> void:
	var pedido: PedidoAlProveedor = almacen.get("_pedido")
	assert_object(pedido).is_not_null()
	pedido.abrir_lista()
	pedido.marcar(pedido.productos_de_la_lista()[0].id)
	almacen.call("_al_enviar_el_pedido")


func _respuestas_del_proveedor(almacen: Node3D) -> Array[Mensaje]:
	var celular: CelularDelEmpleado = almacen.get_node("Interfaz/CelularDelEmpleado")
	var mensajes: Array[Mensaje] = []
	for mensaje: Mensaje in celular.bandeja().mensajes_de(Conversacion.Interlocutor.PROVEEDOR):
		if mensaje.de_quien == PedidoAlProveedor.NOMBRE_DEL_PROVEEDOR:
			mensajes.append(mensaje)
	return mensajes


func _mensajes_propios_al_proveedor(almacen: Node3D) -> Array[Mensaje]:
	var celular: CelularDelEmpleado = almacen.get_node("Interfaz/CelularDelEmpleado")
	var mensajes: Array[Mensaje] = []
	for mensaje: Mensaje in celular.bandeja().mensajes_de(Conversacion.Interlocutor.PROVEEDOR):
		if mensaje.propio:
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


func test_respuesta_vencida_tras_ausencia_se_fecha_con_la_hora_nueva() -> void:
	var ctx := await _abrir(JORNADA_DEL_PEDIDO, true)
	var almacen: Node3D = ctx["almacen"]
	var reloj: RelojDelTurno = ctx["reloj_turno"]
	var hora_antes := reloj.hora()
	var restante_antes := reloj.tiempo_restante()
	_enviar_por_almacen(almacen)
	_avanzar_ambos(ctx, 60.0)
	await get_tree().process_frame
	var hora_despues := reloj.hora()
	assert_str(hora_despues).is_not_equal(hora_antes)
	assert_float(reloj.tiempo_restante()).is_equal_approx(
		restante_antes - Ritmo.escalar(60.0, reloj.ritmo()), 0.5
	)
	var respuestas := _respuestas_del_proveedor(almacen)
	assert_array(respuestas).has_size(PedidoAlProveedor.RESPUESTAS.size())
	for mensaje: Mensaje in respuestas:
		assert_str(mensaje.hora).is_equal(hora_despues)


func test_envio_tras_ausencia_antes_del_primer_cuadro_no_entrega_inmediato() -> void:
	var ctx := await _abrir(JORNADA_DEL_PEDIDO, true)
	var almacen: Node3D = ctx["almacen"]
	var reloj: RelojDelTurno = ctx["reloj_turno"]
	var hora_antes := reloj.hora()
	_avanzar_ambos(ctx, 60.0)
	_enviar_por_almacen(almacen)
	var hora_envio := reloj.hora()
	assert_str(hora_envio).is_not_equal(hora_antes)
	_avanzar_ambos(ctx, 0.05)
	await get_tree().process_frame
	assert_array(_respuestas_del_proveedor(almacen)).is_empty()
	var propios := _mensajes_propios_al_proveedor(almacen)
	assert_array(propios).has_size(1)
	assert_str(propios[0].hora).is_equal(hora_envio)


func test_envio_tras_ausencia_conserva_el_tiempo_del_pedido_anterior() -> void:
	var ctx := await _abrir(JORNADA_DEL_PEDIDO, true)
	var almacen: Node3D = ctx["almacen"]
	_enviar_por_almacen(almacen)
	_avanzar_ambos(ctx, PedidoAlProveedor.SEGUNDOS_HASTA_LA_PRIMERA - 1.0)
	_enviar_por_almacen(almacen)
	assert_array(_respuestas_del_proveedor(almacen)).is_empty()
	_avanzar_ambos(ctx, 1.05)
	await get_tree().process_frame
	assert_array(_respuestas_del_proveedor(almacen)).has_size(1)


func test_envio_tras_ausencia_que_agota_el_turno_no_envia_pero_entrega_anteriores() -> void:
	var ctx := await _abrir(JORNADA_DEL_PEDIDO, true)
	var almacen: Node3D = ctx["almacen"]
	var reloj: RelojDelTurno = ctx["reloj_turno"]
	var pedido: PedidoAlProveedor = almacen.get("_pedido")
	_enviar_por_almacen(almacen)
	pedido.abrir_lista()
	pedido.marcar(pedido.productos_de_la_lista()[0].id)
	var espera_para_agotar := reloj.tiempo_restante() / reloj.ritmo() + 10.0
	_avanzar_ambos(ctx, espera_para_agotar)
	almacen.call("_al_enviar_el_pedido")
	assert_bool(reloj.en_curso()).is_false()
	assert_bool(reloj.corriendo()).is_false()
	assert_float(reloj.tiempo_restante()).is_zero()
	assert_int(pedido.cantidad_de_enviados()).is_equal(1)
	assert_array(_mensajes_propios_al_proveedor(almacen)).has_size(1)
	var respuestas := _respuestas_del_proveedor(almacen)
	assert_array(respuestas).has_size(PedidoAlProveedor.RESPUESTAS.size())
	for mensaje: Mensaje in respuestas:
		assert_str(mensaje.hora).is_equal(reloj.hora())
	var espera_respuestas := (
		PedidoAlProveedor.SEGUNDOS_HASTA_LA_PRIMERA
		+ PedidoAlProveedor.SEGUNDOS_ENTRE_RESPUESTAS * PedidoAlProveedor.RESPUESTAS.size()
		+ 1.0
	)
	_avanzar_ambos(ctx, espera_respuestas)
	await get_tree().process_frame
	assert_array(_respuestas_del_proveedor(almacen)).has_size(PedidoAlProveedor.RESPUESTAS.size())


func test_ultima_eleccion_tras_ausencia_antes_del_primer_cuadro_no_salta_la_espera() -> void:
	var ctx := await _abrir(COMPLETA, true)
	var almacen: Node3D = ctx["almacen"]
	var reloj: RelojDelTurno = ctx["reloj_turno"]
	var partida: Partida = almacen.get("_partida")
	_avanzar_ambos(ctx, Reglas.DURACION_DEL_TURNO / reloj.ritmo() + 10.0)
	await get_tree().process_frame
	var reflexion := partida.reflexion
	assert_object(reflexion).is_not_null()
	reflexion.empezar()
	while reflexion.etapa() == ReflexionDeCierre.Etapa.TEXTOS:
		var identidad := reflexion.identidad_del_texto()
		almacen.call("_al_continuar_la_reflexion", identidad)
		if reflexion.etapa() == ReflexionDeCierre.Etapa.TEXTOS:
			_avanzar_ambos(ctx, 1.0)
	assert_int(reflexion.etapa()).is_equal(ReflexionDeCierre.Etapa.ESPERA)
	_avanzar_ambos(ctx, 0.05)
	await get_tree().process_frame
	assert_int(reflexion.etapa()).is_equal(ReflexionDeCierre.Etapa.ESPERA)
	_avanzar_ambos(ctx, ReflexionDeCierre.ESPERA_DESPUES_DE_LOS_TEXTOS + 0.5)
	await get_tree().process_frame
	assert_int(reflexion.etapa()).is_equal(ReflexionDeCierre.Etapa.TERMINADA)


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


func test_el_pedido_sale_con_el_celular_abierto_y_el_turno_detenido() -> void:  # AC-SHF-169
	var ctx := await _abrir(JORNADA_DEL_PEDIDO, true)
	var almacen: Node3D = ctx["almacen"]
	var reloj: RelojDelTurno = ctx["reloj_turno"]
	var celular: CelularDelEmpleado = almacen.get_node("Interfaz/CelularDelEmpleado")
	celular.pedir_alternar(false)
	var antes := reloj.tiempo_restante()
	_avanzar_ambos(ctx, 30.0)
	await get_tree().process_frame
	_enviar_por_almacen(almacen)
	assert_float(reloj.tiempo_restante()).is_equal(antes)
	var pedido: PedidoAlProveedor = almacen.get("_pedido")
	assert_int(pedido.cantidad_de_enviados()).is_equal(1)


func test_ausencia_en_la_entrada_no_descuenta_turno() -> void:  # BR-SHF-003
	var ctx := await _abrir(1, true)
	var almacen: Node3D = ctx["almacen"]
	var reloj: RelojDelTurno = ctx["reloj_turno"]
	almacen.call("empezar_partida_nueva")
	var instrucciones: PantallaDeInstrucciones = almacen.get_node(
		"Interfaz/PantallaDeInstrucciones"
	)
	assert_bool(instrucciones.visible).is_true()
	var antes := reloj.tiempo_restante()
	_avanzar_ambos(ctx, 30.0)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(reloj.tiempo_restante()).is_equal_approx(antes, 0.001)
	AvanceDeDevolucion.leer_las_instrucciones(almacen)
	var persiana: PersianaDeLaNoche = almacen.get_node("Interfaz/PersianaDeLaNoche")
	assert_bool(persiana.en_pantalla()).is_true()
	_avanzar_ambos(ctx, 30.0)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(reloj.tiempo_restante()).is_equal_approx(antes, 0.001)
	persiana.terminar()
	_avanzar_ambos(ctx, 5.0)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(reloj.tiempo_restante()).is_less(antes)


func test_cierre_por_ausencia_larga_se_ejecuta_una_sola_vez_en_la_escena() -> void:  # AC-SHF-021
	var ctx := await _abrir(COMPLETA, true)
	var almacen: Node3D = ctx["almacen"]
	var reloj: RelojDelTurno = ctx["reloj_turno"]
	var cierres: Array[int] = []
	reloj.turno_cerrado.connect(func(cumplidas: int) -> void: cierres.append(cumplidas))
	_avanzar_ambos(ctx, Reglas.DURACION_DEL_TURNO / reloj.ritmo() + 60.0)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_array(cierres).has_size(1)
	assert_bool(reloj.corriendo()).is_false()
	assert_float(reloj.tiempo_restante()).is_zero()
	var persiana: PersianaDeLaNoche = almacen.get_node("Interfaz/PersianaDeLaNoche")
	assert_bool(persiana.en_pantalla()).is_true()
