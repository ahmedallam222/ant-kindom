extends SceneTree
const WorldEvents = preload('res://src/WorldEvents.gd')

func _initialize() -> void:
	call_deferred("go")

func go() -> void:
	var size_text: String = OS.get_environment("SIZE")
	if size_text.is_empty():
		size_text = "960,540"
	var size_parts: PackedStringArray = size_text.split(",")
	var w: int = int(size_parts[0].to_float())
	var h: int = int(size_parts[1].to_float())
	root.size = Vector2i(w, h)
	var game = load("res://Main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.ui.size = Vector2(float(w), float(h))

	for i in range(90):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)

	# Restore the exact initial outdoor state before the second live phase.
	game.command("slot0")
	var pos_text: String = OS.get_environment("POS")
	if pos_text.is_empty():
		pos_text = "-9,12"
	var pos_parts: PackedStringArray = pos_text.split(",")
	var target_pos: Vector2 = Vector2(pos_parts[0].to_float(), pos_parts[1].to_float())
	var from_pos: Vector2 = game.s.p
	var steps_text: String = OS.get_environment("STEPS")
	var steps: int = int(steps_text.to_int()) if not steps_text.is_empty() else 40
	for step in range(steps):
		game.s.p = from_pos.lerp(target_pos, float(step + 1) / float(steps))
		game.s.tick(1.0 / 60.0, Vector2.ZERO, false, 0.0)
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
	var rain_on: bool = OS.get_environment("RAIN") == "1"
	if rain_on:
		game.s.overcast = 1
		WorldEvents.force_weather(game.s, "rainstorm_flood")
	game.ui.mode = "play"
	game.s.inside = OS.get_environment("INSIDE") == "1"
	game.s.deep = false
	game.s.zone = 0
	game.s.hp = 100.0
	for i in range(40):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)

	# Hold the restored state, then draw and capture exactly one frame.
	print("DIAG | zone=%d sea=%s deep=%s inside=%s cam=%s" % [int(game.s.zone), str(game.s.atlas.sea.active), str(game.s.deep), str(game.s.inside), str(game.cam.global_position)])
	var cam_node: Camera3D = game.cam
	if cam_node != null and cam_node.environment != null:
		print("DIAG | env bg=%d fog=%.3f ambient=%.3f" % [int(cam_node.environment.background_mode), float(cam_node.environment.fog_density), float(cam_node.environment.ambient_light_energy)])
	var hidden_names: Array[String] = []
	for node in game.find_children("*", "Node3D", true, false):
		var n3: Node3D = node as Node3D
		if n3 == null:
			continue
		if not n3.visible:
			hidden_names.append(String(n3.name))
	print("DIAG | hidden_count=%d hidden=%s" % [hidden_names.size(), ",".join(hidden_names.slice(0, 24))])
	var cam_pos: Vector3 = game.cam.global_position
	var inside_count: int = 0
	for node in game.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		if not mi.is_visible_in_tree():
			continue
		var box: AABB = mi.global_transform * mi.get_aabb()
		if box.has_point(cam_pos):
			inside_count += 1
			var chain: String = ""
			var parent: Node = mi.get_parent()
			while parent != null:
				chain = String(parent.name) + "/" + chain if not chain.is_empty() else String(parent.name)
				parent = parent.get_parent()
			if inside_count <= 8:
				print("OCCL | cam_inside %s | %s | size=%.2f,%.2f,%.2f" % [String(mi.name), chain, box.size.x, box.size.y, box.size.z])
	print("OCCL | count=%d cam=(%.2f, %.2f, %.2f)" % [inside_count, cam_pos.x, cam_pos.y, cam_pos.z])
	var hero: Node3D = null
	if game.actors is Dictionary:
		var hero_entry = game.actors.get('hero', null)
		if hero_entry is Node3D:
			hero = hero_entry as Node3D
	if hero != null:
		print("PLAYER | hero=(%.2f, %.2f, %.2f)" % [hero.global_position.x, hero.global_position.y, hero.global_position.z])
	else:
		print("PLAYER | hero=null")
	for node in game.find_children("*", "MeshInstance3D", true, false):
		var chunk: MeshInstance3D = node as MeshInstance3D
		if chunk == null or chunk.mesh == null:
			continue
		if not chunk.is_visible_in_tree():
			continue
		if not String(chunk.name).contains("MeadowChunk"):
			continue
		var mesh_res: Mesh = chunk.mesh
		if mesh_res.get_surface_count() == 0:
			continue
		var arrays: Array = mesh_res.surface_get_arrays(0)
		if arrays.size() <= Mesh.ARRAY_VERTEX or arrays[Mesh.ARRAY_VERTEX] == null:
			continue
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var xform: Transform3D = chunk.global_transform
		var best_y: float = -INF
		var near_count: int = 0
		for v in verts:
			var wv: Vector3 = xform * v
			if absf(wv.x - cam_pos.x) <= 1.2 and absf(wv.z - cam_pos.z) <= 1.2:
				near_count += 1
				best_y = maxf(best_y, wv.y)
		if near_count > 0:
			print("SURF | %s max_y=%.2f near_verts=%d" % [String(chunk.name), best_y, near_count])
	var nearest: Array = []
	for node in game.find_children("*", "MeshInstance3D", true, false):
		var nm: MeshInstance3D = node as MeshInstance3D
		if nm == null or nm.mesh == null:
			continue
		if not nm.is_visible_in_tree():
			continue
		var nd: float = nm.global_position.distance_to(cam_pos)
		nearest.append({'node': nm, 'd': nd})
	nearest.sort_custom(func(a, b): return float(a['d']) < float(b['d']))
	for k in range(mini(10, nearest.size())):
		var entry: Dictionary = nearest[k]
		var nm2: MeshInstance3D = entry['node']
		var ch: String = ""
		var par: Node = nm2.get_parent()
		while par != null:
			ch = String(par.name) + "/" + ch if not ch.is_empty() else String(par.name)
			par = par.get_parent()
		print("NEAR | %2d d=%.2f %s | %s" % [k, float(entry['d']), String(nm2.name), ch])
	if OS.get_environment("MAGENTA") == "1":
		for node in game.find_children("*", "WorldEnvironment", true, false):
			var we: WorldEnvironment = node as WorldEnvironment
			if we == null or we.environment == null:
				continue
			we.environment.background_mode = Environment.BG_COLOR
			we.environment.background_color = Color(1.0, 0.0, 1.0)
			print("ENV | magenta set")
			break
	game.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw

	var texture = root.get_texture()
	if texture == null:
		print("SHOT | no texture")
		quit(0)
		return
	var img: Image = texture.get_image()
	var out_path: String = OS.get_environment("OUT")
	if out_path.is_empty():
		out_path = "/downloads/shot.png"
	img.save_png(out_path)
	print("SHOT | %s size=%dx%d pos=%s rain=%s inside=%s" % [out_path, w, h, pos_text, str(rain_on), str(game.s.inside)])
	quit(0)