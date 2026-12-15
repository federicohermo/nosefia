shader_type spatial;
render_mode unshaded, cull_disabled;

#include "exterior_proyeccion.gdshaderinc"

uniform vec3 surtidor_cercano;
uniform vec3 surtidor_lejano;
uniform vec3 auto_estacionado;
uniform bool hay_auto = true;
uniform vec3 posicion_cono = vec3(1.25, 0.0, 9.35);
uniform float encendido_lejano = 0.0;
uniform float paso = 0.0;
uniform float lluvia = 0.85;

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
	float contacto_del_auto = hay_auto ? exp(-dot(bajo_el_auto, bajo_el_auto)) : 0.0;
	vec2 bajo_el_cono = (punto_mundial.xz - posicion_cono.xz) / vec2(0.31, 0.38);
	float contacto = max(max(junto_al_lateral, junto_al_frente), max(contacto_de_islas, contacto_del_auto));
	contacto = max(contacto, exp(-dot(bajo_el_cono, bajo_el_cono)));
	// Luz de la marquesina sobre el asfalto, centrada en las islas de la foto.
	vec2 playa = cerca * vec2(0.22, 0.34);
	vec2 segunda_isla = lejos_del_surtidor * vec2(0.23, 0.4);
	float luz = exp(-dot(playa, playa)) + mix(0.07, 0.55, encendido_lejano) * exp(-dot(segunda_isla, segunda_isla));
	color *= vec3(0.72, 0.82, 0.91) + vec3(2.85, 2.22, 1.66) * luz;
	// Reflejo alargado de la marquesina, roto por la rugosidad del asfalto mojado.
	vec2 a_isla = surtidor_cercano.xz - CAMERA_POSITION_WORLD.xz;
	vec2 eje = a_isla / max(length(a_isla), 0.001);
	vec2 delta = punto_mundial.xz - surtidor_cercano.xz;
	float transversal = dot(delta, vec2(-eje.y, eje.x));
	float grano = ruido(vec2(transversal * 6.0, dot(delta, eje) * 48.0));
	float reflejo = exp(-4.0 * transversal * transversal) * smoothstep(0.22, 0.9, grano);
	color += vec3(0.19, 0.19, 0.14) * reflejo * luz * step(dot(delta, eje), 0.0);
	// Los bajos del pavimento acumulan agua. Los brillos se cortan en el árido.
	vec2 terreno = punto_mundial.xz;
	float agua = smoothstep(0.44, 0.63, ruido(terreno * vec2(0.77, 1.4)) + 0.075 * grano);
	float brillo = agua * (0.66 + 0.34 * lluvia);
	color *= 1.0 - 0.15 * brillo;
	color += vec3(0.047, 0.059, 0.061) * brillo * (0.4 + grano) * (0.2 + luz);
	// El vehículo pasa detrás de los surtidores. Sólo llega el barrido de sus faros.
	if (paso > 0.0 && paso < 1.0) {
		float z = mix(-23.0, 23.0, paso);
		vec2 distancia = terreno - vec2(-15.2, z);
		float avance = distancia.y;
		float ancho = 0.9 + max(avance, 0.0) * 0.26;
		float eje_farol = (abs(distancia.x - avance * 0.3) - 0.68) / ancho;
		float haz = exp(-eje_farol * eje_farol) * smoothstep(0.0, 2.2, avance)
			* (1.0 - smoothstep(3.0, 13.0, avance));
		float intensidad = smoothstep(0.08, 0.25, paso) * (1.0 - smoothstep(0.68, 0.9, paso));
		color += vec3(0.26, 0.24, 0.17) * intensidad * haz * (0.42 + brillo * grano);
	}
	ALBEDO = color * (1.0 - 0.55 * contacto);
	ROUGHNESS = 0.95;
}
