extends Node3D
const B = preload('res://src/BiomeRegistry.gd')
const TerrainMesh = preload('res://src/TerrainMesh.gd')
const Models = preload('res://src/ModelLib.gd')

var built := false
var _ground: TerrainMesh
var _shelves: MultiMeshInstance3D
var _amber: MultiMeshInstance3D
var _lookout: MeshInstance3D
var _wind: MultiMeshInstance3D

const LOOKOUT := Vector2(-142.0, -68.0)

func surface_at(x: float, z: float) -> float:
	if _ground == null: return NAN
	return _ground.surface_at(x, z)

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

func build(_land: Variant) -> void:
	if built: return
	built = true
	_ground = TerrainMesh.new(B.rect_of('cliff'), 3.0, [], [], Color('7a6659'), Color('b59d84'))
	for fn: Callable in _ground.steps(self, 12): fn.call()

	var rng := RandomNumberGenerator.new()
	rng.seed = 7741

	# Stepped agate rock shelves (x: -165..-115, z: -95..-29.5)
	var smm := MultiMesh.new()
	smm.transform_format = MultiMesh.TRANSFORM_3D
	smm.instance_count = 16
	var smesh := BoxMesh.new()
	smesh.size = Vector3(11.0, 2.2, 8.5)
	smm.mesh = smesh
	for i in smm.instance_count:
		var ix := i % 4
		var iz := i / 4
		var x := -158.0 + float(ix) * 12.0 + rng.randf_range(-1.5, 1.5)
		var z := -88.0 + float(iz) * 16.0 + rng.randf_range(-1.5, 1.5)
		var h := 0.8 + float(3 - ix) * 1.15
		smm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, h * 0.5, z)))
	_shelves = MultiMeshInstance3D.new()
	_shelves.multimesh = smm
	_shelves.material_override = _mat(Color('7a6659'), 1.0, 0.86)
	add_child(_shelves)

	# Amber vein crystals
	var amm := MultiMesh.new()
	amm.transform_format = MultiMesh.TRANSFORM_3D
	amm.instance_count = 12
	var amesh := CylinderMesh.new()
	amesh.top_radius = 0.08
	amesh.bottom_radius = 0.48
	amesh.height = 1.9
	amesh.radial_segments = 6
	amm.mesh = amesh
	for i in amm.instance_count:
		var x := rng.randf_range(-160.0, -120.0)
		var z := rng.randf_range(-90.0, -34.0)
		amm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, 2.2, z)))
	_amber = MultiMeshInstance3D.new()
	_amber.multimesh = amm
	_amber.material_override = _mat(Color('ffad38'), 0.9, 0.22, 0.72)
	add_child(_amber)

	# Lookout ledge marker
	var lmesh := CylinderMesh.new()
	lmesh.top_radius = 3.6
	lmesh.bottom_radius = 4.2
	lmesh.height = 0.75
	lmesh.radial_segments = 16
	_lookout = MeshInstance3D.new()
	_lookout.mesh = lmesh
	_lookout.position = Vector3(LOOKOUT.x, 3.6, LOOKOUT.y)
	_lookout.material_override = _mat(Color('b59d84'), 1.0, 0.72, 0.1)
	add_child(_lookout)

	# Wind streak motes
	var wmm := MultiMesh.new()
	wmm.transform_format = MultiMesh.TRANSFORM_3D
	wmm.instance_count = 16
	var wmesh := BoxMesh.new()
	wmesh.size = Vector3(2.8, 0.06, 0.06)
	wmm.mesh = wmesh
	_wind = MultiMeshInstance3D.new()
	_wind.multimesh = wmm
	_wind.material_override = _mat(Color('eef6ff'), 0.45, 0.4, 0.2)
	_wind.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wind)
	var cliff_props := [
		['mossy_rock', Vector2(-140.0, -47.0)],
		['pinecone', Vector2(-162.0, -48.0)],
		['ladybug', Vector2(-128.0, -47.0)],
		['twig_arch', Vector2(-160.0, -64.0)],
	]
	for row in cliff_props:
		var prop: Node3D = Models.instantiate(String(row[0]), 1.35)
		var q: Vector2 = row[1]
		var y := surface_at(q.x, q.y)
		prop.position = Vector3(q.x, 0.0 if is_nan(y) else y, q.y)
		add_child(prop)

func sync(s: Variant, t: float) -> void:
	if not built or s == null: return
	visible = not bool(s.inside) and not bool(s.deep) and int(s.zone) == 0
	if not visible: return
	var wmm := _wind.multimesh
	for i in wmm.instance_count:
		var x := -165.0 + fmod(t * 14.0 + float(i) * 7.3, 50.0)
		var z := -92.0 + float(i % 8) * 8.0
		var y := 2.4 + float(i % 3) * 1.4
		wmm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, y, z)))
