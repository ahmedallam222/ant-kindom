extends SceneTree

const DT: float = 1.0 / 60.0

func _initialize() -> void:
	call_deferred("go")

func _advance_preview(game: Node) -> void:
	var preview: float = float(game.get("preview"))
	game.set("preview", preview + DT)
	game.call("_process", DT)

func _parent_path(node: Node) -> String:
	var names: PackedStringArray = PackedStringArray()
	var parent: Node = node.get_parent()
	while parent != null:
		names.append(String(parent.name))
		parent = parent.get_parent()
	names.reverse()
	return "/".join(names)

func go() -> void:
	var w: int = 960
	var h: int = 540
	var size_text: String = OS.get_environment("SIZE")
	var size_parts: PackedStringArray = size_text.split(",")
	if size_parts.size() == 2:
		w = int(size_parts[0])
		h = int(size_parts[1])
	root.size = Vector2i(w, h)

	var packed: PackedScene = load("res://Main.tscn") as PackedScene
	if packed == null:
		print("SH | no_scene")
		print("DONE")
		quit(0)
		return
	var game: Node = packed.instantiate()
	if game == null:
		print("SH | no_game")
		print("DONE")
		quit(0)
		return
	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(float(w), float(h))

	for i: int in range(90):
		_advance_preview(game)

	game.call("command", "slot0")

	var target: Vector2 = Vector2(9.0, 4.0)
	var pos_text: String = OS.get_environment("POS")
	var pos_parts: PackedStringArray = pos_text.split(",")
	if pos_parts.size() == 2:
		target = Vector2(float(pos_parts[0]), float(pos_parts[1]))
	var step_count: int = 40
	var steps_text: String = OS.get_environment("STEPS")
	if not steps_text.is_empty():
		step_count = int(steps_text)

	var sim: Object = game.get("s") as Object
	for i: int in range(step_count):
		if sim != null:
			var p_value: Variant = sim.get("p")
			var current: Vector2 = target
			if p_value is Vector2:
				current = p_value
			sim.set("p", current.lerp(target, 0.2))
			sim.call("tick", DT, Vector2.ZERO, false, 0.0)
		_advance_preview(game)

	if ui != null:
		ui.set("mode", "play")
	if sim != null:
		sim.set("inside", false)
		sim.set("deep", false)
		sim.set("zone", 0)
		sim.set("hp", 100.0)
	for i: int in range(40):
		_advance_preview(game)

	var cam: Camera3D = game.get("cam") as Camera3D
	if cam == null:
		print("SH | no_camera")
		quit(0)
		return
	var cam_pos: Vector3 = cam.global_position
	print("SH | cam=(%.2f, %.2f, %.2f) pos=%s" % [cam_pos.x, cam_pos.y, cam_pos.z, OS.get_environment("POS")])

	var above_count: int = 0
	var mesh_nodes: Array[Node] = game.find_children("*", "MeshInstance3D", true, false)
	for child: Node in mesh_nodes:
		var node: MeshInstance3D = child as MeshInstance3D
		if node == null or not node.is_visible_in_tree():
			continue
		var mesh: Mesh = node.mesh
		if mesh == null:
			continue
		var local_box: AABB = mesh.get_aabb()
		var box: AABB = node.global_transform * local_box
		if box.position.y > cam_pos.y and cam_pos.x >= box.position.x and cam_pos.x <= box.end.x and cam_pos.z >= box.position.z and cam_pos.z <= box.end.z:
			var box_size: Vector3 = box.size
			print("SH | above %s | path=%s | size=(%.2f, %.2f, %.2f) | bottom_y=%.2f | cast_shadow=%d" % [node.name, _parent_path(node), box_size.x, box_size.y, box_size.z, box.position.y, node.cast_shadow])
			above_count += 1
			if above_count >= 10:
				break

	var light_nodes: Array[Node] = root.find_children("*", "DirectionalLight3D", true, false)
	for child: Node in light_nodes:
		var light: DirectionalLight3D = child as DirectionalLight3D
		if light == null:
			continue
		print("SH | light %s | energy=%.2f | shadow=%s" % [light.name, light.light_energy, str(light.shadow_enabled)])

	if OS.get_environment("NOSHADOW") == "1":
		for child: Node in light_nodes:
			var light: DirectionalLight3D = child as DirectionalLight3D
			if light != null:
				light.shadow_enabled = false
		print("SH | shadows_off")
		for i: int in range(5):
			if sim != null:
				sim.call("tick", DT, Vector2.ZERO, false, 0.0)
			_advance_preview(game)

	if ui != null:
		ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw

	var viewport_texture: ViewportTexture = root.get_texture()
	if viewport_texture == null:
		print("SH | no_texture")
		print("DONE")
		quit(0)
		return
	var img: Image = viewport_texture.get_image()
	if img == null:
		print("SH | no_image")
		print("DONE")
		quit(0)
		return

	var out_path: String = OS.get_environment("OUT")
	if out_path.is_empty():
		out_path = "/downloads/probe_shadow.png"
	img.save_png(out_path)

	var width: int = img.get_width()
	var height: int = img.get_height()
	var sum: float = 0.0
	var maximum: float = 0.0
	var black_count: int = 0
	var sample_count: int = 0
	var pixel_index: int = 0
	for y: int in range(height):
		for x: int in range(width):
			if pixel_index % 4 == 0:
				var color: Color = img.get_pixel(x, y)
				var value: float = (color.r + color.g + color.b) / 3.0
				sum += value
				maximum = maxf(maximum, value)
				if value < 0.02:
					black_count += 1
				sample_count += 1
			pixel_index += 1

	var mean: float = 0.0
	var black_frac: float = 0.0
	if sample_count > 0:
		mean = sum / float(sample_count)
		black_frac = float(black_count) / float(sample_count)
	print("PIX | w=%d h=%d black_frac=%.4f mean=%.4f max=%.4f" % [width, height, black_frac, mean, maximum])
	print("DONE")
	quit(0)
