extends SceneTree

func _initialize() -> void:
	call_deferred("go")

func go() -> void:
	var size_text: String = OS.get_environment("SIZE")
	if size_text.is_empty():
		size_text = "960,540"
	var size_parts: PackedStringArray = size_text.split(",")
	var w: int = 960
	var h: int = 540
	if size_parts.size() >= 2:
		w = int(size_parts[0])
		h = int(size_parts[1])
	root.size = Vector2i(w, h)

	var scene: PackedScene = load("res://Main.tscn") as PackedScene
	if scene == null:
		quit(0)
		return
	var game: Node = scene.instantiate()
	if game == null:
		quit(0)
		return
	root.add_child(game)
	game.set_physics_process(false)
	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(w, h)

	for i in range(90):
		game.set("preview", float(game.get("preview")) + 1.0 / 60.0)
		game.call("_process", 1.0 / 60.0)

	game.call("command", "slot0")

	var pos_text: String = OS.get_environment("POS")
	if pos_text.is_empty():
		pos_text = "9,4"
	var pos_parts: PackedStringArray = pos_text.split(",")
	var target: Vector2 = Vector2(9.0, 4.0)
	if pos_parts.size() >= 2:
		target = Vector2(pos_parts[0].to_float(), pos_parts[1].to_float())
	var steps: int = 40
	var steps_text: String = OS.get_environment("STEPS")
	if not steps_text.is_empty():
		steps = maxi(1, int(steps_text))

	var sim: Object = game.get("s") as Object
	if sim == null:
		quit(0)
		return
	for step in range(steps):
		var from_pos: Vector2 = sim.get("p")
		sim.set("p", from_pos.lerp(target, float(step + 1) / float(steps)))
		sim.call("tick", 1.0 / 60.0, Vector2.ZERO, false, 0.0)
		game.set("preview", float(game.get("preview")) + 1.0 / 60.0)
		game.call("_process", 1.0 / 60.0)

	if ui != null:
		ui.set("mode", "play")
	sim.set("inside", false)
	sim.set("deep", false)
	sim.set("zone", 0)
	sim.set("hp", 100.0)
	for i in range(40):
		game.set("preview", float(game.get("preview")) + 1.0 / 60.0)
		game.call("_process", 1.0 / 60.0)

	var cam: Camera3D = game.get("cam") as Camera3D
	if cam == null:
		print("DEW | no_camera")
		quit(0)
		return
	var cam_pos: Vector3 = cam.global_position
	print("DEW | cam=(%.2f, %.2f, %.2f) pos=%s" % [cam_pos.x, cam_pos.y, cam_pos.z, OS.get_environment("POS")])

	var found: Array[Node] = game.find_children("*", "MultiMeshInstance3D", true, false)
	var containing_nodes: Array[MultiMeshInstance3D] = []
	var total: int = 0
	var containing: int = 0
	for raw_node in found:
		var mm_node: MultiMeshInstance3D = raw_node as MultiMeshInstance3D
		if mm_node == null:
			continue
		var multi: MultiMesh = mm_node.multimesh
		if multi == null:
			continue
		var box: AABB = mm_node.global_transform * multi.get_aabb()
		var contains_cam: bool = box.has_point(cam_pos)
		var path: String = ""
		var parent: Node = mm_node.get_parent()
		while parent != null and parent != game:
			path = str(parent.name) + ("/" + path if not path.is_empty() else "")
			parent = parent.get_parent()
		var box_size: Vector3 = box.size
		print("DEW | name=%s | path=%s | size=(%.2f, %.2f, %.2f) | contains_cam=%s | visible=%s" % [mm_node.name, path, box_size.x, box_size.y, box_size.z, contains_cam, mm_node.visible])
		total += 1
		if contains_cam:
			containing += 1
			containing_nodes.append(mm_node)
	print("DEW | total=%d containing=%d" % [total, containing])

	if OS.get_environment("HIDE") == "1":
		for mm_node in containing_nodes:
			if mm_node == null:
				continue
			mm_node.visible = false
			print("DEW | hidden %s" % [mm_node.name])
		for i in range(5):
			game.set("preview", float(game.get("preview")) + 1.0 / 60.0)
			game.call("_process", 1.0 / 60.0)

	if ui != null:
		ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var texture: ViewportTexture = root.get_texture()
	if texture == null:
		quit(0)
		return
	var img: Image = texture.get_image()
	if img == null:
		quit(0)
		return
	var out_path: String = OS.get_environment("OUT")
	if out_path.is_empty():
		out_path = "/downloads/probe_dew.png"
	img.save_png(out_path)

	var img_w: int = img.get_width()
	var img_h: int = img.get_height()
	var samples: int = 0
	var black: int = 0
	var luminance_sum: float = 0.0
	var max_luminance: float = 0.0
	for y in range(img_h):
		for x in range(0, img_w, 4):
			var color: Color = img.get_pixel(x, y)
			var luminance: float = color.r * 0.2126 + color.g * 0.7152 + color.b * 0.0722
			if luminance < 0.02:
				black += 1
			luminance_sum += luminance
			max_luminance = maxf(max_luminance, luminance)
			samples += 1
	var divisor: float = float(maxi(samples, 1))
	var black_frac: float = float(black) / divisor
	var mean_luminance: float = luminance_sum / divisor
	print("PIX | w=%d h=%d black_frac=%.4f mean=%.4f max=%.4f" % [img_w, img_h, black_frac, mean_luminance, max_luminance])
	print("DONE")
	quit(0)
