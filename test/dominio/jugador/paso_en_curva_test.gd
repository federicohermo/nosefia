## Con el joystick de la pantalla el jugador camina en curva: el paso va hacia adelante de la vista
## y la parte lateral de la perilla la gira.
extends GdUnitTestSuite

## Un cuadro de 60 por segundo.
const CUADRO := 1.0 / 60.0


## La perilla en el ángulo `angulo` desde adelante, hacia la derecha si es positivo: `x` a la
## derecha e `y` adelante, como la caminata.
func _perilla(angulo: float, fuerza: float = 1.0) -> Vector2:
	return Vector2(sin(angulo), cos(angulo)) * fuerza


func test_a_un_costado_el_paso_va_hacia_adelante_sin_desplazar_de_costado() -> void:  # AC-PLY-283
	for lado: float in [1.0, -1.0]:
		var paso := ReglasDelJugador.paso_en_curva(_perilla(lado * PI / 2.0))
		assert_float(paso.x).is_equal(0.0)
		assert_float(paso.y).is_greater(0.0)


func test_al_girar_el_paso_no_se_detiene() -> void:  # AC-PLY-283
	var minimo := ReglasDelJugador.AVANCE_AL_GIRAR
	assert_float(minimo).is_greater(0.0)
	assert_float(minimo).is_less_equal(1.0)
	for angulo: float in [0.5, PI / 4.0, PI / 2.0, ReglasDelJugador.ANGULO_DE_RETROCESO - 0.01]:
		assert_float(ReglasDelJugador.paso_en_curva(_perilla(angulo)).y).is_greater_equal(minimo)


func test_en_la_zona_muerta_el_paso_va_derecho_y_sin_girar() -> void:  # AC-PLY-283, AC-PLY-263
	var zona := ReglasDelJugador.ZONA_MUERTA_DEL_GIRO
	assert_float(zona).is_greater(0.0)
	assert_float(zona).is_less(PI / 2.0)
	for angulo: float in [0.0, zona / 2.0, zona - 0.001]:
		var paso := ReglasDelJugador.paso_en_curva(_perilla(angulo, 0.8))
		assert_float(paso.x).is_equal(0.0)
		assert_float(paso.y).is_greater(0.0)
		assert_float(ReglasDelJugador.giro_al_paso(_perilla(angulo, 0.8), 1.0)).is_equal(0.0)
	assert_float(ReglasDelJugador.giro_al_paso(_perilla(zona + 0.05), 1.0)).is_greater(0.0)


func test_el_paso_conserva_la_fuerza_de_la_perilla() -> void:  # AC-PLY-283
	for angulo: float in [0.0, PI / 2.0]:
		var entera := ReglasDelJugador.paso_en_curva(_perilla(angulo, 1.0))
		var mitad := ReglasDelJugador.paso_en_curva(_perilla(angulo, 0.5))
		assert_float(mitad.y).is_equal_approx(entera.y / 2.0, 1e-5)


func test_hacia_atras_el_paso_es_el_de_la_perilla() -> void:  # AC-PLY-283
	var retroceso := ReglasDelJugador.ANGULO_DE_RETROCESO
	for lado: float in [1.0, -1.0]:
		for angulo: float in [retroceso + 0.01, 2.8, PI]:
			var perilla := _perilla(lado * angulo, 0.7)
			assert_vector(ReglasDelJugador.paso_en_curva(perilla)).is_equal_approx(
				perilla, Vector2.ONE * 1e-5
			)


func test_sin_tocar_la_perilla_no_hay_paso() -> void:  # AC-PLY-283
	assert_vector(ReglasDelJugador.paso_en_curva(Vector2.ZERO)).is_equal(Vector2.ZERO)


func test_a_fondo_a_un_costado_dobla_el_cuarto_de_vuelta_en_menos_de_1s() -> void:  # AC-PLY-283
	var segundos := (PI / 2.0) / ReglasDelJugador.GIRO_AL_PASO
	assert_float(segundos).is_less(1.0)
	var yaw := 0.0
	var posicion := Vector2.ZERO
	var transcurrido := 0.0
	while transcurrido < segundos - 1e-6:
		var delta := minf(CUADRO, segundos - transcurrido)
		var paso := ReglasDelJugador.paso_en_curva(_perilla(PI / 2.0))
		# Hacia adelante de la vista: con yaw cero, `y` del paso avanza por `-z` del mundo.
		var adelante := Vector2(-sin(yaw), -cos(yaw))
		posicion += adelante * paso.y * ReglasDelJugador.VELOCIDAD_DE_CAMINATA * delta
		yaw += ReglasDelJugador.giro_al_paso(_perilla(PI / 2.0), delta)
		transcurrido += delta
	assert_float(yaw).is_equal_approx(PI / 2.0, 1e-4)
	assert_float(posicion.length()).is_greater(0.0)
