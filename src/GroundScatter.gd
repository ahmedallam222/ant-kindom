extends Node3D
## Mid-range ground dressing: the 5 to 20 metre band around the garden used to be bare soil, which is
## what made the frame read as empty between the ant and the horizon. This scatters small stones,
## pebbles, twigs and tufts there with MultiMesh, so the cost is a handful of draw calls and the
## eye has something to land on between the player and the skyline.
##
## Mobile budget: everything is one MultiMesh per group, instance counts are capped, and the meshes
## are real low-poly props from the pack rather than primitives. Nothing here casts shadows or moves.

const ModelLib = preload('res://src/ModelLib.gd')
const CENTRE := Vector2(0.0, 12.0)
const INNER := 2.5
const OUTER := 20.0
const TOTAL_CAP := 1100   # hard ceiling, never exceeded whatever the fill
const SCATTER_FILL := 0.45

var _rng := RandomNumberGenerator.new()
var _height_fn: Callable = Callable()
var _groups: Array[MultiMeshInstance3D] = []


func build(seed_value: int, density_scale: float = 1.0, height_fn: Callable = Callable()) -> void:
	_rng.seed = seed_value * 7919 + 31
	_height_fn = height_fn
	var cap: int = int(float(TOTAL_CAP) * SCATTER_FILL * clampf(density_scale, 0.2, 1.5))
	# Four groups, weighted so the ground reads as scattered rather than seeded.
	# Real models only: a sharp-edged box is the clearest "not finished" sign there is, and the pack
	# already holds rocks, leaves, pinecones and tufts at world scale. Triangle counts are per
	# instance, so the heavy ones get small counts to keep the whole field under ~500k triangles.
	_make_model_group("Rocks", "mossy_rock", int(cap * 0.20), 0.35, 0.95)          # 240 tris, 32-86 cm
	_make_model_group("Pebbles", "mossy_rock", int(cap * 0.26), 0.12, 0.32)        # 240 tris, 11-29 cm
	_make_model_group("Leaves", "fallen_leaf", int(cap * 0.20), 0.20, 0.45)        # 638 tris, 14-57 cm
	_make_model_group("Tufts", "clover_quaternius", int(cap * 0.18), 0.80, 1.70)   # 615 tris, 10-31 cm
	_make_model_group("Pinecones", "pinecone", int(cap * 0.04), 0.35, 0.60)        # 2768 tris
	_make_model_group("Acorns", "acorn", int(cap * 0.12), 0.25, 0.45)              # 348 tris



func _make_model_group(label: String, model_id: String, count: int, scale_min: float, scale_max: float) -> void:
	var mesh: Mesh = ModelLib.mesh_of(model_id)
	if mesh == null:
		push_warning('GroundScatter: missing model ' + model_id)
		return
	_make_group(label, mesh, count, scale_min, scale_max)


func _make_group(label: String, mesh: Mesh, count: int, size_min: float, size_max: float) -> void:
	if count <= 0:
		return
	var aabb: AABB = mesh.get_aabb()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	var placed: int = 0
	var tries: int = 0
	while placed < count and tries < count * 30:
		tries += 1
		# Annulus around the garden centre, with a noise gate so the scatter clumps instead of
		# spreading into an even carpet.
		var ang: float = _rng.randf() * TAU
		# Biased towards the camera: pixels per square metre fall off fast, so an even area
		# distribution spends most instances where they are a few pixels wide.
		var t: float = pow(_rng.randf(), 1.35)
		var r: float = lerpf(INNER, OUTER, t)
		var x: float = CENTRE.x + cos(ang) * r
		var z: float = CENTRE.y + sin(ang) * r
		var clump: float = _rng.randf()
		var gate: float = 0.35 + 0.65 * (sin(x * 0.21) * cos(z * 0.17) * 0.5 + 0.5)
		# Denser close in: the far half of the band keeps only the stronger clumps.
		var near: float = 1.0 - smoothstep(INNER, OUTER, r) * 0.35
		if clump > gate * near:
			continue
		var s: float = _rng.randf_range(size_min, size_max)
		var sy: float = s * _rng.randf_range(0.85, 1.15)
		var basis := Basis()
		basis = basis.rotated(Vector3.UP, _rng.randf() * TAU)
		basis = basis.scaled(Vector3(s, sy, s))
		# Sit on the real ground: the terrain has ruts, and a piece placed at y=0 disappears under them.
		var gy: float = 0.0
		if _height_fn.is_valid():
			gy = float(_height_fn.call(Vector2(x, z)))
		# The models are not origin-centred: drop each one so its own lowest point sits just
		# under the surface, otherwise rocks float and leaves hover.
		var pos := Vector3(x, gy - aabb.position.y * sy - sy * 0.05, z)
		mm.set_instance_transform(placed, Transform3D(basis, pos))
		placed += 1
	mm.instance_count = placed
	var inst := MultiMeshInstance3D.new()
	inst.name = label
	inst.multimesh = mm
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)
	_groups.append(inst)


func instance_total() -> int:
	var n: int = 0
	for g in _groups:
		n += g.multimesh.instance_count
	return n
