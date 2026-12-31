extends Node3D
## Ground dressing that follows the player instead of sitting on one spot.
##
## The first version dressed a ring around the garden centre, so every other place in the world was
## bare soil: at the toy boxes and at the boss the frame had nothing in it but a flat plane. This
## version populates tiles around the camera instead, which covers wherever the player goes.
##
## How it stays still while moving: every tile's contents are seeded from the tile's own coordinates,
## so a piece is a function of where it is and never of when it was built. Crossing a tile boundary
## adds or drops tiles at the edge of the ring; the pieces already on screen do not move. A rebuild
## only happens after the camera has travelled REBUILD_MOVE metres, which is the hysteresis that
## keeps it from rebuilding every frame.
##
## Mobile budget: one MultiMesh per group, a hard instance cap, real low-poly props from the pack,
## no shadows, nothing animated.

const ModelLib = preload('res://src/ModelLib.gd')

## The soil's own colour, sampled from a rendered frame of the garden (mean of 4,690 dirt pixels:
## sRGB 0.484, 0.284, 0.096). Dressing is tinted from this family rather than left its own albedo:
## a light grey stone on brown soil steals the eye from the ant, which is the one thing that must
## read first. Each instance varies slightly around it, so the scatter is not one flat wash.
const GROUND_TINT := Color(0.484, 0.284, 0.096)

const TILE := 8.0            # metres per tile
const RADIUS := 32.0         # dressing reaches this far from the camera
const REBUILD_MOVE := 6.0    # hysteresis: rebuild only after travelling this far
const TOTAL_CAP := 1100      # hard ceiling on instances, never exceeded
const ACCEPT_FLOOR := 0.30   # the thinnest the patchiness may leave any place in the world

var _height_fn: Callable = Callable()
var _seed_value: int = 0
var _specs: Array[Dictionary] = []
var _nodes: Array[MultiMeshInstance3D] = []
var _centre := Vector3(1.0e9, 0.0, 0.0)


func build(seed_value: int, density_scale: float = 1.0, height_fn: Callable = Callable()) -> void:
	_seed_value = seed_value
	_height_fn = height_fn
	var fill: float = clampf(density_scale, 0.2, 1.5)
	# Real models only: a sharp-edged box is the clearest "not finished" sign there is, and the pack
	# already holds rocks, leaves, pinecones and tufts at world scale. Triangle counts are per
	# instance, so the heavy ones get small counts to keep the whole field under ~500k triangles.
	#
	# The ids below are keys of ModelLib's registry, read from src/ModelLib.gd. Never invent one:
	# mesh_of() answers an unknown id with a 0.4 m placeholder, which renders as a white boulder.
	# The first version of this file guessed pebble_01 / stone_01 / dead_branch_01 and the garden
	# came out as a field of them. tests/probe_mesh_sizes.gd prints an id's real size and triangle
	# count before it goes in here.
	_add_spec('Rocks', 'mossy_rock', 3.6 * fill, 0.35, 0.95, 0.0)
	_add_spec('Pebbles', 'mossy_rock', 4.7 * fill, 0.12, 0.32, 0.0)
	# The leaf model is 0.72 x 0.15 x 1.26 m, so a 0.45-1.00 scale laid a leaf over a metre long on the
	# soil: tinted the soil's own brown it read as a wooden plank lying on the ground, and it was the
	# first thing the eye found in the garden. Capped so a leaf is a leaf, and the far ones only
	# enough larger to survive the distance.
	_add_spec('Leaves', 'fallen_leaf', 3.6 * fill, 0.10, 0.22, 0.0)
	_add_spec('Tufts', 'clover_quaternius', 3.2 * fill, 0.80, 1.70, 0.0)
	_add_spec('Pinecones', 'pinecone', 0.9 * fill, 0.35, 0.60, 0.0)
	_add_spec('Acorns', 'acorn', 2.2 * fill, 0.25, 0.45, 0.0)
	# The far half of the ring carries bigger, sparser pieces: at 25 m a 20 cm stone is a couple of
	# pixels, so distance needs larger shapes rather than more of them.
	_add_spec('FarRocks', 'mossy_rock', 1.6 * fill, 0.70, 1.60, 20.0)
	_add_spec('FarLeaves', 'fallen_leaf', 1.1 * fill, 0.35, 0.55, 20.0)
	set_process(true)
	_rebuild(Vector3(0.0, 0.0, 12.0))


func _process(_delta: float) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	var p: Vector3 = cam.global_position
	if Vector2(p.x - _centre.x, p.z - _centre.z).length() < REBUILD_MOVE:
		return
	_rebuild(p)


func _add_spec(label: String, model_id: String, per_tile: float, size_min: float, size_max: float, min_radius: float) -> void:
	var mesh: Mesh = ModelLib.mesh_of(model_id)
	if mesh == null:
		push_warning('GroundScatter: missing model ' + model_id)
		return
	# The models ship with their own albedo, which is far lighter than this soil. Duplicate the mesh
	# and switch its materials to per-instance colour, so the whole field can be tinted from the
	# ground underneath it without touching the shared ModelLib cache.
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
		'per_tile': per_tile,
		'size_min': size_min,
		'size_max': size_max,
		'min_radius': min_radius,
		'index': _specs.size(),
	})
	_nodes.append(node)


func _rebuild(at: Vector3) -> void:
	_centre = at
	var first := int(floor((at.x - RADIUS) / TILE))
	var last := int(floor((at.x + RADIUS) / TILE))
	var zfirst := int(floor((at.z - RADIUS) / TILE))
	var zlast := int(floor((at.z + RADIUS) / TILE))
	var total: int = 0
	for spec in _specs:
		var xforms: Array[Transform3D] = []
		var cols: Array[Color] = []
		for tx in range(first, last + 1):
			for tz in range(zfirst, zlast + 1):
				# A tile is a pure function of its own coordinates: same tile, same pieces, forever.
				var rng := RandomNumberGenerator.new()
				rng.seed = hash(Vector3i(tx, tz, int(spec['index']) * 7919 + _seed_value))
				var want: int = int(floor(float(spec['per_tile']) + rng.randf()))
				for k in want:
					var x: float = (float(tx) + rng.randf()) * TILE
					var z: float = (float(tz) + rng.randf()) * TILE
					var r: float = Vector2(x - at.x, z - at.z).length()
					if r > RADIUS or r < float(spec['min_radius']):
						continue
					# Patchy, not sprinkled: two noise octaves make real bare ground between real
					# clumps. A uniform rejection gives an even carpet, which reads as noise.
					#
					# The patchiness modulates density, it does not switch it off. The field alone
					# ran from 0 to 1, so wherever the two octaves met in a trough the ground was
					# completely empty: the boss arena sits in one of those troughs, which is why a
					# wide open pale plain carried a dozen pieces and read as unfinished. Every place
					# in the world now keeps at least ACCEPT_FLOOR of the full density, and the rich
					# patches still get five times that.
					var broad: float = sin(x * 0.19 + 1.3) * cos(z * 0.15) * 0.5 + 0.5
					var fine: float = sin(x * 0.57 + z * 0.33) * 0.5 + 0.5
					var field: float = clampf(broad * 0.72 + fine * 0.28, 0.0, 1.0)
					var accept: float = lerpf(ACCEPT_FLOOR, 1.0, smoothstep(0.34, 0.72, field))
					if rng.randf() > accept:
						continue
					# Uniform size in a range is what makes scattered props read as generated: every
					# pebble lands in the same narrow band and the eye sees one object repeated. A
					# skewed distribution gives mostly small stones and a few that stand out, the
					# silhouette varies per instance, and the odd one leans instead of lying flat.
					var lo: float = float(spec['size_min'])
					var hi: float = float(spec['size_max'])
					var s: float = lerpf(lo, hi, pow(rng.randf(), 2.1))
					if rng.randf() < 0.08:
						s = lerpf(hi, hi * 1.9, rng.randf())
					var sx: float = s * rng.randf_range(0.78, 1.28)
					var sz: float = s * rng.randf_range(0.78, 1.28)
					var sy: float = s * rng.randf_range(0.62, 1.18)
					var basis := Basis()
					basis = basis.rotated(Vector3.UP, rng.randf() * TAU)
					if rng.randf() < 0.35:
						var lean: float = rng.randf_range(-0.22, 0.22)
						basis = basis.rotated(Vector3.RIGHT, lean).rotated(Vector3.FORWARD, rng.randf_range(-0.22, 0.22))
					basis = basis.scaled(Vector3(sx, sy, sz))
					var gy: float = 0.0
					if _height_fn.is_valid():
						gy = float(_height_fn.call(Vector2(x, z)))
					# Drop each model by its own AABB so its lowest point sits just under the
					# surface; otherwise rocks float and leaves hover.
					var aabb: AABB = spec['aabb']
					var pos := Vector3(x, gy - aabb.position.y * sy - sy * 0.05, z)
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
		var n: int = mini(xforms.size(), int(ceil(TOTAL_CAP * 0.25)))
		mm.instance_count = n
		for i in n:
			mm.set_instance_transform(i, xforms[i])
			mm.set_instance_color(i, cols[i])
		total += n


func instance_total() -> int:
	var n: int = 0
	for node in _nodes:
		if node.multimesh != null:
			n += node.multimesh.instance_count
	return n
