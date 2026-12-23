extends Node3D
# View-only meshes for jumping spider, rhino beetle, aphid herds, red patrol, spoils, fireflies, and hit juice.
const Night = preload('res://src/NightCycle.gd')
const Look = preload('res://src/MacroLook.gd')
var built := false
var _land: Variant = null
var _spider: Node3D
var _rhino: Node3D
var _herds: Array[Node3D] = []
var _reds: MultiMeshInstance3D
var _spoils: MeshInstance3D
var _loot: MeshInstance3D
var _flies: MultiMeshInstance3D
var _juice: MeshInstance3D
var _juice_t := 0.0

func _mat(col: Color, alpha: float = 1.0, rough: float = 0.6, glow: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m

func _ground_y(q: Vector2, h: float) -> float:
	if _land != null and _land.has_method('xyz'):
		return float(_land.call('xyz', q, h).y)
	return h

func build(land: Variant) -> void:
	if built:
		return
	built = true
	_land = land
	_spider = _make_spider()
	add_child(_spider)
	_rhino = _make_rhino()
	add_child(_rhino)
	for i in 3:
		var plant := _make_herd()
		_herds.append(plant)
		add_child(plant)
	var rmm := MultiMesh.new()
	rmm.transform_format = MultiMesh.TRANSFORM_3D
	rmm.instance_count = 8
	var rmesh := SphereMesh.new()
	rmesh.radius = 0.15
	rmesh.height = 0.2
	rmm.mesh = rmesh
	_reds = MultiMeshInstance3D.new()
	_reds.multimesh = rmm
	_reds.material_override = _mat(Color('b4332a'), 1.0, 0.55)
	add_child(_reds)
	_spoils = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.28
	sm.height = 0.22
	_spoils.mesh = sm
	_spoils.material_override = _mat(Color('f0c14a'), 1.0, 0.35, 0.4)
	_spoils.visible = false
	add_child(_spoils)
	_loot = MeshInstance3D.new()
	var lm := SphereMesh.new()
	lm.radius = 0.2
	lm.height = 0.16
	_loot.mesh = lm
	_loot.material_override = _mat(Color('dce9ff'), 0.9, 0.25, 0.55)
	_loot.visible = false
	add_child(_loot)
	var fmm := MultiMesh.new()
	fmm.transform_format = MultiMesh.TRANSFORM_3D
	fmm.instance_count = 18
	var fmesh := SphereMesh.new()
	fmesh.radius = 0.07
	fmesh.height = 0.1
	fmm.mesh = fmesh
	_flies = MultiMeshInstance3D.new()
	_flies.multimesh = fmm
	_flies.material_override = _mat(Color('d8ff7a'), 0.9, 0.2, 1.6)
	_flies.visible = false
	add_child(_flies)
	_juice = MeshInstance3D.new()
	var jm := SphereMesh.new()
	jm.radius = 0.22
	jm.height = 0.12
	_juice.mesh = jm
	_juice.material_override = _mat(Color('fff1b0'), 0.45, 0.2, 1.2)
	_juice.visible = false
	add_child(_juice)

func _make_spider() -> Node3D:
	var n := Node3D.new()
	var abdomen := SphereMesh.new()
	abdomen.radius = 0.38
	abdomen.height = 0.5
	var am := MeshInstance3D.new()
	am.mesh = abdomen
	am.scale = Vector3(1.05, 0.72, 1.25)
	am.material_override = _mat(Color('3a2a22'), 1.0, 0.48, 0.08)
	n.add_child(am)
	var head := SphereMesh.new()
	head.radius = 0.22
	head.height = 0.28
	var hm := MeshInstance3D.new()
	hm.mesh = head
	hm.position = Vector3(0, 0.08, -0.38)
	hm.material_override = _mat(Color('1c1410'), 1.0, 0.4)
	n.add_child(hm)
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.07
		em.height = 0.1
		eye.mesh = em
		eye.position = Vector3(side * 0.1, 0.16, -0.5)
		eye.material_override = _mat(Color('7dffb0'), 1.0, 0.2, 0.9)
		n.add_child(eye)
		for i in 4:
			var leg := MeshInstance3D.new()
			var lm := CylinderMesh.new()
			lm.top_radius = 0.025
			lm.bottom_radius = 0.03
			lm.height = 0.55
			leg.mesh = lm
			leg.position = Vector3(side * 0.32, -0.05, -0.2 + float(i) * 0.14)
			leg.rotation_degrees = Vector3(0, 0, side * 55.0)
			leg.material_override = _mat(Color('2a211c'), 1.0, 0.6)
			n.add_child(leg)
	return n

func _make_rhino() -> Node3D:
	var n := Node3D.new()
	var body := SphereMesh.new()
	body.radius = 0.62
	body.height = 0.7
	var bm := MeshInstance3D.new()
	bm.mesh = body
	bm.scale = Vector3(1.15, 0.7, 1.45)
	bm.material_override = _mat(Color('4a2c16'), 1.0, 0.38, 0.05)
	n.add_child(bm)
	var horn := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.04
	hm.bottom_radius = 0.12
	hm.height = 0.85
	horn.mesh = hm
	horn.position = Vector3(0, 0.28, -0.72)
	horn.rotation_degrees = Vector3(58, 0, 0)
	horn.material_override = _mat(Color('2a1a10'), 1.0, 0.32)
	n.add_child(horn)
	var plate := MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radius = 0.34
	pm.height = 0.28
	plate.mesh = pm
	plate.position = Vector3(0, 0.22, -0.28)
	plate.material_override = _mat(Color('6a3e1c'), 1.0, 0.42)
	n.add_child(plate)
	return n

func _make_herd() -> Node3D:
	var n := Node3D.new()
	var stem := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.06
	sm.bottom_radius = 0.09
	sm.height = 0.7
	stem.mesh = sm
	stem.position = Vector3(0, 0.35, 0)
	stem.material_override = _mat(Color('3f7a38'), 1.0, 0.7)
	n.add_child(stem)
	var leaf := MeshInstance3D.new()
	var lm := SphereMesh.new()
	lm.radius = 0.42
	lm.height = 0.12
	leaf.mesh = lm
	leaf.position = Vector3(0.1, 0.62, 0)
	leaf.material_override = _mat(Color('6db34a'), 1.0, 0.55)
	n.add_child(leaf)
	for i in 5:
		var aphid := MeshInstance3D.new()
		var am := SphereMesh.new()
		am.radius = 0.07
		am.height = 0.09
		aphid.mesh = am
		aphid.position = Vector3(-0.16 + float(i) * 0.08, 0.7, 0.05 * float(i % 2))
		aphid.material_override = _mat(Color('c6e27a'), 1.0, 0.45, 0.15)
		n.add_child(aphid)
	return n

func sync(s: Variant, t: float) -> void:
	if not built or s == null:
		return
	var outdoors := not bool(s.inside) and not bool(s.deep) and int(s.zone) == 0
	var e_var: Variant = s.get('ecology')
	if not outdoors or not (e_var is Dictionary):
		_spider.visible = false
		_rhino.visible = false
		_reds.visible = false
		_spoils.visible = false
		_loot.visible = false
		_flies.visible = false
		_juice.visible = false
		for h in _herds:
			h.visible = false
		return
	var e: Dictionary = e_var
	var origin: Vector2 = s.p if s.get('p') is Vector2 else Vector2.ZERO
	var fx := int(s.fx) if s.get('fx') != null else 1
	if fx < 0:
		fx = 0 if bool(s.get('low_fx')) else 1
	var pset := Look.preset(fx)
	var cull2 := float(pset.actor_cull) * float(pset.actor_cull)
	var js_on := bool(e.get('js_active', false))
	var jx := float(e.get('js_x', 0.0))
	var jz := float(e.get('js_z', 0.0))
	_spider.visible = js_on and origin.distance_squared_to(Vector2(jx, jz)) <= cull2
	if _spider.visible:
		var crouch := String(e.get('js_state', '')) == 'crouch_telegraph'
		_spider.position = Vector3(jx, _ground_y(Vector2(jx, jz), 0.12) + (0.02 if crouch else 0.1 + 0.04 * sin(t * 8.0)), jz)
		_spider.scale = Vector3(1.15, 0.62, 1.15) if crouch else Vector3.ONE
	var rx := float(e.get('rh_x', 18.0))
	var rz := float(e.get('rh_z', 52.0))
	_rhino.visible = origin.distance_squared_to(Vector2(rx, rz)) <= cull2
	if _rhino.visible:
		_rhino.position = Vector3(rx, _ground_y(Vector2(rx, rz), 0.18), rz)
	var charging := String(e.get('rh_state', '')) in ['telegraph', 'charge']
	_rhino.rotation_degrees.x = 12.0 if charging else 0.0
	var herds = e.get('herds', [])
	for i in _herds.size():
		_herds[i].visible = herds is Array and i < herds.size()
		if _herds[i].visible:
			var h: Dictionary = herds[i]
			var hx := float(h.get('x', 0.0))
			var hz := float(h.get('z', 0.0))
			_herds[i].visible = origin.distance_squared_to(Vector2(hx, hz)) <= cull2
			if not _herds[i].visible:
				continue
			_herds[i].position = Vector3(hx, _ground_y(Vector2(hx, hz), 0.0), hz)
			var shown := clampi(int(h.get('count', 0)), 0, 5)
			for c in range(2, _herds[i].get_child_count()):
				_herds[i].get_child(c).visible = (c - 2) < shown
	var redx := float(e.get('red_x', 24.0))
	var redz := float(e.get('red_z', -12.0))
	_reds.visible = origin.distance_squared_to(Vector2(redx, redz)) <= cull2
	if _reds.visible:
		var ry := _ground_y(Vector2(redx, redz), 0.12)
		for i in _reds.multimesh.instance_count:
			var ox := float(i % 4 - 2) * 0.42
			var oz := float(i / 4 - 1) * 0.42
			_reds.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(redx + ox, ry, redz + oz)))
	_spoils.visible = bool(e.get('spoils', false))
	if _spoils.visible:
		var sx := float(e.get('spoils_x', 0.0))
		var sz := float(e.get('spoils_z', 0.0))
		_spoils.position = Vector3(sx, _ground_y(Vector2(sx, sz), 0.2), sz)
	_loot.visible = bool(e.get('js_loot', false))
	if _loot.visible:
		var lx := float(e.get('js_loot_x', 0.0))
		var lz := float(e.get('js_loot_z', 0.0))
		_loot.position = Vector3(lx, _ground_y(Vector2(lx, lz), 0.18), lz)
	var ni: Dictionary = Night.info(float(s.seconds), int(s.challenge))
	var fly_n := int(pset.firefly_count)
	_flies.visible = bool(ni.get('firefly', false)) and fly_n > 0
	if _flies.multimesh != null:
		_flies.multimesh.visible_instance_count = fly_n if _flies.visible else 0
	if _flies.visible:
		for i in fly_n:
			var ffx := 120.0 + sin(t * 0.7 + float(i)) * 18.0
			var fz := 48.0 + cos(t * 0.55 + float(i) * 0.6) * 16.0
			var fy := _ground_y(Vector2(ffx, fz), 0.8) + 0.6 + 0.25 * sin(t * 2.0 + float(i))
			_flies.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(ffx, fy, fz)))
	var squad = s.get('squad')
	if squad is Dictionary and String(squad.get('juice', '')) != '' and float(squad.get('hitstop', 0.0)) > 0.0:
		_juice.visible = true
		_juice.position = Vector3(s.p.x, _ground_y(s.p, 0.3), s.p.y)
		_juice_t = 0.12
	elif _juice_t > 0.0:
		_juice_t -= 0.016
		_juice.visible = _juice_t > 0.0
	else:
		_juice.visible = false
