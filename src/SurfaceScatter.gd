extends Node3D
## Dressing for the tops of big props, which GroundScatter cannot reach.
##
## GroundScatter dresses the terrain. A prop that rises out of the terrain therefore shows a bare
## top: the toy landmark's three blocks are 2.3 m tall, and their upper faces were flat untextured
## plate while the soil underneath them was full of leaves and stones. The fix is not another
## ground, it is the surface that is actually there, so this unit scans a built prop for its
## upward faces and dresses those with the same machinery as the ground: a coverage grid instead of
## ground tiles, every piece a pure function of the cell's own coordinates, one MultiMesh per
## group, and a hard instance cap.
##
## The scan reads the prop's real triangles rather than its bounding boxes. A box AABB would put
## dressing on the frame rims and over the holes between them; triangles put it only where a
## surface actually exists, at the height it actually is.

const ModelLib = preload('res://src/ModelLib.gd')

## Same colour family as GroundScatter: dressing is tinted from the soil underneath it, so crumbs on
## a pale cardboard top read as part of the same world rather than as scattered confetti.
const GROUND_TINT := Color(0.484, 0.284, 0.096)

const CELL := 0.30           # metres per coverage cell
const TOTAL_CAP := 420       # hard ceiling on instances, never exceeded
const MIN_TOP := 0.30        # a surface this far above the terrain is worth dressing
const NORMAL_MIN := 0.72     # upward-facing triangles only, so walls are skipped
const PATCH := 0.55          # how much of the two-octave field a surface keeps (it is small)

var _seed_value: int = 0
var _cells: Dictionary = {}   # Vector2i -> float, the top height of that cell
var _specs: Array[Dictionary] = []
var _nodes: Array[MultiMeshInstance3D] = []


## Reads every upward triangle under `node` into the coverage grid. `height_fn` gives the terrain
## height, so a face only counts as a surface if it stands clear of the ground.
func scan(node: Node3D, height_fn: Callable = Callable()) -> void:
	_cells.clear()
	var stack: Array[Node] = [node]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var xf: Transform3D = mi.global_transform
		var faces: PackedVector3Array = mi.mesh.get_faces()
		var i: int = 0
		while i + 2 < faces.size():
			_raster(xf * faces[i], xf * faces[i + 1], xf * faces[i + 2], height_fn)
			i += 3


func _raster(a: Vector3, b: Vector3, c: Vector3, height_fn: Callable) -> void:
	var nrm: Vector3 = (b - a).cross(c - a)
	if nrm.length_squared() < 1.0e-12:
		return
	if absf(nrm.normalized().y) < NORMAL_MIN:
		return
	var minx: float = minf(a.x, minf(b.x, c.x))
	var maxx: float = maxf(a.x, maxf(b.x, c.x))
	var minz: float = minf(a.z, minf(b.z, c.z))
	var maxz: float = maxf(a.z, maxf(b.z, c.z))
	var x0: int = int(floor(minx / CELL))
	var x1: int = int(floor(maxx / CELL))
	var z0: int = int(floor(minz / CELL))
	var z1: int = int(floor(maxz / CELL))
	for cx in range(x0, x1 + 1):
		for cz in range(z0, z1 + 1):
			var p := Vector2((float(cx) + 0.5) * CELL, (float(cz) + 0.5) * CELL)
			if not _in_triangle(p, a, b, c):
				continue
			var y: float = maxf(a.y, maxf(b.y, c.y))
			if height_fn.is_valid() and y - float(height_fn.call(p)) < MIN_TOP:
				continue
			var key := Vector2i(cx, cz)
			if not _cells.has(key) or float(_cells[key]) < y:
				_cells[key] = y


func _in_triangle(p: Vector2, a: Vector3, b: Vector3, c: Vector3) -> bool:
	var a2 := Vector2(a.x, a.z)
	var b2 := Vector2(b.x, b.z)
	var c2 := Vector2(c.x, c.z)
	var d1: float = (p.x - b2.x) * (a2.y - b2.y) - (a2.x - b2.x) * (p.y - b2.y)
	var d2: float = (p.x - c2.x) * (b2.y - c2.y) - (b2.x - c2.x) * (p.y - c2.y)
	var d3: float = (p.x - a2.x) * (c2.y - a2.y) - (c2.x - a2.x) * (p.y - a2.y)
	var neg: bool = d1 < 0.0 or d2 < 0.0 or d3 < 0.0
	var pos: bool = d1 > 0.0 or d2 > 0.0 or d3 > 0.0
	return not (neg and pos)


## Builds the scatter. Call after scan(); the piece set is the small end of the ground set, because
## a prop top is only a few cells wide and a 0.9 m boulder on it would be furniture, not dressing.
func build(seed_value: int, density_scale: float = 1.0) -> void:
	_seed_value = seed_value
	var fill: float = clampf(density_scale, 0.2, 1.5)
	_add_spec('SurfLeaves', 'fallen_leaf', 0.95 * fill, 0.30, 0.62)
	_add_spec('SurfPebbles', 'mossy_rock', 0.55 * fill, 0.14, 0.30)
	_add_spec('SurfAcorns', 'acorn', 0.34 * fill, 0.16, 0.30)
	_add_spec('SurfTufts', 'clover_quaternius', 0.16 * fill, 0.30, 0.55)
	_populate()


func _add_spec(label: String, model_id: String, per_cell: float, size_min: float, size_max: float) -> void:
	var mesh: Mesh = ModelLib.mesh_of(model_id)
	if mesh == null:
		push_warning('SurfaceScatter: missing model ' + model_id)
		return
	mesh = mesh.duplicate()
	for i in mesh.get_surface_count():
		var src := mesh.surface_get_material(i)
		if src is StandardMaterial3D:
			var m: StandardMaterial3D = (src as StandardMaterial3D).duplicate()
			m.vertex_color_use_as_albedo = true
			m.roughness = maxf(m.roughness, 0.9)
			mesh.surface_set_material(i, m)
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_specs.append({
		'label': label,
		'mesh': mesh,
		'aabb': mesh.get_aabb(),
		'per_cell': per_cell,
		'size_min': size_min,
		'size_max': size_max,
		'index': _specs.size(),
	})
	_nodes.append(node)


func _populate() -> void:
	var keys: Array = _cells.keys()
	keys.sort()
	var total: int = 0
	for spec in _specs:
		var xforms: Array[Transform3D] = []
		var cols: Array[Color] = []
		for key in keys:
			if total + xforms.size() >= TOTAL_CAP:
				break
			var cell: Vector2i = key
			# A cell is a pure function of its own coordinates, exactly like a ground tile: the
			# same prop dressed twice gets the same pieces.
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(Vector3i(cell.x, cell.y, int(spec['index']) * 7919 + _seed_value))
			if rng.randf() > float(spec['per_cell']):
				continue
			var x: float = (float(cell.x) + rng.randf()) * CELL
			var z: float = (float(cell.y) + rng.randf()) * CELL
			var broad: float = sin(x * 0.19 + 1.3) * cos(z * 0.15) * 0.5 + 0.5
			var fine: float = sin(x * 0.57 + z * 0.33) * 0.5 + 0.5
			var field: float = clampf(broad * 0.72 + fine * 0.28, 0.0, 1.0)
			if rng.randf() > smoothstep(0.34, 0.72, field) * PATCH + (1.0 - PATCH):
				continue
			var s: float = rng.randf_range(float(spec['size_min']), float(spec['size_max']))
			var sy: float = s * rng.randf_range(0.85, 1.15)
			var basis := Basis()
			basis = basis.rotated(Vector3.UP, rng.randf() * TAU)
			basis = basis.scaled(Vector3(s, sy, s))
			var top: float = float(_cells[cell])
			var aabb: AABB = spec['aabb']
			var pos := Vector3(x, top - aabb.position.y * sy - sy * 0.05, z)
			xforms.append(Transform3D(basis, pos))
			var v: float = rng.randf_range(0.82, 1.30)
			cols.append(Color(GROUND_TINT.r * v, GROUND_TINT.g * v * rng.randf_range(0.9, 1.08), GROUND_TINT.b * v))
		var node: MultiMeshInstance3D = _nodes[int(spec['index'])]
		var mm := node.multimesh
		if mm == null:
			mm = MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = spec['mesh']
			node.multimesh = mm
		mm.instance_count = xforms.size()
		for i in xforms.size():
			mm.set_instance_transform(i, xforms[i])
			mm.set_instance_color(i, cols[i])
		total += xforms.size()


func instance_total() -> int:
	var n: int = 0
	for node in _nodes:
		if node.multimesh != null:
			n += node.multimesh.instance_count
	return n


func cell_total() -> int:
	return _cells.size()
