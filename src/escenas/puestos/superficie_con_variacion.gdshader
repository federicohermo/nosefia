// Superficie opaca con mapa de variación o suciedad proyectado en coordenadas de mundo.
// Reemplaza `detail_enabled` + `uv2_triplanar` de StandardMaterial3D para mantener bajo el conteo
// de samplers y varyings en GPUs móviles WebGL2 (Adreno 619, Mali-G57) sin cambiar el aspecto.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D textura_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D textura_variacion : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D textura_emision : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 color_emision : source_color = vec3(0.0);
uniform float energia_emision = 1.0;
uniform float rugosidad : hint_range(0.0, 1.0) = 0.7;
uniform vec3 escala_variacion = vec3(1.0);
uniform vec3 desplazamiento_variacion = vec3(0.0);

varying vec3 pos_variacion;
varying vec3 normal_mundial;

void vertex() {
	vec3 mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	pos_variacion = (mundo * escala_variacion + desplazamiento_variacion) * vec3(1.0, -1.0, 1.0);
	normal_mundial = abs(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec2 uv_var;
	if (normal_mundial.y >= normal_mundial.x && normal_mundial.y >= normal_mundial.z) {
		uv_var = pos_variacion.xz;
	} else if (normal_mundial.z >= normal_mundial.x) {
		uv_var = pos_variacion.xy;
	} else {
		uv_var = pos_variacion.zy * vec2(-1.0, 1.0);
	}
	vec3 base = texture(textura_albedo, UV).rgb;
	vec4 variacion = texture(textura_variacion, uv_var);
	ALBEDO = mix(base, base * variacion.rgb, variacion.a);
	METALLIC = 0.0;
	ROUGHNESS = rugosidad;
	SPECULAR = 0.5;
	EMISSION = color_emision * texture(textura_emision, UV).rgb * energia_emision;
}
