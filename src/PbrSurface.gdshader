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
	if (biome_blend > 0.5) {
		NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.4));
	}
}
float biome_w(vec2 p, vec2 mn, vec2 mx, float fade) {
	float dx = min(p.x - mn.x, mx.x - p.x);
	float dz = min(p.y - mn.y, mx.y - p.y);
	return smoothstep(0.0, fade, min(dx, dz));
}
float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}
float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash2(i);
	float b = hash2(i + vec2(1.0, 0.0));
	float c = hash2(i + vec2(0.0, 1.0));
	float d = hash2(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
void fragment() {
	vec2 uv = wpos.xz * uv_scale;
	float grass_w = 0.0;
	float sand_w = 0.0;
	float mud_w = 0.0;
	float soil_w = 1.0;
	float macro = 0.5;
	if (use_maps > 0.5 && biome_blend > 0.5) {
		grass_w = biome_w(wpos.xz, vec2(-35.5, -29.5), vec2(36.0, 29.5), 8.0);
		grass_w = max(grass_w, biome_w(wpos.xz, vec2(-115.0, -105.0), vec2(77.0, -29.5), 8.0));
		sand_w = biome_w(wpos.xz, vec2(-35.5, 29.5), vec2(115.0, 110.0), 8.0);
		mud_w = biome_w(wpos.xz, vec2(115.0, 29.5), vec2(165.0, 95.0), 7.0);
		mud_w = max(mud_w, biome_w(wpos.xz, vec2(77.0, -55.0), vec2(155.0, 55.0), 7.0) * 0.65);
		soil_w = clamp(1.0 - max(grass_w, max(sand_w, mud_w)), 0.0, 1.0);
	}
	vec3 alb = tint.rgb;
	if (use_maps > 0.5) {
		alb = texture(albedo_map, uv).rgb;
		if (biome_blend > 0.5) {
			float broad = value_noise(wpos.xz * 0.045 + vec2(11.7, 4.3));
			float mid_noise = value_noise(wpos.xz * 0.13 + vec2(-3.1, 19.2));
			macro = mix(broad, mid_noise, 0.28);
			vec2 uv_alt = vec2(uv.x * 0.866 - uv.y * 0.5, uv.x * 0.5 + uv.y * 0.866) * 0.73 + vec2(0.31, -0.14);
			float alt_mix = mix(0.24, 0.60, macro);
			vec3 g_alb = texture(grass_albedo, uv * 1.15).rgb;
			vec3 s_alb = texture(sand_albedo, uv * 0.92).rgb;
			vec3 m_alb = texture(mud_albedo, uv * 1.05).rgb;
			if (soil_w > 0.01) {
				vec3 soil_alt = texture(albedo_map, uv_alt).rgb;
				alb = mix(alb, soil_alt, mix(0.10, 0.34, macro));
			}
			if (grass_w > 0.01) {
				vec3 grass_alt = texture(grass_albedo, uv_alt * 1.15).rgb;
				g_alb = mix(g_alb, grass_alt, alt_mix);
			}
			if (sand_w > 0.01) {
				vec3 sand_alt = texture(sand_albedo, uv_alt * 0.92).rgb;
				s_alb = mix(s_alb, sand_alt, alt_mix * 0.65);
			}
			if (mud_w > 0.01) {
				vec3 mud_alt = texture(mud_albedo, uv_alt * 1.05).rgb;
				m_alb = mix(m_alb, mud_alt, alt_mix * 0.65);
			}
			alb = alb * soil_w + g_alb * grass_w + s_alb * sand_w + m_alb * mud_w;
			alb *= mix(0.82, 1.18, macro);
			// Low-frequency albedo detail adds variation at another scale.
			vec3 macro_noise_tex = texture(albedo_map, uv * 0.38 + vec2(0.61, 0.23)).rgb;
			float macro_noise = dot(macro_noise_tex, vec3(0.299, 0.587, 0.114));
			alb *= mix(0.96, 1.04, macro_noise);
			if (soil_w > 0.01) {
				vec3 fine = texture(albedo_map, uv * 1.8 + vec2(0.37, 0.11)).rgb;
				alb = mix(alb, fine, soil_w * 0.12);
			}
		} else {
			// Preserve close-up PBR detail for non-terrain materials.
			vec3 fine = texture(albedo_map, uv * 5.3 + vec2(0.37, 0.11)).rgb;
			float fine_luma = dot(fine, vec3(0.299, 0.587, 0.114));
			alb *= mix(1.0, clamp(fine_luma * 3.6, 0.55, 1.45), 0.45);
		}
	}
	vec3 nrm = vec3(0.5, 0.5, 1.0);
	if (use_normal > 0.5) {
		nrm = texture(normal_map, uv).xyz;
		if (use_maps > 0.5 && biome_blend > 0.5) {
			nrm = texture(normal_map, uv * 0.45).xyz;
			vec3 g_n = texture(grass_normal, uv * 0.45).xyz;
			vec3 s_n = texture(sand_normal, uv * 0.45).xyz;
			vec3 m_n = texture(mud_normal, uv * 0.45).xyz;
			nrm = nrm * soil_w + g_n * grass_w + s_n * sand_w + m_n * mud_w;
			if (soil_w > 0.01) {
				vec3 fine_n = texture(normal_map, uv * 1.8 + vec2(0.37, 0.11)).xyz;
				nrm = mix(nrm, fine_n, 0.025 * soil_w);
			}
		} else if (use_maps > 0.5) {
			nrm = mix(nrm, texture(normal_map, uv * 5.3 + vec2(0.37, 0.11)).xyz, 0.35);
		}
	}
	if (use_maps < 0.5) {
		alb = tint.rgb;
	}
	if (vertex_tint > 0.5) {
		alb *= mix(vec3(1.0), vcol.rgb, mix(0.25, 0.45, macro));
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
		if (biome_blend > 0.5) {
			NORMAL_MAP_DEPTH = 0.12;
		}
	}
}
