## El aire de los menús y las lecturas en un teléfono con isla: no tocan los bordes del área
## segura, y el bloque de un menú va junto y centrado.
extends GdUnitTestSuite

const Telefono := preload("res://test/area_segura_del_telefono.gd")
const CONFIGURACIONES := preload("res://src/ui/interrupciones/pantalla_de_configuraciones.tscn")
const CUENTA := preload("res://src/ui/interrupciones/pantalla_de_cuenta.tscn")
const PAUSA := preload("res://src/ui/interrupciones/menu_de_pausa.tscn")
const INSTRUCCIONES := preload("res://src/ui/interrupciones/pantalla_de_instrucciones.tscn")
const HIPOTESIS := preload("res://src/ui/interrupciones/pantalla_de_hipotesis.tscn")
const EPILOGO := preload("res://src/ui/interrupciones/pantalla_de_epilogo.tscn")
const FINAL := preload("res://src/ui/interrupciones/pantalla_de_final.tscn")
const GUION := preload("res://src/dominio/investigacion/conversacion_con_el_jefe.tres")

const TELEFONO := Vector2i(390, 844)
const TELEFONO_CHICO := Vector2i(360, 640)


func before_test() -> void:
	Telefono.simular()


func after_test() -> void:
	AreaSegura.olvidar()
	var ajuste: AjusteDePreferencias = auto_free(AjusteDePreferencias.new())
	add_child(ajuste)
	ajuste.aplicar(Preferencias.new())
	await await_idle_frame()


func _montar(tamano: Vector2i, escena: PackedScene) -> Node:
	var pantalla := escena.instantiate()
	auto_free(Telefono.vista(self, tamano)).add_child(pantalla)
	return pantalla


func _asentar() -> void:
	for _cuadro: int in 4:
		await get_tree().process_frame


## Lo que falla del aire y del centrado de Configuraciones y de la cuenta con sesión.
func _fallas_de_los_menus(tamano: Vector2i) -> Array[String]:
	var configuraciones: PantallaDeConfiguraciones = _montar(tamano, CONFIGURACIONES)
	configuraciones.preparar(Preferencias.new())
	configuraciones.abrir()
	var cuenta: PantallaDeCuenta = _montar(tamano, CUENTA)
	cuenta.abrir("alguien@ejemplo.com", true)
	await _asentar()
	var lista: Control = configuraciones.get_node("Fondo/Panel/Desplazador")
	var ultima: Control = configuraciones.filas().back()
	var fin_de_las_filas := minf(ultima.get_global_rect().end.y, lista.get_global_rect().end.y)
	var fallas := _fallas_del_bloque(configuraciones, configuraciones.marco(), fin_de_las_filas)
	var columna: Control = cuenta.get_node("Fondo/Panel/Columna")
	fallas.append_array(_fallas_del_bloque(cuenta, cuenta.marco(), columna.get_global_rect().end.y))
	return fallas


func _fallas_del_bloque(pantalla: Node, marco: Control, fin_del_contenido: float) -> Array[String]:
	var vista := pantalla.get_viewport() as SubViewport
	var segura := Telefono.area(vista.size)
	var escala := LienzoDelTelefono.escala_en(vista.size)
	var aire := LienzoDelTelefono.AIRE * escala
	var bloque := marco.get_global_rect()
	var arriba := bloque.position.y - segura.position.y
	var abajo := segura.end.y - bloque.end.y
	var fallas := Telefono.fuera_del_area(pantalla, vista.size)
	if minf(arriba, abajo) < aire - 0.5 or minf(arriba, abajo) <= 0.0:
		fallas.append("%s: aire de %.1f arriba y %.1f abajo" % [pantalla.name, arriba, abajo])
	if absf(arriba - abajo) > 1.0:
		fallas.append("%s: descentrado, %.1f y %.1f" % [pantalla.name, arriba, abajo])
	var volver: Control = marco.get_node("Volver")
	var hueco := volver.get_global_rect().position.y - fin_del_contenido
	if hueco > LienzoDelTelefono.SEPARACION * escala + 0.5:
		fallas.append("%s: «Volver» queda suelto a %.1f del contenido" % [pantalla.name, hueco])
	return fallas


func test_el_bloque_de_un_menu_va_junto_centrado_y_con_aire() -> void:  # AC-PLY-267
	assert_array(await _fallas_de_los_menus(TELEFONO)).is_empty()


func test_con_la_letra_al_maximo_el_bloque_de_un_menu_guarda_el_aire() -> void:  # AC-PLY-267
	var grande := Preferencias.new()
	var campo := Preferencias.Campo.TEXTOS
	grande.poner(campo, Preferencias.maximo(campo))
	var ajuste: AjusteDePreferencias = auto_free(AjusteDePreferencias.new())
	add_child(ajuste)
	ajuste.aplicar(grande)
	assert_array(await _fallas_de_los_menus(TELEFONO_CHICO)).is_empty()


func test_el_aire_es_mayor_que_cero() -> void:  # AC-PLY-267
	assert_float(LienzoDelTelefono.AIRE * LienzoDelTelefono.escala_en(TELEFONO)).is_greater(0.0)


func test_un_menu_que_no_se_compacta_guarda_el_aire_arriba_y_abajo() -> void:  # AC-PLY-267
	var pausa: MenuDePausa = _montar(TELEFONO, PAUSA)
	pausa.mostrar()
	await _asentar()
	var marco: Control = pausa.get_node("Fondo/Panel")
	var segura := Telefono.area(TELEFONO)
	var aire := LienzoDelTelefono.AIRE * LienzoDelTelefono.escala_en(TELEFONO)
	var arriba := marco.get_global_rect().position.y - segura.position.y
	var abajo := segura.end.y - marco.get_global_rect().end.y
	assert_float(minf(arriba, abajo)).is_greater_equal(aire - 0.5)
	assert_float(minf(arriba, abajo)).is_greater(0.0)


func test_los_botones_del_pie_de_las_lecturas_guardan_el_aire() -> void:  # AC-PLY-268
	var instrucciones: PantallaDeInstrucciones = _montar(TELEFONO, INSTRUCCIONES)
	instrucciones.mostrar(
		InstruccionesDelJefe.de_la_jornada(GUION.mensajes, ReglasDeLaPartida.PRIMERA_JORNADA)
	)
	var hipotesis: PantallaDeHipotesis = _montar(TELEFONO, HIPOTESIS)
	var expediente := Expediente.new(CasoDeInvestigacion.de_la_partida())
	var reflexion := ReflexionDeCierre.para(4, expediente)
	reflexion.empezar()
	hipotesis.mostrar(reflexion)
	var epilogo: PantallaDeEpilogo = _montar(TELEFONO, EPILOGO)
	epilogo.mostrar(EpilogosDeLosFinales.placas_de(FinalConPantalla.Cual.LOCURA_PARANOICA))
	epilogo.set_process(false)
	epilogo.avanzar(2.0 * RecorridoDelEpilogo.SEGUNDOS_DEL_FUNDIDO)
	var final: PantallaDeFinal = _montar(TELEFONO, FINAL)
	final.mostrar(FinalConPantalla.Cual.DESPEDIDO)
	await _asentar()
	var segura := Telefono.area(TELEFONO)
	var aire := LienzoDelTelefono.AIRE * LienzoDelTelefono.escala_en(TELEFONO)
	var fallas: Array[String] = []
	for pantalla: Node in [instrucciones, hipotesis, epilogo, final]:
		var pie := -INF
		for control: Control in Telefono.leidos_y_tocados(pantalla):
			if control is BaseButton:
				pie = maxf(pie, control.get_global_rect().end.y)
		var libre := segura.end.y - pie
		if is_inf(pie) or libre < aire - 0.5 or libre <= 0.0:
			fallas.append("%s: %.1f libres bajo el botón del pie" % [pantalla.name, libre])
	assert_array(fallas).is_empty()
