extends SceneTree


func _initialize() -> void:
	call_deferred("go")


func _warm(game: Node, count: int) -> void:
	if game == null:
		return
	for i: int in range(count):
		var preview: float = float(game.get("preview"))
		game.set("preview", preview + 1.0 / 60.0)
		game._process(1.0 / 60.0)


func _advance(game: Node, sim: Object, target: Vector2, move_toward_target: bool) -> void:
	if sim != null:
		if move_toward_target:
			var current: Vector2 = target
			var value: Variant = sim.get("p")
			if value is Vector2:
				current = value as Vector2
			sim.set("p", current.lerp(target, 0.1))
		sim.call("tick", 1.0 / 60.0, Vector2.ZERO, false, 0.0)
	if game != null:
		var preview: float = float(game.get("preview"))
		game.set("preview", preview + 1.0 / 60.0)
		game._process(1.0 / 60.0)


func _record_rect(rect: ColorRect, rects: Array[ColorRect]) -> void:
	if rect == null:
		return
	if not is_instance_valid(rect):
		return
	if not rects.has(rect):
		rects.append(rect)


func _rect_path(node: Node) -> String:
	if node == null:
		return ""
	var parts: PackedStringArray = PackedStringArray()
	var current: Node = node
	while current != null:
		parts.insert(0, String(current.name))
		current = current.get_parent()
	return "/".join(parts)


func go() -> void:
	var w: int = 960
	var h: int = 540
	var size_text: String = OS.get_environment("SIZE")
	if size_text.is_empty():
		size_text = "960,540"
	var size_parts: PackedStringArray = size_text.split(",")
	if size_parts.size() >= 2:
		w = int(size_parts[0])
		h = int(size_parts[1])
	root.size = Vector2i(w, h)

	var packed: PackedScene = load("res://Main.tscn") as PackedScene
	if packed == null:
		print("F | no_scene")
		quit(0)
		return
	var game: Node = packed.instantiate()
	if game == null:
		print("F | no_game")
		quit(0)
		return
	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(float(w), float(h))

	_warm(game, 90)
	game.call("command", "slot0")

	var target: Vector2 = Vector2(9.0, 4.0)
	var pos_text: String = OS.get_environment("POS")
	if pos_text.is_empty():
		pos_text = "9,4"
	var pos_parts: PackedStringArray = pos_text.split(",")
	if pos_parts.size() >= 2:
		target = Vector2(float(pos_parts[0]), float(pos_parts[1]))

	var steps: int = 40
	var steps_text: String = OS.get_environment("STEPS")
	if not steps_text.is_empty():
		steps = int(steps_text)
	var sim: Object = game.get("s") as Object
	for i: int in range(steps):
		_advance(game, sim, target, true)

	if ui != null:
		ui.set("mode", "play")
	if sim != null:
		sim.set("inside", false)
		sim.set("deep", false)
		sim.set("zone", 0)
		sim.set("hp", 100.0)
	_warm(game, 40)

	var cam: Camera3D = game.get("cam") as Camera3D
	if cam == null:
		print("F | no_camera")
		quit(0)
		return
	print("F | cam=(%.2f, %.2f, %.2f) pos=%s" % [cam.global_position.x, cam.global_position.y, cam.global_position.z, OS.get_environment("POS")])

	var rects: Array[ColorRect] = []
	for child: Node in game.get_children():
		if child == null:
			continue
		var film_value: Variant = child.get("film")
		if film_value is ColorRect:
			var film_rect: ColorRect = film_value as ColorRect
			_record_rect(film_rect, rects)

	var found: Array[Node] = game.find_children("*", "ColorRect", true, false)
	for node: Node in found:
		if node == null:
			continue
		var parent_node: Node = node.get_parent()
		if parent_node == null or not (parent_node is CanvasLayer):
			continue
		var rect: ColorRect = node as ColorRect
		_record_rect(rect, rects)

	for rect: ColorRect in rects:
		if rect == null:
			continue
		print("F | rect %s | path=%s | visible=%s | color=%s" % [rect.name, _rect_path(rect), str(rect.is_visible_in_tree()), str(rect.color)])

	if OS.get_environment("NOFILM") != "0":
		for rect: ColorRect in rects:
			if rect == null:
				continue
			rect.visible = false
			print("F | overlay_hidden %s" % rect.name)
		for i: int in range(5):
			_advance(game, sim, target, true)

	if ui != null:
		ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw

	var image: Image = root.get_texture().get_image()
	if image == null:
		print("F | no_image")
		quit(0)
		return

	var output_path: String = OS.get_environment("OUT")
	if output_path.is_empty():
		output_path = "/downloads/probe_film.png"
	image.save_png(output_path)

	var width: int = image.get_width()
	var height: int = image.get_height()
	var total: int = width * height
	var samples: int = 0
	var black_count: int = 0
	var sum_luma: float = 0.0
	var max_luma: float = 0.0
	for index: int in range(0, total, 4):
		var x: int = index % width
		var y: int = int(index / width)
		var color: Color = image.get_pixel(x, y)
		var luma: float = color.get_luminance()
		sum_luma += luma
		if luma > max_luma:
			max_luma = luma
		if luma < 0.02:
			black_count += 1
		samples += 1

	var black_fraction: float = 0.0
	var mean_luma: float = 0.0
	if samples > 0:
		black_fraction = float(black_count) / float(samples)
		mean_luma = sum_luma / float(samples)
	print("PIX | w=%d h=%d black_frac=%.4f mean=%.4f max=%.4f" % [width, height, black_fraction, mean_luma, max_luma])
	print("DONE")
	quit(0)
