extends Node3D
const B = preload('res://src/BiomeRegistry.gd')
const Terrain = preload('res://src/TerrainMesh.gd')
const River = preload('res://src/River.gd')

var built := false
var ground: Terrain
var _water: MeshInstance3D
var _foam: MeshInstance3D
var _pebbles: MultiMeshInstance3D
var _reeds: MultiMeshInstance3D
var _stones: MultiMeshInstance3D
var _raft: MeshInstance3D
var _water_mat: StandardMaterial3D

const RAFT_START := Vector2(84.0, 0.0)
const WATERFALL := Vector2(148.0, 0.0)

# The water is drawn where River.gd simulates it (in_water, flow), not on a separate curve.
func _channel_z(x: float) -> float:
	return River.channel_z(x)

func _ground(x: float, z: float) -> float:
	return Terrain.ground_at(B.RIVER_RECT, x, z)

func _mat(col: Color, alpha: float = 1.0, rough: float = 0.72, glow: float = 0.0) -> StandardMaterial3D:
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

# Height of the drawn ground (NAN where this view draws none).
func surface_at(x: float, z: float) -> float:
	return ground.surface_at(x, z) if ground != null else NAN

func build(land: Variant) -> void:
	for step in build_steps(land): step.call()

# Small steps for ChunkStreamer to run one per frame budget; build() runs them all at once.
func build_steps(_land: Variant) -> Array[Callable]:
	if built: return []
	built = true
	ground = Terrain.new(B.RIVER_RECT, 2.0, [77.0, 105.0, 115.0], [-29.5, 0.0, 29.5, 55.0], Color('6f7a55'), Color('9a9a6e'))
	var out: Array[Callable] = ground.steps(self, 14)
	out.append(_build_water)
	out.append(_build_props)
	return out

func _build_water() -> void:
	# River water ribbon following River.channel_z, a few centimetres above the bank ground.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := 48
	const ACROSS := 4
	const X0 := 77.0
	const X1 := 152.0
	var hw := River.half_width(false)
	for i in STEPS:
		var x0 := lerpf(X0, X1, float(i) / float(STEPS))
		var x1 := lerpf(X0, X1, float(i + 1) / float(STEPS))
		for k in ACROSS:
			var u0 := lerpf(-hw, hw, float(k) / float(ACROSS))
			var u1 := lerpf(-hw, hw, float(k + 1) / float(ACROSS))
			var p00 := _water_pt(x0, u0)
			var p01 := _water_pt(x0, u1)
			var p10 := _water_pt(x1, u0)
			var p11 := _water_pt(x1, u1)
			st.set_normal(Vector3.UP)
			st.add_vertex(p00); st.add_vertex(p10); st.add_vertex(p01)
			st.add_vertex(p01); st.add_vertex(p10); st.add_vertex(p11)
	_water_mat = _mat(Color('2d8ea8'), 0.82, 0.14)
	_water = MeshInstance3D.new()
	_water.mesh = st.commit()
	_water.material_override = _water_mat
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water)

func _water_pt(x: float, u: float) -> Vector3:
	var z := _channel_z(x) + u
	return Vector3(x, _ground(x, z) + 0.06, z)

func _build_props() -> void:
	# Waterfall foam curtain at (148, 0)
	var fbox := BoxMesh.new()
	fbox.size = Vector3(1.8, 7.5, 16.0)
	_foam = MeshInstance3D.new()
	_foam.mesh = fbox
	_foam.position = Vector3(WATERFALL.x, -3.6, _channel_z(WATERFALL.x))
	_foam.material_override = _mat(Color('e2f7ff'), 0.72, 0.35, 0.25)
	_foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_foam)

	var rng := RandomNumberGenerator.new()
	rng.seed = 9101

	# MultiMesh pebbles along banks
	var pmm := MultiMesh.new()
	pmm.transform_format = MultiMesh.TRANSFORM_3D
	pmm.instance_count = 64
	var pmesh := SphereMesh.new()
	pmesh.radius = 0.42
	pmesh.height = 0.34
	pmesh.radial_segments = 8
	pmesh.rings = 4
	pmm.mesh = pmesh
	for i in pmm.instance_count:
		var x := rng.randf_range(79.0, 146.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := _channel_z(x) + side * rng.randf_range(8.5, 18.0)
		var sc := rng.randf_range(0.6, 1.8)
		pmm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(sc, sc * 0.6, sc)), Vector3(x, _ground(x, z) + 0.05, z)))
	_pebbles = MultiMeshInstance3D.new()
	_pebbles.multimesh = pmm
	_pebbles.material_override = _mat(Color('7e796e'), 1.0, 0.85)
	add_child(_pebbles)

	# MultiMesh reeds
	var rmm := MultiMesh.new()
	rmm.transform_format = MultiMesh.TRANSFORM_3D
	rmm.instance_count = 48
	var rmesh := CylinderMesh.new()
	rmesh.top_radius = 0.04
	rmesh.bottom_radius = 0.1
	rmesh.height = 2.8
	rmesh.radial_segments = 6
	rmm.mesh = rmesh
	for i in rmm.instance_count:
		var x := rng.randf_range(79.0, 144.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := _channel_z(x) + side * rng.randf_range(7.2, 11.5)
		rmm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, _ground(x, z) + 1.3, z)))
	_reeds = MultiMeshInstance3D.new()
	_reeds.multimesh = rmm
	_reeds.material_override = _mat(Color('4d8252'), 1.0, 0.78)
	add_child(_reeds)

	# Stepping stones across mid-river
	var smm := MultiMesh.new()
	smm.transform_format = MultiMesh.TRANSFORM_3D
	smm.instance_count = 8
	var smesh := CylinderMesh.new()
	smesh.top_radius = 1.25
	smesh.bottom_radius = 1.45
	smesh.height = 0.45
	smesh.radial_segments = 10
	smm.mesh = smesh
	for i in smm.instance_count:
		var x := 96.0 + float(i) * 5.2
		var z := _channel_z(x) + sin(float(i) * 1.1) * 3.8
		smm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, _ground(x, z) + 0.06, z)))
	_stones = MultiMeshInstance3D.new()
	_stones.multimesh = smm
	_stones.material_override = _mat(Color('8f8a82'), 1.0, 0.76)
	add_child(_stones)

	# Driftwood raft mesh
	var raft_mesh := BoxMesh.new()
	raft_mesh.size = Vector3(2.8, 0.24, 1.9)
	_raft = MeshInstance3D.new()
	_raft.mesh = raft_mesh
	_raft.position = Vector3(RAFT_START.x, _ground(RAFT_START.x, _channel_z(RAFT_START.x)) + 0.12, _channel_z(RAFT_START.x))
	_raft.material_override = _mat(Color('7a5130'), 1.0, 0.88)
	add_child(_raft)

func sync(s: Variant, t: float) -> void:
	if not built or s == null or _raft == null or _water == null: return
	visible = not bool(s.inside) and not bool(s.deep) and int(s.zone) == 0
	if not visible: return
	var r_var: Variant = s.get('river')
	var raft_pos := RAFT_START
	if r_var is Dictionary and r_var.get('raft') is Vector2:
		raft_pos = r_var.raft
	_raft.position = Vector3(raft_pos.x, _ground(raft_pos.x, raft_pos.y) + 0.11 + 0.03 * sin(t * 2.4), raft_pos.y)
	_water.position.y = 0.02 * sin(t * 1.8)
	_foam.position.y = -3.6 + 0.18 * sin(t * 6.0)
