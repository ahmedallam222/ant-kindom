shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
// Mobile GL Compatibility PBR: tiling maps, optional biome blend, optional normal/roughness.
uniform sampler2D albedo_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rough_map : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sand_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mud_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sand_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mud_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform float uv_scale = 0.18;
uniform float wet = 0.0;
uniform float use_maps = 1.0;
uniform float use_normal = 1.0;
uniform float use_rough = 1.0;
uniform float vertex_tint = 0.0;
uniform float biome_blend = 0.0;
varying vec3 wpos;
varying vec4 vcol;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vcol = COLOR;
}
float biome_w(vec2 p, vec2 mn, vec2 mx, float fade) {
	float dx = min(p.x - mn.x, mx.x - p.x);
	float dz = min(p.y - mn.y, mx.y - p.y);
	return smoothstep(0.0, fade, min(dx, dz));
}
void fragment() {
	vec2 uv = wpos.xz * uv_scale;
	vec3 alb = texture(albedo_map, uv).rgb;
	vec3 nrm = texture(normal_map, uv).xyz;
	float grass_w = 0.0;
	float sand_w = 0.0;
	float mud_w = 0.0;
	float soil_w = 1.0;
	if (biome_blend > 0.5) {
		grass_w = biome_w(wpos.xz, vec2(-35.5, -29.5), vec2(36.0, 29.5), 8.0);
		grass_w = max(grass_w, biome_w(wpos.xz, vec2(-115.0, -105.0), vec2(77.0, -29.5), 8.0));
		sand_w = biome_w(wpos.xz, vec2(-35.5, 29.5), vec2(115.0, 110.0), 8.0);
		mud_w = biome_w(wpos.xz, vec2(115.0, 29.5), vec2(165.0, 95.0), 7.0);
		mud_w = max(mud_w, biome_w(wpos.xz, vec2(77.0, -55.0), vec2(155.0, 55.0), 7.0) * 0.65);
		soil_w = clamp(1.0 - max(grass_w, max(sand_w, mud_w)), 0.0, 1.0);
		vec3 g_alb = texture(grass_albedo, uv * 1.15).rgb;
		vec3 s_alb = texture(sand_albedo, uv * 0.92).rgb;
		vec3 m_alb = texture(mud_albedo, uv * 1.05).rgb;
		alb = alb * soil_w + g_alb * grass_w + s_alb * sand_w + m_alb * mud_w;
		vec3 g_n = texture(grass_normal, uv * 1.15).xyz;
		vec3 s_n = texture(sand_normal, uv * 0.92).xyz;
		vec3 m_n = texture(mud_normal, uv * 1.05).xyz;
		nrm = nrm * soil_w + g_n * grass_w + s_n * sand_w + m_n * mud_w;
	}
	// Second, finer tiling layer keeps close-up ground sharp, using the same biome maps.
	vec2 fine_uv = uv * 5.3 + vec2(0.37, 0.11);
	if (use_maps > 0.5) {
		vec3 fine = texture(albedo_map, fine_uv).rgb;
		if (biome_blend > 0.5) {
			fine = fine * soil_w
				+ texture(grass_albedo, fine_uv * 1.15).rgb * grass_w
				+ texture(sand_albedo, fine_uv * 0.92).rgb * sand_w
				+ texture(mud_albedo, fine_uv * 1.05).rgb * mud_w;
		}
		float fine_luma = dot(fine, vec3(0.299, 0.587, 0.114));
		alb *= mix(1.0, clamp(fine_luma * 3.6, 0.55, 1.45), 0.45);
	}
	if (use_normal > 0.5) {
		vec3 fine_n = texture(normal_map, fine_uv).xyz;
		if (biome_blend > 0.5) {
			fine_n = fine_n * soil_w
				+ texture(grass_normal, fine_uv * 1.15).xyz * grass_w
				+ texture(sand_normal, fine_uv * 0.92).xyz * sand_w
				+ texture(mud_normal, fine_uv * 1.05).xyz * mud_w;
		}
		nrm = mix(nrm, fine_n, 0.35);
	}
	if (use_maps < 0.5) {
		alb = tint.rgb;
	}
	if (vertex_tint > 0.5) {
		alb *= mix(vec3(1.0), vcol.rgb, 0.55);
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
		NORMAL_MAP = nrm;
		NORMAL_MAP_DEPTH = 0.85;
	}
}
