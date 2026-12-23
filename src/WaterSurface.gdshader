shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, blend_mix, depth_draw_always;
// Lightweight animated water for river / lagoon / honey-adjacent pools.
uniform vec4 deep_col : source_color = vec4(0.08, 0.28, 0.38, 0.86);
uniform vec4 shallow_col : source_color = vec4(0.22, 0.55, 0.58, 0.72);
uniform float cheap = 0.0;
uniform float night = 0.0;
uniform float rain = 0.0;
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float amp = cheap > 0.5 ? 0.012 : 0.035;
	float w = sin(TIME * 1.35 + wpos.x * 0.42 + wpos.z * 0.31);
	w += sin(TIME * 0.77 - wpos.z * 0.55 + wpos.x * 0.18) * 0.55;
	VERTEX.y += w * amp;
}
void fragment() {
	vec2 uv = wpos.xz * 0.22;
	float n1 = sin(uv.x * 6.2 + TIME * 1.1) * sin(uv.y * 5.4 - TIME * 0.8);
	float n2 = sin((uv.x + uv.y) * 9.0 - TIME * 1.6);
	float ripple = n1 * 0.55 + n2 * 0.25;
	if (cheap < 0.5 && rain > 0.0) {
		ripple += sin(TIME * 8.0 + wpos.x * 3.0) * 0.08 * rain;
	}
	vec3 col = mix(deep_col.rgb, shallow_col.rgb, 0.45 + 0.25 * ripple);
	col = mix(col, col * vec3(0.55, 0.68, 0.95), night);
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.4);
	ALBEDO = col;
	ROUGHNESS = mix(0.08, 0.22, cheap);
	METALLIC = 0.04;
	SPECULAR = 0.85;
	ALPHA = mix(deep_col.a, 0.92, fres);
	EMISSION = col * (0.04 + fres * (cheap > 0.5 ? 0.06 : 0.16)) * mix(1.0, 0.55, night);
	NORMAL = normalize(NORMAL + vec3(ripple * 0.18, 0.0, ripple * 0.12));
}
