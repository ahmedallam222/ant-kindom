extends Node3D
## Articulated ants and spider for Ant Kingdom, with Blender glTF studio meshes.
## Faces local -Z, feet at y=0, up +Y. Ant = 1 unit long (queen 1.6, guard 1.15), spider ~2 incl. legs.
##   var a = preload("res://src/Critter.gd").new(); parent.add_child(a); a.setup("player")
##   a.pose(time, speed, carrying, bite)   # call every frame
## kinds: player, nova, worker, red, nurse, queen, guard, spider
const Models = preload('res://src/ModelLib.gd')
const AntAnim=preload('res://src/AntAnim.gd')
const ANT_VINISH_PATH: String = 'res://assets/models/ants/ant_vinish.glb'
const ANT_VINISH_SCALE: float = 90.0

# ---------------------------------------------------------------- helper classes

class Leg extends RefCounted:
	var hip: Vector3 = Vector3.ZERO
	var rest: Vector3 = Vector3.ZERO
	var side: float = 1.0
	var phase: float = 0.0
	var a: float = 0.24
	var b: float = 0.3
	var wa: float = 0.05
	var wb: float = 0.035
	var pole_out: float = 0.55
	var seg_a: MeshInstance3D = null
	var seg_b: MeshInstance3D = null
	var knee: MeshInstance3D = null
	var dot: MeshInstance3D = null
	var group: int = 0
	var plant: Vector3 = Vector3.ZERO
	var from: Vector3 = Vector3.ZERO
	var sw: float = -1.0
	var foot_l: Vector3 = Vector3.ZERO
	var tip: Vector3 = Vector3.ZERO

class Feeler extends RefCounted:
	var p1: Node3D = null
	var p2: Node3D = null
	var p3: Node3D = null
	var side: float = 1.0
	var phase: float = 0.0
	var bends: Vector3 = Vector3.ZERO
	var out: float = 0.3
	var amp: float = 1.0

# ---------------------------------------------------------------- shared caches (static => shared by all instances)

static var _meshes: Dictionary = {}
static var _mats: Dictionary = {}

const KINDS: Array = ["player", "nova", "worker", "red", "nurse", "queen", "guard", "spider"]

# ---------------------------------------------------------------- state

var kind: String = ""
var _rig: Node3D = null
var _body: Node3D = null
var _head: Node3D = null
var _gaster: Node3D = null
var _cargo: Node3D = null
var _mand_l: Node3D = null
var _mand_r: Node3D = null
var _shadow: MeshInstance3D = null
var _ao: MeshInstance3D = null
var _alert: float = 0.0
var _alert_mats: Array[StandardMaterial3D] = []
var _legs: Array[Leg] = []
var _feelers: Array[Feeler] = []
var _glints: Array[MeshInstance3D] = []
var _glint_size: Array[float] = []
var _eyes: Array[MeshInstance3D] = []
var _eye_base: Array[Vector3] = []
var _hero: bool = false
var _look_mandibles: int = 0
var _look_claws: int = 0
var _look_acid: int = 0
var _attn_pos: Vector3 = Vector3.ZERO
var _attn_w: float = 0.0
var _attn_has: bool = false
var _attn_yaw: float = 0.0
var _attn_pitch: float = 0.0
var _rig_printed: bool = false

var _skel: Skeleton3D = null
var _bone_head: int = -1
var _ant_layer: AntAnim = AntAnim.new()
var _climbing: float = 0.0
var _carrying: float = 0.0
var _dying: float = 0.0
var _bite_was: float = 0.0
var _bone_ant_l: int = -1
var _bone_ant_r: int = -1

var _is_spider: bool = false
var _studio_legs: Array[Node3D] = []
var _rigged_ant: Node3D = null
var _rigged_anim: AnimationPlayer = null
var _queen_keep: Array[MeshInstance3D] = []
var _sc: float = 1.0
var _seed: float = 0.0
var _phase: float = 0.0
var _atime: float = 0.0
var _last_t: float = -1.0
var _spd: float = 0.0
var _carry_w: float = 0.0

var _stride: float = 0.3
var _duty: float = 0.6
var _fmax: float = 9.0
var _lift: float = 0.09
var _bob_amp: float = 0.012
var _idle_amp: float = 0.005
var _body_y: float = 0.27
var _open_idle: float = 0.14
var _hold_open: float = 0.25
var _chomp_amp: float = 0.9

# ---------------------------------------------------------------- static builders (cached)

static func _sph(q: int) -> SphereMesh:
	var key: String = "sph%d" % q
	if _meshes.has(key):
		return _meshes[key] as SphereMesh
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 1.0
	if q == 0:
		m.radial_segments = 20
		m.rings = 10
	elif q == 1:
		m.radial_segments = 12
		m.rings = 6
	else:
		m.radial_segments = 8
		m.rings = 4
	_meshes[key] = m
	return m

static func _cyl(top: float, bottom: float, radial: int) -> CylinderMesh:
	var key: String = "cyl_%s_%s_%d" % [str(top), str(bottom), radial]
	if _meshes.has(key):
		return _meshes[key] as CylinderMesh
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = 1.0
	m.radial_segments = radial
	m.rings = 1
	_meshes[key] = m
	return m

static func _quad() -> QuadMesh:
	if _meshes.has("quad"):
		return _meshes["quad"] as QuadMesh
	var m := QuadMesh.new()
	m.size = Vector2(1.0, 1.0)
	_meshes["quad"] = m
	return m

static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	# Convex shape centred on the origin; wind clockwise as seen from outside (Godot front face).
	var cr: Vector3 = (b - a).cross(c - a)
	var cen: Vector3 = (a + b + c) / 3.0
	var v1: Vector3 = b
	var v2: Vector3 = c
	if cr.dot(cen) > 0.0:
		v1 = c
		v2 = b
		cr = -cr
	var nrm: Vector3 = (-cr).normalized()
	st.set_normal(nrm)
	st.add_vertex(a)
	st.set_normal(nrm)
	st.add_vertex(v1)
	st.set_normal(nrm)
	st.add_vertex(v2)

static func _crystal() -> ArrayMesh:
	if _meshes.has("crystal"):
		return _meshes["crystal"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 6
	var rr: float = 0.5
	var hb: float = 0.26
	var top := Vector3(0.0, 0.5, 0.0)
	var bot := Vector3(0.0, -0.5, 0.0)
	for i in n:
		var a0: float = TAU * float(i) / float(n)
		var a1: float = TAU * float(i + 1) / float(n)
		var t0 := Vector3(cos(a0) * rr, hb, sin(a0) * rr)
		var t1 := Vector3(cos(a1) * rr, hb, sin(a1) * rr)
		var b0 := Vector3(cos(a0) * rr, -hb, sin(a0) * rr)
		var b1 := Vector3(cos(a1) * rr, -hb, sin(a1) * rr)
		_tri(st, t0, t1, top)
		_tri(st, b0, b1, bot)
		_tri(st, t0, b0, t1)
		_tri(st, t1, b0, b1)
	var mesh: ArrayMesh = st.commit()
	_meshes["crystal"] = mesh
	return mesh

static func _mat(key: String, col: Color, rough: float, emit: float, rim: float) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = 0.0
	m.metallic_specular = 0.75
	if key.begins_with("player/") or key.begins_with("nova/"):
		m.clearcoat_enabled = true
		m.clearcoat = 0.55
		m.clearcoat_roughness = 0.16
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit
	if rim > 0.0:
		m.rim_enabled = true
		m.rim = rim
		m.rim_tint = 0.55
	_mats[key] = m
	return m

const CARAPACE_SHADER: String = """
shader_type spatial;
uniform vec4 base_col : source_color = vec4(1.0, 0.7, 0.15, 1.0);
uniform vec4 dark_col : source_color = vec4(0.35, 0.13, 0.02, 1.0);
uniform vec4 rim_col : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform int band = 0;
uniform float stripe_k = 0.8;
uniform float wet = 0.0;
varying vec3 lp;
varying vec3 ln;
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}
float h31(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}
void fragment() {
	vec3 n = normalize(NORMAL);
	float ndv = clamp(dot(n, normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 3.0);
	float under = 1.0 - smoothstep(-0.8, 0.1, ln.y);
	float top = smoothstep(0.2, 0.9, ln.y);
	float stripe = 0.0;
	if (band == 1) {
		stripe = smoothstep(0.08, 0.44, lp.z) * stripe_k;
	} else if (band == 2) {
		stripe = smoothstep(0.3, 0.5, abs(lp.y)) * 0.65;
	} else {
		stripe = (1.0 - smoothstep(0.0, 0.07, abs(lp.x))) * top * 0.3 * stripe_k;
	}
	vec3 c = mix(base_col.rgb, dark_col.rgb, clamp(stripe, 0.0, 1.0));
	c *= mix(1.0, 0.42, under);
	c *= mix(1.0, 1.1, top);
	float g = h31(floor(lp * 80.0));
	c *= 0.97 + 0.06 * g;
	float groove = smoothstep(0.94, 1.0, -sin(lp.z * 62.0));
	c *= mix(1.0, 0.62, groove);
	vec3 q = lp * 150.0;
	vec3 fr = fract(q) - 0.5;
	float hh = h31(floor(q) + 7.0);
	float pit = step(0.8, hh) * (1.0 - smoothstep(0.07, 0.26, length(fr)));
	float fuzz = pow(1.0 - ndv, 2.2) * smoothstep(0.55, 0.95, hh);
	float stri = 0.0;
	if (band == 1) {
		stri = (0.5 + 0.5 * sin(lp.x * 240.0 + sin(lp.z * 38.0) * 1.4)) * 0.07;
	}
	c *= 1.0 - 0.2 * pit - stri;
	vec3 dq = lp * 55.0;
	float bead = wet * step(0.82, h31(floor(dq) + 3.0)) * top * (1.0 - smoothstep(0.12, 0.3, length(fract(dq) - 0.5)));
	c *= mix(1.0, 0.8, wet);
	c = mix(c, c * 0.6 + vec3(0.05), bead * 0.5);
	vec3 warm = base_col.rgb * vec3(1.1, 0.72, 0.3) * pow(1.0 - ndv, 2.0) * 0.22;
	ALBEDO = c;
	METALLIC = 0.0;
	ROUGHNESS = mix(clamp(mix(0.50, 0.62, stripe + under * 0.5) + g * 0.04 + pit * 0.3, 0.05, 1.0), 0.18, max(wet * 0.6, bead));
	SPECULAR = 0.35;
	CLEARCOAT = 0.0;
	CLEARCOAT_ROUGHNESS = 0.25;
	RIM = 0.5;
	RIM_TINT = 0.6;
	EMISSION = warm + rim_col.rgb * pow(1.0 - ndv, 1.6) * 0.15 + base_col.rgb * 0.045 + rim_col.rgb * fuzz * 0.18 + vec3(0.9, 0.95, 1.0) * bead * pow(ndv, 8.0) * 0.15;
}
"""

static var _wet := 0.0
static func set_wet(v: float) -> void:
	if is_equal_approx(v, _wet):
		return
	_wet = v
	for k: String in _mats:
		if k.begins_with("cp/"):
			(_mats[k] as ShaderMaterial).set_shader_parameter("wet", v)

static func _mat_carapace(key: String, base: Color, dark: Color, rim_c: Color, band: int, stripe_k: float) -> ShaderMaterial:
	var k: String = "cp/" + key
	if _mats.has(k):
		return _mats[k] as ShaderMaterial
	var sh: Shader = _meshes.get("cp_shader") as Shader
	if sh == null:
		sh = Shader.new()
		sh.code = CARAPACE_SHADER
		_meshes["cp_shader"] = sh
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("base_col", base)
	m.set_shader_parameter("dark_col", dark)
	m.set_shader_parameter("rim_col", rim_c)
	m.set_shader_parameter("band", band)
	m.set_shader_parameter("stripe_k", stripe_k)
	m.set_shader_parameter("wet", _wet)
	_mats[k] = m
	return m

static func _mat_unshaded(key: String, col: Color) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mats[key] = m
	return m

static func _mat_wing() -> StandardMaterial3D:
	if _mats.has("wing"):
		return _mats["wing"] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.86, 0.93, 1.0, 0.38)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.15
	m.emission_enabled = true
	m.emission = Color(0.7, 0.85, 1.0)
	m.emission_energy_multiplier = 0.25
	_mats["wing"] = m
	return m

static func _mat_ao() -> StandardMaterial3D:
	if _mats.has("ao"):
		return _mats["ao"] as StandardMaterial3D
	var g := Gradient.new()
	g.set_offset(0, 0.0)
	g.set_color(0, Color(0.0, 0.0, 0.0, 0.50))
	g.set_offset(1, 1.0)
	g.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	g.add_point(0.35, Color(0.0, 0.0, 0.0, 0.38))
	g.add_point(0.62, Color(0.0, 0.0, 0.0, 0.18))
	g.add_point(0.85, Color(0.0, 0.0, 0.0, 0.05))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	var m := StandardMaterial3D.new()
	m.albedo_texture = t
	m.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	m.no_depth_test = false
	m.render_priority = 3
	_mats["ao"] = m
	return m

static func _ao_ready() -> bool:
	return _mat_ao() != null

static func _mat_shadow() -> StandardMaterial3D:
	if _mats.has("shadow"):
		return _mats["shadow"] as StandardMaterial3D
	var g := Gradient.new()
	g.set_offset(0, 0.0)
	g.set_color(0, Color(0.0, 0.0, 0.0, 0.62))
	g.set_offset(1, 1.0)
	g.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	g.add_point(0.4, Color(0.0, 0.0, 0.0, 0.36))
	g.add_point(0.72, Color(0.0, 0.0, 0.0, 0.1))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	var m := StandardMaterial3D.new()
	m.albedo_texture = t
	m.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats["shadow"] = m
	return m

static func _cfg(k: String) -> Dictionary:
	var d: Dictionary = {
		"scale": 1.0, "hs": 1.0, "ts": 1.0, "gs": 1.0, "lt": 1.0, "mand_s": 1.0,
		"head": Color(0.2, 0.12, 0.09), "thorax": Color(0.22, 0.13, 0.1),
		"ga": Color(0.16, 0.09, 0.07), "gb": Color(0.12, 0.07, 0.06),
		"leg": Color(0.28, 0.17, 0.12), "mand": Color(0.35, 0.2, 0.1),
		"eye": Color(0.02, 0.02, 0.03), "hi": Color(0.4, 0.26, 0.18), "mark": Color(0.9, 0.7, 0.4),
		"emit": 0.0, "rough": 0.35, "rim": 0.3, "eye_emit": 0.0,
	}
	match k:
		"player":
			d["head"] = Color(0.93, 0.58, 0.09)
			d["thorax"] = Color(1.0, 0.74, 0.14)
			d["ga"] = Color(1.0, 0.8, 0.2)
			d["gb"] = Color(0.5, 0.2, 0.02)
			d["leg"] = Color(0.7, 0.34, 0.05)
			d["mand"] = Color(0.4, 0.15, 0.02)
			d["eye"] = Color(0.015, 0.01, 0.012)
			d["hi"] = Color(1.0, 0.95, 0.6)
			d["mark"] = Color(1.0, 0.93, 0.55)
			d["emit"] = 0.16
			d["rim"] = 0.7
			d["rough"] = 0.24
		"nova":
			d["head"] = Color(0.1, 0.82, 0.78)
			d["thorax"] = Color(0.08, 0.88, 0.82)
			d["ga"] = Color(0.1, 0.86, 0.8)
			d["gb"] = Color(0.02, 0.3, 0.46)
			d["leg"] = Color(0.03, 0.55, 0.6)
			d["mand"] = Color(0.02, 0.25, 0.4)
			d["eye"] = Color(0.01, 0.03, 0.08)
			d["hi"] = Color(0.85, 1.0, 0.97)
			d["mark"] = Color(0.8, 1.0, 0.95)
			d["rim"] = 0.6
			d["emit"] = 0.16
			d["rough"] = 0.26
		"red":
			d["head"] = Color(0.86, 0.18, 0.08)
			d["thorax"] = Color(0.82, 0.2, 0.08)
			d["ga"] = Color(0.36, 0.05, 0.04)
			d["gb"] = Color(0.22, 0.03, 0.03)
			d["leg"] = Color(0.66, 0.14, 0.06)
			d["mand"] = Color(0.3, 0.05, 0.03)
			d["hi"] = Color(1.0, 0.48, 0.2)
			d["emit"] = 0.08
		"nurse":
			d["scale"] = 0.92
			d["gs"] = 1.12
			d["head"] = Color(0.95, 0.88, 0.72)
			d["thorax"] = Color(0.93, 0.84, 0.68)
			d["ga"] = Color(0.96, 0.87, 0.77)
			d["gb"] = Color(0.9, 0.68, 0.62)
			d["leg"] = Color(0.85, 0.75, 0.6)
			d["mand"] = Color(0.8, 0.6, 0.4)
			d["eye"] = Color(0.12, 0.07, 0.06)
			d["hi"] = Color(1.0, 0.97, 0.9)
			d["rough"] = 0.5
		"queen":
			d["scale"] = 1.6
			d["hs"] = 0.85
			d["ts"] = 1.25
			d["gs"] = 1.5
			d["head"] = Color(0.42, 0.12, 0.15)
			d["thorax"] = Color(0.38, 0.1, 0.13)
			d["ga"] = Color(0.44, 0.12, 0.15)
			d["gb"] = Color(0.95, 0.7, 0.2)
			d["leg"] = Color(0.3, 0.09, 0.1)
			d["mand"] = Color(0.9, 0.65, 0.2)
			d["hi"] = Color(1.0, 0.8, 0.3)
			d["emit"] = 0.06
			d["rough"] = 0.3
		"guard":
			d["scale"] = 1.15
			d["hs"] = 1.25
			d["ts"] = 1.15
			d["lt"] = 1.2
			d["mand_s"] = 1.6
			d["head"] = Color(0.14, 0.15, 0.27)
			d["thorax"] = Color(0.16, 0.17, 0.31)
			d["ga"] = Color(0.12, 0.12, 0.23)
			d["gb"] = Color(0.26, 0.1, 0.12)
			d["leg"] = Color(0.2, 0.2, 0.35)
			d["mand"] = Color(0.92, 0.55, 0.15)
			d["eye"] = Color(0.95, 0.15, 0.05)
			d["hi"] = Color(0.95, 0.5, 0.15)
			d["eye_emit"] = 1.4
			d["rough"] = 0.25
		"spider":
			d["scale"] = 1.0
			d["head"] = Color(0.1, 0.05, 0.14)
			d["rough"] = 0.35
		_:
			pass
	return d

# ---------------------------------------------------------------- public API

func apply_look(mandibles: int, claws: int, acid: int) -> void:
	_look_mandibles = clampi(mandibles, 0, 3)
	_look_claws = clampi(claws, 0, 3)
	_look_acid = clampi(acid, 0, 3)
	if _hero and _look_claws > 0:
		scale = Vector3.ONE * (1.0 + 0.03 * float(_look_claws))
	elif _hero:
		scale = Vector3.ONE

func setup(p_kind: String, p_phase_seed: int = 0) -> void:
	_clear()
	kind = p_kind if KINDS.has(p_kind) else "worker"
	_phase = fposmod(float(absi(p_phase_seed) % 1000) / 1000.0, 1.0)
	var cfg: Dictionary = _cfg(kind)
	_is_spider = kind == "spider"
	_sc = float(cfg["scale"])
	_seed = randf() * 20.0
	_rig = Node3D.new()
	_rig.name = "Rig"
	_rig.scale = Vector3.ONE * _sc
	add_child(_rig)
	_body = Node3D.new()
	_body.name = "Body"
	_rig.add_child(_body)
	if _is_spider:
		_stride = 0.62
		_duty = 0.56
		_fmax = 4.5
		_lift = 0.24
		_bob_amp = 0.02
		_idle_amp = 0.008
		_body_y = 0.45
		_open_idle = 0.2
		_hold_open = 0.2
		_chomp_amp = 0.6
		_build_spider(cfg)
	else:
		_stride = 0.3
		_duty = 0.6
		_fmax = 9.0
		_lift = 0.09
		_bob_amp = 0.012
		_idle_amp = 0.005
		_body_y = 0.27
		_open_idle = 0.14
		_hold_open = 0.25
		_chomp_amp = 0.9
		_build_ant(cfg)
	_attach_studio_mesh()
	_build_shadow()
	pose(0.0, 0.0, false, 0.0)
	_last_t = -1.0

func _attach_studio_mesh() -> void:
	if _rig == null:
		return
	if not _is_spider and _attach_vinish_ant():
		return
	var model_id := String(Models.ANT_KIND.get(kind, 'jumping_spider' if _is_spider else 'ant_hero'))
	if not Models.has_model(model_id):
		return
	var studio: Node3D = Models.instantiate_ant(kind, 1.0)
	if bool(studio.get_meta('model_fallback', false)):
		studio.free()
		return
	studio.name = 'StudioMesh'
	_body.add_child(studio)
	_studio_legs.clear()
	_collect_studio_legs(studio)
	_hide_primitive_body(_rig)
	if _hero and not _is_spider:
		_reparent_studio_body_parts(studio)
		_match_ik_leg_material_to_studio()
	_sync_leg_visibility()

func _attach_vinish_ant() -> bool:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var cfg: Dictionary = _cfg(kind)
	if document.append_from_file(ANT_VINISH_PATH, state) != OK:
		return false
	var model := document.generate_scene(state) as Node3D
	if model == null:
		return false
	model.name = 'StudioMesh'
	model.scale = Vector3.ONE * ANT_VINISH_SCALE
	model.rotation.y = PI
	_body.add_child(model)
	if model.is_inside_tree():
		model.force_update_transform()
	var bottom := INF
	for child in model.find_children('*', 'MeshInstance3D', true, false):
		var mesh := child as MeshInstance3D
		if mesh.mesh == null:
			continue
		var local_xform: Transform3D = model.transform * Models._local_xform(mesh, model)
		var box: AABB = local_xform * mesh.get_aabb()
		bottom = minf(bottom, box.position.y)
	if bottom < INF:
		model.position.y -= bottom
	var animation_nodes := model.find_children('*', 'AnimationPlayer', true, false)
	_rigged_anim = animation_nodes[0] as AnimationPlayer if not animation_nodes.is_empty() else null
	if _rigged_anim == null or not _rigged_anim.has_animation('Walk') or not _rigged_anim.has_animation('Idle'):
		_body.remove_child(model)
		model.queue_free()
		_rigged_anim = null
		return false
	var shell_base := Color(0.30, 0.145, 0.095, 1.0)
	var leg_base := Color(0.24, 0.12, 0.08, 1.0)
	if not _hero:
		var ga: Color = cfg["ga"]
		var lc: Color = cfg["leg"]
		shell_base = Color(ga.r, ga.g, ga.b, 1.0).lerp(Color(0.30, 0.145, 0.095, 1.0), 0.45)
		leg_base = Color(lc.r, lc.g, lc.b, 1.0).lerp(Color(0.24, 0.12, 0.08, 1.0), 0.45)
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		var surfaces: int = mi.mesh.get_surface_count()
		for i in range(surfaces):
			var mat: Material = mi.get_active_material(i)
			if not mat is StandardMaterial3D:
				continue
			var standard_mat := mat as StandardMaterial3D
			var mat_name: String = String(mat.resource_name).to_lower()
			if mat_name.is_empty():
				mat_name = mi.mesh.surface_get_name(i).to_lower()
			var is_eye: bool = mat_name.contains("eye")
			var is_leg: bool = mat_name.contains("leg")
			# The imported ant body carries three surfaces in a fixed order (shell, leg, eye),
			# so fall back to the surface index when the importer drops the material names.
			if not (is_eye or is_leg or mat_name.contains("shell") or mat_name.contains("body")):
				is_eye = surfaces >= 3 and i == surfaces - 1
				is_leg = surfaces >= 3 and i == 1
			if is_eye:
				continue
			standard_mat.roughness = 0.62 if is_leg else 0.58
			standard_mat.metallic = 0.0
			standard_mat.metallic_specular = 0.30
			standard_mat.clearcoat_enabled = false
			var base_col: Color = leg_base if is_leg else shell_base
			standard_mat.albedo_color = base_col
			standard_mat.emission_enabled = true
			standard_mat.emission = Color(base_col.r * 0.85, base_col.g * 0.60, base_col.b * 0.38, 1.0)
			standard_mat.emission_energy_multiplier = 0.18 if is_leg else 0.35
			_alert_mats.append(standard_mat)
			standard_mat.set_meta('base_em', standard_mat.emission)
			standard_mat.set_meta('base_ee', standard_mat.emission_energy_multiplier)
			standard_mat.rim_enabled = true
			standard_mat.rim = 0.9
			standard_mat.rim_tint = 0.9
	_rigged_ant = model
	_studio_legs.clear()
	_hide_primitive_body(_rig)
	_sync_leg_visibility()
	_rigged_anim.play('Idle')
	var skeletons: Array[Node] = model.find_children('*', 'Skeleton3D', true, false)
	if not skeletons.is_empty():
		_skel = skeletons[0] as Skeleton3D
		_rigged_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		_bone_head = _skel.find_bone('Head')
		_bone_ant_l = _skel.find_bone('Antenna_L')
		_bone_ant_r = _skel.find_bone('Antenna_R')
	return true

func _collect_studio_legs(n: Node) -> void:
	if String(n.name).begins_with('Leg') and n is MeshInstance3D:
		_studio_legs.append(_pivot_studio_leg(n as MeshInstance3D))
		return
	for ch in n.get_children():
		_collect_studio_legs(ch)

func _collect_studio_body_parts(n: Node, head_parts: Array[MeshInstance3D], gaster_parts: Array[MeshInstance3D]) -> void:
	if n is MeshInstance3D:
		var part_name := String(n.name).to_lower()
		if part_name.begins_with('head') or part_name.begins_with('antenna') or part_name.begins_with('clypeus') or part_name.begins_with('eye') or part_name.begins_with('mandible'):
			head_parts.append(n as MeshInstance3D)
		elif part_name.begins_with('gaster') or part_name.begins_with('stripe') or part_name.begins_with('petiole'):
			gaster_parts.append(n as MeshInstance3D)
	for ch in n.get_children():
		_collect_studio_body_parts(ch, head_parts, gaster_parts)

func _reparent_studio_body_parts(studio: Node3D) -> void:
	var head_parts: Array[MeshInstance3D] = []
	var gaster_parts: Array[MeshInstance3D] = []
	_collect_studio_body_parts(studio, head_parts, gaster_parts)
	for part in head_parts:
		_move_studio_part(part, _head, studio)
	for part in gaster_parts:
		_move_studio_part(part, _gaster, studio)

func _move_studio_part(part: MeshInstance3D, target: Node3D, studio: Node3D) -> void:
	var part_xf: Transform3D = Models._local_xform(part, studio)
	var target_xf: Transform3D = target.transform
	var host := part.get_parent()
	host.remove_child(part)
	part.owner = null
	target.add_child(part)
	part.transform = target_xf.affine_inverse() * part_xf

func _match_ik_leg_material_to_studio() -> void:
	if _studio_legs.is_empty():
		return
	var pivot := _studio_legs[0] as Node3D
	if pivot.get_child_count() == 0 or not (pivot.get_child(0) is MeshInstance3D):
		return
	var source := pivot.get_child(0) as MeshInstance3D
	if source.mesh == null or source.mesh.get_surface_count() == 0:
		return
	var mat: Material = source.get_active_material(0)
	if mat == null:
		return
	for leg in _legs:
		leg.seg_a.material_override = mat
		leg.seg_b.material_override = mat
		if leg.knee != null:
			leg.knee.material_override = mat

func _pivot_studio_leg(mi: MeshInstance3D) -> Node3D:
	# glTF legs keep vertices in model space with the node origin at 0, so swing
	# around a hip pivot instead of the ant root.
	var hip := _leg_hip(mi)
	var host := mi.get_parent()
	var pivot := Node3D.new()
	pivot.name = String(mi.name) + 'Pivot'
	pivot.position = hip
	host.remove_child(mi)
	mi.owner = null
	mi.position = -hip
	pivot.add_child(mi)
	host.add_child(pivot)
	return pivot

func _leg_hip(mi: MeshInstance3D) -> Vector3:
	# Body-side endpoint: the vertex nearest the thorax, not an AABB corner.
	var hip := Vector3(0.0, 0.28, -0.12)
	if mi.mesh == null or mi.mesh.get_surface_count() == 0:
		return hip
	var arrays: Array = mi.mesh.surface_get_arrays(0)
	if arrays.size() <= Mesh.ARRAY_VERTEX or arrays[Mesh.ARRAY_VERTEX] == null:
		return hip
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var best := hip
	var best_d := INF
	var body := Vector3(0.0, 0.30, -0.16)
	for v in verts:
		var d := v.distance_squared_to(body)
		if d < best_d:
			best_d = d
			best = v
	return best

func _sync_leg_visibility() -> void:
	var use_ik: bool = not _is_spider and _studio_legs.size() == 6 and _legs.size() == 6
	for pivot in _studio_legs:
		pivot.visible = not use_ik
	for leg in _legs:
		for mi in [leg.seg_a, leg.seg_b, leg.knee, leg.dot]:
			if mi != null:
				(mi as MeshInstance3D).visible = use_ik

func _is_kept_mesh(mi: MeshInstance3D) -> bool:
	if mi.mesh is QuadMesh:
		return true
	if _cargo != null and (_cargo == mi or _cargo.is_ancestor_of(mi)):
		return true
	if _queen_keep.has(mi):
		return true
	for leg in _legs:
		if mi == leg.seg_a or mi == leg.seg_b or mi == leg.knee or mi == leg.dot:
			return true
	return false

func _hide_primitive_body(n: Node) -> void:
	if n.name == 'StudioMesh':
		return
	if n is MeshInstance3D and not _is_kept_mesh(n as MeshInstance3D):
		(n as MeshInstance3D).visible = false
	for ch in n.get_children():
		_hide_primitive_body(ch)

var paddling:=false
## Outdoor ground height sampler, Callable(Vector2)->float, set by Main. Empty = flat footing.
var terrain: Callable = Callable()
## True while RootView grips the hero to bark; feet then solve in refit() after the transform is set.
## Optional bark projector set by RootView: Callable(Vector3)->Dictionary {pos, n}, nearest point on the rendered bark.
var bark_probe: Callable = Callable()
var _bark_n: Vector3 = Vector3.UP
var branch: bool = false:
	set(v):
		if v != branch:
			branch = v
			reset_gait()
var _footing: bool = false
var _was_foot: bool = false
var _foot_ok: bool = false
var _last_pos: Vector3 = Vector3.ZERO
var _last_pos_ok: bool = false
var _dir: Vector3 = Vector3.ZERO
var _moved: float = 0.0
var _mspeed: float = 0.0
var _still: float = 0.0
var _tilt: Quaternion = Quaternion.IDENTITY
var _body_lift: float = 0.0
var _bb0: Basis = Basis.IDENTITY
var _bob_v: float = 0.0
var _lunge_v: float = 0.0
var _lift_v: float = 0.0
var _ant_probe: float = 0.0
var _setae_nodes: Array[MeshInstance3D] = []
# 1/(2r) of the bark under the hero while climbing; bends outer feet down onto the curve.
var surface_curl:=0.0
var _water_shadows:Array[MeshInstance3D]=[]
var _contact_shadows: Array[MeshInstance3D] = []
## Aim the head and antennae at a world point. Call before pose(); weight 0..1.
func set_attention(target: Vector3, weight: float = 1.0) -> void:
	_attn_pos = target
	_attn_w = clampf(weight, 0.0, 1.0)
	_attn_has = _attn_w > 0.01

## Drop attention; the head returns to its idle sway.
func clear_attention() -> void:
	_attn_has = false
	_attn_w = 0.0

## Attention-driven head yaw in radians, on top of the idle sway. 0 when nothing has its attention.
func head_yaw() -> float:
	return _attn_yaw

func pose(time: float, speed: float, carrying: bool, bite: float) -> void:
	if _body == null:
		return
	var first: bool = _last_t < 0.0
	var dt: float = 0.0
	var raw: float = 0.0
	if not first:
		raw = time - _last_t
		dt = clampf(raw, 0.0, 0.1)
	_last_t = time
	var foot_mode: bool = _footing and not paddling
	var fresh: bool = first or raw > 0.35 or raw < 0.0 or foot_mode != _was_foot
	_was_foot = foot_mode
	if fresh:
		reset_gait()
	var sp: float = maxf(speed, 0.0) / _sc
	if foot_mode and branch:
		sp = _mspeed
	elif foot_mode:
		_measure(dt)
	if first or fresh:
		_spd = sp
	elif dt > 0.0:
		_spd = lerpf(_spd, sp, 1.0 - exp(-dt * 12.0))
	var bt: float = clampf(bite, 0.0, 1.0)
	var k: float = clampf(_spd / 0.25, 0.0, 1.0)
	var kk: float = k * k * (3.0 - 2.0 * k)
	if _rigged_anim != null:
		var target_animation: String = 'Walk' if _spd > 0.05 else 'Idle'
		if _rigged_anim.current_animation != target_animation:
			_rigged_anim.play(target_animation)
		if target_animation == 'Walk':
			var walk_clip := _rigged_anim.get_animation('Walk')
			var gait_cycles_per_second: float = _spd * _duty / _stride
			_rigged_anim.speed_scale = clampf(gait_cycles_per_second * walk_clip.length, 0.3, 2.8)
		else:
			_rigged_anim.speed_scale = 1.0
		_rigged_anim.advance(dt)

	var stride: float = _stride
	var f: float = _spd * _duty / stride
	if f > _fmax:
		f = _fmax
		stride = minf(_spd * _duty / _fmax, stride * 1.7)
	stride *= kk
	if paddling: f=.64+minf(_spd*.31,1.75)
	for shade in _water_shadows: shade.visible=not paddling
	if foot_mode:
		if not branch:
			_phase = fposmod(_phase + _moved / _stride, 1.0)
	else:
		_phase = fposmod(_phase + f * dt, 1.0)
	_atime += dt * (1.0 + kk * 0.8)
	_carry_w = move_toward(_carry_w, 1.0 if carrying else 0.0, dt * 6.0)
	var cw: float = smoothstep(0.0, 1.0, _carry_w)
	var tt: float = time + _seed
	var at: float = _atime + _seed

	# --- body
	var s2: float = sin(_phase * TAU * 2.0)
	var osc: float = 0.5 + 0.5 * sin(time * 17.0)
	var chomp: float = bt * osc
	var bob: float = s2 * _bob_amp * kk + sin(tt * 2.2) * _idle_amp * (1.0 - kk)
	var roll: float = sin(_phase * TAU) * 0.035 * kk
	var pitch: float = -0.035 * kk - bt * 0.1 - chomp * 0.06
	var lunge: float = -0.07 * chomp
	var pv := Vector3(0.0, _body_y, -0.1)
	var yaw: float = sin(_phase * TAU) * 0.04 * kk + sin(tt * 0.7) * 0.015 * (1.0 - kk)
	var bb: Basis = Basis(Vector3.UP, yaw) * Basis(Vector3(0.0, 0.0, 1.0), roll) * Basis(Vector3(1.0, 0.0, 0.0), pitch)
	var lift: float = _lift * kk
	var body_xf: Transform3D
	_bb0 = bb
	_bob_v = bob
	_lunge_v = lunge
	_lift_v = lift
	# --- legs: planted in the world on the ground, solved again in refit() on bark
	if foot_mode:
		if not branch:
			var xf: Transform3D = _frame()
			_foot_step(dt, xf)
			_fit(dt)
			body_xf = _body_xf()
			_body.transform = body_xf
			_solve_planted(body_xf, xf)
			_tilt_flat()
		else:
			body_xf = _body_xf()
			_body.transform = body_xf
	else:
		var org: Vector3 = pv - bb * pv + Vector3(0.0, bob, lunge)
		body_xf = Transform3D(bb, org)
		_body.transform = body_xf
		for leg in _legs:
			_update_leg(leg, stride, lift, body_xf)

	# --- head
	var look: float = sin(tt * 0.8) * 0.12 * (1.0 - kk * 0.7)
	var hp: float = -0.03 + 0.1 * cw + s2 * 0.02 * kk - chomp * 0.2
	if foot_mode:
		hp -= _ant_probe * 0.18
	var blend: float = 1.0 - exp(-dt * 10.0)
	if _attn_has:
		var local: Vector3 = global_transform.affine_inverse() * _attn_pos
		var target_yaw: float = clampf(atan2(-local.x, -local.z), -0.55, 0.55)
		var target_pitch: float = -clampf(asin(clampf(local.y / maxf(local.length(), 0.001), -1.0, 1.0)), -0.30, 0.45)
		_attn_yaw = lerpf(_attn_yaw, target_yaw * _attn_w, blend)
		_attn_pitch = lerpf(_attn_pitch, target_pitch * _attn_w, blend)
	else:
		_attn_yaw = lerpf(_attn_yaw, 0.0, blend)
		_attn_pitch = lerpf(_attn_pitch, 0.0, blend)
	look *= 1.0 - _attn_w * 0.8
	_head.rotation = Vector3(hp + _attn_pitch, look + _attn_yaw, sin(tt * 0.6) * 0.03)
	_drive_rig_head()
	if _ant_layer != null:
		if bite > 0.5 and _bite_was <= 0.5:
			_ant_layer.bite()
		_bite_was = bite
		_carrying = 1.0 if carrying else 0.0
		var want: String = "idle"
		if _dying > 0.5:
			want = "die"
		elif _climbing > 0.5:
			want = "climb"
		elif carrying:
			want = "carry"
		elif speed > 0.05:
			want = "walk"
		_ant_layer.update(dt, want, clampf(speed / 0.25, 0.0, 1.0), _climbing, _carrying, _dying)
		_ant_layer.apply(_skel, 0.0)

	# --- mandibles / fangs
	var o_idle: float = _open_idle + sin(tt * 3.1) * 0.03 + sin(tt * 0.9) * 0.03
	var open_v: float = lerpf(o_idle, _hold_open, cw) + chomp * _chomp_amp
	_mand_r.rotation.y = -open_v
	_mand_l.rotation.y = open_v
	if _hero and _mand_l != null and _mand_r != null:
		var ms: float = 1.0 + 0.22 * float(_look_mandibles)
		_mand_l.scale = Vector3.ONE * ms
		_mand_r.scale = Vector3.ONE * ms

	# --- gaster / abdomen
	var gp: float = sin(_phase * TAU * 2.0 + 1.0) * 0.03 * kk + sin(tt * 1.7) * 0.03 * (1.0 - kk) - 0.14 * cw
	if _is_spider:
		gp = sin(_phase * TAU * 2.0 + 1.0) * 0.02 * kk + sin(tt * 1.5) * 0.025 * (1.0 - kk)
	var gy: float = sin(_phase * TAU) * 0.07 * kk + sin(tt * 0.9) * 0.03
	_gaster.rotation = Vector3(gp, gy, 0.0)
	var br: float = sin(tt * 2.6) * 0.02
	_gaster.scale = Vector3(1.0 + br, 1.0 + br, 1.0 - br * 0.6)
	if _hero and _look_acid > 0:
		_gaster.scale *= 1.0 + 0.05 * float(_look_acid)

	# --- feelers
	if foot_mode:
		_probe_ahead(dt)
	var attn_lean: float = _attn_w * signf(_attn_yaw) if _attn_has else 0.0
	for fe in _feelers:
		_update_feeler(fe, at, kk, attn_lean)

	# --- cargo
	if _cargo != null:
		_cargo.visible = cw > 0.02
		_cargo.scale = Vector3.ONE * cw
		_cargo.rotation.z = sin(tt * 2.0) * 0.03

	# --- glints twinkle
	var bph: float = fposmod(tt, 3.9)
	var bl: float = 1.0
	if bph < 0.14:
		bl = 0.12 + 0.88 * absf(bph / 0.07 - 1.0)
	for i in _eyes.size():
		_eyes[i].scale.y = _eye_base[i].y * bl
	if _hero:
		for i in _glints.size():
			var gsz: float = _glint_size[i] * (0.8 + 0.3 * sin(tt * 3.0 + float(i) * 1.7))
			_glints[i].scale = Vector3.ONE * gsz

	_swing_studio_legs(tt, kk)
	_sync_leg_visibility()


## Adds the attention offset on top of the clip's own head and antennae poses.
func _drive_rig_head() -> void:
	if _skel == null or _bone_head < 0:
		return
	if _attn_has and not _rig_printed:
		_rig_printed = true
		print('RIG | first-attn yaw=%.4f pitch=%.4f' % [_attn_yaw, _attn_pitch])
	var yaw_q := Quaternion(Vector3.UP, _attn_yaw * 0.75)
	var pitch_q := Quaternion(Vector3.RIGHT, -_attn_pitch * 0.55)
	var head_q := _skel.get_bone_pose_rotation(_bone_head) * yaw_q * pitch_q
	_skel.set_bone_pose_rotation(_bone_head, head_q)
	for idx: int in [_bone_ant_l, _bone_ant_r]:
		if idx < 0:
			continue
		var antenna_q := (
			_skel.get_bone_pose_rotation(idx)
			* Quaternion(Vector3.RIGHT, _attn_pitch * 0.3)
			* Quaternion(Vector3.UP, _attn_yaw * 0.35 * (1.0 if idx == _bone_ant_l else -1.0))
		)
		_skel.set_bone_pose_rotation(idx, antenna_q)
func _swing_studio_legs(tt: float, kk: float) -> void:
	var amp := 0.16 * clampf(kk, 0.0, 1.0) + 0.03
	if _ant_layer != null:
		amp *= _ant_layer.swing_scale()
	for i in _studio_legs.size():
		var phase := tt * 9.0 + float(i) * 0.85
		_studio_legs[i].rotation.x = sin(phase) * amp
		_studio_legs[i].rotation.z = cos(phase * 0.5) * amp * 0.35


# ---------------------------------------------------------------- footing on the ground and on bark
## Planted feet are fixed in world space while the body moves over them, so a stance foot never skates.
## A foot steps when the body carries it beyond reach of its rest spot, landing ahead along the real motion.
## Ground: heights come from `terrain` under every foot, and the body pitches and rolls with the fitted slope.
## Bark: RootView sets `branch`, the hero transform and `surface_curl`, then calls refit(dt).

func reset_gait() -> void:
	_foot_ok = false
	_last_pos_ok = false
	_dir = Vector3.ZERO
	_moved = 0.0
	_mspeed = 0.0
	_still = 0.0
	_tilt = Quaternion.IDENTITY
	_body_lift = 0.0
	_ant_probe = 0.0
	for leg in _legs:
		leg.sw = -1.0

func _frame() -> Transform3D:
	return global_transform if is_inside_tree() else transform

func _ground_y(w: Vector3, xf: Transform3D) -> float:
	if terrain.is_valid():
		return float(terrain.call(Vector2(w.x, w.z)))
	return xf.origin.y

func _snap(w: Vector3, xf: Transform3D) -> Vector3:
	if branch:
		if bark_probe.is_valid():
			var hit: Dictionary = bark_probe.call(w)
			return hit.pos as Vector3
		var l: Vector3 = xf.affine_inverse() * w
		l.y = -surface_curl * l.x * l.x
		return xf * l
	w.y = _ground_y(w, xf)
	return w

func _measure(dt: float) -> void:
	var o: Vector3 = _frame().origin
	if not _last_pos_ok or o.distance_to(_last_pos) > 1.6:
		_foot_ok = false
		_last_pos = o
		_last_pos_ok = true
		_moved = 0.0
		return
	var d: Vector3 = o - _last_pos
	_moved = d.length()
	_last_pos = o
	var dte: float = dt if dt > 0.0005 else 0.0167
	var k: float = 1.0 - exp(-dte * 14.0)
	_mspeed = lerpf(_mspeed, _moved / dte / _sc, k)
	if _moved > 0.0015:
		_dir = d / _moved if _dir.length() < 0.5 else _dir.lerp(d / _moved, 0.5).normalized()
		_still = 0.0
	else:
		_still += dte
		if _still > 0.15:
			_mspeed = lerpf(_mspeed, 0.0, k)

func _foot_step(dt: float, xf: Transform3D) -> void:
	var inv: Transform3D = xf.affine_inverse()
	var thr: float = _stride * 0.5
	var lead: Vector3 = Vector3.ZERO
	if _dir.length() > 0.5:
		var dl: Vector3 = inv.basis * _dir
		dl.y = 0.0
		if dl.length() > 0.01:
			lead = dl.normalized() * thr * 0.9 * smoothstep(0.06, 0.6, _spd)
	var swing: Array[int] = [0, 0]
	for leg in _legs:
		if leg.sw >= 0.0:
			swing[leg.group] += 1
	var kk: float = clampf(_spd / 0.25, 0.0, 1.0)
	var dur: float = clampf(0.12 / (1.0 + _spd * 1.2), 0.04, 0.11)
	var adv: float = minf((dt / dur if dt > 0.0 else 0.0) + _moved / (thr * 2.5), 0.5)
	var up: Vector3 = xf.basis.y.normalized()
	for leg in _legs:
		var rest_l: Vector3 = leg.rest
		if not _foot_ok:
			leg.plant = _snap(xf * rest_l, xf)
			leg.sw = -1.0
			leg.foot_l = inv * leg.plant
			continue
		var tgt: Vector3 = _snap(xf * (rest_l + lead), xf)
		if leg.sw < 0.0:
			leg.plant = _snap(leg.plant, xf)
			var pl: Vector3 = inv * leg.plant
			var err: float = Vector2(pl.x - rest_l.x, pl.z - rest_l.z).length()
			var stretch: bool = pl.distance_to(_body.transform * leg.hip) > (leg.a + leg.b) * 0.86
			var due: bool = err > thr or (_still > 0.3 and err > 0.045)
			var down: int = _legs.size() - swing[0] - swing[1]
			if (due and swing[1 - leg.group] == 0) or ((stretch or err > thr * 1.7) and down > 3):
				leg.sw = 0.0
				leg.from = leg.plant
				swing[leg.group] += 1
		if leg.sw >= 0.0:
			leg.sw = minf(leg.sw + adv, 1.0)
			var u: float = leg.sw
			var e: float = u * u * (3.0 - 2.0 * u)
			var base: Vector3 = _snap(leg.from.lerp(tgt, e), xf)
			var w: Vector3 = base + up * sin(u * PI) * _lift * (0.45 + 0.55 * kk)
			leg.foot_l = inv * w
			if u >= 1.0:
				leg.plant = tgt
				leg.sw = -1.0
		else:
			leg.foot_l = inv * leg.plant
	_foot_ok = true

func _fit(dt: float) -> void:
	var qt: Quaternion = Quaternion.IDENTITY
	var lt: float = 0.0
	if not branch and not _legs.is_empty():
		var n: float = float(_legs.size())
		var xm: float = 0.0
		var zm: float = 0.0
		var ym: float = 0.0
		for leg in _legs:
			xm += leg.foot_l.x
			zm += leg.foot_l.z
			ym += leg.foot_l.y
		xm /= n
		zm /= n
		ym /= n
		var sxx: float = 0.0
		var szz: float = 0.0
		var sxy: float = 0.0
		var szy: float = 0.0
		for leg in _legs:
			sxx += (leg.foot_l.x - xm) * (leg.foot_l.x - xm)
			szz += (leg.foot_l.z - zm) * (leg.foot_l.z - zm)
			sxy += (leg.foot_l.x - xm) * (leg.foot_l.y - ym)
			szy += (leg.foot_l.z - zm) * (leg.foot_l.y - ym)
		var gx: float = sxy / maxf(sxx, 0.0001)
		var gz: float = szy / maxf(szz, 0.0001)
		var nrm: Vector3 = Vector3(-gx, 1.0, -gz).normalized()
		qt = Quaternion(Vector3.UP, nrm)
		if qt.get_angle() > 0.62:
			qt = Quaternion.IDENTITY.slerp(qt, 0.62 / qt.get_angle())
		lt = clampf(ym * 0.85, -0.05, 0.1)
	var k: float = 1.0 - exp(-maxf(dt, 0.0167) * 12.0)
	_tilt = _tilt.slerp(qt, k)
	_body_lift = lerpf(_body_lift, lt, k)

func _body_xf() -> Transform3D:
	var pv := Vector3(0.0, _body_y, -0.1)
	var bb: Basis = Basis(_tilt) * _bb0
	return Transform3D(bb, pv - bb * pv + Vector3(0.0, _bob_v + _body_lift, _lunge_v))

func _solve_planted(body_xf: Transform3D, xf: Transform3D) -> void:
	var inv: Transform3D = xf.affine_inverse()
	var q: Basis = Basis(_tilt)
	for leg in _legs:
		var foot_c: Vector3 = _solve_leg(leg, leg.foot_l, body_xf)
		if leg.dot == null:
			continue
		var g: Vector3 = leg.foot_l if branch and bark_probe.is_valid() else inv * _snap(xf * leg.foot_l, xf)
		var nl: Vector3 = q * Vector3.UP
		if branch:
			if bark_probe.is_valid():
				var hit: Dictionary = bark_probe.call(xf * leg.foot_l)
				g = inv * (hit.pos as Vector3)
				nl = (inv.basis * (hit.n as Vector3)).normalized()
			else:
				nl = Vector3(2.0 * surface_curl * g.x, 1.0, 0.0).normalized()
		var h: float = maxf(leg.foot_l.y - g.y, 0.0)
		var ds: float = leg.wb * (3.4 - clampf(h * 10.0, 0.0, 1.0) * 1.6)
		leg.dot.basis = Basis(Quaternion(Vector3.UP, nl)) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(ds, ds, 1.0))
		leg.dot.position = g + nl * 0.011
		if foot_c.is_zero_approx():
			leg.dot.visible = false

func _tilt_flat() -> void:
	var q: Basis = Basis(_tilt) * Basis(Vector3.RIGHT, -PI * 0.5)
	if _shadow != null and _shadow.has_meta("s"):
		_shadow.basis = q * Basis.from_scale(_shadow.get_meta("s") as Vector3)
	for sh in _water_shadows:
		if sh.has_meta("s"):
			sh.basis = q * Basis.from_scale(sh.get_meta("s") as Vector3)

## Called by RootView right after it sets the hero transform on bark.
func refit(dt: float) -> void:
	if _body == null or not _footing or not branch or paddling:
		return
	_measure(dt)
	_phase = fposmod(_phase + _moved / _stride, 1.0)
	var xf: Transform3D = _frame()
	_foot_step(dt, xf)
	_fit(dt)
	var body_xf: Transform3D = _body_xf()
	_body.transform = body_xf
	_solve_planted(body_xf, xf)

func _probe_ahead(dt: float) -> void:
	var target: float = 0.0
	if not branch and terrain.is_valid():
		var xf: Transform3D = _frame()
		var f: Vector3 = -xf.basis.z
		f.y = 0.0
		if f.length() > 0.01:
			f = f.normalized()
			var h0: float = _ground_y(xf.origin, xf)
			var h1: float = _ground_y(xf.origin + f * 0.55, xf)
			var pitch_now: float = (Basis(_tilt) * Vector3(0.0, 0.0, -1.0)).y
			target = clampf((h1 - h0) / 0.55 - pitch_now, -0.6, 0.6)
	_ant_probe = lerpf(_ant_probe, target, 1.0 - exp(-maxf(dt, 0.0167) * 6.0))

## Per-leg contact data for tests and debugging: tip and ground in world space, vertical gap, reach error.
func foot_report() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var xf: Transform3D = _frame()
	for leg in _legs:
		var tw: Vector3 = xf * leg.tip
		var gw: Vector3 = _snap(tw, xf)
		var gap: float = tw.y - gw.y
		if branch:
			gap = (tw - gw).dot(xf.basis.y)
		out.append({"tip": tw, "plant": leg.plant, "planted": leg.sw < 0.0, "gap": gap, "reach": leg.foot_l.distance_to(leg.tip), "group": leg.group})
	return out

func tilt_basis() -> Basis:
	return Basis(_tilt)

# ---------------------------------------------------------------- setae (sparse bristles, two nodes)

static func _setae_mesh(key: String, segs: Array, count: int, base_col: Color, tip_col: Color) -> ArrayMesh:
	if _meshes.has(key):
		return _meshes[key] as ArrayMesh
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var sg: Array = segs[rng.randi() % segs.size()]
		var c: Vector3 = sg[0]
		var sz: Vector3 = sg[1]
		var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		d.y = maxf(d.y, -0.2)
		d = d.normalized()
		var base: Vector3 = c + Vector3(d.x * sz.x, d.y * sz.y, d.z * sz.z) * 0.5
		var nrm: Vector3 = Vector3(d.x / sz.x, d.y / sz.y, d.z / sz.z).normalized()
		var back := Vector3(0.0, 0.0, 1.0)
		var dir: Vector3 = (nrm * 0.5 + back * 0.85).normalized()
		var len: float = rng.randf_range(0.02, 0.04)
		var side: Vector3 = nrm.cross(back)
		if side.length() < 0.05:
			side = Vector3.RIGHT
		side = side.normalized() * 0.0034
		st.set_normal(nrm)
		st.set_color(base_col)
		st.add_vertex(base - side)
		st.set_normal(nrm)
		st.set_color(base_col)
		st.add_vertex(base + side)
		st.set_normal(nrm)
		st.set_color(tip_col)
		st.add_vertex(base + dir * len)
	var m: ArrayMesh = st.commit()
	_meshes[key] = m
	return m

func _add_setae(kn: String, c: Dictionary, ts: float, gs: float, zs: Array[float], ls: Array[float], ws: Array[float], ys: Array[float]) -> void:
	var hi: Color = c["hi"]
	var lg: Color = c["leg"]
	var mat: StandardMaterial3D = _mat("setae/" + kn, Color(1, 1, 1), 0.55, 0.0, 0.0)
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var gsegs: Array = []
	for i in zs.size():
		gsegs.append([Vector3(0.0, ys[i], zs[i]), Vector3(ws[i] * gs, ws[i] * 0.95 * gs, ls[i])])
	var g_mesh: ArrayMesh = _setae_mesh("setae_g_" + kn, gsegs, 110, lg.darkened(0.25), hi.lerp(Color(1, 0.9, 0.6), 0.4))
	var tsegs: Array = [[Vector3(0.0, 0.3, -0.235), Vector3(0.17 * ts, 0.16 * ts, 0.16)], [Vector3(0.0, 0.315, -0.115), Vector3(0.15 * ts, 0.15 * ts, 0.17)]]
	var t_mesh: ArrayMesh = _setae_mesh("setae_t_" + kn, tsegs, 46, lg.darkened(0.25), hi.lerp(Color(1, 0.9, 0.6), 0.4))
	var gi: MeshInstance3D = _mi(_gaster, g_mesh, mat, Vector3.ZERO, Vector3.ONE)
	gi.name = "Setae"
	var ti: MeshInstance3D = _mi(_body, t_mesh, mat, Vector3.ZERO, Vector3.ONE)
	ti.name = "ThoraxSetae"
	_setae_nodes.append(gi)
	_setae_nodes.append(ti)

# ---------------------------------------------------------------- animation internals

func _update_leg(leg: Leg, stride: float, lift: float, body_xf: Transform3D) -> void:
	var p: float = fposmod(_phase + leg.phase, 1.0)
	var sw: float = 1.0 - _duty
	var dz: float = 0.0
	var dy: float = 0.0
	var dx: float = 0.0
	if p < sw:
		var u: float = p / sw
		var e: float = u * u * (3.0 - 2.0 * u)
		dz = lerpf(stride * 0.5, -stride * 0.5, e)
		var arc: float = sin(u * PI)
		dy = arc * lift
		dx = arc * leg.side * 0.02
	else:
		var u2: float = (p - sw) / _duty
		dz = lerpf(-stride * 0.5, stride * 0.5, u2)
	if paddling:
		# Paired oar strokes propagate from front to back, with a tucked recovery arc.
		var a:float=TAU*_phase-leg.rest.z*4.2
		dx=leg.side*(.055+.092*cos(a))
		dy=.107-.082*cos(a)
		dz=.165*sin(a)+.044
	if leg.dot!=null: leg.dot.visible=not paddling
	var foot: Vector3 = leg.rest + Vector3(dx, dy, dz)
	foot.y -= surface_curl * foot.x * foot.x
	var foot_c: Vector3 = _solve_leg(leg, foot, body_xf)
	if leg.dot != null:
		var ds: float = leg.wb * (3.4 - clampf(foot_c.y * 10.0, 0.0, 1.0) * 1.6)
		leg.dot.position = Vector3(foot_c.x, 0.011 - surface_curl * foot_c.x * foot_c.x, foot_c.z)
		leg.dot.scale = Vector3(ds, ds, 1.0)

func _solve_leg(leg: Leg, foot: Vector3, body_xf: Transform3D) -> Vector3:
	var hip: Vector3 = body_xf * leg.hip
	var d: Vector3 = foot - hip
	var dist: float = d.length()
	if dist < 0.0001:
		d = Vector3(0.0, -1.0, 0.0)
		dist = 0.0001
	var dir: Vector3 = d / dist
	var maxr: float = leg.a + leg.b - 0.003
	var minr: float = absf(leg.a - leg.b) + 0.02
	var cd: float = clampf(dist, minr, maxr)
	var foot_c: Vector3 = hip + dir * cd
	var x: float = (leg.a * leg.a - leg.b * leg.b + cd * cd) / (2.0 * cd)
	var h: float = sqrt(maxf(leg.a * leg.a - x * x, 0.0))
	var pole := Vector3(leg.side * leg.pole_out, 1.0, 0.0).normalized()
	var perp: Vector3 = pole - dir * pole.dot(dir)
	if perp.length() < 0.001:
		perp = Vector3.UP
	perp = perp.normalized()
	var knee: Vector3 = hip + dir * x + perp * h
	_place(leg.seg_a, hip, knee, leg.wa)
	_place(leg.seg_b, knee, foot_c, leg.wb)
	if leg.knee != null:
		leg.knee.position = knee
	leg.tip = foot_c
	return foot_c

func _update_feeler(f: Feeler, t: float, kk: float = 0.0, attn: float = 0.0) -> void:
	var ph: float = f.phase
	var a: float = f.amp * (1.0 + 0.45 * kk)
	var lean: float = _ant_probe * 0.8 - 0.1 * kk
	var wrap: float = clampf(surface_curl, 0.0, 2.5)
	if not _footing:
		lean = 0.0
		wrap = 0.0
	var zax := Vector3(0.0, 0.0, 1.0)
	var xax := Vector3(1.0, 0.0, 0.0)
	f.p1.basis = Basis(zax, -f.side * (f.out + 0.14 * wrap + sin(t * 1.7 + ph * 1.3) * 0.12 * a)) * Basis(xax, f.bends.x + lean + sin(t * 2.6 + ph) * 0.08 * a + 0.18 * attn)
	f.p2.basis = Basis(zax, -f.side * sin(t * 2.3 + ph) * 0.15 * a) * Basis(xax, f.bends.y + lean * 0.6 + 0.22 * wrap + sin(t * 3.7 + ph * 1.7) * 0.17 * a + 0.12 * attn)
	f.p3.basis = Basis(xax, f.bends.z + lean * 0.4 + 0.15 * wrap + sin(t * 5.0 + ph * 2.1) * 0.2 * a)

func _place(m: MeshInstance3D, a: Vector3, b: Vector3, w: float) -> void:
	var v: Vector3 = b - a
	var l: float = v.length()
	if l < 0.0001:
		return
	var y: Vector3 = v / l
	var helper: Vector3 = Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.FORWARD
	var x: Vector3 = helper.cross(y).normalized()
	var z: Vector3 = x.cross(y)
	m.transform = Transform3D(Basis(x * w, y * l, z * w), (a + b) * 0.5)

# ---------------------------------------------------------------- construction helpers

func _clear() -> void:
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()
	_legs.clear()
	_studio_legs.clear()
	_rigged_ant = null
	_rigged_anim = null
	_queen_keep.clear()
	_feelers.clear()
	_glints.clear()
	_glint_size.clear()
	_eyes.clear()
	_eye_base.clear()
	_footing = false
	_setae_nodes.clear()
	_water_shadows.clear()
	_contact_shadows.clear()
	_rig = null
	_body = null
	_head = null
	_gaster = null
	_cargo = null
	_mand_l = null
	_mand_r = null
	_shadow = null
	_ao = null
	_alert = 0.0
	_alert_mats.clear()
	_phase = 0.0
	_atime = 0.0
	_last_t = -1.0
	_spd = 0.0
	_carry_w = 0.0

func _mi(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, size: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.scale = size
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

func _add_glint(parent: Node3D, pos: Vector3, size: float) -> void:
	var g: MeshInstance3D = _mi(parent, _sph(2), _mat_unshaded("glint", Color(0.92, 0.88, 0.74)), pos, Vector3.ONE * size)
	_glints.append(g)
	_glint_size.append(size)

func _build_shadow() -> void:
	_shadow = MeshInstance3D.new()
	_shadow.mesh = _quad()
	_shadow.material_override = _mat_shadow()
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	_shadow.position = Vector3(0.0, 0.012, 0.03 * _sc)
	if _is_spider:
		_shadow.scale = Vector3(2.0, 2.2, 1.0)
	else:
		_shadow.scale = Vector3(0.7 * _sc, 1.3 * _sc, 1.0)
	_shadow.set_meta("s", _shadow.scale)
	add_child(_shadow)
	_ao = MeshInstance3D.new()
	_ao.mesh = _quad()
	_ao.material_override = _mat_ao()
	_ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ao.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	_ao.position = Vector3(0.0, 0.018, 0.03 * _sc)
	if _is_spider:
		_ao.scale = Vector3(1.15, 1.35, 1.0)
	else:
		_ao.scale = Vector3(0.62 * _sc, 0.95 * _sc, 1.0)
	add_child(_ao)
	_ao.set_meta("s", _ao.scale)
	_ao.visible = true

	var core: MeshInstance3D = _mi(self, _quad(), _mat_shadow(), Vector3(0.0, 0.013, 0.02 * _sc), _shadow.scale * 0.5)
	core.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	core.set_meta("s", core.scale)
	_water_shadows.append(core)
	_contact_shadows.append(core)
	if _hero:
		var core2: MeshInstance3D = _mi(self, _quad(), _mat_shadow(), Vector3(0.0, 0.014, 0.0), Vector3(0.2 * _sc, 0.62 * _sc, 1.0))
		core2.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
		core2.set_meta("s", core2.scale)
		_water_shadows.append(core2)
		_contact_shadows.append(core2)

func set_blob_shadow(on: bool) -> void:
	if is_instance_valid(_shadow):
		_shadow.visible = on
	for contact_shadow in _contact_shadows:
		if is_instance_valid(contact_shadow):
			contact_shadow.visible = on


func set_contact_ao(on: bool) -> void:
	if is_instance_valid(_ao):
		_ao.visible = on

func set_alert(k: float) -> void:
	var v: float = clampf(k, 0.0, 1.0)
	if absf(v - _alert) < 0.001:
		return
	_alert = v
	scale = Vector3.ONE * (1.0 + 0.10 * v)
	for mat in _alert_mats:
		if not is_instance_valid(mat):
			continue
		if v > 0.0:
			mat.emission = Color(1.0, 0.10, 0.05, 1.0)
			mat.emission_energy_multiplier = 0.35 + 0.85 * v
		else:
			var base_em: Color = mat.get_meta('base_em', Color(0.0, 0.0, 0.0, 1.0))
			mat.emission = base_em
			mat.emission_energy_multiplier = float(mat.get_meta('base_ee', 0.0))

func _add_leg(hip: Vector3, foot: Vector3, side: float, phase: float, a: float, b: float, wa: float, wb: float, radial: int, mat: Material, knee_mat: Material, knee_size: float, pole_out: float) -> void:
	var leg := Leg.new()
	leg.hip = hip
	leg.rest = foot
	leg.side = side
	leg.phase = phase
	leg.group = 0 if phase < 0.25 else 1
	leg.a = a
	leg.b = b
	leg.wa = wa
	leg.wb = wb
	leg.pole_out = pole_out
	leg.seg_a = _mi(_rig, _cyl(0.32, 0.5, radial), mat, Vector3.ZERO, Vector3.ONE)
	leg.seg_b = _mi(_rig, _cyl(0.2, 0.5, radial), mat, Vector3.ZERO, Vector3.ONE)
	if knee_size > 0.0 and knee_mat != null:
		leg.knee = _mi(_rig, _sph(1), knee_mat, Vector3.ZERO, Vector3.ONE * knee_size)
	leg.dot = _mi(_rig, _quad(), _mat_shadow(), Vector3.ZERO, Vector3.ONE * 0.1)
	leg.dot.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	_legs.append(leg)

func _make_mandible(parent: Node3D, sx: float, pos: Vector3, mat: Material, s: float) -> Node3D:
	var p := Node3D.new()
	p.position = pos
	p.scale = Vector3.ONE * s
	parent.add_child(p)
	var p1 := Vector3(sx * 0.016, 0.0, -0.075)
	var p2: Vector3 = p1 + Vector3(-sx * 0.05, -0.004, -0.05)
	var s1: MeshInstance3D = _mi(p, _cyl(0.32, 0.5, 6), mat, Vector3.ZERO, Vector3.ONE)
	_place(s1, Vector3.ZERO, p1, 0.046)
	var s2: MeshInstance3D = _mi(p, _cyl(0.0, 0.5, 6), mat, Vector3.ZERO, Vector3.ONE)
	_place(s2, p1, p2, 0.036)
	_mi(p, _sph(2), mat, p1, Vector3.ONE * 0.04)
	return p

func _make_feeler(parent: Node3D, sx: float, pos: Vector3, mat: Material, tip_mat: Material, lens: Vector3, w: float, bends: Vector3, out: float, tip: float, phase: float, amp: float) -> void:
	var f := Feeler.new()
	f.side = sx
	f.phase = phase
	f.bends = bends
	f.out = out
	f.amp = amp
	var tp: CylinderMesh = _cyl(0.32, 0.5, 6)
	f.p1 = Node3D.new()
	f.p1.position = pos
	parent.add_child(f.p1)
	_mi(f.p1, tp, mat, Vector3(0.0, lens.x * 0.5, 0.0), Vector3(w, lens.x, w))
	f.p2 = Node3D.new()
	f.p2.position = Vector3(0.0, lens.x, 0.0)
	f.p1.add_child(f.p2)
	_mi(f.p2, _sph(2), mat, Vector3.ZERO, Vector3.ONE * w * 1.3)
	_mi(f.p2, tp, mat, Vector3(0.0, lens.y * 0.5, 0.0), Vector3(w * 0.9, lens.y, w * 0.9))
	f.p3 = Node3D.new()
	f.p3.position = Vector3(0.0, lens.y, 0.0)
	f.p2.add_child(f.p3)
	_mi(f.p3, _sph(2), mat, Vector3.ZERO, Vector3.ONE * w * 1.15)
	_mi(f.p3, tp, mat, Vector3(0.0, lens.z * 0.5, 0.0), Vector3(w * 0.8, lens.z, w * 0.8))
	_mi(f.p3, _sph(1), tip_mat, Vector3(0.0, lens.z, 0.0), Vector3(tip, tip * 1.3, tip))
	_feelers.append(f)

# ---------------------------------------------------------------- ants

func _build_ant(c: Dictionary) -> void:
	var kn: String = kind
	_hero = kn == "player" or kn == "nova"
	_footing = _hero
	var rough: float = c["rough"]
	var emit: float = c["emit"]
	var rim: float = c["rim"]
	var hs: float = c["hs"]
	var ts: float = c["ts"]
	var gs: float = c["gs"]
	var lt: float = c["lt"]
	var m_head: Material = _mat(kn + "/head", c["head"], rough, emit, rim)
	var m_tho: Material = _mat(kn + "/thorax", c["thorax"], rough, emit, rim)
	var m_ga: Material = _mat(kn + "/ga", c["ga"], rough, emit, rim)
	var m_gb: Material = _mat(kn + "/gb", c["gb"], rough, emit, rim)
	var m_leg: Material = _mat(kn + "/leg", c["leg"], rough + 0.05, emit * 0.6, rim)
	var m_mand: Material = _mat(kn + "/mand", c["mand"], 0.3, 0.0, 0.2)
	var m_hi: Material = _mat(kn + "/hi", c["hi"], 0.3, 0.3 if emit > 0.0 else 0.0, 0.0)
	var m_eye: Material = _mat(kn + "/eye", c["eye"], 0.06, c["eye_emit"], 0.0)
	var sph: SphereMesh = _sph(0)
	var sph_m: SphereMesh = _sph(1)
	if _hero:
		var hb: Color = c["head"]
		var rc: Color = (c["hi"] as Color).lerp(Color(1.0, 0.78, 0.4), 0.4)
		var dk: Color = Color(hb.r * 0.36, hb.g * 0.22, hb.b * 0.3).lerp(Color(0.3, 0.1, 0.02), 0.35)
		if kn == "nova":
			dk = Color(hb.r * 0.1, hb.g * 0.34, hb.b * 0.5)
			rc = Color(0.6, 1.0, 0.95)
		m_head = _mat_carapace(kn + "/head", hb, dk, rc, 0, 1.0)
		m_tho = _mat_carapace(kn + "/tho", c["thorax"], dk, rc, 0, 1.0)
		m_ga = _mat_carapace(kn + "/ga", c["ga"], dk, rc, 1, 0.85)
		m_gb = _mat_carapace(kn + "/gb", c["gb"], dk.darkened(0.2), rc, 1, 0.6)
		m_leg = _mat_carapace(kn + "/leg", c["leg"], dk, rc, 2, 1.0)

	# head
	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, 0.3, -0.39)
	_head.scale = Vector3.ONE * hs
	_body.add_child(_head)
	_mi(_head, sph, m_head, Vector3.ZERO, Vector3(0.25, 0.21, 0.23))
	_mi(_head, sph_m, m_head, Vector3(0.0, -0.045, -0.095), Vector3(0.15, 0.09, 0.09))
	var mat_ant: Material = m_leg
	for si in 2:
		var sx: float = -1.0 + 2.0 * float(si)
		var es: float = 1.2 if _hero else 1.0
		var ev: Vector3 = Vector3(0.07, 0.08, 0.09) * es
		_eyes.append(_mi(_head, sph_m, m_eye, Vector3(sx * 0.096, 0.035, -0.045), ev))
		_eye_base.append(ev)
		_add_glint(_head, Vector3(sx * 0.116, 0.056, -0.069), 0.012 * es)
		_add_glint(_head, Vector3(sx * 0.085, 0.01, -0.1), 0.007 * es)
		if _hero:
			_mi(_head, sph_m, m_mand, Vector3(sx * 0.1, 0.034, -0.025), ev * 1.16)
		var mp: Node3D = _make_mandible(_head, sx, Vector3(sx * 0.05, -0.05, -0.105), m_mand, c["mand_s"])
		if sx < 0.0:
			_mand_l = mp
		else:
			_mand_r = mp
		_make_feeler(_head, sx, Vector3(sx * 0.055, 0.04, -0.095), mat_ant, m_hi, Vector3(0.15, 0.14, 0.12), 0.02, Vector3(-0.52, -1.05, -0.52), 0.35, 0.034, float(si) * 1.9, 1.0)

	if _hero:
		_mi(_body, sph_m, m_tho, Vector3(0.0, 0.3, -0.33), Vector3(0.12 * ts, 0.11 * ts, 0.05))
		for sx5 in [-1.0, 1.0]:
			for tk in 2:
				var tooth: MeshInstance3D = _mi(_head, _cyl(0.0, 0.5, 5), m_mand, Vector3(sx5 * (0.082 - 0.012 * float(tk)), -0.052, -0.19 - 0.03 * float(tk)), Vector3(0.016, 0.034, 0.016))
				tooth.rotation = Vector3(-PI * 0.5, 0.0, sx5 * 0.4)

	# cargo: white sugar crystal held in the mandibles
	_cargo = Node3D.new()
	_cargo.name = "Cargo"
	_cargo.position = Vector3(0.0, -0.02, -0.34)
	_head.add_child(_cargo)
	var m_cr: Material = _mat("crystal", Color(0.86, 0.72, 0.42), 0.42, 0.08, 0.12)
	var cm: ArrayMesh = _crystal()
	var c1: MeshInstance3D = _mi(_cargo, cm, m_cr, Vector3.ZERO, Vector3(0.055, 0.11, 0.07))
	c1.rotation = Vector3(-1.15, 0.0, 0.2)
	var c2: MeshInstance3D = _mi(_cargo, cm, m_cr, Vector3(0.018, 0.012, 0.008), Vector3(0.036, 0.07, 0.04))
	c2.rotation = Vector3(-0.6, 0.5, -0.7)
	var c3: MeshInstance3D = _mi(_cargo, cm, m_cr, Vector3(-0.016, 0.008, 0.01), Vector3(0.03, 0.06, 0.034))
	c3.rotation = Vector3(-1.5, -0.4, 0.9)
	_cargo.visible = false

	# thorax
	_mi(_body, sph, m_tho, Vector3(0.0, 0.3, -0.235), Vector3(0.17 * ts, 0.16 * ts, 0.16))
	_mi(_body, sph, m_tho, Vector3(0.0, 0.315, -0.115), Vector3(0.15 * ts, 0.15 * ts, 0.17))
	_mi(_body, sph_m, m_hi, Vector3(0.0, 0.3 + 0.083 * ts, -0.17), Vector3(0.05, 0.035, 0.28))
	_mi(_body, sph_m, m_tho, Vector3(0.0, 0.31, -0.005), Vector3(0.055, 0.1, 0.075))

	# gaster (segmented abdomen)
	_gaster = Node3D.new()
	_gaster.name = "Gaster"
	_gaster.position = Vector3(0.0, 0.3, 0.045)
	_body.add_child(_gaster)
	var zs: Array[float] = [0.08, 0.19, 0.29, 0.36, 0.405]
	var ls: Array[float] = [0.19, 0.24, 0.21, 0.14, 0.08]
	var ws: Array[float] = [0.17, 0.25, 0.25, 0.2, 0.1]
	var ys: Array[float] = [0.01, 0.02, 0.012, -0.01, -0.02]
	for i in zs.size():
		var gm: Material = m_ga if i % 2 == 0 else m_gb
		_mi(_gaster, sph, gm, Vector3(0.0, ys[i], zs[i]), Vector3(ws[i] * gs, ws[i] * 0.95 * gs, ls[i]))
	if _hero:
		var m_mk: Material = _mat(kn + "/mark", c["mark"], 0.25, 0.45, 0.0)
		_mi(_head, sph_m, m_mk, Vector3(0.0, 0.098, -0.02), Vector3(0.05, 0.02, 0.1))
		for i in zs.size():
			_mi(_gaster, sph_m, m_mk, Vector3(0.0, ys[i] + ws[i] * 0.95 * gs * 0.48, zs[i]), Vector3(ws[i] * gs * 0.55, 0.022, ls[i] * 0.5))
			for sx3 in [-1.0, 1.0]:
				_mi(_gaster, sph_m, m_mk, Vector3(sx3 * ws[i] * gs * 0.46, ys[i] + ws[i] * gs * 0.12, zs[i] - ls[i] * 0.1), Vector3(0.04, 0.04, ls[i] * 0.4))

	# legs: tripod gait groups via phase offsets
	var hips_z: Array[float] = [-0.25, -0.15, -0.065]
	var foots: Array[Vector3] = [Vector3(0.21, 0.0, -0.4), Vector3(0.3, 0.0, -0.13), Vector3(0.24, 0.0, 0.17)]
	for row in 3:
		for si in 2:
			var sx2: float = -1.0 + 2.0 * float(si)
			var ph: float = 0.0 if ((row % 2 == 0) == (sx2 < 0.0)) else 0.5
			var fr: Vector3 = foots[row]
			_add_leg(Vector3(sx2 * 0.07, 0.255, hips_z[row]), Vector3(sx2 * fr.x, 0.0, fr.z), sx2, ph, 0.24, 0.3, 0.05 * lt, 0.034 * lt, 6, m_leg, m_hi if _hero else null, 0.045 if _hero else 0.0, 0.55)

	_ant_extras(c, m_mand, m_hi)
	if _hero:
		_enable_shadows(_rig)
		_add_setae(kn, c, ts, gs, zs, ls, ws, ys)

func _enable_shadows(n: Node) -> void:
	for ch in n.get_children():
		if ch is MeshInstance3D:
			var mi: MeshInstance3D = ch as MeshInstance3D
			var skip: bool = mi.mesh is QuadMesh
			if mi.material_override is StandardMaterial3D and (mi.material_override as StandardMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
				skip = true
			if not skip:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_enable_shadows(ch)

func _ant_extras(c: Dictionary, m_mand: Material, m_hi: Material) -> void:
	var cone: CylinderMesh = _cyl(0.0, 0.5, 7)
	if kind == "queen":
		var gold: Material = _mat("queen/gold", Color(1.0, 0.78, 0.2), 0.2, 0.5, 0.3)
		var gem: Material = _mat("queen/gem", Color(1.0, 0.1, 0.25), 0.1, 1.6, 0.0)
		_queen_keep.append(_mi(_head, _cyl(0.5, 0.5, 12), gold, Vector3(0.0, 0.1, -0.005), Vector3(0.12, 0.035, 0.12)))
		for i in 5:
			var a: float = TAU * float(i) / 5.0
			_queen_keep.append(_mi(_head, cone, gold, Vector3(cos(a) * 0.052, 0.15, sin(a) * 0.052 - 0.005), Vector3(0.036, 0.07, 0.036)))
		_queen_keep.append(_mi(_head, _sph(2), gem, Vector3(0.0, 0.122, -0.065), Vector3.ONE * 0.026))
		var wm: Material = _mat_wing()
		for si in 2:
			var sx: float = -1.0 + 2.0 * float(si)
			var w: MeshInstance3D = _mi(_body, _sph(1), wm, Vector3(sx * 0.12, 0.41, 0.0), Vector3(0.15, 0.008, 0.4))
			w.rotation = Vector3(0.0, sx * 0.3, sx * 0.22)
			_queen_keep.append(w)
	elif kind == "guard":
		for i in 3:
			var z: float = -0.255 + float(i) * 0.1
			_mi(_body, cone, m_mand, Vector3(0.0, 0.4 + 0.012 * float(i), z), Vector3(0.05, 0.11, 0.05))
		for si in 2:
			var sx2: float = -1.0 + 2.0 * float(si)
			var hn: MeshInstance3D = _mi(_head, cone, m_mand, Vector3(sx2 * 0.075, 0.115, -0.02), Vector3(0.045, 0.12, 0.045))
			hn.rotation = Vector3(0.35, 0.0, -sx2 * 0.45)

# ---------------------------------------------------------------- spider

func _build_spider(c: Dictionary) -> void:
	var rough: float = c["rough"]
	var m_body: Material = _mat("spider/body", Color(0.1, 0.05, 0.14), rough, 0.0, 0.45)
	var m_leg: Material = _mat("spider/leg", Color(0.14, 0.07, 0.18), 0.4, 0.0, 0.4)
	var m_or: Material = _mat("spider/orange", Color(1.0, 0.42, 0.06), 0.3, 0.9, 0.0)
	var m_fang: Material = _mat("spider/fang", Color(0.93, 0.86, 0.7), 0.25, 0.0, 0.2)
	var m_eye: Material = _mat("spider/eye", Color(1.0, 0.12, 0.05), 0.08, 2.2, 0.0)
	var sph: SphereMesh = _sph(0)
	var sph_m: SphereMesh = _sph(1)

	# cephalothorax
	_mi(_body, sph, m_body, Vector3(0.0, 0.46, -0.2), Vector3(0.48, 0.32, 0.52))
	_mi(_body, sph_m, m_or, Vector3(0.0, 0.625, -0.2), Vector3(0.12, 0.03, 0.22))

	# head with eyes, fangs, palps
	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, 0.44, -0.43)
	_body.add_child(_head)
	_mi(_head, sph, m_body, Vector3.ZERO, Vector3(0.34, 0.28, 0.26))
	var eyes: Array[Vector3] = [Vector3(0.07, 0.075, -0.1), Vector3(0.14, 0.08, -0.06), Vector3(0.045, 0.13, -0.045), Vector3(0.11, 0.125, -0.01)]
	var esz: Array[float] = [0.09, 0.065, 0.048, 0.042]
	for si in 2:
		var sx: float = -1.0 + 2.0 * float(si)
		for i in eyes.size():
			var e: Vector3 = eyes[i]
			_mi(_head, sph_m, m_eye, Vector3(sx * e.x, e.y, e.z), Vector3.ONE * esz[i])
			if i < 2:
				_add_glint(_head, Vector3(sx * e.x + sx * esz[i] * 0.25, e.y + esz[i] * 0.3, e.z - esz[i] * 0.25), esz[i] * 0.3)
		var mp: Node3D = _make_mandible(_head, sx, Vector3(sx * 0.065, -0.09, -0.12), m_fang, 1.9)
		if sx < 0.0:
			_mand_l = mp
		else:
			_mand_r = mp
		_make_feeler(_head, sx, Vector3(sx * 0.14, -0.07, -0.1), m_leg, m_or, Vector3(0.09, 0.09, 0.07), 0.05, Vector3(-1.4, -0.9, -0.4), 0.25, 0.06, float(si) * 2.3, 0.5)

	# abdomen
	_gaster = Node3D.new()
	_gaster.name = "Abdomen"
	_gaster.position = Vector3(0.0, 0.5, 0.02)
	_body.add_child(_gaster)
	_mi(_gaster, sph, m_body, Vector3(0.0, 0.0, 0.32), Vector3(0.64, 0.58, 0.8))
	var bands: Array[float] = [0.12, 0.26, 0.4, 0.54]
	for zb in bands:
		var dz: float = (zb - 0.32) / 0.4
		var fcl: float = sqrt(maxf(1.0 - dz * dz, 0.05))
		_mi(_gaster, sph_m, m_or, Vector3(0.0, 0.0, zb), Vector3(0.64 * fcl * 1.02, 0.58 * fcl * 1.02, 0.065))

	# legs (alternating tetrapod gait)
	var hz: Array[float] = [-0.34, -0.24, -0.14, -0.04]
	var fx: Array[float] = [0.72, 0.98, 1.0, 0.8]
	var fz: Array[float] = [-1.0, -0.5, 0.15, 0.95]
	for row in 4:
		for si in 2:
			var sx2: float = -1.0 + 2.0 * float(si)
			var ph: float = 0.0 if ((row % 2 == 0) == (sx2 < 0.0)) else 0.5
			_add_leg(Vector3(sx2 * 0.2, 0.44, hz[row]), Vector3(sx2 * fx[row], 0.0, fz[row]), sx2, ph, 0.6, 0.9, 0.085, 0.055, 8, m_leg, m_or, 0.1, 0.35)


func ant_bite() -> void:
	if _ant_layer != null:
		_ant_layer.bite()


func ant_state(climbing: float, carrying: float, dying: float) -> void:
	_climbing = climbing
	_carrying = carrying
	_dying = dying


func ant_climb(climbing: float) -> void:
	_climbing = climbing


func ant_die(dying: float) -> void:
	_dying = dying
