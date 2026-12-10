## El enlace entre el cierre de la jornada y el guardado, con el ciclo corriendo a fuerza de reloj.
extends GdUnitTestSuite

const ENLACE := "res://src/sistemas/marco/enlace_de_guardado.gd"
const RelojDePrueba := preload("res://test/reloj_de_prueba.gd")
const TransporteDePrueba := preload("res://test/transporte_de_prueba.gd")


## Un guardado de verdad que además cuenta cuántas veces lo llamaron.
class GuardadoQueCuenta:
	extends Guardado

	var escrituras: int = 0
	var borrados: int = 0

	func escribir(datos: Dictionary) -> bool:
		escrituras += 1
		return super.escribir(datos)

	func borrar() -> void:
		borrados += 1
		super.borrar()

	func llamadas() -> int:
		return escrituras + borrados


var _reloj: RelojDelTurno
var _ciclo: CicloDeJornadas


func _guardado() -> GuardadoQueCuenta:
	var guardado := GuardadoQueCuenta.new()
	guardado.ruta = create_temp_dir("enlace").path_join("partida.guardado")
	guardado.borrar()
	guardado.borrados = 0
	return guardado


func _arrancar(partida: Partida, guardado: Guardado, nube: TraductorDeLaNube = null) -> void:
	_reloj = auto_free(RelojDelTurno.new())
	_ciclo = auto_free(CicloDeJornadas.new())
	auto_free(EnlaceDeGuardado.new(_ciclo, guardado, nube))
	_ciclo.arrancar(partida, _reloj)


func _en_la_jornada(jornada: int) -> Partida:
	return Partida.desde(
		PartidaSerializada.sanear(
			{PartidaSerializada.clave(PartidaSerializada.Campo.JORNADA): jornada}
		)
	)


func _agotar_la_noche() -> void:
	RelojDePrueba.avanzar_turno(_reloj, Reglas.DURACION_DEL_TURNO)


func _jugar_la_noche_impecable() -> void:
	for tarea in _ciclo.partida().obligatorias():
		_reloj.completar(tarea)
	_agotar_la_noche()


func test_el_cierre_de_una_jornada_intermedia_guarda_una_vez() -> void:  # AC-SAV-001
	var guardado := _guardado()
	var partida := _en_la_jornada(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA)
	_arrancar(partida, guardado)
	_agotar_la_noche()
	assert_bool(partida.terminada()).is_false()
	assert_int(guardado.escrituras).is_equal(1)
	assert_int(guardado.llamadas()).is_equal(1)
	var retomada := Partida.desde(guardado.cargar())
	assert_int(retomada.jornada()).is_equal(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA + 1)
	assert_int(retomada.jornada()).is_equal(partida.jornada())
	assert_int(retomada.apercibimientos()).is_equal(partida.apercibimientos())
	assert_int(retomada.apercibimientos()).is_greater(0)


func test_el_ultimo_cierre_borra_con_una_sola_llamada() -> void:  # AC-SAV-002
	var guardado := _guardado()
	guardado.escribir(PartidaSerializada.sanear({}))
	guardado.escrituras = 0
	var ultima := ReglasDeLaPartida.PRIMERA_JORNADA + ReglasDeLaPartida.JORNADAS_DE_LA_PARTIDA - 1
	var partida := _en_la_jornada(ultima)
	_arrancar(partida, guardado)
	_jugar_la_noche_impecable()
	assert_int(partida.final()).is_equal(Partida.Final.CONTRATO_CUMPLIDO)
	assert_int(guardado.llamadas()).is_equal(1)
	assert_int(guardado.borrados).is_equal(1)
	assert_bool(FileAccess.file_exists(guardado.ruta)).is_false()


func test_el_final_2_tambien_borra_con_una_sola_llamada() -> void:  # AC-SAV-002
	var guardado := _guardado()
	guardado.escribir(PartidaSerializada.sanear({}))
	guardado.escrituras = 0
	var ultima := ReglasDeLaPartida.PRIMERA_JORNADA + ReglasDeLaPartida.JORNADAS_DE_LA_PARTIDA - 1
	var partida := _en_la_jornada(ultima)
	partida.expediente.registrar("2A")
	_arrancar(partida, guardado)
	_jugar_la_noche_impecable()
	assert_int(partida.final()).is_equal(Partida.Final.LOCURA_PARANOICA)
	assert_int(guardado.llamadas()).is_equal(1)
	assert_int(guardado.borrados).is_equal(1)
	assert_bool(FileAccess.file_exists(guardado.ruta)).is_false()


func test_dos_noches_graves_seguidas_borran_el_guardado() -> void:  # AC-SAV-003
	var guardado := _guardado()
	var partida := _en_la_jornada(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA)
	_arrancar(partida, guardado)
	_agotar_la_noche()
	assert_bool(FileAccess.file_exists(guardado.ruta)).is_true()
	_ciclo.abrir_la_jornada()
	_agotar_la_noche()
	assert_int(partida.final()).is_equal(Partida.Final.DESPEDIDO)
	assert_int(guardado.escrituras).is_equal(1)
	assert_int(guardado.borrados).is_equal(1)
	assert_bool(FileAccess.file_exists(guardado.ruta)).is_false()


func test_un_disco_que_falla_no_frena_la_partida() -> void:  # AC-SAV-005
	var guardado := _guardado()
	guardado.ruta = guardado.ruta.get_base_dir().path_join("no_existe/partida.guardado")
	var partida := Partida.nueva()
	_arrancar(partida, guardado)
	_jugar_la_noche_impecable()
	assert_int(guardado.escrituras).is_equal(1)
	assert_bool(FileAccess.file_exists(guardado.ruta)).is_false()
	assert_bool(_ciclo.abrir_la_jornada()).is_true()
	_jugar_la_noche_impecable()
	assert_int(guardado.escrituras).is_equal(2)


## Una nube de mentira con una sesión iniciada: cada pedido que llegue queda anotado.
func _con_cuenta() -> Array:
	var carpeta := create_temp_dir("enlace_nube")
	var sesion := ArchivoDeSesion.new()
	sesion.ruta = carpeta.path_join("sesion.datos")
	var datos := ArchivoDeSesion.sanear({})
	datos[ArchivoDeSesion.CLAVE_DEL_JUGADOR] = "jugador-1"
	datos[ArchivoDeSesion.CLAVE_DEL_ACCESO] = "acceso"
	datos[ArchivoDeSesion.CLAVE_DE_LA_RENOVACION] = "renovacion"
	datos[ArchivoDeSesion.CLAVE_DEL_VENCIMIENTO] = int(Time.get_unix_time_from_system()) + 100000
	sesion.escribir(datos)
	var logros := ArchivoDeLogros.new()
	logros.ruta = carpeta.path_join("logros.datos")
	var transporte: TransporteDePrueba = auto_free(TransporteDePrueba.new())
	transporte.responder(HTTPClient.METHOD_POST, "guardado_en_la_nube", 201)
	var nube: TraductorDeLaNube = auto_free(TraductorDeLaNube.new())
	nube.preparar(transporte, sesion, _guardado(), logros, true)
	return [nube, transporte]


func test_con_cuenta_el_cierre_que_guarda_sube_la_partida() -> void:  # AC-CLD-013
	var cuenta := _con_cuenta()
	var guardado := _guardado()
	_arrancar(_en_la_jornada(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA), guardado, cuenta[0])
	_agotar_la_noche()
	assert_int(guardado.escrituras).is_equal(1)
	assert_int(cuenta[1].cantidad(HTTPClient.METHOD_POST, "guardado_en_la_nube")).is_equal(1)
	var cuerpo: Dictionary = cuenta[1].cuerpo_de(HTTPClient.METHOD_POST, "guardado_en_la_nube")
	assert_bool(cuerpo.has("partida")).is_true()


func test_con_cuenta_el_final_y_el_despido_borran_la_partida_de_la_nube() -> void:  # AC-CLD-016
	var ultima := ReglasDeLaPartida.PRIMERA_JORNADA + ReglasDeLaPartida.JORNADAS_DE_LA_PARTIDA - 1
	var cuenta := _con_cuenta()
	_arrancar(_en_la_jornada(ultima), _guardado(), cuenta[0])
	_jugar_la_noche_impecable()
	assert_int(_ciclo.partida().final()).is_equal(Partida.Final.CONTRATO_CUMPLIDO)
	assert_int(cuenta[1].cantidad(HTTPClient.METHOD_POST, "guardado_en_la_nube")).is_equal(1)
	var cuerpo: Dictionary = cuenta[1].cuerpo_de(HTTPClient.METHOD_POST, "guardado_en_la_nube")
	assert_object(cuerpo["partida"]).is_null()
	assert_bool(cuerpo.has("logros")).is_false()
	var con_despido := _con_cuenta()
	_arrancar(
		_en_la_jornada(ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA), _guardado(), con_despido[0]
	)
	_agotar_la_noche()
	_ciclo.abrir_la_jornada()
	_agotar_la_noche()
	assert_int(_ciclo.partida().final()).is_equal(Partida.Final.DESPEDIDO)
	var borrados: int = 0
	for n: int in con_despido[1].cantidad(HTTPClient.METHOD_POST, "guardado_en_la_nube"):
		var enviado: Dictionary = con_despido[1].cuerpo_de(
			HTTPClient.METHOD_POST, "guardado_en_la_nube", n
		)
		if enviado.has("partida") and enviado["partida"] == null:
			borrados += 1
	assert_int(borrados).is_equal(1)


func test_el_enlace_no_decide() -> void:
	var texto := FileAccess.get_file_as_string(ENLACE)
	for nombre: String in ["Legajo", "Consecuencias", "Final", "terminada", "ReglasDeLaPartida"]:
		assert_str(texto).not_contains(nombre)


func test_el_checkpoint_ya_contiene_los_siete_medios_del_cierre() -> void:  # AC-EMP-020, AC-CLN-046
	var guardado := _guardado()
	var partida := Partida.desde(
		{"jornada": ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA, "medios": 6}
	)
	_arrancar(partida, guardado)
	_ciclo.turno_agotado.connect(
		func(_jornada: int) -> void: partida.anotar_llamado(Partida.Llamado.OBJETO_AFUERA)
	)
	_jugar_la_noche_impecable()
	var archivo: Variant = str_to_var(FileAccess.get_file_as_string(guardado.ruta))
	assert_bool(archivo is Dictionary).is_true()
	assert_int(typeof(archivo.get("medios"))).is_equal(TYPE_INT)
	assert_int(archivo.get("medios", -1)).is_equal(7)
	assert_int(Partida.desde(guardado.cargar()).medios()).is_equal(7)


func test_elegir_escribe_la_eleccion_antes_de_la_noche() -> void:  # AC-SAV-029, AC-SAV-030
	var guardado := _guardado()
	var partida := _en_la_jornada(4)
	_arrancar(partida, guardado)
	partida.expediente.registrar("2A")
	_jugar_la_noche_impecable()
	assert_int(guardado.escrituras).is_equal(1)
	var pendiente := Partida.desde(guardado.cargar())
	assert_object(pendiente.reflexion).is_not_null()
	partida.reflexion.empezar()
	partida.reflexion.elegir("2A")
	var enlace: EnlaceDeGuardado = auto_free(EnlaceDeGuardado.new(_ciclo, guardado))
	enlace.guardar()
	assert_int(guardado.escrituras).is_equal(2)
	var retomada := Partida.desde(guardado.cargar())
	assert_object(retomada.reflexion).is_null()
	assert_str(retomada.expediente.eleccion(4)).is_equal("2A")
	assert_int(retomada.expediente.mensajes_de_notas().size()).is_equal(3)
	assert_int(retomada.jornada()).is_equal(5)
