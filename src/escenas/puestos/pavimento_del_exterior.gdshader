shader_type spatial;
render_mode unshaded, cull_disabled;

#include "exterior_proyeccion.gdshaderinc"

uniform vec3 surtidor_cercano;
uniform vec3 surtidor_lejano;
uniform vec3 auto_estacionado;

void vertex() {
	punto_mundial = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 color = asfalto(punto_mundial.xz);
	// Contacto estático del edificio. El cielo no puede escribir esta sombra sobre el piso.
	float junto_al_lateral = exp(-abs(punto_mundial.x + 2.50) * 4.0)
		* step(-16.5, punto_mundial.z) * step(punto_mundial.z, 6.4);
	float junto_al_frente = exp(-abs(punto_mundial.z - 6.30) * 4.0)
		* step(-2.6, punto_mundial.x) * step(punto_mundial.x, 14.5);
	vec2 cerca = (punto_mundial.xz - surtidor_cercano.xz) / vec2(0.9, 1.75);
	vec2 lejos_del_surtidor = (punto_mundial.xz - surtidor_lejano.xz) / vec2(0.85, 2.0);
	float contacto_de_islas = max(exp(-dot(cerca, cerca)), exp(-dot(lejos_del_surtidor, lejos_del_surtidor)));
	vec2 bajo_el_auto = (punto_mundial.xz - auto_estacionado.xz) / vec2(0.45, 1.5);
	float contacto_del_auto = exp(-dot(bajo_el_auto, bajo_el_auto));
	float contacto = max(max(junto_al_lateral, junto_al_frente), max(contacto_de_islas, contacto_del_auto));
	// Luz de la marquesina sobre el asfalto, centrada en las islas de la foto.
	vec2 playa = cerca * vec2(0.22, 0.34);
	vec2 segunda_isla = lejos_del_surtidor * vec2(0.23, 0.4);
	float luz = exp(-dot(playa, playa)) + 0.55 * exp(-dot(segunda_isla, segunda_isla));
	color *= vec3(0.72, 0.82, 0.91) + vec3(2.85, 2.22, 1.66) * luz;
	// Reflejo alargado de la marquesina, roto por la rugosidad del asfalto mojado.
	vec2 a_isla = surtidor_cercano.xz - CAMERA_POSITION_WORLD.xz;
	vec2 eje = a_isla / max(length(a_isla), 0.001);
	vec2 delta = punto_mundial.xz - surtidor_cercano.xz;
	float transversal = dot(delta, vec2(-eje.y, eje.x));
	float grano = ruido(vec2(transversal * 6.0, dot(delta, eje) * 48.0));
	float reflejo = exp(-4.0 * transversal * transversal) * smoothstep(0.22, 0.9, grano);
	color += vec3(0.19, 0.19, 0.14) * reflejo * luz * step(dot(delta, eje), 0.0);
	ALBEDO = color * (1.0 - 0.55 * contacto);
	ROUGHNESS = 0.95;
}
