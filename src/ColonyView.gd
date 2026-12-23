extends Node3D
# View-only nest rooms, field outposts, acid spray, and hauling worker markers.
const Rooms = preload('res://src/ColonyRooms.gd')
const Look = preload('res://src/MacroLook.gd')
var built := false
var _land: Variant = null
var _rooms: Dictionary = {}
var _outposts: Array[MeshInstance3D] = []
var _spray: MeshInstance3D
var _haulers: MultiMeshInstance3D

func _mat(col: Color, alpha: float = 1.0, rough: float = 0.6, glow: float = 0.0) -> StandardMaterial3D:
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
	if built:
		return
	built = true
	_land = land
	var colors := {
		'fungus': Color('c4b07a'),
		'aphid': Color('8fbf5a'),
		'brood': Color('f0d9a0'),
		'barracks': Color('b56a4a'),
	}
	for room: String in Rooms.ROOMS:
		var mesh := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.72
		cyl.bottom_radius = 0.86
		cyl.height = 0.28
		mesh.mesh = cyl
		mesh.material_override = _mat(colors[room], 1.0, 0.7, 0.12)
		mesh.visible = false
		add_child(mesh)
		_rooms[room] = mesh
	for i in 4:
		var post := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.7, 0.55, 0.7)
		post.mesh = box
		post.material_override = _mat(Color('d7a24a'), 1.0, 0.45, 0.25)
		post.visible = false
		add_child(post)
		_outposts.append(post)
	_spray = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.22
	sm.height = 0.7
	_spray.mesh = sm
	_spray.material_override = _mat(Color('b6f25a'), 0.72, 0.2, 0.85)
	_spray.visible = false
	add_child(_spray)
	var hmm := MultiMesh.new()
	hmm.transform_format = MultiMesh.TRANSFORM_3D
	hmm.instance_count = 8
	var hmesh := SphereMesh.new()
	hmesh.radius = 0.09
	hmesh.height = 0.12
	hmm.mesh = hmesh
	_haulers = MultiMeshInstance3D.new()
	_haulers.multimesh = hmm
	_haulers.material_override = _mat(Color('3a2a1c'), 1.0, 0.55)
	_haulers.visible = false
	add_child(_haulers)

func sync(s: Variant, preview: float) -> void:
	if not built or s == null:
		return
	var inside := bool(s.get('inside'))
	var deep := bool(s.get('deep'))
	var zone := int(s.get('zone'))
	var rooms: Dictionary = s.get('colony_rooms') if s.get('colony_rooms') is Dictionary else Rooms.make()
	Rooms.ensure(rooms)
	for room: String in Rooms.ROOMS:
		var node: MeshInstance3D = _rooms[room]
		var lv := int(rooms.get(room, 0))
		node.visible = inside and not deep and zone == 0 and lv > 0
		if node.visible:
			var q: Vector2 = Rooms.ROOM_POS[room]
			node.position = Vector3(q.x, 0.16 + 0.05 * float(lv), q.y)
			node.scale = Vector3.ONE * (0.85 + 0.12 * float(lv))
	var fx := int(s.fx) if s.get('fx') != null else 1
	if fx < 0:
		fx = 0 if bool(s.get('low_fx')) else 1
	var haul_n := int(Look.preset(fx).hauler_count)
	_haulers.visible = inside and not deep and zone == 0 and int(rooms.get('fungus', 0)) > 0 and haul_n > 0
	if _haulers.multimesh != null:
		_haulers.multimesh.visible_instance_count = haul_n if _haulers.visible else 0
	if _haulers.visible:
		var phase := float(rooms.get('worker_phase', preview))
		for i in haul_n:
			var t := fposmod(phase + float(i) * 0.7, TAU)
			var a: Vector2 = Rooms.ROOM_POS['fungus']
			var b := Vector2(-3.0, 1.0)
			var u := 0.5 + 0.5 * sin(t)
			var q := a.lerp(b, u)
			var xf := Transform3D(Basis.IDENTITY, Vector3(q.x, 0.18, q.y))
			_haulers.multimesh.set_instance_transform(i, xf)
	var exp: Dictionary = s.get('expedition') if s.get('expedition') is Dictionary else {}
	var posts: Array = exp.get('outposts', []) if exp.get('outposts') is Array else []
	var sea_busy := false
	var atlas = s.get('atlas')
	if atlas is Dictionary and atlas.get('sea') is Dictionary:
		sea_busy = bool(atlas.sea.get('active', false)) or bool(atlas.sea.get('swim', false))
	var outdoors := zone == 0 and not inside and not deep and not sea_busy
	for i in _outposts.size():
		var post := _outposts[i]
		if outdoors and i < posts.size() and posts[i] is Dictionary:
			var o: Dictionary = posts[i]
			var q := Vector2(float(o.get('x', 0.0)), float(o.get('z', 0.0)))
			post.visible = true
			post.position = Vector3(q.x, _ground_y(q, 0.28), q.y)
		else:
			post.visible = false
	var mut: Dictionary = s.get('mutations') if s.get('mutations') is Dictionary else {}
	var spray_t := float(mut.get('spray_t', 0.0))
	_spray.visible = outdoors and spray_t > 0.0
	if _spray.visible:
		var q := Vector2(float(mut.get('spray_x', 0.0)), float(mut.get('spray_z', 0.0)))
		_spray.position = Vector3(q.x, _ground_y(q, 0.35), q.y)
		_spray.scale = Vector3.ONE * (0.8 + spray_t)
