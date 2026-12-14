shader_type spatial;
render_mode cull_disabled, depth_draw_never;

uniform sampler2D marcas_del_vidrio : filter_linear_mipmap, repeat_enable;
uniform vec3 tinte : source_color = vec3(0.21, 0.32, 0.30);

varying vec3 punto;

void vertex() {
	punto = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float marcas = smoothstep(0.19, 0.37, texture(marcas_del_vidrio, UV).r);
	float rasante = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 4.0);
	// En el paño de las mesas, dos filetes de vinilo dejan libre la vista a la playa.
	float borde = max(fwidth(punto.y), 0.001);
	float banda = 1.0 - smoothstep(0.022, 0.022 + borde, abs(punto.y - 1.04));
	float linea = 1.0 - smoothstep(0.006, 0.006 + borde, abs(punto.y - 0.988));
	float vinilo = max(banda, linea) * step(punto.x, -2.48);
	ALBEDO = mix(tinte * 0.35, vec3(0.87, 0.70, 0.39), vinilo);
	ROUGHNESS = mix(0.13 + marcas * 0.27, 0.65, vinilo);
	SPECULAR = 0.85;
	EMISSION = tinte * 0.16 + vec3(marcas * 0.09);
	ALPHA = mix(0.17 + marcas * 0.23 + rasante * 0.40, 0.84, vinilo);
}
