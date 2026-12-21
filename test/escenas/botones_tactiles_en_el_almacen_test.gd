## Los botones de acción, la pausa o la salida y el botón del celular, sobre el local.
extends "res://test/escenas/local_tactil.gd"

const Puesto := preload("res://src/escenas/puestos/ventanilla.gd")
const RelojDePrueba := preload("res://test/reloj_de_prueba.gd")
const Casillero := preload("res://src/escenas/puestos/zona_de_reposicion.gd")


func _puerta_del_deposito() -> Node3D:
	return _almacen.get_node("Estructura/puerta/CuerpoDeLaHoja")


func _computadora() -> Node3D:
	return _almacen.get_node("Estructura/base compu/StaticBody3D")


func _se_ve(nombre: StringName) -> bool:
	return _control(nombre).is_visible_in_tree()


## Cuánto sobresale el realce de un botón apretado; suelto, nada.
func _realce(nombre: StringName) -> float:
	var halo := _control(nombre).get_node("Brillo") as Panel
	if not halo.visible:
		return 0.0
	return (halo.get_theme_stylebox(&"panel") as StyleBoxFlat).get_expand_margin(SIDE_LEFT)


func _icono(nombre: StringName) -> Texture2D:
	return (_control(nombre).get_node("Icono") as TextureRect).texture


func _celular_abierto() -> bool:
	return (
		(_almacen.get_node("Interfaz/CelularDelEmpleado") as CelularDelEmpleado).celular().abierto()
	)


func test_cada_boton_hace_su_gesto() -> void:  # AC-PLY-226
	await _abrir()
	await _enfocar(_almacen.get_node("Objetos/Balde"))
	await _tocar(ControlesTactiles.AGARRAR)
	assert_object(_en_la_mano()).is_not_null()
	await _enfocar(null)
	await _tocar(ControlesTactiles.AGARRAR)
	assert_object(_en_la_mano()).is_null()
	await _balde_en_la_mano()
	var examen: Examen = _jugador.get("examen")
	await _tocar(ControlesTactiles.EXAMINAR)
	assert_bool(examen.esta_examinando()).is_true()
	await _tocar(ControlesTactiles.EXAMINAR)
	assert_bool(examen.esta_examinando()).is_false()


func test_sin_nada_en_la_mira_un_toque_no_mueve_lo_que_se_lleva() -> void:  # AC-PLY-226
	await _abrir()
	await _enfocar(null)
	await _tocar(ControlesTactiles.INTERACTUAR)
	await _tocar(ControlesTactiles.EXAMINAR)
	assert_object(_en_la_mano()).is_null()
	await _balde_en_la_mano()
	assert_bool(_se_ve(ControlesTactiles.INTERACTUAR)).is_false()
	await _tocar(ControlesTactiles.INTERACTUAR)
	assert_object(_en_la_mano()).is_not_null()


func test_la_caja_abre_y_la_mano_no() -> void:  # AC-PLY-227
	await _abrir()
	var cuerpo := _puerta_del_deposito()
	var puerta: Puerta = cuerpo.call("puerta")
	assert_bool(puerta.abierta()).is_false()
	await _enfocar(cuerpo)
	assert_bool(_se_ve(ControlesTactiles.AGARRAR)).is_true()
	assert_bool(_se_ve(ControlesTactiles.INTERACTUAR)).is_false()
	await _tocar(ControlesTactiles.INTERACTUAR)
	assert_bool(puerta.abierta()).is_false()
	await _tocar(ControlesTactiles.AGARRAR)
	assert_bool(puerta.abierta()).is_true()


func test_sin_gesto_se_ocultan() -> void:  # AC-PLY-229
	await _abrir()
	await _enfocar(null)
	for nombre: StringName in [
		ControlesTactiles.AGARRAR, ControlesTactiles.INTERACTUAR, ControlesTactiles.EXAMINAR
	]:
		assert_bool(_se_ve(nombre)).is_false()
	assert_bool(_se_ve(ControlesTactiles.AGACHARSE)).is_true()
	await _enfocar(_almacen.get_node("Objetos/Balde"))
	assert_bool(_se_ve(ControlesTactiles.AGARRAR)).is_true()
	assert_bool(_se_ve(ControlesTactiles.EXAMINAR)).is_true()
	await _balde_en_la_mano()
	await _tocar(ControlesTactiles.AGARRAR)
	await _enfocar(null)
	_asentar_los_fundidos()
	assert_bool(_se_ve(ControlesTactiles.AGARRAR)).is_false()


func test_con_la_computadora_o_examinando_se_ocultan() -> void:  # AC-PLY-230
	await _abrir()
	_computadora().call("abrir")
	await _cuadros()
	_asentar_los_fundidos()
	for nombre: StringName in [
		ControlesTactiles.JOYSTICK,
		ControlesTactiles.AGARRAR,
		ControlesTactiles.INTERACTUAR,
		ControlesTactiles.EXAMINAR,
		ControlesTactiles.AGACHARSE,
	]:
		assert_bool(_control(nombre).visible).is_false()
	_computadora().call("cerrar")
	var balde := await _balde_en_la_mano()
	await _tocar(ControlesTactiles.EXAMINAR)
	_jugador.call("_publicar_la_referencia")
	await _cuadros()
	_asentar_los_fundidos()
	assert_bool(_control(ControlesTactiles.EXAMINAR).visible).is_true()
	assert_bool(_control(ControlesTactiles.AGARRAR).visible).is_false()
	assert_bool(_control(ControlesTactiles.JOYSTICK).visible).is_false()
	var giro_de_la_vista := _yaw()
	var giro_del_objeto := balde.global_basis
	var desde := _punto_de_la_mirada()
	_dedo(0, desde, true)
	_arrastrar(0, desde, desde + Vector2(80, 50))
	_dedo(0, desde + Vector2(80, 50), false)
	balde.call("_process", 0.016)
	assert_float(_yaw()).is_equal(giro_de_la_vista)
	assert_bool(balde.global_basis.is_equal_approx(giro_del_objeto)).is_false()


func test_con_el_celular_abierto_quedan_la_x_y_el_boton_del_celular() -> void:  # AC-INV-277
	await _abrir()
	await _balde_en_la_mano()
	assert_bool(_se_ve(ControlesTactiles.AGARRAR)).is_true()
	assert_bool(_se_ve(ControlesTactiles.AGACHARSE)).is_true()
	await _tocar(ControlesTactiles.CELULAR)
	assert_bool(_celular_abierto()).is_true()
	_asentar_los_fundidos()
	for nombre: StringName in [
		ControlesTactiles.AGARRAR,
		ControlesTactiles.INTERACTUAR,
		ControlesTactiles.EXAMINAR,
		ControlesTactiles.AGACHARSE,
		ControlesTactiles.JOYSTICK,
	]:
		assert_bool(_se_ve(nombre)).is_false()
	assert_bool(_se_ve(ControlesTactiles.SALIDA)).is_true()
	assert_bool(_se_ve(ControlesTactiles.CELULAR)).is_true()


func test_el_boton_es_la_pausa_o_la_salida_segun_esc() -> void:  # AC-PLY-232
	await _abrir()
	var pausa: ControlDePausa = _almacen.get_node("Interfaz/ControlDePausa")
	assert_object(_icono(ControlesTactiles.SALIDA)).is_same(ControlesTactiles.ICONO_PAUSA)
	_computadora().call("abrir")
	await _cuadros()
	assert_object(_icono(ControlesTactiles.SALIDA)).is_same(ControlesTactiles.ICONO_CERRAR)
	await _tocar(ControlesTactiles.SALIDA)
	assert_bool(_computadora().call("esta_abierta")).is_false()
	assert_bool(get_tree().paused).is_false()
	var epilogo: CanvasLayer = auto_free(CanvasLayer.new())
	add_child(epilogo)
	pausa.epilogo = epilogo
	await _cuadros()
	_asentar_los_fundidos()
	assert_bool(_control(ControlesTactiles.SALIDA).visible).is_false()


func test_el_boton_pausa_y_el_menu_reanuda() -> void:  # AC-SAV-055
	await _abrir()
	await _tocar(ControlesTactiles.SALIDA)
	assert_bool(get_tree().paused).is_true()
	assert_bool(_se_ve(ControlesTactiles.SALIDA)).is_false()
	var reanudar: Control = _almacen.get_node("Interfaz/MenuDePausa/Fondo/Panel/Opciones/Reanudar")
	var en := _rect(reanudar).get_center()
	_dedo(0, en, true)
	_dedo(0, en, false)
	await _cuadros()
	assert_bool(get_tree().paused).is_false()


func test_la_x_sale_de_la_ventanilla() -> void:  # AC-PLY-233
	await _abrir()
	var puesto: Puesto = _almacen.get_node("Estructura/Ventanilla")
	var atenciones: Ventanilla = _almacen.get("_atenciones")
	# Sin horarios no hay comprador físico, y la ventanilla se deja con el clic derecho.
	var sin_horarios: Array[Comprador] = []
	atenciones.arrancar(TareaDeAtender.new(sin_horarios, Inventario.new(Catalogo.todos())))
	puesto.abrir()
	await _cuadros()
	assert_bool(atenciones.puede_abandonar()).is_true()
	assert_object(_icono(ControlesTactiles.SALIDA)).is_same(ControlesTactiles.ICONO_CERRAR)
	await _tocar(ControlesTactiles.SALIDA)
	assert_bool(puesto.ofrece_salida()).is_false()
	assert_bool(_jugador.call("suspendido")).is_false()
	assert_bool(get_tree().paused).is_false()


func test_con_un_comprador_que_no_se_puede_dejar_el_boton_pausa() -> void:  # AC-PLY-233
	await _abrir(M.TACTIL, Partida.nueva())
	var puesto: Puesto = _almacen.get_node("Estructura/Ventanilla")
	var atenciones: Ventanilla = _almacen.get("_atenciones")
	RelojDePrueba.avanzar_hasta(_almacen.get("_reloj"), Vector2i(22, 0))
	puesto.abrir()
	await _cuadros()
	assert_object(atenciones.atencion()).is_not_null()
	assert_object(_icono(ControlesTactiles.SALIDA)).is_same(ControlesTactiles.ICONO_PAUSA)
	await _tocar(ControlesTactiles.SALIDA)
	assert_bool(get_tree().paused).is_true()
	assert_object(atenciones.atencion()).is_not_null()


func test_el_celular_se_abre_desde_arriba_a_la_derecha() -> void:  # AC-PLY-234
	await _abrir(M.AUTOMATICO)
	var pantalla: PantallaDelCelular = _almacen.get_node("Interfaz/PantallaDelCelular")
	var recordatorio: Control = pantalla.get("_recordatorio")
	var tecla: Label = recordatorio.get_node("Tecla")
	var icono: Control = recordatorio.get_node("Icono")
	var encuadre := Vector2(get_window().size)
	assert_bool(pantalla.recordatorio_a_la_vista).is_true()
	_dedo(0, _punto_de_la_mirada(), true)
	_dedo(0, _punto_de_la_mirada(), false)
	await _esperar_carga()
	await _cuadros()
	assert_bool(tecla.visible).is_false()
	assert_float(_rect(icono).get_center().x).is_greater(encuadre.x / 2.0)
	assert_float(_rect(icono).get_center().y).is_less(encuadre.y / 2.0)
	await _tocar(ControlesTactiles.CELULAR)
	assert_bool(_celular_abierto()).is_true()
	await _tocar(ControlesTactiles.CELULAR)
	assert_bool(_celular_abierto()).is_false()
	_mover_el_mouse()
	await _esperar_carga()
	await _cuadros()
	assert_bool(tecla.visible).is_true()
	assert_float(_rect(icono).get_center().x).is_less(encuadre.x / 2.0)


## La primera noche con quejas: es la que ofrece la pantalla conjunta.
func _noche_con_quejas() -> Partida:
	var jornada := ReglasDeLaPartida.PRIMERA_JORNADA
	while not Apertura.pide(jornada, Tarea.Tipo.RESPONDER_QUEJAS):
		jornada += 1
	return Partida.desde({"jornada": jornada})


func test_con_la_computadora_el_boton_del_celular_sigue() -> void:  # AC-PLY-234
	await _abrir(M.TACTIL, _noche_con_quejas())
	_computadora().call("abrir")
	await _cuadros()
	assert_bool(_control(ControlesTactiles.CELULAR).visible).is_true()
	await _tocar(ControlesTactiles.CELULAR)
	assert_bool(_celular_abierto()).is_true()
	assert_bool(_computadora().call("esta_abierta")).is_true()


func test_en_pausa_no_queda_ningun_control() -> void:  # AC-PLY-257
	await _abrir()
	var pausa: ControlDePausa = _almacen.get_node("Interfaz/ControlDePausa")
	var pantalla: PantallaDelCelular = _almacen.get_node("Interfaz/PantallaDelCelular")
	var recordatorio: Control = pantalla.get("_recordatorio")
	var marco: Control = _controles.get_node("Marco")
	assert_bool(recordatorio.is_visible_in_tree()).is_true()
	pausa.pedir_esc()
	await _cuadros()
	assert_bool(marco.is_visible_in_tree()).is_false()
	assert_bool(recordatorio.is_visible_in_tree()).is_false()
	pausa.pedir_esc()
	await _cuadros()
	assert_bool(marco.is_visible_in_tree()).is_true()
	assert_bool(recordatorio.is_visible_in_tree()).is_true()


func test_el_boton_apretado_se_ve() -> void:  # AC-PLY-258
	await _abrir()
	await _enfocar(_almacen.get_node("Objetos/Balde"))
	for nombre: StringName in [
		ControlesTactiles.AGACHARSE, ControlesTactiles.AGARRAR, ControlesTactiles.CELULAR
	]:
		assert_float(_realce(nombre)).is_zero()
		_dedo(0, _centro(nombre), true)
		await _cuadros()
		assert_float(_realce(nombre)).is_greater(0.0)
		_dedo(0, _centro(nombre), false)
		await _cuadros()
		_controles.call("_process", ReglasDelJugador.DURACION_DEL_BRILLO * 2.0)
		assert_float(_realce(nombre)).is_zero()


func test_el_router_se_apaga_y_prende_con_el_boton() -> void:  # AC-PLY-259
	var jornada := AnomaliasDeLaJornada.JORNADA_DEL_CORTE
	await _abrir(M.TACTIL, Partida.desde({"jornada": jornada, "medios": 0}))
	var router: Node3D = _almacen.get_node("Estructura/Router")
	var wifi: WifiDelLocal = _almacen.get("_wifi")
	await _balde_en_la_mano()
	await _enfocar(router)
	var lineas: Array = _jugador.get("_referencia")
	assert_array(lineas).contains([ReferenciaDeControles.Linea.INTERACTUAR_PRIMARIO])
	assert_array(lineas).not_contains([ReferenciaDeControles.Linea.DEJAR])
	var hora := Vector2i(AnomaliasDeLaJornada.HORA_DEL_CORTE, AnomaliasDeLaJornada.MINUTO_DEL_CORTE)
	RelojDePrueba.avanzar_hasta(_almacen.get("_reloj"), hora)
	_almacen.get_node("Estructura/tableroluz/StaticBody3D").accionar()
	await _enfocar(router)
	assert_int(wifi.estado()).is_equal(WifiDelLocal.Estado.DESCOMPUESTO)
	await _tocar(ControlesTactiles.AGARRAR)
	assert_int(wifi.estado()).is_equal(WifiDelLocal.Estado.APAGADO)
	await _tocar(ControlesTactiles.AGARRAR)
	assert_int(wifi.estado()).is_equal(WifiDelLocal.Estado.CON_WIFI)
	assert_object(_en_la_mano()).is_not_null()


func _dibujo(icono: BotonesTactiles.Icono) -> Texture2D:
	return ControlesTactiles.ICONOS[icono]


## La mira sobre `cuerpo` y el ícono que queda en el botón.
func _icono_sobre(cuerpo: Node3D, nombre: StringName) -> Texture2D:
	await _enfocar(cuerpo)
	assert_bool(_se_ve(nombre)).is_true()
	return _icono(nombre)


func test_la_puerta_cambia_el_dibujo_y_no_el_boton() -> void:  # AC-PLY-266
	await _abrir()
	var caja := ControlesTactiles.AGARRAR
	await _enfocar(_balde)
	var antes := _rect(_control(caja))
	var icono := await _icono_sobre(_puerta_del_deposito(), caja)
	assert_object(icono).is_same(_dibujo(BotonesTactiles.Icono.PUERTA))
	assert_that(_rect(_control(caja))).is_equal(antes)


func _caja_de_producto() -> Node3D:
	return _almacen.get("_cajas_de_productos")[Producto.Id.ACTRONCITO]


## Una unidad en la mano, sacada de su caja con el botón.
func _producto_en_la_mano() -> void:
	await _enfocar(_caja_de_producto())
	await _tocar(ControlesTactiles.INTERACTUAR)
	assert_object(_en_la_mano() as UnidadDeProducto).is_not_null()


func test_la_caja_de_producto_saca_y_mete() -> void:  # AC-PLY-266, AC-PLY-277
	await _abrir()
	var caja := _caja_de_producto()
	var icono := await _icono_sobre(caja, ControlesTactiles.AGARRAR)
	assert_object(icono).is_same(_dibujo(BotonesTactiles.Icono.CAJA))
	icono = await _icono_sobre(caja, ControlesTactiles.INTERACTUAR)
	assert_object(icono).is_same(_dibujo(BotonesTactiles.Icono.PRODUCTO))
	await _producto_en_la_mano()
	icono = await _icono_sobre(caja, ControlesTactiles.AGARRAR)
	assert_object(icono).is_same(_dibujo(BotonesTactiles.Icono.PRODUCTO))
	await _enfocar(null)
	assert_object(_icono(ControlesTactiles.AGARRAR)).is_same(
		_dibujo(BotonesTactiles.Icono.PRODUCTO)
	)
	var zonas: Array[Node] = _almacen.get("_reposicion_manual").find_children(
		"ZonaDe*", "Node3D", false, false
	)
	var casillero: Node3D = zonas[0].get_child(0)
	casillero.set("papel", Casillero.Papel.AGARRAR)
	icono = await _icono_sobre(casillero, ControlesTactiles.AGARRAR)
	assert_object(icono).is_same(_dibujo(BotonesTactiles.Icono.PRODUCTO))


func test_las_herramientas_conservan_su_icono() -> void:  # AC-PLY-266, AC-PLY-275
	await _abrir()
	var icono := await _icono_sobre(_balde, ControlesTactiles.AGARRAR)
	assert_object(icono).is_same(_dibujo(BotonesTactiles.Icono.BALDE))
	await _balde_en_la_mano()
	assert_object(_icono(ControlesTactiles.AGARRAR)).is_same(_dibujo(BotonesTactiles.Icono.BALDE))
	await _tocar(ControlesTactiles.AGARRAR)
	var mopa: Node3D = _almacen.get_node("Objetos/Mopa")
	icono = await _icono_sobre(mopa, ControlesTactiles.AGARRAR)
	assert_object(icono).is_same(_dibujo(BotonesTactiles.Icono.MOPA))
	var agarre: Agarre = _almacen.get("_agarre")
	assert_bool(agarre.pedir_agarrar(mopa.get("datos"), mopa)).is_true()
	var mancha: Node3D = _almacen.get("_limpieza").manchas()[0]
	icono = await _icono_sobre(mancha, ControlesTactiles.INTERACTUAR)
	assert_object(icono).is_same(_dibujo(BotonesTactiles.Icono.MOPA))


func test_frente_al_comprador_se_habla() -> void:  # AC-PLY-266, AC-PLY-276
	await _abrir()
	RelojDePrueba.avanzar_hasta(_almacen.get("_reloj"), Vector2i(20, 30))
	await _cuadros(4)
	var objetivo: Node3D = _almacen.get_node("Estructura/Ventanilla/Comprador/Objetivo")
	var icono := await _icono_sobre(objetivo, ControlesTactiles.AGARRAR)
	assert_object(icono).is_same(_dibujo(BotonesTactiles.Icono.GLOBO))
	await _tocar(ControlesTactiles.AGARRAR)
	var ventanilla: Puesto = _almacen.get_node("Estructura/Ventanilla")
	assert_bool(ventanilla.ofrece_agarrar()).is_true()
	assert_bool(_se_ve(ControlesTactiles.AGARRAR)).is_true()
	var familias: Vector2i = _jugador.get("_familias")
	assert_int(familias.y).is_equal(ReferenciaDeControles.Familia.PERSONA)
	assert_object(_icono(ControlesTactiles.AGARRAR)).is_same(_dibujo(BotonesTactiles.Icono.GLOBO))


func test_lo_fijo_muestra_lo_que_es() -> void:  # AC-PLY-278, AC-PLY-279
	await _abrir()
	var casos := {
		"Estructura/cajaregistradora/StaticBody3D": BotonesTactiles.Icono.TICKET,
		"Estructura/base compu/StaticBody3D": BotonesTactiles.Icono.MANO,
		(
			"Estructura/deposito_contenedor_grande_soporte/"
			+ "deposito_contenedor_bisagra_izquierda/CuerpoDeLaTapa"
		):
		BotonesTactiles.Icono.BOLSA,
		"Estructura/puerta/CuerpoDeLaHoja": BotonesTactiles.Icono.PUERTA,
	}
	for ruta: String in casos:
		var icono := await _icono_sobre(_almacen.get_node(ruta), ControlesTactiles.AGARRAR)
		assert_object(icono).is_same(_dibujo(casos[ruta]))
	await _producto_en_la_mano()
	var lector: Node3D = _almacen.get_node("Estructura/Lector")
	var icono := await _icono_sobre(lector, ControlesTactiles.AGARRAR)
	assert_object(icono).is_same(_dibujo(BotonesTactiles.Icono.LECTOR))


func test_examinando_el_ojo_es_volver() -> void:  # AC-PLY-266
	await _abrir()
	var ojo := ControlesTactiles.EXAMINAR
	await _balde_en_la_mano()
	assert_object(_icono(ojo)).is_same(_dibujo(BotonesTactiles.Icono.OJO))
	await _tocar(ojo)
	assert_object(_icono(ojo)).is_same(_dibujo(BotonesTactiles.Icono.VOLVER))
	await _tocar(ojo)
	# La física del jugador, que acá está quieta, es la que la vuelve a publicar al salir.
	await _enfocar(null)
	assert_object(_icono(ojo)).is_same(_dibujo(BotonesTactiles.Icono.OJO))
