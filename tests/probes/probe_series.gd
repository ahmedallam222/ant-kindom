extends SceneTree


func _initialize() -> void:
	call_deferred("go")


func go() -> void:
	var w: int = 960
	var h: int = 540
	var size_env: String = OS.get_environment("SIZE")
	if not size_env.is_empty():
		var size_parts: PackedStringArray = size_env.split(",")
		if size_parts.size() >= 2:
			w = int(size_parts[0])
			h = int(size_parts[1])
	root.size = Vector2i(w, h)

	var scene: PackedScene = load("res://Main.tscn") as PackedScene
	if scene == null:
		print("S | no_scene")
		quit(0)
		return
	var game: Node = scene.instantiate()
	if game == null:
		print("S | no_game")
		quit(0)
		return
	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(w, h)

	var dt: float = 1.0 / 60.0
	for _i in range(90):
		game.set("preview", float(game.get("preview")) + dt)
		game.call("_process", dt)

	game.call("command", "slot0")

	var target: Vector2 = Vector2(9.0, 4.0)
	var pos_env: String = OS.get_environment("POS")
	if not pos_env.is_empty():
		var pos_parts: PackedStringArray = pos_env.split(",")
		if pos_parts.size() >= 2:
			target = Vector2(float(pos_parts[0]), float(pos_parts[1]))

	var steps: int = 40
	var steps_env: String = OS.get_environment("STEPS")
	if steps_env.is_valid_int():
		steps = maxi(1, int(steps_env))

	var sim: Object = game.get("s") as Object
	if sim == null:
		print("S | no_sim")
		quit(0)
		return

	for step in range(steps):
		var from_pos: Vector2 = sim.get("p")
		sim.set("p", from_pos.lerp(target, float(step + 1) / float(steps)))
		sim.call("tick", dt, Vector2.ZERO, false, 0.0)
		game.set("preview", float(game.get("preview")) + dt)
		game.call("_process", dt)

	if ui != null:
		ui.set("mode", "play")
	sim.set("inside", false)
	sim.set("deep", false)
	sim.set("zone", 0)
	sim.set("hp", 100.0)

	for _i in range(40):
		game.set("preview", float(game.get("preview")) + dt)
		game.call("_process", dt)

	var cam: Camera3D = game.get("cam") as Camera3D
	if cam == null:
		print("S | no_camera")
		quit(0)
		return
	print("S | cam=(%.2f, %.2f, %.2f) pos=%s" % [cam.global_position.x, cam.global_position.y, cam.global_position.z, OS.get_environment("POS")])

	var out_prefix: String = OS.get_environment("OUT")
	for k in range(5):
		for _j in range(10):
			await process_frame
		await RenderingServer.frame_post_draw

		var texture: ViewportTexture = root.get_texture()
		if texture == null:
			print("S%d | no_image" % k)
			continue
		var img: Image = texture.get_image()
		if img == null:
			print("S%d | no_image" % k)
			continue

		var width: int = img.get_width()
		var height: int = img.get_height()
		var total_pixels: int = width * height
		var luminance_sum: float = 0.0
		var maxl: float = 0.0
		var black_count: int = 0
		var sample_count: int = 0
		var pixel_index: int = 0

		while pixel_index < total_pixels:
			var x: int = pixel_index % width
			var y: int = floori(float(pixel_index) / float(width))
			var color: Color = img.get_pixel(x, y)
			var luminance: float = color.r * 0.2126 + color.g * 0.7152 + color.b * 0.0722
			luminance_sum += luminance
			maxl = maxf(maxl, luminance)
			if luminance < 0.02:
				black_count += 1
			sample_count += 1
			pixel_index += 4

		var mean: float = 0.0
		var black: float = 0.0
		if sample_count > 0:
			mean = luminance_sum / float(sample_count)
			black = float(black_count) / float(sample_count)
		print("S%d | mean=%.4f max=%.4f black=%.4f" % [k, mean, maxl, black])

		if not out_prefix.is_empty():
			img.save_png(out_prefix + "_" + str(k) + ".png")

	print("DONE")
	quit(0)
