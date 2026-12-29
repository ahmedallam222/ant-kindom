extends SceneTree

func _initialize() -> void:
	call_deferred("go")

func _advance(game: Node, count: int) -> void:
	for _i in range(count):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)

func go() -> void:
	var w: int = 960
	var h: int = 540
	var size_text: String = OS.get_environment("SIZE")
	if not size_text.is_empty():
		var size_parts: PackedStringArray = size_text.split(",")
		if size_parts.size() >= 2:
			w = int(size_parts[0])
			h = int(size_parts[1])
	root.size = Vector2i(w, h)

	var packed: PackedScene = load("res://Main.tscn") as PackedScene
	if packed == null:
		print("S | no_scene")
		quit(0)
		return

	var game: Node = packed.instantiate()
	if game == null:
		print("S | no_game")
		quit(0)
		return

	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(w, h)

	_advance(game, 90)
	game.call("command", "slot0")

	var target: Vector2 = Vector2(9.0, 4.0)
	var pos_text: String = OS.get_environment("POS")
	if not pos_text.is_empty():
		var pos_parts: PackedStringArray = pos_text.split(",")
		if pos_parts.size() >= 2:
			target = Vector2(float(pos_parts[0]), float(pos_parts[1]))

	var steps: int = 40
	var steps_text: String = OS.get_environment("STEPS")
	if not steps_text.is_empty():
		steps = int(steps_text)

	var sim: Object = game.get("s") as Object
	if sim == null:
		print("S | no_sim")
		quit(0)
		return

	for _i in range(steps):
		var current: Vector2 = sim.get("p")
		sim.set("p", current.lerp(target, 0.2))
		sim.call("tick", 1.0 / 60.0, Vector2.ZERO, false, 0.0)
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)

	if ui != null:
		ui.set("mode", "play")
	sim.set("inside", false)
	sim.set("deep", false)
	sim.set("zone", 0)
	sim.set("hp", 100.0)
	_advance(game, 40)

	var cam: Camera3D = game.get("cam") as Camera3D
	if cam == null:
		print("S | no_camera")
		quit(0)
		return

	print("S | cam=(%.2f, %.2f, %.2f) pos=%s" % [cam.global_position.x, cam.global_position.y, cam.global_position.z, OS.get_environment("POS")])

	var gap: int = 10
	var gap_text: String = OS.get_environment("GAP")
	if not gap_text.is_empty():
		gap = int(gap_text)

	var count: int = 5
	var count_text: String = OS.get_environment("COUNT")
	if not count_text.is_empty():
		count = int(count_text)

	var out_prefix: String = OS.get_environment("OUT")

	for k in range(count):
		_advance(game, gap)
		await process_frame
		await RenderingServer.frame_post_draw

		var texture: ViewportTexture = root.get_texture()
		if texture == null:
			print("S%d | no_texture" % k)
			continue

		var img: Image = texture.get_image()
		if img == null or img.is_empty():
			print("S%d | no_image" % k)
			continue

		var width: int = img.get_width()
		var height: int = img.get_height()
		var total: int = width * height
		var samples: int = 0
		var mean_lum: float = 0.0
		var max_lum: float = 0.0
		var black_count: int = 0

		for i in range(0, total, 4):
			var x: int = i % width
			var y: int = floori(float(i) / float(width))
			var color: Color = img.get_pixel(x, y)
			var lum: float = 0.2126 * color.r + 0.7152 * color.g + 0.0722 * color.b
			mean_lum += lum
			max_lum = maxf(max_lum, lum)
			if lum < 0.02:
				black_count += 1
			samples += 1

		var black: float = 0.0
		if samples > 0:
			mean_lum /= float(samples)
			black = float(black_count) / float(samples)

		print("S%d | mean=%.4f max=%.4f black=%.4f" % [k, mean_lum, max_lum, black])

		if not out_prefix.is_empty():
			img.save_png(out_prefix + "_" + str(k) + ".png")

	print("DONE")
	quit(0)
