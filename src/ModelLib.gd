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
	'crown_cap_prop': 'res://assets/models/third_party/ant-kingdom-meshes/models/props/bottle_cap.glb',
	'cattail_clump': 'res://assets/models/third_party/ant-kingdom-meshes/models/reeds/cattail_clump.glb',
	'mushroom_detailed': 'res://assets/models/third_party/ant-kingdom-meshes/models/mushrooms/mushroom_detailed.glb',
	'clover_quaternius': 'res://assets/models/third_party/ant-kingdom-meshes/models/clover/clover_quaternius.glb',
	'wood_sorrel_01': 'res://assets/models/third_party/ant-kingdom-meshes/models/clover/wood_sorrel_01.glb',
	'grass_bermuda_01': 'res://assets/models/third_party/ant-kingdom-meshes/models/grass/grass_bermuda_01.glb',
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
const PBR_LIBRARY_ROOT := 'res://assets/materials/pbr_library/materials/'
const PBR_SET_PREFIXES := {
	'mushroom_cap': 'shared/mushroom_cap/mushroom_cap',
	'mushroom_gills': 'shared/mushroom_gills/mushroom_gills',
	'metal_watch_case': 'shared/metal_watch_case/metal_watch_case',
	'river_reeds': 'river/river_reeds/river_reeds',
	'forest_bark': 'forest/forest_bark/forest_bark',
	'forest_moss': 'forest/forest_moss/forest_moss',
}
const PBR_LIBRARY_MODELS := ['mushroom_detailed', 'cattail_clump', 'crown_cap_prop']
const EMBEDDED_TEXTURE_MODELS := ['clover_quaternius', 'wood_sorrel_01', 'grass_bermuda_01']
static var _library_texture_cache: Dictionary = {}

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
	_apply_pbr_library_materials(root, id)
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


static func _library_texture(set_id: String, channel: String) -> Texture2D:
	var prefix := String(PBR_SET_PREFIXES.get(set_id, ''))
	if prefix == '':
		return null
	var path := PBR_LIBRARY_ROOT + prefix + '_' + channel + '.jpg'
	if _library_texture_cache.has(path):
		return _library_texture_cache[path] as Texture2D
	if not FileAccess.file_exists(path):
		return null
	var texture := load(path) as Texture2D
	if texture != null:
		_library_texture_cache[path] = texture
	return texture


static func _apply_library_map(material: BaseMaterial3D, set_id: String, tint: Color, normal_strength: float, metallic_base: float = -1.0) -> void:
	material.uv1_triplanar = false
	material.uv1_scale = Vector3.ONE
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var albedo := _library_texture(set_id, 'albedo')
	if albedo != null:
		material.albedo_texture = albedo
	material.albedo_color = tint
	var normal := _library_texture(set_id, 'normal')
	if normal != null:
		material.normal_enabled = true
		material.normal_texture = normal
		material.normal_scale = normal_strength
	var roughness := _library_texture(set_id, 'roughness')
	if roughness != null:
		material.roughness_texture = roughness
	var metalness := _library_texture(set_id, 'metalness')
	if metalness != null:
		material.metallic_texture = metalness
		if metallic_base >= 0.0:
			material.metallic = metallic_base
	var ao := _library_texture(set_id, 'ao')
	if ao != null:
		material.ao_enabled = true
		material.ao_texture = ao


static func _apply_pbr_library_materials(root: Node, id: String) -> void:
	var bindings: Dictionary = {}
	match id:
		'mushroom_detailed':
			bindings = {
				'cap_skin': ['mushroom_cap', Color(0.82, 0.49, 0.33), 0.7],
				'gill_cream': ['mushroom_gills', Color(0.98, 0.92, 0.82), 2.5],
				'stem_skin': ['mushroom_cap', Color(0.96, 0.89, 0.76), 0.6],
			}
		'cattail_clump':
			bindings = {
				'reed_stalk': ['river_reeds', Color(0.82, 0.67, 0.42), 0.7],
				'reed_leaf': ['forest_moss', Color(0.67, 0.90, 0.42), 0.65],
				'cattail_head': ['forest_bark', Color(0.72, 0.45, 0.25), 0.7],
			}
		'crown_cap_prop':
			bindings = {
				'cap_metal': ['metal_watch_case', Color(0.68, 0.16, 0.09), 0.55, 0.12],
			}
	if bindings.is_empty() and id != 'crown_cap_prop':
		return
	var instances: Array = []
	_collect_mesh_instances(root, instances)
	for item in instances:
		var mi := item as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var slot := String(mi.name).to_lower()
		if id == 'crown_cap_prop' and slot == 'cap_liner':
			for i in mi.mesh.get_surface_count():
				var liner := mi.get_active_material(i) as BaseMaterial3D
				if liner == null:
					continue
				liner = liner.duplicate(true) as BaseMaterial3D
				liner.albedo_texture = null
				liner.normal_texture = null
				liner.normal_enabled = false
				liner.metallic_texture = null
				liner.metallic = 0.0
				liner.roughness = 0.88
				liner.albedo_color = Color(0.12, 0.085, 0.055)
				mi.set_surface_override_material(i, liner)
		if not bindings.has(slot):
			continue
		var binding: Array = bindings[slot]
		for i in mi.mesh.get_surface_count():
			var source := mi.get_active_material(i) as BaseMaterial3D
			if source == null:
				continue
			var mat := source.duplicate(true) as BaseMaterial3D
			var metallic_base := float(binding[3]) if binding.size() > 3 else -1.0
			_apply_library_map(mat, String(binding[0]), binding[1] as Color, float(binding[2]), metallic_base)
			if id == 'crown_cap_prop' and slot == 'cap_metal':
				# The source metalness/roughness maps are near-black grayscale, not a packed ORM mask.
				# Use scalar values for the red painted-metal finish so the maps don't zero the response.
				mat.metallic_texture = null
				mat.metallic = 0.65
				mat.metallic_specular = 1.0
				mat.roughness_texture = null
				mat.roughness = 0.22
				mat.clearcoat_enabled = true
				mat.clearcoat = 0.8
				mat.clearcoat_roughness = 0.16
			mi.set_surface_override_material(i, mat)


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
					if id not in PBR_LIBRARY_MODELS and id not in EMBEDDED_TEXTURE_MODELS:
						Detail.warm()
						Detail.apply(bm, id)
					var mesh_name := String(mi.name).to_lower()
					if id.begins_with('ant_') and mesh_name.contains('mandible'):
						var mandible := bm.duplicate() as BaseMaterial3D
						mandible.albedo_color = Color(0.36, 0.19, 0.07)
						mi.set_surface_override_material(i, mandible)
						bm = mandible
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
