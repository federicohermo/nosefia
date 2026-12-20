## Cuánto abre la vista según la forma de la pantalla. La cámara declara su campo vertical. En una
## pantalla alta ese campo deja una franja angosta a lo ancho, y se abre hasta cubrir el mínimo.
class_name CampoDeVision
extends RefCounted

## En grados.
const HORIZONTAL_MINIMO := 60.0


static func vertical(de_la_escena: float, pantalla: Vector2) -> float:
	if pantalla.x <= 0.0 or pantalla.y <= 0.0 or pantalla.x >= pantalla.y:
		return de_la_escena
	var medio_alto := tan(deg_to_rad(HORIZONTAL_MINIMO) / 2.0) * pantalla.y / pantalla.x
	return maxf(de_la_escena, rad_to_deg(atan(medio_alto)) * 2.0)
