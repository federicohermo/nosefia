// El material compartido por productos de la góndola, cajas y útiles de limpieza.
//
// Un solo programa de iluminación cubre todas las piezas con oclusión de contacto; cada material
// elige su deformación de vértice (0 = rígido, 1 = cabeza de mopa, 2 = manija del balde,
// 3 = fibras de la mopa) para no multiplicar variantes en web.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 color : source_color = vec4(1.0);
uniform sampler2D textura : source_color, hint_default_white, filter_nearest_mipmap, repeat_enable;
uniform vec3 escala_uv = vec3(1.0);
uniform vec3 desplazamiento_uv = vec3(0.0);
uniform float rugosidad : hint_range(0.0, 1.0) = 0.5;
uniform float metalico : hint_range(0.0, 1.0) = 0.0;
uniform float especular : hint_range(0.0, 1.0) = 0.5;
uniform int deformacion = 0;
uniform vec4 color_del_agua : source_color = vec4(0.74, 0.89, 0.98, 1.0);
uniform float humedad = 0.0;

#include "res://src/escenas/objetos/articulacion_de_cabeza.gdshaderinc"
#include "res://src/escenas/objetos/deformacion_de_fibras.gdshaderinc"
#include "res://src/escenas/objetos/giro_de_manija.gdshaderinc"
// Los valores de la oclusión de contacto. Sin ellos vale 0 y no cambia nada.
#include "res://src/escenas/objetos/oclusion_de_contacto.gdshaderinc"

void vertex() {
	if (deformacion == 1) {
		articular_cabeza(VERTEX, NORMAL);
	} else if (deformacion == 2) {
		girar_manija(VERTEX, NORMAL, UV2);
	} else if (deformacion == 3) {
		deformar_fibras(VERTEX, NORMAL, MODEL_MATRIX, UV2);
	}
	contacto = contacto_del_vertice(MODEL_MATRIX, VERTEX, NORMAL);
}

void fragment() {
	vec3 tex = texture(textura, UV * escala_uv.xy + desplazamiento_uv.xy).rgb;
	vec3 base = color.rgb * tex;
	if (deformacion == 3) {
		if (humedad <= 0.001) {
			ALBEDO = oscurecer_por_contacto(base);
			ROUGHNESS = 0.92;
			SPECULAR = 0.08;
		} else {
			// Humedad por porosidad: oscurece y satura el algodón (0..0,35) sin pow() por canal;
			// recién después cae la rugosidad y sube el brillo de la película superficial.
			float poro = clamp(humedad / 0.35, 0.0, 1.0);
			vec3 empapada = mix(base, base * base * 0.92, poro);
			// El agua limpia oscurece la fibra natural; el jabón teñido conserva su color.
			float croma = max(color_del_agua.r, max(color_del_agua.g, color_del_agua.b))
				- min(color_del_agua.r, min(color_del_agua.g, color_del_agua.b));
			float tinte = smoothstep(0.28, 0.55, croma) * clamp(humedad * 1.15, 0.0, 0.8);
			vec3 color_final = mix(empapada, color_del_agua.rgb * mix(0.65, 0.88, tex.r), tinte);
			ALBEDO = oscurecer_por_contacto(color_final);
			ROUGHNESS = mix(0.92, 0.22, smoothstep(0.18, 0.65, humedad));
			SPECULAR = mix(0.08, 0.45, smoothstep(0.18, 0.55, humedad));
		}
	} else {
		ALBEDO = oscurecer_por_contacto(base);
		METALLIC = metalico;
		ROUGHNESS = rugosidad;
		SPECULAR = especular;
	}
}
