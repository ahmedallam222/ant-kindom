shader_type spatial;
render_mode cull_disabled;
uniform vec4 leaf_col : source_color = vec4(0.28, 0.48, 0.18, 1.0);
uniform float wind_strength = 1.0;
uniform float cheap = 0.0;
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = cheap > 0.5 ? 0.0 : wind_strength;
	float t = TIME * 1.15;
	float g = sin(t + wpos.x * 0.35 + wpos.z * 0.22);
	VERTEX.x += g * 0.08 * sway * UV.y;
	VERTEX.z += cos(t * 0.8 + wpos.z * 0.3) * 0.05 * sway * UV.y;
}
void fragment() {
	float rib = 1.0 - smoothstep(0.0, 0.18, abs(UV.x - 0.5));
	ALBEDO = leaf_col.rgb * (0.86 + rib * 0.18);
	ROUGHNESS = 0.62;
	BACKLIGHT = leaf_col.rgb * 0.35;
}
