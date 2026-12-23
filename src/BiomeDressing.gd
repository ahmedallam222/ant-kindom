extends Node3D
# Dense MultiMesh ground dressing plus visible NPC worker forage trails.
const Models = preload('res://src/ModelLib.gd')
const Look = preload('res://src/MacroLook.gd')
const Biomes = preload('res://src/BiomeRegistry.gd')
const Landmarks = preload('res://src/Landmarks.gd')
var built := false
var _land: Variant = null
var _batches: Array[MultiMeshInstance3D] = []
var _workers: Array[Node3D] = []
var _crumbs: MultiMeshInstance3D
var triangle_count := 0

const GARDEN_PROPS := ['acorn', 'fallen_leaf', 'mossy_rock', 'twig_arch']
const FOREST_PROPS := ['mushroom_cluster', 'pinecone', 'mossy_rock', 'fallen_leaf', 'twig_arch']
const DESERT_PROPS := ['mossy_rock', 'acorn', 'twig_arch']
const MARSH_PROPS := ['fallen_leaf', 'mossy_rock', 'mushroom_cluster']
const CLIFF_PROPS := ['mossy_rock', 'pinecone', 'twig_arch', 'acorn']

func _ground(q: Vector2) -> Vector3:
	if _land != null and _land.has_method('xyz'):
		return _land.call('xyz', q, 0.0)
	return Vector3(q.x, 0.0, q.y)

func _scatter(id: String, count: int, rng: RandomNumberGenerator, area: Rect2, scale: float) -> void:
	var mesh := Models.mesh_of(id)
	if mesh == null:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = count
	mm.mesh = mesh
	var placed := 0
	var guard := 0
	while placed < count and guard < count * 8:
		guard += 1
		var q := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		if q.distance_to(Vector2(0, 18)) < 3.2:
			continue
		var yaw := rng.randf() * TAU
		var sc := scale * rng.randf_range(0.82, 1.22)
		var basis := Basis.from_euler(Vector3(0, yaw, 0)).scaled(Vector3.ONE * sc)
		mm.set_instance_transform(placed, Transform3D(basis, _ground(q)))
		placed += 1
	mm.visible_instance_count = placed
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(inst)
	_batches.append(inst)
	var sample: Node3D = Models.instantiate(id)
	triangle_count += Models.triangle_count(sample) * placed
	sample.free()

func _clutter(count: int, rng: RandomNumberGenerator, area: Rect2, mesh: Mesh, y_off: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = count
	mm.mesh = mesh
	for i in count:
		var q := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		var sc := rng.randf_range(0.7, 1.3)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * sc), _ground(q) + Vector3(0, y_off, 0)))
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	add_child(inst)
	_batches.append(inst)

func build(land: Variant) -> void:
	if built:
		return
	built = true
	_land = land
	var rng := RandomNumberGenerator.new()
	rng.seed = 23023
	_scatter_biome(rng, Rect2(-28, -26, 58, 50), GARDEN_PROPS, 4, 1.05)
	_scatter_biome(rng, Biomes.FOREST_RECT, FOREST_PROPS, 4, 1.15)
	_scatter_biome(rng, Biomes.DESERT_RECT, DESERT_PROPS, 4, 1.0)
	_scatter_biome(rng, Biomes.MARSH_RECT, MARSH_PROPS, 4, 1.05)
	_scatter_biome(rng, Biomes.CLIFF_RECT, CLIFF_PROPS, 3, 1.1)
	_scatter_biome(rng, Rect2(-20, 70, 18, 16), ['acorn', 'mossy_rock', 'fallen_leaf'], 5, 1.2)
	_scatter_biome(rng, Rect2(36, -80, 16, 16), ['mossy_rock', 'pinecone', 'twig_arch'], 5, 1.15)
	_scatter_biome(rng, Rect2(140, 64, 16, 16), ['fallen_leaf', 'mossy_rock'], 5, 1.1)
	_scatter_biome(rng, Rect2(-140, -90, 16, 16), ['pinecone', 'twig_arch', 'mossy_rock'], 5, 1.15)
	var pebble := SphereMesh.new()
	pebble.radius = 0.09
	pebble.height = 0.12
	pebble.radial_segments = 6
	pebble.rings = 3
	_clutter(48, rng, Rect2(-30, -28, 160, 120), pebble, 0.05)
	var twig := CylinderMesh.new()
	twig.top_radius = 0.025
	twig.bottom_radius = 0.03
	twig.height = 0.55
	twig.radial_segments = 5
	_clutter(36, rng, Rect2(-40, -70, 90, 90), twig, 0.08)
	var clover := SphereMesh.new()
	clover.radius = 0.11
	clover.height = 0.08
	_clutter(28, rng, Rect2(-26, -22, 52, 44), clover, 0.04)
	var reed := CylinderMesh.new()
	reed.top_radius = 0.03
	reed.bottom_radius = 0.04
	reed.height = 0.7
	_clutter(24, rng, Biomes.MARSH_RECT, reed, 0.3)
	for i in 8:
		var ant: Node3D = Models.instantiate_ant('worker', 0.72)
		ant.name = 'TrailAnt' + str(i)
		add_child(ant)
		_workers.append(ant)
	var crumb_mm := MultiMesh.new()
	crumb_mm.transform_format = MultiMesh.TRANSFORM_3D
	crumb_mm.instance_count = 8
	var crumb := SphereMesh.new()
	crumb.radius = 0.05
	crumb.height = 0.08
	crumb_mm.mesh = crumb
	_crumbs = MultiMeshInstance3D.new()
	_crumbs.multimesh = crumb_mm
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color('e2c07a')
	_crumbs.material_override = cmat
	add_child(_crumbs)

func _scatter_biome(rng: RandomNumberGenerator, area: Rect2, ids: Array, each: int, scale: float) -> void:
	for id in ids:
		_scatter(String(id), each, rng, area, scale)

func sync(s: Variant, preview: float) -> void:
	if not built:
		return
	visible = s != null and int(s.zone) == 0 and not bool(s.deep) and not bool(s.inside)
	if not visible:
		return
	var fx := int(s.fx) if s.get('fx') != null else 1
	if fx < 0:
		fx = 0 if bool(s.get('low_fx')) else 1
	var budget := int(Look.preset(fx).multimesh_budget)
	for i in _batches.size():
		var mm := _batches[i].multimesh
		if mm != null:
			mm.visible_instance_count = mini(mm.instance_count, budget + 16)
	var nest := Vector2(0, 18)
	var foods: Array[Vector2] = [Vector2(-8, 6.5), Vector2(17, -6), Vector2(1, 0), Vector2(-2.4, 14), Landmarks.HONEY]
	for i in _workers.size():
		var food: Vector2 = foods[i % foods.size()]
		var cycle := fposmod(preview * 0.18 + float(i) * 0.17, 1.0)
		var going_home := cycle > 0.5
		var t := cycle * 2.0 if not going_home else (cycle - 0.5) * 2.0
		var dest := nest.lerp(food, t) if not going_home else food.lerp(nest, t)
		var pos := _ground(dest) + Vector3(0, 0.02, 0)
		_workers[i].position = pos
		var face := (food - nest) if not going_home else (nest - food)
		if face.length_squared() > 0.001:
			_workers[i].rotation.y = atan2(face.x, face.y)
		if _crumbs.multimesh != null:
			var carry := dest.lerp(nest, 0.15) if going_home else dest
			_crumbs.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, _ground(carry) + Vector3(0, 0.12, 0)))
