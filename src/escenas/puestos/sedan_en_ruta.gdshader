shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D perfil : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D extremos : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 rumbo = vec2(0.0, 1.0);
uniform float carroceria = 0.0;
uniform float faroles = 0.0;

varying float frontal;

void vertex() {
	// El cartel gira hacia el observador sólo sobre el eje vertical.
	vec3 centro = MODEL_MATRIX[3].xyz;
	vec3 vista = normalize(vec3(CAMERA_POSITION_WORLD.x - centro.x, 0.0, CAMERA_POSITION_WORLD.z - centro.z));
	vec3 derecha = vec3(vista.z, 0.0, -vista.x);
	frontal = dot(vista.xz, rumbo);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(centro + derecha * VERTEX.x + vec3(0.0, VERTEX.y, 0.0), 1.0);
}

void fragment() {
	// Dos caras del mismo sprite. La unión recorre el capot, el vidrio y el techo.
	float x = (UV.x - 0.5) * 5.8;
	float y = UV.y;
	float seno = abs(frontal);
	float lateral = sqrt(max(0.0, 1.0 - frontal * frontal));
	float ancho = 1.085 * seno;
	float signo = frontal > 0.0 ? 1.0 : -1.0;
	float arriba = smoothstep(0.05, 0.38, y);
	float abajo = smoothstep(0.37, 0.5, y);
	float largo = frontal > 0.0 ? 0.31 + 0.7 * arriba + 1.23 * abajo : 0.89 + 0.68 * arriba + 0.66 * abajo;
	float u = (x - signo * ancho * 0.78) / max(0.01, 4.96 * lateral) + 0.5;
	vec4 lado = texture(perfil, vec2(u, y));
	lado.a *= step(0.0, u) * step(u, 1.0) * smoothstep(0.0, 0.1, lateral);
	float v = (x + signo * lateral * largo) / max(0.001, 2.0 * ancho) + 0.5;
	vec4 cara = texture(extremos, vec2((clamp(v, 0.0, 1.0) + step(frontal, 0.0)) * 0.5, y));
	cara.a *= step(0.0, v) * step(v, 1.0) * smoothstep(0.04, 0.28, seno);
	float alfa = cara.a + lado.a * (1.0 - cara.a);
	vec3 color = (cara.rgb * cara.a + lado.rgb * lado.a * (1.0 - cara.a)) / max(alfa, 0.001);
	// Las ópticas siguen siendo visibles cuando la chapa ya se pierde en la lluvia.
	float luz = smoothstep(0.47, 0.93, max(color.r, color.g));
	vec2 foco = vec2((abs(v - 0.5) - 0.3125) * 2.17, (y - (frontal > 0.0 ? 0.56 : 0.53)) * 1.63);
	float radio = dot(foco, foco);
	float halo = (exp(-radio * 11.0) * 0.33 + exp(-radio * 58.0) * 0.8) * smoothstep(0.46, 0.91, seno);
	vec3 optica = frontal > 0.0 ? vec3(1.0, 0.93, 0.67) : vec3(1.0, 0.045, 0.008);
	ALBEDO = color * mix(0.65 + 0.35 * carroceria, 1.18, luz) + optica * halo;
	ALPHA = max(alfa * mix(carroceria, faroles, luz), halo * faroles);
}
