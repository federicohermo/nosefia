## Los puestos del local en un teléfono con isla, en vertical y apaisado: lo que se lee y se toca
## queda dentro del área segura y no va debajo de la X ni del botón del celular.
extends "res://test/escenas/local_tactil.gd"

const Telefono := preload("res://test/area_segura_del_telefono.gd")
const RelojDePrueba := preload("res://test/reloj_de_prueba.gd")
const Puesto := preload("res://src/escenas/puestos/ventanilla.gd")


func before_test() -> void:
	super()
	Telefono.simular()


func after_test() -> void:
	AreaSegura.olvidar()
	super()


## Lo que asoma fuera del área segura, y lo que queda debajo de los botones táctiles de arriba o
## de los avisos más largos, que se cortan en renglones y no tapan un botón.
func _fallas(raiz: Node, tamano: Vector2i, donde: String) -> Array[String]:
	var fallas: Array[String] = []
	for falla: String in Telefono.fuera_del_area(raiz, tamano):
		fallas.append("%s: %s" % [donde, falla])
	var arriba: Array[Rect2] = []
	for nombre: StringName in [ControlesTactiles.SALIDA, ControlesTactiles.CELULAR]:
		if _control(nombre).is_visible_in_tree():
			arriba.append(_rect(_control(nombre)))
	var avisos := await _los_avisos_mas_largos(tamano.x < tamano.y)
	var segura := Telefono.area(tamano).grow(0.5)
	for aviso: Rect2 in avisos:
		if not segura.encloses(aviso):
			fallas.append("%s %s: el aviso en %s sale de %s" % [donde, tamano, aviso, segura])
		for boton: Rect2 in arriba:
			if aviso.intersects(boton):
				fallas.append("%s %s: el aviso en %s tapa %s" % [donde, tamano, aviso, boton])
	arriba.append_array(avisos)
	for control: Control in Telefono.leidos_y_tocados(raiz):
		for boton: Rect2 in arriba:
			for parte: Rect2 in _lo_que_se_ve(control):
				if parte.intersects(boton):
					fallas.append(
						(
							"%s %s: %s en %s queda debajo de %s"
							% [donde, tamano, control.name, parte, boton]
						)
					)
					break
	return fallas


## Avisa el logro de nombre más largo y, en vertical, también la hora de cierre, que lleva título.
## Da lo que ocupan los avisos a la vista, ya entrados.
func _los_avisos_mas_largos(vertical: bool) -> Array[Rect2]:
	var largo: Logros.Logro = Logros.Logro.values()[0]
	for logro: Logros.Logro in Logros.Logro.values():
		if Logros.nombre(logro).length() > Logros.nombre(largo).length():
			largo = logro
	var pila: PilaDeNotificaciones = _almacen.get_node("Interfaz/PilaDeNotificaciones")
	pila.vaciar()
	pila.avisar_logro(largo)
	if vertical:
		pila.actualizar_tiempo(Notificaciones.UMBRAL_DEL_AVISO)
	await (
		get_tree()
		. create_timer(PilaDeNotificaciones.DURACION_DE_ENTRADA * 2.0, true, false, true)
		. timeout
	)
	await _cuadros()
	var avisos: Array[Rect2] = []
	for cartel: Control in pila.get_node("Marco/Pila").get_children():
		if cartel.is_visible_in_tree():
			avisos.append(_rect(cartel))
	assert_int(avisos.size()).is_equal(2 if vertical else 1)
	return avisos


## Un título se ve por sus letras: su caja puede pasar debajo de la X si el texto se corre.
func _lo_que_se_ve(control: Control) -> Array[Rect2]:
	if not control is Label:
		return [Telefono.lo_visible(control)]
	var partes: Array[Rect2] = []
	for letra: Rect2 in _letras(control as Label):
		partes.append(letra)
	return partes


func _cerrar() -> void:
	_almacen.free()
	await _cuadros()


func test_la_computadora_queda_en_el_area_segura() -> void:  # AC-NTF-048
	var jornada := ReglasDeLaPartida.PRIMERA_JORNADA
	while not Apertura.pide(jornada, Tarea.Tipo.RESPONDER_QUEJAS):
		jornada += 1
	var fallas: Array[String] = []
	for tamano: Vector2i in Telefono.TAMANOS:
		get_window().size = tamano
		await _abrir(M.TACTIL, Partida.desde({"jornada": jornada}))
		_almacen.get_node("Estructura/base compu/StaticBody3D").call("abrir")
		await _cuadros(4)
		var pantalla: PantallaDeComputadora = _almacen.get_node("Interfaz/PantallaDeComputadora")
		fallas.append_array(await _fallas(pantalla, tamano, "computadora"))
		var boton := Telefono.lo_visible(pantalla.boton_del_celular())
		assert_bool(boton.has_area()).is_true()
		for letra: Rect2 in _letras(pantalla.get("_titulo")):
			if letra.intersects(boton):
				fallas.append("%s el botón del celular %s tapa el título" % [tamano, boton])
				break
		await _cerrar()
	assert_array(fallas).is_empty()


func test_la_caja_queda_en_el_area_segura() -> void:
	var fallas: Array[String] = []
	for tamano: Vector2i in Telefono.TAMANOS:
		get_window().size = tamano
		await _abrir(M.TACTIL, Partida.desde({"jornada": GeneradorDeTickets.JORNADA_SIN_LECTOR}))
		(_almacen.get("_puesto_de_la_caja") as Node).call("abrir")
		await _cuadros(4)
		var programa: Node = _almacen.get_node("Interfaz/ProgramaDeTickets")
		fallas.append_array(await _fallas(programa, tamano, "tickets"))
		await _cerrar()
	assert_array(fallas).is_empty()


func test_las_notas_quedan_en_el_area_segura() -> void:
	var fallas: Array[String] = []
	for tamano: Vector2i in Telefono.TAMANOS:
		for con_imagen: bool in [false, true]:
			get_window().size = tamano
			await _abrir()
			for nota: Node in _almacen.get_node("Estructura/NotasDelAlmacen").get("notas"):
				if (nota.call("imagen") != null) == con_imagen:
					nota.emit_signal(&"apertura_pedida")
					break
			await _cuadros(4)
			var vista: Node = _almacen.get_node("Interfaz/NotaEncuadrada")
			fallas.append_array(await _fallas(vista, tamano, "nota"))
			await _cerrar()
	assert_array(fallas).is_empty()


func test_la_ventanilla_queda_en_el_area_segura() -> void:
	var fallas: Array[String] = []
	for tamano: Vector2i in Telefono.TAMANOS:
		get_window().size = tamano
		await _abrir(M.TACTIL, Partida.nueva())
		var atenciones: Ventanilla = _almacen.get("_atenciones")
		RelojDePrueba.avanzar_hasta(_almacen.get("_reloj"), Vector2i(22, 0))
		atenciones.pedir_interaccion(null)
		await _cuadros(4)
		var panel: Node = _almacen.get_node("Interfaz/PanelDeLaVentanilla")
		fallas.append_array(await _fallas(panel, tamano, "ventanilla"))
		await _cerrar()
	assert_array(fallas).is_empty()


func test_el_celular_queda_en_el_area_segura() -> void:
	var fallas: Array[String] = []
	for tamano: Vector2i in Telefono.TAMANOS:
		get_window().size = tamano
		await _abrir()
		await _tocar(ControlesTactiles.CELULAR)
		await _cuadros(30)
		var celular: Node = _almacen.get_node("Interfaz/PantallaDelCelular")
		fallas.append_array(await _fallas(celular, tamano, "celular"))
		await _cerrar()
	assert_array(fallas).is_empty()
