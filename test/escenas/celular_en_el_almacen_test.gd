extends GdUnitTestSuite

const AvanceDeDevolucion := preload("res://test/avance_de_devolucion.gd")
const RelojDePrueba := preload("res://test/reloj_de_prueba.gd")

const ALMACEN := preload("res://src/escenas/almacen.tscn")
const Jugador := preload("res://src/escenas/jugador.gd")

var _almacen: Node3D
var _ruta_guardado: String


func _desmontar_almacen() -> void:
	get_tree().paused = false
	if is_instance_valid(_almacen):
		for tipo: String in ["AudioStreamPlayer", "AudioStreamPlayer3D"]:
			for audio: Node in _almacen.find_children("*", tipo, true, false):
				audio.call("stop")
				audio.set("stream", null)
		_almacen.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	_almacen = null


## Lo que llega durante la noche es de la jornada abierta.
func _llegada() -> Mensaje:
	var mensaje := Mensaje.new()
	mensaje.jornada = (_almacen.get("_partida") as Partida).jornada()
	return mensaje


func _abrir(jornada: int = ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA) -> void:
	_almacen = ALMACEN.instantiate()
	_almacen.set("_partida", Partida.desde(PartidaSerializada.sanear({"jornada": jornada})))
	get_tree().root.add_child(_almacen)


func _celular() -> CelularDelEmpleado:
	return _almacen.get_node("Interfaz/CelularDelEmpleado")


func _pantalla() -> PantallaDelCelular:
	return _almacen.get_node("Interfaz/PantallaDelCelular")


func _burbujas() -> Array[Node]:
	var lista: VBoxContainer = _pantalla().get("_mensajes")
	return lista.get_children().filter(
		func(hijo: Node) -> bool: return hijo.has_meta("indice_de_mensaje")
	)


func _jugador() -> Jugador:
	return _almacen.get("_jugador")


func _q() -> void:
	var evento := InputEventKey.new()
	evento.physical_keycode = KEY_Q
	evento.pressed = true
	Input.parse_input_event(evento)
	await get_tree().process_frame
	evento.pressed = false
	Input.parse_input_event(evento)


func test_q_fisica_es_unica_y_alterna_menu_y_cierre() -> void:  # AC-INV-026, AC-INV-027
	_abrir()
	assert_bool(InputMap.has_action(Celular.ACCION)).is_true()
	var acciones: Array[StringName] = []
	for accion in InputMap.get_actions():
		for evento in InputMap.action_get_events(accion):
			if evento is InputEventKey and evento.physical_keycode == KEY_Q:
				acciones.append(accion)
	assert_array(acciones).is_equal([Celular.ACCION])
	await _q()
	assert_bool(_celular().celular().abierto()).is_true()
	assert_bool(_jugador().suspendido()).is_true()
	_celular().pedir_chat(_celular().bandeja().conversaciones()[0].interlocutor)
	await _q()
	assert_bool(_celular().celular().abierto()).is_false()
	assert_bool(_jugador().suspendido()).is_false()
	await _q()
	assert_int(_celular().celular().pantalla()).is_equal(Celular.Pantalla.MENU)


func test_q_no_abre_con_otra_interfaz_ni_examen_ni_turno_cerrado() -> void:  # AC-INV-026
	_abrir()
	var escritorio: Node = _almacen.get_node("Estructura/base compu/StaticBody3D")
	escritorio.abrir()
	assert_bool(_jugador().suspendido()).is_true()
	await _q()
	assert_bool(_celular().celular().abierto()).is_false()
	escritorio.cerrar()
	var agarre: Agarre = _almacen.get("_agarre")
	var caja: Node3D = _almacen.get("_cajas_de_productos")[0]
	assert_bool(agarre.pedir_agarrar(caja.get("datos"), caja)).is_true()
	assert_bool(_jugador().examen.iniciar()).is_true()
	await _q()
	assert_bool(_celular().celular().abierto()).is_false()
	assert_bool(_jugador().examen.esta_examinando()).is_true()
	_jugador().examen.terminar()
	var reloj: RelojDelTurno = _almacen.get("_reloj")
	reloj.avanzar(Reglas.DURACION_DEL_TURNO / Ritmo.SEGUNDOS_DE_TURNO_POR_SEGUNDO_REAL)
	AvanceDeDevolucion.esperar_el_celular(_almacen.get("_pantalla"))
	assert_bool((_almacen.get("_pantalla") as CanvasLayer).visible).is_true()
	# El cierre sube el celular fijo con la devolución: Q ni lo abre de nuevo ni lo cierra.
	assert_bool(_celular().celular().fijo()).is_true()
	# Con el turno cerrado el celular fijo no frena el local. AC-SHF-171
	for nodo in _entorno():
		assert_bool(nodo.can_process()).is_true()
	await _q()
	assert_bool(_celular().celular().abierto()).is_true()
	assert_bool(_celular().celular().fijo()).is_true()
	assert_bool(_jugador().suspendido()).is_true()


func test_celular_bloquea_entrada_y_conserva_la_unidad_y_la_pose() -> void:  # AC-PLY-081
	_abrir()
	var agarre: Agarre = _almacen.get("_agarre")
	var cuerpo := Node3D.new()
	_almacen.add_child(cuerpo)
	var datos := UnidadDeProducto.new(Catalogo.todos()[0])
	assert_bool(agarre.pedir_agarrar(datos, cuerpo)).is_true()
	var padre := cuerpo.get_parent()
	var pose := cuerpo.transform
	var control: ControlDelJugador = _jugador().get("_control")
	await _q()
	assert_bool(_jugador().suspendido()).is_true()
	assert_bool(control.quiere_el_cursor_tomado()).is_false()
	assert_int(Input.mouse_mode).is_equal(Input.MOUSE_MODE_VISIBLE)
	var yaw := control.yaw()
	control.girar(Vector2(300, 200))
	assert_float(control.yaw()).is_equal(yaw)
	assert_vector(control.velocidad(Vector2.ONE)).is_equal(Vector3.ZERO)
	assert_bool(control.observar(987, 1.0, true)).is_false()
	for accion: StringName in [ReglasDeLosObjetos.ACCION_AGARRAR, ReglasDelJugador.ACCION_USAR]:
		var evento := InputEventAction.new()
		evento.action = accion
		evento.pressed = true
		_jugador()._unhandled_input(evento)
	assert_object(agarre.cuerpo_sostenido()).is_same(cuerpo)
	assert_object(cuerpo.get_parent()).is_same(padre)
	assert_bool(cuerpo.transform.is_equal_approx(pose)).is_true()
	await _q()
	assert_bool(_jugador().suspendido()).is_false()
	assert_bool(control.quiere_el_cursor_tomado()).is_true()
	assert_object(agarre.cuerpo_sostenido()).is_same(cuerpo)
	assert_object(cuerpo.get_parent()).is_same(padre)
	assert_bool(cuerpo.transform.is_equal_approx(pose)).is_true()


func _esc() -> void:
	var evento := InputEventAction.new()
	evento.action = &"ui_cancel"
	evento.pressed = true
	(_almacen.get_node("Interfaz/ControlDePausa") as ControlDePausa)._input(evento)


func test_esc_cubre_la_foto_q_no_cambia_y_reanudar_conserva_la_pantalla() -> void:  # AC-INV-036
	_abrir()
	var mensaje := _llegada()
	mensaje.foto = GradientTexture2D.new()
	var quien := _celular().bandeja().conversaciones()[0].interlocutor
	_celular().recibir(quien, mensaje)
	_celular().mostrar_fijo(quien)
	_celular().pedir_foto(_celular().bandeja().mensajes_de(quien).size() - 1)
	var foto: Control = _pantalla().get("_foto_ampliada")
	assert_bool(foto.visible).is_true()
	var pausa: ControlDePausa = _almacen.get_node("Interfaz/ControlDePausa")
	_esc()
	assert_bool(get_tree().paused).is_true()
	assert_bool((_almacen.get_node("Interfaz/MenuDePausa") as CanvasLayer).visible).is_true()
	await _q()
	assert_int(_celular().celular().pantalla()).is_equal(Celular.Pantalla.FOTO)
	assert_bool(_celular().celular().abierto()).is_true()
	pausa.reanudar()
	assert_bool(foto.visible).is_true()
	assert_bool(_jugador().suspendido()).is_true()
	await get_tree().process_frame


func test_esc_cierra_el_celular_libre_sin_pausar_y_el_siguiente_pausa() -> void:  # AC-INV-070
	_abrir()
	await _q()
	assert_bool(_celular().celular().abierto()).is_true()
	_esc()
	assert_bool(_celular().celular().abierto()).is_false()
	assert_bool(_jugador().suspendido()).is_false()
	assert_bool(get_tree().paused).is_false()
	_esc()
	assert_bool(get_tree().paused).is_true()


func test_esc_con_el_celular_cerrado_pausa() -> void:  # AC-INV-070
	_abrir()
	_esc()
	assert_bool(get_tree().paused).is_true()
	assert_bool((_almacen.get_node("Interfaz/MenuDePausa") as CanvasLayer).visible).is_true()


func test_clic_afuera_no_cierra_y_la_foto_cede_el_primer_esc() -> void:  # AC-INV-071
	_abrir()
	var mensaje := _llegada()
	mensaje.foto = GradientTexture2D.new()
	var quien := _celular().bandeja().conversaciones()[0].interlocutor
	_celular().recibir(quien, mensaje)
	await _q()
	_celular().pedir_chat(quien)
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.pressed = true
	clic.position = Vector2(10, 10)
	_pantalla()._input(clic)
	assert_bool(_celular().celular().abierto()).is_true()
	_celular().pedir_foto(_celular().bandeja().mensajes_de(quien).size() - 1)
	_pantalla()._input(clic)
	assert_int(_celular().celular().pantalla()).is_equal(Celular.Pantalla.CHAT)
	assert_bool(_celular().celular().abierto()).is_true()
	_celular().pedir_foto(_celular().bandeja().mensajes_de(quien).size() - 1)
	_esc()
	assert_int(_celular().celular().pantalla()).is_equal(Celular.Pantalla.CHAT)
	assert_bool(_celular().celular().abierto()).is_true()
	assert_bool(get_tree().paused).is_false()
	_esc()
	assert_bool(_celular().celular().abierto()).is_false()
	assert_bool(get_tree().paused).is_false()
	_esc()
	assert_bool(get_tree().paused).is_true()


func test_con_el_celular_fijo_q_no_cierra_y_esc_pausa() -> void:  # AC-INV-072
	_abrir()
	var quien := _celular().bandeja().conversaciones()[0].interlocutor
	_celular().mostrar_fijo(quien)
	await _q()
	assert_bool(_celular().celular().abierto()).is_true()
	_esc()
	assert_bool(get_tree().paused).is_true()
	assert_bool(_celular().celular().abierto()).is_true()
	assert_int(_celular().celular().chat()).is_equal(quien)


func test_cierre_baja_celular_y_otra_jornada_cierra() -> void:  # AC-INV-035, AC-INV-036
	_abrir()
	await _q()
	var recordatorio: Control = _pantalla().get("_recordatorio")
	assert_bool(recordatorio.visible).is_true()
	var reloj: RelojDelTurno = _almacen.get("_reloj")
	reloj.avanzar(Reglas.DURACION_DEL_TURNO / Ritmo.SEGUNDOS_DE_TURNO_POR_SEGUNDO_REAL)
	AvanceDeDevolucion.esperar_el_celular(_almacen.get("_pantalla"))
	# La devolución sube el celular fijo en el chat de Enrique, sin el recordatorio.
	assert_bool(_celular().celular().abierto()).is_true()
	assert_bool(_celular().celular().fijo()).is_true()
	assert_bool(recordatorio.visible).is_false()
	assert_bool(_jugador().suspendido()).is_true()
	var cierre: PantallaDeDevolucion = _almacen.get("_pantalla")
	assert_bool(cierre.visible).is_true()
	AvanceDeDevolucion.entregar(cierre)
	cierre.elegir()
	AvanceDeDevolucion.pasar_la_reflexion(cierre)
	AvanceDeDevolucion.terminar_movimiento(cierre)
	await get_tree().process_frame
	assert_bool(_celular().celular().abierto()).is_false()
	assert_bool(recordatorio.visible).is_true()
	(_almacen.get_node("Interfaz/PersianaDeLaNoche") as PersianaDeLaNoche).terminar()
	await _q()
	assert_int(_celular().celular().pantalla()).is_equal(Celular.Pantalla.MENU)


## Un cuadro del reloj después de `segundos` reales sin ninguno, como al volver de otra pestaña.
func _pasar(reloj: RelojDelTurno, segundos: float) -> void:
	reloj.set("_ultimo_cuadro_usec", Time.get_ticks_usec() - roundi(segundos * 1000000.0))
	reloj._process(0.0)


## Lo que un segundo real descuenta del turno, con margen para lo que tarda la llamada.
func _assert_descuenta_un_segundo(reloj: RelojDelTurno) -> void:
	var antes := reloj.tiempo_restante()
	_pasar(reloj, 1.0)
	assert_float(antes - reloj.tiempo_restante()).is_equal_approx(
		Ritmo.escalar(1.0), Ritmo.escalar(0.1)
	)


# AC-INV-007, AC-SHF-166, AC-SHF-168, AC-SHF-169, AC-SHF-171
func test_el_celular_abierto_detiene_el_turno_y_la_noche_sigue_en_curso() -> void:
	_abrir()
	var reloj: RelojDelTurno = _almacen.get("_reloj")
	reloj.set_process(false)
	var quien := _celular().bandeja().conversaciones()[0].interlocutor
	var foto := _llegada()
	foto.foto = GradientTexture2D.new()
	_celular().recibir(quien, foto)
	_celular().pedir_alternar(false)
	_celular().pedir_chat(quien)
	_celular().pedir_foto(_celular().bandeja().mensajes_de(quien).size() - 1)
	assert_int(_celular().celular().pantalla()).is_equal(Celular.Pantalla.FOTO)
	_celular().pedir_cerrar_foto()
	_celular().pedir_volver()
	_celular().pedir_alternar(false)
	_celular().pedir_alternar(false)
	# Cobra lo que corrió antes de abrir.
	_pasar(reloj, 0.0)
	var antes := reloj.tiempo_restante()
	_pasar(reloj, 30.0)
	assert_float(reloj.tiempo_restante()).is_equal(antes)
	assert_bool(reloj.en_curso()).is_true()
	assert_bool(_celular().pedir_esc()).is_true()
	_assert_descuenta_un_segundo(reloj)
	# La noche que cierra con el celular abierto no deja detenida a la siguiente.
	_celular().pedir_alternar(false)
	reloj.terminar()
	assert_bool(_celular().celular().abierto()).is_false()
	reloj.arrancar(Turno.new(Reglas.DURACION_DEL_TURNO, []), [])
	_assert_descuenta_un_segundo(reloj)
	for nodo in _entorno():
		assert_bool(nodo.can_process()).is_true()


## Los nodos del local que se mueven solos.
func _entorno() -> Array[Node]:
	var limpieza: Node = _almacen.get("_limpieza")
	return [
		_almacen.get_node("Estructura/ArquitecturaDelSalon/VidaDelTurno"),
		_almacen.get_node("Ambiente/AguaDelBano"),
		_almacen.get_node("Ambiente/AguaDelBanoSegunda"),
		limpieza,
		limpieza.get("balde").get("carga"),
	]


func _reproductor() -> ReproductorDeSonidos:
	return (_almacen.get("_audio") as Node).get("reproductor")


func _ambiente() -> Array[AudioStreamPlayer3D]:
	var emisores := _reproductor().emisores_en_bucle(EntradaSonora.Evento.AMBIENTE_DEL_LOCAL)
	emisores.append_array(_reproductor().emisores_en_bucle(EntradaSonora.Evento.AMBIENTE_EXTERIOR))
	return emisores


func _cuadros() -> void:
	for _cuadro in 5:
		await get_tree().process_frame


# AC-SHF-170
func test_el_celular_abierto_frena_el_entorno_y_cerrarlo_lo_retoma() -> void:
	_abrir()
	var vida: Node3D = _almacen.get_node("Estructura/ArquitecturaDelSalon/VidaDelTurno")
	var auto: AudioStreamPlayer3D = vida.get("_auto")
	var sonidos: Array[AudioStreamPlayer3D] = [auto, vida.get("_lluvia"), vida.get("_motor")]
	var vidrio: ShaderMaterial = vida.VIDRIO
	var sedan: Node3D = vida.get("_sedan")
	# Adelanta la noche hasta el paso del auto.
	vida.set("_tiempo", vida.get("_proximo_auto"))
	await _cuadros()
	assert_bool(sedan.visible).is_true()
	var emisores := _ambiente()
	assert_array(emisores).is_not_empty()
	await _q()
	var instante: float = vida.get("_tiempo")
	var posicion := sedan.position
	var lluvia: float = vidrio.get_shader_parameter("tiempo_lluvia")
	# Ni la pausa manual ni un oyente que se mueve sueltan lo frenado.
	get_tree().paused = true
	await get_tree().process_frame
	get_tree().paused = false
	_reproductor().actualizar_emisores(emisores.back().global_position)
	await _cuadros()
	assert_float(vida.get("_tiempo")).is_equal(instante)
	assert_vector(sedan.position).is_equal(posicion)
	assert_float(vidrio.get_shader_parameter("tiempo_lluvia")).is_equal(lluvia)
	for nodo in _entorno():
		assert_bool(nodo.can_process()).is_false()
	for sonido in sonidos + emisores:
		assert_bool(sonido.stream_paused).is_true()
	await _q()
	await _cuadros()
	assert_float(vida.get("_tiempo")).is_greater(instante)
	assert_float(vidrio.get_shader_parameter("tiempo_lluvia")).is_greater(lluvia)
	for nodo in _entorno():
		assert_bool(nodo.can_process()).is_true()
	for sonido in sonidos:
		assert_bool(sonido.stream_paused).is_false()
	# Retomar no hace sonar a todos: vuelve a mandar el tope.
	for evento: EntradaSonora.Evento in [
		EntradaSonora.Evento.AMBIENTE_DEL_LOCAL, EntradaSonora.Evento.AMBIENTE_EXTERIOR
	]:
		var del_evento := _reproductor().emisores_en_bucle(evento)
		var suenan := _reproductor().emisores_que_suenan(evento)
		for indice in del_evento.size():
			assert_bool(del_evento[indice].stream_paused).is_equal(not suenan.has(indice))


# AC-SHF-168
func test_con_el_celular_y_el_dialogo_el_turno_sigue_al_cerrar_el_ultimo() -> void:
	_abrir(1)
	var reloj: RelojDelTurno = _almacen.get("_reloj")
	reloj.set_process(false)
	# Sin un comprador en la ventanilla el diálogo no queda abierto.
	RelojDePrueba.avanzar_hasta(reloj, Vector2i(22, 0))
	var ventanilla: Node = _almacen.get_node("Estructura/Ventanilla")
	var alternar_el_celular := _celular().pedir_alternar.bind(false)
	var cerrar_el_dialogo := Callable(ventanilla, "cerrar")
	for cierres: Array in [
		[alternar_el_celular, cerrar_el_dialogo], [cerrar_el_dialogo, alternar_el_celular]
	]:
		alternar_el_celular.call()
		ventanilla.call("abrir")
		assert_bool(_celular().celular().abierto()).is_true()
		assert_bool(ventanilla.get("_abierta")).is_true()
		# Cobra lo que corrió antes de abrir.
		_pasar(reloj, 0.0)
		var antes := reloj.tiempo_restante()
		(cierres[0] as Callable).call()
		_pasar(reloj, 10.0)
		assert_float(reloj.tiempo_restante()).is_equal(antes)
		# AC-SHF-171
		for nodo in _entorno():
			assert_bool(nodo.can_process()).is_false()
		(cierres[1] as Callable).call()
		_assert_descuenta_un_segundo(reloj)
		for nodo in _entorno():
			assert_bool(nodo.can_process()).is_true()


# AC-SHF-166
func test_junto_al_registro_tambien_detiene_y_la_computadora_sola_no() -> void:
	_abrir(7)
	var reloj: RelojDelTurno = _almacen.get("_reloj")
	reloj.set_process(false)
	_almacen.get_node("Estructura/base compu/StaticBody3D").abrir()
	_assert_descuenta_un_segundo(reloj)
	await _q()
	assert_bool(_celular().celular().abierto()).is_true()
	_pasar(reloj, 0.0)
	var antes := reloj.tiempo_restante()
	_pasar(reloj, 10.0)
	assert_float(reloj.tiempo_restante()).is_equal(antes)
	await _q()
	assert_bool(_celular().celular().abierto()).is_false()
	_assert_descuenta_un_segundo(reloj)


func test_botones_guiones_y_llegadas_al_final() -> void:  # AC-INV-027, AC-INV-029, AC-INV-038
	_abrir()
	await _q()
	var lista: VBoxContainer = _pantalla().get("_mensajes")
	var conversaciones := _celular().bandeja().conversaciones()
	var originales: Array[Mensaje] = conversaciones[0].mensajes.duplicate()
	var cantidad_visible := _celular().bandeja().mensajes_de(conversaciones[0].interlocutor).size()
	assert_int(conversaciones.size()).is_equal(1)
	assert_int(conversaciones[0].interlocutor).is_equal(Conversacion.Interlocutor.JEFE)
	assert_int(lista.get_child_count()).is_equal(1)
	for indice in conversaciones.size():
		var conversacion := conversaciones[indice]
		(lista.get_child(indice) as Button).pressed.emit()
		assert_int(_celular().celular().pantalla()).is_equal(Celular.Pantalla.CHAT)
		assert_int(_celular().bandeja().no_leidos(conversacion.interlocutor)).is_zero()
		var visibles := _celular().bandeja().mensajes_de(conversacion.interlocutor)
		assert_int(_burbujas().size()).is_equal(visibles.size())
		for entrada in visibles.size():
			var mensaje := visibles[entrada]
			var burbuja := _burbujas()[entrada]
			var textos := burbuja.find_children("*", "RichTextLabel", true, false)
			var fotografias := burbuja.find_children("*", "TextureButton", true, false)
			assert_int(textos.size()).is_equal(0 if mensaje.texto.is_empty() else 1)
			assert_int(fotografias.size()).is_equal(0 if mensaje.foto == null else 1)
			if textos.size() == 1:
				assert_str((textos[0] as RichTextLabel).text).is_equal(mensaje.texto)
			if fotografias.size() == 1:
				var fotografia: TextureButton = fotografias[0]
				assert_object(fotografia.texture_normal).is_same(mensaje.foto)
				fotografia.pressed.emit()
				assert_int(_celular().celular().pantalla()).is_equal(Celular.Pantalla.FOTO)
				assert_object((_pantalla().get("_imagen") as TextureRect).texture).is_same(
					mensaje.foto
				)
				var adjunto := _celular().bandeja().adjunto_de(conversacion.interlocutor, entrada)
				assert_str((_pantalla().get("_adjunto") as RichTextLabel).text).is_equal(
					adjunto.texto if adjunto != null else ""
				)
				_pantalla().cierre_de_foto_pedido.emit()
				assert_int(_celular().celular().pantalla()).is_equal(Celular.Pantalla.CHAT)
		(_pantalla().get("_volver") as Button).pressed.emit()
		assert_int(_celular().celular().pantalla()).is_equal(Celular.Pantalla.MENU)
		await get_tree().process_frame
	var quien := conversaciones[0].interlocutor
	(lista.get_child(0) as Button).pressed.emit()
	var recibido := _llegada()
	recibido.texto = "Llegó este mensaje [b]completo[/b]."
	_celular().recibir(quien, recibido)
	assert_int(_celular().bandeja().no_leidos(quien)).is_equal(1)
	var ultimo := lista.get_child(lista.get_child_count() - 1)
	var cuerpos := ultimo.find_children("*", "RichTextLabel", true, false)
	assert_int(cuerpos.size()).is_equal(1)
	if cuerpos.size() == 1:
		assert_str((cuerpos[0] as RichTextLabel).text).is_equal(recibido.texto)
		assert_str((cuerpos[0] as RichTextLabel).get_parsed_text()).is_equal(
			"Llegó este mensaje completo."
		)
	assert_array(conversaciones[0].mensajes).is_equal(originales)
	assert_int(_burbujas().size()).is_equal(cantidad_visible + 1)
	await get_tree().process_frame
	await get_tree().process_frame


func test_mensaje_recibido_suena_una_vez_y_leer_no_repite_el_aviso() -> void:  # AC-INV-029
	_abrir()
	var reproductor: ReproductorDeSonidos = _almacen.get_node(
		"Servicios/AudioDelAlmacen/Reproductor"
	)
	var pedidos: Array[EntradaSonora.Evento] = []
	reproductor.sonido_pedido.connect(
		func(evento: EntradaSonora.Evento) -> void: pedidos.append(evento)
	)
	var mensaje := Mensaje.new()
	mensaje.texto = "Prueba de llegada"
	var quien := _celular().bandeja().conversaciones()[0].interlocutor
	_celular().recibir(quien, mensaje)
	assert_array(pedidos).is_equal([EntradaSonora.Evento.MENSAJE_DEL_CELULAR])
	_celular().recibir(quien, null)
	await _q()
	_celular().pedir_chat(quien)
	assert_int(_celular().bandeja().no_leidos(quien)).is_zero()
	assert_int(pedidos.count(EntradaSonora.Evento.MENSAJE_DEL_CELULAR)).is_equal(1)


func test_escala_nueve_diecisavos_y_capa_entre_hud_y_avisos() -> void:  # AC-INV-034
	_abrir()
	var telefono: Control = _pantalla().get("_telefono")
	var lienzo: Control = _pantalla().get("_lienzo")
	for tamano: Vector2 in [Vector2(1920, 1080), Vector2(1280, 720)]:
		LienzoDeManada.ajustar(lienzo, tamano)
		assert_float(telefono.size.x / telefono.size.y).is_equal(9.0 / 16.0)
		var centro := lienzo.position + Vector2(960, 540) * lienzo.scale
		assert_vector(centro).is_equal(tamano / 2)
	assert_int(_pantalla().layer).is_equal(4)
	for nombre: String in ["Hud", "PantallaDeComputadora"]:
		assert_int((_almacen.get_node("Interfaz/" + nombre) as CanvasLayer).layer).is_less(
			_pantalla().layer
		)
	for nombre: String in ["PilaDeNotificaciones", "MenuDePausa"]:
		assert_int((_almacen.get_node("Interfaz/" + nombre) as CanvasLayer).layer).is_greater(
			_pantalla().layer
		)


func test_retomar_reconstruye_guion_sin_lecturas_ni_recibidos() -> void:  # AC-INV-037
	_abrir(6)
	(_almacen.get("_reloj") as RelojDelTurno).set_process(false)
	var anterior := _celular().bandeja()
	var esperados: Dictionary = {}
	var recibido := Mensaje.new()
	recibido.texto = "Llegada temporal de la sesion anterior."
	await _q()
	for conversacion in anterior.conversaciones():
		var quien := conversacion.interlocutor
		esperados[quien] = anterior.mensajes_de(quien)
		_celular().pedir_chat(quien)
		assert_int(anterior.no_leidos(quien)).is_zero()
		_celular().recibir(quien, recibido)
		assert_int(anterior.no_leidos(quien)).is_equal(1)
		assert_int(anterior.mensajes_de(quien).size()).is_equal(esperados[quien].size() + 1)
		_celular().pedir_volver()
	var guardado := Guardado.new()
	assert_bool(guardado.escribir(PartidaSerializada.sanear({"jornada": 6, "medios": 1}))).is_true()
	assert_bool(guardado.hay_guardado()).is_true()
	await _desmontar_almacen()
	# La escena reconstruye Partida desde el archivo real; no se inyecta _partida.
	_almacen = ALMACEN.instantiate()
	get_tree().root.add_child(_almacen)
	_almacen.call("anunciar_la_noche")
	assert_int((_almacen.get("_partida") as Partida).jornada()).is_equal(6)
	assert_int((_almacen.get("_partida") as Partida).medios()).is_equal(1)
	var nueva := _celular().bandeja()
	assert_object(nueva).is_not_same(anterior)
	assert_bool(_celular().celular().abierto()).is_false()
	assert_int(_celular().celular().pantalla()).is_equal(Celular.Pantalla.MENU)
	assert_int(nueva.conversaciones().size()).is_equal(esperados.size())
	var quienes: Array[Conversacion.Interlocutor] = []
	for conversacion in nueva.conversaciones():
		quienes.append(conversacion.interlocutor)
		var quien := conversacion.interlocutor
		var mensajes := nueva.mensajes_de(quien)
		assert_array(mensajes).is_equal(esperados[quien])
		assert_int(nueva.no_leidos(quien)).is_equal(mensajes.size())
		assert_bool(mensajes.has(recibido)).is_false()
		for mensaje in mensajes:
			assert_int(mensaje.jornada).is_less_equal(6)
	assert_array(quienes).is_equal(esperados.keys())
	guardado.borrar()


func _medir_cursor(web: bool) -> Dictionary:
	_jugador().set_physics_process(false)
	_jugador().set("_en_web", web)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	(_almacen.get_node("Interfaz/ControlDePausa") as ControlDePausa).set("_cursor_antes", false)
	var escrituras: Array[int] = []
	var modo_actual: Array[Input.MouseMode] = [Input.MOUSE_MODE_VISIBLE]
	_jugador().set("_leer_cursor", func() -> Input.MouseMode: return modo_actual[0])
	_jugador().set(
		"_escribir_cursor",
		func(modo: Input.MouseMode) -> void:
			escrituras.append(modo)
			modo_actual[0] = modo
			Input.mouse_mode = modo
	)
	return {"escrituras": escrituras, "modo": modo_actual}


func test_cursor_web_espera_gesto_y_no_reintenta_por_cuadro() -> void:  # AC-PLY-081
	_abrir()
	var medicion := _medir_cursor(true)
	var escrituras: Array[int] = medicion["escrituras"]
	var control: ControlDelJugador = _jugador().get("_control")
	var yaw := control.yaw()
	var mover := InputEventMouseMotion.new()
	mover.relative = Vector2(30, 20)
	_jugador()._unhandled_input(mover)
	assert_float(control.yaw()).is_equal(yaw)
	for cuadro in 4:
		_jugador().call("_aplicar_el_modo_del_cursor")
	assert_array(escrituras).is_empty()
	escrituras.clear()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_F9
	tecla.pressed = true
	tecla.echo = true
	_jugador()._unhandled_input(tecla)
	tecla.echo = false
	tecla.pressed = false
	_jugador()._unhandled_input(tecla)
	assert_array(escrituras).is_empty()
	tecla.pressed = true
	_jugador()._unhandled_input(tecla)
	assert_array(escrituras).is_equal([Input.MOUSE_MODE_CAPTURED])
	for cuadro in 4:
		_jugador().call("_aplicar_el_modo_del_cursor")
	assert_array(escrituras).is_equal([Input.MOUSE_MODE_CAPTURED])
	_jugador().suspender()
	_jugador().call("_aplicar_el_modo_del_cursor")
	assert_array(escrituras).is_equal([Input.MOUSE_MODE_CAPTURED, Input.MOUSE_MODE_VISIBLE])
	_jugador().reanudar()
	for cuadro in 4:
		_jugador().call("_aplicar_el_modo_del_cursor")
	assert_array(escrituras).is_equal([Input.MOUSE_MODE_CAPTURED, Input.MOUSE_MODE_VISIBLE])
	_jugador()._unhandled_input(tecla)
	assert_array(escrituras).is_equal(
		[Input.MOUSE_MODE_CAPTURED, Input.MOUSE_MODE_VISIBLE, Input.MOUSE_MODE_CAPTURED]
	)


func test_q_primero_no_captura_y_cierre_y_pausa_recapturan() -> void:  # AC-PLY-081, AC-INV-036
	_abrir()
	var medicion := _medir_cursor(true)
	var escrituras: Array[int] = medicion["escrituras"]
	await _q()
	assert_bool(_celular().celular().abierto()).is_true()
	assert_array(escrituras).is_empty()
	assert_int(Input.mouse_mode).is_equal(Input.MOUSE_MODE_VISIBLE)
	await _q()
	assert_bool(_celular().celular().abierto()).is_false()
	assert_array(escrituras).is_equal([Input.MOUSE_MODE_CAPTURED])
	var pausa: ControlDePausa = _almacen.get_node("Interfaz/ControlDePausa")
	pausa.pausar()
	assert_int(Input.mouse_mode).is_equal(Input.MOUSE_MODE_VISIBLE)
	escrituras.clear()
	medicion["modo"][0] = Input.MOUSE_MODE_VISIBLE
	pausa.reanudar()
	assert_array(escrituras).is_equal([Input.MOUSE_MODE_CAPTURED])


func test_e_primero_abre_examen_sin_capturar() -> void:  # AC-PLY-081
	_abrir()
	var medicion := _medir_cursor(true)
	var escrituras: Array[int] = medicion["escrituras"]
	var caja: Node3D = _almacen.get("_cajas_de_productos")[0]
	var agarre: Agarre = _almacen.get("_agarre")
	assert_bool(agarre.pedir_agarrar(caja.get("datos"), caja)).is_true()
	var evento := InputEventKey.new()
	evento.physical_keycode = KEY_E
	evento.pressed = true
	_jugador()._unhandled_input(evento)
	assert_bool(_jugador().examen.esta_examinando()).is_true()
	assert_bool(_jugador().suspendido()).is_true()
	assert_array(escrituras).is_empty()
	assert_int(Input.mouse_mode).is_equal(Input.MOUSE_MODE_VISIBLE)


func test_cursor_nativo_no_repite_escrituras_del_mismo_modo() -> void:  # AC-PLY-081
	_abrir()
	var medicion := _medir_cursor(false)
	var escrituras: Array[int] = medicion["escrituras"]
	for cuadro in 4:
		_jugador().call("_aplicar_el_modo_del_cursor")
	assert_array(escrituras).is_equal([Input.MOUSE_MODE_CAPTURED])
	_jugador().suspender()
	for cuadro in 4:
		_jugador().call("_aplicar_el_modo_del_cursor")
	assert_array(escrituras).is_equal([Input.MOUSE_MODE_CAPTURED, Input.MOUSE_MODE_VISIBLE])
	_jugador().reanudar()
	for cuadro in 4:
		_jugador().call("_aplicar_el_modo_del_cursor")
	assert_array(escrituras).is_equal(
		[Input.MOUSE_MODE_CAPTURED, Input.MOUSE_MODE_VISIBLE, Input.MOUSE_MODE_CAPTURED]
	)


func before_test() -> void:
	_ruta_guardado = Guardado.ruta_por_defecto
	Guardado.ruta_por_defecto = "user://celular_430.guardado"
	Guardado.new().borrar()


func after_test() -> void:
	await _desmontar_almacen()
	Guardado.new().borrar()
	Guardado.ruta_por_defecto = _ruta_guardado
