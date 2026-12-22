## Aplicar las preferencias no recorre el árbol cuando lo que cambió no lo necesita: en el celular,
## recorrerlo entero congela el menú. Un control que cuenta sus lecturas de `get_property_list()`
## delata la letra; su `modulate`, el brillo.
##
## El tema es de todo el proceso: cada caso lo deja en su defecto al terminar.
extends GdUnitTestSuite

const C := Preferencias.Campo
const TEMA := preload("res://assets/ui/manada/tema.tres")
const MARCA := Color(0.3, 0.6, 0.9, 0.5)


## Una etiqueta del tema que cuenta cuántas veces se le lee la lista de propiedades.
class ControlContado:
	extends Label
	var lecturas: int = 0

	func _get_property_list() -> Array[Dictionary]:
		lecturas += 1
		return []


var _ajuste: AjusteDePreferencias


func before_test() -> void:
	_ajuste = auto_free(AjusteDePreferencias.new())
	_ajuste.archivo.ruta = create_temp_dir("recorrido").path_join("preferencias.datos")
	add_child(_ajuste)
	_ajuste.aplicar(Preferencias.new())


func after_test() -> void:
	_ajuste.aplicar(Preferencias.new())


func _con(campo: Preferencias.Campo, valor: float) -> Preferencias:
	var preferencias := Preferencias.new()
	preferencias.poner(campo, valor)
	return preferencias


## Un control del tema ya en el árbol, con su brillo marcado y sin lecturas.
func _control_marcado() -> ControlContado:
	var control: ControlContado = auto_free(ControlContado.new())
	control.theme = TEMA
	add_child(control)
	control.modulate = MARCA
	control.lecturas = 0
	return control


func test_volver_sin_cambios_de_brillo_ni_de_letra_no_toca_ningun_control() -> void:
	var control := _control_marcado()
	_ajuste.cambiar(Preferencias.new())
	assert_int(control.lecturas).is_zero()
	assert_that(control.modulate).is_equal(MARCA)


func test_mover_un_volumen_o_cambiar_el_modo_de_entrada_no_recorre_el_arbol() -> void:
	var control := _control_marcado()
	var preferencias := _con(C.EFECTOS, 40.0)
	preferencias.poner_modo_de_entrada(ModoDeEntrada.Modo.TACTIL)
	_ajuste.previsualizar(preferencias)
	_ajuste.cambiar(preferencias)
	assert_int(control.lecturas).is_zero()
	assert_that(control.modulate).is_equal(MARCA)


func test_cambiar_un_control_no_recorre_el_arbol() -> void:
	var control := _control_marcado()
	var asignacion := AsignacionDeControles.new()
	asignacion.asignar(
		AsignacionDeControles.EXAMINAR,
		AsignacionDeControles.RANURA_SECUNDARIA,
		AsignacionDeControles.TipoDeEntrada.TECLA,
		KEY_F
	)
	var preferencias := Preferencias.new()
	preferencias.poner_controles(asignacion)
	_ajuste.previsualizar(preferencias)
	_ajuste.cambiar(preferencias)
	assert_int(control.lecturas).is_zero()
	assert_that(control.modulate).is_equal(MARCA)


func test_la_primera_aplicacion_recorre_aunque_sean_las_de_fabrica() -> void:
	var control := _control_marcado()
	var primero: AjusteDePreferencias = auto_free(AjusteDePreferencias.new())
	add_child(primero)
	primero.aplicar(Preferencias.new())
	var conectado := control.theme_changed.get_connections().any(
		func(conn: Dictionary) -> bool:
			return (conn["callable"] as Callable).get_object() == primero
	)
	assert_bool(conectado).is_true()
	assert_int(control.lecturas).is_zero()
	assert_float(control.modulate.r).is_equal_approx(1.0, 1e-5)
	assert_float(control.modulate.a).is_equal_approx(MARCA.a, 1e-5)


func test_cambiar_solo_el_brillo_actualiza_interfaz_y_local_sin_leer() -> void:  # AC-CFG-007
	var control := _control_marcado()
	var entorno: WorldEnvironment = auto_free(WorldEnvironment.new())
	entorno.environment = Environment.new()
	entorno.environment.adjustment_enabled = true
	entorno.environment.adjustment_brightness = 0.92
	add_child(entorno)
	control.lecturas = 0
	_ajuste.previsualizar(_con(C.BRILLO, 50.0))
	assert_int(control.lecturas).is_zero()
	assert_float(control.modulate.r).is_equal_approx(0.5, 1e-5)
	assert_float(control.modulate.a).is_equal_approx(MARCA.a, 1e-5)
	assert_float(entorno.environment.adjustment_brightness).is_equal_approx(0.46, 1e-5)
	_ajuste.cambiar(_con(C.BRILLO, 50.0))
	assert_float(entorno.environment.adjustment_brightness).is_equal_approx(0.46, 1e-5)
	assert_int(control.lecturas).is_zero()


func test_cambiar_solo_la_letra_escala_los_tamanos_propios_y_deja_el_brillo() -> void:  # AC-CFG-008
	var control := _control_marcado()
	control.add_theme_font_size_override("font_size", 44)
	control.lecturas = 0
	_ajuste.cambiar(_con(C.TEXTOS, 1.5))
	assert_int(control.get_theme_font_size("font_size")).is_equal(66)
	assert_that(control.modulate).is_equal(MARCA)


func test_escalar_la_letra_avisa_una_vez_y_sin_leer_propiedades() -> void:  # AC-CFG-008
	var control := _control_marcado()
	control.add_theme_font_size_override(&"font_size", 44)
	var texto: RichTextLabel = auto_free(RichTextLabel.new())
	texto.theme = TEMA
	texto.add_theme_font_size_override(&"normal_font_size", 30)
	add_child(texto)
	control.lecturas = 0
	var avisos: Array[int] = [0]
	var contar := func() -> void: avisos[0] += 1
	TEMA.changed.connect(contar)
	_ajuste.cambiar(_con(C.TEXTOS, 1.5))
	var avisos_al_escalar := avisos[0]
	var tamano_control := control.get_theme_font_size(&"font_size")
	var tamano_texto := texto.get_theme_font_size(&"normal_font_size")
	# Un tamaño propio cambiado mientras la escala está activa se escala desde el nuevo valor.
	control.add_theme_font_size_override(&"font_size", 20)
	var tamano_actualizado := control.get_theme_font_size(&"font_size")
	avisos[0] = 0
	_ajuste.cambiar(Preferencias.new())
	TEMA.changed.disconnect(contar)
	assert_int(avisos_al_escalar).is_equal(1)
	assert_int(tamano_control).is_equal(66)
	assert_int(tamano_texto).is_equal(45)
	assert_int(tamano_actualizado).is_equal(30)
	assert_int(avisos[0]).is_equal(1)
	assert_int(control.lecturas).is_zero()
	assert_int(control.get_theme_font_size(&"font_size")).is_equal(20)
	assert_int(texto.get_theme_font_size(&"normal_font_size")).is_equal(30)


func test_volver_despues_de_previsualizar_escala_la_letra_pendiente() -> void:  # AC-CFG-008
	var control := _control_marcado()
	control.add_theme_font_size_override("font_size", 44)
	control.lecturas = 0
	var elegidas := _con(C.TEXTOS, 1.5)
	_ajuste.previsualizar(elegidas)
	assert_int(control.get_theme_font_size("font_size")).is_equal(44)
	assert_int(control.lecturas).is_zero()
	_ajuste.cambiar(elegidas)
	assert_int(control.get_theme_font_size("font_size")).is_equal(66)


func test_volver_despues_de_previsualizar_sin_cambiar_la_letra_no_recorre() -> void:
	var control := _control_marcado()
	var elegidas := _con(C.BRILLO, 70.0)
	_ajuste.previsualizar(elegidas)
	control.lecturas = 0
	control.modulate = MARCA
	_ajuste.cambiar(elegidas)
	assert_int(control.lecturas).is_zero()
	assert_that(control.modulate).is_equal(MARCA)


func test_lo_que_entra_despues_de_un_volver_sin_cambios_toma_brillo_y_letra() -> void:  # AC-CFG-007
	_ajuste.cambiar(_con(C.BRILLO, 50.0))
	_ajuste.cambiar(_con(C.BRILLO, 50.0))
	var control: ControlContado = auto_free(ControlContado.new())
	control.theme = TEMA
	control.add_theme_font_size_override("font_size", 20)
	add_child(control)
	assert_float(control.modulate.r).is_equal_approx(0.5, 1e-5)
	assert_int(control.get_theme_font_size("font_size")).is_equal(20)
	_ajuste.cambiar(Preferencias.new())
	assert_float(control.modulate.r).is_equal_approx(1.0, 1e-5)
