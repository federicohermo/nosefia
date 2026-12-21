## El área segura: la parte de la pantalla que no tapan la isla de la cámara, el notch, el
## indicador de inicio ni las esquinas redondeadas. Los controles y el texto van adentro; el fondo
## llega a los bordes.
##
## **Traduce, no decide.** Cada plataforma la informa a su manera: el sistema en un teléfono, y
## `env(safe-area-inset-*)` en la web, que Godot no lee. La página la expone sólo con
## `viewport-fit=cover`, que agrega el preset de la exportación. `?zona_segura=` la simula, para
## verla en un navegador de escritorio.
class_name AreaSegura
extends RefCounted

## Lee los cuatro márgenes en puntos de CSS y el ancho de la página, separados por comas.
const _CONSULTA := """(() => {
	let d = document.getElementById('area_segura');
	if (!d) {
		d = document.createElement('div');
		d.id = 'area_segura';
		d.style.cssText = 'position:fixed;inset:0;visibility:hidden;pointer-events:none;'
			+ 'padding:env(safe-area-inset-top) env(safe-area-inset-right) '
			+ 'env(safe-area-inset-bottom) env(safe-area-inset-left)';
		document.body.appendChild(d);
	}
	const s = getComputedStyle(d);
	return [s.paddingTop, s.paddingBottom, s.paddingLeft, s.paddingRight, innerWidth]
		.map(parseFloat).join(',');
})()"""

## En puntos: arriba, abajo, izquierda y derecha.
static var _vertical := Vector4.ZERO
static var _apaisada := Vector4.ZERO
static var _simulando := false
static var _url_leida := false
## Cero: sin simular, la informa la plataforma.
static var _densidad_simulada := 0.0
## La última pantalla medida en la página, y sus márgenes en píxeles. Leer la página cuesta: se
## lee de nuevo sólo cuando la pantalla cambia, como al girar el teléfono.
static var _pantalla_medida := Vector2.ZERO
static var _margenes_medidos := Vector4.ZERO
static var _pixeles_medidos := 1.0


## El rectángulo de una pantalla de `pantalla` píxeles que no tapa el hardware, en esos píxeles.
static func en(pantalla: Vector2) -> Rect2:
	_leer_la_url()
	var margenes := Vector4.ZERO
	if _simulando:
		var puntos := _vertical if pantalla.x < pantalla.y else _apaisada
		margenes = puntos * pixeles_por_punto(pantalla)
	elif OS.has_feature("web"):
		margenes = _de_la_pagina(pantalla)
	elif OS.has_feature("mobile"):
		margenes = _del_sistema(pantalla)
	return Rect2(
		margenes.z,
		margenes.x,
		maxf(pantalla.x - margenes.z - margenes.w, 0.0),
		maxf(pantalla.y - margenes.x - margenes.y, 0.0)
	)


## Si la que se informa es simulada: así se la dibuja para verla.
static func simulada() -> bool:
	_leer_la_url()
	return _simulando


## Simula un área segura, en puntos: arriba, abajo, izquierda y derecha en cada orientación.
static func simular(vertical: Vector4, apaisada: Vector4) -> void:
	_url_leida = true
	_simulando = true
	_vertical = vertical
	_apaisada = apaisada


## La que pide la URL de la build web, si pide una.
static func simular_la_prueba(prueba: PartidaDePrueba) -> void:
	_url_leida = true
	_simulando = prueba != null and prueba.con_zona_segura
	if _simulando:
		_vertical = prueba.zona_segura_vertical
		_apaisada = prueba.zona_segura_apaisada


## Simula la densidad de un teléfono: cuántos píxeles ocupa un punto.
static func simular_densidad(pixeles: float) -> void:
	_densidad_simulada = pixeles


## Vuelve al estado de un juego recién abierto.
static func olvidar() -> void:
	_simulando = false
	_url_leida = false
	_densidad_simulada = 0.0
	_pantalla_medida = Vector2.ZERO


static func _leer_la_url() -> void:
	if _url_leida:
		return
	simular_la_prueba(PartidaDePrueba.desde_busqueda(ArranqueDePrueba.busqueda_de_la_pagina()))


## Cuántos píxeles de `pantalla` ocupa un punto: el de CSS en la web, y el del sistema en un
## teléfono. En una pantalla densa son varios. En el escritorio, uno.
static func pixeles_por_punto(pantalla: Vector2) -> float:
	if _densidad_simulada > 0.0:
		return _densidad_simulada
	if OS.has_feature("web"):
		_de_la_pagina(pantalla)
		return _pixeles_medidos
	if OS.has_feature("mobile"):
		return DisplayServer.screen_get_scale()
	return 1.0


static func _de_la_pagina(pantalla: Vector2) -> Vector4:
	if pantalla == _pantalla_medida:
		return _margenes_medidos
	var leido := str(JavaScriptBridge.eval(_CONSULTA)).split(",")
	var margenes := Vector4.ZERO
	var escala := 1.0
	if leido.size() == 5 and leido[4].to_float() > 0.0:
		escala = pantalla.x / leido[4].to_float()
		for i in 4:
			margenes[i] = leido[i].to_float() * escala
	_pantalla_medida = pantalla
	_margenes_medidos = margenes
	_pixeles_medidos = escala
	return margenes


## El sistema la da en píxeles de la pantalla física. El juego va a pantalla completa, así que la
## ventana empieza en su esquina.
static func _del_sistema(pantalla: Vector2) -> Vector4:
	var ventana := Vector2(DisplayServer.window_get_size())
	if ventana.x <= 0.0 or ventana.y <= 0.0:
		return Vector4.ZERO
	var segura := Rect2(DisplayServer.get_display_safe_area())
	var escala := pantalla / ventana
	return Vector4(
		maxf(segura.position.y, 0.0) * escala.y,
		maxf(ventana.y - segura.end.y, 0.0) * escala.y,
		maxf(segura.position.x, 0.0) * escala.x,
		maxf(ventana.x - segura.end.x, 0.0) * escala.x
	)
