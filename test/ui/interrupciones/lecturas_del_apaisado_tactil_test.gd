## Una lectura en apaisado táctil va centrada y no pasa de un ancho de lectura: más ancha, sus
## renglones no se siguen. Se mide en puntos, y un punto es un píxel de la vista.
extends "res://test/ui/interrupciones/apoyo_del_apaisado_tactil.gd"


## Lo que ocupan juntos el texto y los botones de `raiz`.
func _bloque(raiz: Node) -> Rect2:
	var bloque := Rect2()
	for control: Control in Telefono.leidos_y_tocados(raiz):
		var caja := Telefono.lo_visible(control)
		bloque = bloque.merge(caja) if bloque.has_area() else caja
	return bloque


func _fallas_de_la_lectura(raiz: Node, tamano: Vector2i, nombre: String) -> Array[String]:
	var fallas: Array[String] = []
	var escala := LienzoDelTelefono.escala_en(Vector2(tamano))
	var bloque := _bloque(raiz)
	var segura := Telefono.area(tamano)
	if bloque.size.x > LienzoDelTelefono.ANCHO_DE_LECTURA * escala + TOLERANCIA:
		fallas.append("%s %s mide %.1f de ancho" % [tamano, nombre, bloque.size.x])
	var izquierda := bloque.position.x - segura.position.x
	var derecha := segura.end.x - bloque.end.x
	if absf(izquierda - derecha) > 2.0 * TOLERANCIA:
		fallas.append("%s %s no queda centrada: %.1f y %.1f" % [tamano, nombre, izquierda, derecha])
	return fallas


# AC-PLY-306
func test_las_hipotesis_van_centradas_y_las_instrucciones_no_pasan_del_ancho_de_lectura() -> void:
	var fallas: Array[String] = []
	var expediente := Expediente.new(CasoDeInvestigacion.de_la_partida())
	expediente.registrar("2A")
	var reflexion := ReflexionDeCierre.para(4, expediente)
	reflexion.empezar()
	for tamano: Vector2i in TAMANOS:
		var ahora: Array[int] = [0]
		var instrucciones := _instrucciones(tamano, ahora)
		instrucciones.mostrar(InstruccionesDelJefe.de_la_jornada(GUION.mensajes, 1))
		_avanzar_el_reloj(instrucciones, ahora, 1000000)
		await await_idle_frame()
		var texto := (instrucciones.get("_recuadro") as Control).get_global_rect()
		var escala := LienzoDelTelefono.escala_en(Vector2(tamano))
		if texto.size.x > LienzoDelTelefono.ANCHO_DE_LECTURA * escala + TOLERANCIA:
			fallas.append("%s instrucciones mide %.1f de ancho" % [tamano, texto.size.x])
		var hipotesis: PantallaDeHipotesis = _montar(tamano, HIPOTESIS)
		hipotesis.mostrar(reflexion)
		await await_idle_frame()
		fallas.append_array(_fallas_de_la_lectura(hipotesis, tamano, "hipótesis"))
	assert_array(fallas).is_empty()


# AC-PLY-306
func test_el_epilogo_y_el_final_van_centrados_y_no_pasan_del_ancho_de_lectura() -> void:
	var fallas: Array[String] = []
	for tamano: Vector2i in TAMANOS:
		for final: FinalConPantalla.Cual in FINALES:
			for placa: EpilogosDeLosFinales.Placa in EpilogosDeLosFinales.placas_de(final):
				var epilogo: PantallaDeEpilogo = _montar(tamano, EPILOGO)
				var sola: Array[EpilogosDeLosFinales.Placa] = [placa]
				epilogo.mostrar(sola)
				epilogo.set_process(false)
				epilogo.avanzar(2.0 * RecorridoDelEpilogo.SEGUNDOS_DEL_FUNDIDO)
				await await_idle_frame()
				fallas.append_array(_fallas_de_la_lectura(epilogo, tamano, "epílogo"))
				epilogo.queue_free()
			var pantalla: PantallaDeFinal = _montar(tamano, FINAL)
			pantalla.mostrar(final)
			await await_idle_frame()
			fallas.append_array(_fallas_de_la_lectura(pantalla, tamano, "final"))
			pantalla.queue_free()
	assert_array(fallas).is_empty()
