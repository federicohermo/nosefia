extends GdUnitTestSuite


func _disposicion(
	jornada: int = ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA
) -> DisposicionDeLaGondola:
	if jornada < ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA:
		return load("res://src/escenas/puestos/disposicion_de_prueba.tres")
	return load("res://src/escenas/puestos/disposicion_de_la_gondola.tres")


func _casilleros_medidos(
	jornada: int = ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA
) -> Dictionary[Producto.Id, int]:
	var disposicion := _disposicion(jornada)
	var casilleros: Dictionary[Producto.Id, int] = {}
	for producto in Catalogo.todos():
		casilleros[producto.id] = disposicion.casilleros_de(producto.id)
	return casilleros


func _casilleros_reponibles(
	jornada: int = ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA
) -> Dictionary[Producto.Id, int]:
	var disposicion := _disposicion(jornada)
	var casilleros: Dictionary[Producto.Id, int] = {}
	for producto in Catalogo.todos():
		casilleros[producto.id] = disposicion.filas_de_adelante[producto.id]
	return casilleros


func _comprobar_tandas(
	puesto: Node3D, totales: Dictionary[Producto.Id, int], reponibles: Dictionary[Producto.Id, int]
) -> void:
	var tandas: Dictionary[Producto.Id, Array] = puesto.call("tandas")
	var posiciones: Dictionary[Producto.Id, Array] = puesto.call("posiciones")
	for producto in Catalogo.todos():
		var numerados: Array[int] = []
		for tanda: PackedInt32Array in tandas[producto.id]:
			numerados.append_array(Array(tanda))
		numerados.sort()
		assert_array(numerados).is_equal(range(totales[producto.id]))
		assert_int(tandas[producto.id][0].size()).is_equal(reponibles[producto.id])
		var lugares: Array = posiciones[producto.id]
		assert_int(lugares.size()).is_equal(tandas[producto.id].size())
		for indice in lugares.size():
			assert_int(lugares[indice].size()).is_equal(tandas[producto.id][indice].size())


func _azar(semilla: int) -> RandomNumberGenerator:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	return azar


func _completar_compra_fisica(atencion: Atencion, estante: Estante, desde_gondola: bool) -> int:
	atencion.interactuar(null)
	while not atencion.dialogo().terminado():
		atencion.interactuar(null)
	var productos_del_ticket: Array[Producto] = []
	var vaciados := 0
	for producto in atencion.comprador().pedido().productos():
		for unidad in atencion.comprador().pedido().unidades_de(producto):
			var ocupados := estante.casilleros_ocupados(producto)
			var sacada: UnidadDeProducto
			if desde_gondola and not ocupados.is_empty():
				var antes := estante.unidades_en_gondola(producto)
				sacada = estante.agarrar(producto, ocupados[0])
				var despues := estante.unidades_en_gondola(producto)
				if despues != antes - 1:
					assert_int(despues).is_equal(antes - 1)
				vaciados += 1
			else:
				sacada = estante.retirar(producto)
			if sacada == null:
				assert_object(sacada).is_not_null()
			var resultado := atencion.interactuar(sacada)
			if resultado != RecepcionDeCompra.Resultado.ACEPTADA:
				assert_int(resultado).is_equal(RecepcionDeCompra.Resultado.ACEPTADA)
			productos_del_ticket.append(producto)
	var cierre := atencion.interactuar(Ticket.new(productos_del_ticket))
	if cierre != RecepcionDeCompra.Resultado.COMPLETA:
		assert_int(cierre).is_equal(RecepcionDeCompra.Resultado.COMPLETA)
	if not atencion.vendida():
		assert_bool(atencion.vendida()).is_true()
	return vaciados


func test_doscientas_semillas_venden_y_reponen() -> void:  # AC-STK-033, AC-STK-035, AC-STK-099
	var primera := ReglasDeLaPartida.PRIMERA_JORNADA
	var corridas := 0
	var fisicas_desde_gondola := 0
	for jornada in range(primera + 1, primera + ReglasDeLaPartida.JORNADAS_DE_LA_PARTIDA):
		var casilleros := _casilleros_medidos(jornada)
		var reponibles := _casilleros_reponibles(jornada)
		var catalogo := Catalogo.de_la_jornada(jornada)
		for semilla in 200:
			# La noche de compras físicas se recorre dos veces: cajas y casilleros ocupados.
			var compradores_iniciales := Compradores.de_la_jornada(jornada, semilla)
			var fisica := compradores_iniciales[0].tiene_horario()
			for desde_gondola: bool in [false, true] if fisica else [false]:
				var compradores := (
					Compradores.de_la_jornada(jornada, semilla)
					if desde_gondola
					else compradores_iniciales
				)
				var inventario := Apertura.inventario_de_la_jornada(
					jornada, compradores, casilleros, reponibles, _azar(semilla)
				)
				var estante := Estante.new(inventario, catalogo)
				if estante.completada():
					assert_bool(estante.completada()).is_false()
				var tarea := TareaDeAtender.new(compradores, inventario)
				var huecos_por_ventas := 0
				for comprador in compradores:
					var atencion: Atencion
					if tarea.fisica():
						tarea.avanzar(comprador.horario.x)
						atencion = tarea.atencion()
						if atencion.comprador() != comprador:
							assert_object(atencion.comprador()).is_same(comprador)
						huecos_por_ventas += _completar_compra_fisica(
							atencion, estante, desde_gondola
						)
					else:
						var atendido := tarea.atender()
						if atendido != comprador:
							assert_object(atendido).is_same(comprador)
						atencion = tarea.atencion()
						var cobro := atencion.cobrar()
						if cobro != Atencion.Resultado.COBRADA:
							assert_int(cobro).is_equal(Atencion.Resultado.COBRADA)
					if not atencion.vendida():
						assert_bool(atencion.vendida()).is_true()
				if not tarea.completada():
					assert_bool(tarea.completada()).is_true()
				if desde_gondola:
					if huecos_por_ventas <= 0:
						assert_int(huecos_por_ventas).is_greater(0)
					fisicas_desde_gondola += 1
				for producto in catalogo:
					for casillero in estante.casilleros_vacios(producto):
						var unidad := estante.retirar(producto)
						if unidad == null:
							assert_object(unidad).is_not_null()
						var rechazo := estante.colocar_unidad(unidad, producto, casillero)
						if rechazo != Estante.Rechazo.NINGUNO:
							assert_int(rechazo).is_equal(Estante.Rechazo.NINGUNO)
					var en_gondola := estante.unidades_en_gondola(producto)
					if en_gondola != casilleros[producto.id]:
						assert_int(en_gondola).is_equal(casilleros[producto.id])
				if not estante.completada():
					assert_bool(estante.completada()).is_true()
				corridas += 1
	assert_int(corridas).is_greater(0)
	assert_int(fisicas_desde_gondola).is_greater(0)


func _almacen_de(partida: Partida) -> Node3D:
	var escena := load("res://src/escenas/almacen.tscn") as PackedScene
	var almacen: Node3D = auto_free(escena.instantiate())
	almacen.set("_partida", partida)
	add_child(almacen)
	almacen.get("_jugador").set_physics_process(false)
	return almacen


func _faltantes_de(almacen: Node3D) -> Dictionary[Producto.Id, int]:
	var estante: Estante = almacen.get("_repositor").estante()
	var faltantes: Dictionary[Producto.Id, int] = {}
	for producto in Catalogo.todos():
		var falta := estante.cupo(producto) - estante.unidades_en_gondola(producto)
		if falta > 0:
			faltantes[producto.id] = falta
	return faltantes


func test_la_escena_reproduce_y_continua_el_azar_de_la_apertura() -> void:  # AC-STK-034
	var almacen := _almacen_de(
		Partida.desde({"jornada": ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA})
	)
	var puesto: Node3D = almacen.get("_reposicion_manual")
	assert_dict(puesto.call("casilleros")).is_equal(_casilleros_medidos())
	_comprobar_tandas(puesto, _casilleros_medidos(), _casilleros_reponibles())
	var azar: RandomNumberGenerator = almacen.get("azar_de_la_apertura")
	var control := _azar(17)
	azar.seed = 17
	for jornada: int in [
		ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA,
		ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA,
		ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA + 1
	]:
		almacen.call("_al_abrir_la_jornada", jornada)
		var compradores: Array[Comprador] = almacen.get("_atenciones").tarea().get("_compradores")
		var tandas: Dictionary[Producto.Id, Array] = puesto.call("tandas")
		var posiciones: Dictionary[Producto.Id, Array] = puesto.call("posiciones")
		var esperado := Apertura.vacios_de_la_jornada(
			jornada, compradores, tandas, control, posiciones
		)
		var estante: Estante = almacen.get("_repositor").estante()
		for producto in Catalogo.todos():
			assert_array(estante.casilleros_vacios(producto)).is_equal(
				esperado.get(producto.id, [])
			)
		assert_dict(_faltantes_de(almacen)).is_equal(Apertura.faltantes_de(esperado))
		assert_int(azar.state).is_equal(control.state)
		assert_object(almacen.get("azar_de_la_apertura")).is_same(azar)
	azar.seed = 17
	almacen.call("_al_abrir_la_jornada", ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA)
	var primera := _faltantes_de(almacen)
	azar.seed = 17
	almacen.call("_al_abrir_la_jornada", ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA)
	assert_dict(_faltantes_de(almacen)).is_equal(primera)


func _productos_de(compradores: Array[Comprador]) -> Array:
	var ids: Array = []
	for comprador in compradores:
		for producto in comprador.pedido().productos():
			ids.append(producto.id)
	return ids


func test_la_escena_sortea_con_la_semilla_de_la_partida() -> void:  # AC-CTR-072, AC-CTR-073
	var tercera := ReglasDeLaPartida.PRIMERA_JORNADA + 2
	var partida := Partida.desde({"jornada": tercera})
	var almacen := _almacen_de(partida)
	var esperados := _productos_de(Compradores.de_la_jornada(tercera, partida.semilla))
	for _apertura in 2:
		almacen.call("_al_abrir_la_jornada", tercera)
		var compradores: Array[Comprador] = almacen.get("_atenciones").tarea().get("_compradores")
		assert_array(_productos_de(compradores)).is_equal(esperados)
