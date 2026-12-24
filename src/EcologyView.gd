extends Node3D
const Models = preload('res://src/ModelLib.gd')

var built := false
var _land: Variant = null
var _wasp: Node3D
var _wasp_wings: Array[Node3D] = []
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

	# Wasp: Blender glTF with wing-flap nodes when present.
	_wasp = Models.instantiate('wasp', 1.15)
	_wasp.name = 'Model_wasp'
	for side in ['Wing-1.0', 'Wing1.0', 'Wing-1', 'Wing1']:
		var wing := Models.find_named(_wasp, side) as Node3D
		if wing != null:
			_wasp_wings.append(_pivot_wing(wing))
	if _wasp_wings.is_empty():
		for child in _wasp.find_children('Wing*', 'MeshInstance3D', true, false):
			_wasp_wings.append(_pivot_wing(child as MeshInstance3D))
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

func _pivot_wing(wing: Node3D) -> Node3D:
	if not (wing is MeshInstance3D):
		return wing
	var mi := wing as MeshInstance3D
	var aabb := mi.get_aabb()
	var hinge := Vector3(aabb.position.x + aabb.size.x * 0.5, aabb.position.y, aabb.position.z + aabb.size.z * 0.15)
	var host := mi.get_parent()
	var pivot := Node3D.new()
	pivot.name = String(mi.name) + 'Pivot'
	pivot.position = mi.position + hinge
	host.remove_child(mi)
	mi.owner = null
	mi.position = -hinge
	pivot.add_child(mi)
	host.add_child(pivot)
	return pivot
