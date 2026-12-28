extends Node3D
## Ground dressing: the 2 to 20 metre band around the garden used to be bare soil, which is what made
## the frame read as empty between the ant and the horizon. A thinner, larger-scaled far ring carries
## it out to 32 metres so the band does not stop dead under the skyline. This scatters small stones,
## pebbles, twigs and tufts there with MultiMesh, so the cost is a handful of draw calls and the
## eye has something to land on between the player and the skyline.
##
## Mobile budget: everything is one MultiMesh per group, instance counts are capped, and the meshes
## are real low-poly props from the pack rather than primitives. Nothing here casts shadows or moves.

const ModelLib = preload('res://src/ModelLib.gd')
## The soil's own colour, sampled from a rendered frame of the garden (mean of 4,690 dirt pixels:
## sRGB 0.484, 0.284, 0.096). Dressing is tinted from this family rather than left its own albedo:
## a light grey stone on brown soil steals the eye from the ant, which is the one thing that must
## read first. Each instance varies slightly around it, so the scatter is not one flat wash.
const GROUND_TINT := Color(0.484, 0.284, 0.096)
const CENTRE := Vector2(0.0, 12.0)
const INNER := 2.5
const OUTER := 20.0
## Beyond OUTER the band used to stop dead, which left a bare strip under the skyline. A thinner
## far ring carries the dressing out to the treeline; pieces there are scaled up, because at 25 m a
## 20 cm stone is a couple of pixels and would only add noise.
const FAR_OUTER := 32.0
const FAR_SHARE := 0.31
const TOTAL_CAP := 1100   # hard ceiling, never exceeded whatever the fill
const SCATTER_FILL := 0.26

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
	#
	# The ids below are keys of ModelLib's registry, read from src/ModelLib.gd. Never invent one:
	# mesh_of() answers an unknown id with a 0.4 m placeholder, which renders as a white boulder.
	# The first version of this file guessed pebble_01 / stone_01 / dead_branch_01 and the garden
	# came out as a field of them. tests/probe_mesh_sizes.gd prints an id's real size and triangle
	# count before it goes in here.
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
	# The far ring is extra, not a share: the near band keeps the density it was approved at.
	_make_group(label, mesh, int(ceil(float(count) * 1.45)), scale_min, scale_max)


func _make_group(label: String, mesh: Mesh, count: int, size_min: float, size_max: float) -> void:
	if count <= 0:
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
	var aabb: AABB = mesh.get_aabb()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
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
		var far: bool = _rng.randf() < FAR_SHARE
		var t: float = pow(_rng.randf(), 1.35)
		var r: float = lerpf(INNER, OUTER, t)
		if far:
			r = lerpf(OUTER, FAR_OUTER, pow(_rng.randf(), 0.75))
		var x: float = CENTRE.x + cos(ang) * r
		var z: float = CENTRE.y + sin(ang) * r
		# Patchy, not sprinkled: two noise octaves make real bare ground between real clumps.
		# A uniform random rejection gives an even carpet, which the eye reads as noise, not ground.
		var broad: float = sin(x * 0.19 + 1.3) * cos(z * 0.15) * 0.5 + 0.5
		var fine: float = sin(x * 0.57 + z * 0.33) * 0.5 + 0.5
		var field: float = clampf(broad * 0.72 + fine * 0.28, 0.0, 1.0)
		var accept: float = smoothstep(0.34, 0.72, field)
		# Denser close in: the far half of the band keeps only the strongest patches.
		var near: float = 1.0 - smoothstep(INNER, OUTER, r) * 0.45
		if far:
			near = 1.0
		if _rng.randf() > accept * near:
			continue
		var s: float = _rng.randf_range(size_min, size_max)
		if far:
			s *= 2.0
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
		# Same family as the soil, a little lighter or darker piece by piece.
		var v: float = _rng.randf_range(0.82, 1.30)
		var tint := Color(GROUND_TINT.r * v, GROUND_TINT.g * v * _rng.randf_range(0.9, 1.08), GROUND_TINT.b * v)
		mm.set_instance_color(placed, tint)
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
