## Lo que se ve entero, sin desplazar, en un teléfono apaisado con la barra del navegador (915×340)
## y sin ella (915×412): las imágenes de Logros, las filas de Configuraciones y el retrato de las
## instrucciones. Se mide contra el área visible de cada pantalla, que es lo que ve el jugador.
extends "res://test/ui/interrupciones/apoyo_del_apaisado_tactil.gd"

const SIN_BARRA := Vector2i(915, 412)
const CON_Y_SIN_BARRA: Array[Vector2i] = [APAISADO_BAJO, CON_BARRA, SIN_BARRA]
const SECCIONES: Array[StringName] = [&"PISTAS", &"FINALES", &"LOGROS"]
## Un teléfono apaisado chico, donde las filas no entran en tres columnas.
const CHICO := Vector2i(568, 320)


func _logros_descubiertos(tamano: Vector2i) -> PantallaDeLogros:
	var logros := Logros.new()
	var caso := CasoDeInvestigacion.de_la_partida()
	for pista: Pista in caso.pistas:
		if pista.deja_nota():
			logros.descubrir_pista(pista.identidad)
	for logro: Logros.Logro in Logros.Logro.values():
		logros.desbloquear(logro)
	for final: Partida.Final in Logros.finales():
		logros.alcanzar_final(final)
	var pantalla: PantallaDeLogros = _montar(tamano, LOGROS)
	pantalla.preparar(logros, caso)
	pantalla.abrir()
	return pantalla


func test_cada_imagen_de_logros_entra_entera_en_el_area_visible() -> void:  # AC-ACH-021
	var fallas: Array[String] = []
	for tamano: Vector2i in CON_Y_SIN_BARRA:
		var pantalla := _logros_descubiertos(tamano)
		await _asentar()
		var lista: ScrollContainer = pantalla.get_node("Fondo/Panel/Desplazador")
		var visible := lista.get_global_rect()
		for seccion: StringName in SECCIONES:
			pantalla.call("_ir_a_la_seccion", SECCIONES.find(seccion))
			pantalla.call("_terminar_la_entrada")
			await _asentar()
			for entrada: BoxContainer in pantalla.entradas(seccion):
				var imagen := entrada.get_child(0) as TextureRect
				var caja := imagen.get_global_rect()
				if (
					caja.size.y > visible.size.y + TOLERANCIA
					or caja.size.x > visible.size.x + TOLERANCIA
				):
					fallas.append(
						(
							"%s %s: una imagen mide %s y se ve %s"
							% [tamano, seccion, caja.size, visible.size]
						)
					)
				if imagen.stretch_mode == TextureRect.STRETCH_SCALE:
					fallas.append("%s %s: una imagen se deforma" % [tamano, seccion])
			var primera := pantalla.entradas(seccion)[0]
			if not visible.grow(TOLERANCIA).encloses(primera.get_global_rect()):
				fallas.append("%s %s: la primera entrada no se ve entera" % [tamano, seccion])
	assert_array(fallas).is_empty()


func test_las_filas_de_configuraciones_entran_sin_desplazar_y_se_aciertan() -> void:  # AC-CFG-083
	var fallas: Array[String] = []
	# Con el área segura de un iPhone y sin ella, como en un teléfono sin isla ni muesca.
	for con_area_segura: bool in [true, false]:
		if not con_area_segura:
			AreaSegura.olvidar()
		for tamano: Vector2i in CON_Y_SIN_BARRA:
			var pantalla: PantallaDeConfiguraciones = _montar(tamano, CONFIGURACIONES)
			pantalla.preparar(_preferencias())
			pantalla.abrir()
			await _asentar()
			fallas.append_array(_filas_sin_entrar(pantalla, tamano))
	assert_array(fallas).is_empty()


## Cuántas columnas ocupan las filas de Configuraciones: las posiciones distintas de su borde
## izquierdo.
func _columnas_de(pantalla: PantallaDeConfiguraciones) -> int:
	var izquierdos := {}
	for fila: Container in pantalla.filas():
		izquierdos[roundi(fila.get_global_rect().position.x)] = true
	return izquierdos.size()


func test_configuraciones_usa_las_columnas_en_que_las_filas_reales_entran() -> void:  # AC-CFG-083
	var fallas: Array[String] = []
	for tamano: Vector2i in CON_Y_SIN_BARRA:
		var pantalla: PantallaDeConfiguraciones = _montar(tamano, CONFIGURACIONES)
		pantalla.preparar(_preferencias())
		pantalla.abrir()
		await _asentar()
		var columnas := _columnas_de(pantalla)
		if (
			columnas < LienzoDelTelefono.COLUMNAS_MINIMAS
			or columnas > LienzoDelTelefono.COLUMNAS_MAXIMAS
		):
			fallas.append("%s usa %d columnas" % [tamano, columnas])
	var chico: PantallaDeConfiguraciones = _montar(CHICO, CONFIGURACIONES)
	chico.preparar(_preferencias())
	chico.abrir()
	await _asentar()
	if _columnas_de(chico) != 1:
		fallas.append("%s usa %d columnas" % [CHICO, _columnas_de(chico)])
	var lista: ScrollContainer = chico.get_node("Fondo/Panel/Desplazador")
	var volver := (chico.get_node("Fondo/Panel/Volver") as Control).get_global_rect()
	if lista.get_global_rect().intersects(volver):
		fallas.append("%s la lista llega a Volver" % CHICO)
	for fila: Container in chico.filas():
		var nombre := (fila.get_child(0) as Control).get_global_rect()
		for control: Control in fila.find_children("*", "BaseButton", false, false):
			if control.get_global_rect().position.y < nombre.end.y - TOLERANCIA:
				fallas.append("%s un control queda al lado de su nombre" % CHICO)
	assert_array(fallas).is_empty()


## Lo que de las filas queda fuera de la lista, bajo el dedo, fuera del área segura o sobre Volver.
func _filas_sin_entrar(pantalla: PantallaDeConfiguraciones, tamano: Vector2i) -> Array[String]:
	var fallas: Array[String] = []
	var lista: ScrollContainer = pantalla.get_node("Fondo/Panel/Desplazador")
	var volver := (pantalla.get_node("Fondo/Panel/Volver") as Control).get_global_rect()
	var visible := lista.get_global_rect()
	var segura := Telefono.area(tamano)
	for fila: Container in pantalla.filas():
		var tocados := fila.find_children("*", "BaseButton", true, false)
		tocados.append_array(fila.find_children("*", "Range", true, false))
		for nodo: Node in tocados:
			var caja := (nodo as Control).get_global_rect()
			if not visible.grow(TOLERANCIA).encloses(caja):
				fallas.append("%s un control queda fuera de la lista: %s" % [tamano, caja])
			# La lista recorta en píxeles enteros: el borde de un píxel de la derecha se perdería.
			if caja.end.x > floorf(visible.end.x) + 0.01:
				fallas.append("%s un control pierde su borde derecho: %s" % [tamano, caja])
			if minf(caja.size.x, caja.size.y) < DEDO - TOLERANCIA:
				fallas.append("%s un control mide %s" % [tamano, caja.size])
			if not segura.grow(TOLERANCIA).encloses(caja):
				fallas.append("%s un control sale del área segura" % tamano)
			if caja.intersects(volver):
				fallas.append("%s un control pisa Volver" % tamano)
	var barra := lista.get_v_scroll_bar()
	if barra.max_value - barra.page > TOLERANCIA:
		fallas.append("%s la lista todavía se desplaza" % tamano)
	fallas.append_array(_alineacion_de_columnas(pantalla, tamano))
	return fallas


## En columnas, cada columna alinea el arranque de sus controles y todas las barras tienen el mismo
## ancho; entre columnas hay más aire que entre los controles de una misma fila.
func _alineacion_de_columnas(
	pantalla: PantallaDeConfiguraciones, tamano: Vector2i
) -> Array[String]:
	var fallas: Array[String] = []
	var por_columna: Dictionary = {}
	var anchos_de_barra: Array[float] = []
	for fila: Container in pantalla.filas():
		var col := roundi(fila.get_global_rect().position.x)
		if not por_columna.has(col):
			por_columna[col] = []
		por_columna[col].append(fila)
		for barra: Node in fila.find_children("*", "Range", false, false):
			anchos_de_barra.append((barra as Control).get_global_rect().size.x)
	for col: int in por_columna:
		var inicio := -1.0
		for fila: Container in por_columna[col]:
			var primer_control := (fila.get_child(1) as Control).get_global_rect().position.x
			if inicio < 0.0:
				inicio = primer_control
			elif absf(primer_control - inicio) > TOLERANCIA:
				fallas.append(
					(
						"%s controles desalineados en la columna: %.1f vs %.1f"
						% [tamano, primer_control, inicio]
					)
				)
	if anchos_de_barra.size() >= 2:
		var referencia := anchos_de_barra[0]
		for ancho: float in anchos_de_barra:
			if absf(ancho - referencia) > TOLERANCIA * 2.0:
				fallas.append(
					"%s barras con distinto ancho: %.1f vs %.1f" % [tamano, ancho, referencia]
				)
	return fallas


func test_el_menu_principal_entra_en_su_marco_con_aire_y_botones_tocables() -> void:  # AC-SAV-060
	var fallas: Array[String] = []
	var vista := Telefono.vista(self, CON_Y_SIN_BARRA[0])
	auto_free(vista)
	var menu: Control = load(MENU).instantiate()
	(menu.get("_guardado") as Guardado).ruta = _ruta
	menu.set("_menu_de_la_web", true)
	vista.add_child(menu)
	for con_area_segura: bool in [true, false]:
		if not con_area_segura:
			AreaSegura.olvidar()
		for tamano: Vector2i in CON_Y_SIN_BARRA:
			vista.size = tamano
			await _asentar()
			var arriba := (menu.get_node("Marco/BarraSuperior") as Control).get_global_rect()
			var abajo := (menu.get_node("Marco/BarraInferior") as Control).get_global_rect()
			var botones: Array[Button] = []
			for nodo: Node in menu.get_node("Marco").find_children("*", "Button", true, false):
				var boton := nodo as Button
				if boton.is_visible_in_tree():
					botones.append(boton)
			for i: int in botones.size():
				var caja := botones[i].get_global_rect()
				if minf(caja.size.x, caja.size.y) < DEDO - TOLERANCIA:
					fallas.append("%s botón mide %s" % [tamano, caja.size])
				if caja.position.y <= arriba.end.y + TOLERANCIA:
					fallas.append(
						(
							"%s un botón toca o cruza la barra superior: %.1f <= %.1f"
							% [tamano, caja.position.y, arriba.end.y]
						)
					)
				if caja.end.y >= abajo.position.y - TOLERANCIA:
					fallas.append(
						(
							"%s un botón toca o cruza la barra inferior: %.1f >= %.1f"
							% [tamano, caja.end.y, abajo.position.y]
						)
					)
				for j: int in range(i + 1, botones.size()):
					var otra := botones[j].get_global_rect()
					if caja.grow(1.0).intersects(otra):
						fallas.append("%s dos botones se tocan o superponen" % tamano)
	assert_array(fallas).is_empty()


func test_la_pantalla_de_carga_entra_entera_sin_cortarse_ni_pisarse() -> void:  # AC-SAV-060
	var fallas: Array[String] = []
	for con_area_segura: bool in [true, false]:
		if not con_area_segura:
			AreaSegura.olvidar()
		for tamano: Vector2i in CON_Y_SIN_BARRA:
			var carga: PantallaDeCarga = _montar(tamano, CARGA)
			carga.mostrar()
			carga.pintar(0.5)
			carga.contar_lectura(0.5)
			await _asentar()
			var segura := Telefono.area(tamano).grow(TOLERANCIA)
			var arriba := (carga.get_node("Marco/BarraSuperior") as Control).get_global_rect()
			var abajo := (carga.get_node("Marco/BarraInferior") as Control).get_global_rect()
			var marca := (carga.get_node("Marco/Marca") as Control).get_global_rect()
			var centro := (carga.get_node("Marco/Centro") as Control).get_global_rect()
			for ruta_nodo: String in [
				"Marco/BarraSuperior",
				"Marco/BarraInferior",
				"Marco/PuntosIzquierda",
				"Marco/PuntosDerecha",
				"Marco/Marca",
				"Marco/Centro/Borde",
				"Marco/Centro/Texto",
				"Marco/Centro/Detalle",
			]:
				var caja := (carga.get_node(ruta_nodo) as Control).get_global_rect()
				if not segura.encloses(caja):
					fallas.append(
						"%s %s sale del área segura: %s en %s" % [tamano, ruta_nodo, caja, segura]
					)
			if marca.position.y < arriba.end.y - TOLERANCIA:
				fallas.append("%s la marca pisa la barra superior" % tamano)
			if centro.position.y < marca.end.y - TOLERANCIA:
				fallas.append("%s el progreso pisa la marca" % tamano)
			if centro.end.y > abajo.position.y + TOLERANCIA:
				fallas.append("%s el progreso pisa la barra inferior" % tamano)
	assert_array(fallas).is_empty()


func test_las_instrucciones_usan_todo_el_alto_y_el_retrato_llena_su_columna() -> void:  # AC-SHF-162
	var fallas: Array[String] = []
	for tamano: Vector2i in CON_Y_SIN_BARRA:
		var ahora: Array[int] = [0]
		var pantalla := _instrucciones(tamano, ahora)
		pantalla.mostrar(
			InstruccionesDelJefe.de_la_jornada(GUION.mensajes, ReglasDeLaPartida.PRIMERA_JORNADA)
		)
		_avanzar_el_reloj(pantalla, ahora, 1000000)
		pantalla.call("_al_avanzar")
		_avanzar_el_reloj(pantalla, ahora, 1000000)
		await await_idle_frame()
		var escala := LienzoDelTelefono.escala_en(Vector2(tamano))
		var segura := Telefono.area(tamano)
		var aire := LienzoDelTelefono.AIRE * escala
		var columna := LienzoDelTelefono.ANCHO_DE_LA_BARRA_LATERAL * escala
		var bloque := Rect2()
		for nombre: String in ["_recuadro", "_botones"]:
			var caja := (pantalla.get(nombre) as Control).get_global_rect()
			bloque = bloque.merge(caja) if bloque.has_area() else caja
		if absf(bloque.position.y - segura.position.y - aire) > TOLERANCIA:
			fallas.append(
				"%s arriba queda %.1f libres" % [tamano, bloque.position.y - segura.position.y]
			)
		if absf(segura.end.y - bloque.end.y - aire) > TOLERANCIA:
			fallas.append("%s abajo queda %.1f libres" % [tamano, segura.end.y - bloque.end.y])
		var retrato := (pantalla.get("_retrato") as Control).get_global_rect()
		var nombre := (pantalla.get("_pie") as Control).get_global_rect()
		if retrato.size.x > columna + TOLERANCIA:
			fallas.append("%s el retrato se pasa de su columna: %.1f" % [tamano, retrato.size.x])
		if retrato.end.y > nombre.position.y + TOLERANCIA:
			fallas.append("%s el retrato pisa el nombre" % tamano)
		var llena_el_ancho := absf(retrato.size.x - columna) <= TOLERANCIA
		var separacion := LienzoDelTelefono.SEPARACION * escala
		var llena_el_alto := nombre.position.y - retrato.end.y <= separacion + TOLERANCIA
		if not (llena_el_ancho or llena_el_alto):
			fallas.append("%s el retrato mide %s y deja lugar" % [tamano, retrato.size])
	assert_array(fallas).is_empty()


func _recorrer_los_pasos(tamano: Vector2i, jornada: int, por_paso: Callable) -> void:
	var ahora: Array[int] = [0]
	var pantalla := _instrucciones(tamano, ahora)
	pantalla.mostrar(InstruccionesDelJefe.de_la_jornada(GUION.mensajes, jornada))
	var pasos: Array = pantalla.get("_pasos")
	for paso: int in pasos.size():
		_avanzar_el_reloj(pantalla, ahora, 1000000)
		await await_idle_frame()
		por_paso.call(pantalla, pasos[paso])
		if paso + 1 < pasos.size():
			pantalla.call("_al_avanzar")


func test_nada_de_las_instrucciones_queda_bajo_el_boton_de_pausa() -> void:  # AC-SHF-163
	var fallas: Array[String] = []
	for tamano: Vector2i in CON_Y_SIN_BARRA:
		var pausa := ControlesTactiles.zona_de_la_salida(Vector2(tamano))
		await _recorrer_los_pasos(
			tamano,
			ReglasDeLaPartida.PRIMERA_JORNADA,
			func(pantalla: PantallaDeInstrucciones, _paso: Variant) -> void:
				for nombre: String in [
					"_retrato", "_contador", "_pie", "_progreso", "_recuadro", "_botones"
				]:
					var caja := (pantalla.get(nombre) as Control).get_global_rect()
					if caja.intersects(pausa):
						fallas.append("%s %s tapa el botón de pausa" % [tamano, nombre])
		)
	assert_array(fallas).is_empty()


func test_la_foto_de_cada_paso_entra_entera_con_su_proporcion() -> void:  # AC-SHF-164
	var fallas: Array[String] = []
	# Un contador en un arreglo: una lambda copia los números pero comparte los arreglos.
	var fotos_vistas: Array[int] = [0]
	for tamano: Vector2i in CON_Y_SIN_BARRA:
		for jornada: int in range(1, ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA + 1):
			await _recorrer_los_pasos(
				tamano,
				jornada,
				func(pantalla: PantallaDeInstrucciones, paso: Variant) -> void:
					fotos_vistas[0] += _fallas_de_las_fotos(pantalla, paso, tamano, fallas)
			)
	assert_int(fotos_vistas[0]).is_greater(0)
	assert_array(fallas).is_empty()


## Mide las fotos de un paso contra la ventana de lectura. Devuelve cuántas midió.
func _fallas_de_las_fotos(
	pantalla: PantallaDeInstrucciones, paso: Variant, tamano: Vector2i, fallas: Array[String]
) -> int:
	var ventana := (pantalla.get("_recuadro") as Control).get_global_rect()
	var contenido: Control = pantalla.get("_contenido")
	var textos: Array[Rect2] = []
	for texto: Node in contenido.find_children("*", "RichTextLabel", false, false):
		textos.append((texto as Control).get_global_rect())
	var medidas := 0
	for mensaje: Mensaje in paso.fotos:
		for imagen: TextureRect in contenido.find_children("*", "TextureRect", false, false):
			if imagen.texture != mensaje.foto:
				continue
			medidas += 1
			var caja := imagen.get_global_rect()
			var proporcion := float(mensaje.foto.get_width()) / mensaje.foto.get_height()
			if absf(caja.size.x / caja.size.y - proporcion) > 0.02:
				fallas.append("%s una foto pierde su proporción: %s" % [tamano, caja.size])
			if caja.size.y > ventana.size.y + TOLERANCIA:
				fallas.append("%s una foto mide más que la ventana: %s" % [tamano, caja.size])
			for texto: Rect2 in textos:
				if caja.intersects(texto):
					fallas.append("%s una foto pisa un texto" % tamano)
		if medidas == 1:
			# La primera se ve sin desplazar.
			for imagen: TextureRect in contenido.find_children("*", "TextureRect", false, false):
				if (
					imagen.texture == mensaje.foto
					and not ventana.grow(TOLERANCIA).encloses(imagen.get_global_rect())
				):
					fallas.append("%s la foto no entra en la ventana sin desplazar" % tamano)
	return medidas


func test_la_nota_de_cada_paso_se_lee_entera_sin_desplazar() -> void:  # AC-SHF-165
	var fallas: Array[String] = []
	var notas_vistas: Array[int] = [0]
	for tamano: Vector2i in CON_Y_SIN_BARRA:
		await _recorrer_los_pasos(
			tamano,
			ReglasDeLaPartida.PRIMERA_JORNADA,
			func(pantalla: PantallaDeInstrucciones, paso: Variant) -> void:
				if paso.fotos.is_empty():
					return
				var ventana: Control = pantalla.get("_recuadro")
				var util := ventana.get_global_rect()
				util.size.y -= (
					ventana.get("alto_del_fundido") * ventana.get_global_transform().get_scale().y
				)
				var nota: String = pantalla.get("_nota_del_celular")
				for texto: RichTextLabel in pantalla.get("_contenido").find_children(
					"*", "RichTextLabel", false, false
				):
					if not texto.text.contains(nota):
						continue
					notas_vistas[0] += 1
					if _foto_en_su_minimo(pantalla):
						continue
					if not util.grow(TOLERANCIA).encloses(texto.get_global_rect()):
						fallas.append(
							(
								"%s la nota queda cortada: %s en %s"
								% [tamano, texto.get_global_rect(), util]
							)
						)
		)
	assert_int(notas_vistas[0]).is_greater(0)
	assert_array(fallas).is_empty()


## Un texto que no entra ni con la foto en su ancho mínimo se desplaza: no hay más que ceder.
func _foto_en_su_minimo(pantalla: PantallaDeInstrucciones) -> bool:
	var contenido: Control = pantalla.get("_contenido")
	var minimo := (
		contenido.size.x
		* PantallaDeInstrucciones.FRACCION_MINIMA_DE_LAS_FOTOS
		* contenido.get_global_transform().get_scale().x
	)
	for imagen: TextureRect in contenido.find_children("*", "TextureRect", false, false):
		if imagen.get_global_rect().size.x <= minimo + TOLERANCIA:
			return true
	return false
