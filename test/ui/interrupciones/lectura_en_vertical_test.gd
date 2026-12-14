## Las pantallas entre noches y del final, en un teléfono en vertical y al girarlo.
##
## El lienzo de cada caso es el teléfono mismo: una medida en él es un píxel de la web.
extends GdUnitTestSuite

const INSTRUCCIONES := preload("res://src/ui/interrupciones/pantalla_de_instrucciones.tscn")
const PERSIANA := preload("res://src/ui/interrupciones/persiana_de_la_noche.tscn")
const HIPOTESIS := preload("res://src/ui/interrupciones/pantalla_de_hipotesis.tscn")
const EPILOGO := preload("res://src/ui/interrupciones/pantalla_de_epilogo.tscn")
const FINAL := preload("res://src/ui/interrupciones/pantalla_de_final.tscn")
const GUION := preload("res://src/dominio/investigacion/conversacion_con_el_jefe.tres")

const TELEFONO := Vector2i(390, 844)
const ESCRITORIO := Vector2i(1920, 1080)
const TOQUE_MINIMO := 44.0
const FINALES: Array[FinalConPantalla.Cual] = [
	FinalConPantalla.Cual.DESPEDIDO,
	FinalConPantalla.Cual.EMPLEADO_ESTRESADO,
	FinalConPantalla.Cual.LOCURA_PARANOICA,
	FinalConPantalla.Cual.JEFE_SABOTEADOR,
	FinalConPantalla.Cual.JEFE_INCOMPETENTE,
]


func after_test() -> void:
	await await_idle_frame()


func _vista(tamano: Vector2i) -> SubViewport:
	var vista: SubViewport = auto_free(SubViewport.new())
	vista.size = tamano
	add_child(vista)
	return vista


func _girar(vista: SubViewport, tamano: Vector2i) -> void:
	vista.size = tamano
	await await_idle_frame()
	await await_idle_frame()


## Lo que sale de la pantalla y lo que se pisa, nombrado por su nodo.
func _fallas_de_encaje(vista: SubViewport, controles: Array[Control]) -> Array[String]:
	var pantalla := Rect2(Vector2.ZERO, Vector2(vista.size)).grow(0.5)
	var fallas: Array[String] = []
	for indice in controles.size():
		var caja := controles[indice].get_global_rect()
		if not pantalla.encloses(caja):
			fallas.append("%s sale de la pantalla: %s" % [controles[indice].name, caja])
		for otro in range(indice + 1, controles.size()):
			var comun := caja.intersection(controles[otro].get_global_rect())
			if comun.get_area() > 1.0:
				fallas.append("%s pisa a %s" % [controles[indice].name, controles[otro].name])
	return fallas


## La capa táctil dibuja la pausa y el celular en las esquinas de arriba: lo que entra en esa
## franja queda tapado.
func _fallas_de_franja(vista: SubViewport, controles: Array[Control]) -> Array[String]:
	var abajo_del_celular := (
		ControlesTactiles.ESQUINA_DEL_CELULAR.y + PantallaDelCelular.LADO_DEL_BOTON
	)
	var franja := (
		abajo_del_celular
		/ ControlesTactiles.LADO_CORTO_DEL_DISENO
		* minf(vista.size.x, vista.size.y)
	)
	var fallas: Array[String] = []
	for control in controles:
		if control.get_global_rect().position.y < franja - 0.5:
			fallas.append("%s entra en la franja de la pausa" % control.name)
	return fallas


func _fallas_de_toque(botones: Array[Control]) -> Array[String]:
	var fallas: Array[String] = []
	for boton in botones:
		var medida := boton.get_global_rect().size
		if minf(medida.x, medida.y) < TOQUE_MINIMO:
			fallas.append("%s mide %s" % [boton.name, medida])
	return fallas


## Posición, tamaño, escala y letra de cada control, para comparar antes y después de girar. Un
## centésimo de píxel de redondeo no es un cambio.
func _retrato_de(nodo: Node) -> Array:
	var retrato := []
	for control: Control in nodo.find_children("*", "Control", true, false):
		if not control.is_queued_for_deletion():
			var letra := control.get_theme_font_size(&"font_size")
			var lugar := control.position.snappedf(0.01)
			var tamano := control.size.snappedf(0.01)
			retrato.append([control.get_class(), lugar, tamano, control.scale, letra])
	return retrato


func _instrucciones(vista: SubViewport, ahora: Array[int]) -> PantallaDeInstrucciones:
	var pantalla: PantallaDeInstrucciones = INSTRUCCIONES.instantiate()
	vista.add_child(pantalla)
	pantalla.set("_ahora", func() -> int: return ahora[0])
	return pantalla


func _avanzar_el_reloj(pantalla: Node, ahora: Array[int], microsegundos: int) -> void:
	var hasta := ahora[0] + microsegundos
	while ahora[0] < hasta:
		ahora[0] = mini(ahora[0] + 10000, hasta)
		pantalla.call("_process", 0.0)


func _arrastrar(vista: SubViewport, punto: Vector2, recorrido: Vector2) -> void:
	var toque := InputEventScreenTouch.new()
	toque.position = punto
	toque.pressed = true
	vista.push_input(toque, true)
	var gesto := InputEventScreenDrag.new()
	gesto.position = punto + recorrido
	gesto.relative = recorrido
	vista.push_input(gesto, true)
	toque.position = gesto.position
	toque.pressed = false
	vista.push_input(toque, true)


func _lectura_legible(control: Control, clave := &"font_size") -> bool:
	return control.get_theme_font_size(clave) * control.get_global_transform().get_scale().y >= 16.0


func _fallas_del_paso(vista: SubViewport, pantalla: PantallaDeInstrucciones) -> Array[String]:
	var contenido: Control = pantalla.get("_contenido")
	var ventana: Control = pantalla.get("_recuadro")
	var caja := ventana.get_global_rect()
	var limite := 0.0
	var fallas: Array[String] = []
	for hijo: Control in contenido.get_children():
		limite = maxf(limite, hijo.get_global_rect().end.y)
		if hijo is RichTextLabel and not _lectura_legible(hijo, &"normal_font_size"):
			fallas.append("letra menor de 16 px")
		if hijo is Panel and hijo.get_global_rect().size.x < vista.size.x - 40:
			fallas.append("la foto no usa la columna")
	var botones: Array[Control] = [pantalla.get("_volver"), pantalla.get("_siguiente")]
	var fijos: Array[Control] = [
		pantalla.get("_retrato"), ventana, pantalla.get("_contador"), pantalla.get("_pie")
	]
	fallas.append_array(_fallas_de_encaje(vista, fijos + botones))
	fallas.append_array(_fallas_de_toque(botones))
	fallas.append_array(_fallas_de_franja(vista, fijos + botones))
	if (
		not _lectura_legible(pantalla.get("_pie"))
		or not _lectura_legible(pantalla.get("_contador"))
	):
		fallas.append("pie o contador menor de 16 px")
	var boton := botones.back() as Control
	var lugar := boton.get_global_rect()
	if lugar.end.y < vista.size.y - TOQUE_MINIMO:
		fallas.append("la acción queda lejos del borde inferior")
	var inicio := contenido.global_position.y
	for i in 12:
		if limite + contenido.global_position.y - inicio <= caja.end.y + 1.0:
			break
		_arrastrar(vista, caja.get_center(), Vector2.UP * caja.size.y * 0.45)
	if limite + contenido.global_position.y - inicio > caja.end.y + 1.0:
		fallas.append("el dedo no llega al final del paso")
	if boton.get_global_rect() != lugar:
		fallas.append("el arrastre mueve el botón")
	return fallas


func test_las_instrucciones_van_en_una_columna() -> void:  # AC-SHF-145
	var vista := _vista(TELEFONO)
	var fallas: Array[String] = []
	for jornada: int in range(1, ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA + 1):
		var variantes: Array[StringName] = [&""]
		for mensaje: Mensaje in GUION.mensajes:
			if mensaje.jornada == jornada and not mensaje.condicion.is_empty():
				variantes.append(mensaje.condicion)
		for variante: StringName in variantes:
			var ahora: Array[int] = [0]
			var pantalla := _instrucciones(vista, ahora)
			var condiciones: Array[StringName] = [variante]
			pantalla.mostrar(
				InstruccionesDelJefe.de_la_jornada(GUION.mensajes, jornada, condiciones)
			)
			var pasos: Array = pantalla.get("_pasos")
			for paso in pasos.size():
				_avanzar_el_reloj(pantalla, ahora, 1000000)
				await await_idle_frame()
				for falla in _fallas_del_paso(vista, pantalla):
					fallas.append("j%d %s paso %d: %s" % [jornada, variante, paso + 1, falla])
				if paso + 1 < pasos.size():
					pantalla.call("_al_avanzar")
			vista.remove_child(pantalla)
			pantalla.queue_free()
	assert_array(fallas).is_empty()


func test_deslizar_sobre_el_texto_cambia_de_pantalla() -> void:  # AC-EMP-120
	var vista := _vista(TELEFONO)
	var ahora: Array[int] = [0]
	var pantalla := _instrucciones(vista, ahora)
	var pedidos: Array[bool] = []
	pantalla.comenzar_pedido.connect(func() -> void: pedidos.append(true))
	pantalla.mostrar(
		InstruccionesDelJefe.de_la_jornada(GUION.mensajes, ReglasDeLaPartida.PRIMERA_JORNADA)
	)
	_avanzar_el_reloj(pantalla, ahora, 1000000)
	await await_idle_frame()
	var contador: Label = pantalla.get("_contador")
	var contenido: Control = pantalla.get("_contenido")
	var caja := (pantalla.get("_recuadro") as Control).get_global_rect()
	var al_costado := Vector2(caja.size.x * 0.5, 0)
	var primera := contador.text
	_arrastrar(vista, caja.get_center(), Vector2.UP * caja.size.y * 0.3)
	_avanzar_el_reloj(pantalla, ahora, 1000000)
	assert_str(contador.text).is_equal(primera)
	_arrastrar(vista, caja.get_center(), -al_costado)
	assert_float(contenido.position.x).is_greater(0.0)
	_avanzar_el_reloj(pantalla, ahora, 1000000)
	var segunda := contador.text
	assert_str(segunda).is_not_equal(primera)
	_arrastrar(vista, caja.get_center(), al_costado)
	assert_float(contenido.position.x).is_less(0.0)
	_avanzar_el_reloj(pantalla, ahora, 1000000)
	assert_str(contador.text).is_equal(primera)
	var pasos: Array = pantalla.get("_pasos")
	for paso in pasos.size():
		_arrastrar(vista, caja.get_center(), -al_costado)
		_avanzar_el_reloj(pantalla, ahora, 1000000)
	assert_str(contador.text).is_equal("%d/%d" % [pasos.size(), pasos.size()])
	assert_bool((pantalla.get("_volver") as Button).disabled).is_false()
	assert_array(pedidos).is_empty()


func test_la_persiana_cubre_la_pantalla_con_su_placa_entera() -> void:  # AC-SHF-146
	var vista := _vista(TELEFONO)
	var persiana: PersianaDeLaNoche = PERSIANA.instantiate()
	vista.add_child(persiana)
	persiana.anunciar(4)
	persiana.set_process(false)
	await await_idle_frame()
	var cortina: Control = persiana.get("_persiana")
	var placa: Label = persiana.get("_placa")
	var pantalla := Rect2(Vector2.ZERO, Vector2(TELEFONO))
	assert_bool(cortina.get_global_rect().grow(0.5).encloses(pantalla)).is_true()
	assert_bool(pantalla.grow(0.5).encloses(placa.get_global_rect())).is_true()
	assert_vector(placa.get_global_rect().get_center()).is_equal_approx(
		pantalla.get_center(), Vector2.ONE
	)
	assert_float(placa.get_minimum_size().x).is_less_equal(placa.size.x)


func test_el_epilogo_entra_entero() -> void:  # AC-SHF-147
	var vista := _vista(TELEFONO)
	var fallas: Array[String] = []
	for final: FinalConPantalla.Cual in FINALES:
		for placa: EpilogosDeLosFinales.Placa in EpilogosDeLosFinales.placas_de(final):
			var pantalla: PantallaDeEpilogo = EPILOGO.instantiate()
			vista.add_child(pantalla)
			var sola: Array[EpilogosDeLosFinales.Placa] = [placa]
			pantalla.mostrar(sola)
			pantalla.set_process(false)
			pantalla.avanzar(2.0 * RecorridoDelEpilogo.SEGUNDOS_DEL_FUNDIDO)
			await await_idle_frame()
			var texto: Control = pantalla.get("_texto")
			assert_bool(_lectura_legible(texto)).is_true()
			assert_float(pantalla.boton().get_global_rect().end.y).is_greater(
				TELEFONO.y - TOQUE_MINIMO
			)
			var lectura: Array[Control] = [texto, pantalla.boton()]
			fallas.append_array(_fallas_de_encaje(vista, lectura))
			fallas.append_array(_fallas_de_franja(vista, lectura))
			fallas.append_array(_fallas_de_toque([pantalla.boton()]))
			var fondo: Control = pantalla.get("_fondo")
			if not fondo.get_global_rect().grow(0.5).encloses(Rect2(Vector2.ZERO, TELEFONO)):
				fallas.append("el fondo deja franjas")
			vista.remove_child(pantalla)
			pantalla.queue_free()
	assert_array(fallas).is_empty()


func test_la_pantalla_de_final_entra_entera() -> void:  # AC-SHF-148
	var vista := _vista(TELEFONO)
	var pantalla: PantallaDeFinal = FINAL.instantiate()
	vista.add_child(pantalla)
	var botones: Array[Control] = [pantalla.boton_de_nueva_partida(), pantalla.boton_de_volver()]
	var partes: Array[Control] = [
		pantalla.get("_encabezado"), pantalla.get("_titulo"), pantalla.get("_mensaje")
	]
	var fallas: Array[String] = []
	for final: FinalConPantalla.Cual in FINALES:
		pantalla.mostrar(final)
		var textos: Array = [pantalla.mensaje()]
		if final == FinalConPantalla.Cual.DESPEDIDO:
			textos = FinalConPantalla.TIPS
		for texto: String in textos:
			(pantalla.get("_mensaje") as Label).text = texto
			await await_idle_frame()
			assert_bool(_lectura_legible(partes.back())).is_true()
			assert_float(botones.back().get_global_rect().end.y).is_greater(
				TELEFONO.y - TOQUE_MINIMO
			)
			fallas.append_array(_fallas_de_encaje(vista, partes + botones))
			fallas.append_array(_fallas_de_franja(vista, partes + botones))
			fallas.append_array(_fallas_de_toque(botones))
	assert_array(fallas).is_empty()


func test_volver_a_apaisado_deja_todo_como_estaba() -> void:  # AC-SHF-149
	var vista := _vista(ESCRITORIO)
	var ahora: Array[int] = [0]
	var instrucciones := _instrucciones(vista, ahora)
	instrucciones.mostrar(
		InstruccionesDelJefe.de_la_jornada(GUION.mensajes, ReglasDeLaPartida.PRIMERA_JORNADA)
	)
	_avanzar_el_reloj(instrucciones, ahora, 1000000)
	instrucciones.call("_al_avanzar")
	_avanzar_el_reloj(instrucciones, ahora, 1000000)
	var persiana: PersianaDeLaNoche = PERSIANA.instantiate()
	vista.add_child(persiana)
	persiana.anunciar(4)
	persiana.set_process(false)
	var epilogo: PantallaDeEpilogo = EPILOGO.instantiate()
	vista.add_child(epilogo)
	epilogo.mostrar(EpilogosDeLosFinales.placas_de(FinalConPantalla.Cual.LOCURA_PARANOICA))
	epilogo.set_process(false)
	epilogo.avanzar(2.0 * RecorridoDelEpilogo.SEGUNDOS_DEL_FUNDIDO)
	var final: PantallaDeFinal = FINAL.instantiate()
	vista.add_child(final)
	final.mostrar(FinalConPantalla.Cual.DESPEDIDO)
	var pantallas: Array[Node] = [instrucciones, persiana, epilogo, final]
	await _girar(vista, ESCRITORIO)
	var antes := pantallas.map(_retrato_de)
	await _girar(vista, TELEFONO)
	await _girar(vista, ESCRITORIO)
	var despues := pantallas.map(_retrato_de)
	for indice in pantallas.size():
		assert_array(despues[indice]).is_equal(antes[indice])


func test_girar_no_reinicia_el_deslizamiento_de_las_instrucciones() -> void:  # AC-SHF-150
	var vista := _vista(ESCRITORIO)
	var ahora: Array[int] = [0]
	var pantalla := _instrucciones(vista, ahora)
	var pedidos: Array[bool] = []
	pantalla.comenzar_pedido.connect(func() -> void: pedidos.append(true))
	pantalla.mostrar(
		InstruccionesDelJefe.de_la_jornada(GUION.mensajes, ReglasDeLaPartida.PRIMERA_JORNADA)
	)
	_avanzar_el_reloj(pantalla, ahora, 1000000)
	pantalla.call("_al_avanzar")
	_avanzar_el_reloj(pantalla, ahora, 100000)
	var contador: Label = pantalla.get("_contador")
	var numero := contador.text
	var transcurrido: int = pantalla.get("_transcurrido_del_deslizamiento")
	var contenido: Control = pantalla.get("_contenido")
	var fraccion := contenido.position.x / contenido.size.x
	assert_float(fraccion).is_between(0.01, 0.99)
	await _girar(vista, TELEFONO)
	assert_int(pantalla.get("_transcurrido_del_deslizamiento")).is_equal(transcurrido)
	assert_bool(pantalla.get("_deslizando")).is_true()
	assert_float(contenido.position.x / contenido.size.x).is_equal_approx(fraccion, 0.001)
	assert_int((pantalla.get("_saliente") as Control).get_child_count()).is_greater(0)
	assert_str(contador.text).is_equal(numero)
	_avanzar_el_reloj(pantalla, ahora, 1000000)
	assert_str(contador.text).is_not_equal(numero)
	assert_array(pedidos).is_empty()


func test_girar_no_reinicia_la_persiana_ni_el_epilogo() -> void:  # AC-SHF-150
	var vista := _vista(ESCRITORIO)
	var persiana: PersianaDeLaNoche = PERSIANA.instantiate()
	vista.add_child(persiana)
	var subidas: Array[int] = []
	persiana.persiana_subida.connect(func(jornada: int) -> void: subidas.append(jornada))
	persiana.anunciar(4)
	persiana.set_process(false)
	var entrada: EntradaALaNoche = persiana.get("_entrada")
	entrada.avanzar(EntradaALaNoche.DURACION - EntradaALaNoche.SUBIDA_DE_LA_PERSIANA / 2.0)
	var apertura := entrada.apertura_de_la_persiana()
	assert_float(apertura).is_between(0.01, 0.99)
	var epilogo: PantallaDeEpilogo = EPILOGO.instantiate()
	vista.add_child(epilogo)
	var cierres: Array[bool] = []
	epilogo.terminado.connect(func() -> void: cierres.append(true))
	epilogo.mostrar(EpilogosDeLosFinales.placas_de(FinalConPantalla.Cual.LOCURA_PARANOICA))
	epilogo.set_process(false)
	epilogo.avanzar(2.0 * RecorridoDelEpilogo.SEGUNDOS_DEL_FUNDIDO)
	epilogo.boton().pressed.emit()
	epilogo.avanzar(2.0 * RecorridoDelEpilogo.SEGUNDOS_DEL_FUNDIDO)
	var placa := epilogo.placa_a_la_vista()
	await _girar(vista, TELEFONO)
	var cortina: Control = persiana.get("_persiana")
	assert_float(entrada.apertura_de_la_persiana()).is_equal(apertura)
	assert_float(cortina.position.y).is_equal_approx(-TELEFONO.y * apertura, 0.5)
	assert_object(epilogo.placa_a_la_vista()).is_same(placa)
	assert_array(subidas).is_empty()
	assert_array(cierres).is_empty()


func _reflexion(jornada: int) -> ReflexionDeCierre:
	var expediente := Expediente.new(CasoDeInvestigacion.de_la_partida())
	expediente.registrar("2A")
	expediente.registrar("2B")
	var reflexion := ReflexionDeCierre.para(jornada, expediente)
	reflexion.empezar()
	return reflexion


func _hipotesis(vista: SubViewport) -> PantallaDeHipotesis:
	var pantalla: PantallaDeHipotesis = HIPOTESIS.instantiate()
	vista.add_child(pantalla)
	return pantalla


func _fallas_de_la_reflexion(vista: SubViewport, pantalla: PantallaDeHipotesis) -> Array[String]:
	var encabezado := pantalla.find_child("Encabezado", true, false) as Label
	var marco := pantalla.find_child("Marco", true, false) as Control
	var texto := pantalla.find_child("Texto", true, false) as Label
	var botones: Array[Control] = []
	botones.assign(pantalla.botones())
	var bloques: Array[Control] = [encabezado, marco]
	var fallas := _fallas_de_encaje(vista, bloques + botones)
	fallas.append_array(_fallas_de_franja(vista, bloques + botones))
	if not _lectura_legible(texto) or not _lectura_legible(encabezado):
		fallas.append("letra menor de 16 px")
	if botones.back().get_global_rect().end.y < TELEFONO.y - TOQUE_MINIMO:
		fallas.append("acción lejos del pulgar")
	fallas.append_array(_fallas_de_toque(botones))
	if not marco.get_global_rect().grow(0.5).encloses(texto.get_global_rect()):
		fallas.append("el texto sale del marco")
	if texto.get_minimum_size().y > texto.size.y + 0.5:
		fallas.append("el texto se recorta")
	if encabezado.get_minimum_size().y > encabezado.size.y + 0.5:
		fallas.append("el encabezado se recorta")
	return fallas


func test_el_texto_mas_largo_de_la_reflexion_entra() -> void:  # AC-INV-231
	var vista := _vista(TELEFONO)
	var pantalla := _hipotesis(vista)
	var etiqueta := pantalla.find_child("Texto", true, false) as Label
	var reflexion := _reflexion(4)
	var opcion := reflexion.mostrada()
	var antes := [opcion.titulo, opcion.texto]
	var letras: Array[int] = []
	var fallas: Array[String] = []
	for noche: HipotesisDeLaJornada in CasoDeInvestigacion.de_la_partida().hipotesis:
		for candidata: Hipotesis in noche.opciones + [noche.predeterminada, noche.con_antecedentes]:
			if candidata == null:
				continue
			opcion.titulo = candidata.titulo
			opcion.texto = candidata.texto
			pantalla.mostrar(reflexion)
			await await_idle_frame()
			letras.append(etiqueta.get_theme_font_size("font_size"))
			for falla in _fallas_de_la_reflexion(vista, pantalla):
				fallas.append("%s: %s" % [candidata.identidad, falla])
	opcion.titulo = antes[0]
	opcion.texto = antes[1]
	var tercera := _reflexion(3)
	while tercera.etapa() == ReflexionDeCierre.Etapa.TEXTOS:
		pantalla.mostrar(tercera)
		await await_idle_frame()
		letras.append(etiqueta.get_theme_font_size("font_size"))
		fallas.append_array(_fallas_de_la_reflexion(vista, pantalla))
		tercera.continuar(tercera.identidad_del_texto())
	assert_array(fallas).is_empty()
	assert_int(letras.count(letras[0])).is_equal(letras.size())


func test_girar_no_mueve_la_opcion_ni_pide_nada() -> void:  # AC-INV-232
	var vista := _vista(ESCRITORIO)
	var pantalla := _hipotesis(vista)
	var pedidos: Array[String] = []
	pantalla.eleccion_pedida.connect(func(identidad: String) -> void: pedidos.append(identidad))
	pantalla.continuacion_pedida.connect(func(identidad: String) -> void: pedidos.append(identidad))
	pantalla.siguiente_pedido.connect(func() -> void: pedidos.append("siguiente"))
	pantalla.anterior_pedido.connect(func() -> void: pedidos.append("anterior"))
	var reflexion := _reflexion(4)
	reflexion.siguiente()
	pantalla.mostrar(reflexion)
	var segunda := reflexion.mostrada().texto
	await _girar(vista, ESCRITORIO)
	var antes := _retrato_de(pantalla)
	await _girar(vista, TELEFONO)
	assert_str(pantalla.texto()).is_equal(segunda)
	await _girar(vista, ESCRITORIO)
	assert_str(pantalla.texto()).is_equal(segunda)
	assert_array(_retrato_de(pantalla)).is_equal(antes)
	assert_array(pedidos).is_empty()


func test_las_notas_no_eligen_y_vuelven_a_la_misma_opcion() -> void:  # AC-INV-233
	var vista := _vista(TELEFONO)
	var pantalla := _hipotesis(vista)
	var pedidos: Array[String] = []
	pantalla.eleccion_pedida.connect(func(identidad: String) -> void: pedidos.append(identidad))
	pantalla.continuacion_pedida.connect(func(identidad: String) -> void: pedidos.append(identidad))
	pantalla.siguiente_pedido.connect(func() -> void: pedidos.append("siguiente"))
	pantalla.anterior_pedido.connect(func() -> void: pedidos.append("anterior"))
	var reflexion := _reflexion(4)
	reflexion.siguiente()
	pantalla.mostrar(reflexion)
	var segunda := reflexion.mostrada().texto
	var texto := pantalla.find_child("Texto", true, false) as Label
	var notas := pantalla.find_child("Notas", true, false) as Button
	notas.pressed.emit()
	assert_bool(texto.is_visible_in_tree()).is_false()
	assert_array(pantalla.botones()).contains_exactly([notas])
	notas.pressed.emit()
	assert_bool(texto.is_visible_in_tree()).is_true()
	assert_str(pantalla.texto()).is_equal(segunda)
	assert_array(pedidos).is_empty()
