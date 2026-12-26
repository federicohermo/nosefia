## El cableado de la noche: le da la partida al ciclo y ata sus señales al HUD.
##
## Las decisiones pertenecen al dominio. Acá se conectan las señales y se traduce la foto física
## de cuerpos y habitaciones al estado tipado que reciben las reglas puras del cierre.
##
## **Y perdió responsabilidades en vez de ganarlas.** Antes armaba el turno y llevaba el puntaje
## del empleado adentro de la escena, o sea que los dos morían al cerrarla y la regla del
## despido no se alcanzaba jugando. Las dos cosas se fueron a `Partida`, que se ejerce sin
## levantar nada. Acá quedó lo único que necesita la escena delante: conectar y pintar.
extends Node3D

## El script del reloj de mesa se preloadea para poder tiparlo: los scripts de `escenas/` son
## cáscara y no declaran `class_name`, así que sin esto el tipo estático del `@export` sería
## `Label3D` y llamarle `declarar_jornada()` no compilaría.
const RelojDeMesaDelLocal := preload("res://src/escenas/puestos/reloj_de_mesa.gd")
const VidaDelTurno := preload("res://src/escenas/puestos/vida_del_turno.gd")
const CorteDeLuz := preload("res://src/escenas/puestos/corte_de_luz.gd")
const EscritorioDelLocal := preload("res://src/escenas/puestos/escritorio.gd")
const TableroElectrico := preload("res://src/escenas/puestos/tablero_electrico.gd")
const RouterDelWifi := preload("res://src/escenas/puestos/router_del_wifi.gd")

## Los scripts de `escenas/` se preloadean por el mismo motivo que el del reloj de mesa:
## son cáscara y no declaran `class_name`, así que sin esto el tipo estático del `@export` sería
## el del nodo y llamarles `mostrar()` no compilaría.
const EstanteDelLocal := preload("res://src/escenas/puestos/estante.gd")
## Lo que lleva al final del nombre la copia de una bandeja de la góndola para el mapa de prueba.
const SUFIJO_DE_PRUEBA := "-prueba"
## Las puertas que además del clic se abren al chocarlas.
const PUERTAS_DE_PASO: Array[NodePath] = [
	^"Estructura/puerta/CuerpoDeLaHoja",
	^"Estructura/puerta2/CuerpoDeLaHoja",
	^"Estructura/puerta_limpieza/CuerpoDeLaHoja",
	^"Estructura/bano_puerta_1/CuerpoDeLaHoja",
	^"Estructura/bano_puerta_2/CuerpoDeLaHoja",
]
const CajaDeProductosDelDeposito := preload("res://src/escenas/objetos/caja_de_productos.gd")
const LimpiezaDelLocal := preload("res://src/escenas/puestos/limpieza_del_almacen.gd")
const AudioDelLocal := preload("res://src/escenas/puestos/audio_del_almacen.gd")
const ReposicionManual := preload("res://src/escenas/puestos/reposicion_manual.gd")
const PuestoDeVentanilla := preload("res://src/escenas/puestos/ventanilla.gd")
const PuertaDelLocal := preload("res://src/escenas/puestos/puerta_del_local.gd")
const PuestoDeLaCaja := preload("res://src/escenas/puestos/caja_registradora.gd")
const TachoDelLocal := preload("res://src/escenas/puestos/tacho_de_basura.gd")
const BolsaDeBasura := preload("res://src/escenas/objetos/bolsa_de_basura.gd")
const ContenedorDelLocal := preload("res://src/escenas/puestos/contenedor_de_basura.gd")
const TapaDelLocal := preload("res://src/escenas/puestos/tapa_del_contenedor.gd")
const UtilDeLimpieza := preload("res://src/escenas/objetos/util_de_limpieza.gd")
const ManijaDelBalde := preload("res://src/escenas/objetos/manija_del_balde.gd")
const HabitacionesDelAlmacen := preload("res://src/escenas/puestos/habitaciones_del_almacen.gd")
const NotasDelLocal := preload("res://src/escenas/puestos/notas_del_almacen.gd")
const PilaDelDeposito := preload("res://src/escenas/puestos/pila_del_deposito.gd")
const LotesDeExhibidos := preload("res://src/escenas/puestos/lotes_de_exhibidos.gd")
const PALLETS_DE_ENTREGA := preload("res://src/escenas/puestos/pallets_de_entrega.tscn")
const CAJAS_DEL_PROVEEDOR := preload("res://src/escenas/puestos/cajas_del_proveedor.tscn")
const ReglasDelCierre := preload("res://src/dominio/almacen/reglas_del_cierre.gd")

## El jugador tampoco declara un `class_name` —es cáscara, como este archivo—, así que el
## `@export` de abajo no lo puede nombrar sin traerlo por `preload`.
const Jugador := preload("res://src/escenas/jugador.gd")

const GUION_DEL_JEFE := preload("res://src/dominio/investigacion/conversacion_con_el_jefe.tres")

const ESCENA_DEL_MENU := "res://src/escenas/menu_de_inicio.tscn"
const PANTALLA_DE_CARGA := preload("res://src/ui/interrupciones/pantalla_de_carga.tscn")
const PANTALLA_DE_FINAL := preload("res://src/ui/interrupciones/pantalla_de_final.tscn")
const PANTALLA_DE_EPILOGO := preload("res://src/ui/interrupciones/pantalla_de_epilogo.tscn")


class PresenciaDeCaja:
	extends RefCounted
	var capa: int
	var mascara: int
	var visible: bool
	var interactuable: bool

	func _init(caja: RigidBody3D) -> void:
		capa = caja.collision_layer
		mascara = caja.collision_mask
		visible = caja.visible
		interactuable = caja.is_in_group(ReglasDelJugador.GRUPO_INTERACTUABLE)


@export var _hud: Hud
@export var _reloj: RelojDelTurno
@export var _ciclo: CicloDeJornadas
@export var _pantalla: PantallaDeDevolucion
@export var _reloj_de_mesa: RelojDeMesaDelLocal
@export var _repositor: Repositor
@export var _estante: EstanteDelLocal
@export var _cajas_de_productos: Array[Node3D]
@export var _jugador: Jugador
@export var _atenciones: Ventanilla
@export var _computadora: ComputadoraDeEscritorio
@export var _limpiador: Limpiador
@export var _limpieza: LimpiezaDelLocal
@export var _recolector: RecolectorDeBasura
@export var _audio: AudioDelLocal
@export var _reposicion_manual: ReposicionManual
@export var _habitaciones: HabitacionesDelAlmacen

## El agarre vive adentro de `jugador.tscn`, y es la única fuente de sonidos que no cuelga de
## esta raíz. Se la nombra acá para que sus tres señales no queden sin fuente: el enlazador
## conecta lo que le pasan, no sale a recorrer el árbol.
@export var _agarre: Agarre
@export var _bolsas: Array[Node3D]

## La mopa, el balde y los tres jabones, que arrancan cada noche en el baño.
@export var _utiles_de_limpieza: Array[Node3D]
@export var _manija_del_balde: ManijaDelBalde

@export var _puertas: Array[Node3D]
@export var _contenedor: ContenedorDelLocal
@export var _tapa_del_contenedor: TapaDelLocal
@export var _caja: CajaRegistradora
@export var _puesto_de_la_caja: PuestoDeLaCaja
@export var _programa_de_tickets: ProgramaDeTickets

## Los muebles con los que el jugador choca por su contorno y no por su malla.
@export var _muebles_con_contorno: Array[PhysicsBody3D]

## Una fuente por sesión; los tests pueden sembrarla antes de cada apertura.
var azar_de_la_apertura := RandomNumberGenerator.new()
## La apertura selecciona una vez; faltantes y atención reciben esa misma lista.
var compradores_de_la_apertura: Callable = _compradores_de_la_partida

## La partida es de la escena y no del ciclo porque también la lee el parte: el ciclo publica lo
## que pasó, y quien quiera un número lo pide acá. Sale del guardado: sin guardado, es nueva.
var _partida := Partida.desde(Guardado.new().cargar())
## La partida de prueba que pide la URL de la build web, o `null` fuera de ella y sin parámetros.
var _prueba := PartidaDePrueba.desde_busqueda(ArranqueDePrueba.busqueda_de_la_pagina())
var _arranque_de_prueba: ArranqueDePrueba
## Lo que dura más que la partida: se lee al abrir y se escribe en el momento de cada desbloqueo.
var _archivo_de_logros := ArchivoDeLogros.new()
var _logros := _archivo_de_logros.cargar()
## Con una cuenta iniciada, lo que se guarda y se gana también viaja a la nube.
var _nube: TraductorDeLaNube
## La jornada para la que están preparados los útiles: la de la carga, y después la de cada
## transición que los preparó.
var _jornada_preparada := 0
var _corte: CorteDeLuz
var _wifi := WifiDelLocal.new()
var _router: RouterDelWifi

## Donde el jugador arranca cada noche: el lugar del nodo `Jugador` en la escena, leído antes de
## la primera apertura. Es geometría de la escena y no un número del dominio. No es un nodo propio
## porque lo que la escena declara cuelga de la raíz; los servicios se crean en el cableado.
var _arranque: Transform3D
var _acomodador: AcomodadorDelDeposito
var _gestor_del_pedido: GestorDelPedido
## El pedido al proveedor de la noche y las cajas que abrieron vacías: lo que se pide
## es lo que la apertura vació.
var _pedido: PedidoAlProveedor
var _cajas_vacias: Array[Producto.Id] = []
var _pallets_de_entrega: Node3D
var _cajas_del_proveedor: Node3D
var _presencias_de_las_cajas: Dictionary[Node3D, PresenciaDeCaja] = {}

## Cómo se sale al menú. Es una variable y no una llamada directa porque un test no puede
## cambiar de escena: se llevaría puesto al runner.
var _ir_al_menu: Callable = volver_al_menu
## Cómo se arranca otra partida desde la pantalla de final. Es una variable por la misma razón.
var _ir_a_la_partida_nueva: Callable = abrir_partida_nueva
var _reiniciando_partida := false
var _gestos := SubtitulosDeLosGestos.new()
## Dónde nació el pensamiento que se ve, y a qué distancia estaba el jugador entonces.
var _lugar_del_pensamiento := Vector3.INF
var _distancia_al_pensar := 0.0
var _ventanilla_abierta := false
## Lo que se mueve solo en el local, y se frena con el turno.
var _entorno: Array[Node] = []
var _cola_de_pensamientos: Array[Dictionary] = []
var _reproduciendo_cola := false
var _jornada_del_celular: int = 0
## Lo crea el cableado del celular: `almacen.tscn` no se mergea y no se toca a mano.
var _respondedor: RespondedorDeQuejas
var _devolucion_en_espera: DevolucionDelJefe
var _espera_del_celular := 0.0
var _ahora: Callable = Time.get_ticks_usec
var _ultimo_cuadro_usec: int = 0
var _ultimo_pedido_usec: int = 0
var _ultimo_reflexion_usec: int = 0
var _preparando_entre_noches := false
var _en_la_web := OS.has_feature("web")
var _sonda_web_activa := false
var _evaluar_js_web: Callable = _evaluar_js_web_nativo
var _ultimo_estado_web := ""
var _enlace_de_guardado: EnlaceDeGuardado
var _salida_preparada := false
var _salida: SalidaDelAlmacen
var _hojas_de_entrada: Array[PuertaDelLocal] = []
var _seq_memoria: int = 0
var _tiempo_energia_restante: float = 0.0
var _multiplicador_energia: float = 1.0
var _acumulador_termico: float = 0.0
var _aviso_heladera_rota_dado: bool = false
var _ultima_temp_en_mano: float = MemoriaDelLocal.TEMPERATURA_AMBIENTE
var _debugger: DebuggerSistemico

@onready var _instrucciones: PantallaDeInstrucciones = $Interfaz/PantallaDeInstrucciones
@onready var _celular: CelularDelEmpleado = $Interfaz/CelularDelEmpleado
@onready var _pantalla_del_celular: PantallaDelCelular = $Interfaz/PantallaDelCelular
@onready var _pantalla_de_la_computadora: PantallaDeComputadora = $Interfaz/PantallaDeComputadora
@onready var _hipotesis: PantallaDeHipotesis = $Interfaz/PantallaDeHipotesis
@onready var _investigador: Investigador = $Servicios/Investigador
@onready var _colilla: ObjetoAgarrable = $Objetos/Colilla
@onready var _nota: ObjetoAgarrable = $Objetos/NotaBajoLaPuerta
@onready var _documento: ObjetoAgarrable = $Objetos/DocumentoImpreso
@onready var _palanca: ObjetoAgarrable = $Objetos/Palanca
@onready var _llave: ObjetoAgarrable = $Objetos/Llave


func _compradores_de_la_partida(jornada: int) -> Array[Comprador]:
	var lista: Array[Comprador] = Compradores.dinamico_de_la_jornada(jornada, _partida.semilla)
	for c: Comprador in lista:
		c.memoria = _partida.memoria
	return lista


## Escala 3D en Web: acota el fillrate en pantallas HiDPI y resoluciones mayores a 1080p
## (1440p, 4K, Retina y móviles FHD+) manteniendo la UI 2D nativa y sin tocar 1080p al 100 %.
static func escala_3d_en_web(dpr: float, alto_fisico: int) -> float:
	var dpr_seguro: float = 1.0 if is_nan(dpr) else maxf(dpr, 1.0)
	var por_dpr: float = clampf(1.5 / dpr_seguro, 0.75, 1.0)
	var por_alto: float = clampf(1080.0 / float(maxi(alto_fisico, 1)), 0.5, 1.0)
	return minf(por_dpr, por_alto)


func _enter_tree() -> void:
	_ajustar_calidad_en_web()


func _exit_tree() -> void:
	var vista: Viewport = get_viewport()
	if vista != null and vista.size_changed.is_connected(_aplicar_escala_3d_en_web):
		vista.size_changed.disconnect(_aplicar_escala_3d_en_web)


func _ajustar_calidad_en_web() -> void:
	if not OS.has_feature("web"):
		return
	var vista: Viewport = get_viewport()
	if vista == null:
		return
	# Sólo móviles desactivan MSAA 3D por límite de fillrate; escritorio conserva el del proyecto.
	var es_movil: bool = bool(
		JavaScriptBridge.eval(
			(
				"matchMedia('(pointer: coarse)').matches"
				+ " || /Android|iPhone|iPad|iPod|Mobile/i.test(navigator.userAgent)"
			)
		)
	)
	_configurar_calidad_en_vista(vista, es_movil, _aplicar_escala_3d_en_web)


static func _configurar_calidad_en_vista(
	vista: Viewport, es_movil: bool, al_redimensionar: Callable
) -> void:
	if es_movil:
		vista.msaa_3d = Viewport.MSAA_DISABLED
	al_redimensionar.call()
	if not vista.size_changed.is_connected(al_redimensionar):
		vista.size_changed.connect(al_redimensionar)


func _aplicar_escala_3d_en_web() -> void:
	var vista: Viewport = get_viewport()
	if vista == null:
		return
	var crudo: Variant = JavaScriptBridge.eval("window.devicePixelRatio || 1")
	var dpr: float = float(crudo) if crudo is float or crudo is int else 1.0
	_aplicar_escala_3d_a_vista(vista, dpr)


static func _aplicar_escala_3d_a_vista(vista: Viewport, dpr: float) -> void:
	var alto_fisico: int = int(roundf(vista.get_visible_rect().size.y))
	vista.scaling_3d_scale = escala_3d_en_web(dpr, alto_fisico)


func _ready() -> void:
	# Acá y no al declararla: quien arma la escena puede reemplazar la partida antes de entrar.
	_jornada_preparada = _partida.jornada()
	_ultimo_cuadro_usec = int(_ahora.call())
	_ultimo_pedido_usec = _ultimo_cuadro_usec
	_ultimo_reflexion_usec = _ultimo_cuadro_usec
	# La sonda se inyecta antes de arrancar el motor; consultarla una vez evita cruzar a JS cada
	# cuadro cuando nadie escucha el estado.
	_sonda_web_activa = _detectar_sonda_web()
	# El reloj del turno descuenta la ausencia antes de que el almacén feche las respuestas.
	if _reloj != null:
		_reloj.process_priority = -1
	azar_de_la_apertura.randomize()
	_arranque_de_prueba = ArranqueDePrueba.new()
	add_child(_arranque_de_prueba)
	var aviso_al_salir := AvisoAlSalir.new()
	aviso_al_salir.vigilar(_reloj)
	add_child(aviso_al_salir)
	# La lista de la escena no la nombra: `almacen.tscn` no se mergea y no se toca a mano.
	_puertas.append($Estructura/puerta_limpieza/CuerpoDeLaHoja)
	_puertas.append($Estructura/compuerta_mostrador/CuerpoDeLaHoja)
	# Se marcan acá y no en la escena de la estructura, por lo mismo.
	for ruta: NodePath in PUERTAS_DE_PASO:
		(get_node(ruta) as PuertaDelLocal).se_abre_al_empujar = true
	_instrucciones.comenzar_pedido.connect(_al_comenzar_las_instrucciones)
	_cablear_el_celular()
	_cablear_la_investigacion()
	_cablear_memoria_del_local()
	var avisos: PilaDeNotificaciones = get_node("Interfaz/PilaDeNotificaciones")
	var entrada: PuertaDelLocal = $Estructura/puertaentrada/CuerpoDeLaHoja
	_hojas_de_entrada = [entrada, $Estructura/puertaentrada_derecha/CuerpoDeLaHoja]
	_hojas_de_entrada[1].puerta_trabada.connect(entrada.puerta_trabada.emit)
	_puertas.append_array(_hojas_de_entrada)
	_salida = SalidaDelAlmacen.new()
	_salida.configurar(_reloj, [entrada.puerta(), _hojas_de_entrada[1].puerta()])
	add_child(_salida)
	_salida.vista_cambiada.connect(_jugador.orientar_la_salida)
	for hoja: PuertaDelLocal in _hojas_de_entrada:
		_salida.apertura_pedida.connect(hoja.abrir_para_salida)
		hoja.hoja_quieta.connect(_salida.confirmar_apertura.unbind(1))
		hoja.consultar_salida = _puede_salir
		hoja.salida_solicitada.connect(_salir_por_la_entrada)
		hoja.salida_rechazada.connect(
			func() -> void:
				_pensar_gesto(
					SubtitulosDeLosGestos.al_usar_la_entrada(
						_partida.jornada(),
						_partida.obligatorias(),
						_atenciones.tarea(),
						_computadora.registro()
					)
				)
		)
	_atenciones.comprador_llegado.connect(avisos.avisar_llegada)
	_atenciones.conversacion_iniciada.connect(avisos.iniciar_conversacion)
	_atenciones.entrega_dicha.connect(_decir_entrega)
	_atenciones.producto_entregado.connect(_sonar_la_entrega)
	_caja.lectura_rechazada.connect(avisos.avisar_lectura_rechazada)
	_investigador.pista_nueva.connect(avisos.avisar_pista.unbind(1))
	_investigador.pista_nueva.connect(_al_descubrir_una_pista)
	_computadora.registro_actualizado.connect(_al_actualizar_el_registro)
	_investigador.pista_nueva.connect(
		func(pista: Pista) -> void:
			_pensar_gesto(
				_gestos.al_anotar_una_pista(_partida, _celular.celular().abierto(), pista.canal)
			)
	)
	_computadora.computadora_abierta.connect(avisos.actualizar_computadora.bind(true))
	_computadora.computadora_cerrada.connect(avisos.actualizar_computadora.bind(false))
	_caja.ticket_desechado.connect(_al_desechar_un_ticket)
	_reloj.turno_cerrado.connect(avisos.vaciar.unbind(1))
	_reloj.cierre_iniciado.connect(_al_iniciar_el_cierre)
	_acomodador = AcomodadorDelDeposito.new()
	_acomodador.reloj = _reloj
	add_child(_acomodador)
	_gestor_del_pedido = GestorDelPedido.new()
	_gestor_del_pedido.reloj = _reloj
	add_child(_gestor_del_pedido)
	_agarre.objeto_agarrado.connect(_pedir_revision_del_deposito.unbind(1))
	_agarre.objeto_soltado.connect(_pedir_revision_del_deposito.unbind(1))
	_agarre.objeto_entregado.connect(_pedir_revision_del_deposito.unbind(1))
	_jugador.examen.examen_iniciado.connect(_pedir_revision_del_deposito.unbind(1))
	_jugador.examen.examen_terminado.connect(_pedir_revision_del_deposito)
	var marco := MarcoDelObjetivo.new()
	add_child(marco)
	_jugador.objetivo_enfocado.connect(marco.enfocar)
	_jugador.objetivo_perdido.connect(marco.apagar)
	_jugador.objetivo_enfocado.connect(_hud.mostrar_foco)
	_jugador.objetivo_perdido.connect(_hud.ocultar_foco)
	for mueble in _muebles_con_contorno:
		_jugador.ignorar_el_detalle(mueble)
	# La hora en vivo se lee en el reloj de pared y en la barra de estado del celular, y no en el
	# HUD: enterarse pide caminar hasta el reloj o abrir el celular. El celular no depende del reloj:
	# la noche del corte sigue andando con el turno. La jornada se declara antes de arrancar
	# porque el ciclo abre la primera adentro de `arrancar()`.
	_reloj.tiempo_consumido.connect(_reloj_de_mesa.mostrar_tiempo)
	_reloj.tiempo_consumido.connect(_pantalla_del_celular.barra_de_estado().mostrar_tiempo)
	_reloj.tiempo_consumido.connect(avisos.actualizar_tiempo)
	_ciclo.jornada_abierta.connect(_reloj_de_mesa.declarar_jornada)
	var vida: VidaDelTurno = $Estructura/ArquitecturaDelSalon/VidaDelTurno
	vida.preparar($Exterior)
	_entorno = [
		vida,
		$Ambiente/AguaDelBano,
		$Ambiente/AguaDelBanoSegunda,
		# Trae los charcos y el secado de la mopa.
		_limpieza,
		_limpieza.balde.carga,
	]
	_cablear_el_corte_de_luz()
	_armar_debugger_sistemico()
	_ciclo.jornada_abierta.connect(vida.abrir_jornada)
	_corte.luz_cambiada.connect(vida.cambiar_luz)
	_atenciones.compra_realizada.connect(_computadora.revisar_registro)
	_atenciones.comprador_vencido.connect(_computadora.revisar_registro.unbind(1))
	_atenciones.comprador_llegado.connect(_computadora.revisar_registro.unbind(1))
	_atenciones.compra_realizada.connect(_revisar_la_salida)
	_atenciones.comprador_vencido.connect(_revisar_la_salida.unbind(1))
	_computadora.registro_actualizado.connect(_revisar_la_salida)
	var ventanilla: PuestoDeVentanilla = $Estructura/Ventanilla
	ventanilla.comprador_se_fue.connect(avisos.avisar_salida)
	ventanilla.dialogo_cambiado.connect(_al_dialogo_cambiado)
	ventanilla.pista_pedida.connect(_pedir_pista.bind(Pista.Canal.COMPRADOR))
	ventanilla.entregas_abandonadas.connect(
		_reposicion_manual.recibir_abandonadas.bind(ventanilla.apoyo_de_entregas)
	)
	_reloj.tarea_completada.connect(_revisar_la_salida.unbind(1))
	_reloj.tarea_descumplida.connect(_revisar_la_salida.unbind(1))
	_ciclo.turno_agotado.connect(_al_agotar_el_turno)
	_ciclo.jornada_cerrada.connect(_al_cerrar_la_jornada)
	# La góndola se rehace en la apertura: compartirla dejaría lo repuesto anoche y reponer se
	# cumpliría sola desde la 2.
	# **Una sola conexión**: el 017 y el 008 llegaron por separado al mismo `jornada_abierta`, y
	# conectarlo dos veces es un error de Godot, no dos llamadas.
	_ciclo.jornada_abierta.connect(_al_abrir_la_jornada)
	# El audio se ata **por nombre de señal** y no nombrando a nadie: la lista de fuentes se le
	# pasa entera y el enlazador conecta las que existan. Una señal que todavía no está deja su
	# fila declarada sin fuente en vez de romper algo.
	(
		_audio
		. enlazar(
			[
				_reloj,
				_ciclo,
				_repositor,
				_atenciones,
				_computadora,
				_celular,
				_investigador,
				_caja,
				_programa_de_tickets,
				_limpiador,
				_recolector,
				_agarre,
				_jugador,
				$Interfaz/PantallaDeComputadora,
				$Interfaz/PilaDeNotificaciones,
				_corte,
				_wifi,
				$Estructura/puerta/CuerpoDeLaHoja,
				$Estructura/puerta2/CuerpoDeLaHoja,
				$Estructura/puerta_limpieza/CuerpoDeLaHoja,
				$Estructura/bano_puerta_1/CuerpoDeLaHoja,
				$Estructura/bano_puerta_2/CuerpoDeLaHoja,
				$Estructura/puertaentrada/CuerpoDeLaHoja,
				$Estructura/porton/CuerpoDeLaHoja,
				$Estructura/puertajefe/CuerpoDeLaHoja,
				$Estructura/compuerta_mostrador/CuerpoDeLaHoja,
				$Estructura/heladeranueva/puerta_heladera_0/CuerpoDeLaHoja,
				$Estructura/heladeranueva_001/puerta_heladera_1/CuerpoDeLaHoja,
				$Estructura/heladera_fuera_de_servicio/puerta_heladera_2/CuerpoDeLaHoja,
			]
		)
	)
	# Reponer, de punta a punta: el clic derecho sobre una caja apoyada entrega una unidad a la
	# mano, o le devuelve la de su producto que la mano lleva, y la zona de reposición la coloca
	# en la góndola. Quien atiende ese clic es `ReposicionManual`, que se conecta solo. La unidad
	# viaja en la mano y sigue contada en el depósito, así que el inventario recién cambia cuando
	# el estante la acepta: soltarla en el piso no repone nada, y devolverla no mueve nada.
	_recolector.agarre = _agarre
	_recolector.repositor = _repositor
	_recolector.bolsas = _bolsas
	_recolector.bolsa_sacada.connect(_al_sacar_una_bolsa)
	_jugador.uso_pedido.connect(_usar_un_tacho)
	_jugador.consultar_interaccion_con(_contexto_sobre_un_tacho)
	_jugador.referencia_cambiada.connect(_pintar_la_referencia)
	var controles := get_node("Interfaz/ControlesTactiles") as ControlesTactiles
	controles.seguir_la_partida(_partida)
	controles.cubrir_con(_hay_algo_cubriendo_el_local)
	_recolector.objeto_tirado.connect(_contenedor.recibir)
	_recolector.objeto_tirado.connect(_al_tirar_un_objeto)
	_repositor.agarre = _agarre
	_repositor.unidad_colocada.connect(_reposicion_manual.depositar)
	# El subtítulo: con las manos vacías, lo que se mira se piensa; en el examen, lo que se lleva
	# queda fijo hasta que termina. La caja dice cuántas tiene contada en el depósito de la noche,
	# y por eso su texto lo pone el puesto; lo demás lo dice cada cosa. El HUD lo pinta.
	_jugador.texto_contado = _reposicion_manual.texto_del_examen
	_jugador.examen.pensamiento_pedido.connect(
		func(texto: String) -> void:
			var mirado := _jugador.enfocado()
			_pensar_en(texto, mirado.global_position if mirado != null else Vector3.INF)
	)
	_jugador.examen.examen_iniciado.connect(
		func(nodo: Node3D) -> void: _hud.mostrar_subtitulo(_jugador.texto_al_examinar_de(nodo))
	)
	# La traba no distingue identidades, así que estas puertas se declaran por su ruta.
	var trabadas := {
		^"Estructura/puertaentrada/CuerpoDeLaHoja": SubtitulosAlExaminar.ENTRADA_PRINCIPAL,
		^"Estructura/puertaentrada_derecha/CuerpoDeLaHoja": SubtitulosAlExaminar.ENTRADA_PRINCIPAL,
		^"Estructura/puertajefe/CuerpoDeLaHoja": SubtitulosAlExaminar.PUERTA_DEL_JEFE,
		^"Estructura/porton/CuerpoDeLaHoja": SubtitulosAlExaminar.PORTON,
	}
	for ruta: NodePath in trabadas:
		(get_node(ruta) as PuertaDelLocal).identidad = trabadas[ruta]
	# La traba sigue siendo de la puerta del jefe: sólo cede a la palanca o la llave en la mano.
	var puerta_del_jefe: PuertaDelLocal = $Estructura/puertajefe/CuerpoDeLaHoja
	puerta_del_jefe.puerta().ceder_a(Partida.PALANCA)
	puerta_del_jefe.puerta().ceder_a(Partida.LLAVE)
	puerta_del_jefe.lo_que_se_lleva = func() -> ObjetoDelAlmacen: return _agarre.manos().sostenido()
	puerta_del_jefe.puerta_forzada.connect(_al_forzar_la_puerta_del_jefe.unbind(1))
	_jugador.examen.examen_terminado.connect(_hud.vaciar_subtitulo)
	_cablear_los_gestos()
	_limpiador.balde_tenido_con.connect(_al_tenir_con)
	for util: UtilDeLimpieza in _utiles_de_limpieza:
		util.examen = _jugador.examen
	_manija_del_balde.observador = _jugador
	for util: UtilDeLimpieza in _utiles_de_limpieza:
		if "observador" in util.malla:
			util.malla.set("observador", _jugador)
	# El motor no despierta lo que está sobre una caja empujada. Lo hace el puesto.
	for caja: CajaDeProductosDelDeposito in _cajas_de_productos:
		_presencias_de_las_cajas[caja] = PresenciaDeCaja.new(caja)
		caja.empujada.connect(_reposicion_manual.despertar_lo_de_arriba)
		caja.sleeping_state_changed.connect(_pedir_revision_del_deposito)
		caja.empujada.connect(_pedir_revision_del_deposito.unbind(1))
	# «Volver al menú» de la pausa sale por el mismo camino que el de la placa.
	var pausa: ControlDePausa = get_node("Interfaz/ControlDePausa")
	pausa.pausado.connect(_programa_de_tickets.cerrar_las_listas)
	pausa.reanudado.connect(_jugador.tomar_el_cursor_desde_entrada)
	pausa.celular = _celular
	var escritorio: EscritorioDelLocal = $"Estructura/base compu/StaticBody3D"
	var notas: NotasDelLocal = get_node("Estructura/NotasDelAlmacen")
	pausa.registrar_interfaz(escritorio.esta_abierta, escritorio.cerrar_con_esc)
	pausa.registrar_interfaz(_puesto_de_la_caja.esta_abierta, _puesto_de_la_caja.cerrar_con_esc)
	pausa.registrar_interfaz(notas.esta_abierta, notas.cerrar_con_esc)
	pausa.esc_atendido_por_el_celular.connect(_jugador.tomar_el_cursor_desde_entrada)
	pausa.pausado.connect(_jugador.declarar_la_pausa.bind(true))
	pausa.reanudado.connect(_jugador.declarar_la_pausa.bind(false))
	pausa.volver_al_menu_pedido.connect(func() -> void: _ir_al_menu.call())
	_cablear_las_preferencias(pausa)
	_cablear_los_logros(pausa)
	_arranque = _jugador.global_transform
	_nube = _armar_la_nube()
	_enlace_de_guardado = EnlaceDeGuardado.new(_ciclo, Guardado.new(), _nube)
	add_child(_enlace_de_guardado)
	var reservados: Array[PhysicsBody3D] = _muebles_con_contorno.duplicate()
	for heladera: String in ["heladeranueva", "heladeranueva_001", "heladera_fuera_de_servicio"]:
		reservados.append(get_node("Estructura/%s/StaticBody3D" % heladera))
	_reposicion_manual.muebles_con_reserva = reservados
	_jugador.muebles_con_reserva = reservados
	_unificar_variantes_de_materiales()
	_ciclo.arrancar(_partida, _reloj, _clientes_mal_atendidos)


## Configuraciones desde la pausa: lo guardado se aplica al entrar, y cada cambio vale en el
## momento salvo la letra, que espera al cierre. Esc la cierra sin reanudar.
## El corte de la sexta noche: el reloj le da lo que queda del turno, el tablero le pide
## restablecer, y sin luz la computadora y la caja se cierran y no abren. Cuándo se corta y qué
## quiere decir «hay luz» lo decide el dominio.
func _cablear_el_corte_de_luz() -> void:
	var corte: CorteDeLuz = CorteDeLuz.new()
	_corte = corte
	add_child(corte)
	corte.preparar(self, $LightmapGI, ($Ambiente/Entorno as WorldEnvironment).environment)
	_reloj.tiempo_consumido.connect(corte.avanzar)
	_ciclo.jornada_abierta.connect(corte.abrir_jornada)
	var tablero: TableroElectrico = $Estructura/tableroluz/StaticBody3D
	tablero.restablecimiento_pedido.connect(corte.restablecer)
	var escritorio: EscritorioDelLocal = $"Estructura/base compu/StaticBody3D"
	var pensar_sin_luz := func() -> void: _pensar_gesto(SubtitulosDeLosGestos.Id.SIN_LUZ)
	escritorio.apertura_rechazada_sin_luz.connect(pensar_sin_luz)
	_puesto_de_la_caja.apertura_rechazada_sin_luz.connect(pensar_sin_luz)
	corte.luz_cambiada.connect(
		func(hay_luz: bool) -> void:
			escritorio.con_luz = hay_luz
			_puesto_de_la_caja.con_luz = hay_luz
			if not hay_luz:
				escritorio.cerrar()
				_puesto_de_la_caja.cerrar()
	)
	_cablear_el_router(corte)


## El router sigue al corte, y el clic lo apaga o lo prende. Qué estado tiene y qué piensa el
## protagonista lo decide el dominio; acá se lo cuenta al router y al celular. Abrir la jornada va
## después de que el corte abre la suya, para que el wifi parta siempre de «con wifi».
func _cablear_el_router(corte: CorteDeLuz) -> void:
	_router = $Estructura/Router
	corte.luz_cambiada.connect(func(_hay_luz: bool) -> void: _wifi.seguir_al_corte(corte.estado()))
	_ciclo.jornada_abierta.connect(func(_jornada: int) -> void: _wifi.abrir_jornada())
	_wifi.estado_cambiado.connect(func(_estado: WifiDelLocal.Estado) -> void: _mostrar_el_wifi())
	_router.accionado.connect(
		func() -> void:
			_pensar_gesto(SubtitulosDeLosGestos.al_usar_el_router(corte.estado(), _wifi.estado()))
			_wifi.accionar()
	)
	_mostrar_el_wifi()


func _mostrar_el_wifi() -> void:
	_router.mostrar(_wifi.luces())
	_pantalla_del_celular.barra_de_estado().mostrar_el_wifi(_wifi.hay_wifi())


func _cablear_las_preferencias(pausa: ControlDePausa) -> void:
	var ajuste := AjusteDePreferencias.new()
	add_child(ajuste)
	var preferencias := ajuste.cargar_y_aplicar()
	_jugador.ajustar_sensibilidad(preferencias.sensibilidad_del_giro())
	var menu: MenuDePausa = get_node("Interfaz/MenuDePausa")
	var configuraciones := menu.configuraciones()
	configuraciones.preparar(preferencias)
	configuraciones.preferencias_cambiadas.connect(ajuste.previsualizar)
	configuraciones.preferencias_confirmadas.connect(ajuste.cambiar)
	configuraciones.controles_cambiados.connect(ajuste.previsualizar)
	configuraciones.preferencias_cambiadas.connect(
		func(nuevas: Preferencias) -> void:
			_jugador.ajustar_sensibilidad(nuevas.sensibilidad_del_giro())
	)
	pausa.configuraciones = configuraciones
	pausa.cierre_de_configuraciones_pedido.connect(menu.cerrar_configuraciones)


## Los logros desde la pausa: la pantalla lee la misma instancia que el juego va actualizando. Esc
## la cierra sin reanudar.
func _cablear_los_logros(pausa: ControlDePausa) -> void:
	var menu: MenuDePausa = get_node("Interfaz/MenuDePausa")
	var pantalla := menu.pantalla_de_logros()
	var caso := CasoDeInvestigacion.de_la_partida()
	pantalla.preparar(ArranqueDePrueba.logros_a_mostrar(_prueba, _logros, caso), caso)
	pausa.logros = pantalla
	pausa.cierre_de_logros_pedido.connect(menu.cerrar_logros)


## Cada noche arranca sin tareas cumplidas, cada caja del depósito llena y la góndola
## completa salvo lo que esa jornada hace faltar.
##
## **Varios specs de la pila escribieron esta función por separado, cada uno con la parte que le
## importaba, y la unión las junta acá**: es la misma apertura y no una por tarea, y se conecta
## una sola vez —conectar `jornada_abierta` dos veces es un error de Godot—. El inventario se
## arma en este lado y no en el `Repositor` porque «con cuánta mercadería arranca una jornada»
## es una regla del juego, y `Apertura` es donde tiene test.
func _al_abrir_la_jornada(jornada: int) -> void:
	_partida.memoria.abrir_nueva_noche()
	_tiempo_energia_restante = 0.0
	_multiplicador_energia = 1.0
	_acumulador_termico = 0.0
	_aviso_heladera_rota_dado = false
	_jugador.ajustar_energia(1.0)
	_salida.reiniciar()
	_salida_preparada = false
	(get_node("Interfaz/PilaDeNotificaciones") as PilaDeNotificaciones).vaciar()
	_jornada_del_celular = jornada
	_celular.abrir_jornada(jornada, _condiciones_del_jefe())
	var con_quejas := Apertura.pide(jornada, Tarea.Tipo.RESPONDER_QUEJAS)
	_respondedor.arrancar(QuejasDeLaJornada.de_la_partida(_partida.semilla) if con_quejas else null)
	_pantalla_de_la_computadora.ofrecer_el_celular(con_quejas)
	_pantalla_del_celular.mostrar_recordatorio(true)
	# Primero que nada, y por eso antes de `limpiar()`: lo que quedó en la mano cuelga del
	# jugador, así que devolverlo a su lugar le escribiría la posición relativa a la mano y la
	# caja terminaría flotando pegada al cuerpo toda la noche siguiente. Y antes, el examen: lo
	# examinado cuelga de la cara, y vaciar las manos lo dejaría apuntando a un nodo que ya no
	# está ahí.
	_jugador.examen.terminar()
	# Un pensamiento a medio desvanecer tampoco pasa a la noche nueva.
	_vaciar_cola_de_pensamientos()
	_hud.vaciar_subtitulo()
	_agarre.vaciar_las_manos()
	for de_una_pista: ObjetoAgarrable in [_colilla, _nota, _documento, _palanca, _llave]:
		_ubicar_lo_de_una_pista(de_una_pista, jornada)
	_caja.arrancar(GeneradorDeTickets.para_la_jornada(jornada, _partida.numeros_de_ticket))
	_puesto_de_la_caja.limpiar()
	_jugador.ubicar(_arranque)
	(get_node("Estructura/NotasDelAlmacen") as NotasDelLocal).declarar_tareas(
		_partida.obligatorias()
	)
	# **Un solo inventario para las dos obligatorias**: reponer lo llena y la ventanilla lo
	# vacía. Construir uno por tarea daría dos stocks del mismo producto, y las dos ventanas
	# dirían números distintos sin que nada se ponga en rojo. Cuántos casilleros tiene la fila
	# de adelante de cada tanda lo mide el puesto sobre el modelo; cuáles abren vacíos, la jornada.
	var compradores: Array[Comprador] = compradores_de_la_apertura.call(jornada)
	for comprador: Comprador in compradores:
		comprador.pistas_activas = _partida.expediente.pistas_activas(jornada)
	_cajas_vacias = Apertura.cajas_vacias_de_la_jornada(jornada, compradores, _partida.semilla)
	_pedido = PedidoAlProveedor.new(jornada, _partida.expediente.pistas_activas(jornada))
	_pantalla_del_celular.pedido = _pedido
	_reposicion_manual.limpiar()
	_reposicion_manual.seleccionar_disposicion(jornada)
	mostrar_las_bandejas(get_node("Estructura"), _reposicion_manual.es_de_prueba())
	LotesDeExhibidos.consolidar(get_node("Estructura"))
	mostrar_el_freezer(get_node("Estructura"), _reposicion_manual.es_de_prueba())
	var productos := Catalogo.de_la_jornada(jornada)
	var vacios := Apertura.vacios_de_la_jornada(
		jornada,
		compradores,
		_reposicion_manual.tandas(),
		azar_de_la_apertura,
		_reposicion_manual.posiciones(),
		_cajas_vacias
	)
	var inventario := Apertura.inventario_con_faltantes(
		Apertura.faltantes_de(vacios), _reposicion_manual.casilleros(), productos, _cajas_vacias
	)
	_repositor.arrancar(
		Estante.new(
			inventario,
			productos,
			vacios,
			AnomaliasDeLaJornada.contenidos_de_las_cajas(jornada),
			Apertura.vencidos_de_la_jornada(
				jornada, _reposicion_manual.casilleros(), azar_de_la_apertura
			)
		)
	)
	_reposicion_manual.preparar()
	_contenedor.reiniciar()
	var atender := TareaDeAtender.new(compradores, inventario)
	_atenciones.arrancar(atender)
	_computadora.arrancar(
		RegistroDeVentas.new(Catalogo.de_la_jornada(jornada), atender), con_quejas
	)
	# El piso se rehace cada noche: guardar el estado entre jornadas está fuera de alcance, y una
	# sola instancia dejaría el local limpio de anoche y la obligatoria cumplida sola.
	_limpiador.arrancar(PisoDelLocal.de_la_jornada(jornada))
	_recolector.arrancar(
		TareaDeLaBasura.de_la_jornada(jornada), TareaDeLosVencidos.de_la_jornada(jornada)
	)
	# La apertura restaura los cuerpos antes de pintar sólo los tachos declarados.
	for indice in _bolsas.size():
		var bolsa: ObjetoAgarrable = _bolsas[indice]
		bolsa.volver_a_su_lugar()
		bolsa.freeze = true
		for forma: CollisionShape3D in bolsa.find_children("*", "CollisionShape3D", true, false):
			forma.disabled = true
		var tacho := _tachos()[indice]
		tacho.mostrar(bolsa as BolsaDeBasura, _recolector.tarea().tiene_bolsa(tacho.tacho))
	_disponer_las_cajas_del_proveedor(jornada)
	var poses: Dictionary[Node3D, Transform3D] = {}
	if is_instance_valid(_pallets_de_entrega):
		_pallets_de_entrega.queue_free()
		_pallets_de_entrega = null
	var llegadas := Apertura.productos_con_cajas_apiladas(jornada)
	if not llegadas.is_empty():
		var madera := (
			$Estructura.find_child("deposito_pallet_fondo_0_0", true, false) as MeshInstance3D
		)
		_pallets_de_entrega = PALLETS_DE_ENTREGA.instantiate()
		add_child(_pallets_de_entrega)
		var pallets: Array[MeshInstance3D] = _pallets_de_entrega.call(
			"disponer", madera, $Estructura/porton, $Estructura/SueloSolido/Fondo
		)
		# Las etiquetas dan la espalda al portón: miran a quien entra al depósito.
		var centro := Vector3.ZERO
		for pallet: MeshInstance3D in pallets:
			centro += pallet.global_position / pallets.size()
		var frente := centro - ($Estructura/porton as Node3D).global_position
		frente.y = 0.0
		var cajas_nuevas: Array[Node3D] = []
		for caja: CajaDeProductosDelDeposito in _cajas_de_productos:
			if caja.producto in llegadas:
				cajas_nuevas.append(caja)
		poses = PilaDelDeposito.poses(cajas_nuevas, pallets, frente)
	var fijas: Dictionary[Producto.Id, Transform3D] = {}
	for caja: CajaDeProductosDelDeposito in poses:
		fijas[caja.producto] = poses[caja]
	var organizadas := OrganizacionDelDeposito.abrir(
		_cajas_del_deposito(inventario), _partida.poses_de_las_cajas, _repisas_del_deposito(), fijas
	)
	for caja: CajaDeProductosDelDeposito in _cajas_de_productos:
		caja.declarar_origen(organizadas[caja.producto])
		caja.volver_a_su_lugar()
		_mostrar_caja(caja, _hay_en_el_deposito(inventario, caja))
	_pedir_revision_del_deposito()
	# Los útiles de limpieza van por lo mismo que las cajas: se trasladan, y la noche siguiente
	# arrancaría con la mopa y el balde donde los dejó la anterior. Vacío y seca los deja el piso
	# nuevo, que el limpiador recibe arriba y el puesto pinta abajo.
	for util: ObjetoAgarrable in _utiles_de_limpieza:
		util.volver_a_su_lugar()
		if not AnomaliasDeLaJornada.util_disponible(util.datos.id, jornada):
			util.hide()
			util.freeze = true
			util.collision_layer = 0
			util.collision_mask = 0
	var puerta_del_cuartito: PuertaDelLocal = $Estructura/puerta_limpieza/CuerpoDeLaHoja
	var trabada := PuertasTrabadas.cuartito_trabado(jornada)
	puerta_del_cuartito.traba = (
		PuertaDelLocal.Traba.PUERTA if trabada else PuertaDelLocal.Traba.NINGUNA
	)
	puerta_del_cuartito.identidad = SubtitulosAlExaminar.CUARTITO_CERRADO if trabada else &""
	for puerta: PuertaDelLocal in _puertas:
		puerta.cerrar_de_golpe()
	_tapa_del_contenedor.reiniciar()
	_audio.arrancar_el_ambiente()
	_limpieza.reiniciar()
	_estante.mostrar(0)
	_salida_preparada = true
	_revisar_la_salida()


func _hay_en_el_deposito(inventario: Inventario, caja: CajaDeProductosDelDeposito) -> bool:
	if caja.producto in _cajas_vacias:
		return true
	return inventario.unidades(Catalogo.de(caja.producto), Inventario.Ubicacion.DEPOSITO) > 0


func _cajas_del_deposito(inventario: Inventario) -> Array[OrganizacionDelDeposito.Caja]:
	var cajas: Array[OrganizacionDelDeposito.Caja] = []
	for caja: CajaDeProductosDelDeposito in _cajas_de_productos:
		cajas.append(
			OrganizacionDelDeposito.Caja.new(
				caja.producto,
				caja.media(),
				caja.pose_de_estanteria(),
				_hay_en_el_deposito(inventario, caja)
			)
		)
	return cajas


## El proveedor deja sus dos cajas junto al portón sólo en la jornada que lo declara el dominio, y
## la noche siguiente ya no están.
func _disponer_las_cajas_del_proveedor(jornada: int) -> void:
	if is_instance_valid(_cajas_del_proveedor):
		remove_child(_cajas_del_proveedor)
		_cajas_del_proveedor.queue_free()
		_cajas_del_proveedor = null
	if Apertura.hay_cajas_del_proveedor(jornada):
		_cajas_del_proveedor = CAJAS_DEL_PROVEEDOR.instantiate()
		add_child(_cajas_del_proveedor)


func _repisas_del_deposito() -> Array[AABB]:
	var repisas: Array[AABB] = []
	var pallets := get_node("Estructura").find_children(
		"deposito_pallet_*", "MeshInstance3D", true, false
	)
	for pallet: MeshInstance3D in pallets:
		repisas.append(pallet.global_transform * pallet.get_aabb())
	return repisas


func _poses_de_las_cajas() -> Dictionary[Producto.Id, Transform3D]:
	var poses: Dictionary[Producto.Id, Transform3D] = {}
	for caja: CajaDeProductosDelDeposito in _cajas_de_productos:
		poses[caja.producto] = caja.global_transform
	return poses


func _mostrar_caja(caja: CajaDeProductosDelDeposito, presente: bool) -> void:
	var original := _presencias_de_las_cajas[caja]
	caja.visible = presente and original.visible
	caja.collision_layer = original.capa if presente else 0
	caja.collision_mask = original.mascara if presente else 0
	if presente and original.interactuable:
		caja.add_to_group(ReglasDelJugador.GRUPO_INTERACTUABLE)
	else:
		caja.remove_from_group(ReglasDelJugador.GRUPO_INTERACTUABLE)


func _clientes_mal_atendidos() -> int:
	var atender := _atenciones.tarea()
	return 0 if atender == null else atender.mal_atendidos()


func _revisar_la_salida() -> void:
	if not _salida_preparada:
		return
	(get_node("Interfaz/PilaDeNotificaciones") as PilaDeNotificaciones).actualizar_salida(
		_puede_salir()
	)


func _al_iniciar_el_cierre() -> void:
	_salida_preparada = false
	_revisar_orden_del_deposito()


func _puede_salir() -> bool:
	return (
		_salida_preparada
		and _reloj.corriendo()
		and CierreAnticipado.corresponde(
			_partida.jornada(),
			_partida.obligatorias(),
			_atenciones.tarea(),
			_computadora.registro()
		)
	)


func _salir_por_la_entrada() -> void:
	if _puede_salir():
		var vista := _jugador.mira()
		var desde := vista.basis.get_euler()
		var malla := _hojas_de_entrada[0].hoja
		var pantalla := get_viewport().get_visible_rect().size
		var hacia := PoseDeLaVista.frontal_al_vano(
			_hojas_de_entrada[0].eje_de_la_bisagra.global_position,
			_hojas_de_entrada[1].eje_de_la_bisagra.global_position,
			vista.origin,
			malla.get_aabb().size.y * malla.global_basis.get_scale().y,
			get_viewport().get_camera_3d().fov,
			pantalla.x / pantalla.y
		)
		_salida.iniciar(PoseDeLaVista.new(vista.origin, Vector2(desde.y, desde.x)), hacia)


##
## La partida ya anotó la noche cuando esta señal llega: la devolución lee sus cuentas, y sus
## obligatorias son **las mismas instancias** que el turno estuvo contando toda la noche.
func _al_cerrar_la_jornada(jornada: int, _cumplidas: int) -> void:
	_jornada_del_celular = jornada
	_ganar_los_logros_del_cierre(jornada)
	_gestos.descartar()
	_vaciar_cola_de_pensamientos()
	var persiana: PersianaDeLaNoche = get_node("Interfaz/PersianaDeLaNoche")
	persiana.bajar()
	_celular.cerrar_jornada()
	_pantalla_del_celular.retener_los_no_leidos()
	_pantalla_del_celular.mostrar_recordatorio(false)
	_audio.callar_la_musica()
	var devolucion := DevolucionDelJefe.new(jornada, _partida)
	# Sin esto el celular es inalcanzable jugando: el jugador clava el puntero en el centro cada
	# cuadro. La suspensión suelta el cursor sola.
	_jugador.suspender()
	if not devolucion.por_el_celular():
		await _seguir_sin_celular(devolucion)
		return
	# Una conexión por devolución: un segundo despacho no encuentra a nadie, y no abre dos noches
	# ni carga el menú dos veces.
	_pantalla.devolucion_despachada.connect(_al_despachar_la_devolucion, CONNECT_ONE_SHOT)
	persiana.persiana_bajada.connect(
		_esperar_para_subir_el_celular.bind(devolucion), CONNECT_ONE_SHOT
	)


func _esperar_para_subir_el_celular(devolucion: DevolucionDelJefe) -> void:
	_devolucion_en_espera = devolucion
	_espera_del_celular = 0.0
	_ultimo_cuadro_usec = int(_ahora.call())


func _seguir_sin_celular(devolucion: DevolucionDelJefe) -> void:
	var persiana: PersianaDeLaNoche = get_node("Interfaz/PersianaDeLaNoche")
	await persiana.persiana_bajada
	if _partida.terminada():
		_mostrar_las_instrucciones(devolucion.mensajes_fechados())
		return
	await _preparar_lo_postergado()
	persiana.terminar()
	_seguir()


func _al_comenzar_las_instrucciones() -> void:
	if _partida.terminada():
		_terminar_la_partida()
	else:
		anunciar_la_noche()


## Qué hace cada opción de la devolución. Cuáles se ofrecen lo decidió ella; acá sólo se busca
## la acción de la elegida. Las noches con reflexión pasan antes por las notas.
func _al_despachar_la_devolucion(opcion: DevolucionDelJefe.Opcion) -> void:
	if opcion == DevolucionDelJefe.Opcion.CONTINUAR and _partida.reflexion != null:
		_empezar_la_reflexion()
		return
	_salir_del_cierre(opcion)


func _salir_del_cierre(opcion: DevolucionDelJefe.Opcion) -> void:
	_pantalla.cerrar()
	if opcion == DevolucionDelJefe.Opcion.VER_EL_FINAL:
		_mostrar_el_final()
		return
	if opcion == DevolucionDelJefe.Opcion.CONTINUAR:
		# La noche siguiente espera al celular fuera de pantalla, con el jugador suspendido.
		_jugador.suspender()
		await _pantalla_del_celular.celular_bajado
		await _preparar_lo_postergado()
	(get_node("Interfaz/PersianaDeLaNoche") as PersianaDeLaNoche).terminar()
	var acciones: Dictionary[DevolucionDelJefe.Opcion, Callable] = {
		DevolucionDelJefe.Opcion.CONTINUAR: _seguir,
		DevolucionDelJefe.Opcion.VOLVER_AL_MENU: _ir_al_menu,
	}
	acciones[opcion].call()


## La palanca o la llave abrió la oficina de Enrique: la jornada y la partida terminan en ese
## momento, sin cierre ni devolución, y el final se muestra en el mismo paso (BR-SHF-060,
## BR-SHF-061). Si la partida no lo acepta, la puerta ya se abrió y nada más cambia.
func _al_forzar_la_puerta_del_jefe() -> void:
	var llevado: ObjetoDelAlmacen = _agarre.manos().sostenido()
	if llevado == null or not _partida.abrir_la_oficina_del_jefe(llevado.id, _reloj.hora()):
		return
	_reloj.retener()
	_gestos.descartar()
	_vaciar_cola_de_pensamientos()
	_audio.callar_la_musica()
	_jugador.suspender()
	_enlace_de_guardado.guardar()
	_anotar_el_final()
	(get_node("Interfaz/PersianaDeLaNoche") as PersianaDeLaNoche).mostrar_baja()
	_mostrar_el_final()


## El final de la partida: su epílogo, si lo tiene, y después su pantalla (BR-SHF-072). La pantalla
## de final se pone debajo del negro cuando el epílogo termina de cerrarse.
func _mostrar_el_final() -> void:
	# La devolución suelta el celular antes de llegar acá, y eso reanuda al jugador.
	_jugador.suspender()
	_pantalla_del_celular.mostrar_recordatorio(false)
	var placas := EpilogosDeLosFinales.placas_de(FinalConPantalla.de(_partida))
	if placas.is_empty():
		_mostrar_la_pantalla_del_final()
		return
	var epilogo: PantallaDeEpilogo = PANTALLA_DE_EPILOGO.instantiate()
	add_child(epilogo)
	(get_node("Interfaz/ControlDePausa") as ControlDePausa).epilogo = epilogo
	epilogo.terminado.connect(_mostrar_la_pantalla_del_final, CONNECT_ONE_SHOT)
	epilogo.mostrar(placas)


## La persiana sigue baja: la pantalla de final se dibuja encima, y sus dos botones salen al menú o
## a una partida nueva (BR-SHF-073).
func _mostrar_la_pantalla_del_final() -> void:
	var pantalla: PantallaDeFinal = PANTALLA_DE_FINAL.instantiate()
	add_child(pantalla)
	(get_node("Interfaz/ControlDePausa") as ControlDePausa).pantalla_del_final = pantalla
	pantalla.volver_al_menu_pedido.connect(func() -> void: _ir_al_menu.call())
	pantalla.nueva_partida_pedida.connect(_comenzar_nueva_partida)
	pantalla.mostrar(FinalConPantalla.de(_partida))


## Terminada la partida sin devolución por el celular: con pantalla de final se muestra, y sin ella
## se vuelve al menú.
func _terminar_la_partida() -> void:
	if FinalConPantalla.de(_partida) == FinalConPantalla.Cual.NINGUNO:
		_ir_al_menu.call()
	else:
		_mostrar_el_final()


func _preparar_lo_postergado() -> void:
	var siguiente := _partida.jornada()
	var pendientes: Array[Node3D] = []
	for util: ObjetoAgarrable in _utiles_de_limpieza:
		if PreparacionDeLosUtiles.por_preparar(util.datos.id, _jornada_preparada, siguiente):
			pendientes.append(util)
	var con_corte := (
		siguiente == AnomaliasDeLaJornada.JORNADA_DEL_CORTE and _jornada_preparada != siguiente
	)
	if not pendientes.is_empty() or con_corte:
		var capa := CanvasLayer.new()
		var persiana: PersianaDeLaNoche = get_node("Interfaz/PersianaDeLaNoche")
		capa.layer = persiana.layer + 1
		var pantalla: PantallaDeCarga = PANTALLA_DE_CARGA.instantiate()
		pantalla.presentacion = PantallaDeCarga.Presentacion.ENTRE_NOCHES
		capa.add_child(pantalla)
		add_child(capa)
		_preparando_entre_noches = true
		_publicar_estado_web()
		pantalla.mostrar()
		pantalla.pintar(0.0)
		await get_tree().process_frame
		await get_tree().process_frame
		if not pendientes.is_empty():
			await _calentar_entre_noches(pantalla, _calentar_copias.bind(pendientes))
		if con_corte:
			await _calentar_entre_noches(pantalla, _calentar_la_oscuridad)
		pantalla.ocultar()
		capa.queue_free()
		_preparando_entre_noches = false
		_publicar_estado_web()
	# Recién al terminar: un calentamiento cortado no deja la jornada como preparada.
	_jornada_preparada = siguiente


func _calentar_entre_noches(pantalla: PantallaDeCarga, pedido: Callable) -> void:
	var calentamiento := CalentamientoDeShaders.new()
	add_child(calentamiento)
	calentamiento.avanzo.connect(pantalla.pintar)
	pedido.call(calentamiento)
	await calentamiento.terminado
	calentamiento.queue_free()


func _calentar_copias(calentamiento: CalentamientoDeShaders, cuerpos: Array[Node3D]) -> void:
	calentamiento.calentar_copias(self, cuerpos)


func _calentar_la_oscuridad(calentamiento: CalentamientoDeShaders) -> void:
	calentamiento.calentar_a_oscuras(self, _corte.ensayar)


## La jornada abre detrás de la entrada; el control vuelve cuando la persiana termina de subir.
func _seguir() -> void:
	_ciclo.abrir_la_jornada()
	_entrar_a_la_jornada()


## Continuar desde el menú: un cierre guardado con su reflexión pendiente vuelve a ella sin
## entregar otra vez la devolución; si no, entra a la jornada guardada.
## Los útiles que esta carga no prepara: sus variantes las compila otra noche.
## La noche del corte también se carga a oscuras. Protocolo con `CalentamientoDeShaders`.
func oscuridad_por_preparar() -> Callable:
	if _partida.jornada() != AnomaliasDeLaJornada.JORNADA_DEL_CORTE:
		return Callable()
	return _corte.ensayar


func cuerpos_sin_copias() -> Array[Node3D]:
	var sin_copias: Array[Node3D] = []
	for util: ObjetoAgarrable in _utiles_de_limpieza:
		if not PreparacionDeLosUtiles.se_prepara(util.datos.id, _partida.jornada()):
			sin_copias.append(util)
	return sin_copias


func retomar_la_partida() -> void:
	if _nube != null:
		_nube.registrar_actividad(true)
	if _partida.reflexion == null:
		_celular.dar_por_leidos_los_anteriores_a(_partida.jornada())
		_entrar_a_la_jornada()
		return
	_jugador.suspender()
	_pantalla_del_celular.mostrar_recordatorio(false)
	(get_node("Interfaz/PersianaDeLaNoche") as PersianaDeLaNoche).mostrar_baja()
	_jornada_del_celular = _partida.reflexion.jornada()
	_celular.bandeja().abrir_jornada(_jornada_del_celular, _condiciones_del_jefe())
	_celular.dar_por_leidos_los_anteriores_a(_partida.jornada())
	_pantalla.visible = true
	_empezar_la_reflexion()


## El celular pasa de la devolución a las notas sin bajar, y el recuadro espera a que llegue.
func _empezar_la_reflexion() -> void:
	var reflexion := _partida.reflexion
	reflexion.empezar()
	_celular.mostrar_fijo(Conversacion.Interlocutor.NOTAS)
	_pantalla_del_celular.desplazar_a_la_izquierda()
	await _pantalla_del_celular.celular_desplazado
	_hipotesis.mostrar(reflexion)


func _al_continuar_la_reflexion(identidad: String) -> void:
	var reflexion := _partida.reflexion
	if reflexion == null or not reflexion.continuar(identidad):
		return
	if reflexion.etapa() == ReflexionDeCierre.Etapa.ESPERA:
		_ultimo_reflexion_usec = int(_ahora.call())
	_anotar_el_paso()
	_hipotesis.mostrar(reflexion)


func _al_elegir_la_hipotesis(identidad: String) -> void:
	var reflexion := _partida.reflexion
	if reflexion == null or reflexion.elegir(identidad) != ReflexionDeCierre.Eleccion.ACEPTADA:
		return
	if reflexion.etapa() == ReflexionDeCierre.Etapa.ESPERA:
		_ultimo_reflexion_usec = int(_ahora.call())
	_anotar_el_paso()
	_hipotesis.mostrar(reflexion)


func _navegar_las_hipotesis(adelante: bool) -> void:
	var reflexion := _partida.reflexion
	if reflexion != null and (reflexion.siguiente() if adelante else reflexion.anterior()):
		_hipotesis.mostrar(reflexion)


## La nota llega al chat y el guardado la conserva antes de dejar el cierre.
func _anotar_el_paso() -> void:
	for nota: Mensaje in _partida.expediente.mensajes_de_notas():
		_celular.recibir(Conversacion.Interlocutor.NOTAS, nota)
	_enlace_de_guardado.guardar()


func _terminar_la_reflexion() -> void:
	_hipotesis.ocultar()
	_salir_del_cierre(DevolucionDelJefe.Opcion.CONTINUAR)


func empezar_partida_nueva() -> void:
	if _nube != null:
		_nube.registrar_actividad(true)
		# La copia de la nube la borra el almacén que empieza. El menú y el almacén que se van se
		# liberan, y un pedido en vuelo muere con ellos.
		_nube.borrar_la_partida()
	_entrar_a_la_jornada()


func _condiciones_del_jefe() -> Array[StringName]:
	return CondicionesDelJefe.elegidas(_partida.noches_de_prueba)


## Las instrucciones conservan el presupuesto completo, y su «OK» usa la misma entrada que seguir.
func _entrar_a_la_jornada() -> void:
	var instrucciones := InstruccionesDelJefe.de_la_jornada(
		GUION_DEL_JEFE.mensajes, _partida.jornada(), _condiciones_del_jefe()
	)
	if instrucciones.is_empty():
		anunciar_la_noche()
		return
	_mostrar_las_instrucciones(instrucciones)


func _mostrar_las_instrucciones(mensajes: Array[Mensaje]) -> void:
	_reloj.retener()
	_jugador.suspender()
	_pantalla_del_celular.mostrar_recordatorio(false)
	(get_node("Interfaz/PersianaDeLaNoche") as PersianaDeLaNoche).mostrar_baja()
	_instrucciones.mostrar(mensajes)


func anunciar_la_noche() -> void:
	_pantalla_del_celular.mostrar_recordatorio(true)
	var persiana: PersianaDeLaNoche = get_node("Interfaz/PersianaDeLaNoche")
	_reloj.retener()
	_jugador.suspender()
	persiana.persiana_subida.connect(_al_subir_la_persiana, CONNECT_ONE_SHOT)
	persiana.anunciar(_partida.jornada())


func _al_subir_la_persiana(_jornada: int) -> void:
	_pantalla_del_celular.soltar_los_no_leidos()
	_reloj.soltar()
	_jugador.reanudar()
	# El turno arranca acá y no al abrir la jornada: una copia que el menú descarta también la abre.
	_arranque_de_prueba.aplicar(_prueba, _reloj, _partida.jornada())


## Deja la partida y carga el menú de inicio. No abre ninguna jornada.
func volver_al_menu() -> void:
	get_tree().change_scene_to_file(ESCENA_DEL_MENU)


## Lo mismo que «Nuevo juego» del menú: borra el guardado y arranca en la jornada 1.
func _comenzar_nueva_partida() -> void:
	Guardado.new().borrar()
	_ir_a_la_partida_nueva.call()


## Sin pasar por el menú: retira y libera este almacén antes de instanciar el nuevo en el cuadro
## siguiente, evitando que coexistan dos árboles completos en memoria.
func abrir_partida_nueva() -> void:
	if _reiniciando_partida or not is_inside_tree():
		return
	var arbol := get_tree()
	var ruta := scene_file_path
	if ruta.is_empty():
		push_error("Almacen sin archivo de escena para abrir partida nueva")
		return
	_reiniciando_partida = true
	var id_anterior := get_instance_id()
	if arbol.current_scene == self:
		arbol.current_scene = null
	queue_free()
	var padre := get_parent()
	if padre != null:
		padre.remove_child(self)
	arbol.process_frame.connect(
		_instanciar_partida_nueva.bind(arbol, ruta, id_anterior), CONNECT_ONE_SHOT
	)


## Callback estático del relevo: no retiene referencia a la instancia anterior y espera a que
## `queue_free()` la libere por completo antes de instanciar el nuevo almacén.
static func _instanciar_partida_nueva(arbol: SceneTree, ruta: String, id_anterior: int) -> void:
	if is_instance_id_valid(id_anterior):
		arbol.process_frame.connect(
			_instanciar_partida_nueva.bind(arbol, ruta, id_anterior), CONNECT_ONE_SHOT
		)
		return
	arbol.paused = false
	var escena := load(ruta) as PackedScene
	if escena == null:
		push_error("No se pudo cargar la escena del almacén: %s" % ruta)
		return
	var nuevo: Node = escena.instantiate()
	arbol.root.add_child(nuevo)
	nuevo.call("empezar_partida_nueva")
	arbol.current_scene = nuevo


func _estados_del_cierre() -> Array[ReglasDelCierre.Estado]:
	var candidatos: Array[Node3D] = []
	candidatos.append_array(_cajas_de_productos)
	for util: ObjetoAgarrable in _utiles_de_limpieza:
		if AnomaliasDeLaJornada.util_disponible(util.datos.id, _limpiador.piso().jornada()):
			candidatos.append(util)
	candidatos.append_array(_bolsas)
	candidatos.append_array(_reposicion_manual.unidades_sueltas())
	candidatos.append_array(_puesto_de_la_caja.tickets_en_el_mundo())
	var sostenido := _agarre.cuerpo_sostenido()
	if (
		sostenido != null
		and sostenido.get("datos") is UnidadDeProducto
		and not candidatos.has(sostenido)
	):
		candidatos.append(sostenido)
	var tirados := _contenedor.tirados()
	var estados: Array[ReglasDelCierre.Estado] = []
	for nodo: Node3D in candidatos:
		if not is_instance_valid(nodo) or nodo.is_queued_for_deletion() or tirados.has(nodo):
			continue
		if nodo.has_meta(&"recibido_por_comprador"):
			continue
		var clase := ReglasDelCierre.Clase.OTRO
		if _bolsas.has(nodo):
			clase = ReglasDelCierre.Clase.BOLSA
		elif nodo is CajaDeProductosDelDeposito:
			clase = ReglasDelCierre.Clase.CAJA
		elif nodo is UtilDeLimpieza:
			clase = ReglasDelCierre.Clase.UTIL_DE_LIMPIEZA
		elif nodo.get("datos") is UnidadDeProducto:
			clase = ReglasDelCierre.Clase.UNIDAD_SUELTA
		var contenedor := _contenedor_del_util(nodo, sostenido)
		var en_mano: bool = nodo == sostenido or (contenedor != null and contenedor == sostenido)
		var ubicacion := contenedor.global_position if contenedor != null else nodo.global_position
		var datos := nodo.get("datos") as ObjetoDelAlmacen
		estados.append(
			ReglasDelCierre.Estado.new(
				clase,
				_habitaciones.de(ubicacion),
				en_mano,
				datos.id if datos != null else ObjetoDelAlmacen.SIN_ID,
				ReglasDelCierre.esta_eximido(datos, _levanta_una_pista(datos)),
				datos != null and datos.vencido
			)
		)
	return estados


func _contenedor_del_util(nodo: Node3D, sostenido: Node3D) -> UtilDeLimpieza:
	if sostenido is UtilDeLimpieza and (sostenido as UtilDeLimpieza).lleva_a(nodo):
		return sostenido as UtilDeLimpieza
	for util: ObjetoAgarrable in _utiles_de_limpieza:
		if (
			is_instance_valid(util)
			and util is UtilDeLimpieza
			and (util as UtilDeLimpieza).lleva_a(nodo)
		):
			return util as UtilDeLimpieza
	return null


func _al_tenir_con(identidad: StringName, _agua: ReglasDeLaLimpieza.Agua) -> void:
	var permitido := (
		_reloj.corriendo()
		and not get_tree().paused
		and not _jugador.suspendido()
		and not _jugador.examen.esta_examinando()
	)
	_partida.anotar_uso_de_poetico(identidad, ReglasDeLaLimpieza.Resultado.BALDE_TENIDO, permitido)


## Los gestos que salen mal piensan (BR-SUB-013), y la mopa berreta sale una vez por partida, sólo
## al secarse en la mano y sin otro texto, diálogo ni cola (BR-SUB-014). Qué se piensa lo decide el
## dominio; acá sólo se traduce.
func _cablear_los_gestos() -> void:
	_recolector.tiro_pedido.connect(
		func(sostenido: ObjetoDelAlmacen, tiro: ReglasDeLaBasura.Tiro) -> void:
			_pensar_gesto(
				SubtitulosDeLosGestos.al_tirar(sostenido, tiro, _levanta_una_pista(sostenido))
			)
	)
	_limpiador.pasada_rechazada.connect(
		func(_lugar: PisoDelLocal.Lugar, motivo: ReglasDeLaLimpieza.Resultado) -> void:
			var se_mojo := _limpiador.piso().mopa().se_mojo()
			_pensar_gesto(SubtitulosDeLosGestos.al_pasar_la_mopa(motivo, se_mojo))
	)
	_limpiador.pasada_dada.connect(
		func(lugar: PisoDelLocal.Lugar) -> void:
			_pensar_gesto(SubtitulosDeLosGestos.al_borrar(lugar))
	)
	_limpiador.mopa_secada.connect(
		func() -> void:
			if _cola_de_pensamientos.is_empty():
				_avanzar_cola_de_pensamientos()
			var mopa_en_la_mano := _jugador.id_en_la_mano() == ReglasDeLaLimpieza.ID_DE_LA_MOPA
			var hay_otro_texto := _hud.hay_subtitulo() or _ventanilla_abierta or _reproduciendo_cola
			_pensar_gesto(_gestos.al_secarse_la_mopa(_partida, mopa_en_la_mano, hay_otro_texto))
	)
	_agarre.objeto_soltado.connect(_vigilar_si_queda_afuera)


func _pensar_gesto(id: SubtitulosDeLosGestos.Id) -> void:
	_pensar_en(
		SubtitulosDeLosGestos.texto(id), Vector3.INF, id != SubtitulosDeLosGestos.Id.MOPA_BERRETA
	)


## Los avisos de acciones duran lo mismo aunque el jugador camine.
func _pensar(texto: String) -> void:
	_pensar_en(texto, Vector3.INF)


## Un texto vacío no cambia la línea (BR-SUB-003). El lugar es contra el que se mide cuánto se
## aleja el jugador (BR-SUB-015); `Vector3.INF` es un pensamiento sin lugar, que dura entero.
## Mientras la ventanilla está abierta o la cola se reproduce, se encola en FIFO salvo que
## `encolar` sea falso (`MOPA_BERRETA`).
func _pensar_en(texto: String, lugar: Vector3, encolar: bool = true) -> void:
	if texto.is_empty():
		return
	if _ventanilla_abierta or _reproduciendo_cola:
		if encolar:
			_cola_de_pensamientos.append({"texto": texto, "lugar": lugar})
		return
	_mostrar_pensamiento(texto, lugar)


func _mostrar_pensamiento(texto: String, lugar: Vector3) -> void:
	_hud.pensar(texto)
	_anclar_en(lugar)


func _al_dialogo_cambiado(abierto: bool) -> void:
	_ventanilla_abierta = abierto
	_detener_el_tiempo_con_las_interfaces()
	if abierto:
		_hud.vaciar_subtitulo()
		_lugar_del_pensamiento = Vector3.INF
		return
	_avanzar_cola_de_pensamientos()


func _avanzar_cola_de_pensamientos() -> void:
	if _ventanilla_abierta or _hud.hay_subtitulo():
		return
	if _cola_de_pensamientos.is_empty():
		_reproduciendo_cola = false
		return
	var siguiente: Dictionary = _cola_de_pensamientos.pop_front()
	_reproduciendo_cola = true
	_mostrar_pensamiento(siguiente["texto"], siguiente["lugar"])


func _vaciar_cola_de_pensamientos() -> void:
	_cola_de_pensamientos.clear()
	_reproduciendo_cola = false


func _anclar_en(lugar: Vector3) -> void:
	_lugar_del_pensamiento = lugar
	if lugar.is_finite():
		_distancia_al_pensar = _jugador.global_position.distance_to(lugar)


## El texto de una entrega tiene el lugar de la figura al decirlo, y no la sigue si se va.
func _decir_entrega(texto: String) -> void:
	if texto.is_empty() or _ventanilla_abierta:
		return
	var ventanilla: PuestoDeVentanilla = $Estructura/Ventanilla
	_hud.decir_comprador(texto)
	_anclar_en(ventanilla.comprador_visible.global_position)
	for identidad: String in PanelDeLaVentanilla.extraer_pistas_de_texto(texto):
		_pedir_pista(identidad, Pista.Canal.COMPRADOR)
		_al_rescatar_pista_memoria(identidad)


## Un producto entregado suena como al apoyarse, en el apoyo de la ventanilla. Va directo al
## reproductor: no pasa por el contador de golpes, que cuenta caídas y esto no cae.
func _sonar_la_entrega(unidad: UnidadDeProducto) -> void:
	var ventanilla: PuestoDeVentanilla = $Estructura/Ventanilla
	_audio.reproductor.pedir(
		EntradaSonora.Evento.OBJETO_SOLTADO, unidad.sonoridad, null, ventanilla.apoyo_de_entregas
	)


func _process(_delta: float) -> void:
	var ahora: int = _ahora.call()
	var transcurrido_celular := maxf(0.0, (ahora - _ultimo_cuadro_usec) / 1000000.0)
	_ultimo_cuadro_usec = ahora
	if _pedido != null and not get_tree().paused:
		_avanzar_el_pedido(ahora)
	if _partida.reflexion != null and not get_tree().paused:
		if _partida.reflexion.etapa() == ReflexionDeCierre.Etapa.ESPERA:
			var transcurrido_reflexion := maxf(0.0, (ahora - _ultimo_reflexion_usec) / 1000000.0)
			_ultimo_reflexion_usec = ahora
			if _partida.reflexion.avanzar(transcurrido_reflexion):
				_terminar_la_reflexion()
		else:
			_ultimo_reflexion_usec = ahora
	if _devolucion_en_espera != null and not get_tree().paused:
		_espera_del_celular += transcurrido_celular
		if DevolucionDelJefe.celular_a_la_vista(_espera_del_celular):
			var devolucion := _devolucion_en_espera
			_devolucion_en_espera = null
			_pantalla.mostrar(devolucion)
	_publicar_estado_web()
	if _reproduciendo_cola and not _ventanilla_abierta and not get_tree().paused:
		if not _hud.hay_subtitulo():
			_avanzar_cola_de_pensamientos()
	if _lugar_del_pensamiento.is_finite():
		var distancia := _jugador.global_position.distance_to(_lugar_del_pensamiento)
		_hud.alejarse(distancia - _distancia_al_pensar)
	if not get_tree().paused and _reloj != null and _reloj.corriendo():
		var paso_real: float = minf(_delta, 0.25)
		_partida.memoria.avanzar_temperatura(paso_real)
		_avanzar_energia_jugador(paso_real)
		_avanzar_temperaturas_de_unidades(paso_real)


func _avanzar_el_pedido(ahora: int) -> void:
	var transcurrido := maxf(0.0, (ahora - _ultimo_pedido_usec) / 1000000.0)
	_ultimo_pedido_usec = ahora
	for respuesta: Mensaje in _pedido.avanzar(transcurrido, _reloj.hora()):
		_celular.recibir(Conversacion.Interlocutor.PROVEEDOR, respuesta)


func _detectar_sonda_web() -> bool:
	if not _en_la_web:
		return false
	# `JavaScriptBridge.eval` devuelve un booleano como `int` (1/0) en Godot Web.
	var respuesta: Variant = _evaluar_js_web.call("window.__sondaInstalada === true")
	if respuesta is bool:
		return respuesta
	return respuesta is int and respuesta == 1


func _evaluar_js_web_nativo(codigo: String) -> Variant:
	return JavaScriptBridge.eval(codigo)


func _publicar_estado_web() -> void:
	if not _sonda_web_activa or not _en_la_web or _reloj == null:
		return
	var respuestas := 0
	for mensaje: Mensaje in _celular.bandeja().mensajes_de(Conversacion.Interlocutor.PROVEEDOR):
		if mensaje.de_quien == PedidoAlProveedor.NOMBRE_DEL_PROVEEDOR:
			respuestas += 1
	var estado := (
		(
			'{"jornada":%d,"corriendo":%s,"en_curso":%s,"hora":"%s","restante":%d,"ritmo":%.2f,'
			+ '"respuestas":%d,"pedido_con_wifi":%s,"carga_entre_noches":%s}'
		)
		% [
			_partida.jornada(),
			"true" if _reloj.corriendo() else "false",
			"true" if _reloj.en_curso() else "false",
			_reloj.hora(),
			roundi(_reloj.tiempo_restante()),
			_reloj.ritmo(),
			respuestas,
			"true" if (_pedido != null and _pedido.hubo_pedido_con_wifi()) else "false",
			"true" if _preparando_entre_noches else "false",
		]
	)
	if estado != _ultimo_estado_web:
		_ultimo_estado_web = estado
		_evaluar_js_web.call("window.__estadoNoche=%s" % estado)


## Lo soltado que queda quieto afuera de las tres habitaciones piensa en la ventana. Se mira
## dónde se queda y no dónde se soltó: puede rebotar y volver a entrar. Si lo vuelven a agarrar
## antes, no piensa nada.
func _vigilar_si_queda_afuera(nodo: Node3D) -> void:
	var jornada := _partida.jornada()
	var datos := nodo.get("datos") as ObjetoDelAlmacen
	var cuerpo := nodo as RigidBody3D
	var esperado := 0.0
	while esperado < SubtitulosDeLosGestos.SEGUNDOS_PARA_QUEDAR_QUIETO:
		await get_tree().physics_frame
		if jornada != _partida.jornada() or not _reloj.corriendo():
			return
		if get_tree().paused:
			continue
		esperado += get_physics_process_delta_time()
		if not is_instance_valid(nodo) or _agarre.manos().sostenido() == datos:
			return
		if cuerpo == null or cuerpo.sleeping or cuerpo.freeze:
			break
	if nodo.has_meta(&"recibido_por_comprador"):
		return
	# Se piensa cuando lo soltado se aquieta, y el jugador ya pudo irse: no tiene lugar.
	var habitacion := _habitaciones.de(nodo.global_position)
	var eximido := ReglasDelCierre.esta_eximido(datos, _levanta_una_pista(datos))
	var sostenido := datos != null and _agarre.manos().sostenido() == datos
	if Logros.y_se_marcho(habitacion, sostenido, eximido):
		_desbloquear(Logros.Logro.Y_SE_MARCHO)
	if habitacion == ReglasDelCierre.Habitacion.AFUERA:
		while _jugador.examen.esta_examinando() or get_tree().paused:
			await get_tree().physics_frame
			if jornada != _partida.jornada() or not _reloj.corriendo():
				return
		_pensar_gesto(SubtitulosDeLosGestos.al_quedar_afuera(datos))


## El jugador pulsó «Enviar»: el pedido sale con el wifi de ahora, y la tarea mira el último con
## wifi. Lo que se pide y cuándo cuenta lo decide `PedidoAlProveedor`.
func _al_enviar_el_pedido() -> void:
	var ahora := int(_ahora.call())
	if _reloj != null and not get_tree().paused:
		_reloj._process(0.0)
	if _pedido != null and not get_tree().paused:
		_avanzar_el_pedido(ahora)
	if _reloj == null or not _reloj.en_curso():
		return
	var mensaje := _pedido.enviar(_wifi.hay_wifi(), _reloj.hora())
	if mensaje != null:
		_celular.recibir(Conversacion.Interlocutor.PROVEEDOR, mensaje)
		_gestor_del_pedido.revisar(_pedido, _cajas_vacias)
		_publicar_estado_web()


func _al_agotar_el_turno(_jornada: int) -> void:
	_partida.poses_de_las_cajas = _poses_de_las_cajas()
	var estados := _estados_del_cierre()
	_partida.clases_de_desorden = ReglasDelCierre.clases_de_desorden(estados, _partida.jornada())
	if ReglasDelCierre.hay_objetos_afuera(estados):
		_partida.anotar_llamado(Partida.Llamado.OBJETO_AFUERA)
	if ReglasDelCierre.hay_bolsa_afuera(estados):
		_partida.bolsa_afuera = true
	_partida.vencido_en_el_local = ReglasDelCierre.hay_vencido_en_el_local(
		estados, _repositor.estante().vencidos.cuantos()
	)
	_partida.vencido_afuera = ReglasDelCierre.hay_vencido_afuera(estados)
	_partida.pedido_equivocado = _pedido != null and _pedido.equivocado(_cajas_vacias)
	if ReglasDelCierre.hay_heladera_abierta(_puertas_de_las_heladeras()):
		_partida.anotar_llamado(Partida.Llamado.HELADERAS_ABIERTAS)
	_partida.memoria.derrame_sin_limpiar_de_la_noche = (
		_limpiador != null
		and _limpiador.piso() != null
		and _limpiador.piso().tiene_derrames_sucios()
	)


func _puertas_de_las_heladeras() -> Dictionary[ReglasDelCierre.Heladera, Puerta]:
	var hojas := {
		ReglasDelCierre.Heladera.PRIMERA:
		$Estructura/heladeranueva/puerta_heladera_0/CuerpoDeLaHoja,
		ReglasDelCierre.Heladera.SEGUNDA:
		$Estructura/heladeranueva_001/puerta_heladera_1/CuerpoDeLaHoja,
		ReglasDelCierre.Heladera.FUERA_DE_SERVICIO:
		$Estructura/heladera_fuera_de_servicio/puerta_heladera_2/CuerpoDeLaHoja,
	}
	var puertas: Dictionary[ReglasDelCierre.Heladera, Puerta] = {}
	for heladera: ReglasDelCierre.Heladera in hojas:
		puertas[heladera] = (hojas[heladera] as PuertaDelLocal).puerta()
	return puertas


func _al_desechar_un_ticket() -> void:
	_partida.anotar_llamado(Partida.Llamado.PAPEL_EN_EL_INODORO)
	_desbloquear(Logros.Logro.REBELDE)


## Lo que se levanta para dar una pista vuelve a su lugar, y queda en el local sólo si el camino
## de esa noche lo activa.
func _ubicar_lo_de_una_pista(objeto: ObjetoAgarrable, jornada: int) -> void:
	objeto.volver_a_su_lugar()
	if _partida.expediente.esta_en_el_local(objeto.datos.id, jornada):
		objeto.process_mode = Node.PROCESS_MODE_INHERIT
	else:
		objeto.hide()
		objeto.collision_layer = 0
		objeto.collision_mask = 0
		objeto.process_mode = Node.PROCESS_MODE_DISABLED


func _levanta_una_pista(datos: ObjetoDelAlmacen) -> bool:
	return datos != null and _partida.expediente.levanta_una_pista(datos.id, _partida.jornada())


func _al_tirar_un_objeto(nodo: Node3D) -> void:
	_reposicion_manual.quitar_del_piso(nodo)
	var datos: ObjetoDelAlmacen = nodo.get("datos")
	if not ReglasDelCierre.esta_eximido(datos, _levanta_una_pista(datos)):
		_partida.anotar_llamado(Partida.Llamado.OBJETO_TIRADO)
		_desbloquear(Logros.Logro.A_LA_BASURA)


func _al_actualizar_el_registro() -> void:
	if Logros.estamos_al_pedo(_computadora.registro()):
		_desbloquear(Logros.Logro.ESTAMOS_AL_PEDO)


func _al_descubrir_una_pista(pista: Pista) -> void:
	if _logros.descubrir_pista(pista.identidad):
		_guardar_los_logros()


## Los logros que decide el cierre de la noche, y el final si la partida terminó. Un logro ganado
## acá se avisa después de que el cierre vació los avisos de la noche.
func _ganar_los_logros_del_cierre(jornada: int) -> void:
	if Logros.talon_de_aquiles(_partida.antecedentes()):
		_desbloquear(Logros.Logro.MI_TALON_DE_AQUILES)
	if Logros.pesima_primera_impresion(_partida.final(), jornada):
		_desbloquear(Logros.Logro.PESIMA_PRIMERA_IMPRESION)
	_anotar_el_final()


## Lo que gana toda partida que termina, la cierre la noche o la oficina de Enrique.
func _anotar_el_final() -> void:
	var final := _partida.final()
	if Logros.empleado_ejemplar(final, _partida.legajo().medios()):
		_desbloquear(Logros.Logro.EMPLEADO_EJEMPLAR)
	if _logros.alcanzar_final(final):
		_guardar_los_logros()


## Sólo la web tiene cuenta, y el arranque de prueba de la URL no sincroniza nada.
func _armar_la_nube() -> TraductorDeLaNube:
	var transporte := TransporteDeLaNube.new()
	add_child(transporte)
	var nube := TraductorDeLaNube.new()
	add_child(nube)
	nube.preparar(
		transporte,
		ArchivoDeSesion.new(),
		Guardado.new(),
		_archivo_de_logros,
		OS.has_feature("web") and _prueba == null
	)
	return nube


func _guardar_los_logros() -> void:
	_archivo_de_logros.escribir(_logros)
	_nube.subir_los_logros(_logros)


## Una sola vez por logro: lo ya ganado no avisa ni escribe.
func _desbloquear(logro: Logros.Logro) -> void:
	if not _logros.desbloquear(logro):
		return
	_guardar_los_logros()
	var avisos: PilaDeNotificaciones = get_node("Interfaz/PilaDeNotificaciones")
	avisos.avisar_logro(logro)


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_IN and _nube != null:
		_nube.revisar_vencimiento()
	elif que == NOTIFICATION_PAUSED or que == NOTIFICATION_UNPAUSED:
		var ahora := int(_ahora.call())
		_ultimo_cuadro_usec = ahora
		_ultimo_pedido_usec = ahora
		_ultimo_reflexion_usec = ahora


func _input(evento: InputEvent) -> void:
	if _nube != null and TraductorDeLaNube.es_gesto_de_entrada(evento):
		_nube.registrar_actividad()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(Celular.ACCION) and not evento.is_echo():
		get_viewport().set_input_as_handled()
		_alternar_el_celular()


func _alternar_el_celular() -> void:
	# Con la computadora abierta, Q alterna la pantalla conjunta y no el celular suelto.
	if _computadora.computadora().abierta():
		_computadora.pedir_alternar_la_conjunta()
		return
	_celular.pedir_alternar(_jugador.suspendido() or _jugador.examen.esta_examinando())
	_jugador.tomar_el_cursor_desde_entrada()


func _cablear_el_celular() -> void:
	_computadora.computadora_abierta.connect(_pantalla_del_celular.cubrir_recordatorio.bind(true))
	_computadora.computadora_cerrada.connect(_pantalla_del_celular.cubrir_recordatorio.bind(false))
	_celular.celular_abierto.connect(_al_abrir_el_celular)
	_celular.celular_cerrado.connect(_al_cerrar_el_celular)
	_celular.menu_mostrado.connect(_mostrar_el_menu_del_celular)
	_celular.chat_abierto.connect(_mostrar_el_chat_del_celular)
	_celular.foto_ampliada.connect(_pantalla_del_celular.ampliar)
	_celular.foto_cerrada.connect(_pantalla_del_celular.cerrar_foto)
	_celular.mensaje_recibido.connect(_al_recibir_en_el_celular)
	_celular.no_leidos_cambiados.connect(_pantalla_del_celular.mostrar_no_leidos)
	_celular.nota_recibida.connect(
		func(mensaje: Mensaje) -> void:
			_al_recibir_en_el_celular(Conversacion.Interlocutor.NOTAS, mensaje)
	)
	_pantalla_del_celular.chat_pedido.connect(_celular.pedir_chat)
	_pantalla_del_celular.envio_del_pedido_pedido.connect(_al_enviar_el_pedido)
	_pantalla_del_celular.volver_pedido.connect(_celular.pedir_volver)
	_pantalla_del_celular.foto_pedida.connect(_celular.pedir_foto)
	_pantalla_del_celular.tramo_pedido.connect(_celular.pedir_tramo)
	_pantalla_del_celular.cierre_de_foto_pedido.connect(_celular.pedir_cerrar_foto)
	_pantalla.preparar(_celular, _pantalla_del_celular)
	_respondedor = RespondedorDeQuejas.new()
	_respondedor.reloj = _reloj
	_respondedor.celular = _celular
	add_child(_respondedor)
	_respondedor.queja_respondida.connect(_mostrar_el_chat_del_celular)
	_pantalla_del_celular.respuesta_pedida.connect(_respondedor.pedir_responder)
	_pantalla_de_la_computadora.conjunta_pedida.connect(_computadora.pedir_alternar_la_conjunta)
	_computadora.pantalla_conjunta_cambiada.connect(_al_cambiar_la_pantalla_conjunta)
	_celular.celular_cerrado.connect(_computadora.pedir_volver_a_la_normal)
	_hipotesis.continuacion_pedida.connect(_al_continuar_la_reflexion)
	_hipotesis.eleccion_pedida.connect(_al_elegir_la_hipotesis)
	_hipotesis.siguiente_pedido.connect(_navegar_las_hipotesis.bind(true))
	_hipotesis.anterior_pedido.connect(_navegar_las_hipotesis.bind(false))
	# Al retomar, las devoluciones de las noches ya cerradas vuelven al chat de Enrique.
	for mensaje: Mensaje in _partida.devoluciones_del_jefe():
		_celular.recibir(Conversacion.Interlocutor.JEFE, mensaje)


## Se deriva de lo que está abierto: cerrar una interfaz no reanuda el tiempo si queda la otra.
func _detener_el_tiempo_con_las_interfaces() -> void:
	var celular := _celular.celular()
	_reloj.detener(_ventanilla_abierta or celular.abierto())
	# El celular fijo llega con el turno ya cerrado: ahí el local sigue vivo.
	_frenar_el_entorno(_ventanilla_abierta or (celular.abierto() and not celular.fijo()))


## Desactivar el nodo frena su proceso y pausa su audio, y la pausa manual no los retoma.
func _frenar_el_entorno(frenado: bool) -> void:
	var modo := Node.PROCESS_MODE_DISABLED if frenado else Node.PROCESS_MODE_INHERIT
	for nodo: Node in _entorno:
		nodo.process_mode = modo
	var ventanilla: PuestoDeVentanilla = $Estructura/Ventanilla
	ventanilla.frenar_a_los_que_se_van(modo)
	for evento: EntradaSonora.Evento in [
		EntradaSonora.Evento.AMBIENTE_DEL_LOCAL, EntradaSonora.Evento.AMBIENTE_EXTERIOR
	]:
		_audio.reproductor.frenar_los_emisores(evento, modo)


func _al_abrir_el_celular() -> void:
	_detener_el_tiempo_con_las_interfaces()
	if _computadora.computadora().conjunta():
		_pantalla_del_celular.abrir_en_la_conjunta()
		return
	_jugador.suspender()
	_pantalla_del_celular.subir()


## El registro y el celular a la vez: el celular se abre o se cierra con la pantalla.
func _al_cambiar_la_pantalla_conjunta(activa: bool) -> void:
	_pantalla_de_la_computadora.mostrar_conjunta(activa)
	if activa != _celular.celular().abierto():
		_celular.pedir_alternar(false)


func _al_cerrar_el_celular() -> void:
	_detener_el_tiempo_con_las_interfaces()
	_pensar_gesto(_gestos.al_cerrar_el_celular(_partida))
	if not _computadora.computadora().abierta():
		_jugador.reanudar()
	_pantalla_del_celular.bajar()


func _mostrar_el_menu_del_celular() -> void:
	_pantalla_del_celular.mostrar_menu(_celular.bandeja())


func _mostrar_el_chat_del_celular(quien: Conversacion.Interlocutor) -> void:
	_pantalla_del_celular.mostrar_chat(
		_celular.bandeja().conversacion_de(quien),
		_celular.bandeja().mensajes_de(quien),
		_celular.celular().fijo(),
		_jornada_del_celular,
		_celular.celular().primer_nuevo(),
		_respondedor.admite_respuesta(quien)
	)


func _al_recibir_en_el_celular(quien: Conversacion.Interlocutor, mensaje: Mensaje) -> void:
	if not _celular.celular().abierto():
		return
	var indice := _celular.bandeja().mensajes_de(quien).find(mensaje)
	if indice < 0:
		return
	if _celular.celular().pantalla() == Celular.Pantalla.MENU:
		_mostrar_el_menu_del_celular()
	elif _celular.celular().chat() == quien:
		_pantalla_del_celular.recibir(mensaje, indice, _celular.celular().primer_nuevo())


func _cablear_la_investigacion() -> void:
	_investigador.nota_agregada.connect(_celular.recibir_nota)
	_investigador.usar(_partida.expediente)
	_celular.tramo_de_pista_pedido.connect(_pedir_pista.bind(Pista.Canal.CHAT))
	_agarre.objeto_agarrado.connect(_al_agarrar_una_pista)


func _pedir_pista(identidad: String, canal: Pista.Canal) -> void:
	_investigador.pedir_pista(
		StringName(identidad), canal, _partida.jornada(), _se_puede_investigar(), _reloj.hora()
	)


func _al_agarrar_una_pista(nodo: Node3D) -> void:
	if not nodo.has_method(ReglasDeLosObjetos.METODO_INTERACTUAR):
		return
	var datos: ObjetoDelAlmacen = nodo.call(ReglasDeLosObjetos.METODO_INTERACTUAR)
	if datos != null:
		_investigador.pedir_pista(
			datos.id,
			Pista.Canal.LEVANTAR,
			_partida.jornada(),
			_se_puede_investigar(),
			_reloj.hora()
		)


func _se_puede_investigar() -> bool:
	return _reloj.corriendo() and not get_tree().paused and not _jugador.examen.esta_examinando()


## Las señales pueden llegar antes de sincronizar los cuerpos con el espacio físico.
func _pedir_revision_del_deposito() -> void:
	_revisar_orden_del_deposito.call_deferred()


func _revisar_orden_del_deposito() -> void:
	var estados: Array[OrdenDelDeposito.Estado] = []
	var espacio := get_world_3d().direct_space_state
	var sostenido := _agarre.cuerpo_sostenido()
	for caja: CajaDeProductosDelDeposito in _cajas_de_productos:
		var estado := OrdenDelDeposito.Estado.new(caja.producto, caja == sostenido)
		if not estado.en_mano:
			var cuerpo: CollisionShape3D = caja.get_node("Cuerpo")
			var limites := cuerpo.global_transform * LimitesDeForma.de(cuerpo.shape)
			var media := limites.size.y / 2.0
			var consulta := PhysicsRayQueryParameters3D.create(
				caja.global_position, caja.global_position + Vector3.DOWN * (media + 0.02)
			)
			consulta.exclude = [caja.get_rid()]
			var golpe := espacio.intersect_ray(consulta)
			if not golpe.is_empty():
				var apoyo: Node3D = golpe.collider
				if apoyo is CajaDeProductosDelDeposito:
					estado.apoyo = OrdenDelDeposito.Apoyo.CAJA
					estado.sobre = apoyo.producto
				elif str(apoyo.get_parent().name).begins_with("deposito_pallet_"):
					estado.apoyo = OrdenDelDeposito.Apoyo.ESTANTERIA
				elif _habitaciones.de(caja.global_position) == ReglasDelCierre.Habitacion.LOCAL:
					estado.apoyo = OrdenDelDeposito.Apoyo.LOCAL
		estados.append(estado)
	_acomodador.revisar(estados)


func _tachos() -> Array[TachoDelLocal]:
	return [
		$Estructura/tachitobasura/StaticBody3D,
		$Estructura/tachitobasura_001/StaticBody3D,
		$Estructura/tachitobasura_002/StaticBody3D,
	]


func _usar_un_tacho(objetivo: Node3D) -> void:
	if objetivo is TachoDelLocal:
		_recolector.sacar_bolsa(objetivo.tacho)


## Declara el gesto del tacho con la bolsa y la mano actuales, sin extraerla.
func _contexto_sobre_un_tacho(
	objetivo: Node3D, sostenido: ObjetoDelAlmacen
) -> ReferenciaDeControles.Contexto:
	if not objetivo is TachoDelLocal or _recolector.tarea() == null:
		return null
	var con_bolsa := _recolector.tarea().tiene_bolsa(objetivo.tacho)
	return ReferenciaDeControles.contexto_del_tacho(con_bolsa, sostenido != null)


## La persiana de la noche o las instrucciones del jefe tapan el local: no queda ningún control.
func _hay_algo_cubriendo_el_local() -> bool:
	var persiana := get_node("Interfaz/PersianaDeLaNoche") as PersianaDeLaNoche
	return persiana.en_pantalla() or _instrucciones.visible


## El HUD escribe las líneas; las familias son de los íconos táctiles.
func _pintar_la_referencia(
	lineas: Array[ReferenciaDeControles.Linea],
	_mano: ReferenciaDeControles.Familia,
	_mira: ReferenciaDeControles.Familia
) -> void:
	_hud.pintar_referencia(lineas)


func _al_sacar_una_bolsa(tacho: TareaDeLaBasura.Tacho) -> void:
	var bolsa := _bolsas[tacho]
	(bolsa as BolsaDeBasura).en_el_tacho(false)
	_tachos()[tacho].abrir(false)
	for forma: CollisionShape3D in bolsa.find_children("*", "CollisionShape3D", true, false):
		forma.disabled = false


## Las bandejas de la góndola están cortadas a medida de los productos de un mapa. Las de prueba
## se llaman como las del mapa completo que reemplazan, con el sufijo al final, y se ve una de
## las dos.
## El freezer está fuera de servicio: en las jornadas de prueba no exhibe nada.
static func mostrar_el_freezer(estructura: Node, de_prueba: bool) -> void:
	for exhibido: Node3D in estructura.get_node("freezer_helados").find_children(
		"exhibido_*", "Node3D", true, false
	):
		exhibido.visible = not de_prueba


static func mostrar_las_bandejas(estructura: Node, de_prueba: bool) -> void:
	for prueba: Node3D in estructura.find_children("*" + SUFIJO_DE_PRUEBA, "Node3D", true, false):
		prueba.visible = de_prueba
		var nombre := String(prueba.name).trim_suffix(SUFIJO_DE_PRUEBA)
		(prueba.get_parent().get_node(nombre) as Node3D).visible = not de_prueba


func _cablear_memoria_del_local() -> void:
	for nodo: Node3D in _puertas:
		if not (nodo is PuertaDelLocal):
			continue
		var padre: String = String(nodo.get_parent().name)
		if padre.begins_with("puerta_heladera"):
			(nodo as PuertaDelLocal).hoja_quieta.connect(_al_cambiar_heladera_3d.unbind(1))
		elif padre in ["puerta", "puerta2"]:
			(nodo as PuertaDelLocal).hoja_quieta.connect(_al_cambiar_deposito_3d.unbind(1))
	_atenciones.comprador_llegado.connect(_al_llegar_comprador_memoria)
	_atenciones.comprador_vencido.connect(_al_vencer_comprador_memoria)
	_atenciones.compra_realizada.connect(_al_completar_compra_memoria)
	_atenciones.entrega_dicha.connect(_al_hablar_comprador_memoria.unbind(1))
	_atenciones.conversacion_iniciada.connect(_al_hablar_comprador_memoria.unbind(1))
	if _limpiador != null:
		_limpiador.balde_tenido_con.connect(_al_tenir_balde_memoria)
		_limpiador.pasada_dada.connect(_al_limpiar_mancha_memoria.unbind(1))
	if _wifi != null:
		_wifi.estado_cambiado.connect(_al_cambiar_wifi_memoria.unbind(1))
	var ventanilla: PuestoDeVentanilla = $Estructura/Ventanilla
	if ventanilla != null:
		ventanilla.pista_pedida.connect(_al_rescatar_pista_memoria)
	_jugador.consumo_pedido.connect(_al_consumir_producto_en_mano)
	_reposicion_manual.unidad_golpeada.connect(_al_golpear_unidad_3d)
	_agarre.objeto_agarrado.connect(_al_agarrar_unidad_memoria)
	_repositor.unidad_colocada.connect(_al_colocar_unidad_memoria)


func _al_cambiar_heladera_3d() -> void:
	var alguna_abierta: bool = false
	for nodo: Node3D in _puertas:
		if nodo is PuertaDelLocal and String(nodo.get_parent().name).begins_with("puerta_heladera"):
			var p: Puerta = (nodo as PuertaDelLocal).puerta()
			if p != null and p.abierta():
				alguna_abierta = true
				break
	_partida.memoria.registrar_heladera(alguna_abierta)


func _al_cambiar_deposito_3d() -> void:
	var alguna_abierta: bool = false
	for nodo: Node3D in _puertas:
		if nodo is PuertaDelLocal and String(nodo.get_parent().name) in ["puerta", "puerta2"]:
			var p: Puerta = (nodo as PuertaDelLocal).puerta()
			if p != null and p.abierta():
				alguna_abierta = true
				break
	_partida.memoria.registrar_puerta_deposito(alguna_abierta)


func _al_cambiar_wifi_memoria() -> void:
	_partida.memoria.registrar_wifi(_wifi.hay_wifi())
	if _wifi.hay_wifi():
		_volcar_indicios_al_celular()


func _al_limpiar_mancha_memoria() -> void:
	if _limpiador != null and _limpiador.piso() != null:
		_partida.memoria.registrar_local_sucio(not _limpiador.piso().esta_limpio())


func _al_llegar_comprador_memoria(comprador: Comprador) -> void:
	if _limpiador != null and _limpiador.piso() != null:
		_partida.memoria.registrar_local_sucio(not _limpiador.piso().esta_limpio())
	if _repositor != null and _repositor.estante() != null:
		_partida.memoria.registrar_vencidos_expuestos(_repositor.estante().vencidos.cuantos() > 0)
	var delta_paciencia: float = _partida.memoria.ajuste_de_paciencia(comprador.personaje)
	if delta_paciencia != 0.0:
		comprador.horario.y = maxf(
			comprador.horario.x + 20.0, comprador.horario.y + delta_paciencia
		)
		if comprador.permanencia > 0.0:
			comprador.permanencia = maxf(20.0, comprador.permanencia + delta_paciencia)


func _al_tenir_balde_memoria(identidad: StringName, _agua: ReglasDeLaLimpieza.Agua) -> void:
	if identidad == AnomaliasDeLaJornada.id_de_poetico():
		_partida.memoria.registrar_poetico_usado()
		var sostenido := _agarre.manos().sostenido() as UnidadDeProducto
		if (
			sostenido != null
			and sostenido.producto != null
			and sostenido.producto.id == Producto.Id.POETICO
		):
			if _repositor != null and _repositor.estante() != null:
				_repositor.estante().desechar(sostenido)
			var cuerpo := _agarre.entregar()
			_reposicion_manual.retirar_cuerpo_suelto(cuerpo)
			_hud.pensar("Vaciaste una botella de Poético en el balde. Olor a lavanda barata…")
		_volcar_indicios_al_celular()


func _al_agarrar_unidad_memoria(nodo: Node3D) -> void:
	if nodo == null or not (nodo is ObjetoAgarrable):
		return
	var unidad := (nodo as ObjetoAgarrable).datos as UnidadDeProducto
	if unidad == null or unidad.producto == null:
		return
	if not unidad.del_deposito and not nodo.has_meta(&"temp_inicializada"):
		unidad.temperatura = _partida.memoria.temperatura_al_agarrar(unidad.producto.id)
		nodo.set_meta(&"temp_inicializada", true)
	_ultima_temp_en_mano = unidad.temperatura


func _al_colocar_unidad_memoria(_nodo: Node3D, producto: Producto, _unidades: int) -> void:
	if producto != null:
		_partida.memoria.registrar_reposicion_fria(producto.id, _ultima_temp_en_mano)


func _avanzar_energia_jugador(delta: float) -> void:
	if _tiempo_energia_restante <= 0.0:
		return
	_tiempo_energia_restante = maxf(0.0, _tiempo_energia_restante - delta)
	if _tiempo_energia_restante <= 0.0:
		_multiplicador_energia = 1.0
		_jugador.ajustar_energia(1.0)


func _avanzar_temperaturas_de_unidades(delta: float) -> void:
	var sostenido_cuerpo := _agarre.cuerpo_sostenido()
	if sostenido_cuerpo is ObjetoAgarrable:
		var u_mano := (sostenido_cuerpo as ObjetoAgarrable).datos as UnidadDeProducto
		if u_mano != null:
			_ultima_temp_en_mano = u_mano.temperatura
	_acumulador_termico += delta
	if _acumulador_termico < 0.25:
		return
	var paso: float = _acumulador_termico
	_acumulador_termico = 0.0
	var nodos: Array[Node3D] = _reposicion_manual.unidades_sueltas()
	if sostenido_cuerpo != null and not nodos.has(sostenido_cuerpo):
		nodos.append(sostenido_cuerpo)
	var hay_luz: bool = _corte == null or _corte.hay_luz()
	for nodo: Node3D in nodos:
		if not is_instance_valid(nodo) or not (nodo is ObjetoAgarrable):
			continue
		var unidad := (nodo as ObjetoAgarrable).datos as UnidadDeProducto
		if unidad == null or not unidad.es_de_heladera():
			continue
		var pos: Vector3 = nodo.global_position
		var en_heladera_activa: bool = (
			pos.x >= -2.05
			and pos.x <= 0.15
			and pos.z >= -7.65
			and pos.z <= -6.75
			and pos.y >= 0.3
			and pos.y <= 2.6
		)
		var en_heladera_rota: bool = (
			pos.x > 0.15
			and pos.x <= 1.35
			and pos.z >= -7.65
			and pos.z <= -6.75
			and pos.y >= 0.3
			and pos.y <= 2.6
		)
		if en_heladera_rota and not _aviso_heladera_rota_dado and nodo != sostenido_cuerpo:
			_aviso_heladera_rota_dado = true
			_hud.pensar("Esta heladera está fuera de servicio, acá no se va a enfriar nada.")
		var objetivo: float = MemoriaDelLocal.TEMPERATURA_AMBIENTE
		var ritmo: float = 0.22
		if en_heladera_activa and hay_luz:
			objetivo = _partida.memoria.temperatura_heladera
			ritmo = 0.95
		elif en_heladera_rota:
			ritmo = 0.30
		unidad.avanzar_temperatura(paso, objetivo, ritmo)


func _al_consumir_producto_en_mano() -> void:
	if _reloj == null or not _reloj.corriendo() or get_tree().paused:
		return
	var unidad := _agarre.manos().sostenido() as UnidadDeProducto
	if unidad == null or unidad.producto == null or not Catalogo.es_consumible(unidad.producto.id):
		return
	var id_prod: Producto.Id = unidad.producto.id
	var mult: float = 1.25
	var duracion: float = 25.0
	var pensamiento: String = "Te tomaste algo del local para aguantar el turno."
	if unidad.vencido:
		mult = 0.75
		duracion = 20.0
		pensamiento = (
			"Puaj… ese %s estaba vencido. Te revolvió el estómago." % unidad.producto.nombre
		)
	elif id_prod in [Producto.Id.PURA_COLA, Producto.Id.OAAAA, Producto.Id.CINDOLOR]:
		if unidad.temperatura < MemoriaDelLocal.UMBRAL_TIBIO:
			mult = 1.35
			duracion = 30.0
			pensamiento = (
				"Qué fría estaba la %s… te despabilaste al toque." % unidad.producto.nombre
			)
		else:
			mult = 1.10
			duracion = 10.0
			pensamiento = (
				"Estaba tibia la %s, un asco… pero algo te despierta." % unidad.producto.nombre
			)
	elif id_prod == Producto.Id.ACTRONCITO:
		mult = 1.30
		duracion = 40.0
		pensamiento = "Te clavaste un Actroncito. Se te despejó la cabeza."
	elif id_prod in [Producto.Id.AMARGADITO, Producto.Id.FEEL_RICKY_FORT]:
		mult = 1.25
		duracion = 35.0
		pensamiento = "Un poco de %s para aguantar hasta las ocho." % unidad.producto.nombre
	elif id_prod in [Producto.Id.FERNET_GOD, Producto.Id.TERMINATOR]:
		mult = 0.90
		duracion = 15.0
		pensamiento = (
			"Te tomaste un trago de %s en el turno… medio mareado." % unidad.producto.nombre
		)
	elif Catalogo.es_yapa_chica(id_prod):
		mult = 1.20
		duracion = 18.0
		pensamiento = "Azúcar rápido con %s. Te dio un empujón." % unidad.producto.nombre
	if _repositor != null and _repositor.estante() != null:
		_repositor.estante().desechar(unidad)
	var cuerpo := _agarre.entregar()
	_reposicion_manual.retirar_cuerpo_suelto(cuerpo)
	_multiplicador_energia = mult
	_tiempo_energia_restante = duracion
	_jugador.ajustar_energia(mult)
	_partida.memoria.registrar_consumo_propio(id_prod)
	_hud.pensar(pensamiento)
	_volcar_indicios_al_celular()


func _al_golpear_unidad_3d(nodo: Node3D, rapidez: float) -> void:
	if _reloj == null or not _reloj.corriendo() or not is_instance_valid(nodo):
		return
	if (
		nodo == _agarre.cuerpo_sostenido()
		or nodo.has_meta(&"recibido_por_comprador")
		or nodo.has_meta(&"rota")
	):
		return
	var agarrable := nodo as ObjetoAgarrable
	if agarrable == null or agarrable.freeze:
		return
	var unidad := agarrable.datos as UnidadDeProducto
	if unidad == null or unidad.producto == null:
		return
	var id_prod: Producto.Id = unidad.producto.id
	if not Catalogo.es_fragil_vidrio(id_prod):
		return
	if rapidez < 2.2:
		return
	nodo.set_meta(&"rota", true)
	var pos: Vector3 = nodo.global_position
	var nombre_p: String = unidad.producto.nombre
	if _repositor != null and _repositor.estante() != null:
		_repositor.estante().desechar(unidad)
	_reposicion_manual.retirar_cuerpo_suelto.call_deferred(nodo)
	if _limpieza != null:
		_limpieza.crear_derrame_en.call_deferred(
			pos, ReglasDeLaLimpieza.TipoDeMancha.DERRAME, true, Color(0.14, 0.06, 0.02)
		)
	_partida.memoria.registrar_local_sucio(true)
	_partida.memoria.registrar_rotura(id_prod)
	if PuertasTrabadas.cuartito_trabado(_partida.jornada()):
		_hud.pensar(
			(
				(
					"¡Se rompió la botella de %s! Quedaron vidrios y fernet… "
					+ "y hoy el cuartito de limpieza está cerrado."
				)
				% nombre_p
			)
		)
	else:
		_hud.pensar("¡Se rompió la botella de %s! Quedaron vidrios y fernet en el piso…" % nombre_p)
	if _atenciones != null and _atenciones.atencion() != null:
		var aten := _atenciones.atencion()
		if not aten.despachada():
			var reaccion_ruido: String = _partida.memoria.reaccion_a_ruido_rotura(
				aten.comprador().personaje, true
			)
			if reaccion_ruido != "":
				_decir_entrega(reaccion_ruido)
	_volcar_indicios_al_celular()


func _al_rescatar_pista_memoria(identidad: String) -> void:
	if not identidad.begins_with("MEM_"):
		return
	var texto: String = _partida.memoria.registrar_pista_rescatada(identidad)
	if texto != "":
		_volcar_indicios_al_celular()
		var avisos: PilaDeNotificaciones = get_node_or_null("Interfaz/PilaDeNotificaciones")
		if avisos != null:
			avisos.avisar_pista()


func _al_vencer_comprador_memoria(comprador: Comprador) -> void:
	_partida.memoria.registrar_vencido(comprador.nombre())
	_volcar_indicios_al_celular()


func _al_completar_compra_memoria() -> void:
	if _atenciones.atencion() != null:
		_partida.memoria.registrar_compra(_atenciones.atencion().comprador().nombre())
	_volcar_indicios_al_celular()


func _al_hablar_comprador_memoria() -> void:
	if _corte != null:
		_partida.memoria.registrar_luz(_corte.hay_luz())
	_volcar_indicios_al_celular()


func _volcar_indicios_al_celular() -> void:
	if _celular == null:
		return
	for linea: String in _partida.memoria.tomar_indicios_pendientes():
		_seq_memoria += 1
		var msg := Mensaje.new()
		msg.identidad = "memoria_%d_%d" % [_partida.jornada(), _seq_memoria]
		msg.jornada = _partida.jornada()
		msg.de_quien = "Notas"
		msg.texto = linea
		msg.de_la_noche = false
		msg.hora = _reloj.hora()
		_celular.recibir_nota(msg)


func _armar_debugger_sistemico() -> void:
	_debugger = DebuggerSistemico.new()
	add_child(_debugger)
	_debugger.configurar(
		_partida,
		_reloj,
		_agarre,
		_atenciones,
		_celular,
		_limpiador,
		_wifi,
		_repositor,
		func() -> Dictionary:
			return {"mult": _multiplicador_energia, "restante": _tiempo_energia_restante},
		func() -> Array[Node3D]:
			return _reposicion_manual.unidades_sueltas() if _reposicion_manual != null else [],
		func() -> bool: return _corte == null or _corte.hay_luz(),
	)
	_jugador.objetivo_enfocado.connect(_debugger.al_enfocar_objetivo)
	_jugador.objetivo_perdido.connect(_debugger.al_perder_objetivo)


## Unifica claves de `StandardMaterial3D` que multiplicaban programas WebGL sin cambio visual
## (filtros en mallas sin textura, `cull_mode`, `texture_repeat`, y en web anisotropía/AO ocioso).
func _unificar_variantes_de_materiales() -> void:
	var en_web := OS.has_feature("web")
	var imagen := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	imagen.fill(Color.WHITE)
	var textura_blanca := ImageTexture.create_from_image(imagen)
	var vistos: Dictionary[BaseMaterial3D, bool] = {}
	for nodo: Node in find_children("*", "GeometryInstance3D", true, false):
		var objeto := nodo as GeometryInstance3D
		if objeto.is_in_group(&"geometria_de_referencia"):
			continue
		for material: BaseMaterial3D in _materiales_base_de(objeto):
			if vistos.has(material):
				continue
			vistos[material] = true
			_normalizar_material_base(material, en_web, textura_blanca)


static func _materiales_base_de(objeto: GeometryInstance3D) -> Array[BaseMaterial3D]:
	var resultado: Array[BaseMaterial3D] = []
	if objeto.material_override is BaseMaterial3D:
		resultado.append(objeto.material_override as BaseMaterial3D)
		return resultado
	if objeto is MeshInstance3D and (objeto as MeshInstance3D).mesh != null:
		var malla := objeto as MeshInstance3D
		for superficie: int in malla.mesh.get_surface_count():
			var activo := malla.get_active_material(superficie)
			if activo is BaseMaterial3D:
				resultado.append(activo as BaseMaterial3D)
	elif objeto is MultiMeshInstance3D:
		var lote := (objeto as MultiMeshInstance3D).multimesh
		if lote != null and lote.mesh != null:
			for superficie: int in lote.mesh.get_surface_count():
				var activo := lote.mesh.surface_get_material(superficie)
				if activo is BaseMaterial3D:
					resultado.append(activo as BaseMaterial3D)
	return resultado


static func _normalizar_material_base(
	material: BaseMaterial3D, en_web: bool, textura_blanca: ImageTexture
) -> void:
	if material.shading_mode != BaseMaterial3D.SHADING_MODE_PER_PIXEL:
		return
	var sin_texturas := (
		material.albedo_texture == null
		and not material.normal_enabled
		and material.roughness_texture == null
		and material.metallic_texture == null
		and material.emission_texture == null
		and not material.ao_enabled
		and not material.detail_enabled
	)
	if sin_texturas and material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.texture_repeat = true
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		return
	if material.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and not material.detail_enabled:
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.texture_repeat = true
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if material.albedo_texture == null:
			material.albedo_texture = textura_blanca
		return
	if material.normal_enabled and material.albedo_texture == null:
		material.albedo_texture = textura_blanca
	if not material.detail_enabled and not material.texture_repeat:
		material.texture_repeat = true
	if not en_web:
		return
	if material.ao_enabled and material.ao_light_affect <= 0.001:
		material.ao_enabled = false
	if not material.detail_enabled:
		if material.normal_enabled:
			material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		elif (
			material.texture_filter == BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		):
			material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
