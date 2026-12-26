extends Node3D
# Meadow: procedural stylized macro-garden scenery. API: build(seed_number, clearings)
const Tex = preload("res://src/MacroTex.gd")

const AREA_X: float = 36.0
const AREA_Z: float = 30.0
const CHUNK_SIZE: float = 24.0
const CHUNK_ORG_X: float = -60.0
const CHUNK_ORG_Z: float = -54.0
const CLEAR_R: float = 3.0
const PORTALS: Array[Vector2] = [Vector2(-5.0, 23.0), Vector2(20.0, 13.0), Vector2(69.0, -12.0)]
const PORTAL_R: float = 4.6
const MASK_W: int = 400
const MASK_H: int = 360
const MASK_PPU: float = 4.0
const MASK_X0: float = -50.0
const MASK_Z0: float = -45.0
const COV_W: int = 110
const COV_H: int = 98
const COV_X0: float = -55.0
const COV_Z0: float = -49.0

@export var wind_strength: float = 1.0
@export var wind_speed: float = 1.0
@export var cast_shadows: bool = false
@export var density_scale: float = 1.0

var triangle_count: int = 0
var _rng: RandomNumberGenerator
var _noise: FastNoiseLite
var _noise2: FastNoiseLite
var _chunks: Dictionary = {}
var _clearings: Array[Vector2] = []
var _seed: int = 0
var _ico_v: PackedVector3Array = PackedVector3Array()
var _mask: PackedByteArray = PackedByteArray()
var _cover: PackedByteArray = PackedByteArray()
var _fol_mat: ShaderMaterial
var _gnd_mat: ShaderMaterial
var _nodes: Array[Node] = []

const ICO_F: Array[int] = [0,11,5, 0,5,1, 0,1,7, 0,7,10, 0,10,11, 1,5,9, 5,11,4, 11,10,2, 10,7,6, 7,1,8, 3,9,4, 3,4,2, 3,2,6, 3,6,8, 3,8,9, 4,9,5, 2,4,11, 6,2,10, 8,6,7, 9,8,1]
const HEART: Array[Vector2] = [Vector2(0.0,0.0), Vector2(0.24,0.42), Vector2(0.72,0.52), Vector2(1.0,0.2), Vector2(0.86,0.0), Vector2(1.0,-0.2), Vector2(0.72,-0.52), Vector2(0.24,-0.42)]

const FOLIAGE_SHADER: String = """
shader_type spatial;
render_mode cull_disabled;
uniform float wind_strength = 1.0;
uniform float wind_speed = 1.0;
uniform vec2 wind_dir = vec2(0.8, 0.6);
uniform float emission_boost = 0.07;
uniform vec3 touch_at = vec3(1000.0);
uniform vec3 trail_at = vec3(1000.0);
uniform float moisture = 0.0;
varying float gust;
vec3 s2l(vec3 c) {
	return mix(c / 12.92, pow((c + vec3(0.055)) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}
void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wind_speed;
	float g = sin(t * 0.9 + dot(wp.xz, wind_dir) * 0.22) * 0.6 + sin(t * 0.37 + wp.x * 0.05 - wp.z * 0.07) * 0.4;
	float gfront = smoothstep(0.35, 1.0, sin(dot(wp.xz, wind_dir) * 0.13 - t * 0.75 + sin(wp.z * 0.05) * 1.5));
	gust = gfront;
	vec2 d = wind_dir * (0.3 + 0.7 * (0.5 + 0.5 * g) + gfront * 0.55);
	vec2 fl = vec2(sin(t * 2.3 + UV.y + wp.z * 0.9), cos(t * 2.0 + UV.y * 1.3 + wp.x * 0.8)) * 0.18;
	vec2 off = (d + fl) * wind_strength * UV.x;
	// Local bending follows the body and relaxes behind it. Anchor the base.
	vec3 sep = wp - touch_at;
	vec3 lag = wp - trail_at;
	float anchored = smoothstep(0.002,0.055,UV.x) * (1.0-smoothstep(0.6,1.8,abs(sep.y)));
	vec2 contact = sep.xz*(1.0-smoothstep(0.0,1.0,dot(sep.xz,sep.xz))) + lag.xz*.42*(1.0-smoothstep(0.0,1.4,dot(lag.xz,lag.xz)));
	off += contact*anchored*.76;
	VERTEX.x += off.x;
	VERTEX.z += off.y;
	vec2 tip = vec2(sin(t * 5.3 + UV.y * 7.0 + wp.x * 1.9), cos(t * 4.6 + UV.y * 5.0 + wp.z * 1.7)) * 0.045 * UV.x * (0.4 + gfront);
	VERTEX.x += tip.x * (0.4 + 0.6 * UV2.y);
	VERTEX.z += tip.y * (0.4 + 0.6 * UV2.y);
	VERTEX.y -= length(off) * 0.2;
}
void fragment() {
	float d_cam = length(VERTEX);
	float blade = step(0.001, UV.x);
	float height_shade = mix(1.0, mix(0.72, 1.12, smoothstep(0.0, 0.85, UV2.y)), blade);
	if (d_cam < 2.05 || (d_cam < 5.0 && length(SCREEN_UV - vec2(0.5,0.56)) < 0.36 * (1.0 - smoothstep(3.65,5.0,d_cam)))) { discard; }
	vec3 col = mix(s2l(COLOR.rgb), COLOR.rgb, 0.31) * vec3(0.76,1.06,0.96) * height_shade;
	float gl = COLOR.a;
	float dew = smoothstep(0.85, 1.0, gl);
	float rib = 1.0 - smoothstep(0.0, 0.22, abs(UV2.x));
	float edge = smoothstep(0.7, 1.0, abs(UV2.x));
	float leafy = 1.0 - smoothstep(0.96, 0.995, abs(UV2.x));
	float lat = smoothstep(0.38, 0.5, abs(fract(UV2.y * 6.0 - abs(UV2.x) * 1.6) - 0.5));
	float mid = 1.0 - smoothstep(0.0, 0.07, abs(UV2.x));
	float veins = leafy * (1.0 - mid) * lat * (1.0 - gl);
	vec3 a = col * (1.0 + rib * 0.1 - edge * 0.12 + mid * leafy * 0.16 - veins * 0.1 + gust * 0.05);
	a *= mix(1.0, mix(0.62, 1.0, smoothstep(0.0, 0.3, UV2.y)), leafy * 0.8);
	vec3 bl = col * vec3(0.5, 0.72, 0.2);
	ALBEDO = a * (1.0 - 0.6 * dew);
	ALBEDO *= 1.0-.12*moisture;
	ROUGHNESS = mix(0.62 - .21*moisture, 0.16, gl);
	SPECULAR = mix(0.35, 0.70, gl);
	BACKLIGHT = bl * 0.55 * (1.0 - dew);
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.5);
	EMISSION = col * emission_boost * mix(0.3, 1.0, UV2.y) + dew * (vec3(0.06, 0.07, 0.08) + rim * vec3(0.18, 0.22, 0.26));
}
"""

const GROUND_SHADER: String = """
shader_type spatial;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D mask_tex : filter_linear, repeat_disable;
uniform sampler2D cover_tex : filter_linear, repeat_disable;
uniform sampler2D soil_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D soil_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec4 mask_rect = vec4(-50.0, -45.0, 100.0, 90.0);
uniform vec4 cover_rect = vec4(-55.0, -49.0, 110.0, 98.0);
uniform vec2 seed_off = vec2(0.0);
uniform float wetness = 0.0;
uniform float rain = 0.0;
uniform bool cheap = false;
varying vec3 wpos;
mat2 rot(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c, s), vec2(-s, c));
}
vec4 nz(vec2 p) {
	return texture(noise_tex, p);
}
float hfield(vec2 p) {
	vec4 a = nz(p * 1.3);
	vec4 b = nz(rot(0.9) * p * 0.37);
	return a.b * 0.55 + a.a * 0.25 + b.r * 0.45 - smoothstep(0.86, 0.97, b.g) * 0.5;
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = wpos.xz + seed_off;
	vec2 muv = (wpos.xz - mask_rect.xy) / mask_rect.zw;
	vec2 cuv = (wpos.xz - cover_rect.xy) / cover_rect.zw;
	vec4 m = texture(mask_tex, muv);
	vec2 warp = (nz(p * 0.021).rg - 0.5) * 7.0 + (nz(p * 0.083).ba - 0.5) * 1.4;
	vec2 q = p + warp;
	vec4 n1 = nz(q * 0.031);
	vec4 n2 = nz(rot(0.7) * q * 0.113);
	vec4 n3 = nz(rot(2.1) * q * 0.47);
	vec4 n4 = nz(rot(-0.6) * q * 1.9);
	vec4 n5 = nz(rot(1.3) * q * 4.7);
	float cover = clamp(texture(cover_tex, cuv + (n2.rg - 0.5) * 0.02).r, 0.0, 1.0);
	float big = smoothstep(0.25, 0.8, n1.r);
	float mid = smoothstep(0.3, 0.75, n2.r);
	float path = clamp(m.r, 0.0, 1.0);
	float clr = clamp(m.g, 0.0, 1.0);
	float opn = max(path, clr);
	vec3 soil_dark = vec3(0.17, 0.105, 0.06);
	vec3 soil_loam = vec3(0.37, 0.24, 0.115);
	vec3 soil_amber = vec3(0.58, 0.40, 0.17);
	vec3 moss = vec3(0.26, 0.34, 0.12);
	vec3 straw = vec3(0.70, 0.56, 0.28);
	vec3 clay = vec3(0.62, 0.46, 0.27);
	vec3 soil_tex = texture(soil_albedo, wpos.xz * 0.42).rgb;
	vec3 grass_tex = texture(grass_albedo, wpos.xz * 0.48).rgb;
	vec3 col = soil_tex * vec3(1.10, 1.02, 0.92);
	col *= 0.96 + 0.05 * n1.r;
	float mossy = smoothstep(0.55, 0.85, 1.0 - n1.b);
	float mossamt = clamp(mossy * 0.35 + cover * 0.55, 0.0, 1.0) * (1.0 - opn);
	col = mix(col, grass_tex * vec3(0.92, 1.06, 0.80), mossamt * 0.78);
	float crumb = 0.5;
	float spk = 0.0;
	float litter = smoothstep(0.82, 0.95, n3.g);
	col = mix(col, straw * (0.75 + 0.25 * n2.r), litter * 0.18 * (1.0 - cover));
	float crack = smoothstep(0.92, 0.99, n2.g);
	vec3 clay_c = clay * mix(0.88, 1.08, n3.r);
	float pedge = smoothstep(0.05, 0.4, path) * (1.0 - smoothstep(0.45, 0.95, path));
	col = mix(col, clay_c, smoothstep(0.12, 0.7, path) * 0.32);
	col = mix(col, soil_tex * 1.08, smoothstep(0.1, 0.9, clr) * 0.35);
	col = mix(col, clay_c, smoothstep(0.35, 1.0, clr) * 0.16);
	col = mix(col, grass_tex * 0.85, pedge * 0.22 * (1.0 - clr));
	col *= 1.0 - crack * opn * 0.22;
	col = mix(col, grass_tex, cover * 0.62);
	col *= mix(1.0, 0.72, cover);
	vec2 drift = vec2(sin(TIME * 0.11), cos(TIME * 0.083)) * 0.7;
	float d1 = nz(wpos.xz * 0.064 + drift * 0.06).r;
	float d2 = nz(rot(1.3) * wpos.xz * 0.17 + drift * 0.08).a;
	float dap = smoothstep(0.42, 0.6, d1 * 0.6 + d2 * 0.4);
	float lit = mix(0.90, 1.06, dap);
	lit = mix(lit, 1.00, opn * 0.55);
	col *= lit * mix(vec3(0.96, 0.98, 1.01), vec3(1.03, 1.0, 0.96), dap);
	float fleck = smoothstep(0.92, 0.99, n4.g) * (1.0 - opn * 0.6);
	col = mix(col, vec3(0.5, 0.34, 0.14) * (0.8 + 0.4 * n5.b), fleck * 0.05);
	col *= 1.0 - (1.0 - smoothstep(0.0, 0.35, abs(path - 0.45))) * 0.06 * step(0.02, path);
	float e = 0.045;
	vec2 g=(n4.gb-.5)*.08;
	if(!cheap && dot(VERTEX,VERTEX)<324.0){
	float h0 = hfield(q);
	float hx = hfield(q + vec2(e, 0.0));
	float hz = hfield(q + vec2(0.0, e));
	g = mix(vec2(hx-h0,hz-h0)/e*.05*mix(1.0,.55,path),g,smoothstep(11.,18.,length(VERTEX)));
	}
	float damp=wetness*(.48+.52*smoothstep(.14,.79,n2.g+path*.18));
	col *= 1.0-damp*.46;
	col *= mix(1.0, 0.82, rain);
	g *= 1.0-.35*damp;
	// Hollows fill only after the soil is soaked; rings need live rain.
	float hollow = smoothstep(.30, .95, n1.g*.6 + n2.b*.4 + path*.14 + (n3.b - .5)*.24);
	float pool = smoothstep(.30, .95, wetness) * hollow * (1.0 - cover*.85) * smoothstep(.15, .85, n3.r);
	vec2 rip = vec2(0.0);
	if(!cheap && rain > 0.0 && pool > .01){
		for(int k = 0; k < 2; k++){
			vec2 cp = wpos.xz*3.1 + float(k)*.37;
			vec2 cell = floor(cp);
			vec4 h = nz(cell*.137 + float(k)*.5);
			vec2 off = fract(cp) - .5 - (h.rg - .5)*.5;
			float age = fract(TIME*.9 + h.b*3.0);
			float d = length(off);
			rip += off/(d + 1e-4) * exp(-pow((d - age*.48)*26.0, 2.0)) * (1.0 - age);
		}
		rip *= rain*.55;
	}
	col = mix(col, col*.42 + vec3(.018, .024, .03), pool*.60);
	g = mix(g, rip, pool);
	vec3 nw = normalize(vec3(-g.x, 1.0, -g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	vec3 ntex = mix(texture(soil_normal, wpos.xz * 0.36).xyz, texture(grass_normal, wpos.xz * 0.42).xyz, cover);
	NORMAL_MAP = ntex;
	NORMAL_MAP_DEPTH = 0.72;
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(1.12));
	ROUGHNESS = mix(mix(0.96, 0.8, spk) - opn * 0.08 - damp*.44, .12, pool);
	SPECULAR = mix(.25+.32*damp, .6, pool);
}
"""

class MB:
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var col := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ind := PackedInt32Array()
	func vert(p: Vector3, n: Vector3, c: Color, sway: float, ph: float, across: float, along: float) -> int:
		var i: int = pos.size()
		pos.push_back(p)
		nor.push_back(n)
		col.push_back(c)
		uv.push_back(Vector2(sway, ph))
		uv2.push_back(Vector2(across, along))
		return i
	func tri(a: int, b: int, c: int) -> void:
		ind.push_back(a)
		ind.push_back(b)
		ind.push_back(c)

# ---------------------------------------------------------------- public API

func build(seed_number: int, clearings: Array[Vector2]) -> void:
	clear_meadow()
	_seed = seed_number
	for c in clearings:
		_clearings.append(c)
	for pc in PORTALS:
		var have: bool = false
		for c2 in _clearings:
			if c2.distance_to(pc) < 0.5:
				have = true
		if not have:
			_clearings.append(pc)
	_rng = RandomNumberGenerator.new()
	_rng.seed = seed_number + 12345
	_noise = FastNoiseLite.new()
	_noise.seed = seed_number
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 1.0
	_noise2 = FastNoiseLite.new()
	_noise2.seed = seed_number + 777
	_noise2.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise2.frequency = 1.0
	_init_ico()
	_mask.resize(MASK_W * MASK_H * 3)
	_mask.fill(0)
	_cover.resize(COV_W * COV_H)
	_cover.fill(0)
	_init_cover_border()
	_make_materials()
	_scatter_grass()
	_scatter_verge()
	_scatter_perimeter()
	_scatter_flowers()
	_scatter_clover()
	_scatter_details()
	_build_masks()
	_build_ground()
	_finalize_chunks()

func clear_meadow() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()
	_chunks.clear()
	_clearings.clear()
	triangle_count = 0

var wetness:=0.0
var touch_last:=Vector3.ONE*1000.0
var preset:=-1
func contact(at:Vector3,rain:bool,low:bool,dt:float)->void:
	if touch_last.distance_squared_to(at)>6.25: touch_last=at
	touch_last=touch_last.lerp(at,1.0-exp(-dt*6.0))
	_fol_mat.set_shader_parameter('touch_at',at)
	_fol_mat.set_shader_parameter('trail_at',touch_last)
	var wet:=move_toward(wetness,1.0 if rain else 0.0,dt*(.38 if rain else .064))
	if wet!=wetness or preset<0:
		wetness=wet
		_gnd_mat.set_shader_parameter('wetness',wet)
		_fol_mat.set_shader_parameter('moisture',wet)
		set_wind(.72+.68*wet,1.0)
	_gnd_mat.set_shader_parameter('rain',1.0 if rain else 0.0)
	if preset!=int(low):
		preset=int(low)
		_gnd_mat.set_shader_parameter('cheap',low)
		for node in _nodes:
			if node is MeshInstance3D and node.name.begins_with('MeadowChunk'):
				node.visibility_range_end=34.0 if low else 56.0
				node.visibility_range_end_margin=3.0

func set_wind(strength: float, speed: float = 1.0) -> void:
	wind_strength = strength
	wind_speed = speed
	if _fol_mat != null:
		_fol_mat.set_shader_parameter("wind_strength", strength)
		_fol_mat.set_shader_parameter("wind_speed", speed)

# ---------------------------------------------------------------- setup

func _init_ico() -> void:
	var t: float = (1.0 + sqrt(5.0)) * 0.5
	_ico_v = PackedVector3Array([Vector3(-1,t,0), Vector3(1,t,0), Vector3(-1,-t,0), Vector3(1,-t,0), Vector3(0,-1,t), Vector3(0,1,t), Vector3(0,-1,-t), Vector3(0,1,-t), Vector3(t,0,-1), Vector3(t,0,1), Vector3(-t,0,-1), Vector3(-t,0,1)])
	for i in _ico_v.size():
		_ico_v[i] = _ico_v[i].normalized()

func _make_noise_texture() -> ImageTexture:
	var sz: int = 256
	var data: Array[PackedByteArray] = []
	for k in 4:
		var fn := FastNoiseLite.new()
		fn.seed = _seed * 31 + k * 977 + 5
		fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		fn.fractal_type = FastNoiseLite.FRACTAL_FBM
		fn.fractal_octaves = 3
		if k == 0:
			fn.fractal_octaves = 4
			fn.frequency = 0.012
		elif k == 1:
			fn.fractal_type = FastNoiseLite.FRACTAL_RIDGED
			fn.frequency = 0.024
		elif k == 2:
			fn.noise_type = FastNoiseLite.TYPE_CELLULAR
			fn.fractal_type = FastNoiseLite.FRACTAL_NONE
			fn.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
			fn.frequency = 0.045
		else:
			fn.frequency = 0.09
		var img: Image = fn.get_seamless_image(sz, sz, false, false, 0.1, true)
		img.convert(Image.FORMAT_L8)
		data.append(img.get_data())
	var d0: PackedByteArray = data[0]
	var d1: PackedByteArray = data[1]
	var d2: PackedByteArray = data[2]
	var d3: PackedByteArray = data[3]
	var out := PackedByteArray()
	out.resize(sz * sz * 4)
	for i in sz * sz:
		out[i * 4] = d0[i]
		out[i * 4 + 1] = d1[i]
		out[i * 4 + 2] = d2[i]
		out[i * 4 + 3] = d3[i]
	var im: Image = Image.create_from_data(sz, sz, false, Image.FORMAT_RGBA8, out)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func _make_materials() -> void:
	var fs := Shader.new()
	fs.code = FOLIAGE_SHADER
	_fol_mat = ShaderMaterial.new()
	_fol_mat.shader = fs
	_fol_mat.set_shader_parameter("wind_strength", wind_strength)
	_fol_mat.set_shader_parameter("wind_speed", wind_speed)
	var gs := Shader.new()
	gs.code = GROUND_SHADER
	_gnd_mat = ShaderMaterial.new()
	_gnd_mat.shader = gs
	_gnd_mat.set_shader_parameter("noise_tex", _make_noise_texture())
	_gnd_mat.set_shader_parameter("seed_off", Vector2(float(_seed % 997) * 1.37, float(_seed % 613) * 0.91))
	var soil_maps: Dictionary = Tex.maps("soil")
	var grass_maps: Dictionary = Tex.maps("grass")
	_gnd_mat.set_shader_parameter("soil_albedo", soil_maps.albedo)
	_gnd_mat.set_shader_parameter("grass_albedo", grass_maps.albedo)
	_gnd_mat.set_shader_parameter("soil_normal", soil_maps.normal)
	_gnd_mat.set_shader_parameter("grass_normal", grass_maps.normal)

func _mb_at(x: float, z: float) -> MB:
	var ix: int = clampi(int(floor((x - CHUNK_ORG_X) / CHUNK_SIZE)), 0, 4)
	var iz: int = clampi(int(floor((z - CHUNK_ORG_Z) / CHUNK_SIZE)), 0, 4)
	var key: int = ix * 8 + iz
	if not _chunks.has(key):
		_chunks[key] = MB.new()
	return _chunks[key] as MB

func _total_tris() -> int:
	var n: int = 0
	for k in _chunks.keys():
		var mb: MB = _chunks[k]
		n += mb.ind.size()
	return n / 3

func _finalize_chunks() -> void:
	triangle_count = _total_tris()
	for k in _chunks.keys():
		var mb: MB = _chunks[k]
		if mb.ind.size() == 0:
			continue
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = mb.pos
		arrays[Mesh.ARRAY_NORMAL] = mb.nor
		arrays[Mesh.ARRAY_COLOR] = mb.col
		arrays[Mesh.ARRAY_TEX_UV] = mb.uv
		arrays[Mesh.ARRAY_TEX_UV2] = mb.uv2
		arrays[Mesh.ARRAY_INDEX] = mb.ind
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, _fol_mat)
		var mi := MeshInstance3D.new()
		mi.name = "MeadowChunk%d" % int(k)
		mi.mesh = mesh
		mi.extra_cull_margin = 4.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_nodes.append(mi)
	_chunks.clear()

# ---------------------------------------------------------------- helpers

func _c(r: float, g: float, b: float) -> Color:
	return Color(r, g, b, 0.0)

func _shade(c: Color, f: float) -> Color:
	return Color(c.r * f, c.g * f, c.b * f, c.a)

func _grad(c0: Color, c1: Color, c2: Color, s: float) -> Color:
	if s < 0.35:
		return c0.lerp(c1, s / 0.35)
	return c1.lerp(c2, pow((s - 0.35) / 0.65, 1.2))

func _profile(kind: int, s: float) -> float:
	if kind == 1:
		return maxf(pow(sin(PI * clampf(s, 0.0, 1.0)), 0.75), 0.07)
	if kind == 2:
		return maxf(sin(PI * pow(clampf(s, 0.0, 1.0), 0.8)), 0.05)
	return (1.0 - pow(s, 1.6) * 0.9) * (0.5 + 0.5 * minf(s * 6.0, 1.0))

func _portal_near(x: float, z: float, r: float) -> bool:
	var p := Vector2(x, z)
	for q in PORTALS:
		if p.distance_to(q) < r:
			return true
	return false

func _keepout(x: float, z: float, pm: float, cm: float) -> bool:
	if _portal_near(x, z, PORTAL_R):
		return true
	if x>30 and absf(z)<10: return true
	if absf(x) < pm:
		return true
	var p := Vector2(x, z)
	for c in _clearings:
		if p.distance_to(c) < cm:
			return true
	return false

func _open_factor(x: float, z: float) -> float:
	var f: float = smoothstep(2.6, 11.0, absf(x))
	var p := Vector2(x, z)
	for c in _clearings:
		f = minf(f, smoothstep(3.2, 10.0, p.distance_to(c)))
	return f

func _dens(x: float, z: float) -> float:
	var a: float = _noise.get_noise_2d(x * 0.042, z * 0.042) * 0.5 + 0.5
	var b: float = _noise2.get_noise_2d(x * 0.11, z * 0.11) * 0.5 + 0.5
	return clampf(a * 0.7 + b * 0.3, 0.0, 1.0)

func _steer_yaw(bx: float, bz: float, yaw: float, reach: float) -> float:
	var b := Vector2(bx, bz)
	var d := Vector2(cos(yaw), sin(yaw))
	var tip: Vector2 = b + d * reach
	if absf(tip.x) < 2.7:
		d.x = absf(d.x) * (1.0 if bx >= 0.0 else -1.0)
		tip = b + d * reach
	for c in _clearings:
		if tip.distance_to(c) < CLEAR_R + 0.5:
			d = ((b - c).normalized() * 0.85 + d * 0.15).normalized()
			tip = b + d * reach
	return atan2(d.y, d.x)

func _path_x(z: float) -> float:
	var ph: float = float(_seed % 97) * 0.37
	return 0.45 * sin(z * 0.19 + ph) + 0.25 * sin(z * 0.47 + 1.3 + ph * 0.6)

func _rect_point(hx: float, hz: float, t0: float) -> Vector2:
	var t: float = t0
	var w: float = 2.0 * hx
	var h: float = 2.0 * hz
	if t < w:
		return Vector2(-hx + t, -hz)
	t -= w
	if t < h:
		return Vector2(hx, -hz + t)
	t -= h
	if t < w:
		return Vector2(hx - t, hz)
	t -= w
	return Vector2(-hx, hz - t)

# ---------------------------------------------------------------- primitives

func _blade(mb: MB, base: Vector3, yaw: float, lean0: float, height: float, width: float, bend: float, twist: float, roll0: float, seg: int, profile: int, c0: Color, c1: Color, c2: Color, sw0: float, sw1: float, phase: float, dew: float) -> void:
	var step: float = height / float(seg)
	var pts: Array[Vector3] = [base]
	for i in seg:
		var sm: float = (float(i) + 0.5) / float(seg)
		var th: float = lean0 + bend * pow(sm, 1.4)
		var yw: float = yaw + twist * sm
		var td := Vector3(sin(th) * cos(yw), cos(th), sin(th) * sin(yw))
		var np: Vector3 = pts[i] + td * step
		np.y = maxf(np.y, 0.02)
		pts.append(np)
	var prev_l: int = -1
	var prev_r: int = -1
	var last_n: Vector3 = Vector3.UP
	var rown: Array[Vector3] = []
	for i in seg:
		var s: float = float(i) / float(seg)
		var tv: Vector3 = (pts[i + 1] - pts[maxi(i - 1, 0)]).normalized()
		var yw2: float = yaw + twist * s
		var side := Vector3(-sin(yw2), 0.0, cos(yw2))
		side = side.rotated(tv, roll0 + twist * 0.6 * s)
		var nrm: Vector3 = side.cross(tv).normalized()
		if nrm.y < 0.0:
			nrm = -nrm
		nrm = (nrm * 0.65 + Vector3.UP * 0.35).normalized()
		last_n = nrm
		rown.append(nrm)
		var w: float = width * _profile(profile, s)
		var cs: Color = _grad(c0, c1, c2, s)
		var sw: float = sw0 + (sw1 - sw0) * pow(s, 1.5)
		var il: int = mb.vert(pts[i] - side * w, (nrm - side * 0.3).normalized(), _shade(cs, 1.06), sw, phase, -1.0, s)
		var ir: int = mb.vert(pts[i] + side * w, (nrm + side * 0.3).normalized(), _shade(cs, 0.94), sw, phase, 1.0, s)
		if prev_l >= 0:
			mb.tri(prev_l, prev_r, il)
			mb.tri(prev_r, ir, il)
		prev_l = il
		prev_r = ir
	var it: int = mb.vert(pts[seg], last_n, c2, sw1, phase, 0.0, 1.0)
	mb.tri(prev_l, prev_r, it)
	if dew > 0.0 and seg >= 3 and _rng.randf() < dew:
		var k: int = _rng.randi_range(1, seg - 1)
		var r: float = _rng.randf_range(0.07, 0.16)
		var dp: Vector3 = pts[k].lerp(pts[k + 1], _rng.randf()) + rown[k] * r * 0.5
		_dew(mb, dp, r, sw0 + (sw1 - sw0) * pow(float(k) / float(seg), 1.5))

func _arc_points(base: Vector3, yaw: float, lean0: float, height: float, bend: float, twist: float, n: int) -> Array[Vector3]:
	var pts: Array[Vector3] = [base]
	var step: float = height / float(n)
	for i in n:
		var sm: float = (float(i) + 0.5) / float(n)
		var th: float = lean0 + bend * sm
		var yw: float = yaw + twist * sm
		var td := Vector3(sin(th) * cos(yw), cos(th), sin(th) * sin(yw))
		pts.append(pts[i] + td * step)
	return pts

func _tube(mb: MB, pts: Array[Vector3], r0: float, r1: float, sides: int, c0: Color, c1: Color, sw_top: float, ph: float) -> void:
	var n: int = pts.size()
	var firsts: Array[int] = []
	for i in n:
		var s: float = float(i) / float(n - 1)
		var t: Vector3
		if i == 0:
			t = pts[1] - pts[0]
		elif i == n - 1:
			t = pts[i] - pts[i - 1]
		else:
			t = pts[i + 1] - pts[i - 1]
		t = t.normalized()
		var rf: Vector3 = Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT
		var u: Vector3 = t.cross(rf).normalized()
		var v: Vector3 = t.cross(u).normalized()
		var r: float = lerpf(r0, r1, s)
		var cc: Color = c0.lerp(c1, s)
		var sw: float = pow(s, 1.6) * sw_top
		firsts.append(mb.pos.size())
		for k in sides:
			var a: float = TAU * float(k) / float(sides) + 0.5
			var dv: Vector3 = u * cos(a) + v * sin(a)
			mb.vert(pts[i] + dv * r, dv, cc, sw, ph, 1.0, s)
	for i in n - 1:
		var a0: int = firsts[i]
		var a1: int = firsts[i + 1]
		for k in sides:
			var k2: int = (k + 1) % sides
			mb.tri(a0 + k, a1 + k, a1 + k2)
			mb.tri(a0 + k, a1 + k2, a0 + k2)

func _dew(mb: MB, p: Vector3, r: float, sw: float) -> void:
	var cc := Color(0.78, 0.92, 0.96, 1.0)
	var dirs: Array[Vector3] = [Vector3.UP, Vector3.DOWN, Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]
	var ids: Array[int] = []
	for d in dirs:
		ids.append(mb.vert(p + Vector3(d.x * r, d.y * r * 0.8, d.z * r), d, cc, sw, 0.0, 1.0, 0.0))
	mb.tri(ids[0], ids[2], ids[4])
	mb.tri(ids[0], ids[4], ids[3])
	mb.tri(ids[0], ids[3], ids[5])
	mb.tri(ids[0], ids[5], ids[2])
	mb.tri(ids[1], ids[4], ids[2])
	mb.tri(ids[1], ids[3], ids[4])
	mb.tri(ids[1], ids[5], ids[3])
	mb.tri(ids[1], ids[2], ids[5])

func _ico(mb: MB, center: Vector3, sc: Vector3, jitter: float, c_top: Color, c_bot: Color, sw: float, gloss: float) -> void:
	var b0: int = mb.pos.size()
	for i in 12:
		var d: Vector3 = _ico_v[i]
		var j: float = 1.0 + _rng.randf_range(-jitter, jitter)
		var p: Vector3 = center + Vector3(d.x * sc.x, d.y * sc.y, d.z * sc.z) * j
		var n: Vector3 = Vector3(d.x / sc.x, d.y / sc.y, d.z / sc.z).normalized()
		var tt: float = clampf(d.y * 0.5 + 0.5 + _rng.randf_range(-0.12, 0.12), 0.0, 1.0)
		var cc: Color = c_bot.lerp(c_top, tt)
		cc.a = gloss
		mb.vert(p, n, cc, sw, 0.0, 1.0, 0.0)
	for f in 20:
		mb.tri(b0 + ICO_F[f * 3], b0 + ICO_F[f * 3 + 1], b0 + ICO_F[f * 3 + 2])

func _petal(mb: MB, b: Vector3, d: Vector3, s: Vector3, axis: Vector3, plen: float, pwid: float, lift: float, fold: bool, cb: Color, ct: Color, sw: float, ph: float) -> void:
	var tip: Vector3 = b + d * plen + axis * lift * plen
	var mid: Vector3 = b + d * plen * 0.55 + axis * lift * plen * 0.25
	var ml: Vector3 = mid - s * pwid * 0.5
	var mr: Vector3 = mid + s * pwid * 0.5
	var nrm: Vector3 = (ml - b).cross(mr - b).normalized()
	if nrm.dot(axis) < 0.0:
		nrm = -nrm
	nrm = (nrm * 0.8 + axis * 0.2).normalized()
	var cm: Color = cb.lerp(ct, 0.55)
	var ib: int = mb.vert(b, nrm, cb, sw, ph, 0.0, 0.0)
	var il: int = mb.vert(ml, (nrm - s * 0.3).normalized(), cm, sw, ph, -1.0, 0.5)
	var ir: int = mb.vert(mr, (nrm + s * 0.3).normalized(), cm, sw, ph, 1.0, 0.5)
	var it: int = mb.vert(tip, nrm, ct, sw, ph, 0.0, 1.0)
	if fold:
		var mc: int = mb.vert(mid + axis * pwid * 0.14, nrm, cm, sw, ph, 0.0, 0.5)
		mb.tri(ib, il, mc)
		mb.tri(ib, mc, ir)
		mb.tri(il, it, mc)
		mb.tri(mc, it, ir)
	else:
		mb.tri(ib, il, ir)
		mb.tri(il, it, ir)

func _head(mb: MB, ctr: Vector3, axis: Vector3, n: int, plen: float, pwid: float, cup: float, fold: bool, cb: Color, ct: Color, cc1: Color, cc2: Color, cr: float, sw: float, ph: float, off: float, lift: float) -> void:
	var rf: Vector3 = Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT
	var u: Vector3 = axis.cross(rf).normalized()
	var v: Vector3 = axis.cross(u).normalized()
	for k in n:
		var a: float = TAU * float(k) / float(n) + off
		var r: Vector3 = u * cos(a) + v * sin(a)
		var s: Vector3 = axis.cross(r).normalized()
		var d: Vector3 = (r * cos(cup) + axis * sin(cup)).normalized()
		_petal(mb, ctr + r * cr * 0.9 + axis * lift, d, s, axis, plen, pwid, 0.12, fold, cb, ct, sw, ph)
	var top: int = mb.vert(ctr + axis * (cr * 0.6 + lift), axis, cc1, sw, ph, 0.0, 1.0)
	var ring: Array[int] = []
	for k in 8:
		var a2: float = TAU * float(k) / 8.0
		var r2: Vector3 = u * cos(a2) + v * sin(a2)
		ring.append(mb.vert(ctr + r2 * cr + axis * (cr * 0.15 + lift), (r2 * 0.8 + axis * 0.6).normalized(), cc2, sw, ph, 1.0, 0.0))
	for k in 8:
		mb.tri(top, ring[k], ring[(k + 1) % 8])

func _flower(mb: MB, base: Vector3, kind: int, H: float, S: float) -> void:
	var ph: float = _rng.randf() * TAU
	var yaw: float = _rng.randf() * TAU
	var pts: Array[Vector3] = _arc_points(base, yaw, _rng.randf_range(0.04, 0.28), H, _rng.randf_range(0.25, 0.9), 0.3, 4)
	var swt: float = H * 0.055
	_tube(mb, pts, 0.075 * S, 0.05 * S, 3, _c(0.15, 0.26, 0.08), _c(0.36, 0.52, 0.2), swt, ph)
	var top: Vector3 = pts[4]
	var tg: Vector3 = (pts[4] - pts[3]).normalized()
	var face := Vector3(_rng.randf_range(-0.5, 0.5) - signf(base.x) * 0.25, 0.6, _rng.randf_range(0.3, 1.0))
	var axis: Vector3 = (tg * 0.5 + face).normalized()
	if axis.y < 0.25:
		axis = (axis + Vector3.UP * 0.5).normalized()
	for i in 2:
		_blade(mb, base, _rng.randf() * TAU, _rng.randf_range(0.5, 1.0), maxf(H * 0.35, 1.3), 0.45 * S, _rng.randf_range(0.5, 1.1), 0.2, 0.0, 3, 1, _c(0.12, 0.24, 0.07), _c(0.28, 0.44, 0.15), _c(0.45, 0.55, 0.24), 0.0, swt * 0.3, ph, 0.0)
	var k: int = kind % 5
	if k == 0:
		_head(mb, top, axis, 11, 0.85 * S, 0.3 * S, _rng.randf_range(-0.05, 0.2), false, _c(0.95, 0.88, 0.6), _c(1.0, 0.98, 0.93), _c(0.97, 0.76, 0.18), _c(0.78, 0.5, 0.08), 0.38 * S, swt, ph, 0.0, 0.0)
	elif k == 1:
		_head(mb, top, axis, 5, 0.9 * S, 0.9 * S, 0.55, true, _c(0.9, 0.6, 0.05), _c(1.0, 0.9, 0.35), _c(0.8, 0.62, 0.12), _c(0.6, 0.42, 0.08), 0.26 * S, swt, ph, 0.0, 0.0)
	elif k == 2:
		_head(mb, top, axis, 14, 0.9 * S, 0.24 * S, 0.15, false, _c(0.52, 0.36, 0.72), _c(0.8, 0.67, 0.94), _c(0.96, 0.8, 0.25), _c(0.75, 0.55, 0.15), 0.3 * S, swt, ph, 0.0, 0.0)
	elif k == 3:
		_head(mb, top, axis, 5, 1.0 * S, 1.0 * S, 0.4, true, _c(0.45, 0.08, 0.06), _c(0.98, 0.5, 0.2), _c(0.14, 0.11, 0.08), _c(0.3, 0.22, 0.1), 0.26 * S, swt, ph, 0.0, 0.0)
	else:
		_head(mb, top, axis, 8, 0.8 * S, 0.5 * S, 0.1, false, _c(0.85, 0.35, 0.5), _c(0.98, 0.72, 0.78), _c(0.96, 0.8, 0.25), _c(0.8, 0.55, 0.15), 0.3 * S, swt, ph, 0.0, 0.0)
		_head(mb, top, axis, 8, 0.65 * S, 0.45 * S, 0.3, false, _c(0.9, 0.45, 0.58), _c(1.0, 0.82, 0.86), _c(0.96, 0.8, 0.25), _c(0.8, 0.55, 0.15), 0.3 * S, swt, ph, 0.4, 0.03 * S)

func _seedhead(mb: MB, base: Vector3, H: float, S: float) -> void:
	var ph: float = _rng.randf() * TAU
	var pts: Array[Vector3] = _arc_points(base, _rng.randf() * TAU, _rng.randf_range(0.05, 0.3), H, _rng.randf_range(0.5, 1.2), 0.3, 4)
	var swt: float = H * 0.06
	_tube(mb, pts, 0.055 * S, 0.035 * S, 3, _c(0.3, 0.42, 0.14), _c(0.72, 0.58, 0.26), swt, ph)
	var t: Vector3 = (pts[4] - pts[3]).normalized()
	var yt: float = atan2(t.z, t.x)
	var lt: float = acos(clampf(t.y, -1.0, 1.0))
	var L: float = _rng.randf_range(1.2, 2.0) * S
	for k in 3:
		_blade(mb, pts[4] - t * 0.1, yt, lt, L, 0.2 * S, 0.35, 0.0, float(k) * PI / 3.0, 3, 2, _c(0.62, 0.5, 0.2), _c(0.86, 0.68, 0.3), _c(0.96, 0.8, 0.42), swt, swt * 1.1, ph, 0.0)

func _leaflet(mb: MB, top: Vector3, axis: Vector3, rdir: Vector3, tilt: float, L: float, W: float, ce: Color, cm: Color, sw: float, ph: float) -> Vector3:
	var sd: Vector3 = axis.cross(rdir).normalized()
	var d: Vector3 = (rdir * cos(tilt) + axis * sin(tilt)).normalized()
	var nl: Vector3 = (axis * cos(tilt) - rdir * sin(tilt)).normalized()
	var ids: Array[int] = []
	for hp in HEART:
		var p: Vector3 = top + d * (hp.x * L) + sd * (hp.y * W) + axis * (absf(hp.y) * 0.22 * W)
		ids.append(mb.vert(p, (nl + sd * hp.y * 0.5).normalized(), ce, sw, ph, hp.y * 2.0, 0.3))
	var cen: Vector3 = top + d * (0.5 * L) + axis * 0.03 * L
	var ic: int = mb.vert(cen, nl, cm, sw, ph, 0.0, 0.5)
	for k in 8:
		mb.tri(ic, ids[k], ids[(k + 1) % 8])
	return cen

func _clover(mb: MB, base: Vector3, hs: float) -> void:
	var ph: float = _rng.randf() * TAU
	var h: float = _rng.randf_range(0.45, 1.1) * hs
	var pts: Array[Vector3] = _arc_points(base, _rng.randf() * TAU, _rng.randf_range(0.05, 0.4), h, 0.3, 0.0, 2)
	_tube(mb, pts, 0.045, 0.035, 3, _c(0.2, 0.33, 0.1), _c(0.34, 0.48, 0.18), h * 0.03, ph)
	var tg: Vector3 = (pts[2] - pts[1]).normalized()
	var axis: Vector3 = (Vector3.UP * 0.8 + tg * 0.2).normalized()
	var a0: float = _rng.randf() * TAU
	var L: float = _rng.randf_range(0.5, 0.85)
	var purple: bool = _rng.randf() < 0.1
	var ce: Color = _c(0.22, 0.38, 0.14)
	var cm: Color = _c(0.5, 0.62, 0.36)
	if purple:
		ce = _c(0.3, 0.3, 0.18)
		cm = _c(0.55, 0.42, 0.34)
	for k in 3:
		var a: float = a0 + TAU * float(k) / 3.0
		var rd := Vector3(cos(a), 0.0, sin(a))
		rd = (rd - axis * rd.dot(axis)).normalized()
		var cen: Vector3 = _leaflet(mb, pts[2], axis, rd, _rng.randf_range(0.15, 0.4), L, L * 0.9, ce, cm, h * 0.03, ph)
		if _rng.randf() < 0.12:
			_dew(mb, cen + axis * 0.06, _rng.randf_range(0.07, 0.14), h * 0.03)
	if _rng.randf() < 0.22:
		var hp: Vector3 = pts[2] + axis * 0.55
		var pink: bool = _rng.randf() < 0.6
		_ico(mb, hp, Vector3(0.26, 0.3, 0.26), 0.22, _c(0.93, 0.74, 0.8) if pink else _c(0.98, 0.95, 0.88), _c(0.8, 0.55, 0.65) if pink else _c(0.85, 0.8, 0.6), h * 0.03, 0.0)

func _mushroom(mb: MB, base: Vector3, S: float) -> void:
	var pts: Array[Vector3] = _arc_points(base, _rng.randf() * TAU, _rng.randf_range(0.0, 0.2), 0.9 * S, 0.1, 0.0, 2)
	_tube(mb, pts, 0.14 * S, 0.1 * S, 3, _c(0.78, 0.7, 0.55), _c(0.9, 0.84, 0.7), 0.0, 0.0)
	var red: bool = _rng.randf() < 0.3
	_ico(mb, pts[2] + Vector3(0, 0.05 * S, 0), Vector3(0.55 * S, 0.3 * S, 0.55 * S), 0.04, _c(0.66, 0.3, 0.15) if red else _c(0.78, 0.58, 0.34), _c(0.9, 0.85, 0.7), 0.0, 0.05)

# ---------------------------------------------------------------- scatter

func _grass_palette(amber_bias: float) -> Array[Color]:
	var amber: float = clampf(amber_bias + _rng.randf_range(-0.35, 0.35), 0.0, 1.0)
	var c0: Color = _shade(_c(0.1, 0.17, 0.06), _rng.randf_range(0.8, 1.2))
	var mid: Color = _c(0.4, 0.55, 0.29).lerp(_c(0.31, 0.47, 0.17), _rng.randf())
	var tip: Color = mid.lerp(_c(0.62, 0.7, 0.36), 0.4)
	tip = tip.lerp(_c(0.88, 0.69, 0.28), clampf(amber * 1.25 - 0.15, 0.0, 1.0))
	if amber > 0.75:
		mid = mid.lerp(_c(0.66, 0.56, 0.27), (amber - 0.75) * 3.0)
	var out: Array[Color] = [c0, mid, tip]
	return out

func _scatter_grass() -> void:
	var target: int = int(150.0 * density_scale)
	var made: int = 0
	var tries: int = 0
	while made < target and tries < target * 14:
		tries += 1
		var x: float = _rng.randf_range(-AREA_X - 1.5, AREA_X + 1.5)
		var z: float = _rng.randf_range(-AREA_Z - 1.5, AREA_Z + 1.5)
		var rc: float = _rng.randf_range(0.9, 2.1)
		if _keepout(x, z, 2.9 + rc * 0.5, CLEAR_R + 0.4 + rc * 0.6):
			continue
		var dn: float = _dens(x, z)
		if _rng.randf() > 0.12 + 0.88 * smoothstep(0.22, 0.65, dn):
			continue
		_grass_cluster(x, z, rc, dn)
		_cover_stamp(x, z, rc * 1.8 + 0.8, 0.85)
		made += 1
		if made % 16 == 0 and _total_tris() > 18000:
			break

func _grass_cluster(cx: float, cz: float, rc: float, dn: float) -> void:
	var of: float = _open_factor(cx, cz)
	var hbase: float = lerpf(3.6, 8.2, _noise2.get_noise_2d(cx * 0.03 + 40.0, cz * 0.03) * 0.5 + 0.5) * lerpf(0.42, 1.0, of)
	var nb: int = int(lerpf(5.0, 11.0, dn) * lerpf(0.65, 1.0, of))
	var ab: float = clampf(_noise.get_noise_2d(cx * 0.025 - 70.0, cz * 0.025 + 30.0) * 1.3 + 0.5, 0.0, 1.0)
	var swept: float = _rng.randf() * TAU
	var mb: MB = _mb_at(cx, cz)
	for i in nb:
		var ang: float = _rng.randf() * TAU
		var rr: float = rc * sqrt(_rng.randf())
		var bx: float = cx + cos(ang) * rr
		var bz: float = cz + sin(ang) * rr
		if _keepout(bx, bz, 2.7, CLEAR_R + 0.2):
			continue
		var h: float = hbase * _rng.randf_range(0.55, 1.2)
		if _rng.randf() < 0.07:
			h *= 1.35
		var fine: bool = _rng.randf() < 0.3
		var w: float = (_rng.randf_range(0.11, 0.2) if fine else _rng.randf_range(0.22, 0.46)) * (0.75 + h * 0.04)
		var lean0: float = _rng.randf_range(0.04, 0.25) + (rr / rc) * 0.4
		var bend: float = minf(_rng.randf_range(0.5, 1.35) * clampf(h / 5.5, 0.55, 1.3), 2.0 - lean0)
		var yaw: float = ang + _rng.randf_range(-0.8, 0.8)
		if _rng.randf() < 0.35:
			yaw = swept + _rng.randf_range(-0.5, 0.5)
		yaw = _steer_yaw(bx, bz, yaw, h * sin(minf(lean0 + bend * 0.7, 1.3)) * 0.8 + 0.5)
		var seg: int = 3 if h > 3.6 else 2
		var pal: Array[Color] = _grass_palette(ab)
		_blade(mb, Vector3(bx, 0.0, bz), yaw, lean0, h, w, bend, _rng.randf_range(-0.7, 0.7), 0.0, seg, 0, pal[0], pal[1], pal[2], 0.0, h * 0.055, _rng.randf() * TAU, 0.08)

func _scatter_verge() -> void:
	var n: int = int(90.0 * density_scale)
	for i in n:
		var x: float
		var z: float = _rng.randf_range(-AREA_Z, AREA_Z)
		if _clearings.size() > 0 and _rng.randf() < 0.45:
			var c: Vector2 = _clearings[_rng.randi() % _clearings.size()]
			var a: float = _rng.randf() * TAU
			var r: float = _rng.randf_range(3.3, 5.0)
			x = c.x + cos(a) * r
			z = c.y + sin(a) * r
		else:
			x = _rng.randf_range(2.5, 4.4) * (1.0 if _rng.randf() < 0.5 else -1.0)
		if _keepout(x, z, 2.5, CLEAR_R + 0.25) or absf(x) > AREA_X or absf(z) > AREA_Z:
			continue
		var mb: MB = _mb_at(x, z)
		var ab: float = _rng.randf()
		for k in _rng.randi_range(3, 4):
			var bx: float = x + _rng.randf_range(-0.5, 0.5)
			var bz: float = z + _rng.randf_range(-0.5, 0.5)
			var h: float = _rng.randf_range(0.9, 2.6)
			var yaw: float = _steer_yaw(bx, bz, _rng.randf() * TAU, h * 0.5)
			var pal: Array[Color] = _grass_palette(ab)
			_blade(mb, Vector3(bx, 0.0, bz), yaw, _rng.randf_range(0.1, 0.5), h, _rng.randf_range(0.09, 0.17), _rng.randf_range(0.4, 1.1), 0.3, 0.0, 3, 0, pal[0], pal[1], pal[2], 0.0, h * 0.05, _rng.randf() * TAU, 0.1)

func _scatter_perimeter() -> void:
	var rows: Array[float] = [0.9, 2.9]
	for row in rows:
		var hx: float = AREA_X + row
		var hz: float = AREA_Z + row
		var perim: float = 4.0 * (hx + hz)
		var cnt: int = int(perim / 3.4 * density_scale)
		for i in cnt:
			var p: Vector2 = _rect_point(hx, hz, (float(i) + _rng.randf_range(-0.3, 0.3)) / float(cnt) * perim)
			_wall_tuft(p.x + _rng.randf_range(-0.6, 0.6), p.y + _rng.randf_range(-0.6, 0.6))
	for i in int(48.0 * density_scale):
		var x: float = _rng.randf_range(-54.0, 54.0)
		var z: float = _rng.randf_range(-48.0, 48.0)
		var dout: float = maxf(absf(x) - AREA_X, absf(z) - AREA_Z)
		if dout < 4.0 or dout > 15.0:
			continue
		_wall_tuft(x, z)
	for i in int(36.0 * density_scale):
		var p2: Vector2 = _rect_point(AREA_X + 2.0, AREA_Z + 2.0, _rng.randf() * 4.0 * (AREA_X + AREA_Z + 4.0))
		var q: Vector2 = p2 + Vector2(_rng.randf_range(-2, 2), _rng.randf_range(-2, 2))
		if q.x< -30.0 and absf(q.y)<30.5: continue
		if q.x>34 and absf(q.y)<29: continue
		if _portal_near(q.x, q.y, PORTAL_R + 2.0): continue
		var mb: MB = _mb_at(q.x, q.y)
		if i % 3 == 0:
			_flower(mb, Vector3(q.x, 0, q.y), _rng.randi() % 2, _rng.randf_range(8.0, 12.0), 2.3)
		else:
			_seedhead(mb, Vector3(q.x, 0, q.y), _rng.randf_range(9.0, 14.0), 2.2)

func _wall_tuft(x: float, z: float) -> void:
	if x< -30.0 and absf(z)<30.5: return
	if x>29 and absf(z)<22: return
	if x>34 and absf(z)<29.5: return
	if _portal_near(x, z, PORTAL_R + 1.5): return
	var mb: MB = _mb_at(x, z)
	var inward: float = atan2(-z, -x)
	for i in 4:
		var bx: float = x + _rng.randf_range(-0.8, 0.8)
		var bz: float = z + _rng.randf_range(-0.8, 0.8)
		var h: float = _rng.randf_range(9.0, 17.5)
		var yaw: float = inward + _rng.randf_range(-0.9, 0.9) if _rng.randf() < 0.45 else _rng.randf() * TAU
		var seg: int = 4 if h > 13.0 else 3
		var m: float = _rng.randf()
		var c0: Color = _c(0.07, 0.12, 0.045)
		var c1: Color = _c(0.27, 0.4, 0.15).lerp(_c(0.45, 0.45, 0.17), m * 0.6)
		var c2: Color = c1.lerp(_c(0.78, 0.62, 0.27), _rng.randf_range(0.2, 0.7))
		_blade(mb, Vector3(bx, 0.0, bz), yaw, _rng.randf_range(0.08, 0.3), h, _rng.randf_range(0.45, 0.95), _rng.randf_range(0.5, 1.2), _rng.randf_range(-0.5, 0.5), 0.0, seg, 0, c0, c1, c2, 0.0, h * 0.05, _rng.randf() * TAU, 0.0)

func _flower_patch(cx: float, cz: float, kind: int) -> void:
	var of: float = _open_factor(cx, cz)
	var mb: MB = _mb_at(cx, cz)
	for i in _rng.randi_range(3, 7):
		var a: float = _rng.randf() * TAU
		var r: float = 2.2 * sqrt(_rng.randf())
		var x: float = cx + cos(a) * r
		var z: float = cz + sin(a) * r
		if _keepout(x, z, 2.8, CLEAR_R + 0.6) or absf(x) > AREA_X or absf(z) > AREA_Z:
			continue
		var H: float = _rng.randf_range(2.6, 5.6) * lerpf(0.6, 1.0, of)
		if _rng.randf() < 0.2:
			_seedhead(mb, Vector3(x, 0, z), H * 1.2, 1.0)
		else:
			_flower(mb, Vector3(x, 0, z), kind, H, _rng.randf_range(0.9, 1.25))

func _scatter_flowers() -> void:
	var n: int = int(46.0 * density_scale)
	for i in n:
		if _total_tris() > 26000:
			return
		_flower_patch(_rng.randf_range(-AREA_X, AREA_X), _rng.randf_range(-AREA_Z, AREA_Z), _rng.randi() % 5)
	var z: float = 24.0
	while z > -28.0:
		var side: float = 1.0 if _rng.randf() < 0.5 else -1.0
		_flower_patch(_path_x(z) + side * _rng.randf_range(3.5, 5.5), z, _rng.randi() % 5)
		z -= 6.0
	for c in _clearings:
		var a: float = _rng.randf() * TAU
		_flower_patch(c.x + cos(a) * 5.0, c.y + sin(a) * 5.0, _rng.randi() % 5)

func _scatter_clover() -> void:
	for i in int(44.0 * density_scale):
		if _total_tris() > 28000:
			break
		var cx: float = _rng.randf_range(-AREA_X, AREA_X)
		var cz: float = _rng.randf_range(-AREA_Z, AREA_Z)
		var mb: MB = _mb_at(cx, cz)
		for k in _rng.randi_range(5, 10):
			var a: float = _rng.randf() * TAU
			var r: float = 1.8 * sqrt(_rng.randf())
			var x: float = cx + cos(a) * r
			var z: float = cz + sin(a) * r
			if _keepout(x, z, 2.4, CLEAR_R + 0.1) or absf(x) > AREA_X or absf(z) > AREA_Z:
				continue
			_clover(mb, Vector3(x, 0, z), 1.0)
	for i in int(34.0 * density_scale):
		var x2: float = _rng.randf_range(-AREA_X, AREA_X)
		var z2: float = _rng.randf_range(-AREA_Z, AREA_Z)
		if _keepout(x2, z2, 3.0, CLEAR_R + 0.8):
			continue
		var mb2: MB = _mb_at(x2, z2)
		if i % 4 == 0:
			for m in _rng.randi_range(2, 3):
				_mushroom(mb2, Vector3(x2 + _rng.randf_range(-0.6, 0.6), 0, z2 + _rng.randf_range(-0.6, 0.6)), _rng.randf_range(0.6, 1.4))
		else:
			var inward: float = _rng.randf() * TAU
			for l in _rng.randi_range(6, 8):
				var a2: float = inward + float(l) * TAU / 7.0 + _rng.randf_range(-0.2, 0.2)
				_blade(mb2, Vector3(x2, 0.02, z2), a2, _rng.randf_range(1.1, 1.35), _rng.randf_range(2.5, 4.0), _rng.randf_range(0.7, 1.1), _rng.randf_range(0.1, 0.5), 0.0, 0.0, 3, 1, _c(0.16, 0.3, 0.09), _c(0.34, 0.5, 0.2), _c(0.55, 0.62, 0.25), 0.0, 0.15, _rng.randf() * TAU, 0.06)

func _scatter_details() -> void:
	var pebble_cols: Array[Color] = [_c(0.55, 0.5, 0.44), _c(0.72, 0.6, 0.42), _c(0.35, 0.28, 0.22), _c(0.60, 0.56, 0.48), _c(0.42, 0.44, 0.46)]
	for i in int(180.0 * density_scale):
		if _total_tris() > 33000:
			break
		var x: float = _rng.randf_range(-AREA_X - 3.0, AREA_X + 3.0)
		var z: float = _rng.randf_range(-AREA_Z - 3.0, AREA_Z + 3.0)
		if i % 5 == 0 and _clearings.size() > 0:
			var c: Vector2 = _clearings[_rng.randi() % _clearings.size()]
			var a: float = _rng.randf() * TAU
			var rr: float = _rng.randf_range(2.4, 3.6)
			x = c.x + cos(a) * rr
			z = c.y + sin(a) * rr
		var r: float = clampf(exp(_rng.randf_range(-2.1, -0.9)), 0.1, 0.62)
		if _portal_near(x, z, PORTAL_R - 0.6):
			continue
		if _rng.randf() < 0.04:
			r = _rng.randf_range(0.30, 0.55)
		var inside: bool = absf(x) < 2.4
		for c2 in _clearings:
			if Vector2(x, z).distance_to(c2) < CLEAR_R:
				inside = true
		if inside:
			r = minf(r, 0.16)
		var pc: Color = pebble_cols[_rng.randi() % 5]
		var top: Color = pc.lerp(_c(0.35, 0.45, 0.2), 0.45) if _rng.randf() < 0.2 else _shade(pc, 1.02)
		_ico(_mb_at(x, z), Vector3(x, r * 0.15, z), Vector3(r, r * _rng.randf_range(0.45, 0.75), r * _rng.randf_range(0.7, 1.1)), 0.14, top, _shade(pc, 0.7), 0.0, 0.12 if _rng.randf() < 0.3 else 0.0)
	for i in int(60.0 * density_scale):
		var x3: float = _rng.randf_range(-AREA_X, AREA_X)
		var z3: float = _rng.randf_range(-AREA_Z, AREA_Z)
		if absf(x3) < 2.2:
			continue
		if _portal_near(x3, z3, PORTAL_R - 0.6):
			continue
		var s: float = _rng.randf_range(0.18, 0.45)
		_ico(_mb_at(x3, z3), Vector3(x3, s * 0.1, z3), Vector3(s, s * 0.5, s * 0.8), 0.28, _c(0.3, 0.2, 0.11), _c(0.15, 0.1, 0.06), 0.0, 0.0)
	var leaf_cols: Array[Color] = [_c(0.8, 0.5, 0.15), _c(0.55, 0.28, 0.1), _c(0.4, 0.26, 0.12), _c(0.5, 0.5, 0.2)]
	for i in int(80.0 * density_scale):
		var x4: float = _rng.randf_range(-AREA_X, AREA_X)
		var z4: float = _rng.randf_range(-AREA_Z, AREA_Z)
		if absf(x4) < 2.3:
			continue
		if _portal_near(x4, z4, PORTAL_R):
			continue
		var mb: MB = _mb_at(x4, z4)
		if i % 3 == 0:
			var lc: Color = leaf_cols[_rng.randi() % 4]
			_blade(mb, Vector3(x4, 0.05, z4), _rng.randf() * TAU, _rng.randf_range(1.35, 1.5), _rng.randf_range(1.8, 3.0), _rng.randf_range(0.7, 1.1), 0.0, _rng.randf_range(-0.4, 0.4), _rng.randf_range(0.0, 0.4), 3, 1, _shade(lc, 0.6), lc, _shade(lc, 1.1), 0.0, 0.0, 0.0, 0.0)
		else:
			_blade(mb, Vector3(x4, 0.06, z4), _rng.randf() * TAU, _rng.randf_range(1.3, 1.45), _rng.randf_range(2.0, 5.0), 0.09, _rng.randf_range(-0.2, 0.1), _rng.randf_range(-0.5, 0.5), 0.0, 3, 0, _c(0.62, 0.5, 0.25), _c(0.76, 0.62, 0.32), _c(0.82, 0.7, 0.4), 0.0, 0.0, 0.0, 0.0)
	for i in int(70.0 * density_scale):
		var x5: float = _rng.randf_range(-AREA_X, AREA_X)
		var z5: float = _rng.randf_range(-AREA_Z, AREA_Z)
		_dew(_mb_at(x5, z5), Vector3(x5, 0.05, z5), _rng.randf_range(0.08, 0.2), 0.0)

# ---------------------------------------------------------------- ground masks

func _cover_stamp(cx: float, cz: float, R: float, strength: float) -> void:
	var px: int = int(cx - COV_X0)
	var pz: int = int(cz - COV_Z0)
	var rp: int = int(ceil(R)) + 1
	for iz in range(maxi(0, pz - rp), mini(COV_H - 1, pz + rp) + 1):
		for ix in range(maxi(0, px - rp), mini(COV_W - 1, px + rp) + 1):
			var dx: float = float(ix) + 0.5 + COV_X0 - cx
			var dz: float = float(iz) + 0.5 + COV_Z0 - cz
			var d: float = sqrt(dx * dx + dz * dz)
			if d >= R:
				continue
			var v: int = int((1.0 - smoothstep(0.2 * R, R, d)) * strength * 255.0)
			var idx: int = iz * COV_W + ix
			if v > _cover[idx]:
				_cover[idx] = v

func _init_cover_border() -> void:
	for iz in COV_H:
		for ix in COV_W:
			var x: float = float(ix) + 0.5 + COV_X0
			var z: float = float(iz) + 0.5 + COV_Z0
			var dout: float = maxf(absf(x) - AREA_X, absf(z) - AREA_Z)
			_cover[iz * COV_W + ix] = int(smoothstep(-2.0, 5.0, dout) * 255.0 * 0.95)

func _stamp(ch: int, cx: float, cz: float, inner: float, outer: float, strength: float) -> void:
	var px: int = int((cx - MASK_X0) * MASK_PPU)
	var pz: int = int((cz - MASK_Z0) * MASK_PPU)
	var rp: int = int(ceil(outer * MASK_PPU)) + 1
	for iz in range(maxi(0, pz - rp), mini(MASK_H - 1, pz + rp) + 1):
		for ix in range(maxi(0, px - rp), mini(MASK_W - 1, px + rp) + 1):
			var dx: float = (float(ix) + 0.5) / MASK_PPU + MASK_X0 - cx
			var dz: float = (float(iz) + 0.5) / MASK_PPU + MASK_Z0 - cz
			var d: float = sqrt(dx * dx + dz * dz)
			if d >= outer:
				continue
			var v: int = int((1.0 - smoothstep(inner, outer, d)) * strength * 255.0)
			var idx: int = (iz * MASK_W + ix) * 3 + ch
			if v > _mask[idx]:
				_mask[idx] = v

func _build_masks() -> void:
	var z: float = -46.0
	while z <= 46.0:
		_stamp(0, _path_x(z), z, 0.55, 1.5, 1.0)
		z += 0.5
	for c in _clearings:
		_stamp(1, c.x, c.y, 2.5, 3.8, 1.0)
		if absf(c.x) > 3.6:
			var a := Vector2(c.x, c.y)
			var b := Vector2(_path_x(c.y), c.y)
			var seg_len: float = a.distance_to(b)
			var steps: int = int(seg_len / 0.5)
			var wob: float = _rng.randf() * TAU
			for i in steps:
				var t: float = float(i) / float(steps)
				var p: Vector2 = a.lerp(b, t)
				p.y += sin(t * 9.0 + wob) * 0.35
				_stamp(0, p.x, p.y, 0.3, 0.95, 0.7 * smoothstep(0.0, 0.2, t) )

func _build_ground() -> void:
	var im: Image = Image.create_from_data(MASK_W, MASK_H, false, Image.FORMAT_RGB8, _mask)
	_gnd_mat.set_shader_parameter("mask_tex", ImageTexture.create_from_image(im))
	var ci: Image = Image.create_from_data(COV_W, COV_H, false, Image.FORMAT_L8, _cover)
	_gnd_mat.set_shader_parameter("cover_tex", ImageTexture.create_from_image(ci))
	var pm := PlaneMesh.new()
	pm.size = Vector2(210.0, 134.0)
	pm.material = _gnd_mat
	var mi := MeshInstance3D.new()
	mi.name = "MeadowGround"
	mi.add_to_group("terrain")
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_nodes.append(mi)
