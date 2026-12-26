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
	vec2 c = uv - vec2(0.5);
	float r = length(vec2(c.x, c.y * 1.4)) * 2.0;
	float radial = smoothstep(1.0, 0.25, r);
	float fall = smoothstep(0.0, 0.45, uv.y) * smoothstep(1.0, 0.55, uv.y);
	float dist = length(VERTEX);
	float near_fade = smoothstep(0.6, 2.4, dist);
	float far_fade = smoothstep(70.0, 40.0, dist);
	float pulse = 0.82 + 0.18 * sin(TIME * 0.7 + uv.y * 4.0);
	vec3 col = mix(shaft_col.rgb, vec3(0.62, 0.74, 1.0), night);
	float a = shaft_col.a * radial * fall * near_fade * far_fade * pulse * strength;
	ALBEDO = col * a;
	ALPHA = a;
}
