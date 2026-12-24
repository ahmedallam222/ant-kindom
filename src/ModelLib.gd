extends RefCounted
# Central glTF loader for Blender-authored models. Caches PackedScene assets,
# instantiates them with a safe primitive fallback, and keeps GL Compatibility
# materials readable (shadows on, alpha where the source mesh already uses it).

const PATHS := {
	'honey_jar': 'res://assets/models/landmarks/honey_jar.glb',
	'wristwatch': 'res://assets/models/landmarks/wristwatch.glb',
	'bottle_cap': 'res://assets/models/landmarks/bottle_cap.glb',
	'toy_blocks': 'res://assets/models/landmarks/toy_blocks.glb',
	'ant_hero': 'res://assets/models/ants/ant_hero.glb',
	'ant_guard': 'res://assets/models/ants/ant_guard.glb',
	'ant_scout': 'res://assets/models/ants/ant_scout.glb',
	'ant_medic': 'res://assets/models/ants/ant_medic.glb',
	'ant_red_rival': 'res://assets/models/ants/ant_red_rival.glb',
	'boss_orchid_mantis': 'res://assets/models/creatures/boss_orchid_mantis.glb',
	'boss_pond_frog': 'res://assets/models/creatures/boss_pond_frog.glb',
	'jumping_spider': 'res://assets/models/creatures/jumping_spider.glb',
	'rhino_beetle': 'res://assets/models/creatures/rhino_beetle.glb',
	'wasp': 'res://assets/models/creatures/wasp.glb',
	'ladybug': 'res://assets/models/creatures/ladybug.glb',
	'aphid': 'res://assets/models/creatures/aphid.glb',
	'snail': 'res://assets/models/creatures/snail.glb',
	'pill_bug': 'res://assets/models/creatures/pill_bug.glb',
	'caterpillar': 'res://assets/models/creatures/caterpillar.glb',
	'acorn': 'res://assets/models/props/acorn.glb',
	'mushroom_cluster': 'res://assets/models/props/mushroom_cluster.glb',
	'fallen_leaf': 'res://assets/models/props/fallen_leaf.glb',
	'pinecone': 'res://assets/models/props/pinecone.glb',
	'mossy_rock': 'res://assets/models/props/mossy_rock.glb',
	'twig_arch': 'res://assets/models/props/twig_arch.glb',
}

const ANT_KIND := {
	'player': 'ant_hero',
	'nova': 'ant_hero',
	'worker': 'ant_hero',
	'queen': 'ant_hero',
	'guard': 'ant_guard',
	'scout': 'ant_scout',
	'nurse': 'ant_medic',
	'medic': 'ant_medic',
	'red': 'ant_red_rival',
	'spider': 'jumping_spider',
}

const Detail = preload('res://src/DetailMaps.gd')
const GROUNDED := ['ant_hero', 'ant_guard', 'ant_scout', 'ant_medic', 'ant_red_rival', 'boss_orchid_mantis', 'boss_pond_frog', 'jumping_spider', 'rhino_beetle', 'ladybug', 'aphid', 'snail', 'pill_bug', 'caterpillar']

static var _scenes: Dictionary = {}
static var _meshes: Dictionary = {}


static func path_of(id: String) -> String:
	return String(PATHS.get(id, ''))


static func ids() -> Array:
	return PATHS.keys()


static func has_model(id: String) -> bool:
	var p := path_of(id)
	return p != '' and scene_of(id) != null


static func scene_of(id: String) -> PackedScene:
	if _scenes.has(id):
		return _scenes[id] as PackedScene
	var p := path_of(id)
	if p == '':
		return null
	if not ResourceLoader.exists(p):
		return null
	var packed: PackedScene = load(p) as PackedScene
	if packed != null:
		_scenes[id] = packed
	return packed


static func instantiate(id: String, scale: float = 1.0, yaw_deg: float = 0.0) -> Node3D:
	var packed := scene_of(id)
	var root := Node3D.new()
	root.name = 'Model_' + id
	root.set_meta('model_id', id)
	if packed == null:
		root.set_meta('model_fallback', true)
		var mi := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.2
		sph.height = 0.4
		mi.mesh = sph
		root.add_child(mi)
		root.scale = Vector3.ONE * scale
		return root
	var inst: Node = packed.instantiate()
	root.add_child(inst)
	root.scale = Vector3.ONE * scale
	root.rotation_degrees.y = yaw_deg
	_prepare(root, id)
	if id in GROUNDED:
		_ground_shadow(root)
	root.set_meta('model_fallback', false)
	return root


static func instantiate_ant(kind: String, scale: float = 1.0) -> Node3D:
	var id := String(ANT_KIND.get(kind, 'ant_hero'))
	return instantiate(id, scale)


static func _local_xform(node: Node, root: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur != root:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf


static func _collect_mesh_instances(node: Node, out: Array) -> void:
	if node is MeshInstance3D and node.name != 'ContactShadow':
		out.append(node)
	for child in node.get_children():
		_collect_mesh_instances(child, out)


static func _combine_meshes(root: Node) -> Mesh:
	var instances: Array = []
	_collect_mesh_instances(root, instances)
	var tools: Dictionary = {}
	var order: Array = []
	for item in instances:
		var mi := item as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var xf := _local_xform(mi, root)
		for i in mi.mesh.get_surface_count():
			var mat: Material = mi.get_active_material(i)
			var key: Variant = mat if mat != null else 0
			if not tools.has(key):
				var fresh := SurfaceTool.new()
				fresh.begin(Mesh.PRIMITIVE_TRIANGLES)
				if mat != null:
					fresh.set_material(mat)
				tools[key] = fresh
				order.append(key)
			var st: SurfaceTool = tools[key]
			st.append_from(mi.mesh, i, xf)
	if order.is_empty():
		return null
	var combined := ArrayMesh.new()
	for key in order:
		var st: SurfaceTool = tools[key]
		st.commit(combined)
	return combined


static func mesh_of(id: String) -> Mesh:
	if _meshes.has(id):
		return _meshes[id] as Mesh
	var inst := instantiate(id)
	var mesh := _combine_meshes(inst)
	inst.free()
	if mesh != null:
		_meshes[id] = mesh
	return mesh


static func triangle_count(node: Node) -> int:
	var total := 0
	if node is MeshInstance3D:
		var mesh: Mesh = (node as MeshInstance3D).mesh
		if mesh != null:
			for i in mesh.get_surface_count():
				var arr: Array = mesh.surface_get_arrays(i)
				if arr.size() > Mesh.ARRAY_INDEX and arr[Mesh.ARRAY_INDEX] != null:
					total += int(arr[Mesh.ARRAY_INDEX].size() / 3)
				elif arr.size() > Mesh.ARRAY_VERTEX and arr[Mesh.ARRAY_VERTEX] != null:
					total += int(arr[Mesh.ARRAY_VERTEX].size() / 3)
	for child in node.get_children():
		total += triangle_count(child)
	return total


static func find_named(node: Node, name: String) -> Node:
	if node.name == name:
		return node
	return node.find_child(name, true, false)


static func _ground_shadow(root: Node3D) -> void:
	var instances: Array = []
	_collect_mesh_instances(root, instances)
	var box := AABB()
	for item: MeshInstance3D in instances:
		var part: AABB = _local_xform(item, root) * item.get_aabb()
		box = part if box.size == Vector3.ZERO else box.merge(part)
	var shadow := Detail.contact_shadow(box.size.x * 0.95, box.size.z * 0.95)
	shadow.position = Vector3(box.get_center().x, maxf(box.position.y, 0.0) + 0.015, box.get_center().z)
	root.add_child(shadow)


static func _prepare(node: Node, id: String) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				var mat: Material = mi.get_active_material(i)
				if mat is BaseMaterial3D:
					var bm := mat as BaseMaterial3D
					Detail.apply(bm, id)
					var mesh_name := String(mi.name).to_lower()
					var glassy := mesh_name.contains('glass') or mesh_name.contains('crystal')
					var winged := mesh_name.contains('wing')
					# GL Compatibility has no environment probe, so high metallic reads as black.
					if bm.metallic > 0.18:
						bm.metallic = 0.08
						bm.roughness = minf(bm.roughness, 0.32)
						bm.albedo_color = bm.albedo_color.lightened(0.08)
					if glassy or winged or bm.albedo_color.a < 0.98:
						bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
						bm.cull_mode = BaseMaterial3D.CULL_DISABLED
						if glassy:
							bm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
							bm.albedo_color = Color(0.78, 0.92, 0.9, 0.5)
							bm.roughness = 0.06
							mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						elif winged:
							bm.albedo_color.a = clampf(bm.albedo_color.a, 0.32, 0.55)
							mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_prepare(child, id)
