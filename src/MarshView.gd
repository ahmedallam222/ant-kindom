extends Node3D
const Marsh = preload('res://src/Marsh.gd')
const B = preload('res://src/BiomeRegistry.gd')
const TerrainMesh = preload('res://src/TerrainMesh.gd')
const Models = preload('res://src/ModelLib.gd')

var built := false
var _ground: TerrainMesh
var _basin: MeshInstance3D
var _vents: MultiMeshInstance3D
var _pitchers: MultiMeshInstance3D
var _bridges: MultiMeshInstance3D
var _fireflies: MultiMeshInstance3D
var _vent_mat: StandardMaterial3D

var FALLBACK_VENTS: Array[Vector2] = Marsh.GAS_VENTS
var FALLBACK_PITCHERS: Array[Vector2] = Marsh.PITCHERS
var FALLBACK_ISLANDS: Array[Vector2] = Marsh.ISLANDS

func surface_at(x: float, z: float) -> float:
	if _ground == null: return NAN
	return _ground.surface_at(x, z)

func _mat(col: Color, alpha: float = 1.0, rough: float = 0.85, glow: float = 0.0) -> StandardMaterial3D:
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

func build(_land: Variant) -> void:
	if built: return
	built = true
	_ground = TerrainMesh.new(B.rect_of('marsh'), 3.0, [], [], Color('43523a'), Color('5f6e49'))
	for fn: Callable in _ground.steps(self, 12): fn.call()

	# Muddy basin mesh (x: 115..165, z: 29.5..95)
	var bmesh := BoxMesh.new()
	bmesh.size = Vector3(50.0, 0.14, 65.5)
	_basin = MeshInstance3D.new()
	_basin.mesh = bmesh
	_basin.position = Vector3(140.0, -0.14, 62.25)
	_basin.material_override = _mat(Color('47513c'), 0.96, 0.65)
	add_child(_basin)

	# Gas vent puff orbs
	var vmm := MultiMesh.new()
	vmm.transform_format = MultiMesh.TRANSFORM_3D
	vmm.instance_count = FALLBACK_VENTS.size()
	var vmesh := SphereMesh.new()
	vmesh.radius = 1.65
	vmesh.height = 1.4
	vmesh.radial_segments = 10
	vmesh.rings = 5
	vmm.mesh = vmesh
	for i in FALLBACK_VENTS.size():
		var v: Vector2 = FALLBACK_VENTS[i]
		vmm.set_instance_transform(i, Transform3D(Basis(), Vector3(v.x, 0.55, v.y)))
	_vent_mat = _mat(Color('9ee39c'), 0.52, 0.55, 0.45)
	_vents = MultiMeshInstance3D.new()
	_vents.multimesh = vmm
	_vents.material_override = _vent_mat
	_vents.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_vents)

	# Pitcher plant cones
	var pmm := MultiMesh.new()
	pmm.transform_format = MultiMesh.TRANSFORM_3D
	pmm.instance_count = FALLBACK_PITCHERS.size()
	var pmesh := CylinderMesh.new()
	pmesh.top_radius = 1.35
	pmesh.bottom_radius = 0.45
	pmesh.height = 2.6
	pmesh.radial_segments = 12
	pmm.mesh = pmesh
	for i in FALLBACK_PITCHERS.size():
		var pt: Vector2 = FALLBACK_PITCHERS[i]
		pmm.set_instance_transform(i, Transform3D(Basis(), Vector3(pt.x, 1.15, pt.y)))
	_pitchers = MultiMeshInstance3D.new()
	_pitchers.multimesh = pmm
	_pitchers.material_override = _mat(Color('6c8f43'), 1.0, 0.62, 0.14)
	add_child(_pitchers)

	# Root bridges / dry island pads
	var rmm := MultiMesh.new()
	rmm.transform_format = MultiMesh.TRANSFORM_3D
	rmm.instance_count = FALLBACK_ISLANDS.size()
	var rmesh := CylinderMesh.new()
	rmesh.top_radius = 3.2
	rmesh.bottom_radius = 3.6
	rmesh.height = 0.4
	rmesh.radial_segments = 12
	rmm.mesh = rmesh
	for i in FALLBACK_ISLANDS.size():
		var isl: Vector2 = FALLBACK_ISLANDS[i]
		rmm.set_instance_transform(i, Transform3D(Basis(), Vector3(isl.x, 0.04, isl.y)))
	_bridges = MultiMeshInstance3D.new()
	_bridges.multimesh = rmm
	_bridges.material_override = _mat(Color('6e563a'), 1.0, 0.9)
	add_child(_bridges)

	# Glowing firefly motes
	var fmm := MultiMesh.new()
	fmm.transform_format = MultiMesh.TRANSFORM_3D
	fmm.instance_count = 18
	var fmesh := SphereMesh.new()
	fmesh.radius = 0.14
	fmesh.height = 0.28
	fmesh.radial_segments = 6
	fmesh.rings = 3
	fmm.mesh = fmesh
	_fireflies = MultiMeshInstance3D.new()
	_fireflies.multimesh = fmm
	_fireflies.material_override = _mat(Color('d8ff6e'), 0.9, 0.3, 1.9)
	_fireflies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fireflies)
	var marsh_props := [
		['fallen_leaf', Vector2(128.0, 48.0)],
		['snail', Vector2(136.0, 58.0)],
		['pill_bug', Vector2(148.0, 52.0)],
		['caterpillar', Vector2(122.0, 70.0)],
		['mossy_rock', Vector2(154.0, 66.0)],
	]
	for row in marsh_props:
		var prop: Node3D = Models.instantiate(String(row[0]), 1.3)
		var q: Vector2 = row[1]
		var y := surface_at(q.x, q.y)
		prop.position = Vector3(q.x, 0.04 if is_nan(y) else y, q.y)
		add_child(prop)

func sync(s: Variant, t: float) -> void:
	if not built or s == null: return
	visible = not bool(s.inside) and not bool(s.deep) and int(s.zone) == 0
	if not visible: return
	var pulse := 0.32 + 0.3 * absf(sin(t * 1.4))
	_vent_mat.albedo_color.a = pulse
	var fmm := _fireflies.multimesh
	for i in fmm.instance_count:
		var a := t * 0.6 + float(i) * 1.3
		var x := 124.0 + float(i % 6) * 6.0 + cos(a) * 1.8
		var z := 40.0 + float(i / 6) * 18.0 + sin(a * 0.8) * 1.8
		var y := 0.85 + 0.45 * sin(t * 2.2 + float(i))
		fmm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, y, z)))
