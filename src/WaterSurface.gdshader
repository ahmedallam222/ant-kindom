shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, blend_mix, depth_draw_always;
// Animated water for river / lagoon / garden pond / rising flood sheets.
uniform vec4 deep_col : source_color = vec4(0.03, 0.28, 0.38, 0.82);
uniform vec4 shallow_col : source_color = vec4(0.08, 0.48, 0.54, 0.70);
uniform vec4 foam_col : source_color = vec4(0.78, 0.90, 0.88, 0.85);
uniform float cheap = 0.0;
uniform float night = 0.0;
uniform float rain = 0.0;
uniform float flood = 0.0;
uniform float foam = 0.35;
varying vec3 wpos;
varying vec2 mesh_uv;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mesh_uv = UV;
	float amp = cheap > 0.5 ? 0.018 : 0.062;
	float w = sin(TIME * 1.35 + wpos.x * 0.42 + wpos.z * 0.31);
	w += sin(TIME * 0.77 - wpos.z * 0.55 + wpos.x * 0.18) * 0.55;
	w += sin(TIME * 2.1 + wpos.x * 0.9 - wpos.z * 0.7) * 0.28 * flood;
	VERTEX.y += w * amp;
}
void fragment() {
	vec2 uv = wpos.xz * 0.28;
	float n1 = sin(uv.x * 6.2 + TIME * 1.1) * sin(uv.y * 5.4 - TIME * 0.8);
	float n2 = sin((uv.x + uv.y) * 9.0 - TIME * 1.6);
	float n3 = sin(uv.x * 13.0 - TIME * 2.2) * cos(uv.y * 11.0 + TIME * 1.4);
	float ripple = n1 * 0.55 + n2 * 0.28 + n3 * 0.18;
	if (cheap < 0.5 && rain > 0.0) {
		ripple += sin(TIME * 8.0 + wpos.x * 3.0) * 0.10 * rain;
	}
	vec3 col = mix(deep_col.rgb, shallow_col.rgb, 0.42 + 0.32 * ripple);
	col += vec3(0.04, 0.08, 0.09) * ripple;
	col = mix(col, col * vec3(0.55, 0.68, 0.95), night);
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.2);
	float edge = 0.0;
	if (foam > 0.01) {
		float rim = 0.0;
		if (mesh_uv.x >= 0.0 && mesh_uv.x <= 1.0 && mesh_uv.y >= 0.0 && mesh_uv.y <= 1.0) {
			vec2 c = mesh_uv * 2.0 - 1.0;
			rim = smoothstep(0.72, 0.98, length(c));
		}
		float r = length(wpos.xz - vec2(9.0, 9.0));
		float reach = max(3.45, 2.6 + flood * 2.4);
		float pond = smoothstep(reach - 0.9, reach - 0.2, r) * (1.0 - smoothstep(reach - 0.05, reach + 0.25, r));
		edge = max(rim * 0.85, pond) * foam;
		edge = max(edge, fres * 0.28 * foam);
		edge += abs(ripple) * 0.08 * foam;
	}
	col = mix(col, foam_col.rgb, clamp(edge, 0.0, 0.72));
	ALBEDO = col * vec3(0.72, 0.92, 0.96);
	ROUGHNESS = mix(0.12, 0.28, cheap);
	METALLIC = 0.04;
	SPECULAR = 0.48;
	ALPHA = mix(clamp(deep_col.a + flood * 0.10, 0.35, 0.92), 0.90, fres);
	EMISSION = col * (0.02 + fres * (cheap > 0.5 ? 0.03 : 0.08)) * mix(1.0, 0.62, night);
	EMISSION += vec3(0.06, 0.16, 0.20) * fres * 0.06;
	NORMAL = normalize(NORMAL + vec3(ripple * 0.28, 0.0, ripple * 0.22));
}
