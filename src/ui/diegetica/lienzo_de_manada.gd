## Lo que las pantallas de Manada comparten: el lienzo de Figma y la salida al local.
##
## Vive una sola vez porque lo usan varias pantallas. Se escala el marco entero, y no cada control,
## para conservar las proporciones del diseño sin tocar el viewport ni la cámara del juego.
class_name LienzoDeManada
extends RefCounted

const TAMANO_DEL_DISENO := Vector2(1920, 1080)
const TAMANO_VERTICAL := Vector2(1080, 1920)
const TEXTO_DE_SALIDA := "CLIC DERECHO / VOLVER AL LOCAL"

const _CON_DISENO_VERTICAL := &"con_diseno_vertical"
const _CON_DISENO_TACTIL := &"con_diseno_tactil"
const _TAMANO_APAISADO := &"tamano_apaisado"
const _LUGAR_APAISADO := &"lugar_apaisado"


## El diseño que le toca a `disponible`: el vertical sólo cuando es más alto que ancho.
static func tamano_del_diseno(disponible: Vector2) -> Vector2:
	if disponible.x > 0.0 and disponible.x < disponible.y:
		return TAMANO_VERTICAL
	return TAMANO_DEL_DISENO


## Declara que `marco` tiene diseño vertical: sus hijos van anclados a sus bordes. Un marco sin
## declarar conserva el apaisado en las dos orientaciones.
static func admitir_vertical(marco: Control) -> void:
	marco.set_meta(_CON_DISENO_VERTICAL, true)


## Declara que `marco` usa el diseño táctil también en apaisado con el modo táctil: es el diseño
## vertical sobre el lienzo de `LienzoDelTelefono`. Un marco que sólo se declaró vertical lo usa
## sólo en vertical.
static func admitir_diseno_tactil(marco: Control) -> void:
	admitir_vertical(marco)
	marco.set_meta(_CON_DISENO_TACTIL, true)


## El área segura de una pantalla de `disponible` píxeles: lo que no tapan la isla, el notch, el
## indicador de inicio ni las esquinas. Los controles y el texto de todas las pantallas van
## adentro; el fondo llega a los bordes.
static func area_segura(disponible: Vector2) -> Rect2:
	return AreaSegura.en(disponible)


## Si `marco` usa el diseño táctil en `disponible`: en vertical siempre que admita vertical, y en
## apaisado táctil sólo si además admitió diseño táctil.
static func usa_diseno_tactil(marco: Control, disponible: Vector2) -> bool:
	var vertical := tamano_del_diseno(disponible) == TAMANO_VERTICAL
	var tactil := (
		marco.has_meta(_CON_DISENO_TACTIL) and LienzoDelTelefono.con_diseno_tactil(disponible)
	)
	return marco.has_meta(_CON_DISENO_VERTICAL) and (vertical or tactil)


## Escala `marco` para que el lienzo entre en el área segura de una pantalla de `disponible`
## píxeles, y lo centra ahí. Un marco con diseño vertical, en vertical, toma el lienzo del
## teléfono: llena el área segura con la escala de toda la interfaz. Lo mismo hace un marco con
## diseño táctil en apaisado con el modo táctil.
static func ajustar(marco: Control, disponible: Vector2) -> void:
	if usa_diseno_tactil(marco, disponible):
		LienzoDelTelefono.ajustar(marco, disponible)
		return
	if marco.has_meta(_CON_DISENO_VERTICAL):
		marco.size = TAMANO_DEL_DISENO
	encajar(marco, area_segura(disponible))


## Escala `marco`, con un lienzo de `diseno`, para que entre en `lugar`, y lo centra ahí. `lugar`
## ya tiene que estar dentro del área segura.
static func encajar(marco: Control, lugar: Rect2, diseno: Vector2 = TAMANO_DEL_DISENO) -> void:
	var factor := minf(lugar.size.x / diseno.x, lugar.size.y / diseno.y)
	marco.scale = Vector2.ONE * factor
	marco.position = lugar.position + (lugar.size - diseno * factor) / 2.0


## Mientras `disponible` use el diseño táctil, `control` ocupa `lugar`, en unidades del lienzo
## táctil. Después vuelve a donde estaba.
static func colocar_al_tacto(control: Control, disponible: Vector2, lugar: Rect2) -> void:
	if not control.has_meta(_LUGAR_APAISADO):
		control.set_meta(_LUGAR_APAISADO, Rect2(control.position, control.size))
	var destino: Rect2 = control.get_meta(_LUGAR_APAISADO)
	if LienzoDelTelefono.con_diseno_tactil(disponible):
		destino = lugar
	control.position = destino.position
	control.size = destino.size


## El lienzo táctil entra en un teléfono a menos de la mitad: con las medidas del apaisado, un
## dedo no le acierta a un botón. Mientras `disponible` use el diseño táctil y `activo` sea
## verdadero, `control` toma `tamano` y `letra`. Después recupera su tamaño mínimo y la letra del
## tema, así que no puede traer una letra propia.
static func agrandar_al_tacto(
	control: Control, disponible: Vector2, tamano: Vector2, letra: int, activo: bool = true
) -> void:
	if not control.has_meta(_TAMANO_APAISADO):
		control.set_meta(_TAMANO_APAISADO, control.custom_minimum_size)
	if activo and LienzoDelTelefono.con_diseno_tactil(disponible):
		control.custom_minimum_size = tamano
		control.add_theme_font_size_override(&"font_size", letra)
		return
	control.custom_minimum_size = control.get_meta(_TAMANO_APAISADO)
	control.remove_theme_font_size_override(&"font_size")
