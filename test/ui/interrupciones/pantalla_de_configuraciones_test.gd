## La pantalla de configuraciones: ocho filas, cada gesto que cambia un valor lo avisa una vez, y
## con la letra al máximo nada se sale del lienzo.
extends GdUnitTestSuite

const ESCENA := "res://src/ui/interrupciones/pantalla_de_configuraciones.tscn"
const C := Preferencias.Campo
const FILAS: Array[String] = [
	"EFECTOS", "MÚSICA", "BRILLO", "SENSIBILIDAD", "TEXTOS", "LENGUAJE", "CONTROLES", "ENTRADA"
]

var _avisos: Array[Preferencias] = []
var _avisos_de_controles: Array[Preferencias] = []
var _cierres: int = 0


func before_test() -> void:
	_avisos = []
	_avisos_de_controles = []
	_cierres = 0


func after_test() -> void:
	get_tree().paused = false
	var ajuste: AjusteDePreferencias = auto_free(AjusteDePreferencias.new())
	add_child(ajuste)
	ajuste.aplicar(Preferencias.new())


func _pantalla(preferencias: Preferencias = Preferencias.new()) -> PantallaDeConfiguraciones:
	var pantalla: PantallaDeConfiguraciones = auto_free(load(ESCENA).instantiate())
	add_child(pantalla)
	pantalla.preparar(preferencias)
	pantalla.preferencias_cambiadas.connect(func(p: Preferencias) -> void: _avisos.append(p))
	pantalla.controles_cambiados.connect(
		func(p: Preferencias) -> void: _avisos_de_controles.append(p)
	)
	pantalla.cerrada.connect(func() -> void: _cierres += 1)
	pantalla.abrir()
	return pantalla


func _fila(pantalla: PantallaDeConfiguraciones, indice: int) -> HBoxContainer:
	return pantalla.filas()[indice]


func _boton(
	pantalla: PantallaDeConfiguraciones, campo: Preferencias.Campo, texto: String
) -> Button:
	for boton: Button in _fila(pantalla, Preferencias.CAMPOS.find(campo)).find_children(
		"*", "Button", false, false
	):
		if boton.text == texto:
			return boton
	return null


func _barra(pantalla: PantallaDeConfiguraciones, campo: Preferencias.Campo) -> HSlider:
	return (
		_fila(pantalla, Preferencias.CAMPOS.find(campo))
		. find_children("*", "HSlider", false, false)[0]
	)


func test_muestra_las_ocho_filas_en_orden_con_menos_barra_y_mas() -> void:  # AC-CFG-001
	var pantalla := _pantalla()
	var nombres: Array[String] = []
	for fila: HBoxContainer in pantalla.filas():
		nombres.append((fila.get_child(0) as Label).text)
	assert_array(nombres).is_equal(FILAS)
	for indice: int in range(5):
		var hijos := _fila(pantalla, indice).get_children()
		assert_int(hijos.size()).is_equal(4)
		assert_str((hijos[1] as Button).text).is_equal(PantallaDeConfiguraciones.TEXTO_DE_MENOS)
		assert_object(hijos[2] as HSlider).is_not_null()
		assert_str((hijos[3] as Button).text).is_equal(PantallaDeConfiguraciones.TEXTO_DE_MAS)
	var lenguaje := _fila(pantalla, 5).get_children()
	assert_int(lenguaje.size()).is_equal(4)
	assert_str((lenguaje[1] as Button).text).is_equal(PantallaDeConfiguraciones.TEXTO_ANTERIOR)
	assert_str((lenguaje[2] as Label).text).is_equal("ESPAÑOL")
	assert_str((lenguaje[3] as Button).text).is_equal(PantallaDeConfiguraciones.TEXTO_SIGUIENTE)
	# Con un solo idioma no hay a cuál pasar.
	assert_bool((lenguaje[1] as Button).disabled).is_true()
	assert_bool((lenguaje[3] as Button).disabled).is_true()
	var controles := _fila(pantalla, 6).get_children()
	assert_int(controles.size()).is_equal(2)
	assert_str((controles[1] as Button).text).is_equal(PantallaDeConfiguraciones.TEXTO_DE_AJUSTAR)
	var entrada := _fila(pantalla, 7).get_children()
	assert_int(entrada.size()).is_equal(4)
	assert_bool((entrada[1] as Button).disabled).is_false()
	assert_str((entrada[2] as Label).text).is_not_empty()
	assert_bool((entrada[3] as Button).disabled).is_false()


func test_las_flechas_de_entrada_recorren_los_modos_en_el_momento() -> void:  # AC-CFG-051
	var ajuste: AjusteDePreferencias = auto_free(AjusteDePreferencias.new())
	add_child(ajuste)
	var pantalla := _pantalla()
	pantalla.preferencias_cambiadas.connect(ajuste.previsualizar)
	var fila := _fila(pantalla, 7)
	var anterior := fila.get_child(1) as Button
	var siguiente := fila.get_child(3) as Button
	var valor := fila.get_child(2) as Label
	var textos: Array[String] = [valor.text]
	for paso: Array in [
		[siguiente, ModoDeEntrada.Modo.TACTIL],
		[siguiente, ModoDeEntrada.Modo.TECLADO_Y_MOUSE],
		[siguiente, ModoDeEntrada.Modo.AUTOMATICO],
		[anterior, ModoDeEntrada.Modo.TECLADO_Y_MOUSE],
		[anterior, ModoDeEntrada.Modo.TACTIL],
	]:
		(paso[0] as Button).pressed.emit()
		var modo: ModoDeEntrada.Modo = paso[1]
		assert_int(_avisos[-1].modo_de_entrada()).is_equal(modo)
		assert_int(ArchivoDePreferencias.new().cargar().modo_de_entrada()).is_equal(modo)
		assert_bool(DetectorDeModoDeEntrada.tactil_activo()).is_equal(
			modo == ModoDeEntrada.Modo.TACTIL
		)
		textos.append(valor.text)
	# Cada modo tiene su texto, y el mismo modo muestra el mismo.
	assert_str(textos[1]).is_not_equal(textos[0])
	assert_str(textos[2]).is_not_equal(textos[1])
	assert_str(textos[3]).is_equal(textos[0])
	assert_str(textos[4]).is_equal(textos[2])
	assert_str(textos[5]).is_equal(textos[1])


func test_mas_en_el_maximo_no_avisa_y_menos_si() -> void:  # AC-CFG-003
	var pantalla := _pantalla()
	_boton(pantalla, C.EFECTOS, PantallaDeConfiguraciones.TEXTO_DE_MAS).pressed.emit()
	assert_array(_avisos).is_empty()
	_boton(pantalla, C.EFECTOS, PantallaDeConfiguraciones.TEXTO_DE_MENOS).pressed.emit()
	assert_int(_avisos.size()).is_equal(1)
	assert_float(_avisos[0].valor(C.EFECTOS)).is_equal_approx(90.0, 1e-6)
	assert_float(_barra(pantalla, C.EFECTOS).value).is_equal_approx(90.0, 1e-6)


func test_arrastrar_el_brillo_cae_en_el_paso_y_avisa() -> void:  # AC-CFG-004
	var pantalla := _pantalla()
	_barra(pantalla, C.BRILLO).value = 123.0
	assert_int(_avisos.size()).is_equal(1)
	assert_float(_avisos[0].valor(C.BRILLO)).is_equal_approx(120.0, 1e-6)
	assert_float(_barra(pantalla, C.BRILLO).value).is_equal_approx(120.0, 1e-6)


func test_la_musica_cambia_con_la_pantalla_todavia_abierta() -> void:  # AC-CFG-009
	var pantalla := _pantalla()
	var ajuste: AjusteDePreferencias = auto_free(AjusteDePreferencias.new())
	add_child(ajuste)
	pantalla.preferencias_cambiadas.connect(ajuste.aplicar)
	_barra(pantalla, C.MUSICA).value = 50.0
	assert_bool(pantalla.visible).is_true()
	var bus := AudioServer.get_bus_index(EntradaSonora.BUS_DE_MUSICA)
	assert_float(AudioServer.get_bus_volume_db(bus)).is_equal_approx(-6.0206, 1e-3)


func test_cada_aviso_es_una_copia() -> void:
	var pantalla := _pantalla()
	_boton(pantalla, C.MUSICA, PantallaDeConfiguraciones.TEXTO_DE_MENOS).pressed.emit()
	_boton(pantalla, C.MUSICA, PantallaDeConfiguraciones.TEXTO_DE_MENOS).pressed.emit()
	assert_float(_avisos[0].valor(C.MUSICA)).is_equal_approx(90.0, 1e-6)
	assert_float(_avisos[1].valor(C.MUSICA)).is_equal_approx(80.0, 1e-6)


func test_abrir_muestra_los_valores_preparados() -> void:
	var preferencias := Preferencias.new()
	preferencias.poner(C.SENSIBILIDAD, 1.75)
	var pantalla := _pantalla(preferencias)
	assert_float(_barra(pantalla, C.SENSIBILIDAD).value).is_equal_approx(1.75, 1e-6)


func test_esc_la_cierra_y_avisa() -> void:  # AC-SAV-018
	var pantalla := _pantalla()
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	pantalla._unhandled_input(esc)
	assert_bool(pantalla.visible).is_false()
	assert_int(_cierres).is_equal(1)
	pantalla._unhandled_input(esc)
	assert_int(_cierres).is_equal(1)


func test_corre_tambien_con_el_arbol_en_pausa() -> void:
	assert_int(_pantalla().process_mode).is_equal(Node.PROCESS_MODE_ALWAYS)


func test_con_la_letra_al_maximo_nada_se_sale_del_lienzo() -> void:  # AC-CFG-008
	var ajuste: AjusteDePreferencias = auto_free(AjusteDePreferencias.new())
	add_child(ajuste)
	var grande := Preferencias.new()
	grande.poner(C.TEXTOS, 1.5)
	ajuste.aplicar(grande)
	var pantalla := _pantalla(grande)
	await get_tree().process_frame
	await get_tree().process_frame
	var marco := pantalla.marco()
	var lienzo := Rect2(Vector2.ZERO, LienzoDeManada.TAMANO_DEL_DISENO)
	var controles := marco.find_children("*", "Control", true, false)
	assert_array(controles).is_not_empty()
	for control: Control in controles:
		# La lista del desplegable es una ventana aparte, cerrada: no se dibuja en el lienzo.
		if not control.is_visible_in_tree():
			continue
		# Lo que se dibuja escalado ocupa su tamaño por su escala.
		var escala := (
			control.get_global_transform().get_scale() / marco.get_global_transform().get_scale()
		)
		var rect := Rect2(
			marco.get_global_transform().affine_inverse() * control.global_position,
			control.size * escala
		)
		(
			assert_bool(lienzo.encloses(rect))
			. override_failure_message("%s se sale: %s" % [control.name, rect])
			. is_true()
		)
		assert_bool(control.size.x + 0.5 >= control.get_combined_minimum_size().x).is_true()
		assert_bool(control.size.y + 0.5 >= control.get_combined_minimum_size().y).is_true()
	for disponible: Vector2 in [Vector2(1920, 1080), Vector2(1280, 720)]:
		LienzoDeManada.ajustar(marco, disponible)
		var escalado := Rect2(marco.position, LienzoDeManada.TAMANO_DEL_DISENO * marco.scale)
		assert_bool(Rect2(Vector2.ZERO, disponible).grow(0.5).encloses(escalado)).is_true()


func test_la_pantalla_usa_el_tema_y_no_declara_estilos() -> void:
	var texto := FileAccess.get_file_as_string(ESCENA)
	assert_str(texto).contains("res://assets/ui/manada/tema.tres")
	assert_str(texto).not_contains("theme_override_")


func _ajustar(pantalla: PantallaDeConfiguraciones) -> PantallaDeControles:
	var fila := _fila(pantalla, Preferencias.CAMPOS.size() + 1)
	(fila.get_child(1) as Button).pressed.emit()
	return pantalla.get_node("Controles")


func _tecla(codigo: int) -> InputEventKey:
	var tecla := InputEventKey.new()
	tecla.keycode = codigo as Key
	tecla.physical_keycode = codigo as Key
	tecla.pressed = true
	return tecla


func _esc() -> InputEventKey:
	return _tecla(KEY_ESCAPE)


func test_ajustar_abre_los_controles_y_esc_vuelve_a_configuraciones() -> void:  # AC-CFG-015
	var pantalla := _pantalla()
	var controles := _ajustar(pantalla)
	assert_bool(controles.visible).is_true()
	assert_bool(pantalla.marco().visible).is_false()
	pantalla._unhandled_input(_esc())
	assert_bool(controles.visible).is_false()
	assert_bool(pantalla.visible).is_true()
	assert_bool(pantalla.marco().visible).is_true()
	assert_int(_cierres).is_equal(0)


func test_cerrar_con_los_controles_abiertos_cierra_primero_los_controles() -> void:  # AC-CFG-015
	var pantalla := _pantalla()
	var controles := _ajustar(pantalla)
	pantalla.cerrar()
	assert_bool(controles.visible).is_false()
	assert_bool(pantalla.visible).is_true()
	pantalla.cerrar()
	assert_bool(pantalla.visible).is_false()
	assert_int(_cierres).is_equal(1)


func test_una_asignacion_avisa_por_su_propia_senal_y_viaja_al_cerrar() -> void:  # AC-CFG-022
	var confirmadas: Array[Preferencias] = []
	var pantalla := _pantalla()
	pantalla.preferencias_confirmadas.connect(func(p: Preferencias) -> void: confirmadas.append(p))
	var controles := _ajustar(pantalla)
	controles.elegir(AsignacionDeControles.EXAMINAR, 0)
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_F
	tecla.pressed = true
	assert_bool(controles.atender(tecla)).is_true()
	assert_array(_avisos).is_empty()
	assert_int(_avisos_de_controles.size()).is_equal(1)
	var examinar := _avisos_de_controles[0].controles().entrada(AsignacionDeControles.EXAMINAR, 0)
	assert_int(examinar["codigo"]).is_equal(KEY_F)
	pantalla.cerrar()
	pantalla.cerrar()
	assert_int(confirmadas.size()).is_equal(1)
	examinar = confirmadas[0].controles().entrada(AsignacionDeControles.EXAMINAR, 0)
	assert_int(examinar["codigo"]).is_equal(KEY_F)


func test_con_pausa_en_p_la_tecla_nueva_cierra_configuraciones_y_esc_no() -> void:  # AC-CFG-020
	var pantalla := _pantalla()
	var asignacion := AsignacionDeControles.new()
	asignacion.asignar(
		AsignacionDeControles.PAUSA, 0, AsignacionDeControles.TipoDeEntrada.TECLA, KEY_P
	)
	var preferencias := Preferencias.new()
	preferencias.poner_controles(asignacion)
	var ajuste: AjusteDePreferencias = auto_free(AjusteDePreferencias.new())
	add_child(ajuste)
	ajuste.aplicar(preferencias)
	pantalla._unhandled_input(_esc())
	assert_bool(pantalla.visible).is_true()
	assert_int(_cierres).is_equal(0)
	pantalla._unhandled_input(_tecla(KEY_P))
	assert_bool(pantalla.visible).is_false()
	assert_int(_cierres).is_equal(1)


func test_los_controles_desde_la_pausa_dejan_pausa_y_cursor_suelto() -> void:  # AC-CFG-015
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var pantalla := _pantalla()
	var controles := _ajustar(pantalla)
	assert_bool(controles.visible).is_true()
	assert_bool(controles.can_process()).is_true()
	assert_bool(get_tree().paused).is_true()
	assert_int(Input.mouse_mode).is_equal(Input.MOUSE_MODE_VISIBLE)
	pantalla._unhandled_input(_esc())
	assert_bool(controles.visible).is_false()
	assert_bool(pantalla.visible).is_true()
	assert_bool(get_tree().paused).is_true()
	assert_int(Input.mouse_mode).is_equal(Input.MOUSE_MODE_VISIBLE)


func test_el_foco_de_configuraciones_queda_puesto_y_no_se_dibuja() -> void:  # AC-CFG-028
	var pantalla := _pantalla()
	var foco := pantalla.get_viewport().gui_get_focus_owner()
	assert_object(foco).is_not_null()
	assert_bool(foco != null and pantalla.is_ancestor_of(foco) and foco.has_focus()).is_true()
	assert_bool(foco != null and foco.has_focus(true)).is_false()
