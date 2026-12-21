extends GdUnitTestSuite

const TinYTia := preload("res://test/escenas/tin_y_tia.gd")
const RelojDePrueba := preload("res://test/reloj_de_prueba.gd")
const ESCENA := "res://src/escenas/almacen.tscn"

var _almacenes: Array[Node3D] = []
var _ruta_guardado_original := ""


func before_test() -> void:
	_ruta_guardado_original = Guardado.ruta_por_defecto


func after_test() -> void:
	get_tree().paused = false
	for almacen in _almacenes:
		almacen.get_node("Servicios/AudioDelAlmacen/Reproductor").silenciar()
		almacen.queue_free()
	_almacenes.clear()
	for _cuadro in 4:
		await get_tree().process_frame
	if Guardado.ruta_por_defecto != _ruta_guardado_original:
		Guardado.new().borrar()
		Guardado.ruta_por_defecto = _ruta_guardado_original


func _abrir(partida: Partida = null) -> Node3D:
	var almacen: Node3D = load(ESCENA).instantiate()
	if partida == null:
		partida = Partida.desde({"jornada": ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA})
	almacen.set("_partida", partida)
	almacen.set("compradores_de_la_apertura", TinYTia.en_cualquier_jornada)
	_almacenes.append(almacen)
	add_child(almacen)
	almacen.get_node("Jugador").set_physics_process(false)
	almacen.get_node("Jugador").set_process(false)
	almacen.get_node("Servicios/RelojDelTurno").set_process(false)
	almacen.get("_limpieza").set_physics_process(false)
	for _cuadro in 4:
		await get_tree().physics_frame
	return almacen


func _con_comprador(almacen: Node3D) -> Atencion:
	var atenciones: Ventanilla = almacen.get("_atenciones")
	RelojDePrueba.avanzar_hasta(almacen.get("_reloj"), Vector2i(20, 30))
	var comprador := atenciones.atencion().comprador()
	var guion := DialogosDeCompradores.new()
	guion.tin = PackedStringArray(["Inicial"])
	guion.despedida_tin = PackedStringArray(["Despedida"])
	comprador.dialogos = guion
	return atenciones.atencion()


func _pulsar_ventanilla(almacen: Node3D) -> void:
	var puesto: Node3D = almacen.get_node("Estructura/Ventanilla")
	if puesto.get("_abierta"):
		var evento := InputEventAction.new()
		evento.action = ReglasDeLosObjetos.ACCION_AGARRAR
		evento.pressed = true
		puesto.call("_input", evento)
	else:
		puesto.get_node("Comprador/Objetivo").call("accionar")


func _util_por_id(almacen: Node3D, id: StringName) -> Node3D:
	for util: Node3D in almacen.get("_utiles_de_limpieza"):
		var datos: ObjetoDelAlmacen = util.get("datos")
		if datos != null and datos.id == id:
			return util
	return null


func _agarrar_mopa(almacen: Node3D) -> Node3D:
	var agarre: Agarre = almacen.get("_agarre")
	agarre.soltar(true)
	var mopa := _util_por_id(almacen, ReglasDeLaLimpieza.ID_DE_LA_MOPA)
	var balde := _util_por_id(almacen, ReglasDeLaLimpieza.ID_DEL_BALDE)
	assert_object(mopa).is_not_null()
	assert_object(balde).is_not_null()
	if balde.call("lleva_a", mopa):
		balde.call("sacar_util")
		(almacen.get("_limpiador") as Limpiador).piso().sacar_mopa()
	assert_bool(agarre.pedir_agarrar(mopa.get("datos"), mopa)).is_true()
	assert_str(String(almacen.get("_jugador").call("id_en_la_mano"))).is_equal(
		String(ReglasDeLaLimpieza.ID_DE_LA_MOPA)
	)
	return mopa


func _mojar_y_secar(almacen: Node3D) -> void:
	var limpiador: Limpiador = almacen.get("_limpiador")
	var limpieza: Node = almacen.get("_limpieza")
	limpiador.piso().mopa().enjuagar()
	assert_bool(limpiador.piso().mopa().esta_mojada()).is_true()
	limpieza.call("_physics_process", ReglasDeLaLimpieza.DURACION_DE_LA_CARGA)
	assert_bool(limpiador.piso().mopa().esta_mojada()).is_false()


func _avanzar_subtitulo(almacen: Node3D, segundos: float) -> void:
	var hud: Hud = almacen.get("_hud")
	hud.call("_process", segundos)
	almacen.call("_process", segundos)


func _texto_de_la_linea(hud: Hud) -> String:
	var subtitulo: Label = hud.get("_subtitulo")
	return subtitulo.text


func test_se_muestra_una_vez_en_la_mano_y_no_se_repite_tras_retomar() -> void:  # AC-SUB-019
	var almacen := await _abrir()
	var hud: Hud = almacen.get("_hud")
	var partida: Partida = almacen.get("_partida")
	_agarrar_mopa(almacen)
	assert_bool(hud.hay_subtitulo()).is_false()
	assert_bool(partida.mopa_secada()).is_false()
	_mojar_y_secar(almacen)
	assert_bool(hud.hay_subtitulo()).is_true()
	assert_bool(partida.mopa_secada()).is_true()
	assert_str(_texto_de_la_linea(hud)).is_not_empty()
	_avanzar_subtitulo(almacen, Subtitulo.duracion(_texto_de_la_linea(hud)) + Subtitulo.DESVANECIDO)
	assert_bool(hud.hay_subtitulo()).is_false()
	# Segundo secado en la misma jornada: no se repite.
	_mojar_y_secar(almacen)
	assert_bool(hud.hay_subtitulo()).is_false()
	# Otra jornada de la misma partida: no se repite.
	almacen.call("_al_abrir_la_jornada", ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA + 1)
	_agarrar_mopa(almacen)
	_mojar_y_secar(almacen)
	assert_bool(hud.hay_subtitulo()).is_false()
	# Retomar la partida guardada: no se repite.
	var guardada := Partida.desde(PoliticaDeGuardado.datos(partida))
	assert_bool(guardada.mopa_secada()).is_true()
	var retomada := await _abrir(guardada)
	_agarrar_mopa(retomada)
	_mojar_y_secar(retomada)
	assert_bool((retomada.get("_hud") as Hud).hay_subtitulo()).is_false()
	# Partida nueva: vuelve a salir una vez.
	var nueva := await _abrir(
		Partida.desde({"jornada": ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA})
	)
	_agarrar_mopa(nueva)
	_mojar_y_secar(nueva)
	assert_bool((nueva.get("_hud") as Hud).hay_subtitulo()).is_true()
	assert_bool((nueva.get("_partida") as Partida).mopa_secada()).is_true()


func test_fuera_de_la_mano_o_en_el_balde_no_muestra_ni_marca() -> void:  # AC-SUB-064
	var almacen := await _abrir()
	var hud: Hud = almacen.get("_hud")
	var partida: Partida = almacen.get("_partida")
	var agarre: Agarre = almacen.get("_agarre")
	var balde: Node3D = almacen.get_node("Objetos/Balde")
	var mopa: Node3D = almacen.get_node("Objetos/Mopa")
	# 1. Con el balde en la mano y la mopa adentro.
	assert_bool(balde.call("lleva_a", mopa)).is_true()
	assert_bool(agarre.pedir_agarrar(balde.get("datos"), balde)).is_true()
	assert_str(String(almacen.get("_jugador").call("id_en_la_mano"))).is_equal(
		String(ReglasDeLaLimpieza.ID_DEL_BALDE)
	)
	_mojar_y_secar(almacen)
	assert_bool(hud.hay_subtitulo()).is_false()
	assert_bool(partida.mopa_secada()).is_false()
	# 2. Apoyada, con las manos vacías.
	agarre.soltar(true)
	balde.call("sacar_util")
	(almacen.get("_limpiador") as Limpiador).piso().sacar_mopa()
	_mojar_y_secar(almacen)
	assert_bool(hud.hay_subtitulo()).is_false()
	assert_bool(partida.mopa_secada()).is_false()
	# Agarrarla después de secarse no muestra nada.
	_agarrar_mopa(almacen)
	assert_bool(hud.hay_subtitulo()).is_false()
	assert_bool(partida.mopa_secada()).is_false()
	# 3. Otro objeto en la mano.
	agarre.soltar(true)
	var jabon: Node3D = almacen.get_node("Objetos/JabonAmarillo")
	assert_bool(agarre.pedir_agarrar(jabon.get("datos"), jabon)).is_true()
	_mojar_y_secar(almacen)
	assert_bool(hud.hay_subtitulo()).is_false()
	assert_bool(partida.mopa_secada()).is_false()


func test_con_otro_subtitulo_no_reemplaza_ni_marca() -> void:  # AC-SUB-065
	var almacen := await _abrir()
	_con_comprador(almacen)
	var hud: Hud = almacen.get("_hud")
	var partida: Partida = almacen.get("_partida")
	var limpiador: Limpiador = almacen.get("_limpiador")
	_agarrar_mopa(almacen)
	# 1. Subtítulo de una mancha de caca recién borrada.
	limpiador.pasada_dada.emit(PisoDelLocal.Lugar.PARED_DEL_OTRO_INODORO)
	var texto_caca := _texto_de_la_linea(hud)
	assert_bool(hud.hay_subtitulo()).is_true()
	assert_str(texto_caca).is_not_empty()
	_mojar_y_secar(almacen)
	assert_str(_texto_de_la_linea(hud)).is_equal(texto_caca)
	assert_bool(partida.mopa_secada()).is_false()
	_avanzar_subtitulo(almacen, Subtitulo.duracion(texto_caca) + Subtitulo.DESVANECIDO)
	assert_bool(hud.hay_subtitulo()).is_false()
	# 2. Pensamiento común.
	var comun := "Un pensamiento cualquiera."
	almacen.call("_pensar", comun)
	assert_str(_texto_de_la_linea(hud)).is_equal(comun)
	_mojar_y_secar(almacen)
	assert_str(_texto_de_la_linea(hud)).is_equal(comun)
	assert_bool(partida.mopa_secada()).is_false()
	# 3. Texto que ya se está desvaneciendo.
	_avanzar_subtitulo(almacen, Subtitulo.duracion(comun) + Subtitulo.DESVANECIDO * 0.5)
	var opacidad_antes := (hud.get("_subtitulo") as Label).modulate.a
	assert_bool(hud.hay_subtitulo()).is_true()
	assert_float(opacidad_antes).is_between(0.0, 1.0)
	_mojar_y_secar(almacen)
	assert_str(_texto_de_la_linea(hud)).is_equal(comun)
	assert_float((hud.get("_subtitulo") as Label).modulate.a).is_equal_approx(opacidad_antes, 0.01)
	assert_bool(partida.mopa_secada()).is_false()
	_avanzar_subtitulo(almacen, Subtitulo.DESVANECIDO)
	assert_bool(hud.hay_subtitulo()).is_false()
	# 4. Entrega de comprador.
	almacen.call("_decir_entrega", "Acá tenés el pedido.")
	var comprador: Control = hud.get("_comprador")
	var texto_entrega := (hud.get("_texto_del_comprador") as RichTextLabel).text
	assert_bool(hud.hay_subtitulo()).is_true()
	assert_bool(comprador.visible).is_true()
	_mojar_y_secar(almacen)
	assert_bool(comprador.visible).is_true()
	assert_str((hud.get("_texto_del_comprador") as RichTextLabel).text).is_equal(texto_entrega)
	assert_bool(partida.mopa_secada()).is_false()
	_avanzar_subtitulo(almacen, Subtitulo.duracion(texto_entrega) + Subtitulo.DESVANECIDO)
	assert_bool(hud.hay_subtitulo()).is_false()
	# 5. Cola de pensamientos reproduciéndose (incluye la brecha entre dos pensamientos).
	_pulsar_ventanilla(almacen)
	almacen.call("_pensar", "Uno en cola.")
	almacen.call("_pensar", "Dos en cola.")
	_pulsar_ventanilla(almacen)
	assert_bool(almacen.get("_reproduciendo_cola")).is_true()
	hud.call("_process", Subtitulo.duracion("Uno en cola.") + Subtitulo.DESVANECIDO)
	assert_bool(hud.hay_subtitulo()).is_false()
	_mojar_y_secar(almacen)
	assert_bool(hud.hay_subtitulo()).is_false()
	assert_bool(partida.mopa_secada()).is_false()


func test_secado_al_terminar_cola_de_un_pensamiento_muestra_y_marca() -> void:  # AC-SUB-019
	var almacen := await _abrir()
	_con_comprador(almacen)
	var hud: Hud = almacen.get("_hud")
	var partida: Partida = almacen.get("_partida")
	_agarrar_mopa(almacen)
	_pulsar_ventanilla(almacen)
	var unico := "Único en cola."
	almacen.call("_pensar", unico)
	_pulsar_ventanilla(almacen)
	assert_bool(almacen.get("_reproduciendo_cola")).is_true()
	assert_array(almacen.get("_cola_de_pensamientos")).is_empty()
	hud.call("_process", Subtitulo.duracion(unico) + Subtitulo.DESVANECIDO)
	assert_bool(hud.hay_subtitulo()).is_false()
	assert_bool(almacen.get("_reproduciendo_cola")).is_true()
	_mojar_y_secar(almacen)
	assert_bool(hud.hay_subtitulo()).is_true()
	assert_str(_texto_de_la_linea(hud)).is_equal(
		SubtitulosDeLosGestos.texto(SubtitulosDeLosGestos.Id.MOPA_BERRETA)
	)
	assert_bool(partida.mopa_secada()).is_true()
	assert_bool(almacen.get("_reproduciendo_cola")).is_false()


func test_con_ventanilla_abierta_no_muestra_ni_encola() -> void:  # AC-SUB-066
	var almacen := await _abrir()
	_con_comprador(almacen)
	var hud: Hud = almacen.get("_hud")
	var partida: Partida = almacen.get("_partida")
	var puesto: Node3D = almacen.get_node("Estructura/Ventanilla")
	_agarrar_mopa(almacen)
	_pulsar_ventanilla(almacen)
	assert_bool(puesto.get("_abierta")).is_true()
	_mojar_y_secar(almacen)
	assert_bool(hud.hay_subtitulo()).is_false()
	assert_array(almacen.get("_cola_de_pensamientos")).is_empty()
	assert_bool(partida.mopa_secada()).is_false()
	_pulsar_ventanilla(almacen)
	assert_bool(puesto.get("_abierta")).is_false()
	assert_bool(hud.hay_subtitulo()).is_false()
	assert_bool(partida.mopa_secada()).is_false()


func test_durante_examen_de_la_mopa_no_muestra_ni_queda_pendiente() -> void:  # AC-SUB-067
	var almacen := await _abrir()
	var hud: Hud = almacen.get("_hud")
	var partida: Partida = almacen.get("_partida")
	var jugador: Node3D = almacen.get("_jugador")
	var examen: Examen = jugador.get("examen")
	var mopa := _agarrar_mopa(almacen)
	var tecla := InputEventAction.new()
	tecla.action = ReglasDeLosObjetos.ACCION_EXAMINAR
	tecla.pressed = true
	jugador.set("_enfocado", mopa)
	jugador.call("_unhandled_input", tecla)
	assert_bool(examen.esta_examinando()).is_true()
	var texto_examen := _texto_de_la_linea(hud)
	assert_bool(hud.hay_subtitulo()).is_true()
	assert_str(texto_examen).is_not_empty()
	_mojar_y_secar(almacen)
	assert_str(_texto_de_la_linea(hud)).is_equal(texto_examen)
	assert_bool(partida.mopa_secada()).is_false()
	# Al terminar el examen no sale ni marca.
	jugador.call("_unhandled_input", tecla)
	assert_bool(examen.esta_examinando()).is_false()
	assert_bool(hud.hay_subtitulo()).is_false()
	assert_bool(partida.mopa_secada()).is_false()


func test_dos_secados_omitidos_permiten_mostrarla_en_el_tercero() -> void:  # AC-SUB-068
	var almacen := await _abrir()
	_con_comprador(almacen)
	var hud: Hud = almacen.get("_hud")
	var partida: Partida = almacen.get("_partida")
	_agarrar_mopa(almacen)
	# Secado 1: otro texto en pantalla.
	var previo := "Otro subtítulo."
	almacen.call("_pensar", previo)
	_mojar_y_secar(almacen)
	assert_str(_texto_de_la_linea(hud)).is_equal(previo)
	assert_bool(partida.mopa_secada()).is_false()
	_avanzar_subtitulo(almacen, Subtitulo.duracion(previo) + Subtitulo.DESVANECIDO)
	# Secado 2: ventanilla abierta.
	_pulsar_ventanilla(almacen)
	_mojar_y_secar(almacen)
	assert_bool(hud.hay_subtitulo()).is_false()
	assert_bool(partida.mopa_secada()).is_false()
	_pulsar_ventanilla(almacen)
	assert_bool(hud.hay_subtitulo()).is_false()
	# Secado 3: en la mano, línea vacía, ventanilla cerrada y sin cola.
	_mojar_y_secar(almacen)
	assert_bool(hud.hay_subtitulo()).is_true()
	assert_bool(partida.mopa_secada()).is_true()
