extends Node3D
const B = preload('res://src/BiomeRegistry.gd')
const TerrainMesh = preload('res://src/TerrainMesh.gd')
const Look = preload('res://src/MacroLook.gd')

var built := false
var _ground: TerrainMesh
var _water: MeshInstance3D
var _foam: MeshInstance3D
var _pebbles: MultiMeshInstance3D
var _reeds: MultiMeshInstance3D
var _stones: MultiMeshInstance3D
var _raft: MeshInstance3D
var _water_mat: StandardMaterial3D

const RAFT_START := Vector2(84.0, 0.0)
const WATERFALL := Vector2(148.0, 0.0)

func surface_at(x: float, z: float) -> float:
	if _ground == null: return NAN
	return _ground.surface_at(x, z)

func _channel_z(x: float) -> float:
	return sin(x * 0.055) * 8.0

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

func build(_land: Variant) -> void:
	if built: return
	built = true
	_ground = TerrainMesh.new(B.rect_of('river'), 3.0, [], [], Color('597a54'), Color('858074'))
	for fn: Callable in _ground.steps(self, 12): fn.call()

	# River water ribbon ArrayMesh following sin(x*0.055)*8.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := 32
	const X0 := 77.0
	const X1 := 152.0
	const HW := 8.5
	for i in STEPS:
		var t0 := float(i) / float(STEPS)
		var t1 := float(i + 1) / float(STEPS)
		var x0 := lerpf(X0, X1, t0)
		var x1 := lerpf(X0, X1, t1)
		var z0 := _channel_z(x0)
		var z1 := _channel_z(x1)
		var p00 := Vector3(x0, -0.04, z0 - HW)
		var p01 := Vector3(x0, -0.04, z0 + HW)
		var p10 := Vector3(x1, -0.04, z1 - HW)
		var p11 := Vector3(x1, -0.04, z1 + HW)
		st.set_normal(Vector3.UP)
		st.add_vertex(p00); st.add_vertex(p10); st.add_vertex(p01)
		st.add_vertex(p01); st.add_vertex(p10); st.add_vertex(p11)
	_water_mat = _mat(Color('2d8ea8'), 0.82, 0.14)
	_water = MeshInstance3D.new()
	_water.mesh = st.commit()
	_water.material_override = Look.water_material()
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water)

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
		pmm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(sc, sc * 0.6, sc)), Vector3(x, 0.05, z)))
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
		rmm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, 1.3, z)))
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
		smm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, 0.06, z)))
	_stones = MultiMeshInstance3D.new()
	_stones.multimesh = smm
	_stones.material_override = _mat(Color('8f8a82'), 1.0, 0.76)
	add_child(_stones)

	# Driftwood raft mesh
	var raft_mesh := BoxMesh.new()
	raft_mesh.size = Vector3(2.8, 0.24, 1.9)
	_raft = MeshInstance3D.new()
	_raft.mesh = raft_mesh
	_raft.position = Vector3(RAFT_START.x, 0.12, _channel_z(RAFT_START.x))
	_raft.material_override = _mat(Color('7a5130'), 1.0, 0.88)
	add_child(_raft)

func sync(s: Variant, t: float) -> void:
	if not built or s == null: return
	visible = not bool(s.inside) and not bool(s.deep) and int(s.zone) == 0
	if not visible: return
	var r_var: Variant = s.get('river')
	var raft_pos := RAFT_START
	if r_var is Dictionary:
		raft_pos = Vector2(float(r_var.get('raft_x', RAFT_START.x)), float(r_var.get('raft_z', RAFT_START.y)))
	_raft.position = Vector3(raft_pos.x, 0.11 + 0.03 * sin(t * 2.4), raft_pos.y)
	_water.position.y = 0.025 * sin(t * 1.8)
	_foam.position.y = -3.6 + 0.18 * sin(t * 6.0)
