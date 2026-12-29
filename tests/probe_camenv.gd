extends SceneTree


func _initialize() -> void:
	call_deferred("go")


func parse_vec2(text: String, fallback: Vector2) -> Vector2:
	var parts: PackedStringArray = text.split(",")
	if parts.size() != 2:
		return fallback
	if not parts[0].is_valid_float() or not parts[1].is_valid_float():
		return fallback
	return Vector2(parts[0].to_float(), parts[1].to_float())


func preview_step(game: Node) -> void:
	var preview_value: Variant = game.get("preview")
	var preview: float = 0.0
	if preview_value != null:
		preview = float(preview_value)
	game.set("preview", preview + 1.0 / 60.0)
	game.call("_process", 1.0 / 60.0)


func sim_step(game: Node, sim: Object, target: Vector2) -> void:
	var p_value: Variant = sim.get("p")
	var p: Vector2 = target
	if p_value is Vector2:
		p = p_value
	sim.set("p", p.lerp(target, 0.2))
	sim.call("tick", 1.0 / 60.0, Vector2.ZERO, false, 0.0)
	preview_step(game)


func go() -> void:
	var viewport_size: Vector2 = parse_vec2(OS.get_environment("SIZE"), Vector2(960.0, 540.0))
	var w: int = maxi(int(viewport_size.x), 1)
	var h: int = maxi(int(viewport_size.y), 1)
	root.size = Vector2i(w, h)

	var packed: PackedScene = load("res://Main.tscn") as PackedScene
	if packed == null:
		print("CE | no_main")
		quit(0)
		return

	var game: Node = packed.instantiate()
	if game == null:
		print("CE | no_game")
		quit(0)
		return

	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(w, h)

	for i in range(90):
		preview_step(game)

	game.call("command", "slot0")

	var target: Vector2 = parse_vec2(OS.get_environment("POS"), Vector2(9.0, 4.0))
	var steps: int = 40
	var steps_text: String = OS.get_environment("STEPS")
	if steps_text.is_valid_int():
		steps = maxi(steps_text.to_int(), 0)

	var sim: Object = game.get("s") as Object
	if sim == null:
		print("CE | no_sim")
		quit(0)
		return

	for i in range(steps):
		sim_step(game, sim, target)

	if ui != null:
		ui.set("mode", "play")
		sim.set("inside", false)
		sim.set("deep", false)
		sim.set("zone", 0)
		sim.set("hp", 100.0)
		for i in range(40):
			preview_step(game)

	var cam: Camera3D = game.get("cam") as Camera3D
	if cam == null:
		print("CE | no_camera")
		quit(0)
		return

	print("CE | cam=(%.2f, %.2f, %.2f) pos=%s" % [cam.global_position.x, cam.global_position.y, cam.global_position.z, OS.get_environment("POS")])

	if OS.get_environment("BRIGHT") != "0":
		var env: Environment = Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(1, 1, 1)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(1, 1, 1)
		env.ambient_light_energy = 4.0
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		cam.environment = env
		print("CE | camera_env=bright")

	for i in range(5):
		sim_step(game, sim, target)

	if ui != null:
		ui.queue_redraw()

	await process_frame
	await RenderingServer.frame_post_draw

	var texture: ViewportTexture = root.get_texture()
	if texture == null:
		print("CE | no_texture")
		print("DONE")
		quit(0)
		return

	var img: Image = texture.get_image()
	if img == null:
		print("CE | no_image")
		print("DONE")
		quit(0)
		return

	var out_path: String = OS.get_environment("OUT")
	if out_path.is_empty():
		out_path = "/downloads/probe_camenv.png"
	var save_result: Error = img.save_png(out_path)
	if save_result != OK:
		print("CE | save_error=%d" % save_result)

	var width: int = img.get_width()
	var height: int = img.get_height()
	var total: int = width * height
	var samples: int = 0
	var black: int = 0
	var sum: float = 0.0
	var maximum: float = 0.0

	if width > 0 and height > 0:
		for index in range(0, total, 4):
			var x: int = index % width
			var y: int = index / width
			var color: Color = img.get_pixel(x, y)
			var value: float = (color.r + color.g + color.b) / 3.0
			sum += value
			maximum = maxf(maximum, value)
			if value < 0.02:
				black += 1
			samples += 1

	var mean: float = 0.0
	var black_fraction: float = 0.0
	if samples > 0:
		mean = sum / float(samples)
		black_fraction = float(black) / float(samples)

	print("PIX | w=%d h=%d black_frac=%.4f mean=%.4f max=%.4f" % [width, height, black_fraction, mean, maximum])
	print("DONE")
	quit(0)
