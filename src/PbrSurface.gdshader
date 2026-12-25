shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
// Mobile GL Compatibility PBR: tiling maps, optional biome blend, optional normal/roughness.
uniform sampler2D albedo_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rough_map : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ao_map : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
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
uniform float bark_mode = 0.0;
varying vec3 wpos;
varying vec4 vcol;
varying vec3 bark_local_pos;
varying vec3 bark_local_normal;
varying vec4 instance_data;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vcol = COLOR;
	bark_local_pos = VERTEX;
	bark_local_normal = normalize(NORMAL);
	instance_data = INSTANCE_CUSTOM;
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
vec2 rotate_uv(vec2 p, float angle) {
	float c = cos(angle);
	float s = sin(angle);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}
vec3 unrotate_tangent_normal(vec3 n, float angle) {
	float c = cos(angle);
	float s = sin(angle);
	return vec3(c * n.x + s * n.y, -s * n.x + c * n.y, n.z);
}
void fragment() {
	vec2 uv = wpos.xz * uv_scale;
	vec3 bark_weights = vec3(1.0, 0.0, 0.0);
	vec3 bark_surface_normal = vec3(0.0, 1.0, 0.0);
	vec2 bark_uv_x = vec2(0.0);
	vec2 bark_uv_y = vec2(0.0);
	vec2 bark_uv_z = vec2(0.0);
	vec2 bark_alt_x = vec2(0.0);
	vec2 bark_alt_y = vec2(0.0);
	vec2 bark_alt_z = vec2(0.0);
	float bark_mix = 0.5;
	float bark_angle = 0.0;
	float bark_sign_x = 1.0;
	float bark_sign_y = 1.0;
	float bark_sign_z = 1.0;
	if (bark_mode > 0.5) {
		bark_surface_normal = normalize(bark_local_normal);
		bark_weights = pow(abs(bark_surface_normal), vec3(4.0));
		bark_weights /= max(dot(bark_weights, vec3(1.0)), 0.0001);
		bark_sign_x = sign(bark_surface_normal.x);
		bark_sign_y = sign(bark_surface_normal.y);
		bark_sign_z = sign(bark_surface_normal.z);
		float seed = instance_data.a * 17.0;
		float trunk_scale = mix(0.82, 1.18, instance_data.r);
		float bark_uv_scale = uv_scale * trunk_scale;
		bark_uv_x = vec2(bark_local_pos.z * bark_sign_x * 2.0, bark_local_pos.y) * bark_uv_scale;
		bark_uv_y = vec2(bark_local_pos.x * 2.0, bark_local_pos.z * bark_sign_y * 2.0) * bark_uv_scale;
		bark_uv_z = vec2(bark_local_pos.x * bark_sign_z * 2.0, bark_local_pos.y) * bark_uv_scale;
		bark_angle = 0.12 + (instance_data.g - 0.5) * 0.24;
		vec2 phase = vec2(0.19 + seed * 0.23, 0.31 - seed * 0.11);
		bark_alt_x = rotate_uv(bark_uv_x * 0.68 + phase, bark_angle);
		bark_alt_y = rotate_uv(bark_uv_y * 0.68 + phase, bark_angle);
		bark_alt_z = rotate_uv(bark_uv_z * 0.68 + phase, bark_angle);
		bark_mix = value_noise(vec2(wpos.x + wpos.z * 0.37, wpos.y + seed) * 0.85 + vec2(seed, seed * 0.41));
	}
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
		if (bark_mode < 0.5) {
			alb = texture(albedo_map, uv).rgb;
		}
		if (bark_mode > 0.5) {
			float blend_weight = 0.24 + 0.22 * bark_mix;
			vec3 alb_x = mix(texture(albedo_map, bark_uv_x).rgb, texture(albedo_map, bark_alt_x).rgb, blend_weight);
			vec3 alb_y = mix(texture(albedo_map, bark_uv_y).rgb, texture(albedo_map, bark_alt_y).rgb, blend_weight);
			vec3 alb_z = mix(texture(albedo_map, bark_uv_z).rgb, texture(albedo_map, bark_alt_z).rgb, blend_weight);
			alb = alb_x * bark_weights.x + alb_y * bark_weights.y + alb_z * bark_weights.z;
			alb *= mix(0.86, 1.14, instance_data.b);
		} else if (biome_blend > 0.5) {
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
			// Second, finer tiling layer keeps close-up ground sharp, using the same biome maps.
			vec2 fine_uv = uv * 5.3 + vec2(0.37, 0.11);
			vec3 fine = texture(albedo_map, fine_uv).rgb;
			fine = fine * soil_w
				+ texture(grass_albedo, fine_uv * 1.15).rgb * grass_w
				+ texture(sand_albedo, fine_uv * 0.92).rgb * sand_w
				+ texture(mud_albedo, fine_uv * 1.05).rgb * mud_w;
			float fine_luma = dot(fine, vec3(0.299, 0.587, 0.114));
			float base_luma = max(dot(alb, vec3(0.299, 0.587, 0.114)), 0.015);
			alb *= mix(1.0, clamp(fine_luma / base_luma, 0.72, 1.28), 0.45);
		} else {
			// Preserve close-up PBR detail for non-terrain materials.
			vec3 close = texture(albedo_map, uv * 5.3 + vec2(0.37, 0.11)).rgb;
			float fine_luma = dot(close, vec3(0.299, 0.587, 0.114));
			float base_luma = max(dot(alb, vec3(0.299, 0.587, 0.114)), 0.015);
			alb *= mix(1.0, clamp(fine_luma / base_luma, 0.72, 1.28), 0.45);
		}
	}
	vec3 nrm = vec3(0.5, 0.5, 1.0);
	if (use_normal > 0.5) {
		if (bark_mode < 0.5) {
			nrm = texture(normal_map, uv).xyz;
		}
		if (bark_mode > 0.5) {
			float blend_weight = 0.24 + 0.22 * bark_mix;
			vec3 tex_x = mix(texture(normal_map, bark_uv_x).xyz * 2.0 - 1.0, unrotate_tangent_normal(texture(normal_map, bark_alt_x).xyz * 2.0 - 1.0, bark_angle), blend_weight);
			vec3 tex_y = mix(texture(normal_map, bark_uv_y).xyz * 2.0 - 1.0, unrotate_tangent_normal(texture(normal_map, bark_alt_y).xyz * 2.0 - 1.0, bark_angle), blend_weight);
			vec3 tex_z = mix(texture(normal_map, bark_uv_z).xyz * 2.0 - 1.0, unrotate_tangent_normal(texture(normal_map, bark_alt_z).xyz * 2.0 - 1.0, bark_angle), blend_weight);
			vec3 obj_x = normalize(vec3(tex_x.z * bark_sign_x, tex_x.y, tex_x.x * bark_sign_x));
			vec3 obj_y = normalize(vec3(tex_y.x, tex_y.z * bark_sign_y, tex_y.y * bark_sign_y));
			vec3 obj_z = normalize(vec3(tex_z.x * bark_sign_z, tex_z.y, tex_z.z * bark_sign_z));
			vec3 obj_n = normalize(obj_x * bark_weights.x + obj_y * bark_weights.y + obj_z * bark_weights.z);
			vec3 tangent_raw = vec3(-bark_surface_normal.z, 0.0, bark_surface_normal.x);
			vec3 tangent = dot(tangent_raw, tangent_raw) > 0.0001 ? normalize(tangent_raw) : vec3(1.0, 0.0, 0.0);
			vec3 bitangent = normalize(cross(tangent, bark_surface_normal));
			vec3 tangent_n = normalize(vec3(dot(obj_n, tangent), dot(obj_n, bitangent), dot(obj_n, bark_surface_normal)));
			tangent_n.xy *= 1.45;
			tangent_n = normalize(tangent_n);
			nrm = tangent_n * 0.5 + 0.5;
		} else if (use_maps > 0.5 && biome_blend > 0.5) {
			nrm = texture(normal_map, uv * 0.45).xyz;
			vec3 g_n = texture(grass_normal, uv * 0.45).xyz;
			vec3 s_n = texture(sand_normal, uv * 0.45).xyz;
			vec3 m_n = texture(mud_normal, uv * 0.45).xyz;
			nrm = nrm * soil_w + g_n * grass_w + s_n * sand_w + m_n * mud_w;
			vec2 fine_uv = uv * 5.3 + vec2(0.37, 0.11);
			vec3 fine_n = texture(normal_map, fine_uv).xyz;
			fine_n = fine_n * soil_w
				+ texture(grass_normal, fine_uv * 1.15).xyz * grass_w
				+ texture(sand_normal, fine_uv * 0.92).xyz * sand_w
				+ texture(mud_normal, fine_uv * 1.05).xyz * mud_w;
			nrm = mix(nrm, fine_n, 0.35);
		} else if (use_maps > 0.5) {
			nrm = mix(nrm, texture(normal_map, uv * 5.3 + vec2(0.37, 0.11)).xyz, 0.35);
		}
	}
	if (use_maps < 0.5) {
		alb = vec3(1.0);
	}
	if (vertex_tint > 0.5) {
		alb *= mix(vec3(1.0), vcol.rgb, mix(0.25, 0.45, macro));
	}
	alb *= tint.rgb;
	alb *= mix(1.0, 0.62, wet);
	ALBEDO = alb;
	if (bark_mode > 0.5 && use_maps > 0.5) {
		AO = texture(ao_map, bark_uv_x).r * bark_weights.x + texture(ao_map, bark_uv_y).r * bark_weights.y + texture(ao_map, bark_uv_z).r * bark_weights.z;
	}
	float rough = 0.88;
	if (use_rough > 0.5) {
		if (bark_mode > 0.5) {
			rough = texture(rough_map, bark_uv_x).r * bark_weights.x + texture(rough_map, bark_uv_y).r * bark_weights.y + texture(rough_map, bark_uv_z).r * bark_weights.z;
		} else {
			rough = texture(rough_map, uv).r;
		}
	}
	ROUGHNESS = clamp(mix(rough, 0.28, wet), 0.08, 1.0);
	METALLIC = 0.0;
	SPECULAR = mix(0.35, 0.7, 1.0 - ROUGHNESS);
	if (use_normal > 0.5) {
		NORMAL_MAP = nrm;
		NORMAL_MAP_DEPTH = bark_mode > 0.5 ? 2.2 : 0.85;
		if (biome_blend > 0.5) {
			NORMAL_MAP_DEPTH = 0.12;
		}
	}
}
