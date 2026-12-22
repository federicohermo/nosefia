shader_type spatial;
render_mode cull_disabled, depth_draw_never;

uniform float intensidad_lluvia = 1.0;
uniform float tiempo_lluvia = 0.0;
uniform sampler2D marcas_del_vidrio : filter_linear_mipmap, repeat_enable;
uniform vec3 tinte : source_color = vec3(0.21, 0.32, 0.30);

varying vec3 punto;

void vertex() {
	punto = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Hilos de lluvia sobre el paño fijo. La ventanilla de atención queda limpia.
float lluvia(vec2 metros) {
	float columna = metros.x * 23.0;
	float azar = fract(sin(floor(columna) * 71.31) * 4375.3);
	float fase = fract(metros.y * 0.71 + tiempo_lluvia * (0.06 + azar * 0.12) + azar * 19.0);
	float ancho = max(fwidth(columna), 0.015);
	float eje = fract(columna) - 0.2 - 0.6 * azar + 0.032 * sin(metros.y * 43.0 + azar);
	float hilo = 1.0 - smoothstep(0.0, 0.036 + ancho, abs(eje));
	float cola = smoothstep(0.0, 0.009, fase) * (1.0 - smoothstep(0.008, 0.18, fase));
	return hilo * cola * smoothstep(0.3, 0.85, azar) * (1.0 - smoothstep(0.12, 0.48, ancho));
}

void fragment() {
	// El material también viste las heladeras. Sólo el cerramiento exterior pierde el reflejo.
	float lateral = step(punto.x, -2.48);
	float exterior = max(lateral, step(6.2, punto.z));
	// La pasada de trapo continúa entre paños. Las puertas conservan sus propias UV al abrir.
	vec2 uv_marcas = mix(UV, vec2(-punto.z, -punto.y) / 2.45, lateral);
	float huella = texture(marcas_del_vidrio, uv_marcas).r;
	float marcas = mix(smoothstep(0.19, 0.37, huella), smoothstep(0.20, 0.294, huella), exterior);
	float rasante = (1.0 - exterior) * pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 4.0);
	// En el paño de las mesas, dos filetes de vinilo dejan libre la vista a la playa.
	float borde = max(fwidth(punto.y), 0.001);
	float banda = 1.0 - smoothstep(0.022, 0.022 + borde, abs(punto.y - 1.04));
	float linea = 1.0 - smoothstep(0.006, 0.006 + borde, abs(punto.y - 0.988));
	float vinilo = max(banda, linea) * lateral;
	float agua = lluvia(vec2(mix(punto.x, punto.z, lateral), punto.y))
		* intensidad_lluvia * max(lateral, step(1.65, punto.x));
	ALBEDO = mix(tinte * 0.35, vec3(0.05, 0.73, 0.76), vinilo);
	ROUGHNESS = mix(0.13 + marcas * 0.27, 1.0, exterior);
	SPECULAR = 0.85 * (1.0 - exterior);
	vec3 seco = mix(vec3(0.08), vec3(0.24, 0.26, 0.23), exterior) * marcas;
	EMISSION = tinte * 0.12 + seco + vec3(0.28, 0.36, 0.35) * agua;
	float opacidad = 0.19 + marcas * mix(0.21, 0.32, exterior) + rasante * 0.46;
	// El vaho se junta en las esquinas frías del paño de las mesas.
	float esquina = smoothstep(3.35, 5.9, -punto.z + huella * 0.58);
	float vaho = lateral * esquina * (1.0 - smoothstep(1.1, 2.3, punto.y + marcas * 0.3));
	ALBEDO += vec3(0.11, 0.15, 0.17) * vaho;
	ALPHA = mix(opacidad + agua * 0.12 + vaho * 0.26, 0.84, vinilo);
}
