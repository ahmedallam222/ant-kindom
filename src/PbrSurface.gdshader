shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
// Mobile GL Compatibility PBR: one albedo fetch, optional normal/roughness.
// Quality is switched by uniforms so Low/Balanced/Cinematic share one variant.
uniform sampler2D albedo_map : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D normal_map : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D rough_map : hint_default_white, repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float uv_scale = 0.18;
uniform float wet = 0.0;
uniform float use_maps = 1.0;
uniform float use_normal = 1.0;
uniform float use_rough = 1.0;
uniform float vertex_tint = 0.0;
varying vec3 wpos;
varying vec4 vcol;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vcol = COLOR;
}
void fragment() {
	vec2 uv = wpos.xz * uv_scale;
	vec3 alb = texture(albedo_map, uv).rgb;
	if (use_maps < 0.5) {
		alb = tint.rgb;
	}
	if (vertex_tint > 0.5) {
		alb *= mix(vec3(1.0), vcol.rgb, 0.72);
	}
	alb *= tint.rgb;
	alb *= mix(1.0, 0.62, wet);
	ALBEDO = alb;
	float rough = 0.88;
	if (use_rough > 0.5) {
		rough = texture(rough_map, uv).r;
	}
	ROUGHNESS = clamp(mix(rough, 0.28, wet), 0.08, 1.0);
	METALLIC = 0.0;
	SPECULAR = mix(0.35, 0.7, 1.0 - ROUGHNESS);
	if (use_normal > 0.5) {
		NORMAL_MAP = texture(normal_map, uv).xyz;
		NORMAL_MAP_DEPTH = 0.85;
	}
}
