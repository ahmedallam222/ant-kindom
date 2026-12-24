extends Node3D
const B = preload('res://src/BiomeRegistry.gd')
const Terrain = preload('res://src/TerrainMesh.gd')
const Night = preload('res://src/NightCycle.gd')
const Models = preload('res://src/ModelLib.gd')

var built := false
var ground: Terrain
var _dunes: MeshInstance3D
var _pebbles: MultiMeshInstance3D
var _grass: MultiMeshInstance3D
var _shades: MultiMeshInstance3D
var _traps: MultiMeshInstance3D
var _oasis: MeshInstance3D
var _scorpion: Node3D

const OASIS := Vector2(38.0, 72.0)
const FALLBACK_SHADES: Array[Vector3] = [
	Vector3(0.0, 52.0, 5.5),
	Vector3(24.0, 62.0, 4.8),
	Vector3(62.0, 56.0, 6.0),
	Vector3(46.0, 88.0, 5.2),
]
const FALLBACK_TRAPS: Array[Vector2] = [
	Vector2(14.0, 66.0),
	Vector2(54.0, 78.0),
	Vector2(82.0, 68.0),
]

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

func _ground(x: float, z: float) -> float:
	return Terrain.ground_at(B.DESERT_RECT, x, z)

func _under_river(c: Vector2) -> bool:
	return B.RIVER_RECT.has_point(c)

# Height of the drawn ground (NAN where this view draws none).
func surface_at(x: float, z: float) -> float:
	return ground.surface_at(x, z) if ground != null else NAN

func build(land: Variant) -> void:
	for step in build_steps(land): step.call()

# Small steps for ChunkStreamer to run within a frame budget; build() runs them all at once.
func build_steps(_land: Variant) -> Array[Callable]:
	if built: return []
	built = true
	# Golden dunes from the shared BiomeRegistry.height (the old mesh used its own formula and
	# stood up to a metre above the ground the ant walked on). Cells under the river are skipped:
	# the river view draws that ground.
	ground = Terrain.new(B.DESERT_RECT, 2.5, [-35.5, 0.0, 36.0, 77.0, 105.0, 115.0], [29.5, 55.0, 65.0, 67.0, 110.0], Color('c99a58'), Color('e6c486'), _under_river)
	var out: Array[Callable] = ground.steps(self, 4)
	out.append(_build_props)
	return out

func _build_props() -> void:
	const X0 := -35.5
	const X1 := 115.0
	const Z0 := 29.5
	const Z1 := 110.0
	# Oasis pool at (38, 72)
	var omesh := CylinderMesh.new()
	omesh.top_radius = 6.2
	omesh.bottom_radius = 6.5
	omesh.height = 0.22
	omesh.radial_segments = 24
	_oasis = MeshInstance3D.new()
	_oasis.mesh = omesh
	_oasis.position = Vector3(OASIS.x, _ground(OASIS.x, OASIS.y) + 0.08, OASIS.y)
	_oasis.material_override = _mat(Color('2fa8b8'), 0.85, 0.14)
	add_child(_oasis)

	# Shade rocks/cacti
	var shade_list: Array = FALLBACK_SHADES
	if ResourceLoader.exists('res://src/Desert.gd'):
		var ds: Variant = load('res://src/Desert.gd')
		if ds != null and ds.get('SHADES') is Array and not ds.SHADES.is_empty():
			shade_list = ds.SHADES
	var smm := MultiMesh.new()
	smm.transform_format = MultiMesh.TRANSFORM_3D
	smm.instance_count = shade_list.size()
	var smesh := CylinderMesh.new()
	smesh.top_radius = 4.6
	smesh.bottom_radius = 1.6
	smesh.height = 3.8
	smesh.radial_segments = 12
	smm.mesh = smesh
	for i in shade_list.size():
		var sh: Vector3 = shade_list[i]
		smm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(sh.z / 4.6, 1.0, sh.z / 4.6)), Vector3(sh.x, _ground(sh.x, sh.y) + 1.9, sh.y)))
	_shades = MultiMeshInstance3D.new()
	_shades.multimesh = smm
	_shades.material_override = _mat(Color('8f6544'), 1.0, 0.9)
	add_child(_shades)

	# Antlion funnel cones
	var trap_list: Array = FALLBACK_TRAPS
	if ResourceLoader.exists('res://src/Desert.gd'):
		var dt: Variant = load('res://src/Desert.gd')
		if dt != null and dt.get('TRAPS') is Array and not dt.TRAPS.is_empty():
			trap_list = dt.TRAPS
	var tmm := MultiMesh.new()
	tmm.transform_format = MultiMesh.TRANSFORM_3D
	tmm.instance_count = trap_list.size()
	var tmesh := CylinderMesh.new()
	tmesh.top_radius = 3.2
	tmesh.bottom_radius = 0.25
	tmesh.height = 0.55
	tmesh.radial_segments = 16
	tmm.mesh = tmesh
	for i in trap_list.size():
		var tr: Vector2 = trap_list[i]
		tmm.set_instance_transform(i, Transform3D(Basis(), Vector3(tr.x, _ground(tr.x, tr.y) + 0.02, tr.y)))
	_traps = MultiMeshInstance3D.new()
	_traps.multimesh = tmm
	_traps.material_override = _mat(Color('a67b42'), 1.0, 0.96)
	add_child(_traps)

	var rng := RandomNumberGenerator.new()
	rng.seed = 4207

	# MultiMesh pebbles
	var pmm := MultiMesh.new()
	pmm.transform_format = MultiMesh.TRANSFORM_3D
	pmm.instance_count = 48
	var pmesh := SphereMesh.new()
	pmesh.radius = 0.45
	pmesh.height = 0.32
	pmesh.radial_segments = 7
	pmesh.rings = 3
	pmm.mesh = pmesh
	for i in pmm.instance_count:
		var x := rng.randf_range(X0 + 4.0, X1 - 4.0)
		var z := rng.randf_range(Z0 + 4.0, Z1 - 4.0)
		pmm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.6, 1.5)), Vector3(x, _ground(x, z) + 0.14, z)))
	_pebbles = MultiMeshInstance3D.new()
	_pebbles.multimesh = pmm
	_pebbles.material_override = _mat(Color('a88255'), 1.0, 0.92)
	_pebbles.visible = false
	add_child(_pebbles)
	var placed := 0
	var guard := 0
	while placed < 8 and guard < 48:
		guard += 1
		var rx := rng.randf_range(X0 + 6.0, X1 - 6.0)
		var rz := rng.randf_range(Z0 + 6.0, Z1 - 6.0)
		if _under_river(Vector2(rx, rz)):
			continue
		var rock: Node3D = Models.instantiate('mossy_rock', rng.randf_range(0.9, 1.6))
		rock.position = Vector3(rx, _ground(rx, rz), rz)
		rock.rotation.y = rng.randf() * TAU
		add_child(rock)
		placed += 1
	var desert_props := [['acorn', Vector2(28.0, 64.0)], ['twig_arch', Vector2(50.0, 70.0)], ['fallen_leaf', Vector2(36.0, 80.0)]]
	for row in desert_props:
		var prop: Node3D = Models.instantiate(String(row[0]), 1.4)
		var q: Vector2 = row[1]
		prop.position = Vector3(q.x, _ground(q.x, q.y), q.y)
		add_child(prop)

	# MultiMesh dry grasses
	var gmm := MultiMesh.new()
	gmm.transform_format = MultiMesh.TRANSFORM_3D
	gmm.instance_count = 40
	var gmesh := CylinderMesh.new()
	gmesh.top_radius = 0.05
	gmesh.bottom_radius = 0.14
	gmesh.height = 1.6
	gmesh.radial_segments = 5
	gmm.mesh = gmesh
	for i in gmm.instance_count:
		var x := rng.randf_range(X0 + 4.0, X1 - 4.0)
		var z := rng.randf_range(Z0 + 4.0, Z1 - 4.0)
		gmm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, _ground(x, z) + 0.72, z)))
	_grass = MultiMeshInstance3D.new()
	_grass.multimesh = gmm
	_grass.material_override = _mat(Color('bfa354'), 1.0, 0.88)
	add_child(_grass)

	# Night scorpion rig (visible dusk/night)
	_scorpion = Node3D.new()
	var sbody := SphereMesh.new()
	sbody.radius = 0.65
	sbody.height = 0.72
	var bmi := MeshInstance3D.new()
	bmi.mesh = sbody
	bmi.scale = Vector3(1.0, 0.65, 1.7)
	bmi.material_override = _mat(Color('2d221c'), 1.0, 0.45, 0.18)
	_scorpion.add_child(bmi)
	var stail := BoxMesh.new()
	stail.size = Vector3(0.24, 0.85, 0.24)
	var tmi := MeshInstance3D.new()
	tmi.mesh = stail
	tmi.position = Vector3(0, 0.65, 0.85)
	tmi.material_override = _mat(Color('ff4d3b'), 1.0, 0.4, 0.85)
	_scorpion.add_child(tmi)
	_scorpion.position = Vector3(52.0, _ground(52.0, 68.0) + 0.35, 68.0)
	_scorpion.visible = false
	add_child(_scorpion)

func sync(s: Variant, t: float) -> void:
	if not built or s == null or _scorpion == null: return
	visible = not bool(s.inside) and not bool(s.deep) and int(s.zone) == 0
	if not visible: return
	var ch := int(s.get('challenge')) if s.get('challenge') != null else 1
	var ph := String(Night.info(float(s.seconds), ch).get('phase', 'day'))
	_scorpion.visible = ph in ['dusk', 'night'] and ch > 0
	if _scorpion.visible:
		var ang := t * 0.35
		var sx := OASIS.x + cos(ang) * 14.0
		var sz := OASIS.y + sin(ang) * 14.0
		_scorpion.position = Vector3(sx, _ground(sx, sz) + 0.35, sz)
		_scorpion.rotation.y = -ang
