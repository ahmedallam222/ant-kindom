extends SceneTree


func _initialize() -> void:
	call_deferred("go")


func parse_vec2(text: String, fallback: Vector2) -> Vector2:
	var parts: PackedStringArray = text.split(",")
	if parts.size() < 2:
		return fallback
	return Vector2(parts[0].strip_edges().to_float(), parts[1].strip_edges().to_float())


func advance(game: Node) -> void:
	var dt: float = 1.0 / 60.0
	var preview: float = float(game.get("preview"))
	game.set("preview", preview + dt)
	game.call("_process", dt)


func warm_up(game: Node, iterations: int) -> void:
	for iteration: int in range(iterations):
		advance(game)


func path_from_game(game: Node, node: Node) -> String:
	var names: PackedStringArray = PackedStringArray()
	var current: Node = node
	while current != null:
		names.insert(0, String(current.name))
		if current == game:
			break
		current = current.get_parent()
	return "/".join(names)


func go() -> void:
	var size_text: String = OS.get_environment("SIZE")
	if size_text.is_empty():
		size_text = "960,540"
	var parsed_size: Vector2 = parse_vec2(size_text, Vector2(960.0, 540.0))
	var w: int = int(parsed_size.x)
	var h: int = int(parsed_size.y)
	root.size = Vector2i(w, h)

	var packed: PackedScene = load("res://Main.tscn") as PackedScene
	if packed == null:
		print("OCC | no_scene")
		quit(0)
		return
	var game: Node = packed.instantiate()
	if game == null:
		print("OCC | no_game")
		quit(0)
		return
	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	var s: Object = game.get("s") as Object
	if ui == null or s == null:
		print("OCC | no_ui_or_simulation")
		quit(0)
		return
	ui.size = Vector2(w, h)

	warm_up(game, 90)
	game.call("command", "slot0")

	var pos_text: String = OS.get_environment("POS")
	if pos_text.is_empty():
		pos_text = "9,4"
	var target: Vector2 = parse_vec2(pos_text, Vector2(9.0, 4.0))
	var from_pos: Vector2 = s.get("p")
	var steps: int = 40
	var steps_text: String = OS.get_environment("STEPS")
	if not steps_text.is_empty():
		steps = maxi(1, steps_text.to_int())
	for step: int in range(steps):
		var weight: float = float(step + 1) / float(steps)
		s.set("p", from_pos.lerp(target, weight))
		s.call("tick", 1.0 / 60.0, Vector2.ZERO, false, 0.0)
		advance(game)

	ui.set("mode", "play")
	s.set("inside", false)
	s.set("deep", false)
	s.set("zone", 0)
	s.set("hp", 100.0)
	warm_up(game, 40)

	var cam: Camera3D = game.get("cam") as Camera3D
	if cam == null:
		print("OCC | no_camera")
		quit(0)
		return
	var cam_pos: Vector3 = cam.global_position
	var total: int = 0

	var mesh_nodes: Array[Node] = game.find_children("*", "MeshInstance3D", true, false)
	for child: Node in mesh_nodes:
		var mesh_node: MeshInstance3D = child as MeshInstance3D
		if mesh_node == null or not mesh_node.is_visible_in_tree():
			continue
		var mesh: Mesh = mesh_node.mesh
		if mesh == null:
			continue
		var box: AABB = mesh_node.global_transform * mesh.get_aabb()
		if not box.has_point(cam_pos):
			continue

		var surfaces: int = mesh.get_surface_count()
		var albedo: String = "n/a"
		var cull_disabled: bool = false
		var material: Material = null
		if surfaces > 0:
			material = mesh_node.get_active_material(0)
		var base_material: BaseMaterial3D = material as BaseMaterial3D
		if base_material != null:
			albedo = str(base_material.albedo_color)
			cull_disabled = base_material.cull_mode == BaseMaterial3D.CULL_DISABLED
		var box_size: Vector3 = box.size
		print("OCC | MeshInstance3D | name=%s | path=%s | size=(%.2f, %.2f, %.2f) | surfaces=%d | albedo=%s | cull_disabled=%s" % [mesh_node.name, path_from_game(game, mesh_node), box_size.x, box_size.y, box_size.z, surfaces, albedo, str(cull_disabled)])
		total += 1

	var multimesh_nodes: Array[Node] = game.find_children("*", "MultiMeshInstance3D", true, false)
	for child: Node in multimesh_nodes:
		var multimesh_node: MultiMeshInstance3D = child as MultiMeshInstance3D
		if multimesh_node == null or not multimesh_node.is_visible_in_tree():
			continue
		var multimesh: MultiMesh = multimesh_node.multimesh
		if multimesh == null:
			continue
		var box: AABB = multimesh_node.global_transform * multimesh.get_aabb()
		if not box.has_point(cam_pos):
			continue

		var albedo: String = "n/a"
		var cull_disabled: bool = false
		var material: Material = multimesh_node.material_override
		var source_mesh: Mesh = multimesh.mesh
		if material == null and source_mesh != null and source_mesh.get_surface_count() > 0:
			material = source_mesh.surface_get_material(0)
		var base_material: BaseMaterial3D = material as BaseMaterial3D
		if base_material != null:
			albedo = str(base_material.albedo_color)
			cull_disabled = base_material.cull_mode == BaseMaterial3D.CULL_DISABLED
		var box_size: Vector3 = box.size
		print("OCC | MultiMeshInstance3D | name=%s | path=%s | size=(%.2f, %.2f, %.2f) | surfaces=%d | albedo=%s | cull_disabled=%s" % [multimesh_node.name, path_from_game(game, multimesh_node), box_size.x, box_size.y, box_size.z, 0, albedo, str(cull_disabled)])
		total += 1

	print("OCC | total=%d" % total)
	var fwd: Vector3 = (-cam.global_transform.basis.z).normalized()
	print("OCC | cam=(%.2f, %.2f, %.2f) fwd=(%.2f, %.2f, %.2f)" % [cam_pos.x, cam_pos.y, cam_pos.z, fwd.x, fwd.y, fwd.z])

	var environment_nodes: Array[Node] = game.find_children("*", "WorldEnvironment", true, false)
	var world_environment: WorldEnvironment = null
	for child: Node in environment_nodes:
		world_environment = child as WorldEnvironment
		if world_environment != null:
			break
	if world_environment != null:
		var environment: Environment = world_environment.environment
		if environment != null:
			environment.background_mode = Environment.BG_COLOR
			environment.background_color = Color(1.0, 0.0, 1.0, 1.0)
			print("ENV | magenta")

	ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw

	var texture: ViewportTexture = root.get_texture()
	if texture == null:
		print("PIX | no_texture")
		print("DONE")
		quit(0)
		return
	var img: Image = texture.get_image()
	if img == null or img.is_empty():
		print("PIX | no_image")
		print("DONE")
		quit(0)
		return

	var out_path: String = OS.get_environment("OUT")
	if out_path.is_empty():
		out_path = "/downloads/probe_occ.png"
	img.save_png(out_path)

	var image_w: int = img.get_width()
	var image_h: int = img.get_height()
	var samples: int = 0
	var black: int = 0
	var luminance_sum: float = 0.0
	var luminance_max: float = 0.0
	for y: int in range(image_h):
		for x: int in range(image_w):
			var index: int = y * image_w + x
			if index % 4 != 0:
				continue
			var color: Color = img.get_pixel(x, y)
			var luminance: float = color.get_luminance()
			samples += 1
			if luminance < 0.02:
				black += 1
			luminance_sum += luminance
			luminance_max = maxf(luminance_max, luminance)

	var black_frac: float = 0.0
	var mean: float = 0.0
	if samples > 0:
		black_frac = float(black) / float(samples)
		mean = luminance_sum / float(samples)
	print("PIX | w=%d h=%d black_frac=%.4f mean=%.4f max=%.4f" % [image_w, image_h, black_frac, mean, luminance_max])
	print("DONE")
	quit(0)
