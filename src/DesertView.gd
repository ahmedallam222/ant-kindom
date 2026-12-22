extends Node3D

var built := false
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

func build(_land: Variant) -> void:
	if built: return
	built = true

	# Golden rolling sand dune heightfield ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NX := 24
	const NZ := 16
	const X0 := -35.5
	const X1 := 115.0
	const Z0 := 29.5
	const Z1 := 110.0
	for iz in NZ:
		for ix in NX:
			var x0 := lerpf(X0, X1, float(ix) / float(NX))
			var x1 := lerpf(X0, X1, float(ix + 1) / float(NX))
			var z0 := lerpf(Z0, Z1, float(iz) / float(NZ))
			var z1 := lerpf(Z0, Z1, float(iz + 1) / float(NZ))
			var h00 := sin(x0 * 0.08) * cos(z0 * 0.07) * 1.15 - 0.1
			var h10 := sin(x1 * 0.08) * cos(z0 * 0.07) * 1.15 - 0.1
			var h01 := sin(x0 * 0.08) * cos(z1 * 0.07) * 1.15 - 0.1
			var h11 := sin(x1 * 0.08) * cos(z1 * 0.07) * 1.15 - 0.1
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(x0, h00, z0))
			st.add_vertex(Vector3(x1, h10, z0))
			st.add_vertex(Vector3(x0, h01, z1))
			st.add_vertex(Vector3(x0, h01, z1))
			st.add_vertex(Vector3(x1, h10, z0))
			st.add_vertex(Vector3(x1, h11, z1))
	_dunes = MeshInstance3D.new()
	_dunes.mesh = st.commit()
	_dunes.material_override = _mat(Color('d8ae6a'), 1.0, 0.94)
	add_child(_dunes)

	# Oasis pool at (38, 72)
	var omesh := CylinderMesh.new()
	omesh.top_radius = 6.2
	omesh.bottom_radius = 6.5
	omesh.height = 0.22
	omesh.radial_segments = 24
	_oasis = MeshInstance3D.new()
	_oasis.mesh = omesh
	_oasis.position = Vector3(OASIS.x, 0.08, OASIS.y)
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
		smm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(sh.z / 4.6, 1.0, sh.z / 4.6)), Vector3(sh.x, 1.9, sh.y)))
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
		tmm.set_instance_transform(i, Transform3D(Basis(), Vector3(tr.x, 0.02, tr.y)))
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
		pmm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.6, 1.5)), Vector3(x, 0.14, z)))
	_pebbles = MultiMeshInstance3D.new()
	_pebbles.multimesh = pmm
	_pebbles.material_override = _mat(Color('a88255'), 1.0, 0.92)
	add_child(_pebbles)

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
		gmm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, 0.72, z)))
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
	_scorpion.position = Vector3(52.0, 0.35, 68.0)
	_scorpion.visible = false
	add_child(_scorpion)

func sync(s: Variant, t: float) -> void:
	if not built or s == null: return
	visible = not bool(s.inside) and not bool(s.deep) and int(s.zone) == 0
	if not visible: return
	var Night = preload('res://src/NightCycle.gd')
	var ch := int(s.get('challenge')) if s.get('challenge') != null else 1
	var ph := String(Night.info(float(s.seconds), ch).get('phase', 'day'))
	_scorpion.visible = ph in ['dusk', 'night'] and ch > 0
	if _scorpion.visible:
		var ang := t * 0.35
		_scorpion.position = Vector3(OASIS.x + cos(ang) * 14.0, 0.35, OASIS.y + sin(ang) * 14.0)
		_scorpion.rotation.y = -ang
