## El puente web de `Almacen` sólo cruza a JavaScript cuando hay una sonda instalada y el estado
## cambió: sin sonda, o fuera de Web, no recorre la bandeja ni evalúa código JavaScript por cuadro.
extends GdUnitTestSuite

const ALMACEN := preload("res://src/escenas/almacen.tscn")
const CONSULTA_SONDA := "window.__sondaInstalada === true"
const PREFIJO_ESTADO := "window.__estadoNoche="
const CLAVES_DEL_ESTADO: Array[String] = [
	"carga_entre_noches",
	"corriendo",
	"en_curso",
	"hora",
	"jornada",
	"pedido_con_wifi",
	"respuestas",
	"restante",
	"ritmo",
]


func test_fuera_de_web_nunca_evalua_javascript_ni_en_la_deteccion_inicial() -> void:
	var llamadas: Array[String] = []
	var almacen := _instanciar_almacen(false, _capturar_eval(llamadas, true))
	assert_bool(bool(almacen.get("_en_la_web"))).is_false()
	add_child(almacen)

	await _avanzar_cuadros(3)
	almacen.call("_publicar_estado_web")

	assert_bool(bool(almacen.get("_sonda_web_activa"))).is_false()
	assert_array(llamadas).is_empty()
	assert_str(str(almacen.get("_ultimo_estado_web"))).is_empty()


func test_en_web_sin_sonda_consulta_una_vez_y_no_publica_ni_formatea() -> void:
	var llamadas: Array[String] = []
	# Godot Web devuelve booleanos de `JavaScriptBridge.eval` como `int` (0/1).
	var almacen := _instanciar_almacen(true, _capturar_eval(llamadas, 0))
	add_child(almacen)

	assert_array(llamadas).is_equal([CONSULTA_SONDA])
	assert_bool(bool(almacen.get("_sonda_web_activa"))).is_false()

	var reloj: RelojDelTurno = almacen.get("_reloj")
	reloj.detener(true)
	reloj.soltar()
	reloj.avanzar(1.0)
	almacen.set("_preparando_entre_noches", true)
	await _avanzar_cuadros(3)
	almacen.call("_publicar_estado_web")

	# Sin sonda no vuelve a evaluar JS, no recorre la bandeja ni arma el JSON del estado.
	var celular_original: CelularDelEmpleado = almacen.get("_celular")
	almacen.set("_celular", null)
	almacen.call("_publicar_estado_web")
	almacen.set("_celular", celular_original)
	assert_array(llamadas).is_equal([CONSULTA_SONDA])
	assert_str(str(almacen.get("_ultimo_estado_web"))).is_empty()

	for respuesta_inactiva: Variant in [false, null, "true", 2]:
		var consultas: Array[String] = []
		almacen.set("_evaluar_js_web", _capturar_eval(consultas, respuesta_inactiva))
		assert_bool(bool(almacen.call("_detectar_sonda_web"))).is_false()
		assert_array(consultas).is_equal([CONSULTA_SONDA])


func test_en_web_con_sonda_publica_al_cambiar_y_no_repite_con_estado_identico() -> void:
	var llamadas: Array[String] = []
	var almacen := _instanciar_almacen(true, _capturar_eval(llamadas, 1))
	add_child(almacen)

	assert_array(llamadas).is_equal([CONSULTA_SONDA])
	assert_bool(bool(almacen.get("_sonda_web_activa"))).is_true()

	var reloj: RelojDelTurno = almacen.get("_reloj")
	reloj.detener(true)
	await _avanzar_cuadros(2)

	assert_array(llamadas).has_size(2)
	var inicial := _parsear_estado(llamadas[1])
	var claves: Array[String] = []
	for clave: Variant in inicial.keys():
		claves.append(str(clave))
	claves.sort()
	assert_array(claves).is_equal(CLAVES_DEL_ESTADO)
	assert_int(int(inicial["jornada"])).is_equal(1)
	assert_bool(bool(inicial["corriendo"])).is_true()
	assert_bool(bool(inicial["en_curso"])).is_true()
	assert_str(str(inicial["hora"])).is_equal(reloj.hora())
	assert_int(int(inicial["restante"])).is_equal(roundi(reloj.tiempo_restante()))
	assert_float(float(inicial["ritmo"])).is_equal_approx(reloj.ritmo(), 0.01)
	assert_int(int(inicial["respuestas"])).is_equal(0)
	assert_bool(bool(inicial["pedido_con_wifi"])).is_false()
	assert_bool(bool(inicial["carga_entre_noches"])).is_false()

	# Con el reloj detenido y sin cambios de mensajes ni banderas, no vuelve a evaluar JS.
	await _avanzar_cuadros(3)
	almacen.call("_publicar_estado_web")
	assert_array(llamadas).has_size(2)

	almacen.set("_preparando_entre_noches", true)
	almacen.call("_publicar_estado_web")
	assert_array(llamadas).has_size(3)
	assert_bool(bool(_parsear_estado(llamadas[2])["carga_entre_noches"])).is_true()

	almacen.call("_publicar_estado_web")
	assert_array(llamadas).has_size(3)

	var celular: CelularDelEmpleado = almacen.get("_celular")
	var respuesta := Mensaje.new()
	respuesta.de_quien = PedidoAlProveedor.NOMBRE_DEL_PROVEEDOR
	respuesta.texto = "Saliendo con el pedido"
	respuesta.hora = reloj.hora()
	celular.recibir(Conversacion.Interlocutor.PROVEEDOR, respuesta)
	reloj.retener()
	reloj.avanzar(1.0)
	almacen.call("_publicar_estado_web")

	assert_array(llamadas).has_size(4)
	var actualizado := _parsear_estado(llamadas[3])
	assert_bool(bool(actualizado["en_curso"])).is_false()
	assert_int(int(actualizado["respuestas"])).is_equal(1)
	assert_str(str(actualizado["hora"])).is_equal(reloj.hora())
	assert_int(int(actualizado["restante"])).is_equal(roundi(reloj.tiempo_restante()))


func test_sin_reloj_no_publica_y_una_nueva_instancia_con_sonda_vuelve_a_publicar() -> void:
	var llamadas_primero: Array[String] = []
	var primero := _instanciar_almacen(true, _capturar_eval(llamadas_primero, 1))
	add_child(primero)
	assert_array(llamadas_primero).is_equal([CONSULTA_SONDA])

	var reloj_primero: RelojDelTurno = primero.get("_reloj")
	reloj_primero.detener(true)
	primero.set("_reloj", null)
	primero.call("_publicar_estado_web")
	assert_array(llamadas_primero).has_size(1)

	primero.set("_reloj", reloj_primero)
	await _avanzar_cuadros(2)
	assert_array(llamadas_primero).has_size(2)

	# Una segunda instancia en la misma pestaña con sonda activa vuelve a publicar desde el inicio.
	var llamadas_segundo: Array[String] = []
	var segundo := _instanciar_almacen(true, _capturar_eval(llamadas_segundo, true))
	add_child(segundo)
	var reloj_segundo: RelojDelTurno = segundo.get("_reloj")
	reloj_segundo.detener(true)
	await _avanzar_cuadros(2)

	assert_array(llamadas_segundo).has_size(2)
	assert_str(llamadas_segundo[0]).is_equal(CONSULTA_SONDA)
	assert_int(int(_parsear_estado(llamadas_segundo[1])["jornada"])).is_equal(1)


func _instanciar_almacen(en_web: bool, evaluar: Callable) -> Node3D:
	var almacen: Node3D = auto_free(ALMACEN.instantiate())
	if en_web:
		almacen.set("_en_la_web", true)
	almacen.set("_evaluar_js_web", evaluar)
	return almacen


func _capturar_eval(llamadas: Array[String], respuesta_sonda: Variant) -> Callable:
	return func(codigo: String) -> Variant:
		llamadas.append(codigo)
		if codigo == CONSULTA_SONDA:
			return respuesta_sonda
		return null


func _avanzar_cuadros(cantidad: int) -> void:
	for _cuadro: int in cantidad:
		await get_tree().process_frame


func _parsear_estado(codigo: String) -> Dictionary:
	assert_str(codigo).starts_with(PREFIJO_ESTADO)
	var parseado: Variant = JSON.parse_string(codigo.trim_prefix(PREFIJO_ESTADO))
	assert_bool(parseado is Dictionary).is_true()
	return parseado as Dictionary
