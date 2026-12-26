extends Node3D
# View-only posing for ambient ecosystem creatures and event beacons.
const Eco = preload('res://src/Ecosystem.gd')
const Wx = preload('res://src/WorldEvents.gd')
const Models = preload('res://src/ModelLib.gd')
const Look = preload('res://src/MacroLook.gd')
const Night = preload('res://src/NightCycle.gd')
var built := false
var _land: Variant = null
var _nodes: Dictionary = {}
var _trails: MultiMeshInstance3D
var _picnic: MeshInstance3D
var _beacon: MeshInstance3D
var _bird: MeshInstance3D
var _dust: MeshInstance3D
var _beacon_mat: StandardMaterial3D = null
var _bird_mat: StandardMaterial3D = null

func _ground(q: Vector2) -> Vector3:
	if _land != null and _land.has_method('xyz'):
		return _land.call('xyz', q, 0.02)
	return Vector3(q.x, 0.02, q.y)

func _studio_scale(kind: String) -> float:
	if kind == 'snail':
		return 0.9
	if kind == 'wasp':
		return 0.8
	if kind in ['pill_bug', 'ladybug', 'caterpillar', 'jumping_spider']:
		return 0.85
	return 0.0

func _mat(col: Color, alpha: float = 1.0, glow: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = 0.45
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m

func build(land: Variant) -> void:
	if built:
		return
	built = true
	_land = land
	var blob := Eco.make()
	for b in blob.bugs:
		var kind := String(b.kind)
		var node: Node3D
		if kind == 'earthworm':
			node = Node3D.new()
			var mi := MeshInstance3D.new()
			var cap := CapsuleMesh.new()
			cap.radius = 0.07
			cap.height = 0.42
			mi.mesh = cap
			mi.material_override = _mat(Color('c47a62'))
			mi.rotation_degrees.x = 90.0
			node.add_child(mi)
		elif kind == 'firefly':
			node = Node3D.new()
			var mi2 := MeshInstance3D.new()
			var sph := SphereMesh.new()
			sph.radius = 0.06
			sph.height = 0.12
			mi2.mesh = sph
			mi2.material_override = _mat(Color('d8ff7a'), 0.9, 1.4)
			node.add_child(mi2)
		else:
			node = Models.instantiate(kind, _studio_scale(kind))
		node.name = 'Eco_' + String(b.id)
		add_child(node)
		_nodes[String(b.id)] = node
	var tmm := MultiMesh.new()
	tmm.transform_format = MultiMesh.TRANSFORM_3D
	tmm.instance_count = 24
	var disc := CylinderMesh.new()
	disc.top_radius = 0.08
	disc.bottom_radius = 0.1
	disc.height = 0.02
	tmm.mesh = disc
	_trails = MultiMeshInstance3D.new()
	_trails.multimesh = tmm
	_trails.material_override = _mat(Color('cdd8cf'), 0.22, 0.05)
	_trails.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_trails)
	_picnic = MeshInstance3D.new()
	var treat := SphereMesh.new()
	treat.radius = 0.22
	treat.height = 0.16
	_picnic.mesh = treat
	_picnic.material_override = _mat(Color('dcc084'), 1.0, 0.10)
	add_child(_picnic)
	_beacon = MeshInstance3D.new()
	var beam := CylinderMesh.new()
	beam.top_radius = 0.04
	beam.bottom_radius = 0.06
	beam.height = 4.2
	_beacon.mesh = beam
	_beacon_mat = _mat(Color('ffe08a'), 0.15, 0.25)
	_beacon.material_override = _beacon_mat
	_beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beacon)
	_dust = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 1.46
	ring.outer_radius = 1.58
	_dust.mesh = ring
	_dust.material_override = _mat(Color('cbb48a'), 0.22)
	add_child(_dust)
	_bird = MeshInstance3D.new()
	var shadow_quad := QuadMesh.new()
	shadow_quad.size = Vector2(5.0, 5.0)
	shadow_quad.orientation = QuadMesh.FACE_Y
	_bird.mesh = shadow_quad
	var shadow_gradient := Gradient.new()
	shadow_gradient.offsets = PackedFloat32Array([0.0, 0.55, 0.78, 0.92, 1.0])
	shadow_gradient.colors = PackedColorArray([
		Color(0.07, 0.09, 0.08, 0.30),
		Color(0.07, 0.09, 0.08, 0.20),
		Color(0.07, 0.09, 0.08, 0.10),
		Color(0.07, 0.09, 0.08, 0.05),
		Color(0.07, 0.09, 0.08, 0.0)
	])
	var shadow_texture := GradientTexture2D.new()
	shadow_texture.gradient = shadow_gradient
	shadow_texture.fill = GradientTexture2D.FILL_RADIAL
	shadow_texture.fill_from = Vector2(0.5, 0.5)
	shadow_texture.fill_to = Vector2(1.0, 0.5)
	shadow_texture.width = 64
	shadow_texture.height = 64
	_bird_mat = StandardMaterial3D.new()
	_bird_mat.albedo_texture = shadow_texture
	_bird_mat.albedo_color = Color(0.055, 0.075, 0.065, 1.0)
	_bird_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_bird_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bird_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_bird_mat.disable_receive_shadows = true
	_bird_mat.render_priority = 2
	_bird.material_override = _bird_mat
	_bird.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bird)


func sync(s: Variant, preview: float) -> void:
	if not built or s == null:
		return
	visible = int(s.zone) == 0 and not bool(s.deep) and not bool(s.inside)
	if not visible:
		return
	var d: Dictionary = s.ecosystem if s.get('ecosystem') is Dictionary else Eco.make()
	Eco.ensure(d)
	var origin: Vector2 = s.p if s.get('p') is Vector2 else Vector2.ZERO
	var fx := int(s.fx) if s.get('fx') != null else 1
	if fx < 0:
		fx = 0 if bool(s.get('low_fx')) else 1
	var cull := float(Look.preset(fx).actor_cull) + 8.0
	var trail_i := 0
	for b in d.bugs:
		if not b is Dictionary:
			continue
		var id := String(b.id)
		if not _nodes.has(id):
			continue
		var node: Node3D = _nodes[id]
		var q := Eco.pos_of(b)
		var alive := bool(b.get('alive', true))
		node.visible = alive and origin.distance_to(q) <= cull
		if not node.visible:
			continue
		node.position = _ground(q)
		node.rotation.y = float(b.get('yaw', 0.0))
		var st := String(b.state)
		var kind := String(b.kind)
		var base := _studio_scale(kind)
		if kind == 'pill_bug':
			node.scale = Vector3.ONE * base * (0.62 if st == 'curl' else 1.0)
			node.rotation.x = 0.8 if st == 'curl' else 0.0
		elif kind == 'snail':
			node.scale = Vector3(base, base * (0.55 if st == 'shell' else 1.0), base)
			if st == 'crawl' and trail_i < 24 and _trails.multimesh != null:
				_trails.multimesh.set_instance_transform(trail_i, Transform3D(Basis.IDENTITY, _ground(q) + Vector3(0, 0.01, 0)))
				trail_i += 1
		elif kind == 'ladybug' and st == 'flutter':
			node.scale = Vector3.ONE * base
			node.position.y += 0.18 + 0.08 * sin(preview * 14.0)
		elif kind == 'jumping_spider' and st == 'crouch_telegraph':
			node.scale = Vector3(base * 1.15, base * 0.7, base * 1.15)
		elif kind == 'caterpillar':
			node.scale = Vector3.ONE * base
			node.position.y += 0.04 * sin(preview * 6.0 + q.x)
		elif kind == 'firefly':
			node.position.y += 0.45 + 0.12 * sin(preview * 3.0 + q.y)
		elif base > 0.0:
			node.scale = Vector3.ONE * base
	if _trails.multimesh != null:
		_trails.multimesh.visible_instance_count = trail_i
	var wx: Dictionary = s.world_events if s.get('world_events') is Dictionary else Wx.make()
	Wx.ensure(wx)
	var picnic: bool = bool(wx.get('picnic_on', false))
	var pq := Vector2(float(wx.picnic_x), float(wx.picnic_z))
	var beacon_dist: float = origin.distance_to(pq)
	var beacon_far: float = smoothstep(6.0, 12.0, beacon_dist)
	_picnic.visible = picnic
	_beacon.visible = picnic and beacon_far > 0.02
	_dust.visible = picnic
	if _beacon_mat != null:
		_beacon_mat.albedo_color.a = 0.15 * beacon_far
		_beacon_mat.emission_energy_multiplier = 0.25 * beacon_far
	if picnic:
		_picnic.position = _ground(pq) + Vector3(0, 0.08, 0)
		_beacon.position = _ground(pq) + Vector3(0, 2.2, 0)
		_dust.position = _ground(pq) + Vector3(0, 0.05, 0)
		_dust.scale = Vector3.ONE * (1.0 + 0.10 * sin(preview * 5.0))
	_bird.visible = bool(wx.get('bird_on', false))
	if _bird.visible:
		var bq := Vector2(float(wx.bird_x), float(wx.bird_z))
		_bird.position = _ground(bq) + Vector3(0, 0.06, 0)
		_bird.scale = Vector3(1.0 + 0.08 * sin(preview * 8.0), 1.0, 0.85 * (1.0 + 0.08 * sin(preview * 8.0)))
		_bird.rotation = Vector3.ZERO