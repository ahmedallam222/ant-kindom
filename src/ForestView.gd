extends Node3D
const Night = preload('res://src/NightCycle.gd')
const B = preload('res://src/BiomeRegistry.gd')
const Terrain = preload('res://src/TerrainMesh.gd')
const Look = preload('res://src/MacroLook.gd')
const Models = preload('res://src/ModelLib.gd')

var built := false
var ground: Terrain
var _trunks: MultiMeshInstance3D
var _bridge: MeshInstance3D
var _mushrooms: MultiMeshInstance3D
var _mush_mat: StandardMaterial3D
var _mush_clusters: Array[Node3D] = []
var _mush_night := -1
var _resin: MultiMeshInstance3D
var _wolf: Node3D
var _trunk_pts: Array[Vector3] = []

func _mat(col: Color, alpha: float = 1.0, rough: float = 0.78, glow: float = 0.0) -> StandardMaterial3D:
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

func _ground(x: float, z: float) -> float:
	return Terrain.ground_at(B.FOREST_RECT, x, z)

# Height of the drawn ground (NAN where this view draws none).
func surface_at(x: float, z: float) -> float:
	return ground.surface_at(x, z) if ground != null else NAN

func build(land: Variant) -> void:
	for step in build_steps(land): step.call()

# Small steps for ChunkStreamer to run within a frame budget; build() runs them all at once.
func build_steps(_land: Variant) -> Array[Callable]:
	if built: return []
	built = true
	# Moss floor from the shared BiomeRegistry.height. Before, the forest had no ground of its own:
	# the ant walked at moss height under the wilds hills or over empty space past z = -67.
	ground = Terrain.new(B.FOREST_RECT, 2.0, [-105.0, -35.5, 0.0, 36.0], [-97.5, -67.0, -65.0, -55.0], Color('3f5a33'), Color('6f8a4a'))
	var out: Array[Callable] = ground.steps(self, 4)
	out.append(_build_props)
	for i in 5:
		out.append(_build_mushroom.bind(i))
	for i in 4:
		out.append(_build_glb_extra.bind(i))
	return out

func _build_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6311

	# MultiMesh towering mossy root trunks
	var tmm := MultiMesh.new()
	tmm.transform_format = MultiMesh.TRANSFORM_3D
	tmm.use_custom_data = true
	tmm.instance_count = 36
	var tmesh := CylinderMesh.new()
	tmesh.top_radius = 1.3
	tmesh.bottom_radius = 2.6
	tmesh.height = 14.0
	tmesh.radial_segments = 10
	tmm.mesh = tmesh
	_trunk_pts.clear()
	for i in tmm.instance_count:
		var x := rng.randf_range(-108.0, 72.0)
		var z := rng.randf_range(-98.0, -34.0)
		var sc := rng.randf_range(0.75, 1.45)
		var yaw := rng.randf_range(-PI, PI)
		tmm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(sc, sc, sc)), Vector3(x, _ground(x, z) + 6.2 * sc, z)))
		tmm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
		_trunk_pts.append(Vector3(x, 2.4 * sc, z))
	_trunks = MultiMeshInstance3D.new()
	_trunks.multimesh = tmm
	_trunks.material_override = Look.pbr_material('bark')
	add_child(_trunks)

	# Fallen-log canopy bridge
	var bmesh := CylinderMesh.new()
	bmesh.top_radius = 1.8
	bmesh.bottom_radius = 2.0
	bmesh.height = 34.0
	bmesh.radial_segments = 12
	_bridge = MeshInstance3D.new()
	_bridge.mesh = bmesh
	_bridge.position = Vector3(-16.0, _ground(-16.0, -62.0) + 1.2, -62.0)
	_bridge.rotation_degrees = Vector3(0, 0, 90)
	_bridge.material_override = Look.pbr_material('wood')
	add_child(_bridge)

	# Glowing night mushrooms
	var mmm := MultiMesh.new()
	mmm.transform_format = MultiMesh.TRANSFORM_3D
	mmm.instance_count = 28
	var mmesh := CylinderMesh.new()
	mmesh.top_radius = 0.85
	mmesh.bottom_radius = 0.28
	mmesh.height = 0.72
	mmesh.radial_segments = 10
	mmm.mesh = mmesh
	for i in mmm.instance_count:
		var x := rng.randf_range(-95.0, 65.0)
		var z := rng.randf_range(-90.0, -36.0)
		mmm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, _ground(x, z) + 0.36, z)))
	_mush_mat = _mat(Color('68ffd0'), 1.0, 0.42, 0.25)
	_mushrooms = MultiMeshInstance3D.new()
	_mushrooms.multimesh = mmm
	_mushrooms.material_override = _mush_mat
	_mushrooms.visible = false
	add_child(_mushrooms)

	# Amber resin drops
	var rmm := MultiMesh.new()
	rmm.transform_format = MultiMesh.TRANSFORM_3D
	rmm.instance_count = 16
	var rmesh := SphereMesh.new()
	rmesh.radius = 0.38
	rmesh.height = 0.56
	rmesh.radial_segments = 8
	rmesh.rings = 4
	rmm.mesh = rmesh
	for i in rmm.instance_count:
		var x := rng.randf_range(-85.0, 58.0)
		var z := rng.randf_range(-84.0, -38.0)
		rmm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, _ground(x, z) + 0.28, z)))
	_resin = MultiMeshInstance3D.new()
	_resin.multimesh = rmm
	_resin.material_override = _mat(Color('ffb83b'), 0.9, 0.22, 0.35)
	add_child(_resin)

	# Wolf spider night hunter mesh
	_wolf = Node3D.new()
	var wbody := SphereMesh.new()
	wbody.radius = 0.95
	wbody.height = 1.0
	var bmi := MeshInstance3D.new()
	bmi.mesh = wbody
	bmi.scale = Vector3(1.1, 0.72, 1.45)
	bmi.material_override = _mat(Color('2b2320'), 1.0, 0.65)
	_wolf.add_child(bmi)
	var eye := SphereMesh.new()
	eye.radius = 0.14
	eye.height = 0.28
	for side in [-1.0, 1.0]:
		var emi := MeshInstance3D.new()
		emi.mesh = eye
		emi.position = Vector3(side * 0.28, 0.22, -0.9)
		emi.material_override = _mat(Color('ff5a36'), 1.0, 0.2, 2.0)
		_wolf.add_child(emi)
	_wolf.position = Vector3(-18.0, _ground(-18.0, -62.0) + 0.55, -62.0)
	_wolf.visible = false
	add_child(_wolf)

func _build_mushroom(i: int) -> void:
	var mush_spots := [Vector2(-42.0, -58.0), Vector2(-18.0, -70.0), Vector2(8.0, -52.0), Vector2(-66.0, -44.0), Vector2(22.0, -78.0)]
	var cluster: Node3D = Models.instantiate('mushroom_cluster', 1.6)
	var mp: Vector2 = mush_spots[i]
	cluster.position = Vector3(mp.x, _ground(mp.x, mp.y), mp.y)
	_mush_clusters.append(cluster)
	add_child(cluster)
	_glow_node(cluster, 0.18)

func _build_glb_extra(i: int) -> void:
	var extras := [['pinecone', Vector2(-30.0, -64.0)], ['mossy_rock', Vector2(-8.0, -48.0)], ['twig_arch', Vector2(4.0, -60.0)], ['acorn', Vector2(-50.0, -72.0)]]
	var row: Array = extras[i]
	var prop: Node3D = Models.instantiate(String(row[0]), 1.5)
	var q: Vector2 = row[1]
	prop.position = Vector3(q.x, _ground(q.x, q.y), q.y)
	add_child(prop)

func set_combat_clear(on: bool) -> void:
	if _trunks != null:
		_trunks.visible = not on
	if _bridge != null:
		_bridge.visible = not on

func trunk_blockers() -> Array:
	var out: Array = []
	for p: Vector3 in _trunk_pts:
		out.append({'kind': 'cyl', 'c': Vector2(p.x, p.z), 'r': 1.7, 'h': p.y * 2.4})
	return out

func sync(s: Variant, t: float) -> void:
	if not built or s == null or _wolf == null: return
	visible = not bool(s.inside) and not bool(s.deep) and int(s.zone) == 0
	if not visible: return
	var ch := int(s.get('challenge')) if s.get('challenge') != null else 1
	var ni := Night.info(float(s.seconds), ch)
	var night_on := String(ni.get('phase', 'day')) in ['dusk', 'night']
	_mush_mat.emission_energy_multiplier = 1.85 if night_on else 0.18
	var night_flag := 1 if night_on else 0
	if night_flag != _mush_night:
		_mush_night = night_flag
		_glow_clusters(night_on)
	_wolf.visible = night_on and ch > 0
	if _wolf.visible:
		var wx := -16.0 + sin(t * 0.4) * 18.0
		var wz := -62.0 + cos(t * 0.28) * 10.0
		_wolf.position = Vector3(wx, _ground(wx, wz) + 0.55, wz)

func _glow_clusters(night_on: bool) -> void:
	var energy := 1.85 if night_on else 0.18
	for cluster in _mush_clusters:
		_glow_node(cluster, energy)

func _glow_node(n: Node, energy: float) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				var mat: Material = mi.get_surface_override_material(i)
				if mat == null:
					mat = mi.get_active_material(i)
				if mat is BaseMaterial3D:
					var bm := mat as BaseMaterial3D
					if mi.get_surface_override_material(i) == null:
						bm = bm.duplicate() as BaseMaterial3D
						mi.set_surface_override_material(i, bm)
					bm.emission_enabled = true
					bm.emission = Color('68ffd0')
					bm.emission_energy_multiplier = energy
	for ch in n.get_children():
		_glow_node(ch, energy)
