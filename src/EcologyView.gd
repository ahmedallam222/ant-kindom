extends Node3D

var built := false
var _land: Variant = null
var _wasp: Node3D
var _wasp_wings: Array[MeshInstance3D] = []
var _centipede: Node3D
var _army: MultiMeshInstance3D

func _mat(col: Color, alpha: float = 1.0, rough: float = 0.65, glow: float = 0.0) -> StandardMaterial3D:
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
	if built: return
	built = true
	_land = land

	# Wasp: flying yellow-black striped body + animated wing flaps
	_wasp = Node3D.new()
	var body := SphereMesh.new()
	body.radius = 0.34
	body.height = 0.62
	var bm := MeshInstance3D.new()
	bm.mesh = body
	bm.scale = Vector3(0.85, 0.78, 1.8)
	bm.material_override = _mat(Color('f0b828'), 1.0, 0.42, 0.12)
	_wasp.add_child(bm)
	var stripe := CylinderMesh.new()
	stripe.top_radius = 0.28
	stripe.bottom_radius = 0.28
	stripe.height = 0.18
	var sm := MeshInstance3D.new()
	sm.mesh = stripe
	sm.rotation_degrees = Vector3(90, 0, 0)
	sm.position = Vector3(0, 0, 0.12)
	sm.material_override = _mat(Color('241d15'), 1.0, 0.5)
	_wasp.add_child(sm)
	var wmesh := BoxMesh.new()
	wmesh.size = Vector3(0.88, 0.03, 0.28)
	var wmat := _mat(Color('eef8ff'), 0.62, 0.25)
	for side in [-1.0, 1.0]:
		var wing := MeshInstance3D.new()
		wing.mesh = wmesh
		wing.material_override = wmat
		wing.position = Vector3(side * 0.46, 0.2, 0.0)
		wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_wasp.add_child(wing)
		_wasp_wings.append(wing)
	add_child(_wasp)

	# Centipede: dark amber segmented body
	_centipede = Node3D.new()
	var seg := SphereMesh.new()
	seg.radius = 0.24
	seg.height = 0.32
	var cmat := _mat(Color('7a361a'), 1.0, 0.55, 0.15)
	for i in 6:
		var mi := MeshInstance3D.new()
		mi.mesh = seg
		mi.position = Vector3(0, 0.18, float(i) * 0.34)
		mi.material_override = cmat
		_centipede.add_child(mi)
	_centipede.visible = false
	add_child(_centipede)

	# Army ants: 16 ants streaming in a wave
	var amm := MultiMesh.new()
	amm.transform_format = MultiMesh.TRANSFORM_3D
	amm.instance_count = 16
	var amesh := SphereMesh.new()
	amesh.radius = 0.16
	amesh.height = 0.22
	amesh.radial_segments = 6
	amesh.rings = 3
	amm.mesh = amesh
	_army = MultiMeshInstance3D.new()
	_army.multimesh = amm
	_army.material_override = _mat(Color('422019'), 1.0, 0.72)
	_army.visible = false
	add_child(_army)

func sync(s: Variant, t: float) -> void:
	if not built or s == null: return
	var outdoors := not bool(s.inside) and not bool(s.deep) and int(s.zone) == 0
	var e_var: Variant = s.get('ecology')
	if not outdoors or not (e_var is Dictionary):
		_wasp.visible = false
		_centipede.visible = false
		_army.visible = false
		return
	var e: Dictionary = e_var
	var wx := float(e.get('wasp_x', 0.0))
	var wz := float(e.get('wasp_z', 0.0))
	_wasp.visible = true
	_wasp.position = Vector3(wx, _ground_y(Vector2(wx, wz), 2.2) + 0.18 * sin(t * 4.5), wz)
	var flap := sin(t * 38.0) * 0.45
	if _wasp_wings.size() == 2:
		_wasp_wings[0].rotation.z = flap
		_wasp_wings[1].rotation.z = -flap

	var cent_on := bool(e.get('centipede_active', false))
	_centipede.visible = cent_on
	if cent_on:
		var cx := float(e.get('centipede_x', 0.0))
		var cz := float(e.get('centipede_z', 0.0))
		_centipede.position = Vector3(cx, _ground_y(Vector2(cx, cz), 0.05), cz)
		for i in _centipede.get_child_count():
			var node: Node3D = _centipede.get_child(i)
			node.position.x = sin(t * 6.0 + float(i) * 0.75) * 0.16

	var army_on := bool(e.get('army_active', false))
	_army.visible = army_on
	if army_on:
		var ax := float(e.get('army_x', 0.0))
		var az := float(e.get('army_z', 0.0))
		var ay := _ground_y(Vector2(ax, az), 0.14)
		var amm := _army.multimesh
		for i in amm.instance_count:
			var ox := float(i % 4 - 2) * 0.55 + sin(t * 3.0 + float(i)) * 0.2
			var oz := float(i / 4 - 2) * 0.55 + cos(t * 2.5 + float(i)) * 0.2
			amm.set_instance_transform(i, Transform3D(Basis(), Vector3(ax + ox, ay, az + oz)))
