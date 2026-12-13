## Las pantallas de lectura en un teléfono con isla, en vertical y apaisado: lo que se lee y se
## toca queda dentro del área segura, y el fondo llega a los bordes. En vertical, además, nada va
## debajo de la franja de la pausa y del celular, que en el local están a la vista.
extends GdUnitTestSuite

const Telefono := preload("res://test/area_segura_del_telefono.gd")
const INSTRUCCIONES := preload("res://src/ui/interrupciones/pantalla_de_instrucciones.tscn")
const PERSIANA := preload("res://src/ui/interrupciones/persiana_de_la_noche.tscn")
const HIPOTESIS := preload("res://src/ui/interrupciones/pantalla_de_hipotesis.tscn")
const EPILOGO := preload("res://src/ui/interrupciones/pantalla_de_epilogo.tscn")
const FINAL := preload("res://src/ui/interrupciones/pantalla_de_final.tscn")
const GUION := preload("res://src/dominio/investigacion/conversacion_con_el_jefe.tres")


func before_test() -> void:
	Telefono.simular()


func after_test() -> void:
	AreaSegura.olvidar()
	await await_idle_frame()


func _montar(tamano: Vector2i, escena: PackedScene) -> Node:
	var pantalla := escena.instantiate()
	auto_free(Telefono.vista(self, tamano)).add_child(pantalla)
	return pantalla


func _asentar() -> void:
	for _cuadro: int in 4:
		await get_tree().process_frame


## Lo que asoma fuera del área segura, lo que en vertical entra en la franja de arriba, y un fondo
## que no llega a los bordes. La reflexión no tiene fondo: va junto al celular, sobre el local.
func _fallas(
	pantalla: Node, tamano: Vector2i, con_franja: bool = true, con_fondo: bool = true
) -> Array[String]:
	var fallas := Telefono.fuera_del_area(pantalla, tamano)
	var franja := ControlesTactiles.franja_de_arriba(Vector2(tamano))
	if con_franja and tamano.x < tamano.y:
		for control: Control in Telefono.leidos_y_tocados(pantalla):
			if Telefono.lo_visible(control).intersects(franja):
				fallas.append("%s: %s entra en la franja de la pausa" % [tamano, control.name])
	if con_fondo and not _llega_a_los_bordes(pantalla, tamano):
		fallas.append("%s: el fondo no llega a los bordes" % tamano)
	return fallas


func _llega_a_los_bordes(pantalla: Node, tamano: Vector2i) -> bool:
	var entera := Rect2(Vector2.ZERO, Vector2(tamano)).grow(-0.5)
	for control: Control in pantalla.find_children("*", "Control", true, false):
		if control.is_visible_in_tree() and control.get_global_rect().encloses(entera):
			return true
	return false


func test_las_instrucciones_quedan_en_el_area_segura() -> void:
	var fallas: Array[String] = []
	for tamano: Vector2i in Telefono.TAMANOS:
		var pantalla: PantallaDeInstrucciones = _montar(tamano, INSTRUCCIONES)
		var ahora: Array[int] = [0]
		pantalla.set("_ahora", func() -> int: return ahora[0])
		pantalla.mostrar(
			InstruccionesDelJefe.de_la_jornada(GUION.mensajes, ReglasDeLaPartida.PRIMERA_JORNADA)
		)
		var hasta := ahora[0] + 1000000
		while ahora[0] < hasta:
			ahora[0] += 10000
			pantalla.call("_process", 0.0)
		await _asentar()
		fallas.append_array(_fallas(pantalla, tamano))
	assert_array(fallas).is_empty()


func test_la_persiana_queda_en_el_area_segura() -> void:
	var fallas: Array[String] = []
	for tamano: Vector2i in Telefono.TAMANOS:
		var persiana: PersianaDeLaNoche = _montar(tamano, PERSIANA)
		persiana.anunciar(4)
		persiana.set_process(false)
		await _asentar()
		fallas.append_array(_fallas(persiana, tamano, false))
	assert_array(fallas).is_empty()


func test_la_reflexion_queda_en_el_area_segura() -> void:
	var fallas: Array[String] = []
	for tamano: Vector2i in Telefono.TAMANOS:
		var pantalla: PantallaDeHipotesis = _montar(tamano, HIPOTESIS)
		var expediente := Expediente.new(CasoDeInvestigacion.de_la_partida())
		var reflexion := ReflexionDeCierre.para(4, expediente)
		reflexion.empezar()
		pantalla.mostrar(reflexion)
		await _asentar()
		fallas.append_array(_fallas(pantalla, tamano, true, false))
	assert_array(fallas).is_empty()


func test_el_epilogo_y_el_final_quedan_en_el_area_segura() -> void:
	var fallas: Array[String] = []
	for tamano: Vector2i in Telefono.TAMANOS:
		var epilogo: PantallaDeEpilogo = _montar(tamano, EPILOGO)
		var cual := FinalConPantalla.Cual.LOCURA_PARANOICA
		epilogo.mostrar(EpilogosDeLosFinales.placas_de(cual))
		epilogo.set_process(false)
		epilogo.avanzar(2.0 * RecorridoDelEpilogo.SEGUNDOS_DEL_FUNDIDO)
		await _asentar()
		fallas.append_array(_fallas(epilogo, tamano, false))
		var final: PantallaDeFinal = _montar(tamano, FINAL)
		final.mostrar(FinalConPantalla.Cual.DESPEDIDO)
		await _asentar()
		fallas.append_array(_fallas(final, tamano, false))
	assert_array(fallas).is_empty()
