shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, blend_mix, depth_draw_always;
uniform float glistening = 1.0;
uniform float shaken = 0.0;
uniform float night = 0.0;
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float bob = sin(TIME * 2.4 + wpos.x * 1.7 + wpos.z) * 0.012 * (1.0 - shaken);
	VERTEX.y += bob;
}
void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 3.0);
	vec3 dew = mix(vec3(0.72, 0.86, 0.92), vec3(0.55, 0.68, 0.95), night);
	ALBEDO = dew * mix(0.55, 0.9, shaken);
	ROUGHNESS = mix(0.04, 0.28, shaken);
	SPECULAR = 1.0;
	METALLIC = 0.0;
	ALPHA = mix(0.55, 0.18, shaken);
	EMISSION = dew * glistening * (0.08 + fres * 0.55) * (1.0 - shaken * 0.7);
}
