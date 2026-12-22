## Controles: una pestaña por dispositivo, TECLADO Y MOUSE, JOYSTICK y TÁCTIL.
##
## En TECLADO Y MOUSE cada acción tiene una celda PRINCIPAL y otra SECUNDARIA. Se elige una celda,
## y apretar una tecla o un botón del mouse se la asigna; SUPR vacía una secundaria. En JOYSTICK
## cada acción de botón tiene la celda de su botón, que se reasigna igual. Lo demás se muestra
## con la marca FIJO y no se elige. Cada entrada se dibuja con su glifo.
##
## Todo el texto va en el tamaño de Configuraciones, `GlifoDeEntrada.tamano_de_la_letra()`:
## nombres, cabeceras y teclas. Todas las teclas miden lo mismo, el ancho de la más ancha, un clic
## con su nombre, y arrancan en el borde izquierdo de su columna, igual que la cabecera; el
## recuadro del foco enmarca la tecla. Los renglones van pegados a la cabecera, con el mismo paso en
## las dos pestañas, y la lista se centra en el ancho, igual que las pestañas. El alto que sobra
## queda debajo.
##
## Abajo, a la izquierda de VOLVER, sólo se ve el mensaje de lo que pasa ahora: qué entrada espera
## la celda elegida, o el aviso de una asignación que no entró.
##
## TÁCTIL sólo informa: muestra `PaginaTactil` cuando el dispositivo soporta toques o con
## `?debug_entrada=1`; si no, queda apagada y muestra un aviso. En modo táctil es la de apertura.
##
## En vertical el marco llena el área segura del teléfono, con las medidas de Configuraciones, que
## se turna con ésta: el título arriba, la lista en el medio, y al pie, en la zona del pulgar, el
## mensaje, las pestañas y VOLVER. La lista se agranda para que su letra mida
## lo que la de Configuraciones, y cada renglón parte en dos lo que no le entra: el nombre arriba y
## sus teclas abajo. Lo que no entra se desplaza con el dedo.
##
## Sin un joystick conectado no se ve ningún botón de joystick: la pestaña JOYSTICK queda apagada y,
## elegida, avisa que hay que conectar uno. Conectarlo o desconectarlo con la pantalla abierta la
## actualiza.
##
## Dibuja lo que contesta `AsignacionDeControles` y avisa cada asignación que cambió algo. No
## escribe ni aplica nada: eso lo cablea quien la abre.
##
## Corre también con el árbol en pausa: se abre desde Configuraciones, que se abre desde la pausa.
## Mientras espera una entrada se come las teclas y los clics antes que nadie. Qué entrada cancela
## la espera lo contesta `AsignacionDeControles`: la de Pausa. Sin esperar, L1 y R1 pasan a la
## pestaña de al lado.
class_name PantallaDeControles
extends CanvasLayer

## Una vez por asignación que cambia una ranura, con una copia: quien la recibe puede guardarla.
signal controles_cambiados(asignacion: AsignacionDeControles)
signal cerrada

const TEXTO_DEL_TITULO := "/ CONTROLES:"
const TEXTO_DE_VOLVER := "VOLVER"
const TEXTO_DE_ESPERA := "¿QUÉ TECLA?"
const TEXTO_DE_ESPERA_DEL_JOYSTICK := "¿QUÉ BOTÓN?"
const TEXTO_DEL_TECLADO := "TECLADO Y MOUSE"
const TEXTO_DEL_JOYSTICK := "JOYSTICK"
const TEXTO_TACTIL := "TÁCTIL"
const TEXTO_DEL_JOYSTICK_CONECTADO := "● JOYSTICK CONECTADO"
const TEXTO_DE_PRINCIPAL := "PRINCIPAL"
const TEXTO_DE_SECUNDARIA := "SECUNDARIA"
const TEXTO_SIN_JOYSTICK := "CONECTÁ UN JOYSTICK PARA CONFIGURARLO"
const TEXTO_SIN_TACTIL := "ESTE DISPOSITIVO NO TIENE PANTALLA TÁCTIL"
const TEXTO_FIJO := "FIJO"
const TEXTO_DEL_AVISO := "YA ES LA PRINCIPAL DE"
const TEXTO_DE_MOVIMIENTO := "MOVIMIENTO"
const TEXTO_DE_VISION := "VISIÓN"
## Cuánto sobresale de la tecla el recuadro de la elegida, para no taparle el borde.
const SOBRESALE_EL_RECUADRO := 4.0
const SEPARACION_DE_LAS_COLUMNAS := 64
const ALTO_DE_LA_PESTANA := 60.0
const SEPARACION_DE_LAS_PESTANAS := 16
## Lo que la pestaña deja a cada lado de su dibujo y su texto.
const AIRE_DE_LA_PESTANA := 36.0
const AIRE_DE_LA_PESTANA_VERTICAL := 20.0
const COLOR_DE_LA_PESTANA := Color("f0f4d1")
const ALTO_DE_LA_FILA := 58.0
## La cabecera de las columnas es sólo texto: no necesita el alto de una tecla.
const ALTO_DEL_ENCABEZADO := 40.0
## Entre un renglón y el siguiente.
const SEPARACION_DE_LAS_FILAS := 5
## Entre las pestañas y la cabecera de las columnas. La tinta del texto no llena su renglón: con
## esta separación el margen se ve igual a los otros tres.
const SEPARACION_DE_LA_CABECERA := 20
## En el lienzo de 1920x1080 del marco.
const POSICION_DEL_MENSAJE := Vector2(140.0, 996.0)
## La flecha de TÁCTIL, a la izquierda del celular. En vertical no está: las pestañas quedan a mano.
const CAJA_DE_LA_FLECHA := Rect2(51.0, 440.0, 60.0, 60.0)
## Dónde va cada pieza del marco en vertical, como márgenes izquierdo, de arriba, derecho y de
## abajo. Uno negativo se mide desde el borde de enfrente. En apaisado quedan donde las pone la
## escena. Son las de Configuraciones.
const MARGENES_VERTICALES: Dictionary[String, Vector4] = {
	"Cabecera": Vector4(40, 24, -40, 126),
	"Titulo": Vector4(108, 31, -52, 115),
	"Pie": Vector4(40, -60, -40, -18),
	"Volver": Vector4(44, -216, -44, -84),
}
## El comienzo de la lista, debajo del título, y sus costados.
const ARRIBA_DE_LA_LISTA_VERTICAL := 164.0
const COSTADO_VERTICAL := 44.0
const SEPARACION_DEL_PIE_VERTICAL := 24.0
## Entre las pestañas de la columna de la izquierda: el alto que queda sobre VOLVER es poco.
const SEPARACION_DE_LAS_PESTANAS_LATERALES := 8
const ALTO_DEL_MENSAJE_VERTICAL := 80.0
## Con este aumento la letra de la lista, de 36 en el diseño, mide la de lectura en vertical.
const AUMENTO_VERTICAL := LienzoDelTelefono.LETRA_DE_LECTURA / 36.0
## El alto de una tecla en vertical, en píxeles de la lista: lo que un dedo acierta.
const ALTO_DE_LA_CELDA_VERTICAL := LienzoDelTelefono.LADO_TOCABLE / AUMENTO_VERTICAL
const SEPARACION_DE_LAS_COLUMNAS_VERTICAL := 24
## Entre una acción y la siguiente, que en vertical ocupa dos renglones.
const SEPARACION_DE_LAS_ACCIONES_VERTICAL := 28
const FLECHA_ANTERIOR := preload("res://assets/ui/manada/flecha_anterior.svg")
## El orden en que se ven, que es el que recorren L1 y R1.
const PESTANAS: Array[DibujoDeDispositivo.Dispositivo] = [
	DibujoDeDispositivo.Dispositivo.TECLADO,
	DibujoDeDispositivo.Dispositivo.MANDO,
	DibujoDeDispositivo.Dispositivo.TACTIL,
]
const COLOR_DE_LA_CELDA_ELEGIDA := Color("d8b468")
const OPACIDAD_DE_LA_MARCA := 0.7
const OPACIDAD_DE_LO_FIJO := 0.55
const OPACIDAD_DE_LA_PESTANA_SIN_JOYSTICK := 0.3
const NOMBRES_DE_LAS_TECLAS: Dictionary = {
	KEY_ESCAPE: "ESC",
	KEY_SPACE: "ESPACIO",
	KEY_UP: "FLECHA ARRIBA",
	KEY_DOWN: "FLECHA ABAJO",
	KEY_LEFT: "FLECHA IZQUIERDA",
	KEY_RIGHT: "FLECHA DERECHA",
}

@export var _marco: Control
@export var _titulo: Label
@export var _filas: VBoxContainer
@export var _volver: Button

## En la web, Esc no se asigna a otra acción que Pausa.
var en_la_web: bool = OS.has_feature("web")
var pagina_tactil: PaginaTactil

var _asignacion := AsignacionDeControles.new()
var _botones: Dictionary = {}
var _celdas: Dictionary = {}
var _glifos: Dictionary = {}
var _elegida := DibujoDeDispositivo.Dispositivo.TECLADO
var _vertical: bool = false
var _cajas_en_apaisado: Dictionary[String, Rect2] = {}
var _barra: BoxContainer
## Con el apaisado táctil las pestañas, el mensaje y VOLVER van en una columna a la izquierda.
var _lateral: bool = false
var _velo: ColorRect
var _caja_de_la_lista := Rect2()
var _joystick_conectado: bool = false
var _soporte_tactil: bool = false
var _familia: FamiliaDeJoystick.Familia = FamiliaDeJoystick.Familia.XBOX
var _pagina_del_teclado: VBoxContainer
var _pagina_del_joystick: VBoxContainer
var _teclas_de_referencia: Array[GlifoDeEntrada] = []
var _pildoras_de_las_pestanas: Array[GlifoDeEntrada] = []
var _pildora_de_pausa: GlifoDeEntrada
var _aviso_sin_joystick: Label
var _aviso_sin_tactil: Label
var _pestana_del_teclado: Button
var _pestana_del_joystick: Button
var _pestana_tactil: Button
var _flecha: Button
var _aviso_del_joystick: Label
var _mensaje: Label
var _texto_del_aviso: String = ""
var _primer_boton_del_teclado: Button
var _primer_boton_del_joystick: Button
var _esperando_accion: StringName = &""
var _esperando_ranura: int = -1
var _construido: bool = false
var _celda_sin_elegir := StyleBoxEmpty.new()
var _celda_elegida := StyleBoxFlat.new()
var _pestana_suelta := _estilo_de_pestana(Color.TRANSPARENT)
var _pestana_encima := _estilo_de_pestana(Color(COLOR_DE_LA_PESTANA, 0.14))
var _pestana_marcada := _estilo_de_pestana(COLOR_DE_LA_PESTANA)


func _ready() -> void:
	visible = false
	_familia = _familia_conectada()
	for nombre: String in MARGENES_VERTICALES.keys() + ["Desplazador"]:
		var pieza: Control = _marco.get_node(nombre)
		_cajas_en_apaisado[nombre] = Rect2(pieza.position, pieza.size)
	_velo = _marco.get_node("Velo")
	_titulo.text = TEXTO_DEL_TITULO
	_volver.text = TEXTO_DE_VOLVER
	_volver.pressed.connect(cerrar)
	pagina_tactil = PaginaTactil.new()
	_filas.add_child(pagina_tactil)
	_soporte_tactil = DetectorDeModoDeEntrada.soporta_toques()
	_joystick_conectado = not Input.get_connected_joypads().is_empty()
	aplicar_la_prueba(PartidaDePrueba.desde_busqueda(ArranqueDePrueba.busqueda_de_la_pagina()))
	Input.joy_connection_changed.connect(_al_cambiar_un_joystick)
	LienzoDeManada.admitir_diseno_tactil(_marco)
	get_viewport().size_changed.connect(_ajustar_al_viewport)
	_ajustar_al_viewport()


## Arma las grillas de teclas y joystick la primera vez que la pantalla se abre o se consulta,
## para no pagar el costo de crear sus renglones y glifos al entrar al local con la pausa cerrada.
func _asegurar_construccion() -> void:
	if _construido:
		return
	_construido = true
	_crear_los_estilos_de_la_celda()
	_crear_las_teclas_de_referencia()
	_filas.add_theme_constant_override("separation", SEPARACION_DE_LA_CABECERA)
	_barra = _barra_de_pestanas()
	_filas.add_child(_barra)
	_pagina_del_teclado = _bloque_del_teclado()
	_pagina_del_joystick = _bloque_del_joystick()
	_filas.add_child(_pagina_del_teclado)
	_filas.add_child(_pagina_del_joystick)
	_filas.add_child(_aviso_sin_el_joystick())
	_filas.add_child(_aviso_sin_el_tactil())
	_filas.move_child(pagina_tactil, _filas.get_child_count() - 1)
	_crear_la_flecha()
	_crear_el_mensaje()
	_aviso_del_joystick.text = TEXTO_DEL_JOYSTICK_CONECTADO if _joystick_conectado else ""
	_rotular_las_pildoras()
	_pintar()
	elegir_pestana(_elegida)
	_ajustar_al_viewport()


## Cómo se lee una entrada. El nombre de una tecla lo da el motor, y sin traducir a la
## distribución del teclado: se lee el código físico como está.
static func nombre_de_la_entrada(
	tipo: int, codigo: int, familia: FamiliaDeJoystick.Familia = FamiliaDeJoystick.Familia.XBOX
) -> String:
	if tipo == AsignacionDeControles.TipoDeEntrada.GATILLO_DEL_JOYSTICK:
		return FamiliaDeJoystick.rotulo_del_gatillo(familia)
	if tipo == AsignacionDeControles.TipoDeEntrada.BOTON_DEL_JOYSTICK:
		var del_joystick := FamiliaDeJoystick.rotulo_de(familia, codigo)
		return del_joystick if not del_joystick.is_empty() else "BOTÓN %d" % codigo
	if tipo == AsignacionDeControles.TipoDeEntrada.BOTON_DEL_MOUSE:
		var nombre: String = AsignacionDeControles.NOMBRES_DE_LOS_BOTONES.get(codigo, "")
		return nombre.to_upper()
	return String(
		NOMBRES_DE_LAS_TECLAS.get(codigo, OS.get_keycode_string(codigo as Key).to_upper())
	)


## Los valores que muestra al abrirse. Quien la abre los leyó del disco.
func preparar(asignacion: AsignacionDeControles) -> void:
	_asignacion = asignacion.copia()
	if _construido:
		_pintar()


## Se abre en la pestaña del último dispositivo que el jugador usó: quien la abre dice si fue el
## joystick. Si no, en modo táctil es TÁCTIL.
func abrir(con_el_joystick: bool = false) -> void:
	_asegurar_construccion()
	_cancelar_la_espera()
	var cual := DibujoDeDispositivo.Dispositivo.TECLADO
	if con_el_joystick and _joystick_conectado:
		cual = DibujoDeDispositivo.Dispositivo.MANDO
	elif DetectorDeModoDeEntrada.tactil_activo():
		cual = DibujoDeDispositivo.Dispositivo.TACTIL
	elegir_pestana(cual)
	_pintar()
	visible = true
	_primer_foco_de(cual).grab_focus(true)


func cerrar() -> void:
	if not visible:
		return
	_cancelar_la_espera()
	visible = false
	cerrada.emit()


## Atrás: cancela la espera de una entrada, y si no esperaba nada, cierra la pantalla.
func retroceder() -> void:
	if capturando():
		_cancelar_la_espera()
		_pintar()
		return
	cerrar()


func capturando() -> bool:
	return _esperando_ranura >= 0


## Pide la próxima entrada para esa ranura. Es lo que hace apretar la celda.
func elegir(accion: StringName, ranura: int) -> void:
	_asegurar_construccion()
	_esperando_accion = accion
	_esperando_ranura = ranura
	_limpiar_el_aviso()
	_pintar()


## Muestra una pestaña y esconde las otras. Sin joystick, JOYSTICK muestra su aviso y ninguna
## acción. TÁCTIL no espera una entrada. No toca el foco: eso es de quien la cambia.
func elegir_pestana(cual: DibujoDeDispositivo.Dispositivo) -> void:
	_asegurar_construccion()
	_elegida = cual
	var del_joystick := cual == DibujoDeDispositivo.Dispositivo.MANDO
	var tactil := cual == DibujoDeDispositivo.Dispositivo.TACTIL
	var tactil_habilitado := _tactil_habilitado()
	if tactil and capturando():
		_cancelar_la_espera()
		_pintar()
	_pagina_del_teclado.visible = cual == DibujoDeDispositivo.Dispositivo.TECLADO
	_pagina_del_joystick.visible = del_joystick and _joystick_conectado
	_aviso_sin_joystick.visible = del_joystick and not _joystick_conectado
	pagina_tactil.visible = tactil and tactil_habilitado
	_aviso_sin_tactil.visible = tactil and not tactil_habilitado
	_flecha.visible = tactil and tactil_habilitado and not _vertical
	(_filas.get_parent() as ScrollContainer).scroll_vertical = 0
	_marcar_la_pestana(_pestana_del_teclado, cual == DibujoDeDispositivo.Dispositivo.TECLADO)
	_marcar_la_pestana(_pestana_del_joystick, del_joystick)
	_marcar_la_pestana(_pestana_tactil, tactil)
	_pestana_del_joystick.modulate.a = (
		1.0 if _joystick_conectado else OPACIDAD_DE_LA_PESTANA_SIN_JOYSTICK
	)
	_pestana_tactil.modulate.a = 1.0 if tactil_habilitado else OPACIDAD_DE_LA_PESTANA_SIN_JOYSTICK
	_limpiar_el_aviso()
	_acomodar_la_lista()


func pestana() -> DibujoDeDispositivo.Dispositivo:
	return _elegida


## Habilita o apaga la pestaña TÁCTIL según si el dispositivo soporta toques.
func poner_soporte_tactil(soporta: bool) -> void:
	_soporte_tactil = soporta
	if _construido:
		elegir_pestana(_elegida)


func aviso_sin_tactil_visible() -> bool:
	_asegurar_construccion()
	return _aviso_sin_tactil.visible


func _tactil_habilitado() -> bool:
	return DetectorDeModoDeEntrada.cambio_de_entrada_habilitado() or _soporte_tactil


## Habilita o apaga la pestaña JOYSTICK y muestra u oculta L1 y R1. La pestaña elegida no cambia,
## salvo JOYSTICK cuando se va el joystick: pasa a TECLADO Y MOUSE.
func poner_joystick_conectado(conectado: bool) -> void:
	_joystick_conectado = conectado
	var sin_mando := _elegida == DibujoDeDispositivo.Dispositivo.MANDO and not conectado
	if not _construido:
		if sin_mando:
			_elegida = DibujoDeDispositivo.Dispositivo.TECLADO
		return
	_aviso_del_joystick.text = TEXTO_DEL_JOYSTICK_CONECTADO if conectado else ""
	_ajustar_las_columnas(_pagina_del_joystick)
	_mostrar_las_pildoras()
	if sin_mando and visible:
		_cambiar_de_pestana(DibujoDeDispositivo.Dispositivo.TECLADO)
		return
	elegir_pestana(DibujoDeDispositivo.Dispositivo.TECLADO if sin_mando else _elegida)


## Cambia la familia del joystick, de la que salen los rótulos y los glifos. Es lo que se llama
## para ver la pantalla con una familia sin tener un joystick de esa marca.
func poner_familia(familia: FamiliaDeJoystick.Familia) -> void:
	_familia = familia
	if not _construido:
		return
	_rotular_las_pildoras()
	_pintar()


## Lo que pide la URL de la build web: verla como con un joystick conectado, y con la familia de
## glifos que fije. Sólo cambia lo que se muestra: las asignaciones no se tocan.
func aplicar_la_prueba(prueba: PartidaDePrueba) -> void:
	if prueba == null or not prueba.joystick:
		return
	poner_joystick_conectado(true)
	if prueba.familia_del_joystick != PartidaDePrueba.SIN_FAMILIA:
		poner_familia(prueba.familia_del_joystick as FamiliaDeJoystick.Familia)


func aviso_del_joystick() -> String:
	_asegurar_construccion()
	return _aviso_del_joystick.text


## El aviso de la última entrada que no se pudo asignar, o vacío.
func aviso() -> String:
	return _texto_del_aviso


## Los renglones de una pestaña, con los dos bloques juntos. Los de lo fijo llevan `fijo` como meta.
func filas(del_joystick: bool = false) -> Array[HFlowContainer]:
	_asegurar_construccion()
	var pagina := _pagina_del_joystick if del_joystick else _pagina_del_teclado
	var todas: Array[HFlowContainer] = []
	for nodo: Node in pagina.get_children():
		var fila := nodo as HFlowContainer
		if fila != null and fila.theme_type_variation == &"FilaDeConfiguraciones":
			todas.append(fila)
	return todas


func marco() -> Control:
	return _marco


func boton_de(accion: StringName, ranura: int) -> Button:
	_asegurar_construccion()
	return _botones[_clave(accion, ranura)]


## Lo que dice la celda de una ranura: su entrada o la espera. Vacía no dice nada.
func texto_de(accion: StringName, ranura: int) -> String:
	_asegurar_construccion()
	var glifo: GlifoDeEntrada = _glifos.get(_clave(accion, ranura))
	if glifo == null:
		return _texto_de_la_espera()
	return glifo.texto


## El glifo de la celda de una ranura, o nulo si espera una entrada.
func glifo_de(accion: StringName, ranura: int) -> GlifoDeEntrada:
	_asegurar_construccion()
	return _glifos.get(_clave(accion, ranura))


## Atiende un evento y contesta si se lo comió. Esperando una entrada, se la come toda. Sin
## esperar, se come L1 y R1, que cambian de pestaña, y SUPR sobre una celda con el foco.
func atender(evento: InputEvent) -> bool:
	if not visible or not evento.is_pressed() or evento.is_echo():
		return false
	var entrada := AjusteDePreferencias.entrada_de(evento)
	if entrada == AjusteDePreferencias.SIN_ENTRADA:
		return false
	if not capturando():
		return _atender_sin_espera(entrada)
	if _asignacion.cancela_la_espera(entrada.x, entrada.y):
		_cancelar_la_espera()
		_pintar()
		return true
	if not AsignacionDeControles.acepta(
		_esperando_accion, entrada.x, entrada.y, en_la_web, _esperando_ranura
	):
		return true
	var actual := _asignacion.entrada(_esperando_accion, _esperando_ranura)
	var estaba_vacia := Vector2i(actual["tipo"], actual["codigo"]) == AsignacionDeControles.VACIA
	var cambio := _asignacion.asignar(
		_esperando_accion,
		_esperando_ranura,
		entrada.x as AsignacionDeControles.TipoDeEntrada,
		entrada.y,
		en_la_web
	)
	_cancelar_la_espera()
	_pintar()
	if cambio:
		controles_cambiados.emit(_asignacion.copia())
	elif estaba_vacia:
		_avisar_de_quien_es(entrada)
	return true


func _input(evento: InputEvent) -> void:
	if atender(evento):
		get_viewport().set_input_as_handled()


func _atender_sin_espera(entrada: Vector2i) -> bool:
	var del_joystick := entrada.x == AsignacionDeControles.TipoDeEntrada.BOTON_DEL_JOYSTICK
	if del_joystick and entrada.y == JOY_BUTTON_LEFT_SHOULDER:
		_cambiar_de_pestana(_vecina(-1))
		return true
	if del_joystick and entrada.y == JOY_BUTTON_RIGHT_SHOULDER:
		_cambiar_de_pestana(_vecina(1))
		return true
	if entrada == Vector2i(AsignacionDeControles.TipoDeEntrada.TECLA, KEY_DELETE):
		return _vaciar_la_celda_con_el_foco()
	return false


func _cambiar_de_pestana(cual: DibujoDeDispositivo.Dispositivo) -> void:
	if cual == _elegida:
		return
	elegir_pestana(cual)
	_primer_foco_de(cual).grab_focus(true)


## La pestaña de al lado, sin dar la vuelta.
func _vecina(pasos: int) -> DibujoDeDispositivo.Dispositivo:
	return PESTANAS[clampi(PESTANAS.find(_elegida) + pasos, 0, PESTANAS.size() - 1)]


func _primer_foco_de(cual: DibujoDeDispositivo.Dispositivo) -> Button:
	match cual:
		DibujoDeDispositivo.Dispositivo.TECLADO:
			return _primer_boton_del_teclado
		DibujoDeDispositivo.Dispositivo.MANDO:
			return _primer_boton_del_joystick if _joystick_conectado else _pestana_del_joystick
	return _pestana_tactil


func _vaciar_la_celda_con_el_foco() -> bool:
	for clave: String in _botones:
		var boton: Button = _botones[clave]
		if not boton.has_focus():
			continue
		var celda: Array = _celdas[clave]
		if _asignacion.vaciar(celda[0], celda[1]):
			_pintar()
			controles_cambiados.emit(_asignacion.copia())
		return true
	return false


## Una entrada que no entró a una secundaria vacía porque es la principal de otra acción.
func _avisar_de_quien_es(entrada: Vector2i) -> void:
	var duena := _asignacion.principal_que_ocupa(entrada)
	if duena != &"":
		_poner_el_aviso(
			"%s %s" % [TEXTO_DEL_AVISO, AsignacionDeControles.nombre_de_la_accion(duena)]
		)


func _limpiar_el_aviso() -> void:
	_poner_el_aviso("")


func _poner_el_aviso(texto: String) -> void:
	_texto_del_aviso = texto
	_mostrar_el_mensaje()


## Esperando una entrada, el mensaje dice cuál; si no, dice el aviso, o nada.
func _mostrar_el_mensaje() -> void:
	_mensaje.text = _texto_de_la_espera() if capturando() else _texto_del_aviso


func _texto_de_la_espera() -> String:
	if AsignacionDeControles.es_del_joystick(_esperando_accion, _esperando_ranura):
		return TEXTO_DE_ESPERA_DEL_JOYSTICK
	return TEXTO_DE_ESPERA


func _barra_de_pestanas() -> BoxContainer:
	var barra := BoxContainer.new()
	barra.add_theme_constant_override("separation", SEPARACION_DE_LAS_PESTANAS)
	barra.alignment = BoxContainer.ALIGNMENT_CENTER
	var izquierda := GlifoDeEntrada.de_un_boton(
		GlifoDeEntrada.Forma.PILDORA, _rotulo(JOY_BUTTON_LEFT_SHOULDER)
	)
	var derecha := GlifoDeEntrada.de_un_boton(
		GlifoDeEntrada.Forma.PILDORA, _rotulo(JOY_BUTTON_RIGHT_SHOULDER)
	)
	_pildoras_de_las_pestanas = [izquierda, derecha]
	barra.add_child(izquierda)
	_pestana_del_teclado = _boton_de_pestana(
		TEXTO_DEL_TECLADO, DibujoDeDispositivo.Dispositivo.TECLADO
	)
	_pestana_del_joystick = _boton_de_pestana(
		TEXTO_DEL_JOYSTICK, DibujoDeDispositivo.Dispositivo.MANDO
	)
	_pestana_tactil = _boton_de_pestana(TEXTO_TACTIL, DibujoDeDispositivo.Dispositivo.TACTIL)
	barra.add_child(_pestana_del_teclado)
	barra.add_child(_pestana_del_joystick)
	barra.add_child(_pestana_tactil)
	barra.add_child(derecha)
	# La preferencia Textos cambia la letra con la pantalla ya armada.
	for boton: Button in [_pestana_del_teclado, _pestana_del_joystick, _pestana_tactil]:
		(boton.get_child(0) as Control).minimum_size_changed.connect(_acomodar_las_pestanas)
	return barra


func _boton_de_pestana(texto: String, dispositivo: DibujoDeDispositivo.Dispositivo) -> Button:
	var boton := Button.new()
	boton.theme_type_variation = &"BotonDelMenu"
	boton.toggle_mode = true
	boton.add_theme_stylebox_override("normal", _pestana_suelta)
	boton.add_theme_stylebox_override("hover", _pestana_encima)
	boton.add_theme_stylebox_override("pressed", _pestana_marcada)
	boton.add_theme_stylebox_override("hover_pressed", _pestana_marcada)
	boton.pressed.connect(elegir_pestana.bind(dispositivo))
	var contenido := BoxContainer.new()
	contenido.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	contenido.alignment = BoxContainer.ALIGNMENT_CENTER
	contenido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contenido.add_theme_constant_override("separation", 16)
	var dibujo := DibujoDeDispositivo.new()
	dibujo.dispositivo = dispositivo
	contenido.add_child(dibujo)
	var rotulo := _etiqueta(texto)
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contenido.add_child(rotulo)
	boton.add_child(contenido)
	return boton


## La elegida va llena, con el dibujo y el texto oscuros.
func _marcar_la_pestana(boton: Button, elegida: bool) -> void:
	boton.set_pressed_no_signal(elegida)
	var contenido := boton.get_child(0)
	(contenido.get_child(0) as Control).modulate = Color.BLACK if elegida else Color.WHITE
	var rotulo := contenido.get_child(1) as Label
	if elegida:
		rotulo.add_theme_color_override("font_color", Color.BLACK)
	else:
		rotulo.remove_theme_color_override("font_color")


static func _estilo_de_pestana(fondo: Color) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fondo
	estilo.border_color = COLOR_DE_LA_PESTANA
	estilo.set_border_width_all(2)
	return estilo


func _crear_la_flecha() -> void:
	_flecha = Button.new()
	_flecha.name = "Flecha"
	_flecha.theme_type_variation = &"BotonDelMenu"
	_flecha.flat = true
	_flecha.icon = FLECHA_ANTERIOR
	_flecha.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_flecha.pressed.connect(_cambiar_de_pestana.bind(DibujoDeDispositivo.Dispositivo.MANDO))
	_marco.add_child(_flecha)


## En su lugar, la pestaña JOYSTICK sin joystick: sólo el aviso de conectar uno.
func _aviso_sin_el_joystick() -> Label:
	_aviso_sin_joystick = _etiqueta(TEXTO_SIN_JOYSTICK)
	_aviso_sin_joystick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso_sin_joystick.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_aviso_sin_joystick.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_aviso_sin_joystick.modulate.a = OPACIDAD_DE_LO_FIJO
	return _aviso_sin_joystick


## En su lugar, la pestaña TÁCTIL sin soporte táctil ni debug: sólo el aviso.
func _aviso_sin_el_tactil() -> Label:
	_aviso_sin_tactil = _etiqueta(TEXTO_SIN_TACTIL)
	_aviso_sin_tactil.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso_sin_tactil.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_aviso_sin_tactil.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_aviso_sin_tactil.modulate.a = OPACIDAD_DE_LO_FIJO
	return _aviso_sin_tactil


## La página con su cabecera en un renglón: a la izquierda lo que acompaña a los nombres y, a la
## derecha, el título de cada columna. Los renglones miden lo mismo y los separa lo mismo.
func _bloque(a_la_izquierda: Control, a_la_derecha: Array[Control] = []) -> VBoxContainer:
	var bloque := VBoxContainer.new()
	bloque.theme_type_variation = &"ColumnaDelMenu"
	bloque.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bloque.add_theme_constant_override("separation", SEPARACION_DE_LAS_FILAS)
	var encabezado := _renglon()
	encabezado.custom_minimum_size.y = ALTO_DEL_ENCABEZADO
	encabezado.add_child(a_la_izquierda)
	for control: Control in a_la_derecha:
		encabezado.add_child(control)
	bloque.add_child(encabezado)
	return bloque


func _bloque_del_teclado() -> VBoxContainer:
	var bloque := _bloque(
		_etiqueta(""),
		[_titulo_de_la_columna(TEXTO_DE_PRINCIPAL), _titulo_de_la_columna(TEXTO_DE_SECUNDARIA)]
	)
	for accion: StringName in AsignacionDeControles.ACCIONES:
		var fila := _fila_con_nombre(AsignacionDeControles.nombre_de_la_accion(accion))
		fila.add_child(_celda(accion, AsignacionDeControles.RANURA_PRINCIPAL))
		fila.add_child(_celda(accion, AsignacionDeControles.RANURA_SECUNDARIA))
		if _primer_boton_del_teclado == null:
			_primer_boton_del_teclado = boton_de(accion, AsignacionDeControles.RANURA_PRINCIPAL)
		bloque.add_child(fila)
	return bloque


func _bloque_del_joystick() -> VBoxContainer:
	_aviso_del_joystick = _etiqueta("")
	_aviso_del_joystick.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var bloque := _bloque(_aviso_del_joystick)
	bloque.add_child(
		_fila_fija(
			TEXTO_DE_MOVIMIENTO, [GlifoDeEntrada.de_un_boton(GlifoDeEntrada.Forma.PALANCA, "L")]
		)
	)
	bloque.add_child(
		_fila_fija(TEXTO_DE_VISION, [GlifoDeEntrada.de_un_boton(GlifoDeEntrada.Forma.PALANCA, "R")])
	)
	for accion: StringName in AsignacionDeControles.ACCIONES_CON_BOTON:
		var fila := _fila_con_nombre(AsignacionDeControles.nombre_de_la_accion(accion))
		fila.add_child(_celda(accion, AsignacionDeControles.RANURA_DEL_JOYSTICK))
		fila.add_child(_hueco())
		if _primer_boton_del_joystick == null:
			_primer_boton_del_joystick = boton_de(accion, AsignacionDeControles.RANURA_DEL_JOYSTICK)
		bloque.add_child(fila)
	_pildora_de_pausa = GlifoDeEntrada.de_un_boton(
		GlifoDeEntrada.Forma.PILDORA, _rotulo(AsignacionDeControles.BOTON_DE_PAUSA)
	)
	bloque.add_child(
		_fila_fija(
			AsignacionDeControles.nombre_de_la_accion(AsignacionDeControles.PAUSA),
			[_pildora_de_pausa]
		)
	)
	return bloque


## Abajo, debajo de la línea del pie y a la izquierda de VOLVER: no pisa la lista.
func _crear_el_mensaje() -> void:
	_mensaje = _etiqueta("")
	_mensaje.position = POSICION_DEL_MENSAJE
	_marco.add_child(_mensaje)


## El renglón con el nombre a la izquierda y, a la derecha, lo que se muestra y no se elige: el
## glifo cae en la columna de las celdas, pegado a su borde izquierdo, y la marca en la de la
## secundaria.
func _fila_fija(nombre: String, glifos: Array[GlifoDeEntrada]) -> HFlowContainer:
	var fila := _fila_con_nombre(nombre)
	fila.set_meta(&"fijo", true)
	var dibujos := HBoxContainer.new()
	dibujos.add_theme_constant_override("separation", 12)
	for glifo: GlifoDeEntrada in glifos:
		glifo.en_tecla = true
		glifo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		glifo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dibujos.add_child(glifo)
	fila.add_child(dibujos)
	var marca := _etiqueta(TEXTO_FIJO)
	marca.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marca.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	marca.modulate.a = OPACIDAD_DE_LA_MARCA
	fila.add_child(marca)
	fila.modulate.a = OPACIDAD_DE_LO_FIJO
	return fila


## Un renglón parte en dos lo que no le entra: en vertical, el nombre queda arriba de sus teclas.
func _renglon() -> HFlowContainer:
	var renglon := HFlowContainer.new()
	renglon.add_theme_constant_override("h_separation", SEPARACION_DE_LAS_COLUMNAS)
	renglon.add_theme_constant_override("v_separation", SEPARACION_DE_LAS_FILAS)
	return renglon


func _fila_con_nombre(nombre: String) -> HFlowContainer:
	var fila := _renglon()
	fila.theme_type_variation = &"FilaDeConfiguraciones"
	fila.custom_minimum_size.y = ALTO_DE_LA_FILA
	var etiqueta := _etiqueta(nombre)
	etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fila.add_child(etiqueta)
	return fila


func _etiqueta(texto: String) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.theme_type_variation = &"TextoDelMenu"
	return etiqueta


func _titulo_de_la_columna(texto: String) -> Label:
	var etiqueta := _etiqueta(texto)
	etiqueta.modulate.a = OPACIDAD_DE_LO_FIJO
	return etiqueta


## Una celda es el lugar de su columna y lleva adentro el botón de su tecla, pegado al borde
## izquierdo. El botón llena la columna y muestra sólo el glifo: el recuadro aparece con el
## foco, con el mouse encima o esperando una entrada. El ancho de la columna lo pone
## `_ajustar_las_columnas`.
func _celda(accion: StringName, ranura: int) -> HBoxContainer:
	var lugar := HBoxContainer.new()
	var boton := Button.new()
	boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boton.theme_type_variation = &"BotonDelMenu"
	boton.custom_minimum_size.y = GlifoDeEntrada.ALTO
	boton.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	boton.add_theme_stylebox_override("normal", _celda_sin_elegir)
	boton.add_theme_stylebox_override("disabled", _celda_sin_elegir)
	for estado: String in ["hover", "pressed", "hover_pressed", "focus"]:
		boton.add_theme_stylebox_override(estado, _celda_elegida)
	boton.pressed.connect(elegir.bind(accion, ranura))
	# El arrastre que empieza sobre una tecla tiene que llegar a la lista.
	boton.mouse_filter = Control.MOUSE_FILTER_PASS
	_botones[_clave(accion, ranura)] = boton
	_celdas[_clave(accion, ranura)] = [accion, ranura]
	lugar.add_child(boton)
	return lugar


## Los clics son las teclas más anchas: su ancho es el de todas. Se miden dentro de la pantalla, con
## su letra, y no se ven.
func _crear_las_teclas_de_referencia() -> void:
	for boton: int in [AsignacionDeControles.BOTON_IZQUIERDO, AsignacionDeControles.BOTON_DERECHO]:
		var referencia := GlifoDeEntrada.de_una_tecla(
			nombre_de_la_entrada(AsignacionDeControles.TipoDeEntrada.BOTON_DEL_MOUSE, boton)
		)
		referencia.visible = false
		_marco.add_child(referencia)
		_teclas_de_referencia.append(referencia)


func _crear_los_estilos_de_la_celda() -> void:
	_celda_sin_elegir.set_content_margin_all(4.0)
	_celda_elegida.bg_color = Color(COLOR_DE_LA_CELDA_ELEGIDA, 0.14)
	_celda_elegida.border_color = COLOR_DE_LA_CELDA_ELEGIDA
	_celda_elegida.set_border_width_all(2)
	_celda_elegida.set_content_margin_all(4.0)
	_celda_elegida.set_expand_margin_all(SOBRESALE_EL_RECUADRO)


## Lo que ocupa el lugar de la segunda celda en un renglón que sólo tiene una.
func _hueco() -> Control:
	var hueco := Control.new()
	hueco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return hueco


func _clave(accion: StringName, ranura: int) -> String:
	return "%s/%d" % [accion, ranura]


func _cancelar_la_espera() -> void:
	_esperando_accion = &""
	_esperando_ranura = -1


func _al_cambiar_un_joystick(_dispositivo: int, _conectado: bool) -> void:
	poner_familia(_familia_conectada())
	poner_joystick_conectado(not Input.get_connected_joypads().is_empty())


## La familia del primer joystick conectado, y Xbox si no hay ninguno.
func _familia_conectada() -> FamiliaDeJoystick.Familia:
	var nombres: Array[String] = []
	for dispositivo: int in Input.get_connected_joypads():
		nombres.append(Input.get_joy_name(dispositivo))
	return FamiliaDeJoystick.de_los_nombres(nombres)


func _rotulo(boton: int) -> String:
	return FamiliaDeJoystick.rotulo_de(_familia, boton)


## Los botones que no son de la asignación llevan el rótulo de la familia: los de hombro junto a las
## pestañas y el botón de Pausa.
func _rotular_las_pildoras() -> void:
	_pildoras_de_las_pestanas[0].texto = _rotulo(JOY_BUTTON_LEFT_SHOULDER)
	_pildoras_de_las_pestanas[1].texto = _rotulo(JOY_BUTTON_RIGHT_SHOULDER)
	_pildora_de_pausa.texto = _rotulo(AsignacionDeControles.BOTON_DE_PAUSA)
	for pildora: GlifoDeEntrada in _pildoras_de_las_pestanas + [_pildora_de_pausa]:
		pildora.update_minimum_size()
		pildora.queue_redraw()


## Cada celda dice su entrada con su glifo, un recuadro punteado si está vacía, o el recuadro de
## elegida si espera una entrada. Lo que espera lo dice el mensaje de abajo.
func _pintar() -> void:
	for guardada: Dictionary in _asignacion.entradas():
		var accion: StringName = guardada["accion"]
		var ranura: int = guardada["ranura"]
		var clave := _clave(accion, ranura)
		var boton: Button = _botones[clave]
		var entrada := Vector2i(guardada["tipo"], guardada["codigo"])
		_quitar_el_glifo(clave, boton)
		var esperando := (
			capturando() and accion == _esperando_accion and ranura == _esperando_ranura
		)
		boton.add_theme_stylebox_override(
			"normal", _celda_elegida if esperando else _celda_sin_elegir
		)
		if esperando:
			continue
		var glifo := (
			GlifoDeEntrada.de_una_ranura_libre()
			if entrada == AsignacionDeControles.VACIA
			else GlifoDeEntrada.de_la_entrada(
				entrada, nombre_de_la_entrada(entrada.x, entrada.y, _familia), _familia
			)
		)
		glifo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		boton.add_child(glifo)
		_glifos[clave] = glifo
	_mostrar_el_mensaje()
	_ajustar_las_columnas(_pagina_del_teclado)
	_ajustar_las_columnas(_pagina_del_joystick)
	_acomodar_la_lista()


## Cada columna de una pestaña mide lo mismo en todos sus renglones: la de los nombres, lo que mide
## el más largo; las de las celdas, el glifo más ancho de la pestaña, o la tecla de TECLADO Y MOUSE.
## Cada tecla arranca en el borde izquierdo de su columna y la llena. La
## lista queda del ancho de lo que dice. En JOYSTICK la segunda columna sólo lleva la marca FIJO.
## En vertical el nombre ocupa el ancho de la lista, y las teclas se reparten el renglón de abajo.
func _ajustar_las_columnas(pagina: VBoxContainer) -> void:
	var renglones: Array[HFlowContainer] = []
	for hijo: Node in pagina.get_children():
		if hijo is HFlowContainer:
			renglones.append(hijo as HFlowContainer)
	var nombre := 0.0
	var columna := _ancho_de_la_tecla()
	var segunda := 0.0
	for renglon: HFlowContainer in renglones:
		nombre = maxf(nombre, (renglon.get_child(0) as Control).get_minimum_size().x)
		for glifo: Node in renglon.find_children("*", "GlifoDeEntrada", true, false):
			columna = maxf(columna, (glifo as GlifoDeEntrada).get_minimum_size().x)
		if renglon.get_child_count() > 2:
			segunda = maxf(segunda, (renglon.get_child(2) as Control).get_minimum_size().x)
	if pagina == _pagina_del_teclado:
		segunda = columna
	var separacion := SEPARACION_DE_LAS_COLUMNAS
	if _vertical:
		separacion = SEPARACION_DE_LAS_COLUMNAS_VERTICAL
		nombre = _ancho_de_la_lista()
		columna = maxf(columna, (nombre - separacion) / 2.0)
		segunda = columna
	var encabezado := renglones[0].get_child(0) as Label
	encabezado.visible = not (_vertical and encabezado.text.is_empty())
	pagina.add_theme_constant_override(
		"separation", SEPARACION_DE_LAS_ACCIONES_VERTICAL if _vertical else SEPARACION_DE_LAS_FILAS
	)
	for renglon: HFlowContainer in renglones:
		renglon.add_theme_constant_override("h_separation", separacion)
		(renglon.get_child(0) as Control).custom_minimum_size.x = nombre
		var ancho := nombre
		for i: int in range(1, renglon.get_child_count()):
			var de_la_columna := columna if i == 1 else segunda
			(renglon.get_child(i) as Control).custom_minimum_size.x = de_la_columna
			ancho += separacion + de_la_columna
		# Sin esto la página toma el ancho de la celda más ancha y el renglón se parte también en
		# apaisado.
		renglon.custom_minimum_size.x = nombre if _vertical else ancho
		for boton: Node in renglon.find_children("*", "Button", true, false):
			(boton as Button).custom_minimum_size.y = (
				ALTO_DE_LA_CELDA_VERTICAL if _vertical else GlifoDeEntrada.ALTO
			)


## El ancho de una tecla de TECLADO Y MOUSE, que es también el de todo glifo en una tecla: el de la
## más ancha, un clic o su glifo, o el de la cabecera de su columna.
func _ancho_de_la_tecla() -> float:
	var ancho := 0.0
	for referencia: GlifoDeEntrada in _teclas_de_referencia:
		ancho = maxf(ancho, referencia.get_minimum_size().x)
	for glifo: Node in _pagina_del_teclado.find_children("*", "GlifoDeEntrada", true, false):
		ancho = maxf(ancho, (glifo as GlifoDeEntrada).get_minimum_size().x)
	var cabecera := _pagina_del_teclado.get_child(0)
	for titulo: int in range(1, cabecera.get_child_count()):
		ancho = maxf(ancho, (cabecera.get_child(titulo) as Control).get_minimum_size().x)
	return ancho


func _quitar_el_glifo(clave: String, boton: Button) -> void:
	var anterior: GlifoDeEntrada = _glifos.get(clave)
	if anterior == null:
		return
	boton.remove_child(anterior)
	anterior.queue_free()
	_glifos.erase(clave)


func _ajustar_al_viewport() -> void:
	var disponible := get_viewport().get_visible_rect().size
	if not _construido:
		pagina_tactil.poner_en_columna(
			LienzoDelTelefono.con_diseno_tactil(disponible),
			LienzoDelTelefono.es_vertical(disponible)
		)
		return
	LienzoDeManada.ajustar(_marco, disponible)
	MarcoDeMenu.dar_aire(_marco, disponible)
	_vertical = LienzoDelTelefono.con_diseno_tactil(disponible)
	_lateral = LienzoDelTelefono.es_apaisada_tactil(disponible)
	# El velo llega a los bordes de la pantalla, fuera del área segura.
	_velo.visible = _vertical
	_velo.position = -_marco.position / _marco.scale
	_velo.size = disponible / _marco.scale
	var letra := LienzoDelTelefono.LETRA_DE_LECTURA
	LienzoDeManada.agrandar_al_tacto(
		_volver, disponible, Vector2(0, LienzoDelTelefono.LADO_TOCABLE), letra
	)
	LienzoDeManada.agrandar_al_tacto(
		_titulo, disponible, Vector2.ZERO, LienzoDelTelefono.LETRA_DE_TITULO
	)
	LienzoDeManada.agrandar_al_tacto(_mensaje, disponible, Vector2.ZERO, letra)
	for nombre: String in MARGENES_VERTICALES:
		var caja := (
			_caja_vertical(MARGENES_VERTICALES[nombre]) if _vertical else _cajas_en_apaisado[nombre]
		)
		if _lateral and nombre == "Cabecera":
			caja = _caja_vertical(Vector4(40, 0, -40, 102))
		elif _lateral and nombre == "Titulo":
			caja = _caja_vertical(Vector4(108, 7, -52, 91))
		elif _lateral and nombre == "Pie":
			caja = Rect2(
				40.0,
				(
					_marco.size.y
					+ MarcoDeMenu.BAJADA_DE_LA_SOLAPA_DEL_PIE
					- MarcoDeMenu.ALTO_DE_LA_SOLAPA_DEL_PIE
				),
				_marco.size.x - 80.0,
				MarcoDeMenu.ALTO_DE_LA_SOLAPA_DEL_PIE
			)
		elif _lateral and nombre == "Volver":
			caja = _caja_lateral_de_volver()
		var pieza := _marco.get_node(nombre) as Control
		_poner(pieza, caja)
		if _lateral and nombre == "Pie":
			pieza.queue_redraw()
	_flecha.position = CAJA_DE_LA_FLECHA.position
	_flecha.size = CAJA_DE_LA_FLECHA.size
	_flecha.visible = (
		pestana() == DibujoDeDispositivo.Dispositivo.TACTIL
		and _tactil_habilitado()
		and not _vertical
	)
	_mostrar_las_pildoras()
	_poner_la_barra()
	_acomodar_las_pestanas()
	_acomodar_el_pie()
	pagina_tactil.poner_en_columna(
		_vertical,
		LienzoDelTelefono.es_vertical(disponible),
		_ancho_de_la_lista(),
		_caja_de_la_lista.size.y / AUMENTO_VERTICAL
	)
	_ajustar_las_columnas(_pagina_del_teclado)
	_ajustar_las_columnas(_pagina_del_joystick)
	_acomodar_la_lista()


## La caja de una pieza en el marco vertical, que mide lo que el teléfono.
func _caja_vertical(margenes: Vector4) -> Rect2:
	var tamano := _marco.size
	var arriba := margenes.y if margenes.y >= 0.0 else tamano.y + margenes.y
	var abajo := margenes.w if margenes.w > 0.0 else tamano.y + margenes.w
	return Rect2(margenes.x, arriba, tamano.x + margenes.z - margenes.x, abajo - arriba)


## VOLVER abajo a la derecha, alojado dentro de la solapa del pie en apaisado táctil.
func _caja_lateral_de_volver() -> Rect2:
	var tocable := LienzoDelTelefono.LADO_TOCABLE
	var abajo := _marco.size.y
	var ancho := MarcoDeMenu.ANCHO_DE_VOLVER_EN_SOLAPA
	var derecha := _marco.size.x - MarcoDeMenu.DERECHA_DE_VOLVER_EN_SOLAPA
	return Rect2(derecha - ancho, abajo - tocable, ancho, tocable)


static func _poner(pieza: Control, caja: Rect2) -> void:
	pieza.position = caja.position
	pieza.size = caja.size


## En vertical las pestañas salen de la lista y van al pie, quietas. En apaisado, arriba de la
## lista.
func _poner_la_barra() -> void:
	var padre := _marco if _vertical else _filas
	if _barra.get_parent() == padre:
		return
	_barra.reparent(padre, false)
	if not _vertical:
		_filas.move_child(_barra, 0)


## Al pie, de abajo hacia arriba: VOLVER, las pestañas y el mensaje. La lista llena lo que queda.
func _acomodar_el_pie() -> void:
	if not _vertical:
		_mensaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_mensaje.position = POSICION_DEL_MENSAJE
		_mensaje.reset_size()
		_caja_de_la_lista = _cajas_en_apaisado["Desplazador"]
		return
	_mensaje.autowrap_mode = TextServer.AUTOWRAP_OFF
	if _lateral:
		_acomodar_la_columna_lateral()
		return
	var ancho := _marco.size.x - 2.0 * COSTADO_VERTICAL
	var volver := _caja_vertical(MARGENES_VERTICALES["Volver"])
	var alto := _barra.get_combined_minimum_size().y
	var barra := Rect2(
		COSTADO_VERTICAL, volver.position.y - SEPARACION_DEL_PIE_VERTICAL - alto, ancho, alto
	)
	_poner(_barra, barra)
	var mensaje := Rect2(
		COSTADO_VERTICAL,
		barra.position.y - ALTO_DEL_MENSAJE_VERTICAL,
		ancho,
		ALTO_DEL_MENSAJE_VERTICAL
	)
	_mensaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mensaje.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_poner(_mensaje, mensaje)
	_caja_de_la_lista = Rect2(
		COSTADO_VERTICAL,
		ARRIBA_DE_LA_LISTA_VERTICAL,
		ancho,
		mensaje.position.y - ARRIBA_DE_LA_LISTA_VERTICAL
	)


## En apaisado táctil, a la izquierda de arriba hacia abajo: las pestañas y el mensaje. VOLVER va
## abajo a la derecha dentro de la solapa del pie y la lista termina encima de él con su borde
## derecho alineado.
func _acomodar_la_columna_lateral() -> void:
	var izquierda := LienzoDelTelefono.MARGEN_DEL_CONTENIDO
	var ancho := LienzoDelTelefono.ANCHO_DE_LA_BARRA_LATERAL
	var arriba := MarcoDeMenu.ARRIBA_CON_SOLAPA
	var barra := Rect2(izquierda, arriba, ancho, _barra.get_combined_minimum_size().y)
	_poner(_barra, barra)
	var desde := barra.end.y + SEPARACION_DEL_PIE_VERTICAL
	var hasta := _marco.size.y
	_mensaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_mensaje.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_mensaje.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_poner(_mensaje, Rect2(izquierda, desde, ancho, maxf(1.0, hasta - desde)))
	var a_la_derecha := izquierda + ancho + LienzoDelTelefono.MARGEN
	var derecha := _marco.size.x - MarcoDeMenu.DERECHA_DE_VOLVER_EN_SOLAPA
	var libre := maxf(1.0, derecha - a_la_derecha)
	var abajo := (
		_marco.size.y - (LienzoDelTelefono.LADO_TOCABLE + MarcoDeMenu.SEPARACION_SOBRE_VOLVER)
	)
	_caja_de_la_lista = Rect2(a_la_derecha, arriba, libre, maxf(1.0, abajo - arriba))


## En apaisado cada pestaña mide lo que dice; en vertical se reparten el ancho, con el dibujo
## sobre el texto, que se parte si no entra.
func _acomodar_las_pestanas() -> void:
	var pestanas: Array[Button] = [_pestana_del_teclado, _pestana_del_joystick, _pestana_tactil]
	_barra.vertical = _lateral
	_barra.add_theme_constant_override(
		"separation",
		SEPARACION_DE_LAS_PESTANAS_LATERALES if _lateral else SEPARACION_DE_LAS_PESTANAS
	)
	var separacion := _barra.get_theme_constant(&"separation")
	var ancho := (_marco.size.x - 2.0 * COSTADO_VERTICAL - 2.0 * separacion) / pestanas.size()
	for boton: Button in pestanas:
		var contenido := boton.get_child(0) as BoxContainer
		contenido.vertical = _vertical and not _lateral
		var rotulo := contenido.get_child(1) as Label
		if _lateral:
			var dibujo := contenido.get_child(0) as Control
			var libre := LienzoDelTelefono.ANCHO_DE_LA_BARRA_LATERAL - 2.0 * AIRE_DE_LA_PESTANA
			rotulo.add_theme_font_size_override("font_size", LienzoDelTelefono.LETRA_DE_LECTURA)
			rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rotulo.custom_minimum_size.x = libre - dibujo.get_combined_minimum_size().x - 16.0
			boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			boton.custom_minimum_size = Vector2(0.0, LienzoDelTelefono.LADO_TOCABLE)
		elif _vertical:
			rotulo.add_theme_font_size_override("font_size", LienzoDelTelefono.LETRA_DE_LECTURA)
			rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rotulo.custom_minimum_size.x = ancho - 2.0 * AIRE_DE_LA_PESTANA_VERTICAL
			boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var alto := contenido.get_combined_minimum_size().y + 2.0 * AIRE_DE_LA_PESTANA_VERTICAL
			boton.custom_minimum_size = Vector2(0.0, alto)
		else:
			rotulo.remove_theme_font_size_override("font_size")
			rotulo.autowrap_mode = TextServer.AUTOWRAP_OFF
			rotulo.custom_minimum_size.x = 0.0
			boton.size_flags_horizontal = Control.SIZE_FILL
			var minimo := contenido.get_combined_minimum_size().x
			boton.custom_minimum_size = Vector2(
				minimo + 2.0 * AIRE_DE_LA_PESTANA, ALTO_DE_LA_PESTANA
			)
	if _vertical and _barra.get_parent() == _marco:
		_acomodar_el_pie()
		_acomodar_la_lista()


## L1 y R1 van al lado de las pestañas con un joystick conectado. En vertical no: el teléfono no
## tiene hombros.
func _mostrar_las_pildoras() -> void:
	for pildora: GlifoDeEntrada in _pildoras_de_las_pestanas:
		pildora.visible = _joystick_conectado and not _vertical


## La lista llena su caja. En vertical se agranda: su letra mide lo que la de Configuraciones.
func _acomodar_la_lista() -> void:
	var desplazador := _filas.get_parent() as ScrollContainer
	var factor := AUMENTO_VERTICAL if _vertical else 1.0
	desplazador.scale = Vector2.ONE * factor
	_poner(desplazador, Rect2(_caja_de_la_lista.position, _caja_de_la_lista.size / factor))


## El ancho que la lista deja a lo suyo en vertical, en sus píxeles y sin la barra de
## desplazamiento.
func _ancho_de_la_lista() -> float:
	var desplazador := _filas.get_parent() as ScrollContainer
	var barra := desplazador.get_v_scroll_bar().get_combined_minimum_size().x
	return _caja_de_la_lista.size.x / AUMENTO_VERTICAL - barra
