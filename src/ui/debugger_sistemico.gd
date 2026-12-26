## Inspector sistémico en tiempo real: muestra las propiedades vivas de cada entidad y resalta
## cada modificación con un destello temporal y un feed de cambios.
##
## Arranca oculto por defecto para preservar la presentación diegética. En escritorio se alterna
## con `F3` (`F4` cambia de vista); en web con `?debug=1` abre directo y deja una pastilla
## compacta para ocultarlo y volver a mostrarlo también desde celular.
class_name DebuggerSistemico
extends CanvasLayer

enum Vista { TODO, ENTIDADES, CLIENTES, PISTAS }

const PERIODO_DE_MUESTREO := 0.2
const DURACION_DEL_DESTELLO_MS := 2500
const MAXIMO_DE_EVENTOS := 8

const NOMBRES_DE_VISTAS: Dictionary[Vista, String] = {
	Vista.TODO: "TODO",
	Vista.ENTIDADES: "ENTIDADES",
	Vista.CLIENTES: "CLIENTES",
	Vista.PISTAS: "PISTAS",
}

const PERSONAJES_ORDENADOS: Array[int] = [
	DialogosDeCompradores.Personaje.TIN,
	DialogosDeCompradores.Personaje.TIA,
	DialogosDeCompradores.Personaje.FEDE,
	DialogosDeCompradores.Personaje.MIA,
	DialogosDeCompradores.Personaje.CAMI,
]

const NOMBRES_PERSONAJES: Dictionary[int, String] = {
	DialogosDeCompradores.Personaje.TIN: "Tin",
	DialogosDeCompradores.Personaje.TIA: "Tía",
	DialogosDeCompradores.Personaje.FEDE: "Fede",
	DialogosDeCompradores.Personaje.MIA: "Mía",
	DialogosDeCompradores.Personaje.CAMI: "Cami",
}

const NOMBRES_AGUA: Dictionary[ReglasDeLaLimpieza.Agua, String] = {
	ReglasDeLaLimpieza.Agua.NINGUNA: "vacío",
	ReglasDeLaLimpieza.Agua.LIMPIA: "agua limpia",
	ReglasDeLaLimpieza.Agua.AZUL: "azul",
	ReglasDeLaLimpieza.Agua.ROSA: "rosa",
	ReglasDeLaLimpieza.Agua.AMARILLO: "amarillo",
}

const NOMBRES_MANCHA: Dictionary[ReglasDeLaLimpieza.TipoDeMancha, String] = {
	ReglasDeLaLimpieza.TipoDeMancha.MOHO: "moho(azul)",
	ReglasDeLaLimpieza.TipoDeMancha.CACA: "caca(rosa)",
	ReglasDeLaLimpieza.TipoDeMancha.POLVO: "polvo(amarillo)",
	ReglasDeLaLimpieza.TipoDeMancha.DERRAME: "derrame(amarillo)",
}

const NOMBRES_CATEGORIA: Dictionary[Catalogo.Categoria, String] = {
	Catalogo.Categoria.BEBIDA: "Bebida",
	Catalogo.Categoria.DULCE: "Dulce",
	Catalogo.Categoria.CEREAL: "Cereal",
	Catalogo.Categoria.SNACK_SALADO: "Snack",
	Catalogo.Categoria.ALMACEN_COCINA: "Cocina",
	Catalogo.Categoria.CIGARRILLOS: "Cigarrillos",
	Catalogo.Categoria.FARMACIA_CUIDADO: "Farmacia",
	Catalogo.Categoria.LIMPIEZA: "Limpieza",
}

var _partida: Partida
var _reloj: RelojDelTurno
var _agarre: Agarre
var _atenciones: Ventanilla
var _celular: CelularDelEmpleado
var _limpiador: Limpiador
var _wifi: WifiDelLocal
var _repositor: Repositor
var _leer_energia: Callable
var _leer_sueltas: Callable
var _leer_hay_luz: Callable

var _foco_actual: Node3D = null
var _distancia_foco: float = 0.0
var _abierto: bool = false
var _mostrar_pastilla_cerrada: bool = false
var _vista: Vista = Vista.TODO
var _acumulador: float = 0.0
var _anterior: Dictionary[String, String] = {}
var _destellos: Dictionary[String, int] = {}
var _temperaturas_previas: Dictionary[int, float] = {}
var _eventos: Array[String] = []

var _panel: PanelContainer
var _boton_abrir: Button
var _cuerpo: RichTextLabel
var _botones_vista: Dictionary[Vista, Button] = {}


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	_armar_interfaz()
	get_viewport().size_changed.connect(_ajustar_tamano)
	_ajustar_tamano()
	var busqueda := ArranqueDePrueba.busqueda_de_la_pagina()
	var con_parametro := busqueda.contains("debug=1") or busqueda.contains("debug=true")
	_mostrar_pastilla_cerrada = con_parametro
	establecer_abierto(con_parametro)


func configurar(
	partida: Partida,
	reloj: RelojDelTurno,
	agarre: Agarre,
	atenciones: Ventanilla,
	celular: CelularDelEmpleado,
	limpiador: Limpiador,
	wifi: WifiDelLocal,
	repositor: Repositor,
	leer_energia: Callable,
	leer_sueltas: Callable,
	leer_hay_luz: Callable
) -> void:
	_partida = partida
	_reloj = reloj
	_agarre = agarre
	_atenciones = atenciones
	_celular = celular
	_limpiador = limpiador
	_wifi = wifi
	_repositor = repositor
	_leer_energia = leer_energia
	_leer_sueltas = leer_sueltas
	_leer_hay_luz = leer_hay_luz
	_anterior.clear()
	_destellos.clear()
	_eventos.clear()
	if _abierto:
		_refrescar()


func al_enfocar_objetivo(objetivo: Node3D, distancia: float) -> void:
	_foco_actual = objetivo
	_distancia_foco = distancia


func al_perder_objetivo() -> void:
	_foco_actual = null
	_distancia_foco = 0.0


func esta_abierto() -> bool:
	return _abierto


func establecer_abierto(valor: bool) -> void:
	_abierto = valor
	if _panel != null:
		_panel.visible = _abierto
	if _boton_abrir != null:
		_boton_abrir.visible = not _abierto and _mostrar_pastilla_cerrada
	if _abierto:
		_acumulador = PERIODO_DE_MUESTREO
		_refrescar()


func alternar() -> void:
	establecer_abierto(not _abierto)


func _input(evento: InputEvent) -> void:
	if not (evento is InputEventKey):
		return
	var tecla := evento as InputEventKey
	if not tecla.pressed or tecla.echo:
		return
	if tecla.keycode == KEY_F3:
		alternar()
		get_viewport().set_input_as_handled()
	elif _abierto and tecla.keycode == KEY_F4:
		var siguiente := (int(_vista) + 1) % Vista.size()
		_elegir_vista(siguiente as Vista)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not _abierto or _partida == null:
		return
	_acumulador += delta
	if _acumulador < PERIODO_DE_MUESTREO:
		return
	_acumulador = 0.0
	_refrescar()


func _armar_interfaz() -> void:
	var raiz := Control.new()
	raiz.name = "RaizDebugger"
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)

	_boton_abrir = Button.new()
	_boton_abrir.name = "AbrirDebugger"
	_boton_abrir.text = "DBG"
	_boton_abrir.focus_mode = Control.FOCUS_NONE
	_boton_abrir.anchor_left = 1.0
	_boton_abrir.anchor_right = 1.0
	_boton_abrir.anchor_top = 0.0
	_boton_abrir.anchor_bottom = 0.0
	_boton_abrir.offset_left = -82.0
	_boton_abrir.offset_right = -12.0
	_boton_abrir.offset_top = 12.0
	_boton_abrir.offset_bottom = 44.0
	_boton_abrir.add_theme_font_size_override(&"font_size", 14)
	_boton_abrir.add_theme_color_override(&"font_color", Color("d7f7ff"))
	_boton_abrir.add_theme_stylebox_override(
		&"normal", _estilo_caja(Color(0.05, 0.09, 0.12, 0.85), 8, 6)
	)
	_boton_abrir.add_theme_stylebox_override(
		&"hover", _estilo_caja(Color(0.09, 0.18, 0.24, 0.92), 8, 6)
	)
	_boton_abrir.pressed.connect(func() -> void: establecer_abierto(true))
	raiz.add_child(_boton_abrir)

	_panel = PanelContainer.new()
	_panel.name = "PanelDebugger"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 0.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -456.0
	_panel.offset_right = -12.0
	_panel.offset_top = 12.0
	_panel.offset_bottom = -12.0
	_panel.add_theme_stylebox_override(
		&"panel", _estilo_caja(Color(0.04, 0.06, 0.08, 0.86), 10, 10)
	)
	raiz.add_child(_panel)

	var columna := VBoxContainer.new()
	columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_theme_constant_override(&"separation", 6)
	_panel.add_child(columna)

	var cabecera := HBoxContainer.new()
	cabecera.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cabecera.add_theme_constant_override(&"separation", 4)
	columna.add_child(cabecera)

	var titulo := Label.new()
	titulo.text = "DEBUGGER SISTÉMICO"
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titulo.add_theme_font_size_override(&"font_size", 13)
	titulo.add_theme_color_override(&"font_color", Color("7ee8fa"))
	titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cabecera.add_child(titulo)

	var cerrar := Button.new()
	cerrar.text = "Ocultar [F3]"
	cerrar.focus_mode = Control.FOCUS_NONE
	cerrar.add_theme_font_size_override(&"font_size", 12)
	cerrar.add_theme_color_override(&"font_color", Color("ffd166"))
	cerrar.add_theme_stylebox_override(&"normal", _estilo_caja(Color(0.14, 0.16, 0.2, 0.9), 6, 4))
	cerrar.add_theme_stylebox_override(&"hover", _estilo_caja(Color(0.24, 0.16, 0.16, 0.95), 6, 4))
	cerrar.pressed.connect(func() -> void: establecer_abierto(false))
	cabecera.add_child(cerrar)

	var barra_vistas := HBoxContainer.new()
	barra_vistas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra_vistas.add_theme_constant_override(&"separation", 4)
	columna.add_child(barra_vistas)

	for vista_id: Vista in [Vista.TODO, Vista.ENTIDADES, Vista.CLIENTES, Vista.PISTAS]:
		var btn := Button.new()
		btn.text = NOMBRES_DE_VISTAS[vista_id]
		btn.focus_mode = Control.FOCUS_NONE
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override(&"font_size", 11)
		btn.pressed.connect(_elegir_vista.bind(vista_id))
		barra_vistas.add_child(btn)
		_botones_vista[vista_id] = btn
	_pintar_botones_vista()

	var pie_teclas := Label.new()
	pie_teclas.text = "F3 ocultar/abrir · F4 cambiar vista · cambios brillan 2.5s"
	pie_teclas.add_theme_font_size_override(&"font_size", 10)
	pie_teclas.add_theme_color_override(&"font_color", Color("8fa3b0"))
	pie_teclas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_child(pie_teclas)

	_cuerpo = RichTextLabel.new()
	_cuerpo.bbcode_enabled = true
	_cuerpo.scroll_active = true
	_cuerpo.fit_content = false
	_cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cuerpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cuerpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cuerpo.add_theme_font_size_override(&"normal_font_size", 12)
	_cuerpo.add_theme_font_size_override(&"bold_font_size", 12)
	_cuerpo.add_theme_constant_override(&"line_separation", 2)
	columna.add_child(_cuerpo)


func _ajustar_tamano() -> void:
	if _panel == null or get_viewport() == null:
		return
	var pantalla := get_viewport().get_visible_rect().size
	var ancho := clampf(pantalla.x - 24.0, 260.0, 444.0)
	_panel.offset_left = -ancho - 12.0
	_panel.offset_right = -12.0


func _elegir_vista(nueva: Vista) -> void:
	_vista = nueva
	_pintar_botones_vista()
	_refrescar()


func _pintar_botones_vista() -> void:
	for vista_id: Vista in _botones_vista:
		var btn: Button = _botones_vista[vista_id]
		var activa := vista_id == _vista
		btn.add_theme_color_override(&"font_color", Color("0b132b") if activa else Color("c9d6df"))
		(
			btn
			. add_theme_stylebox_override(
				&"normal",
				_estilo_caja(Color("7ee8fa") if activa else Color(0.11, 0.15, 0.19, 0.9), 5, 3),
			)
		)
		(
			btn
			. add_theme_stylebox_override(
				&"hover",
				_estilo_caja(Color("9bf2ff") if activa else Color(0.18, 0.24, 0.30, 0.95), 5, 3),
			)
		)


func _refrescar() -> void:
	if _partida == null or _cuerpo == null:
		return
	var ahora_ms: int = Time.get_ticks_msec()
	var hora: String = _reloj.hora() if _reloj != null else "--:--"
	var mem: MemoriaDelLocal = _partida.memoria
	var actual: Dictionary[String, String] = {}

	var texto_local := _seccion_local_y_jugador(mem, actual, ahora_ms, hora)
	var texto_objetos := _seccion_mano_y_mira(actual, ahora_ms, hora)
	var texto_clientes := _seccion_clientes(mem, actual, ahora_ms, hora)
	var texto_termica := _seccion_termica_y_sueltos(mem, actual, ahora_ms, hora)
	var texto_pistas := _seccion_investigacion(mem, actual, ahora_ms, hora)

	_registrar_cambios(actual, ahora_ms, hora)

	var bloques: PackedStringArray = []
	match _vista:
		Vista.TODO:
			bloques.append(texto_local)
			bloques.append(texto_objetos)
			bloques.append(texto_clientes)
			bloques.append(texto_termica)
			bloques.append(texto_pistas)
		Vista.ENTIDADES:
			bloques.append(texto_local)
			bloques.append(texto_objetos)
			bloques.append(texto_termica)
		Vista.CLIENTES:
			bloques.append(texto_clientes)
		Vista.PISTAS:
			bloques.append(texto_pistas)
	bloques.append(_seccion_eventos())
	_cuerpo.text = "\n".join(bloques)


func _seccion_local_y_jugador(
	mem: MemoriaDelLocal, actual: Dictionary[String, String], ahora_ms: int, hora: String
) -> String:
	var energia_dict: Dictionary = (
		_leer_energia.call() if _leer_energia.is_valid() else {"mult": 1.0, "restante": 0.0}
	)
	var mult: float = float(energia_dict.get("mult", 1.0))
	var rest_e: float = float(energia_dict.get("restante", 0.0))
	var energia_str := "%.2fx (%.0fs)" % [mult, rest_e] if rest_e > 0.05 else "%.2fx" % mult
	var temp_hel_str := "%.1f°C" % mem.temperatura_heladera
	var abierta_str := "ABIERTA" if mem.heladera_abierta else "cerrada"
	var hay_luz: bool = true if not _leer_hay_luz.is_valid() else bool(_leer_hay_luz.call())
	var luz_str := "ON" if hay_luz else "CORTADA"
	var wifi_str := "ON" if (_wifi == null or _wifi.hay_wifi()) else "SIN WIFI"
	var dep_str := "ABIERTA" if mem.puerta_deposito_abierta else "cerrada"
	var sucio_str := "SUCIO" if mem.local_sucio else "limpio"
	var poetico_str := "SÍ" if mem.poetico_usado else "no"
	var venc_exp_str := "SÍ" if mem.vencidos_expuestos else "no"

	actual["Jugador.energia"] = "%.2fx" % mult
	actual["Local.heladera_temp"] = temp_hel_str
	actual["Local.heladera"] = abierta_str
	actual["Local.luz"] = luz_str
	actual["Local.wifi"] = wifi_str
	actual["Local.deposito"] = dep_str
	actual["Local.suciedad"] = sucio_str
	actual["Local.poetico_usado"] = poetico_str
	actual["Local.vencidos_expuestos"] = venc_exp_str

	var limpieza_resumen := "-"
	if _limpiador != null and _limpiador.piso() != null:
		var piso := _limpiador.piso()
		var balde := piso.balde()
		var mopa := piso.mopa()
		var pendientes: Array[String] = []
		for lugar: PisoDelLocal.Lugar in piso.lugares():
			var mancha := piso.mancha_de(lugar)
			if mancha != null and not mancha.esta_limpia():
				pendientes.append(NOMBRES_MANCHA.get(mancha.tipo(), "?"))
		var carga_pct := int(roundf(mopa.carga_restante() * 100.0))
		var balde_txt: String = String(NOMBRES_AGUA.get(balde.agua(), "?"))
		if balde.tiene_mopa():
			balde_txt += "+mopa"
		var mopa_txt := (
			"%s %d%%" % [NOMBRES_AGUA.get(mopa.agua(), "?"), carga_pct]
			if mopa.esta_mojada()
			else "seca"
		)
		actual["Limpieza.balde"] = balde_txt
		actual["Limpieza.mopa"] = mopa_txt
		actual["Limpieza.manchas"] = str(pendientes.size())
		limpieza_resumen = (
			"Balde:%s · Mopa:%s · Manchas:%s"
			% [
				_valor("Limpieza.balde", balde_txt, ahora_ms),
				_valor("Limpieza.mopa", mopa_txt, ahora_ms),
				_valor("Limpieza.manchas", str(pendientes.size()), ahora_ms),
			]
		)
		if not pendientes.is_empty():
			limpieza_resumen += " [color=#a8b8c8](%s)[/color]" % ", ".join(pendientes)

	var estado_reloj := "CORRIENDO" if (_reloj != null and _reloj.corriendo()) else "DETENIDO"
	var lineas := PackedStringArray(
		[
			(
				"[b][color=#7ee8fa]▸ LOCAL Y JUGADOR[/color][/b] [color=#8fa3b0](J%d · %s · %s)[/color]"
				% [_partida.jornada(), hora, estado_reloj]
			),
			(
				"  Energía: %s · Heladera: %s (%s)"
				% [
					_valor("Jugador.energia", energia_str, ahora_ms),
					_valor("Local.heladera_temp", temp_hel_str, ahora_ms),
					_valor("Local.heladera", abierta_str, ahora_ms),
				]
			),
			(
				"  Luz: %s · WiFi: %s · Depósito: %s · Salón: %s"
				% [
					_valor("Local.luz", luz_str, ahora_ms),
					_valor("Local.wifi", wifi_str, ahora_ms),
					_valor("Local.deposito", dep_str, ahora_ms),
					_valor("Local.suciedad", sucio_str, ahora_ms),
				]
			),
			(
				"  Poético usado: %s · Vencidos exp.: %s"
				% [
					_valor("Local.poetico_usado", poetico_str, ahora_ms),
					_valor("Local.vencidos_expuestos", venc_exp_str, ahora_ms),
				]
			),
			"  " + limpieza_resumen,
		]
	)
	return "\n".join(lineas)


func _seccion_mano_y_mira(
	actual: Dictionary[String, String], ahora_ms: int, _hora: String
) -> String:
	var mano_obj: ObjetoDelAlmacen = _agarre.manos().sostenido() if _agarre != null else null
	var mano_txt := _describir_objeto("Mano", mano_obj, actual, ahora_ms)
	var mira_txt := _describir_nodo_enfocado(actual, ahora_ms)
	return (
		"[b][color=#7ee8fa]▸ EN MANO Y EN LA MIRA[/color][/b]\n"
		+ "  Mano: %s\n" % mano_txt
		+ "  Mira: %s" % mira_txt
	)


func _describir_objeto(
	prefijo: String, objeto: ObjetoDelAlmacen, actual: Dictionary[String, String], ahora_ms: int
) -> String:
	if objeto == null:
		actual[prefijo + ".objeto"] = "vacío"
		return "[color=#7b8b99]vacío[/color]"
	actual[prefijo + ".objeto"] = objeto.nombre
	if objeto is UnidadDeProducto:
		var u := objeto as UnidadDeProducto
		var p := u.producto
		var tags: Array[String] = []
		if p != null:
			tags.append(NOMBRES_CATEGORIA.get(Catalogo.categoria_de(p.id), "?"))
			tags.append("$%d" % p.precio)
			if u.es_de_heladera():
				var estado_t := (
					"CALIENTE" if u.temperatura >= MemoriaDelLocal.UMBRAL_TIBIO else "FRÍO"
				)
				var t_str := "%.1f°C [%s]" % [u.temperatura, estado_t]
				actual[prefijo + ".temp"] = "%.1f°C" % u.temperatura
				tags.append(_valor(prefijo + ".temp", t_str, ahora_ms))
			if u.vencido:
				tags.append("[color=#ff595e]VENCIDO[/color]")
			if u.del_deposito:
				tags.append("depósito")
			if Catalogo.es_consumible(p.id):
				tags.append("consumible")
			if Catalogo.es_yapa_chica(p.id):
				tags.append("yapa")
			if Catalogo.es_fragil_vidrio(p.id):
				tags.append("[color=#ffca3a]VIDRIO FRÁGIL[/color]")
			if AnomaliasDeLaJornada.sustituye_azul(u.id):
				tags.append("[color=#64dfdf]sustituye azul[/color]")
		return (
			"%s [color=#a8b8c8](%s)[/color]"
			% [
				_valor(prefijo + ".objeto", objeto.nombre, ahora_ms),
				" · ".join(tags),
			]
		)
	if objeto is Ticket:
		var t := objeto as Ticket
		return (
			"%s [color=#a8b8c8](total $%d)[/color]"
			% [_valor(prefijo + ".objeto", objeto.nombre, ahora_ms), t.venta().total()]
		)
	return (
		"%s [color=#a8b8c8](id=%s)[/color]"
		% [_valor(prefijo + ".objeto", objeto.nombre, ahora_ms), String(objeto.id)]
	)


func _describir_nodo_enfocado(actual: Dictionary[String, String], ahora_ms: int) -> String:
	if _foco_actual == null or not is_instance_valid(_foco_actual):
		actual["Mira.nodo"] = "-"
		return "[color=#7b8b99]nada[/color]"
	if _foco_actual is ObjetoAgarrable:
		var datos := (_foco_actual as ObjetoAgarrable).datos
		return (
			_describir_objeto("Mira", datos, actual, ahora_ms)
			+ " [color=#7b8b99](%.1fm)[/color]" % _distancia_foco
		)
	var prod_caja: Variant = _foco_actual.get("producto")
	if prod_caja is Producto.Id:
		var pid: Producto.Id = prod_caja as Producto.Id
		var real_id: Producto.Id = AnomaliasDeLaJornada.contenido_de_la_caja(
			pid, _partida.jornada()
		)
		var p_etq := Catalogo.de(pid)
		var p_real := Catalogo.de(real_id)
		var stock := -1
		if _repositor != null and _repositor.estante() != null:
			stock = _repositor.estante().disponibles(real_id)
		var etq_str := p_etq.nombre if p_etq != null else str(pid)
		var extra := ""
		if real_id != pid and p_real != null:
			extra = " [color=#ffca3a]CONTIENE:%s[/color]" % p_real.nombre
		actual["Mira.nodo"] = "Caja " + etq_str
		return (
			"Caja %s%s [color=#a8b8c8](depósito:%d · %.1fm)[/color]"
			% [etq_str, extra, stock, _distancia_foco]
		)
	var nombre_nodo := String(_foco_actual.name)
	if _foco_actual.get_parent() != null and nombre_nodo in ["CuerpoDeLaHoja", "StaticBody3D"]:
		nombre_nodo = String(_foco_actual.get_parent().name)
	actual["Mira.nodo"] = nombre_nodo
	return "%s [color=#7b8b99](%.1fm)[/color]" % [nombre_nodo, _distancia_foco]


func _seccion_clientes(
	mem: MemoriaDelLocal, actual: Dictionary[String, String], ahora_ms: int, _hora: String
) -> String:
	var lineas := PackedStringArray(["[b][color=#7ee8fa]▸ PERSONAJES / CLIENTES[/color][/b]"])
	var atendida: Atencion = _atenciones.atencion() if _atenciones != null else null
	if atendida != null and not atendida.despachada():
		var comp := atendida.comprador()
		var consumido: float = (
			Reglas.DURACION_DEL_TURNO - _reloj.tiempo_restante() if _reloj != null else 0.0
		)
		var restante_seg: float = maxf(0.0, comp.horario.y - consumido)
		var restante_min: int = int(ceilf(restante_seg / float(Marcador.SEGUNDOS_POR_MINUTO)))
		var faltan_txt: Array[String] = []
		var pedido := comp.pedido()
		var rec := atendida._recepcion
		if pedido != null:
			for prod: Producto in pedido.productos():
				var cant := rec.pendientes(prod) if rec != null else pedido.unidades_de(prod)
				if cant > 0:
					faltan_txt.append("%s×%d" % [prod.nombre, cant])
		var faltan_str := ", ".join(faltan_txt) if not faltan_txt.is_empty() else "sólo ticket"
		actual["Ventanilla.cliente"] = comp.nombre()
		actual["Ventanilla.pendiente"] = faltan_str
		(
			lineas
			. append(
				(
					"  [color=#ffd166]★ Ventanilla:[/color] %s · paciencia ~%d min · falta: %s"
					% [
						_valor("Ventanilla.cliente", comp.nombre(), ahora_ms),
						restante_min,
						_valor("Ventanilla.pendiente", faltan_str, ahora_ms),
					]
				)
			)
		)
	else:
		actual["Ventanilla.cliente"] = "libre"
		lineas.append("  Ventanilla: [color=#7b8b99]sin cliente activo[/color]")

	for p: int in PERSONAJES_ORDENADOS:
		var nombre: String = NOMBRES_PERSONAJES[p]
		var conf: float = float(mem.confianza.get(p, 0.35))
		var fiado: int = int(mem.fiados_por_personaje.get(p, 0))
		var venc: String = String(mem.vencido_colado_a.get(p, ""))
		var pac_mod: float = mem.ajuste_de_paciencia(p)
		var clave_c := "%s.confianza" % nombre
		var clave_f := "%s.fiado" % nombre
		actual[clave_c] = "%.2f" % conf
		actual[clave_f] = "$%d" % fiado
		var barra := _barra(conf)
		var extras: Array[String] = []
		if fiado > 0:
			extras.append("fiado:%s" % _valor(clave_f, "$%d" % fiado, ahora_ms))
		if pac_mod != 0.0:
			extras.append("pac:%+.0fs" % pac_mod)
		if not venc.is_empty():
			extras.append("[color=#ff595e]venc:%s[/color]" % venc)
		if mem.regalos_dados.has(p):
			var rp: Producto = Catalogo.de(int(mem.regalos_dados[p]) as Producto.Id)
			if rp != null:
				extras.append("regalo:%s" % rp.nombre)
		var extra_str := (" · " + " · ".join(extras)) if not extras.is_empty() else ""
		lineas.append(
			"  %-4s %s %s%s" % [nombre, barra, _valor(clave_c, "%.2f" % conf, ahora_ms), extra_str]
		)
	return "\n".join(lineas)


func _seccion_termica_y_sueltos(
	mem: MemoriaDelLocal, actual: Dictionary[String, String], ahora_ms: int, _hora: String
) -> String:
	var lineas := PackedStringArray(
		["[b][color=#7ee8fa]▸ CADENA DE FRÍO Y EVENTOS DE NOCHE[/color][/b]"]
	)
	var nodos: Array[Node3D] = []
	if _leer_sueltas.is_valid():
		var sueltas: Array[Node3D] = _leer_sueltas.call()
		nodos.append_array(sueltas)
	var mano_cuerpo: Node3D = _agarre.cuerpo_sostenido() if _agarre != null else null
	if mano_cuerpo != null and not nodos.has(mano_cuerpo):
		nodos.append(mano_cuerpo)
	var frios_mostrados := 0
	for nodo: Node3D in nodos:
		if not is_instance_valid(nodo) or not (nodo is ObjetoAgarrable):
			continue
		var u := (nodo as ObjetoAgarrable).datos as UnidadDeProducto
		if u == null or not u.es_de_heladera():
			continue
		frios_mostrados += 1
		if frios_mostrados > 6:
			continue
		var iid := nodo.get_instance_id()
		var prev_t: float = float(_temperaturas_previas.get(iid, u.temperatura))
		_temperaturas_previas[iid] = u.temperatura
		var flecha := "·"
		if u.temperatura > prev_t + 0.02:
			flecha = "[color=#ff9f1c]↑[/color]"
		elif u.temperatura < prev_t - 0.02:
			flecha = "[color=#4cc9f0]↓[/color]"
		var pos := nodo.global_position
		var zona := "local"
		if nodo == mano_cuerpo:
			zona = "mano"
		elif (
			pos.x >= -2.05 and pos.x <= 0.15 and pos.z >= -7.65 and pos.z <= -6.75 and pos.y >= 0.3
		):
			zona = "heladera"
		elif (
			pos.x >= -3.15 and pos.x < -2.05 and pos.z >= -7.65 and pos.z <= -6.75 and pos.y >= 0.3
		):
			zona = "[color=#ff595e]heladera ROTA[/color]"
		var alerta := (
			" [color=#ff595e]CALIENTE[/color]"
			if u.temperatura >= MemoriaDelLocal.UMBRAL_TIBIO
			else ""
		)
		var clave_u := "Frio.%s#%d" % [u.producto.nombre, iid % 100]
		var val_u := "%.1f°C" % u.temperatura
		actual[clave_u] = val_u
		lineas.append(
			(
				"  %s %s %s (%s)%s"
				% [u.producto.nombre, _valor(clave_u, val_u, ahora_ms), flecha, zona, alerta]
			)
		)
	if frios_mostrados == 0:
		lineas.append("  [color=#7b8b99]Sin unidades de cadena de frío sueltas/en mano[/color]")
	elif frios_mostrados > 6:
		lineas.append("  [color=#7b8b99]+%d unidades frías más…[/color]" % (frios_mostrados - 6))

	actual["Noche.roturas"] = str(mem.roturas_de_la_noche)
	actual["Noche.consumos"] = str(mem.consumos_propios_de_la_noche)
	actual["Noche.quejas_temp"] = str(mem.quejas_temp_de_la_noche)
	actual["Noche.regalos"] = str(mem.regalos_de_la_noche)
	(
		lineas
		. append(
			(
				"  Noche → quejas temp:%s · roturas:%s · consumos:%s · regalos:%s · fiado:$%d"
				% [
					_valor("Noche.quejas_temp", str(mem.quejas_temp_de_la_noche), ahora_ms),
					_valor("Noche.roturas", str(mem.roturas_de_la_noche), ahora_ms),
					_valor("Noche.consumos", str(mem.consumos_propios_de_la_noche), ahora_ms),
					_valor("Noche.regalos", str(mem.regalos_de_la_noche), ahora_ms),
					mem.fiado_de_la_noche,
				]
			)
		)
	)
	return "\n".join(lineas)


func _seccion_investigacion(
	mem: MemoriaDelLocal, actual: Dictionary[String, String], ahora_ms: int, _hora: String
) -> String:
	var exp := _partida.expediente
	var activas := exp.pistas_activas(_partida.jornada()) if exp != null else PackedStringArray()
	var oficiales := exp.identidades() if exp != null else PackedStringArray()
	var emergentes := PackedStringArray()
	for k: Variant in mem.pistas_rescatadas.keys():
		emergentes.append(str(k))
	emergentes.sort()
	var cant_notas := 0
	if _celular != null and _celular.bandeja() != null:
		cant_notas = _celular.bandeja().mensajes_de(Conversacion.Interlocutor.NOTAS).size()
	var of_str := ", ".join(oficiales) if not oficiales.is_empty() else "ninguna"
	var em_str := ", ".join(emergentes) if not emergentes.is_empty() else "ninguna"
	var act_str := ", ".join(activas) if not activas.is_empty() else "-"
	actual["Investigacion.oficiales"] = of_str
	actual["Investigacion.emergentes"] = em_str
	actual["Investigacion.notas"] = str(cant_notas)
	return (
		"\n"
		. join(
			[
				"[b][color=#7ee8fa]▸ INVESTIGACIÓN Y PISTAS[/color][/b]",
				"  Activas J%d: [color=#a8b8c8]%s[/color]" % [_partida.jornada(), act_str],
				"  Oficiales: %s" % _valor("Investigacion.oficiales", of_str, ahora_ms),
				"  Emergentes: %s" % _valor("Investigacion.emergentes", em_str, ahora_ms),
				(
					"  Mensajes en Notas: %s"
					% _valor("Investigacion.notas", str(cant_notas), ahora_ms)
				),
			]
		)
	)


func _seccion_eventos() -> String:
	var lineas := PackedStringArray(["[b][color=#ffd166]▸ ÚLTIMOS CAMBIOS EN VIVO[/color][/b]"])
	if _eventos.is_empty():
		lineas.append("  [color=#7b8b99]Esperando mutaciones de propiedades…[/color]")
	else:
		for linea: String in _eventos:
			lineas.append("  " + linea)
	return "\n".join(lineas)


func _registrar_cambios(actual: Dictionary[String, String], ahora_ms: int, hora: String) -> void:
	if _anterior.is_empty():
		_anterior = actual.duplicate()
		return
	for clave: String in actual:
		var nuevo: String = actual[clave]
		if _anterior.has(clave) and _anterior[clave] != nuevo:
			_destellos[clave] = ahora_ms + DURACION_DEL_DESTELLO_MS
			if clave.begins_with("Mira."):
				continue
			var linea := (
				"[color=#8fa3b0][%s][/color] [color=#ffd166]%s[/color]: %s → [color=#80ed99]%s[/color]"
				% [hora, clave, _anterior[clave], nuevo]
			)
			_eventos.push_front(linea)
			if _eventos.size() > MAXIMO_DE_EVENTOS:
				_eventos.resize(MAXIMO_DE_EVENTOS)
	_anterior = actual.duplicate()


func _valor(clave: String, texto: String, ahora_ms: int) -> String:
	if int(_destellos.get(clave, 0)) > ahora_ms:
		return "[color=#ffd166][b]%s[/b][/color]" % texto
	return "[color=#e8f1f5]%s[/color]" % texto


static func _barra(proporcion: float) -> String:
	var llenos := clampi(int(roundf(proporcion * 8.0)), 0, 8)
	var vacios := 8 - llenos
	var color := (
		"#80ed99" if proporcion >= 0.55 else ("#ffd166" if proporcion >= 0.30 else "#ff595e")
	)
	return (
		"[color=%s]%s[/color][color=#36454f]%s[/color]"
		% [color, "█".repeat(llenos), "░".repeat(vacios)]
	)


static func _estilo_caja(fondo: Color, radio: int, margen: int) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fondo
	estilo.set_corner_radius_all(radio)
	estilo.content_margin_left = margen
	estilo.content_margin_right = margen
	estilo.content_margin_top = margen
	estilo.content_margin_bottom = margen
	estilo.border_width_left = 1
	estilo.border_width_right = 1
	estilo.border_width_top = 1
	estilo.border_width_bottom = 1
	estilo.border_color = Color(0.35, 0.58, 0.72, 0.45)
	return estilo
