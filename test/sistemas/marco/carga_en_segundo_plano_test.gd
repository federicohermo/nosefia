## La carga en segundo plano no repite un pedido en curso, entrega una sola señal y no hace
## retroceder el progreso informado.
extends GdUnitTestSuite

const RUTA_MENU := "res://src/escenas/menu_de_inicio.tscn"
const RUTA_INVALIDA := "res://src/escenas/no_existe_para_test.tscn"


func after_test() -> void:
	CargaEnSegundoPlano._cargadas.erase(RUTA_MENU)


func test_pedido_en_curso_no_arranca_otro_ni_duplica_senales() -> void:
	var carga: CargaEnSegundoPlano = auto_free(CargaEnSegundoPlano.new())
	add_child(carga)
	var listas: Array[PackedScene] = []
	var fallos: Array[int] = []
	carga.lista.connect(func(escena: PackedScene) -> void: listas.append(escena))
	carga.fallo.connect(func() -> void: fallos.append(1))
	carga.pedir(RUTA_MENU)
	carga.pedir(RUTA_MENU)
	carga.pedir(RUTA_INVALIDA)
	for _cuadro: int in 120:
		if not listas.is_empty() or not fallos.is_empty():
			break
		await get_tree().process_frame
	assert_array(listas).has_size(1)
	assert_array(fallos).is_empty()
	assert_float(carga.progreso()).is_equal(1.0)


func test_escena_ya_cargada_entrega_lista_una_sola_vez_con_progreso_completo() -> void:
	var escena: PackedScene = load(RUTA_MENU)
	CargaEnSegundoPlano._cargadas[RUTA_MENU] = escena
	var carga: CargaEnSegundoPlano = auto_free(CargaEnSegundoPlano.new())
	add_child(carga)
	var recibidas: Array[PackedScene] = []
	carga.lista.connect(func(cargada: PackedScene) -> void: recibidas.append(cargada))
	carga.pedir(RUTA_MENU)
	assert_float(carga.progreso()).is_equal(1.0)
	await get_tree().process_frame
	assert_array(recibidas).has_size(1)
	assert_object(recibidas[0]).is_same(escena)


func test_el_progreso_no_retrocede_ante_una_lectura_menor() -> void:
	var carga: CargaEnSegundoPlano = auto_free(CargaEnSegundoPlano.new())
	carga.call("_registrar_progreso", 0.7)
	carga.call("_registrar_progreso", 0.3)
	assert_float(carga.progreso()).is_equal_approx(0.7, 1e-6)
	carga.call("_registrar_progreso", 0.9)
	assert_float(carga.progreso()).is_equal_approx(0.9, 1e-6)


func test_primera_consulta_visible_se_publica_sin_esperar_intervalo_web() -> void:
	var carga: CargaEnSegundoPlano = auto_free(CargaEnSegundoPlano.new())
	var reloj := [1_000_000]
	var oculta := [true]
	var publicaciones: Array[String] = []
	carga.set("_en_la_web", true)
	carga.set("_ahora_usec", func() -> int: return reloj[0])
	carga.set("_leer_oculta_web", func() -> bool: return oculta[0])
	carga.set("_evaluar_js_web", func(codigo: String) -> void: publicaciones.append(codigo))

	carga.call("_publicar_consulta_web", ResourceLoader.THREAD_LOAD_IN_PROGRESS, 0.25)
	assert_array(publicaciones).has_size(1)

	# Misma visibilidad, mismo progreso y menos de 250 ms: debe omitirse.
	reloj[0] += 50_000
	carga.call("_publicar_consulta_web", ResourceLoader.THREAD_LOAD_IN_PROGRESS, 0.25)
	assert_array(publicaciones).has_size(1)

	# Cambia a visible con el mismo progreso y menos de 250 ms: debe publicarse igual.
	oculta[0] = false
	reloj[0] += 50_000
	carga.call("_publicar_consulta_web", ResourceLoader.THREAD_LOAD_IN_PROGRESS, 0.25)
	assert_array(publicaciones).has_size(2)

	# Ya visible, otra consulta idéntica dentro de 250 ms: vuelve a filtrarse.
	reloj[0] += 50_000
	carga.call("_publicar_consulta_web", ResourceLoader.THREAD_LOAD_IN_PROGRESS, 0.25)
	assert_array(publicaciones).has_size(2)
