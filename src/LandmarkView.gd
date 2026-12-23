extends Node3D
# Giant human landmarks, visible from afar as navigation beacons.
const Landmarks = preload('res://src/Landmarks.gd')
const Look = preload('res://src/MacroLook.gd')
const MacroTex = preload('res://src/MacroTex.gd')
const Night = preload('res://src/NightCycle.gd')
var built := false
var _honey: Node3D
var _watch: Node3D
var _hour: MeshInstance3D
var _minute: MeshInstance3D
var _cap: Node3D
var _toy: Node3D
var _pool: MeshInstance3D
var _rivals: MultiMeshInstance3D

func _mesh(mesh: Mesh, mat: Material, pos: Vector3, scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scale
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)
	return mi

func build(_land: Variant) -> void:
	if built:
		return
	built = true
	Look.apply_quality(1)
	_honey = Node3D.new()
	_honey.position = Vector3(Landmarks.HONEY.x, 0.0, Landmarks.HONEY.y)
	add_child(_honey)
	var glass := Look.pbr_material('stone')
	var jar := CylinderMesh.new()
	jar.top_radius = 2.4
	jar.bottom_radius = 2.8
	jar.height = 7.2
	jar.radial_segments = 12
	var jar_mi := MeshInstance3D.new()
	jar_mi.mesh = jar
	jar_mi.material_override = glass
	jar_mi.position = Vector3(0, 3.6, 0)
	jar_mi.rotation_degrees = Vector3(0, 0, 78)
	_honey.add_child(jar_mi)
	var honey_mat := StandardMaterial3D.new()
	honey_mat.albedo_color = Color(0.92, 0.62, 0.12, 0.88)
	honey_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	honey_mat.roughness = 0.18
	honey_mat.emission_enabled = true
	honey_mat.emission = Color(0.95, 0.7, 0.15)
	honey_mat.emission_energy_multiplier = 0.35
	var pool := CylinderMesh.new()
	pool.top_radius = 3.4
	pool.bottom_radius = 3.6
	pool.height = 0.18
	_pool = MeshInstance3D.new()
	_pool.mesh = pool
	_pool.material_override = honey_mat
	_pool.position = Vector3(2.6, 0.12, 0.4)
	_honey.add_child(_pool)

	_watch = Node3D.new()
	_watch.position = Vector3(Landmarks.WATCH.x, 0.0, Landmarks.WATCH.y)
	add_child(_watch)
	var face := CylinderMesh.new()
	face.top_radius = 4.6
	face.bottom_radius = 4.6
	face.height = 0.55
	var face_mi := MeshInstance3D.new()
	face_mi.mesh = face
	face_mi.material_override = Look.pbr_material('stone')
	face_mi.position = Vector3(0, 0.4, 0)
	_watch.add_child(face_mi)
	var hand_mesh := BoxMesh.new()
	hand_mesh.size = Vector3(0.22, 0.08, 3.4)
	_hour = MeshInstance3D.new()
	_hour.mesh = hand_mesh
	_hour.material_override = Look.pbr_material('chitin')
	_hour.position = Vector3(0, 0.78, 0)
	_watch.add_child(_hour)
	var min_mesh := BoxMesh.new()
	min_mesh.size = Vector3(0.14, 0.07, 4.2)
	_minute = MeshInstance3D.new()
	_minute.mesh = min_mesh
	_minute.material_override = Look.pbr_material('chitin')
	_minute.position = Vector3(0, 0.86, 0)
	_watch.add_child(_minute)

	_cap = Node3D.new()
	_cap.position = Vector3(Landmarks.CAP.x, 0.0, Landmarks.CAP.y)
	add_child(_cap)
	var cap_mesh := CylinderMesh.new()
	cap_mesh.top_radius = 5.4
	cap_mesh.bottom_radius = 5.8
	cap_mesh.height = 1.6
	cap_mesh.radial_segments = 16
	var cap_mi := MeshInstance3D.new()
	cap_mi.mesh = cap_mesh
	cap_mi.material_override = Look.pbr_material('chitin')
	cap_mi.position = Vector3(0, 0.7, 0)
	_cap.add_child(cap_mi)
	var pit := CylinderMesh.new()
	pit.top_radius = 3.6
	pit.bottom_radius = 3.8
	pit.height = 0.2
	var pit_mi := MeshInstance3D.new()
	pit_mi.mesh = pit
	pit_mi.material_override = Look.pbr_material('soil')
	pit_mi.position = Vector3(0, 0.12, 0)
	_cap.add_child(pit_mi)

	_toy = Node3D.new()
	_toy.position = Vector3(Landmarks.TOY.x, 0.0, Landmarks.TOY.y)
	add_child(_toy)
	var colors := [Color('e24b4b'), Color('f0c14a'), Color('3d8adf'), Color('4caf6a')]
	var offsets := [Vector3(-1.6, 1.1, -1.2), Vector3(1.5, 1.1, -1.0), Vector3(-0.2, 3.2, 0.4), Vector3(0.8, 5.2, 0.2)]
	for i in 4:
		var box := BoxMesh.new()
		box.size = Vector3(2.4, 2.2, 2.4)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = colors[i]
		mat.roughness = 0.48
		var wood_maps: Dictionary = MacroTex.maps('wood')
		mat.albedo_texture = wood_maps.albedo
		mat.normal_enabled = true
		mat.normal_texture = wood_maps.normal
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3(0.45, 0.45, 0.45)
		var bmi := MeshInstance3D.new()
		bmi.mesh = box
		bmi.material_override = mat
		bmi.position = offsets[i]
		_toy.add_child(bmi)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = 8
	var body := SphereMesh.new()
	body.radius = 0.22
	body.height = 0.32
	mm.mesh = body
	_rivals = MultiMeshInstance3D.new()
	_rivals.multimesh = mm
	_rivals.material_override = Look.pbr_material('chitin')
	add_child(_rivals)

func sync(s: Variant, preview: float) -> void:
	if not built or s == null:
		return
	var secs := float(s.seconds) if s.get('seconds') != null else preview
	var ang := Landmarks.hand_angle(secs)
	if _hour != null:
		_hour.rotation.y = ang * 0.35
	if _minute != null:
		_minute.rotation.y = ang
	var night := 1.0 if bool(Night.info(secs, int(s.challenge) if s.get('challenge') != null else 1).get('nocturnal', false)) else 0.0
	Look.set_night(night, 1.0 if s.has_method('rain') and s.rain() else 0.0)
	if _rivals != null and _rivals.multimesh != null:
		var hot := 0.0
		if s.get('landmarks') is Dictionary:
			hot = float(s.landmarks.get('honey_hot', 0.0))
		_rivals.visible = hot > 0.05
		for i in _rivals.multimesh.instance_count:
			var a := preview * 0.7 + float(i) * 0.8
			var r := 2.2 + 0.6 * sin(preview + float(i))
			var p := Vector3(Landmarks.HONEY.x + cos(a) * r, 0.28, Landmarks.HONEY.y + sin(a) * r)
			_rivals.multimesh.set_instance_transform(i, Transform3D(Basis(), p))
	visible = int(s.zone) == 0 and not bool(s.deep) and not bool(s.inside)
