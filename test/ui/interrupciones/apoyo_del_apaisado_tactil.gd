## Lo que comparten las suites del diseño táctil en un teléfono apaisado (844×390) y en una tablet
## (1180×820): las pantallas montadas en una vista con el área segura de un iPhone, el modo táctil
## puesto y los gestos con el dedo.
extends GdUnitTestSuite

const Telefono := preload("res://test/area_segura_del_telefono.gd")
const M := ModoDeEntrada.Modo
const C := Preferencias.Campo
const D := DibujoDeDispositivo.Dispositivo
const PAUSA := "res://src/ui/interrupciones/menu_de_pausa.tscn"
const CONFIGURACIONES := "res://src/ui/interrupciones/pantalla_de_configuraciones.tscn"
const LOGROS := "res://src/ui/interrupciones/pantalla_de_logros.tscn"
const CUENTA := "res://src/ui/interrupciones/pantalla_de_cuenta.tscn"
const CONTROLES := "res://src/ui/interrupciones/pantalla_de_controles.tscn"
const CARGA := "res://src/ui/interrupciones/pantalla_de_carga.tscn"
const MENU := "res://src/escenas/menu_de_inicio.tscn"
const INSTRUCCIONES := "res://src/ui/interrupciones/pantalla_de_instrucciones.tscn"
const PERSIANA := "res://src/ui/interrupciones/persiana_de_la_noche.tscn"
const EPILOGO := "res://src/ui/interrupciones/pantalla_de_epilogo.tscn"
const FINAL := "res://src/ui/interrupciones/pantalla_de_final.tscn"
const HIPOTESIS := "res://src/ui/interrupciones/pantalla_de_hipotesis.tscn"
const GUION := preload("res://src/dominio/investigacion/conversacion_con_el_jefe.tres")
const APAISADO := Vector2i(844, 390)
const TABLET := Vector2i(1180, 820)
## Un teléfono apaisado con la barra del navegador: su lado corto mide 340 puntos.
const CON_BARRA := Vector2i(915, 340)
## Un teléfono apaisado en Chrome Custom Tab: 863×308 puntos.
const APAISADO_BAJO := Vector2i(863, 308)
const TAMANOS: Array[Vector2i] = [APAISADO_BAJO, APAISADO, TABLET, CON_BARRA]
const ESCRITORIO := Vector2i(1920, 1080)
## El lado mínimo de lo que se toca y la letra mínima de lo que se lee, en puntos.
const DEDO := 44.0
const LETRA := 16.0
const TOLERANCIA := 0.5
const FINALES: Array[FinalConPantalla.Cual] = [
	FinalConPantalla.Cual.DESPEDIDO,
	FinalConPantalla.Cual.EMPLEADO_ESTRESADO,
	FinalConPantalla.Cual.LOCURA_PARANOICA,
	FinalConPantalla.Cual.JEFE_SABOTEADOR,
	FinalConPantalla.Cual.JEFE_INCOMPETENTE,
]

var _detector: DetectorDeModoDeEntrada
var _ruta: String
var _avisos: int = 0


func before_test() -> void:
	DetectorDeModoDeEntrada.olvidar()
	_detector = auto_free(DetectorDeModoDeEntrada.new())
	add_child(_detector)
	_detector.preferir(M.TACTIL)
	# Las pantallas que cargan las preferencias del disco las vuelven a aplicar.
	ArchivoDePreferencias.new().escribir(_preferencias())
	Telefono.simular()
	_ruta = create_temp_dir("diseno_tactil_apaisado").path_join("partida.guardado")
	_avisos = 0


func after_test() -> void:
	LienzoDelTelefono.restaurar_el_borde()
	Input.emulate_touch_from_mouse = false
	ArchivoDePreferencias.new().escribir(Preferencias.new())
	DetectorDeModoDeEntrada.olvidar()
	AreaSegura.olvidar()
	await await_idle_frame()


func _preferencias() -> Preferencias:
	var preferencias := Preferencias.new()
	preferencias.poner_modo_de_entrada(M.TACTIL)
	return preferencias


func _montar(tamano: Vector2i, escena: String) -> Node:
	var pantalla: Node = load(escena).instantiate()
	auto_free(Telefono.vista(self, tamano)).add_child(pantalla)
	return pantalla


func _asentar() -> void:
	for _cuadro: int in 4:
		await get_tree().process_frame


func _arrastrar(pantalla: Node, desde: Vector2, hasta: Vector2) -> void:
	var ventana := pantalla.get_viewport()
	var apretar := InputEventMouseButton.new()
	apretar.button_index = MOUSE_BUTTON_LEFT
	apretar.button_mask = MOUSE_BUTTON_MASK_LEFT
	apretar.pressed = true
	await _puntero(ventana, apretar, desde)
	var antes := desde
	for paso: int in range(1, 11):
		var ahora := desde.lerp(hasta, paso / 10.0)
		var mover := InputEventMouseMotion.new()
		mover.button_mask = MOUSE_BUTTON_MASK_LEFT
		mover.relative = ahora - antes
		await _puntero(ventana, mover, ahora)
		antes = ahora
	var soltar := InputEventMouseButton.new()
	soltar.button_index = MOUSE_BUTTON_LEFT
	await _puntero(ventana, soltar, hasta)


func _puntero(ventana: Viewport, evento: InputEventMouse, donde: Vector2) -> void:
	evento.position = donde
	evento.global_position = donde
	ventana.push_input(evento, true)
	await get_tree().process_frame


func _instrucciones(tamano: Vector2i, ahora: Array[int]) -> PantallaDeInstrucciones:
	var pantalla: PantallaDeInstrucciones = _montar(tamano, INSTRUCCIONES)
	pantalla.set("_ahora", func() -> int: return ahora[0])
	return pantalla


func _avanzar_el_reloj(pantalla: Node, ahora: Array[int], microsegundos: int) -> void:
	var hasta := ahora[0] + microsegundos
	while ahora[0] < hasta:
		ahora[0] = mini(ahora[0] + 10000, hasta)
		pantalla.call("_process", 0.0)


func _deslizar(vista: Viewport, punto: Vector2, recorrido: Vector2) -> void:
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
