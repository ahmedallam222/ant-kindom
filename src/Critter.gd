extends Node3D
## Procedural, articulated ants and spider for Ant Kingdom (Godot 4.4.1, no assets).
## Faces local -Z, feet at y=0, up +Y. Ant = 1 unit long (queen 1.6, guard 1.15), spider ~2 incl. legs.
##   var a = preload("res://src/Critter.gd").new(); parent.add_child(a); a.setup("player")
##   a.pose(time, speed, carrying, bite)   # call every frame
## kinds: player, nova, worker, red, nurse, queen, guard, spider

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
var _legs: Array[Leg] = []
var _feelers: Array[Feeler] = []
var _glints: Array[MeshInstance3D] = []
var _glint_size: Array[float] = []
var _eyes: Array[MeshInstance3D] = []
var _eye_base: Array[Vector3] = []
var _hero: bool = false

var _is_spider: bool = false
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
	vec3 warm = base_col.rgb * vec3(1.1, 0.72, 0.3) * pow(1.0 - ndv, 2.0) * 0.22;
	ALBEDO = c;
	METALLIC = 0.0;
	ROUGHNESS = clamp(mix(0.15, 0.34, stripe + under * 0.5) + g * 0.04, 0.05, 1.0);
	SPECULAR = 0.85;
	CLEARCOAT = 0.7;
	CLEARCOAT_ROUGHNESS = 0.08;
	RIM = 0.5;
	RIM_TINT = 0.6;
	EMISSION = warm + rim_col.rgb * fres * 0.3 + base_col.rgb * 0.045;
}
"""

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

func setup(p_kind: String) -> void:
	_clear()
	kind = p_kind if KINDS.has(p_kind) else "worker"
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
	_build_shadow()
	pose(0.0, 0.0, false, 0.0)
	_last_t = -1.0

var paddling:=false
# 1/(2r) of the bark under the hero while climbing; bends outer feet down onto the curve.
var surface_curl:=0.0
var _water_shadows:Array[MeshInstance3D]=[]
func pose(time: float, speed: float, carrying: bool, bite: float) -> void:
	if _body == null:
		return
	var first: bool = _last_t < 0.0
	var dt: float = 0.0
	if not first:
		dt = clampf(time - _last_t, 0.0, 0.1)
	_last_t = time
	var sp: float = maxf(speed, 0.0) / _sc
	if first:
		_spd = sp
	elif dt > 0.0:
		_spd = lerpf(_spd, sp, 1.0 - exp(-dt * 12.0))
	var bt: float = clampf(bite, 0.0, 1.0)
	var k: float = clampf(_spd / 0.25, 0.0, 1.0)
	var kk: float = k * k * (3.0 - 2.0 * k)

	var stride: float = _stride
	var f: float = _spd * _duty / stride
	if f > _fmax:
		f = _fmax
		stride = minf(_spd * _duty / _fmax, stride * 1.7)
	stride *= kk
	if paddling: f=.64+minf(_spd*.31,1.75)
	for shade in _water_shadows: shade.visible=not paddling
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
	var org: Vector3 = pv - bb * pv + Vector3(0.0, bob, lunge)
	var body_xf := Transform3D(bb, org)
	_body.transform = body_xf

	# --- legs
	var lift: float = _lift * kk
	for leg in _legs:
		_update_leg(leg, stride, lift, body_xf)

	# --- head
	var look: float = sin(tt * 0.8) * 0.12 * (1.0 - kk * 0.7)
	var hp: float = -0.03 + 0.1 * cw + s2 * 0.02 * kk - chomp * 0.2
	_head.rotation = Vector3(hp, look, sin(tt * 0.6) * 0.03)

	# --- mandibles / fangs
	var o_idle: float = _open_idle + sin(tt * 3.1) * 0.03 + sin(tt * 0.9) * 0.03
	var open_v: float = lerpf(o_idle, _hold_open, cw) + chomp * _chomp_amp
	_mand_r.rotation.y = -open_v
	_mand_l.rotation.y = open_v

	# --- gaster / abdomen
	var gp: float = sin(_phase * TAU * 2.0 + 1.0) * 0.03 * kk + sin(tt * 1.7) * 0.03 * (1.0 - kk) - 0.14 * cw
	if _is_spider:
		gp = sin(_phase * TAU * 2.0 + 1.0) * 0.02 * kk + sin(tt * 1.5) * 0.025 * (1.0 - kk)
	var gy: float = sin(_phase * TAU) * 0.07 * kk + sin(tt * 0.9) * 0.03
	_gaster.rotation = Vector3(gp, gy, 0.0)
	var br: float = sin(tt * 2.6) * 0.02
	_gaster.scale = Vector3(1.0 + br, 1.0 + br, 1.0 - br * 0.6)

	# --- feelers
	for fe in _feelers:
		_update_feeler(fe, at)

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
	if leg.dot != null:
		var ds: float = leg.wb * (3.4 - clampf(foot_c.y * 10.0, 0.0, 1.0) * 1.6)
		leg.dot.position = Vector3(foot_c.x, 0.011 - surface_curl * foot_c.x * foot_c.x, foot_c.z)
		leg.dot.scale = Vector3(ds, ds, 1.0)

func _update_feeler(f: Feeler, t: float) -> void:
	var ph: float = f.phase
	var a: float = f.amp
	var zax := Vector3(0.0, 0.0, 1.0)
	var xax := Vector3(1.0, 0.0, 0.0)
	f.p1.basis = Basis(zax, -f.side * (f.out + sin(t * 1.7 + ph * 1.3) * 0.12 * a)) * Basis(xax, f.bends.x + sin(t * 2.6 + ph) * 0.08 * a)
	f.p2.basis = Basis(zax, -f.side * sin(t * 2.3 + ph) * 0.15 * a) * Basis(xax, f.bends.y + sin(t * 3.7 + ph * 1.7) * 0.17 * a)
	f.p3.basis = Basis(xax, f.bends.z + sin(t * 5.0 + ph * 2.1) * 0.2 * a)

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
	_feelers.clear()
	_glints.clear()
	_glint_size.clear()
	_eyes.clear()
	_eye_base.clear()
	_rig = null
	_body = null
	_head = null
	_gaster = null
	_cargo = null
	_mand_l = null
	_mand_r = null
	_shadow = null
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
	var g: MeshInstance3D = _mi(parent, _sph(2), _mat_unshaded("glint", Color(1.0, 1.0, 1.0)), pos, Vector3.ONE * size)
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
	add_child(_shadow)
	var core: MeshInstance3D = _mi(self, _quad(), _mat_shadow(), Vector3(0.0, 0.013, 0.02 * _sc), _shadow.scale * 0.5)
	core.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	_water_shadows.append(core)
	if _hero:
		var core2: MeshInstance3D = _mi(self, _quad(), _mat_shadow(), Vector3(0.0, 0.014, 0.0), Vector3(0.2 * _sc, 0.62 * _sc, 1.0))
		core2.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
		_water_shadows.append(core2)

func _add_leg(hip: Vector3, foot: Vector3, side: float, phase: float, a: float, b: float, wa: float, wb: float, radial: int, mat: Material, knee_mat: Material, knee_size: float, pole_out: float) -> void:
	var leg := Leg.new()
	leg.hip = hip
	leg.rest = foot
	leg.side = side
	leg.phase = phase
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
		_add_glint(_head, Vector3(sx * 0.116, 0.056, -0.069), 0.03 * es)
		_add_glint(_head, Vector3(sx * 0.085, 0.01, -0.1), 0.014 * es)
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
	_cargo.position = Vector3(0.0, -0.045, -0.26)
	_head.add_child(_cargo)
	var m_cr: Material = _mat("crystal", Color(0.97, 0.98, 1.0), 0.1, 0.4, 0.5)
	var cm: ArrayMesh = _crystal()
	var c1: MeshInstance3D = _mi(_cargo, cm, m_cr, Vector3.ZERO, Vector3(0.09, 0.2, 0.09))
	c1.rotation = Vector3(-1.15, 0.0, 0.2)
	var c2: MeshInstance3D = _mi(_cargo, cm, m_cr, Vector3(0.03, 0.02, 0.01), Vector3(0.06, 0.12, 0.06))
	c2.rotation = Vector3(-0.6, 0.5, -0.7)
	var c3: MeshInstance3D = _mi(_cargo, cm, m_cr, Vector3(-0.03, 0.01, 0.02), Vector3(0.05, 0.1, 0.05))
	c3.rotation = Vector3(-1.5, -0.4, 0.9)
	_add_glint(_cargo, Vector3(0.01, 0.045, -0.03), 0.026)
	_add_glint(_cargo, Vector3(-0.03, 0.02, 0.03), 0.018)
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
		_mi(_head, _cyl(0.5, 0.5, 12), gold, Vector3(0.0, 0.1, -0.005), Vector3(0.12, 0.035, 0.12))
		for i in 5:
			var a: float = TAU * float(i) / 5.0
			_mi(_head, cone, gold, Vector3(cos(a) * 0.052, 0.15, sin(a) * 0.052 - 0.005), Vector3(0.036, 0.07, 0.036))
		_mi(_head, _sph(2), gem, Vector3(0.0, 0.122, -0.065), Vector3.ONE * 0.026)
		var wm: Material = _mat_wing()
		for si in 2:
			var sx: float = -1.0 + 2.0 * float(si)
			var w: MeshInstance3D = _mi(_body, _sph(1), wm, Vector3(sx * 0.12, 0.41, 0.0), Vector3(0.15, 0.008, 0.4))
			w.rotation = Vector3(0.0, sx * 0.3, sx * 0.22)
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
