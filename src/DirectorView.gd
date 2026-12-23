extends Node3D
const Night = preload('res://src/NightCycle.gd')
const Director = preload('res://src/WorldDirector.gd')

var built := false
var _land: Variant = null

# WorldDirector telegraph/active visuals
var _step_root: Node3D
var _step_shadow: MeshInstance3D
var _step_ring: MeshInstance3D
var _hose_root: Node3D
var _hose_cone: MeshInstance3D
var _hose_ring: MeshInstance3D
var _picnic_root: Node3D
var _picnic_shadow: MeshInstance3D
var _picnic_crumbs: MultiMeshInstance3D
var _mower_root: Node3D
var _mower_blade: MeshInstance3D
var _spray_root: Node3D
var _spray_cloud: MeshInstance3D

# Dynamic Council influence cairns along spring border
var _cairns: Array[MeshInstance3D] = []
var _cairn_mats: Array[StandardMaterial3D] = []

# NightCycle fireflies and distant eye-glow orbs
var _fireflies: MultiMeshInstance3D
var _eyes: MultiMeshInstance3D
var _firefly_mat: StandardMaterial3D
var _eye_mat: StandardMaterial3D

func _ground_y(q: Vector2, h: float) -> float:
	if _land != null and _land.has_method('xyz'):
		return float(_land.call('xyz', q, h).y)
	return h

func _mat(col: Color, alpha: float = 1.0, glow: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = 0.72
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m

func build(land: Variant) -> void:
	if built: return
	built = true
	_land = land

	# 1. giant_step: shrinking dark boot shadow + warning torus ring
	_step_root = Node3D.new()
	add_child(_step_root)
	var disc := CylinderMesh.new()
	disc.top_radius = 2.6
	disc.bottom_radius = 2.6
	disc.height = 0.04
	disc.radial_segments = 24
	_step_shadow = MeshInstance3D.new()
	_step_shadow.mesh = disc
	_step_shadow.material_override = _mat(Color('1a120e'), 0.62)
	_step_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_step_root.add_child(_step_shadow)

	var torus := TorusMesh.new()
	torus.inner_radius = 2.5
	torus.outer_radius = 2.85
	torus.rings = 24
	torus.ring_segments = 12
	_step_ring = MeshInstance3D.new()
	_step_ring.mesh = torus
	_step_ring.material_override = _mat(Color('ff6d4a'), 0.85, 0.9)
	_step_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_step_root.add_child(_step_ring)
	_step_root.visible = false

	# 2. hose_spray: falling translucent water cone + ground ripple ring
	_hose_root = Node3D.new()
	add_child(_hose_root)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.35
	cone.bottom_radius = 3.1
	cone.height = 6.5
	cone.radial_segments = 20
	_hose_cone = MeshInstance3D.new()
	_hose_cone.mesh = cone
	_hose_cone.position = Vector3(0, 3.25, 0)
	_hose_cone.material_override = _mat(Color('6fd8ff'), 0.32, 0.25)
	_hose_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hose_root.add_child(_hose_cone)

	var hring := TorusMesh.new()
	hring.inner_radius = 2.8
	hring.outer_radius = 3.15
	hring.rings = 24
	hring.ring_segments = 10
	_hose_ring = MeshInstance3D.new()
	_hose_ring.mesh = hring
	_hose_ring.material_override = _mat(Color('84e9ff'), 0.78, 0.55)
	_hose_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hose_root.add_child(_hose_ring)
	_hose_root.visible = false

	# 3. picnic_drop: blanket shadow + giant falling crumbs
	_picnic_root = Node3D.new()
	add_child(_picnic_root)
	var pplane := BoxMesh.new()
	pplane.size = Vector3(5.6, 0.04, 4.4)
	_picnic_shadow = MeshInstance3D.new()
	_picnic_shadow.mesh = pplane
	_picnic_shadow.material_override = _mat(Color('472026'), 0.48)
	_picnic_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_picnic_root.add_child(_picnic_shadow)

	var cmm := MultiMesh.new()
	cmm.transform_format = MultiMesh.TRANSFORM_3D
	cmm.instance_count = 8
	var cm := BoxMesh.new()
	cm.size = Vector3(0.45, 0.26, 0.42)
	cmm.mesh = cm
	_picnic_crumbs = MultiMeshInstance3D.new()
	_picnic_crumbs.multimesh = cmm
	_picnic_crumbs.material_override = _mat(Color('e2b46b'), 1.0, 0.1)
	_picnic_crumbs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_picnic_root.add_child(_picnic_crumbs)
	_picnic_root.visible = false

	# 3b. lawn_mower: sweeping wide dark blade band + amber warning ring
	_mower_root = Node3D.new()
	add_child(_mower_root)
	var bmesh := BoxMesh.new()
	bmesh.size = Vector3(6.8, 0.22, 0.85)
	_mower_blade = MeshInstance3D.new()
	_mower_blade.mesh = bmesh
	_mower_blade.position = Vector3(0, 0.28, 0)
	_mower_blade.material_override = _mat(Color('2a2826'), 0.88, 0.2)
	_mower_blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mower_root.add_child(_mower_blade)
	var mring := TorusMesh.new()
	mring.inner_radius = 3.1
	mring.outer_radius = 3.45
	mring.rings = 24
	mring.ring_segments = 10
	var mrmi := MeshInstance3D.new()
	mrmi.mesh = mring
	mrmi.material_override = _mat(Color('ffad38'), 0.8, 0.7)
	mrmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mower_root.add_child(mrmi)
	_mower_root.visible = false

	# 3c. spray_cloud: translucent green-white mist cylinder + warning ring
	_spray_root = Node3D.new()
	add_child(_spray_root)
	var smesh := CylinderMesh.new()
	smesh.top_radius = 3.2
	smesh.bottom_radius = 3.6
	smesh.height = 4.2
	smesh.radial_segments = 20
	_spray_cloud = MeshInstance3D.new()
	_spray_cloud.mesh = smesh
	_spray_cloud.position = Vector3(0, 2.1, 0)
	_spray_cloud.material_override = _mat(Color('b5e8a4'), 0.34, 0.35)
	_spray_cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spray_root.add_child(_spray_cloud)
	_spray_root.visible = false

	# 4. Council influence cairns along spring border (10,-14.5) to (14,-20)
	var stone_mesh := SphereMesh.new()
	stone_mesh.radius = 0.28
	stone_mesh.height = 0.46
	stone_mesh.radial_segments = 10
	stone_mesh.rings = 5
	for i in 5:
		var frac := float(i) / 4.0
		var pos2 := Vector2(10.0, -14.5).lerp(Vector2(14.0, -20.0), frac)
		var mat := _mat(Color('c8c2b2'), 1.0, 0.18)
		var mi := MeshInstance3D.new()
		mi.mesh = stone_mesh
		mi.material_override = mat
		mi.position = Vector3(pos2.x, _ground_y(pos2, 0.18), pos2.y)
		add_child(mi)
		_cairns.append(mi)
		_cairn_mats.append(mat)

	# 5. NightCycle fireflies & distant eye-glow orbs
	var fmm := MultiMesh.new()
	fmm.transform_format = MultiMesh.TRANSFORM_3D
	fmm.instance_count = 24
	var fmesh := SphereMesh.new()
	fmesh.radius = 0.09
	fmesh.height = 0.18
	fmesh.radial_segments = 6
	fmesh.rings = 3
	fmm.mesh = fmesh
	_firefly_mat = _mat(Color('ffe875'), 0.9, 1.8)
	_fireflies = MultiMeshInstance3D.new()
	_fireflies.multimesh = fmm
	_fireflies.material_override = _firefly_mat
	_fireflies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fireflies)

	var emm := MultiMesh.new()
	emm.transform_format = MultiMesh.TRANSFORM_3D
	emm.instance_count = 8
	var emesh := SphereMesh.new()
	emesh.radius = 0.11
	emesh.height = 0.22
	emesh.radial_segments = 6
	emesh.rings = 3
	emm.mesh = emesh
	_eye_mat = _mat(Color('ff4a36'), 0.92, 2.2)
	_eyes = MultiMeshInstance3D.new()
	_eyes.multimesh = emm
	_eyes.material_override = _eye_mat
	_eyes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_eyes)

func sync(s: Variant, t: float) -> void:
	if not built or s == null: return
	var outdoors := not bool(s.inside) and not bool(s.deep) and int(s.zone) == 0
	var d_var: Variant = s.get('director')
	var d: Dictionary = d_var if d_var is Dictionary else Director.make()
	var phase := String(d.get('phase', 'idle'))
	var ev := String(d.get('event', ''))
	var pos2 := Vector2(float(d.get('x', 0.0)), float(d.get('z', 0.0)))
	var gy := _ground_y(pos2, 0.08)
	var timer := float(d.get('timer', 0.0))

	_step_root.visible = outdoors and ev == 'giant_step' and phase in ['telegraph', 'active']
	if _step_root.visible:
		_step_root.position = Vector3(pos2.x, gy, pos2.y)
		var pulse := 0.85 + 0.15 * sin(t * 9.0)
		_step_ring.scale = Vector3(pulse, 1.0, pulse)
		var shrink := 1.0 if phase == 'active' else clampf(timer / 5.0, 0.35, 1.25)
		_step_shadow.scale = Vector3(shrink, 1.0, shrink)

	_hose_root.visible = outdoors and ev == 'hose_spray' and phase in ['telegraph', 'active']
	if _hose_root.visible:
		_hose_root.position = Vector3(pos2.x, gy, pos2.y)
		_hose_cone.visible = phase == 'active'
		var rpulse := 0.78 + 0.22 * sin(t * 7.0)
		_hose_ring.scale = Vector3(rpulse, 1.0, rpulse)

	_picnic_root.visible = outdoors and ev == 'picnic_drop' and phase in ['telegraph', 'active']
	if _picnic_root.visible:
		_picnic_root.position = Vector3(pos2.x, gy, pos2.y)
		var cmm := _picnic_crumbs.multimesh
		for i in cmm.instance_count:
			var ang := TAU * float(i) / float(cmm.instance_count)
			var fall := 0.2 if phase == 'active' else clampf(timer * 0.65 + float(i % 3) * 0.5, 0.2, 4.0)
			var xform := Transform3D(Basis(), Vector3(cos(ang) * 1.4, fall, sin(ang) * 1.1))
			cmm.set_instance_transform(i, xform)

	_mower_root.visible = outdoors and ev == 'lawn_mower' and phase in ['telegraph', 'active']
	if _mower_root.visible:
		_mower_root.position = Vector3(pos2.x, gy, pos2.y)
		_mower_blade.position.z = sin(t * (12.0 if phase == 'active' else 3.0)) * 1.6

	_spray_root.visible = outdoors and ev == 'spray_cloud' and phase in ['telegraph', 'active']
	if _spray_root.visible:
		_spray_root.position = Vector3(pos2.x, gy, pos2.y)
		var spulse := 0.9 + 0.14 * sin(t * 4.0)
		_spray_cloud.scale = Vector3(spulse, 1.0, spulse)

	# Council influence border cairns (-1.0 red -> 0.0 neutral -> +1.0 black)
	var inf := 0.0
	if s.atlas is Dictionary and s.atlas.get('council') is Dictionary:
		inf = clampf(float(s.atlas.council.get('influence', 0.0)), -1.0, 1.0)
	var red_c := Color('d9503b')
	var neu_c := Color('c8c2b2')
	var blk_c := Color('2b2724')
	var target_c := red_c.lerp(neu_c, inf + 1.0) if inf < 0.0 else neu_c.lerp(blk_c, inf)
	for i in _cairns.size():
		_cairns[i].visible = outdoors
		if _cairn_mats[i].albedo_color != target_c:
			_cairn_mats[i].albedo_color = target_c
			_cairn_mats[i].emission = target_c

	# NightCycle fireflies and distant eye-glow orbs
	var ch := int(s.get('challenge')) if s.get('challenge') != null else 1
	var ni := Night.info(float(s.seconds), ch)
	var night_on := outdoors and String(ni.get('phase', 'day')) in ['dusk', 'night']
	_fireflies.visible = night_on
	_eyes.visible = night_on and float(ni.get('eye_glow', 0.0)) > 0.0
	if night_on:
		var p2: Vector2 = s.p
		var fmm := _fireflies.multimesh
		for i in fmm.instance_count:
			var a := t * 0.45 + float(i) * 1.7
			var rad := 4.0 + float(i % 5) * 2.2
			var fy := 0.65 + 0.55 * sin(t * 2.1 + float(i))
			fmm.set_instance_transform(i, Transform3D(Basis(), Vector3(p2.x + cos(a) * rad, fy, p2.y + sin(a) * rad)))
		var emm := _eyes.multimesh
		for i in emm.instance_count:
			var ea := float(i) * (TAU / float(emm.instance_count)) + 0.3
			var er := 16.0 + float(i % 2) * 5.0
			emm.set_instance_transform(i, Transform3D(Basis(), Vector3(p2.x + cos(ea) * er, 0.52, p2.y + sin(ea) * er)))
