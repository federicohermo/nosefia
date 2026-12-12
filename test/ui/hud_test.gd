## Qué NO dibuja el HUD.
##
## Le habían puesto un veredicto de cierre, y con la placa de cierre serían dos lugares
## diciendo cómo cerró la noche: el que quedara desactualizado no daría rojo, porque
## `gate_de_tests.py` no mira `ui/`. Esta suite es lo único ejecutable que lo impide.
extends GdUnitTestSuite

const HUD := "res://src/ui/hud.gd"

const ESCENA_DEL_HUD := "res://src/ui/hud.tscn"

const CARPETA_DE_UI := "res://src/ui"

## Lo que se fue con la hora. Los dos colores estaban **sólo** acá —medido con un `grep` sobre
## `src`, `test` y `project.godot`—, y murieron con la franja de aviso.
const RASTROS_DE_LA_HORA := [
	"mostrar_tiempo",
	"TEXTO_DEL_TIEMPO",
	"COLOR_TRANQUILO",
	"COLOR_DE_AVISO",
	"Marcador.hora",
]

## Las suites que este spec escribe. Ninguna puede cargar una escena de la computadora: el 009
## todavía no existe, y una suite que la cargara pasaría por abortar antes de afirmar nada.
const SUITES_DEL_RELOJ_DE_MESA := [
	"res://test/dominio/jornada/reloj_de_mesa_test.gd",
	"res://test/escenas/puestos/reloj_de_mesa_test.gd",
	"res://test/ui/hud_test.gd",
]

## La carpeta que el 009 va a estrenar. Se arma partida a propósito: esta suite es una de las que
## se mira a sí misma, y con el nombre escrito de una pieza el caso se encontraría acá y daría
## rojo contra su propio verificador.
const CARPETA_DE_LA_COMPUTADORA := "ui/" + "diegetica"

## Lo que ese veredicto traía consigo. El segundo es el que importa: traducir la banda a
## palabras es una regla del juego, y acá arriba nace sin test.
const RASTROS_DEL_VEREDICTO := ["mostrar_veredicto", "consecuencia_de"]

## El tema de la UI de Manada, el mismo que aplica la computadora.
const TEMA := "res://assets/ui/manada/tema.tres"

## La variación del tema que lleva el subtítulo: la del `Label`, con contorno.
const VARIACION_DEL_SUBTITULO := "Subtitulo"

## Lo levantable que dice su texto de examinar desde su recurso.
const UTILES_DE_EXAMINAR: Array[String] = [
	"res://src/dominio/almacen/mopa.tres",
	"res://src/dominio/almacen/balde.tres",
	"res://src/dominio/almacen/jabon_azul.tres",
	"res://src/dominio/almacen/jabon_rosa.tres",
	"res://src/dominio/almacen/jabon_amarillo.tres",
	"res://src/dominio/investigacion/colilla.tres",
]

## Lo que delataría el texto de la caja armado acá: sus palabras, su cuenta y quien la lleva.
const RASTROS_DEL_TEXTO_DE_LA_CAJA := [
	"Una caja con", "Entra", "ContenidoDeLaCaja", "UNIDADES_POR_CAJA"
]


func test_el_hud_no_dibuja_el_veredicto_del_cierre() -> void:
	var texto := FileAccess.get_file_as_string(HUD)
	assert_str(texto).is_not_empty()
	for rastro: String in RASTROS_DEL_VEREDICTO:
		(
			assert_bool(texto.contains(rastro))
			. override_failure_message(
				"`hud.gd` nombra `%s`: el cierre se dice en dos lugares" % rastro
			)
			. is_false()
		)


func test_el_hud_sigue_pintando_lo_que_si_es_suyo() -> void:
	# El par del caso de arriba: sin esto, borrar el archivo entero lo dejaría en verde.
	var texto := FileAccess.get_file_as_string(HUD)
	assert_str(texto).contains("func mostrar_subtitulo")


func test_la_hora_se_fue_del_hud_con_todo_lo_que_traia() -> void:
	# Los dos colores mueren con la hora: no tenían otro cliente, así que dejarlos acá sería
	# código muerto que la próxima pantalla copiaría sin saber de dónde salió.
	var texto := FileAccess.get_file_as_string(HUD)
	assert_str(texto).is_not_empty()
	for rastro: String in RASTROS_DE_LA_HORA:
		(
			assert_bool(texto.contains(rastro))
			. override_failure_message("`hud.gd` todavía nombra `%s`" % rastro)
			. is_false()
		)


func test_la_escena_del_hud_no_trae_la_hora() -> void:
	# **El `node_paths` de la raíz pierde `"_reloj"` además del `Label`.** Si el nombre quedara
	# declarado apuntando a un nodo que ya no está, la escena carga sin un solo error y el juego
	# muere en el primer cuadro con un mensaje que no nombra al `.tscn`.
	var hud: CanvasLayer = auto_free(load(ESCENA_DEL_HUD).instantiate())
	(
		assert_bool(hud.has_node("Reloj"))
		. override_failure_message("`hud.tscn` todavía trae el `Label` de la hora")
		. is_false()
	)
	assert_str(FileAccess.get_file_as_string(ESCENA_DEL_HUD)).not_contains("_reloj")


func test_la_hora_no_vuelve_a_entrar_a_la_pantalla_por_la_ventana() -> void:
	# La hora se lee en un solo lugar, el reloj de mesa del local: ni la computadora ni ninguna
	# pantalla de esta capa le preguntan al dominio por ella. El caso mira la capa entera y no
	# sólo el HUD, que es lo que lo deja puesto cuando `ui/` crezca.
	var culpables: Array[String] = []
	var mirados := 0
	for ruta in _scripts_de(CARPETA_DE_UI):
		mirados += 1
		if FileAccess.get_file_as_string(ruta).contains("RelojDeMesa"):
			culpables.append(ruta)
	(
		assert_int(mirados)
		. override_failure_message("la recorrida no abrió un solo archivo de `src/ui/`")
		. is_greater(0)
	)
	(
		assert_array(culpables)
		. override_failure_message(
			"estos archivos de `ui/` le preguntan al reloj de mesa: %s" % ", ".join(culpables)
		)
		. is_empty()
	)


func test_ninguna_suite_de_este_spec_carga_la_computadora_del_009() -> void:
	# Una escena que no existe se carga como `null` y el caso **aborta antes de afirmar**, lo que
	# gdUnit4 reporta como `PASSED`. Es la peor de las tres formas en que un verde miente acá.
	for suite: String in SUITES_DEL_RELOJ_DE_MESA:
		var texto := FileAccess.get_file_as_string(suite)
		(
			assert_str(texto)
			. override_failure_message("la suite `%s` no existe o está vacía" % suite)
			. is_not_empty()
		)
		assert_str(texto).not_contains(CARPETA_DE_LA_COMPUTADORA)


func test_el_subtitulo_usa_el_tema_de_manada_sin_fuente_ni_color_propios() -> void:
	# La identidad de la UI de Manada, la misma que aplica la computadora. Una fuente o un color
	# propios serían un segundo estilo, que se separa del tema sin que nada se ponga en rojo.
	var hud: Hud = auto_free(load(ESCENA_DEL_HUD).instantiate())
	add_child(hud)
	var subtitulo := hud.get_node_or_null("Subtitulo") as Label
	assert_object(subtitulo).is_not_null()
	if subtitulo == null:
		return
	assert_object(subtitulo.theme).is_not_null()
	if subtitulo.theme == null:
		return
	assert_str(subtitulo.theme.resource_path).is_equal(TEMA)
	assert_bool(subtitulo.has_theme_font_override("font")).is_false()
	assert_bool(subtitulo.has_theme_color_override("font_color")).is_false()
	var tema: Theme = load(TEMA)
	assert_str(tema.default_font.resource_path).contains("unscii-16")
	assert_object(subtitulo.get_theme_font("font")).is_same(tema.default_font)
	assert_that(subtitulo.get_theme_color("font_color")).is_equal(
		tema.get_color("font_color", "Label")
	)
	# No retiene al jugador: el mouse lo atraviesa y el examen se cierra con la E, como siempre.
	assert_int(subtitulo.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


func test_el_subtitulo_se_lee_sobre_el_blanco_con_el_contorno_de_su_variacion() -> void:
	# Sobre el blanco del estante, el texto claro del tema no se leía. El contorno vive en una
	# variación del tema y no en el `Label`: el subtítulo sigue sin fuente ni color propios, y el
	# `Label` de los demás textos no cambia.
	var hud: Hud = auto_free(load(ESCENA_DEL_HUD).instantiate())
	add_child(hud)
	var subtitulo: Label = hud.get_node("Subtitulo")
	var tema: Theme = load(TEMA)
	assert_str(subtitulo.theme_type_variation).is_equal(VARIACION_DEL_SUBTITULO)
	assert_str(tema.get_type_variation_base(VARIACION_DEL_SUBTITULO)).is_equal("Label")
	# El contorno es el color más oscuro de la paleta, el fondo de los paneles, y opaco.
	var contorno := tema.get_color("font_outline_color", VARIACION_DEL_SUBTITULO)
	var fondo := (tema.get_stylebox("panel", "PanelContainer") as StyleBoxFlat).bg_color
	assert_that(Color(contorno, 1.0)).is_equal(Color(fondo, 1.0))
	assert_float(contorno.a).is_equal(1.0)
	assert_int(tema.get_constant("outline_size", VARIACION_DEL_SUBTITULO)).is_greater(0)
	assert_that(subtitulo.get_theme_color("font_outline_color")).is_equal(contorno)
	assert_int(subtitulo.get_theme_constant("outline_size")).is_equal(
		tema.get_constant("outline_size", VARIACION_DEL_SUBTITULO)
	)
	# Contra un `Label` del mismo tema sin la variación: la misma fuente, el mismo color y el
	# mismo tamaño, y él sin contorno.
	var base: Label = auto_free(Label.new())
	base.theme = tema
	add_child(base)
	assert_object(subtitulo.get_theme_font("font")).is_same(base.get_theme_font("font"))
	assert_that(subtitulo.get_theme_color("font_color")).is_equal(
		base.get_theme_color("font_color")
	)
	assert_int(subtitulo.get_theme_font_size("font_size")).is_equal(
		base.get_theme_font_size("font_size")
	)
	assert_int(base.get_theme_constant("outline_size")).is_zero()


func test_el_hud_pinta_el_subtitulo_que_le_llega_y_lo_vacia() -> void:  # AC-SUB-005, AC-SUB-007
	# El pensamiento se desvanece con el tiempo que el HUD le pasa; el del examen queda fijo
	# hasta que lo vacían.
	var hud: Hud = auto_free(load(ESCENA_DEL_HUD).instantiate())
	add_child(hud)
	var subtitulo: Label = hud.get_node("Subtitulo")
	assert_str(subtitulo.text).is_empty()
	var pensamiento := "a".repeat(20)
	hud.pensar(pensamiento)
	assert_str(subtitulo.text).is_equal(pensamiento)
	assert_float(subtitulo.modulate.a).is_equal(1.0)
	hud.call("_process", 2.55)
	assert_float(subtitulo.modulate.a).is_greater(0.0)
	assert_float(subtitulo.modulate.a).is_less(1.0)
	hud.call("_process", 2.8 - 2.55)
	assert_str(subtitulo.text).is_empty()
	assert_float(subtitulo.modulate.a).is_equal(0.0)
	var fijo := "Texto fijo de prueba."
	hud.mostrar_subtitulo(fijo)
	hud.call("_process", 60.0)
	assert_str(subtitulo.text).is_equal(fijo)
	assert_float(subtitulo.modulate.a).is_equal(1.0)
	hud.vaciar_subtitulo()
	assert_str(subtitulo.text).is_empty()


func test_el_subtitulo_va_abajo_al_centro_y_uno_por_vez() -> void:  # AC-SUB-001
	for tamano: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		var ventana: SubViewport = auto_free(SubViewport.new())
		ventana.size = tamano
		add_child(ventana)
		var hud: Hud = load(ESCENA_DEL_HUD).instantiate()
		ventana.add_child(hud)
		hud.pensar("Primer pensamiento de prueba.")
		await get_tree().process_frame
		var subtitulo: Label = hud.get_node("Subtitulo")
		var caja := subtitulo.get_global_rect()
		assert_float(caja.get_center().x).is_equal_approx(tamano.x / 2.0, 1.0)
		assert_float(caja.get_center().y).is_greater(tamano.y / 2.0)
		assert_float(caja.get_center().y).is_less(float(tamano.y))
		var segundo := "Segundo pensamiento de prueba."
		hud.pensar(segundo)
		assert_str(subtitulo.text).is_equal(segundo)


func _textos_que_se_piensan() -> Array[String]:
	var textos: Array[String] = []
	for id: SubtitulosDeLosGestos.Id in SubtitulosDeLosGestos.Id.values():
		if id != SubtitulosDeLosGestos.Id.NINGUNO:
			textos.append(SubtitulosDeLosGestos.texto(id))
	for tabla: Dictionary in [
		SubtitulosAlExaminar.DE_LO_DEMAS,
		SubtitulosAlExaminar.DE_LAS_NOTAS,
		SubtitulosAlExaminar.DE_LOS_TACHOS,
	]:
		for texto: String in tabla.values():
			textos.append(texto)
	for ruta in UTILES_DE_EXAMINAR:
		textos.append((load(ruta) as ObjetoDelAlmacen).texto_al_examinar())
	return textos


func test_el_subtitulo_muestra_los_renglones_de_su_texto() -> void:  # AC-SUB-029
	var textos := _textos_que_se_piensan()
	for tamano: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		var ventana: SubViewport = auto_free(SubViewport.new())
		ventana.size = tamano
		add_child(ventana)
		var hud: Hud = load(ESCENA_DEL_HUD).instantiate()
		ventana.add_child(hud)
		var subtitulo: Label = hud.get_node("Subtitulo")
		var fuente := subtitulo.get_theme_font("font")
		var tamano_de_fuente := subtitulo.get_theme_font_size("font_size")
		var sin_cortes := 0
		for texto in textos:
			# Un renglón más ancho que la ventana no entra por más que el cuadro la ocupe entera:
			# la red de seguridad lo corta, y es la única excepción.
			var entra := true
			for renglon in texto.split("\n"):
				var ancho := fuente.get_string_size(
					renglon, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano_de_fuente
				)
				entra = entra and ancho.x <= tamano.x
			hud.pensar(texto)
			await get_tree().process_frame
			var renglones := texto.split("\n").size()
			if entra:
				sin_cortes += 1
				(
					assert_int(subtitulo.get_line_count())
					. override_failure_message("%s a %s: renglones de más" % [texto, tamano])
					. is_equal(renglones)
				)
			else:
				assert_int(subtitulo.get_line_count()).is_greater(renglones)
			var caja := subtitulo.get_global_rect()
			assert_float(caja.get_center().x).is_equal_approx(tamano.x / 2.0, 1.0)
			assert_float(caja.get_center().y).is_greater(tamano.y / 2.0)
		assert_int(sin_cortes).is_greater(textos.size() - 2)


func test_un_renglon_que_no_entra_en_la_ventana_se_corta() -> void:  # AC-SUB-030
	for tamano: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		var ventana: SubViewport = auto_free(SubViewport.new())
		ventana.size = tamano
		add_child(ventana)
		var hud: Hud = load(ESCENA_DEL_HUD).instantiate()
		ventana.add_child(hud)
		hud.pensar("palabra ".repeat(38))
		await get_tree().process_frame
		var subtitulo: Label = hud.get_node("Subtitulo")
		assert_int(subtitulo.get_line_count()).is_greater(1)
		var caja := subtitulo.get_global_rect()
		assert_float(caja.position.x).is_greater_equal(0.0)
		assert_float(caja.end.x).is_less_equal(float(tamano.x))


func test_el_hud_no_arma_el_texto_de_la_caja() -> void:
	# El texto lo arma la caja en `dominio/`, donde tiene test. Armado acá, cuántas le entran a
	# una caja sería una regla del juego en una capa que el gate de tests no mira.
	var texto := FileAccess.get_file_as_string(HUD)
	assert_str(texto).is_not_empty()
	for rastro: String in RASTROS_DEL_TEXTO_DE_LA_CAJA:
		(
			assert_bool(texto.contains(rastro))
			. override_failure_message("`hud.gd` nombra `%s`: arma el texto de la caja" % rastro)
			. is_false()
		)


## Todos los `.gd` de una carpeta, recorriendo las subcarpetas. `DirAccess` y no una lista a
## mano: una lista se olvida del archivo nuevo justo el día que el archivo nuevo aparece.
func _scripts_de(carpeta: String) -> Array[String]:
	var encontrados: Array[String] = []
	for nombre in DirAccess.get_files_at(carpeta):
		if nombre.ends_with(".gd"):
			encontrados.append(carpeta + "/" + nombre)
	for subcarpeta in DirAccess.get_directories_at(carpeta):
		encontrados.append_array(_scripts_de(carpeta + "/" + subcarpeta))
	return encontrados


func test_la_referencia_va_una_por_renglon() -> void:  # AC-PLY-082
	var hud: Hud = auto_free(load(ESCENA_DEL_HUD).instantiate())
	add_child(hud)
	var controles := hud.get_node_or_null("Controles") as Label
	assert_object(controles).is_not_null()
	if controles == null:
		return
	assert_str(controles.text).is_empty()
	assert_int(controles.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	hud.mostrar_referencia(PackedStringArray(["[E] Examinar (mano)", "[Click Izq] Dejar"]))
	assert_str(controles.text).is_equal("[E] Examinar (mano)\n[Click Izq] Dejar")
	hud.mostrar_referencia(PackedStringArray())
	assert_str(controles.text).is_empty()


func test_el_control_sale_de_la_asignacion_vigente() -> void:  # AC-PLY-088
	# La asignación de fábrica: la E, y los dos botones del mouse con su nombre.
	assert_str(Hud.nombre_del_control(ReglasDeLosObjetos.ACCION_EXAMINAR)).is_equal("E")
	assert_str(Hud.nombre_del_control(ReglasDeLosObjetos.ACCION_AGARRAR)).is_equal("Click Izq")
	assert_str(Hud.nombre_del_control(ReglasDelJugador.ACCION_USAR)).is_equal("Click Der")
	# Reasignada a la Q, la primera línea la sigue, y un joystick antes no le gana al teclado.
	var accion := StringName(ReglasDeLosObjetos.ACCION_EXAMINAR)
	var originales := InputMap.action_get_events(accion)
	InputMap.action_erase_events(accion)
	var joystick := InputEventJoypadButton.new()
	joystick.button_index = JOY_BUTTON_X
	InputMap.action_add_event(accion, joystick)
	var q := InputEventKey.new()
	q.physical_keycode = KEY_Q
	InputMap.action_add_event(accion, q)
	var hud: Hud = auto_free(load(ESCENA_DEL_HUD).instantiate())
	add_child(hud)
	var lineas: Array[ReferenciaDeControles.Linea] = [
		ReferenciaDeControles.Linea.EXAMINAR_LA_MANO, ReferenciaDeControles.Linea.DEJAR
	]
	hud.pintar_referencia(lineas)
	var texto: String = (hud.get_node("Controles") as Label).text
	InputMap.action_erase_events(accion)
	for evento in originales:
		InputMap.action_add_event(accion, evento)
	assert_str(texto).is_equal("[Q] Examinar (mano)\n[Click Izq] Dejar")
	assert_str(Hud.nombre_del_control(accion)).is_equal("E")


func test_un_gesto_sin_control_con_nombre_no_da_linea() -> void:  # AC-PLY-088
	var accion := StringName(ReglasDeLosObjetos.ACCION_EXAMINAR)
	var originales := InputMap.action_get_events(accion)
	InputMap.action_erase_events(accion)
	var joystick := InputEventJoypadButton.new()
	joystick.button_index = JOY_BUTTON_X
	InputMap.action_add_event(accion, joystick)
	var hud: Hud = auto_free(load(ESCENA_DEL_HUD).instantiate())
	add_child(hud)
	var lineas: Array[ReferenciaDeControles.Linea] = [
		ReferenciaDeControles.Linea.EXAMINAR_LA_MANO,
		ReferenciaDeControles.Linea.DEJAR,
		ReferenciaDeControles.Linea.INTERACTUAR,
	]
	hud.pintar_referencia(lineas)
	var texto: String = (hud.get_node("Controles") as Label).text
	InputMap.action_erase_events(accion)
	for evento in originales:
		InputMap.action_add_event(accion, evento)
	assert_str(texto).is_equal("[Click Izq] Dejar\n[Click Der] Interactuar")


func test_el_comprador_y_el_pensamiento_se_reemplazan_en_la_misma_linea() -> void:  # AC-CTR-099
	var hud: Hud = auto_free(load(ESCENA_DEL_HUD).instantiate())
	add_child(hud)
	var subtitulo: Label = hud.get("_subtitulo")
	var burbuja: Control = hud.get("_comprador")
	var texto: RichTextLabel = hud.get("_texto_del_comprador")
	var dicho := "Quiero [color=#e4f850]algo[/color]."
	hud.pensar("Un pensamiento")
	assert_str(subtitulo.text).is_equal("Un pensamiento")
	assert_bool(burbuja.visible).is_false()
	hud.decir_comprador(dicho)
	assert_str(subtitulo.text).is_empty()
	assert_bool(burbuja.visible).is_true()
	assert_str(texto.text).is_equal(dicho)
	hud.decir_comprador("")
	assert_str(texto.text).is_equal(dicho)
	hud.pensar("Otro pensamiento")
	assert_str(subtitulo.text).is_equal("Otro pensamiento")
	assert_bool(burbuja.visible).is_false()
	assert_str(texto.text).is_empty()
	hud.decir_comprador(dicho)
	hud._process(Subtitulo.duracion(dicho) + Subtitulo.DESVANECIDO)
	assert_bool(burbuja.visible).is_false()


func test_la_referencia_entra_en_vertical_y_en_apaisado() -> void:  # AC-PLY-213
	var larga := "una línea de referencia ".repeat(8)
	for tamano: Vector2i in [Vector2i(390, 844), Vector2i(844, 390)]:
		var ventana: SubViewport = auto_free(SubViewport.new())
		ventana.size = tamano
		add_child(ventana)
		var hud: Hud = load(ESCENA_DEL_HUD).instantiate()
		ventana.add_child(hud)
		hud.mostrar_referencia(PackedStringArray([larga]))
		await get_tree().process_frame
		var referencia: Label = hud.get_node("Controles")
		var pantalla := Rect2(Vector2.ZERO, tamano)
		assert_bool(pantalla.encloses(referencia.get_global_rect())).is_true()
		assert_int(referencia.get_line_count()).is_greater(1)
		assert_float(referencia.get_global_rect().position.x).is_less(tamano.x / 2.0)
		assert_float(referencia.get_global_rect().position.y).is_less(tamano.y / 2.0)


## El subtítulo y el diálogo del comprador no son de la referencia, y comparten la pantalla. Se
## ejercen todos los textos que el juego puede mostrar en cada uno.
func test_el_subtitulo_y_el_comprador_no_se_salen_de_la_pantalla() -> void:
	for tamano: Vector2i in [Vector2i(390, 844), Vector2i(844, 390)]:
		var ventana: SubViewport = auto_free(SubViewport.new())
		ventana.size = tamano
		add_child(ventana)
		var hud: Hud = load(ESCENA_DEL_HUD).instantiate()
		ventana.add_child(hud)
		var pantalla := Rect2(Vector2.ZERO, tamano)
		var afuera: Array[String] = []
		for texto in _textos_que_se_piensan():
			hud.pensar(texto)
			if not pantalla.encloses(await _caja_asentada(hud.get_node("Subtitulo"))):
				afuera.append(texto)
		for texto in _lineas_de_entrega_mas_largas():
			hud.decir_comprador(texto)
			if not pantalla.encloses(await _caja_asentada(hud.get_node("Comprador"))):
				afuera.append(texto)
		assert_array(afuera).is_empty()


## El rechazo con el pedido entero de cada comprador, y el pedido del ticket más largo.
func _lineas_de_entrega_mas_largas() -> Array[String]:
	var lineas: Array[String] = [DialogosDeCompradores.PIDE_EL_TICKET_DE_TIN]
	for comprador in Compradores.padron():
		var pedido := comprador.pedido()
		var rechazo := DialogosDeCompradores.recordatorio(
			pedido, RecepcionDeCompra.new(pedido), true, comprador.personaje
		)
		lineas.append(rechazo.entrada_actual())
	return lineas


## Dónde queda `control` una vez que su contenedor acomodó el texto nuevo.
func _caja_asentada(control: Control) -> Rect2:
	await get_tree().process_frame
	await get_tree().process_frame
	return control.get_global_rect()
