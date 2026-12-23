shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec4 shaft_col : source_color = vec4(1.0, 0.86, 0.55, 0.22);
uniform float night = 0.0;
uniform float strength = 1.0;
varying vec2 uv;
void vertex() {
	uv = UV;
	VERTEX.x += sin(TIME * 0.35 + VERTEX.y * 0.4) * 0.04;
}
void fragment() {
	float edge = smoothstep(0.0, 0.22, uv.x) * smoothstep(1.0, 0.78, uv.x);
	float fall = smoothstep(0.0, 0.18, uv.y) * smoothstep(1.0, 0.35, uv.y);
	float pulse = 0.82 + 0.18 * sin(TIME * 0.7 + uv.y * 4.0);
	vec3 col = mix(shaft_col.rgb, vec3(0.62, 0.74, 1.0), night);
	float a = shaft_col.a * edge * fall * pulse * strength;
	ALBEDO = col * a;
	ALPHA = a;
}
