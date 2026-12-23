shader_type spatial;
render_mode unshaded, cull_disabled;

#include "exterior_proyeccion.gdshaderinc"

uniform vec3 surtidor_cercano;
uniform vec3 surtidor_lejano;
uniform vec3 auto_estacionado;
uniform float escala_auto = 1.0;
uniform bool hay_auto = true;
uniform vec3 posicion_cono = vec3(1.25, 0.0, 9.35);
uniform float encendido_lejano = 0.0;
uniform bool auto_en_ruta = false;
uniform vec3 posicion_auto;
uniform vec2 curvas;
uniform float centro_ruta;
uniform vec2 rumbo = vec2(0.0, 1.0);
uniform float faroles = 0.0;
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
	vec2 rel_auto = punto_mundial.xz - auto_estacionado.xz;
	// Sombra orientada con la caja 2.5D del auto estacionado (-70°: largo hacia (-0.94, -0.34), ancho hacia (-0.34, 0.94)).
	vec2 eje_auto = vec2(dot(rel_auto, vec2(-0.342, 0.940)), dot(rel_auto, vec2(-0.940, -0.342)));
	vec2 bajo_el_auto = eje_auto / (vec2(1.08, 2.38) * escala_auto);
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
	// Banquinas de la ruta detrás de la estación. Las marcas se pierden con la distancia.
	float curva = terreno.y < 0.0 ? curvas.x : curvas.y;
	float desvio = terreno.x - centro_ruta + curva * terreno.y * terreno.y;
	float pendiente = 2.0 * curva * terreno.y;
	float lateral = desvio * inversesqrt(1.0 + pendiente * pendiente);
	float ruta = smoothstep(11.8, 14.2, -terreno.x);
	float banquina = smoothstep(2.7, 3.3, abs(lateral - 0.5) + 0.14 * grano);
	float raya = 1.0 - smoothstep(0.035, 0.05 + fwidth(lateral), abs(lateral + 1.9));
	float desgaste = smoothstep(0.45, 0.60, ruido(terreno * 4.0));
	color += vec3(0.13, 0.125, 0.08) * ruta * raya * desgaste * (1.0 - smoothstep(0.1, 0.8, fwidth(lateral)));
	color = mix(color, vegetacion_baja(terreno), banquina * ruta);
	color *= 1.0 - 0.46 * smoothstep(15.0, 38.0, -terreno.x);
	// Luces y sombra giran en el mismo sistema de coordenadas que el auto.
	if (auto_en_ruta) {
		vec2 relativo = terreno - posicion_auto.xz;
		vec2 distancia = vec2(dot(relativo, vec2(rumbo.y, -rumbo.x)), dot(relativo, rumbo));
		vec2 bajo_el_sedan = distancia / vec2(0.94, 2.12);
		contacto = max(contacto, faroles * exp(-dot(bajo_el_sedan, bajo_el_sedan)));
		float avance = distancia.y - 2.13;
		float ancho = 0.81 + max(avance, 0.0) * 0.24;
		float eje_farol = (abs(distancia.x) - 0.68) / ancho;
		float haz = exp(-eje_farol * eje_farol) * smoothstep(0.0, 1.2, avance)
			* (1.0 - smoothstep(3.0, 12.0, avance));
		color += vec3(0.29, 0.27, 0.19) * faroles * haz * (0.42 + brillo * grano);
		vec2 cola = vec2(abs(distancia.x) - 0.65, distancia.y + 2.35) / vec2(0.44, 0.68);
		color += vec3(0.19, 0.016, 0.006) * faroles * exp(-dot(cola, cola)) * (0.3 + brillo);
	}
	ALBEDO = color * (1.0 - 0.55 * contacto);
	ROUGHNESS = 0.95;
}
