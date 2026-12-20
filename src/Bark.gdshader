shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// Long fibres wrap the ramp across its three faces. One packed texture fetch:
// red = grain, green/blue = local normal slopes, alpha = moss coverage.
uniform sampler2D grain_map : repeat_enable, filter_linear_mipmap;
uniform float wet : hint_range(0.0,1.0) = 0.0;
void fragment(){
	vec4 g = texture(grain_map,UV);
	vec3 wood = mix(vec3(0.041,0.017,0.008),vec3(0.39,0.195,0.079),g.r);
	float moss = smoothstep(0.62,0.86,g.a) * smoothstep(0.24,0.72,g.r);
	ALBEDO = mix(wood,vec3(0.11,0.18,0.036),moss)*mix(1.0,0.66,wet);
	ROUGHNESS = clamp(0.95 - 0.22*g.r - wet*0.38 + moss*0.17,0.22,1.0);
	NORMAL_MAP = vec3(g.gb,1.0);
	NORMAL_MAP_DEPTH = 0.84;
}
