## El reinicio de partida libera el almacén anterior antes de instanciar el nuevo, evitando que
## coexistan dos árboles completos en memoria durante el relevo.
extends GdUnitTestSuite

const ESCENA_DEL_ALMACEN := "res://src/escenas/almacen.tscn"
const CUADROS_MAXIMOS_DEL_RELEVO := 10

var _escena_anterior: Node
var _ruta_guardado_anterior: String
var _ids_a_limpiar: Array[int] = []


func before_test() -> void:
	_escena_anterior = get_tree().current_scene
	_ruta_guardado_anterior = Guardado.ruta_por_defecto
	Guardado.ruta_por_defecto = "user://memoria_partida_nueva_1075.guardado"
	Guardado.new().borrar()
	_ids_a_limpiar = []


func after_test() -> void:
	get_tree().paused = false
	get_tree().current_scene = _escena_anterior
	for id_nodo: int in _ids_a_limpiar:
		if is_instance_id_valid(id_nodo):
			var objeto := instance_from_id(id_nodo)
			if objeto is Node:
				_liberar_almacen(objeto as Node)
	_ids_a_limpiar = []
	for hijo: Node in get_tree().root.get_children():
		if hijo.scene_file_path == ESCENA_DEL_ALMACEN and hijo != _escena_anterior:
			_liberar_almacen(hijo)
	await get_tree().process_frame
	await get_tree().process_frame
	Guardado.new().borrar()
	Guardado.ruta_por_defecto = _ruta_guardado_anterior


func _liberar_almacen(nodo: Node) -> void:
	for tipo: String in ["AudioStreamPlayer", "AudioStreamPlayer3D"]:
		for audio: Node in nodo.find_children("*", tipo, true, false):
			audio.call("stop")
			audio.set("stream", null)
	if not nodo.is_queued_for_deletion():
		nodo.queue_free()


func _abrir_almacen(jornada: int = 1) -> Node3D:
	var almacen: Node3D = (load(ESCENA_DEL_ALMACEN) as PackedScene).instantiate()
	almacen.set("_partida", Partida.desde(PartidaSerializada.sanear({"jornada": jornada})))
	get_tree().root.add_child(almacen)
	get_tree().current_scene = almacen
	_ids_a_limpiar.append(almacen.get_instance_id())
	await get_tree().process_frame
	return almacen


func _almacenes_en_root() -> Array[Node]:
	var encontrados: Array[Node] = []
	for hijo: Node in get_tree().root.get_children():
		if hijo.scene_file_path == ESCENA_DEL_ALMACEN:
			encontrados.append(hijo)
	return encontrados


func _esperar_relevo(nuevos: Array[Node]) -> void:
	for _cuadro: int in CUADROS_MAXIMOS_DEL_RELEVO:
		if not nuevos.is_empty() and get_tree().current_scene == nuevos[0]:
			break
		await get_tree().process_frame


func test_abrir_partida_nueva_libera_el_anterior_antes_de_instanciar_el_nuevo() -> void:
	var guardado := Guardado.new()
	guardado.escribir(PartidaSerializada.sanear({"jornada": 3}))
	assert_bool(guardado.hay_guardado()).is_true()

	var anterior := await _abrir_almacen(3)
	var id_anterior := anterior.get_instance_id()
	var eventos: Array[String] = []
	var anterior_viva_al_entrar: Array[bool] = []
	var almacenes_simultaneos: Array[int] = []
	var nuevos: Array[Node] = []

	anterior.tree_exited.connect(func() -> void: eventos.append("anterior_salio"))
	var al_entrar := func(nodo: Node) -> void:
		if nodo.scene_file_path != ESCENA_DEL_ALMACEN:
			return
		eventos.append("nuevo_entro")
		anterior_viva_al_entrar.append(is_instance_id_valid(id_anterior))
		almacenes_simultaneos.append(_almacenes_en_root().size())
		nuevos.append(nodo)
		_ids_a_limpiar.append(nodo.get_instance_id())
	get_tree().root.child_entered_tree.connect(al_entrar)

	anterior.call("_comenzar_nueva_partida")

	assert_bool(anterior.is_inside_tree()).is_false()
	assert_bool(anterior.is_queued_for_deletion()).is_true()
	assert_object(get_tree().current_scene).is_null()

	await _esperar_relevo(nuevos)
	get_tree().root.child_entered_tree.disconnect(al_entrar)

	assert_array(nuevos).has_size(1)
	assert_array(eventos).is_equal(["anterior_salio", "nuevo_entro"])
	assert_array(anterior_viva_al_entrar).is_equal([false])
	assert_array(almacenes_simultaneos).is_equal([1])
	assert_bool(is_instance_valid(anterior)).is_false()

	var nuevo: Node = nuevos[0]
	assert_object(get_tree().current_scene).is_same(nuevo)
	assert_bool(guardado.hay_guardado()).is_false()
	assert_int((nuevo.get("_partida") as Partida).jornada()).is_equal(
		ReglasDeLaPartida.PRIMERA_JORNADA
	)
	var instrucciones: PantallaDeInstrucciones = nuevo.get_node("Interfaz/PantallaDeInstrucciones")
	assert_bool(instrucciones.visible).is_true()
	assert_array(_almacenes_en_root()).has_size(1)


func test_abrir_partida_nueva_dos_veces_seguidas_crea_un_solo_almacen() -> void:
	var anterior := await _abrir_almacen(2)
	var nuevos: Array[Node] = []
	var al_entrar := func(nodo: Node) -> void:
		if nodo.scene_file_path != ESCENA_DEL_ALMACEN:
			return
		nuevos.append(nodo)
		_ids_a_limpiar.append(nodo.get_instance_id())
	get_tree().root.child_entered_tree.connect(al_entrar)

	anterior.call("abrir_partida_nueva")
	anterior.call("abrir_partida_nueva")

	await _esperar_relevo(nuevos)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().root.child_entered_tree.disconnect(al_entrar)

	assert_array(nuevos).has_size(1)
	assert_bool(is_instance_valid(anterior)).is_false()
	assert_object(get_tree().current_scene).is_same(nuevos[0])
	assert_array(_almacenes_en_root()).has_size(1)


func test_abrir_partida_nueva_con_el_arbol_pausado_completa_el_relevo() -> void:
	var anterior := await _abrir_almacen(2)
	var id_anterior := anterior.get_instance_id()
	var nuevos: Array[Node] = []
	var anterior_viva_al_entrar: Array[bool] = []
	var al_entrar := func(nodo: Node) -> void:
		if nodo.scene_file_path != ESCENA_DEL_ALMACEN:
			return
		anterior_viva_al_entrar.append(is_instance_id_valid(id_anterior))
		nuevos.append(nodo)
		_ids_a_limpiar.append(nodo.get_instance_id())
	get_tree().root.child_entered_tree.connect(al_entrar)

	get_tree().paused = true
	anterior.call("abrir_partida_nueva")

	await _esperar_relevo(nuevos)
	get_tree().root.child_entered_tree.disconnect(al_entrar)

	assert_array(nuevos).has_size(1)
	assert_array(anterior_viva_al_entrar).is_equal([false])
	assert_bool(is_instance_valid(anterior)).is_false()
	assert_bool(get_tree().paused).is_false()
	assert_object(get_tree().current_scene).is_same(nuevos[0])
	var instrucciones: PantallaDeInstrucciones = nuevos[0].get_node(
		"Interfaz/PantallaDeInstrucciones"
	)
	assert_bool(instrucciones.visible).is_true()


func test_abrir_partida_nueva_sin_scene_file_path_no_cuelga_current_scene() -> void:
	var almacen := await _abrir_almacen(1)
	almacen.scene_file_path = ""
	var nuevos: Array[Node] = []
	var al_entrar := func(nodo: Node) -> void:
		if nodo.scene_file_path == ESCENA_DEL_ALMACEN:
			nuevos.append(nodo)
			_ids_a_limpiar.append(nodo.get_instance_id())
	get_tree().root.child_entered_tree.connect(al_entrar)

	await (
		assert_error(func() -> void: almacen.call("abrir_partida_nueva"))
		. is_push_error("Almacen sin archivo de escena para abrir partida nueva")
	)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().root.child_entered_tree.disconnect(al_entrar)

	assert_array(nuevos).is_empty()
	assert_bool(is_instance_valid(almacen)).is_true()
	assert_bool(almacen.is_inside_tree()).is_true()
	assert_object(get_tree().current_scene).is_same(almacen)
