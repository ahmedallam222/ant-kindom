extends Node3D
## Blind obsidian cave predator ("Hunter"). Faces local -Z, feet y=0, ~3.4 long incl. pincers.
##   var h = preload("res://src/Hunter.gd").new(); add_child(h); h.build()
##   h.pose(time, speed, "patrol|listen|chase|warn|strike|recover", progress_0_1)   # every frame
## One shared ShaderMaterial per hunter (vertex-colour alpha = emissive plates), cached meshes, ~46 draw calls, no lights.

enum { RAISE, CROUCH, OPEN, GLOW, WAVE, HOT, UND, ANTUP, ANTOUT, QUIV, BAMP, BRATE, SHAKE, LUNGE, HPITCH, HYAW, FLEG, CERC, WRATE, STROBE, NP }
# row order = enum order above
const ROWS: Dictionary = {
	"patrol": [0.02, 0.1, 0.25, 0.55, 0.6, 0.0, 0.8, 0.15, 0.5, 0.1, 0.5, 1.2, 0.0, 0.0, 0.05, 0.35, 0.0, 0.2, 2.5, 0.0],
	"listen": [0.25, 0.0, 0.08, 0.14, 0.0, 0.0, 0.05, 0.85, 0.9, 1.0, 0.15, 0.5, 0.0, 0.0, 0.12, 0.6, 0.35, 0.1, 0.6, 0.0],
	"chase": [0.0, 0.55, 0.55, 1.0, 0.85, 0.15, 1.0, -0.1, 0.35, 0.5, 1.0, 4.0, 0.1, 0.12, -0.1, 0.1, 0.0, 0.5, 9.0, 0.0],
	"warn": [0.9, 0.0, 1.0, 1.0, 0.0, 0.3, 0.15, 1.0, 1.0, 1.5, 1.5, 3.0, 1.0, -0.15, 0.1, 0.15, 1.0, 1.0, 14.0, 1.0],
	"strike": [0.5, 0.3, 1.0, 1.0, 0.0, 0.6, 0.1, 0.3, -0.3, 1.0, 1.0, 4.0, 0.4, -0.6, 0.0, 0.0, 0.5, 1.0, 6.0, 0.0],
	"recover": [0.0, 0.25, 0.2, 0.7, 0.3, 0.3, 0.3, 0.3, 0.5, 0.4, 1.4, 3.5, 0.2, 0.4, -0.15, 0.8, 0.0, 0.3, 3.0, 0.0],
}
const RATES: Dictionary = {"patrol": 6.0, "listen": 5.0, "chase": 8.0, "warn": 9.0, "strike": 22.0, "recover": 5.0}
# body: head + 3 thorax + 6 abdomen plates
const Z: Array = [-0.86, -0.5, -0.24, 0.02, 0.28, 0.52, 0.74, 0.94, 1.12, 1.27]
const RX: Array = [0.27, 0.3, 0.34, 0.36, 0.36, 0.35, 0.32, 0.28, 0.23, 0.17]
const RY: Array = [0.17, 0.2, 0.22, 0.22, 0.21, 0.2, 0.18, 0.16, 0.14, 0.11]
const RZ: Array = [0.33, 0.22, 0.22, 0.22, 0.23, 0.23, 0.22, 0.2, 0.18, 0.16]
const SEG_LEG: Array = [1, 2, 3, 4, 5]
const ANT_L: Array = [0.28, 0.24, 0.2, 0.17, 0.14]
const BASE_Y := 0.4
const LEG_A := 0.5
const LEG_B := 0.68
const STRIDE := 0.3
const DUTY := 0.62
const LIFT := 0.22

const SH_BODY := """
shader_type spatial;
render_mode cull_back;
uniform vec3 crimson : source_color = vec3(1.0, 0.05, 0.09);
uniform vec3 amber : source_color = vec3(1.0, 0.58, 0.06);
uniform float glow = 0.6;
uniform float wave_t = 0.0;
uniform float wave_mix = 0.5;
uniform float hot = 0.0;
uniform float alt = 0.0;
void fragment() {
	vec3 n = normalize(NORMAL);
	float f = pow(1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0), 2.2);
	vec3 ir = mix(vec3(0.38, 0.08, 0.9), vec3(0.05, 0.65, 0.8), smoothstep(0.35, 0.95, f + 0.25 * sin(UV.y * 9.0 + n.y * 3.0)));
	ir = mix(ir, vec3(0.9, 0.15, 0.7), 0.25 * (0.5 + 0.5 * sin(UV.y * 6.0 + n.x * 4.0)));
	float m = COLOR.a;
	ALBEDO = COLOR.rgb + ir * f * 0.8 * (1.0 - m);
	METALLIC = 0.65;
	ROUGHNESS = 0.22;
	vec3 gc = mix(mix(crimson, amber, UV.x), amber, alt * 0.8);
	gc = mix(gc, vec3(1.0, 0.9, 0.6), hot * 0.6);
	float p = 0.5 + 0.5 * sin(wave_t - UV.y * 5.0);
	float pulse = mix(1.0, 0.35 + 0.65 * p, wave_mix);
	EMISSION = gc * m * glow * pulse * (1.0 + hot) + ir * f * 0.07;
}
"""
const SH_SHADOW := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float strength = 0.6;
void fragment() {
	float a = 1.0 - smoothstep(0.1, 1.0, length(UV * 2.0 - 1.0));
	ALBEDO = vec3(0.0);
	ALPHA = a * a * strength;
}
"""
const SH_POOL := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 col : source_color = vec3(1.0, 0.12, 0.06);
uniform float k = 0.2;
void fragment() {
	float a = 1.0 - smoothstep(0.0, 1.0, length(UV * 2.0 - 1.0));
	ALBEDO = col * a * a * k;
	ALPHA = 1.0;
}
"""

static var _C: Dictionary = {}

var _mat: ShaderMaterial
var _sh_mat: ShaderMaterial
var _pool_mat: ShaderMaterial
var _segs: Array[Node3D] = []
var _pinc: Array[Node3D] = []
var _cerci: Array[Node3D] = []
var _ants: Array = []
var _la: Array[MeshInstance3D] = []
var _lb: Array[MeshInstance3D] = []
var _shadow: MeshInstance3D
var _pool: MeshInstance3D
var _p := PackedFloat32Array()
var _tg := PackedFloat32Array()
var _rate := 6.0
var _gait := 0.0
var _ut := 0.0
var _bt := 0.0
var _wt := 0.0
var _mw := 0.0
var _last_t := -1.0

# ------------------------------------------------------------------ mesh building
static func _mb() -> Dictionary:
	return {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array(), "i": PackedInt32Array()}

static func _fin(d: Dictionary) -> ArrayMesh:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = d["v"]
	a[Mesh.ARRAY_NORMAL] = d["n"]
	a[Mesh.ARRAY_COLOR] = d["c"]
	a[Mesh.ARRAY_TEX_UV] = d["u"]
	a[Mesh.ARRAY_INDEX] = d["i"]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

static func _vert(d: Dictionary, p: Vector3, n: Vector3, rgb: Color, glow: float, amber: float, seg: float) -> void:
	d["v"].append(p)
	d["n"].append(n)
	d["c"].append(Color(rgb.r, rgb.g, rgb.b, glow))
	d["u"].append(Vector2(amber, seg))

static func _tri(d: Dictionary, a: int, b: int, c: int) -> void:
	d["i"].append_array(PackedInt32Array([a, b, c]))

static func _ell(idx: int) -> ArrayMesh:
	var d := _mb()
	var rx: float = RX[idx]
	var ry: float = RY[idx]
	var rz: float = RZ[idx]
	var R := 8
	var S := 14
	for r in R + 1:
		var th := PI * r / R
		for s in S + 1:
			var ph := TAU * s / S
			var u := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			var dorsal := (1.0 - smoothstep(0.1, 0.28, absf(u.x))) * smoothstep(0.55, 0.8, u.y)
			var edge := 0.0
			if idx == 0:
				dorsal *= 0.7
				edge = smoothstep(0.7, 0.9, -u.z) * smoothstep(0.25, 0.5, absf(u.x)) * (1.0 - smoothstep(0.6, 0.85, absf(u.x)))
			else:
				edge = smoothstep(0.8, 0.95, u.z) * smoothstep(-0.1, 0.4, u.y) * 0.9
				edge = maxf(edge, (1.0 - smoothstep(0.1, 0.25, absf(u.y))) * smoothstep(0.85, 0.97, absf(u.x)) * (1.0 - smoothstep(0.2, 0.5, absf(u.z))))
			var a := maxf(dorsal * 0.9, edge)
			var am := clampf(edge / maxf(a, 0.001), 0.0, 1.0)
			var tint := 0.03 * (u.y * 0.5 + 0.5) + 0.01 * float(idx % 2)
			_vert(d, Vector3(u.x * rx, u.y * ry, u.z * rz), Vector3(u.x / rx, u.y / ry, u.z / rz).normalized(), Color(0.045 + tint, 0.028 + tint * 0.5, 0.075 + tint * 1.5), a, am, float(idx) / 9.0)
	for r in R:
		for s in S:
			var i0 := r * (S + 1) + s
			var i2 := i0 + S + 1
			_tri(d, i0, i2, i0 + 1)
			_tri(d, i0 + 1, i2, i2 + 1)
	return _fin(d)

static func _tube(d: Dictionary, pts: Array, rad: Array, al: Array, amber: float, seg: float, sides: int = 6) -> void:
	var base: int = d["v"].size()
	var n := pts.size()
	for k in n:
		var p: Vector3 = pts[k]
		var t: Vector3 = ((pts[mini(k + 1, n - 1)] as Vector3) - (pts[maxi(k - 1, 0)] as Vector3)).normalized()
		var ref := Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT
		var b1 := ref.cross(t).normalized()
		var b2 := t.cross(b1)
		for s in sides + 1:
			var an := TAU * s / sides
			var c := b1 * cos(an) + b2 * sin(an)
			_vert(d, p + c * float(rad[k]), c, Color(0.05, 0.03, 0.085), float(al[k]), amber, seg)
	for k in n - 1:
		for s in sides:
			var i0 := base + k * (sides + 1) + s
			var i2 := i0 + sides + 1
			_tri(d, i0, i2, i0 + 1)
			_tri(d, i0 + 1, i2, i2 + 1)

static func _leaf(d: Dictionary, L: float, wmax: float) -> void:
	var R := 6
	for f in [1.0, -1.0]:
		var base: int = d["v"].size()
		for i in R + 1:
			var t := float(i) / R
			var w := wmax * sin(PI * (0.08 + 0.84 * t))
			var z := -L * t
			var ea := 0.75 if i % 2 == 0 else 0.0
			var col := Color(0.07, 0.02, 0.12)
			var nn := Vector3(0, f, 0)
			_vert(d, Vector3(-w, -w * 0.25, z), nn, col, ea, 0.4, 0.5)
			_vert(d, Vector3(0, 0.01 * f, z), nn, col, 1.0, 0.1, 0.5)
			_vert(d, Vector3(w, -w * 0.25, z), nn, col, ea, 0.4, 0.5)
		for i in R:
			var l0 := base + i * 3
			var c0 := l0 + 1
			var r0 := l0 + 2
			var l1 := l0 + 3
			var c1 := c0 + 3
			var r1 := r0 + 3
			var q: Array = [[c0, c1, r0], [r0, c1, r1], [l0, c1, c0], [l0, l1, c1]]
			for tr: Array in q:
				if f > 0.0:
					_tri(d, tr[0], tr[1], tr[2])
				else:
					_tri(d, tr[2], tr[1], tr[0])

static func _cached(key: String) -> ArrayMesh:
	if _C.has(key):
		return _C[key]
	var d := _mb()
	var m: ArrayMesh
	if key.begins_with("ell"):
		m = _ell(int(key.substr(3)))
	elif key.begins_with("pinc"):
		var sx := 1.0 if key.ends_with("R") else -1.0
		_tube(d, [Vector3(0.07 * sx, 0, 0), Vector3(0.16 * sx, 0, -0.2), Vector3(0.2 * sx, -0.02, -0.4), Vector3(0.15 * sx, -0.04, -0.54), Vector3(0.05 * sx, -0.05, -0.6), Vector3(0.0, -0.05, -0.58)], [0.075, 0.07, 0.05, 0.035, 0.016, 0.0], [0.8, 0.3, 0.0, 0.0, 0.5, 0.9], 0.7, 0.0)
		m = _fin(d)
	elif key.begins_with("cerc"):
		var sx := 1.0 if key.ends_with("R") else -1.0
		_tube(d, [Vector3(0.03 * sx, 0, 0), Vector3(0.1 * sx, 0, 0.1), Vector3(0.15 * sx, 0, 0.2), Vector3(0.13 * sx, 0, 0.28), Vector3(0.05 * sx, 0, 0.32), Vector3(0.0, 0, 0.31)], [0.06, 0.055, 0.04, 0.028, 0.012, 0.0], [0.7, 0.2, 0.0, 0.0, 0.6, 0.9], 0.8, 1.0)
		m = _fin(d)
	elif key == "femur":
		_tube(d, [Vector3(0, 0, 0), Vector3(0, 0, 0.1), Vector3(0, 0, 0.8), Vector3(0, 0, 0.94), Vector3(0, 0, 1.0)], [0.05, 0.065, 0.055, 0.078, 0.0], [0.0, 0.0, 0.0, 0.85, 0.85], 0.9, 0.5, 5)
		m = _fin(d)
	elif key == "tibia":
		_tube(d, [Vector3(0, 0, 0), Vector3(0, 0, 0.12), Vector3(0, 0, 0.9), Vector3(0, 0, 1.0)], [0.045, 0.05, 0.022, 0.0], [0.0, 0.0, 0.0, 0.7], 0.6, 0.5, 5)
		m = _fin(d)
	else:
		var k := int(key.substr(3))
		var L: float = ANT_L[k]
		_tube(d, [Vector3(0, 0, 0), Vector3(0, 0, -L * 0.5), Vector3(0, 0, -L)], [0.03 - 0.004 * k, 0.024 - 0.003 * k, 0.018 - 0.0025 * k], [0.8 if k == 0 else 0.0, 0.0, 0.0], 0.8, 0.5, 5)
		if k >= 1:
			_leaf(d, L, 0.05 + 0.035 * k)
		m = _fin(d)
	_C[key] = m
	return m

static func _shader(code: String) -> Shader:
	if _C.has(code):
		return _C[code]
	var s := Shader.new()
	s.code = code
	_C[code] = s
	return s

# ------------------------------------------------------------------ build
func build() -> void:
	for c in get_children():
		c.queue_free()
	_segs.clear()
	_pinc.clear()
	_cerci.clear()
	_ants.clear()
	_la.clear()
	_lb.clear()
	_mat = ShaderMaterial.new()
	_mat.shader = _shader(SH_BODY)
	_sh_mat = ShaderMaterial.new()
	_sh_mat.shader = _shader(SH_SHADOW)
	_pool_mat = ShaderMaterial.new()
	_pool_mat.shader = _shader(SH_POOL)
	_p = PackedFloat32Array(ROWS["patrol"])
	_tg = _p.duplicate()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.3, 3.9)
	_shadow = _mi(self, pm, _sh_mat)
	_shadow.position.y = 0.012
	var pm2 := PlaneMesh.new()
	pm2.size = Vector2(2.6, 3.7)
	_pool = _mi(self, pm2, _pool_mat)
	_pool.position.y = 0.02
	for i in Z.size():
		var s := Node3D.new()
		add_child(s)
		s.position = Vector3(0, BASE_Y, Z[i])
		_mi(s, _cached("ell%d" % i), _mat)
		_segs.append(s)
	var head := _segs[0]
	for sx in [1.0, -1.0]:
		var tag := "R" if sx > 0.0 else "L"
		var pv := Node3D.new()
		head.add_child(pv)
		pv.position = Vector3(0.12 * sx, -0.04, -0.28)
		_mi(pv, _cached("pinc" + tag), _mat)
		_pinc.append(pv)
		var cv := Node3D.new()
		_segs[9].add_child(cv)
		cv.position = Vector3(0.05 * sx, 0.0, 0.12)
		_mi(cv, _cached("cerc" + tag), _mat)
		_cerci.append(cv)
		var chain: Array[Node3D] = []
		var parent: Node3D = head
		for k in ANT_L.size():
			var a := Node3D.new()
			parent.add_child(a)
			a.position = Vector3(0.1 * sx, 0.1, -0.25) if k == 0 else Vector3(0, 0, -float(ANT_L[k - 1]))
			_mi(a, _cached("ant%d" % k), _mat)
			chain.append(a)
			parent = a
		_ants.append(chain)
	for i in 10:
		_la.append(_mi(self, _cached("femur"), _mat))
		_lb.append(_mi(self, _cached("tibia"), _mat))
	pose(0.0, 0.0, "patrol", 0.0)

func _mi(parent: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

func _place(mi: MeshInstance3D, f: Vector3, t: Vector3) -> void:
	var bz := t - f
	var zn := bz.normalized()
	var ref := Vector3.UP if absf(zn.y) < 0.95 else Vector3.RIGHT
	var bx := ref.cross(zn).normalized()
	mi.transform = Transform3D(Basis(bx, zn.cross(bx), bz), f)

# ------------------------------------------------------------------ pose
func pose(t: float, speed: float, phase: String, progress: float) -> void:
	if _segs.is_empty():
		return
	var dt := 0.016 if _last_t < 0.0 else clampf(t - _last_t, 0.0, 0.1)
	_last_t = t
	var pr := clampf(progress, 0.0, 1.0)
	_targets(phase if ROWS.has(phase) else "patrol", pr)
	var k := 1.0 - exp(-dt * _rate)
	for i in NP:
		_p[i] = lerpf(_p[i], _tg[i], k)
	_mw = lerpf(_mw, clampf(speed / 0.5, 0.0, 1.0), 1.0 - exp(-dt * 8.0))
	var freq := clampf(speed * 1.03, 0.0, 9.5)
	_gait += dt * freq
	_ut += dt * (freq * PI + 1.3)
	_bt = fposmod(_bt + dt * _p[BRATE] * TAU, TAU * 50.0)
	_wt = fposmod(_wt + dt * _p[WRATE], TAU * 10.0)
	var b := sin(_bt) * _p[BAMP]
	var raise := _p[RAISE]
	var lunge := _p[LUNGE]
	var shake := _p[SHAKE]
	var by := BASE_Y - _p[CROUCH] * 0.14 + b * 0.008
	for i in _segs.size():
		var fi := float(i) / 9.0
		var w := clampf((0.55 - float(Z[i])) / 1.4, 0.0, 1.0)
		var amp := _p[UND] * (0.02 + 0.07 * fi)
		var s := _segs[i]
		s.position = Vector3(sin(_ut - i * 0.6) * amp + sin(t * 57.0 + i * 1.7) * shake * 0.012,
			by + (float(RY[i]) - 0.2) * 0.5 + raise * 0.85 * w * w,
			float(Z[i]) - lunge * (0.12 + 0.4 * w))
		s.rotation = Vector3(raise * 0.75 * w, cos(_ut - i * 0.6) * amp * 1.8, 0.0)
		var bs := 1.0 if i == 0 else 0.5 + fi * 0.5
		s.scale = Vector3(1.0 + 0.035 * b * bs, 1.0 + 0.06 * b * bs, 1.0)
	var hd := _segs[0]
	hd.rotation = Vector3(raise * 0.75 + _p[HPITCH], sin(t * 1.3) * _p[HYAW] * 0.4 + sin(t * 0.7 + 1.0) * _p[HYAW] * 0.15, sin(t * 1.3 + 1.2) * _p[HYAW] * 0.1)
	var op := _p[OPEN]
	var qv := _p[QUIV]
	for j in 2:
		var sd := 1.0 if j == 0 else -1.0
		_pinc[j].rotation = Vector3(0.0, sd * (-op * 0.55 + 0.06 + sin(t * 30.0 + j) * 0.04 * qv), 0.0)
		_cerci[j].rotation = Vector3(-0.35 * _p[CERC], sd * (_p[CERC] * 0.45 + 0.1 * sin(t * 2.0 + j * 2.0) + sin(t * 40.0) * shake * 0.04), 0.0)
		var ch: Array = _ants[j]
		for q in ch.size():
			var a: Node3D = ch[q]
			var fk := float(q)
			var yaw := -sd * _p[ANTOUT] * (0.7 if q == 0 else 0.1) + sin(t * 1.7 + j * 1.0 - fk * 0.7) * (0.12 + 0.1 * fk) + sin(t * 38.0 + fk * 2.0 + j) * 0.05 * qv * fk * 0.4
			var pit := (_p[ANTUP] * 0.75 + 0.1) if q == 0 else (_p[ANTUP] * 0.2 - 0.05 + sin(t * 1.3 - fk * 0.8) * 0.05 - 0.04 * _mw * fk)
			a.rotation = Vector3(pit, yaw, 0.0)
	_legs(t)
	var glow := _p[GLOW] * (1.0 + 0.12 * b) * (1.0 - _p[STROBE] * 0.5 * (0.5 + 0.5 * sin(t * 19.0)))
	_mat.set_shader_parameter("glow", glow)
	_mat.set_shader_parameter("wave_t", _wt)
	_mat.set_shader_parameter("wave_mix", _p[WAVE])
	_mat.set_shader_parameter("hot", _p[HOT])
	_mat.set_shader_parameter("alt", _p[STROBE] * (0.5 + 0.5 * sin(t * 9.0)))
	_sh_mat.set_shader_parameter("strength", 0.55 + _p[CROUCH] * 0.2)
	_pool_mat.set_shader_parameter("k", 0.3 * glow)
	_pool_mat.set_shader_parameter("col", Color(1.0, 0.12 + 0.35 * _p[HOT], 0.06))

func _legs(t: float) -> void:
	var fl := _p[FLEG]
	for i in 10:
		var j := i / 2
		var sd := 1.0 if i % 2 == 0 else -1.0
		var si: int = SEG_LEG[j]
		var sg := _segs[si]
		var hip := sg.position + Vector3(sd * float(RX[si]) * 0.8, -float(RY[si]) * 0.3, 0.0)
		var g := fposmod(_gait + j * 0.17 + (0.5 if sd < 0.0 else 0.0), 1.0)
		var fz := 0.0
		var fy := 0.0
		if g < DUTY:
			fz = lerpf(-STRIDE, STRIDE, g / DUTY)
		else:
			var v := (g - DUTY) / (1.0 - DUTY)
			fz = lerpf(STRIDE, -STRIDE, v * v * (3.0 - 2.0 * v))
			fy = sin(v * PI) * LIFT
		var fx := sd * (float(RX[si]) + 0.42 + _p[CROUCH] * 0.15 + _p[RAISE] * 0.12)
		var foot := Vector3(fx, fy * _mw, float(Z[si]) - 0.02 + fz * _mw)
		var lw := fl * (1.0 if j == 0 else (0.3 if j == 1 else 0.0))
		if lw > 0.0:
			foot += Vector3(-sd * lw * 0.2, lw * (0.55 + 0.25 * sin(t * 6.0 + sd * 2.0 + j)), -lw * 0.35)
		var d := foot - hip
		var l := clampf(d.length(), 0.05, LEG_A + LEG_B - 0.02)
		var dir := d.normalized()
		var x := (LEG_A * LEG_A - LEG_B * LEG_B + l * l) / (2.0 * l)
		var h := sqrt(maxf(LEG_A * LEG_A - x * x, 0.0))
		var pole := Vector3(sd * 0.7, 1.0, 0.0)
		var knee := hip + dir * x + (pole - dir * pole.dot(dir)).normalized() * h
		_place(_la[i], hip, knee)
		_place(_lb[i], knee, hip + dir * l)

func _targets(ph: String, p: float) -> void:
	var row: Array = ROWS[ph]
	for i in NP:
		_tg[i] = row[i]
	_rate = RATES[ph]
	match ph:
		"listen":
			_tg[RAISE] = 0.25 * smoothstep(0.0, 0.25, p)
		"warn":
			_tg[LUNGE] = -0.15 - 0.25 * p
			_tg[RAISE] = 0.9 * smoothstep(0.0, 0.3, p)
		"strike":
			if p < 0.3:
				_tg[LUNGE] = -0.6
			elif p < 0.62:
				_tg[LUNGE] = 1.0
				_tg[RAISE] = 0.0
				_tg[CROUCH] = 0.65
				_tg[HPITCH] = -0.35
				if p >= 0.5:
					_tg[OPEN] = 0.0
					_tg[CERC] = 0.0
			else:
				_tg[LUNGE] = 0.8
				_tg[RAISE] = 0.0
				_tg[CROUCH] = 0.55
				_tg[HPITCH] = -0.2
				_tg[OPEN] = 0.0
				_tg[HOT] = 0.5 * (1.0 - (p - 0.62) / 0.38)
		"recover":
			var m := 1.0 - p
			_tg[GLOW] = 0.4 + 0.4 * m
			_tg[HOT] = 0.3 * m
			_tg[BAMP] = 0.6 + 0.8 * m
			_tg[BRATE] = 1.4 + 2.1 * m
			_tg[SHAKE] = 0.2 * m
			_tg[LUNGE] = 0.4 * m
			_tg[HPITCH] = -0.15 * m
			_tg[CROUCH] = 0.1 + 0.2 * m
			_tg[OPEN] = 0.2 + 0.25 * sin(p * 14.0) * m
			_tg[QUIV] = 0.4 * m
