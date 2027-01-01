extends SceneTree


func _initialize() -> void:
	call_deferred("go")


func warm_up(game: Node, iterations: int) -> void:
	for _i: int in range(iterations):
		game.set("preview", float(game.get("preview")) + 1.0 / 60.0)
		game.call("_process", 1.0 / 60.0)


func abort_probe() -> void:
	print("DONE")
	quit(1)


func go() -> void:
	var w: int = 960
	var h: int = 540
	var size_text: String = OS.get_environment("SIZE")
	if not size_text.is_empty():
		var size_parts: PackedStringArray = size_text.split(",")
		if size_parts.size() == 2:
			w = int(size_parts[0])
			h = int(size_parts[1])

	root.size = Vector2i(w, h)

	var main_scene: PackedScene = load("res://Main.tscn") as PackedScene
	if main_scene == null:
		abort_probe()
		return

	var game: Node = main_scene.instantiate()
	if game == null:
		abort_probe()
		return

	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(w, h)

	warm_up(game, 90)
	game.call("command", "slot0")

	var target: Vector2 = Vector2(9.0, 4.0)
	var pos_text: String = OS.get_environment("POS")
	if not pos_text.is_empty():
		var pos_parts: PackedStringArray = pos_text.split(",")
		if pos_parts.size() == 2:
			target = Vector2(float(pos_parts[0]), float(pos_parts[1]))

	var steps: int = 40
	var steps_text: String = OS.get_environment("STEPS")
	if not steps_text.is_empty():
		steps = int(steps_text)
	if steps < 1:
		steps = 1

	var sim: Object = game.get("s") as Object
	if sim == null:
		abort_probe()
		return

	for step: int in range(steps):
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
	warm_up(game, 40)

	if OS.get_environment("NOHUD") == "1" and ui != null:
		ui.visible = false
		print("HUD | hidden")
		warm_up(game, 5)

	await process_frame
	await RenderingServer.frame_post_draw

	var viewport_texture: ViewportTexture = root.get_texture()
	if viewport_texture == null:
		abort_probe()
		return

	var img: Image = viewport_texture.get_image()
	if img == null:
		abort_probe()
		return

	var out_path: String = OS.get_environment("OUT")
	if out_path.is_empty():
		out_path = "/downloads/probe_nohud.png"
	img.save_png(out_path)

	var width: int = img.get_width()
	var height: int = img.get_height()
	var sample_count: int = 0
	var black_count: int = 0
	var luminance_sum: float = 0.0
	var max_luminance: float = 0.0

	for y: int in range(height):
		for x: int in range(width):
			if (y * width + x) % 4 != 0:
				continue
			var color: Color = img.get_pixel(x, y)
			var luminance: float = 0.2126 * color.r + 0.7152 * color.g + 0.0722 * color.b
			sample_count += 1
			if luminance < 0.02:
				black_count += 1
			luminance_sum += luminance
			max_luminance = maxf(max_luminance, luminance)

	var black_fraction: float = 0.0
	var mean_luminance: float = 0.0
	if sample_count > 0:
		black_fraction = float(black_count) / float(sample_count)
		mean_luminance = luminance_sum / float(sample_count)

	print("PIX | w=%d h=%d black_frac=%.4f mean=%.4f max=%.4f" % [width, height, black_fraction, mean_luminance, max_luminance])
	print("DONE")
	quit(0)
