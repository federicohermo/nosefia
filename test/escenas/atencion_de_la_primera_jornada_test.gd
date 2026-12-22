extends GdUnitTestSuite

const ALMACEN := preload("res://src/escenas/almacen.tscn")
const Puesto := preload("res://src/escenas/puestos/ventanilla.gd")
const RelojDePrueba := preload("res://test/reloj_de_prueba.gd")

var _almacenes: Array[Node3D] = []


func after_test() -> void:
	get_tree().paused = false
	for almacen in _almacenes:
		almacen.get_node("Servicios/AudioDelAlmacen/Reproductor").silenciar()
		almacen.queue_free()
	_almacenes.clear()
	for _cuadro in 4:
		await get_tree().process_frame


func _abrir() -> Node3D:
	var almacen: Node3D = ALMACEN.instantiate()
	almacen.set("_partida", Partida.nueva())
	_almacenes.append(almacen)
	add_child(almacen)
	almacen.get_node("Jugador").set_physics_process(false)
	almacen.get_node("Servicios/RelojDelTurno").set_process(false)
	for _cuadro in 3:
		await get_tree().physics_frame
	return almacen


func _panel(almacen: Node3D) -> PanelDeLaVentanilla:
	return (almacen.get_node("Estructura/Ventanilla") as Puesto).panel


func _pulsar(almacen: Node3D) -> void:
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.pressed = true
	var puesto: Node3D = almacen.get_node("Estructura/Ventanilla")
	if puesto.get("_abierta"):
		puesto.call("_input", clic)
	else:
		puesto.get_node("Comprador/Objetivo").call("accionar")


func _conversar(almacen: Node3D) -> void:
	var atenciones: Ventanilla = almacen.get("_atenciones")
	_pulsar(almacen)
	for _entrada in 8:
		if atenciones.puede_abandonar():
			break
		_pulsar(almacen)
	assert_bool(atenciones.puede_abandonar()).is_true()


func _ticket(almacen: Node3D, pedido: Venta) -> ObjetoAgarrable:
	var caja: CajaRegistradora = almacen.get("_caja")
	caja.pedir_borrar()
	for producto in pedido.productos():
		for _unidad in pedido.unidades_de(producto):
			caja.pedir_anotar(UnidadDeProducto.new(producto))
	caja.pedir_imprimir()
	var destino: Node3D = almacen.get("_puesto_de_la_caja").get("destino_de_los_tickets")
	for nodo in destino.get_children():
		var papel := nodo as ObjetoAgarrable
		if papel != null and papel.datos is Ticket and papel.visible:
			return papel
	(
		assert_bool(false)
		. override_failure_message("La impresora no produjo un ticket fisico")
		. is_true()
	)
	return null


# AC-SHF-167, AC-SHF-169
func test_el_dialogo_de_la_ventanilla_detiene_el_turno_y_cerrarlo_lo_reanuda() -> void:
	var almacen := await _abrir()
	var puesto: Puesto = almacen.get_node("Estructura/Ventanilla")
	var reloj: RelojDelTurno = almacen.get("_reloj")
	RelojDePrueba.avanzar_hasta(reloj, Vector2i(22, 0))
	_pulsar(almacen)
	assert_bool(puesto.get("_abierta")).is_true()
	# Cobra lo que corrió antes de abrir.
	_pasar(reloj, 0.0)
	var antes := reloj.tiempo_restante()
	_pasar(reloj, 10.0)
	assert_float(reloj.tiempo_restante()).is_equal(antes)
	assert_bool(reloj.en_curso()).is_true()
	_conversar(almacen)
	assert_bool(puesto.get("_abierta")).is_false()
	_pasar(reloj, 1.0)
	assert_float(antes - reloj.tiempo_restante()).is_equal_approx(
		Ritmo.escalar(1.0), Ritmo.escalar(0.1)
	)


## Un cuadro del reloj después de `segundos` reales sin ninguno, como al volver de otra pestaña.
func _pasar(reloj: RelojDelTurno, segundos: float) -> void:
	_sin_cuadros(reloj, segundos)
	reloj._process(0.0)


## Segundos reales que el reloj todavía no vio: la entrada llega antes que su cuadro.
func _sin_cuadros(reloj: RelojDelTurno, segundos: float) -> void:
	reloj.set("_ultimo_cuadro_usec", Time.get_ticks_usec() - roundi(segundos * 1000000.0))


# AC-CTR-039, AC-CTR-041, AC-STK-054, AC-STK-056
func test_las_dos_compras_fisicas_registran_una_vez_y_se_van_tras_despedirse() -> void:
	var almacen := await _abrir()
	var puesto: Puesto = almacen.get_node("Estructura/Ventanilla")
	var reloj: RelojDelTurno = almacen.get("_reloj")
	var atenciones: Ventanilla = almacen.get("_atenciones")
	var agarre: Agarre = almacen.get("_agarre")
	var computadora: ComputadoraDeEscritorio = almacen.get("_computadora")
	var deposito: Puerta = almacen.get_node("Estructura/puerta/CuerpoDeLaHoja").call("puerta")
	assert_bool(deposito.trabada()).is_false()
	var compras: Array[bool] = []
	atenciones.compra_realizada.connect(func() -> void: compras.append(true))
	puesto.abrir()
	assert_object(atenciones.atencion()).is_null()
	puesto.cerrar()
	for hora: Vector2i in [Vector2i(22, 0), Vector2i(23, 30)]:
		RelojDePrueba.avanzar_hasta(reloj, hora)
		assert_bool(_panel(almacen).visible).is_false()
		puesto.abrir()
		var atendida := atenciones.atencion()
		assert_object(atendida).is_not_null()
		var sprite := puesto.get_node("Comprador") as AnimatedSprite3D
		assert_bool(sprite.is_visible_in_tree()).is_true()
		var avisos: PilaDeNotificaciones = almacen.get_node("Interfaz/PilaDeNotificaciones")
		avisos._process(20.0)
		assert_array((avisos.get("_estado") as Notificaciones).visibles()).contains(
			Notificaciones.Tipo.CLIENTE
		)
		_conversar(almacen)
		assert_array((avisos.get("_estado") as Notificaciones).visibles()).not_contains(
			Notificaciones.Tipo.CLIENTE
		)
		puesto.cerrar()
		puesto.abrir()
		assert_object(atenciones.atencion()).is_same(atendida)
		var pedido := atendida.comprador().pedido()
		for producto in pedido.productos():
			for _unidad in pedido.unidades_de(producto):
				computadora.pedir_sumar(producto)
		assert_bool(reloj.obligatoria(Tarea.Tipo.REGISTRAR).completada()).is_false()
		for producto in pedido.productos():
			for _unidad in pedido.unidades_de(producto):
				almacen.get("_reposicion_manual").retirar(producto.id)
				var cuerpo := agarre.cuerpo_sostenido()
				var identidad := agarre.manos().sostenido()
				assert_object(cuerpo).is_not_null()
				_pulsar(almacen)
				assert_object(agarre.manos().sostenido()).is_null()
				assert_object(cuerpo.get("datos")).is_same(identidad)
				assert_bool(cuerpo.visible).is_false()
				assert_bool(atendida.vendida()).is_false()
		assert_bool(reloj.obligatoria(Tarea.Tipo.CAJA).completada()).is_false()
		var papel := _ticket(almacen, pedido)
		assert_bool(agarre.pedir_agarrar(papel.datos, papel)).is_true()
		_pulsar(almacen)
		assert_object(agarre.manos().sostenido()).is_null()
		assert_bool(atendida.vendida()).is_true()
		assert_bool(reloj.obligatoria(Tarea.Tipo.REGISTRAR).completada()).is_true()
		assert_bool(reloj.obligatoria(Tarea.Tipo.CAJA).completada()).is_true()
		assert_bool(atendida.despachada()).is_false()
		var despedida := atendida.dialogo()
		var textos: Array[String] = []
		for _entrada in 4:
			if atenciones.puede_abandonar():
				break
			var texto: RichTextLabel = _panel(almacen).get_node("Fisico/Dialogo/Texto")
			assert_bool(texto.is_visible_in_tree()).is_true()
			assert_str(texto.text).is_equal(despedida.entrada_actual())
			textos.append(texto.text)
			_pulsar(almacen)
		if atendida.comprador().personaje == DialogosDeCompradores.Personaje.TIA:
			assert_array(textos).has_size(1)
		assert_bool(atendida.despachada()).is_true()
		assert_bool(sprite.is_visible_in_tree()).is_false()
		assert_object(atenciones.tarea().en_ventanilla()).is_null()
		puesto.cerrar()
	assert_array(compras).has_size(2)
	assert_bool(reloj.obligatoria(Tarea.Tipo.CAJA).completada()).is_true()
	var registro: RegistroDeVentas = almacen.get("_computadora").registro()
	for fila: Array in [
		[Producto.Id.MAROLINI, 1],
		[Producto.Id.PURA_COLA, 1],
		[Producto.Id.MALBARDO, 1],
		[Producto.Id.ZUCARACHAS, 1],
		[Producto.Id.PEPITO, 1]
	]:
		var producto := Catalogo.de(fila[0])
		assert_int(atenciones.tarea().vendidas_de(producto)).is_equal(fila[1])
	assert_bool(registro.coincide()).is_true()
	assert_bool(reloj.obligatoria(Tarea.Tipo.REGISTRAR).completada()).is_true()
	for tarea: Tarea in (almacen.get("_partida") as Partida).obligatorias():
		assert_bool(tarea.completada()).override_failure_message(str(tarea.tipo())).is_true()
	assert_bool(deposito.trabada()).is_false()
	assert_bool(deposito.abierta()).is_false()


func _vender_y_anotar_actual(almacen: Node3D) -> void:
	var atenciones: Ventanilla = almacen.get("_atenciones")
	var agarre: Agarre = almacen.get("_agarre")
	var computadora: ComputadoraDeEscritorio = almacen.get("_computadora")
	var pedido := atenciones.atencion().comprador().pedido()
	for producto in pedido.productos():
		for _unidad in pedido.unidades_de(producto):
			almacen.get("_reposicion_manual").retirar(producto.id)
			_pulsar(almacen)
			assert_object(agarre.manos().sostenido()).is_null()
			computadora.pedir_sumar(producto)
	var papel := _ticket(almacen, pedido)
	assert_bool(agarre.pedir_agarrar(papel.datos, papel)).is_true()
	_pulsar(almacen)
	assert_bool(atenciones.atencion().vendida()).is_true()
	assert_bool(atenciones.atencion().despachada()).is_false()


# AC-CTR-040, AC-STK-055, AC-STK-024, AC-STK-056, AC-PLY-079
func test_vencer_devuelve_producto_y_descarta_ticket_sin_venderlo() -> void:
	var almacen := await _abrir()
	var puesto: Puesto = almacen.get_node("Estructura/Ventanilla")
	var reloj: RelojDelTurno = almacen.get("_reloj")
	var atenciones: Ventanilla = almacen.get("_atenciones")
	var agarre: Agarre = almacen.get("_agarre")
	var computadora: ComputadoraDeEscritorio = almacen.get("_computadora")
	RelojDePrueba.avanzar_hasta(reloj, Vector2i(22, 0))
	puesto.abrir()
	_conversar(almacen)
	_vender_y_anotar_actual(almacen)
	assert_bool(reloj.obligatoria(Tarea.Tipo.REGISTRAR).completada()).is_true()
	assert_bool(reloj.obligatoria(Tarea.Tipo.CAJA).completada()).is_true()
	_conversar(almacen)
	puesto.cerrar()
	RelojDePrueba.avanzar_hasta(reloj, Vector2i(23, 30))
	assert_bool(reloj.obligatoria(Tarea.Tipo.REGISTRAR).completada()).is_false()
	assert_bool(reloj.obligatoria(Tarea.Tipo.CAJA).completada()).is_false()
	puesto.abrir()
	_conversar(almacen)
	var producto := Catalogo.de(Producto.Id.ZUCARACHAS)
	almacen.get("_reposicion_manual").retirar(producto.id)
	var cuerpo := agarre.cuerpo_sostenido() as ObjetoAgarrable
	var identidad := cuerpo.datos as UnidadDeProducto
	_pulsar(almacen)
	assert_object(agarre.manos().sostenido()).is_null()
	var papel := _ticket(almacen, atenciones.atencion().comprador().pedido())
	assert_bool(agarre.pedir_agarrar(papel.datos, papel)).is_true()
	_pulsar(almacen)
	assert_object(agarre.manos().sostenido()).is_null()
	# El recordatorio sale como subtítulo: no abre la ventanilla ni retiene al jugador.
	_pulsar(almacen)
	assert_bool(atenciones.puede_abandonar()).is_true()
	assert_bool(_panel(almacen).visible).is_false()
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	var pausa: ControlDePausa = almacen.get_node("Interfaz/ControlDePausa")
	pausa._input(escape)
	assert_bool(get_tree().paused).is_true()
	pausa._input(escape)
	assert_bool(get_tree().paused).is_false()
	assert_bool(reloj.obligatoria(Tarea.Tipo.REGISTRAR).completada()).is_false()
	RelojDePrueba.avanzar_hasta(reloj, Vector2i(2, 0))
	assert_bool(atenciones.puede_abandonar()).is_true()
	assert_object(atenciones.tarea().en_ventanilla()).is_null()
	assert_bool(reloj.obligatoria(Tarea.Tipo.REGISTRAR).completada()).is_true()
	for _cuadro in 30:
		await get_tree().physics_frame
	assert_bool(is_instance_valid(papel)).is_false()
	assert_bool(is_instance_valid(cuerpo)).is_true()
	if not is_instance_valid(cuerpo):
		return
	assert_object(cuerpo.datos).is_same(identidad)
	assert_array(almacen.get("_reposicion_manual").unidades_sueltas()).contains_exactly([cuerpo])
	assert_bool(cuerpo.freeze).is_false()
	assert_bool(cuerpo.visible).is_true()
	assert_bool(cuerpo.has_meta(&"recibido_por_comprador")).is_false()
	assert_int(atenciones.tarea().vendidas_de(producto)).is_zero()
	assert_bool(reloj.obligatoria(Tarea.Tipo.CAJA).completada()).is_false()
	computadora.pedir_sumar(producto)
	assert_bool(reloj.obligatoria(Tarea.Tipo.REGISTRAR).completada()).is_false()
	computadora.pedir_restar(producto)
	assert_bool(reloj.obligatoria(Tarea.Tipo.REGISTRAR).completada()).is_true()
	RelojDePrueba.avanzar_turno(reloj, Reglas.DURACION_DEL_TURNO)
	assert_bool(reloj.corriendo()).is_false()
	assert_bool(reloj.obligatoria(Tarea.Tipo.REGISTRAR).completada()).is_true()


# AC-CTR-040
func test_el_ticket_entregado_tras_el_limite_antes_del_cuadro_no_vende() -> void:
	var almacen := await _abrir()
	var puesto: Puesto = almacen.get_node("Estructura/Ventanilla")
	var reloj: RelojDelTurno = almacen.get("_reloj")
	var atenciones: Ventanilla = almacen.get("_atenciones")
	var agarre: Agarre = almacen.get("_agarre")
	var compras: Array[bool] = []
	atenciones.compra_realizada.connect(func() -> void: compras.append(true))
	RelojDePrueba.avanzar_hasta(reloj, Vector2i(22, 0))
	puesto.abrir()
	_conversar(almacen)
	var atendida := atenciones.atencion()
	_entregar_sin_ticket(almacen, false)
	var entregados: Array = puesto.get("_recibidos")[atendida.comprador()].duplicate()
	assert_array(entregados).is_not_empty()
	var papel := _ticket(almacen, atendida.comprador().pedido())
	assert_bool(agarre.pedir_agarrar(papel.datos, papel)).is_true()
	# Deja el límite a un segundo real y pasa dos sin un cuadro del reloj.
	_pasar(reloj, 0.0)
	var transcurrido := Reglas.DURACION_DEL_TURNO - reloj.tiempo_restante()
	RelojDePrueba.avanzar_turno(
		reloj, atendida.comprador().horario.y - transcurrido - Ritmo.escalar(1.0)
	)
	assert_object(atenciones.tarea().en_ventanilla()).is_same(atendida.comprador())
	_sin_cuadros(reloj, 2.0)
	_pulsar(almacen)
	assert_bool(atendida.vendida()).is_false()
	assert_array(compras).is_empty()
	assert_int(atenciones.tarea().mal_atendidos()).is_equal(1)
	for producto in atendida.comprador().pedido().productos():
		assert_int(atenciones.tarea().vendidas_de(producto)).is_zero()
	for _cuadro in 30:
		await get_tree().physics_frame
	var sueltas: Array = almacen.get("_reposicion_manual").unidades_sueltas()
	for cuerpo: ObjetoAgarrable in entregados:
		assert_array(sueltas).contains([cuerpo])
		assert_bool(cuerpo.visible).is_true()


func _entregar_sin_ticket(almacen: Node3D, solo_una: bool) -> void:
	var atenciones: Ventanilla = almacen.get("_atenciones")
	var agarre: Agarre = almacen.get("_agarre")
	var pedido := atenciones.atencion().comprador().pedido()
	for producto in pedido.productos():
		for _unidad in pedido.unidades_de(producto):
			almacen.get("_reposicion_manual").retirar(producto.id)
			_pulsar(almacen)
			assert_object(agarre.manos().sostenido()).is_null()
			if solo_una:
				return


## El primero se va sin ticket y el segundo compra bien y anota sólo lo suyo.
func _perder_al_primero_y_vender_al_segundo(almacen: Node3D, solo_una: bool) -> Producto:
	var puesto: Puesto = almacen.get_node("Estructura/Ventanilla")
	var reloj: RelojDelTurno = almacen.get("_reloj")
	var atenciones: Ventanilla = almacen.get("_atenciones")
	RelojDePrueba.avanzar_hasta(reloj, Vector2i(22, 0))
	puesto.abrir()
	_conversar(almacen)
	var del_primero := atenciones.atencion().comprador().pedido().productos()[0]
	_entregar_sin_ticket(almacen, solo_una)
	puesto.cerrar()
	RelojDePrueba.avanzar_hasta(reloj, Vector2i(23, 30))
	assert_int(atenciones.tarea().mal_atendidos()).is_equal(1)
	puesto.abrir()
	_conversar(almacen)
	_vender_y_anotar_actual(almacen)
	_conversar(almacen)
	puesto.cerrar()
	return del_primero


func _comprobar_que_registrar_cumple_y_atencion_no(almacen: Node3D, del_primero: Producto) -> void:
	var reloj: RelojDelTurno = almacen.get("_reloj")
	var atenciones: Ventanilla = almacen.get("_atenciones")
	assert_int(atenciones.tarea().vendidas_de(del_primero)).is_zero()
	assert_bool(reloj.obligatoria(Tarea.Tipo.REGISTRAR).completada()).is_true()
	assert_bool(reloj.obligatoria(Tarea.Tipo.CAJA).completada()).is_false()
	RelojDePrueba.avanzar_turno(reloj, Reglas.DURACION_DEL_TURNO)
	assert_bool(reloj.obligatoria(Tarea.Tipo.REGISTRAR).completada()).is_true()
	assert_bool(reloj.obligatoria(Tarea.Tipo.CAJA).completada()).is_false()


# AC-CTR-144
func test_el_primero_se_va_con_una_entrega_incompleta_y_el_segundo_compra_bien() -> void:
	var almacen := await _abrir()
	var del_primero := _perder_al_primero_y_vender_al_segundo(almacen, true)
	_comprobar_que_registrar_cumple_y_atencion_no(almacen, del_primero)
	assert_bool((almacen.get("_reloj") as RelojDelTurno).corriendo()).is_false()


# AC-CTR-145
func test_el_primero_se_va_con_todos_los_productos_sin_ticket_y_el_segundo_compra_bien() -> void:
	var almacen := await _abrir()
	var del_primero := _perder_al_primero_y_vender_al_segundo(almacen, false)
	_comprobar_que_registrar_cumple_y_atencion_no(almacen, del_primero)
	assert_bool((almacen.get("_reloj") as RelojDelTurno).corriendo()).is_false()


# AC-CTR-041
func test_otra_jornada_atiende_con_el_panel_de_cobro_mientras_corre_el_reloj() -> void:
	var almacen := await _abrir()
	almacen.call(
		"_al_abrir_la_jornada",
		ReglasDeLaPartida.PRIMERA_JORNADA + ReglasDeLaPartida.JORNADAS_DE_LA_PARTIDA
	)
	var puesto: Puesto = almacen.get_node("Estructura/Ventanilla")
	var camara := Camera3D.new()
	puesto.add_child(camara)
	camara.position = Vector3(0.0, 0.7, -2.0)
	camara.make_current()
	puesto.abrir()
	var atenciones: Ventanilla = almacen.get("_atenciones")
	assert_bool(atenciones.atencion().fisica()).is_false()
	var renglones: VBoxContainer = _panel(almacen).get("_renglones")
	var primero := renglones.get_child(0)
	RelojDePrueba.avanzar_turno(almacen.get("_reloj"), 1.0)
	assert_object(renglones.get_child(0)).is_same(primero)
	assert_bool((_panel(almacen).get("_cobrar") as Button).visible).is_true()


func _texto_del_comprador(almacen: Node3D) -> RichTextLabel:
	return almacen.get("_hud").get("_texto_del_comprador")


# AC-CTR-037, AC-CTR-066, AC-CTR-067
func test_tia_conserva_la_mano_al_rechazar_el_sobrante_y_recuerda_lo_que_falta() -> void:
	var almacen := await _abrir()
	var reloj: RelojDelTurno = almacen.get("_reloj")
	var atenciones: Ventanilla = almacen.get("_atenciones")
	var agarre: Agarre = almacen.get("_agarre")
	var puesto: Puesto = almacen.get_node("Estructura/Ventanilla")
	RelojDePrueba.avanzar_hasta(reloj, Vector2i(23, 30))
	puesto.abrir()
	_conversar(almacen)
	var producto := Catalogo.de(Producto.Id.ZUCARACHAS)
	var texto := _texto_del_comprador(almacen)
	_pulsar(almacen)
	assert_int(texto.text.count("[color=#e4f850]")).is_equal(2)
	almacen.get("_reposicion_manual").retirar(producto.id)
	var primera := agarre.cuerpo_sostenido()
	_pulsar(almacen)
	assert_object(agarre.cuerpo_sostenido()).is_null()
	assert_bool(primera.visible).is_false()
	assert_bool(texto.text.begins_with(DialogosDeCompradores.FALTA)).is_true()
	assert_int(texto.text.count("[color=#e4f850]")).is_equal(1)
	_pulsar(almacen)
	assert_int(texto.text.count("[color=#e4f850]")).is_equal(1)
	almacen.get("_reposicion_manual").retirar(producto.id)
	var sobrante := agarre.cuerpo_sostenido()
	var identidad := agarre.manos().sostenido()
	_pulsar(almacen)
	assert_object(agarre.cuerpo_sostenido()).is_same(sobrante)
	assert_object(agarre.manos().sostenido()).is_same(identidad)
	assert_str(texto.text).is_equal(DialogosDeCompradores.YA_ENTREGADO)
	assert_int(atenciones.tarea().vendidas_de(producto)).is_zero()
	assert_bool(atenciones.atencion().vendida()).is_false()
	_pulsar(almacen)
	assert_object(agarre.cuerpo_sostenido()).is_same(sobrante)
