shader_type spatial;
render_mode cull_disabled, depth_draw_never;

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
	float fase = fract(metros.y * 0.71 + TIME * (0.06 + azar * 0.12) + azar * 19.0);
	float ancho = max(fwidth(columna), 0.015);
	float eje = fract(columna) - 0.2 - 0.6 * azar + 0.032 * sin(metros.y * 43.0 + azar);
	float hilo = 1.0 - smoothstep(0.0, 0.036 + ancho, abs(eje));
	float cola = smoothstep(0.0, 0.009, fase) * (1.0 - smoothstep(0.008, 0.18, fase));
	return hilo * cola * smoothstep(0.3, 0.85, azar) * (1.0 - smoothstep(0.12, 0.48, ancho));
}

void fragment() {
	float marcas = smoothstep(0.19, 0.37, texture(marcas_del_vidrio, UV).r);
	// El material también viste las heladeras. Sólo el cerramiento exterior pierde el reflejo.
	float exterior = max(step(punto.x, -2.48), step(6.2, punto.z));
	float rasante = (1.0 - exterior) * pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 4.0);
	// En el paño de las mesas, dos filetes de vinilo dejan libre la vista a la playa.
	float borde = max(fwidth(punto.y), 0.001);
	float banda = 1.0 - smoothstep(0.022, 0.022 + borde, abs(punto.y - 1.04));
	float linea = 1.0 - smoothstep(0.006, 0.006 + borde, abs(punto.y - 0.988));
	float lateral = step(punto.x, -2.48);
	float vinilo = max(banda, linea) * lateral;
	float agua = lluvia(vec2(mix(punto.x, punto.z, lateral), punto.y))
		* max(lateral, step(1.65, punto.x));
	ALBEDO = mix(tinte * 0.35, vec3(0.87, 0.70, 0.39), vinilo);
	ROUGHNESS = mix(0.13 + marcas * 0.27, 1.0, exterior);
	SPECULAR = 0.85 * (1.0 - exterior);
	EMISSION = tinte * 0.12 + vec3(marcas * 0.08) + vec3(0.28, 0.36, 0.35) * agua;
	ALPHA = mix(0.19 + marcas * 0.21 + rasante * 0.46 + agua * 0.12, 0.84, vinilo);
}
