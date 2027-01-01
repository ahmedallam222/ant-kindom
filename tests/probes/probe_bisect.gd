extends SceneTree

func _initialize() -> void:
	call_deferred("go")

func _sort_nodes_by_name(a: Node, b: Node) -> bool:
	return String(a.name) < String(b.name)

func _advance(game: Node) -> void:
	var preview_value: Variant = game.get("preview")
	var preview: float = 0.0
	if preview_value != null:
		preview = float(preview_value)
	game.set("preview", preview + 1.0 / 60.0)
	game.call("_process", 1.0 / 60.0)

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

	var packed: PackedScene = load("res://Main.tscn") as PackedScene
	if packed == null:
		print("B | no_main")
		quit(0)
		return
	var game: Node = packed.instantiate()
	if game == null:
		print("B | no_game")
		quit(0)
		return
	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(w, h)

	for i in range(90):
		_advance(game)

	game.call("command", "slot0")

	var pos_text: String = OS.get_environment("POS")
	if pos_text.is_empty():
		pos_text = "9,4"
	var pos_parts: PackedStringArray = pos_text.split(",")
	var target: Vector2 = Vector2(9.0, 4.0)
	if pos_parts.size() >= 2:
		target = Vector2(float(pos_parts[0]), float(pos_parts[1]))

	var steps: int = 40
	var steps_text: String = OS.get_environment("STEPS")
	if not steps_text.is_empty():
		steps = int(steps_text)

	var sim: Object = game.get("s") as Object
	if sim == null:
		print("B | no_sim")
		quit(0)
		return

	for step in range(steps):
		var p_value: Variant = sim.get("p")
		var current: Vector2 = target
		if p_value is Vector2:
			current = p_value
		sim.set("p", current.lerp(target, 0.2))
		sim.call("tick", 1.0 / 60.0, Vector2.ZERO, false, 0.0)
		_advance(game)

	if ui != null:
		ui.set("mode", "play")
	sim.set("inside", false)
	sim.set("deep", false)
	sim.set("zone", 0)
	sim.set("hp", 100.0)

	for i in range(40):
		_advance(game)

	var cam: Camera3D = game.get("cam") as Camera3D
	if cam == null:
		print("B | no_camera")
		quit(0)
		return
	game.set_process(false)
	cam.set_process(false)
	print("B | cam=(%.2f, %.2f, %.2f) stopped" % [cam.global_position.x, cam.global_position.y, cam.global_position.z])

	var meshes: Array[Node] = []
	var found: Array[Node] = game.find_children("*", "MeshInstance3D", true, false)
	for child: Node in found:
		var mesh: MeshInstance3D = child as MeshInstance3D
		if mesh != null and mesh.is_visible_in_tree():
			meshes.append(mesh)
	meshes.sort_custom(Callable(self, "_sort_nodes_by_name"))
	print("B | visible=%d" % meshes.size())

	var start_value: int = 0
	var end_value: int = 0
	var start_text: String = OS.get_environment("START")
	var end_text: String = OS.get_environment("END")
	if not start_text.is_empty():
		start_value = int(start_text)
	if not end_text.is_empty():
		end_value = int(end_text)

	if end_value > start_value:
		var first: int = clampi(start_value, 0, meshes.size())
		var last: int = clampi(end_value, 0, meshes.size())
		for index in range(first, last):
			var mesh: MeshInstance3D = meshes[index] as MeshInstance3D
			if mesh != null:
				mesh.visible = false
		print("B | hid range=%d..%d" % [start_value, end_value])

	if ui != null:
		ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw

	var texture: ViewportTexture = root.get_texture()
	if texture == null:
		print("B | no_texture")
		quit(0)
		return
	var img: Image = texture.get_image()
	if img == null:
		print("B | no_image")
		quit(0)
		return

	var out_path: String = OS.get_environment("OUT")
	if out_path.is_empty():
		out_path = "/downloads/probe_bisect.png"
	var save_error: Error = img.save_png(out_path)
	if save_error != OK:
		print("B | save_error=%d" % save_error)

	var image_w: int = img.get_width()
	var image_h: int = img.get_height()
	var total: int = image_w * image_h
	if total <= 0:
		print("B | empty_image")
		quit(0)
		return

	var sum: float = 0.0
	var max_value: float = 0.0
	var black_count: int = 0
	var top_sum: float = 0.0
	var top_height: int = maxi(1, image_h / 3)

	for y in range(image_h):
		for x in range(image_w):
			var color: Color = img.get_pixel(x, y)
			var value: float = (color.r + color.g + color.b) / 3.0
			sum += value
			max_value = maxf(max_value, value)
			if value < 0.02:
				black_count += 1
			if y < top_height:
				top_sum += value

	var black_fraction: float = float(black_count) / float(total)
	var mean: float = sum / float(total)
	var top_count: int = top_height * image_w
	var top_mean: float = top_sum / float(maxi(top_count, 1))
	print("PIX | w=%d h=%d black_frac=%.4f mean=%.4f max=%.4f top=%.4f" % [image_w, image_h, black_fraction, mean, max_value, top_mean])
	print("DONE")
	quit(0)
