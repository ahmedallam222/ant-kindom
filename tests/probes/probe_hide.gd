extends SceneTree

func _initialize() -> void:
	call_deferred("go")

func advance_frames(game: Node, iterations: int) -> void:
	for index in range(iterations):
		game.set("preview", float(game.get("preview")) + 1.0 / 60.0)
		game.call("_process", 1.0 / 60.0)

func go() -> void:
	var width: int = 960
	var height: int = 540
	var size_text: String = OS.get_environment("SIZE")
	if not size_text.is_empty():
		var size_parts: PackedStringArray = size_text.split(",")
		if size_parts.size() >= 2:
			width = int(size_parts[0])
			height = int(size_parts[1])
	root.size = Vector2i(width, height)
	var main_scene: PackedScene = ResourceLoader.load("res://Main.tscn") as PackedScene
	if main_scene == null:
		print("HIDE | no_main_scene")
		quit(0)
		return
	var game: Node = main_scene.instantiate()
	if game == null:
		print("HIDE | no_game")
		quit(0)
		return
	root.add_child(game)
	game.set_physics_process(false)
	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(width, height)
	advance_frames(game, 90)
	game.call("command", "slot0")
	var target: Vector2 = Vector2(9.0, 4.0)
	var pos_text: String = OS.get_environment("POS")
	if not pos_text.is_empty():
		var pos_parts: PackedStringArray = pos_text.split(",")
		if pos_parts.size() >= 2:
			target = Vector2(pos_parts[0].to_float(), pos_parts[1].to_float())
	var steps: int = 40
	var steps_text: String = OS.get_environment("STEPS")
	if not steps_text.is_empty():
		steps = maxi(1, int(steps_text))
	var sim: Object = game.get("s") as Object
	if sim == null:
		print("HIDE | no_sim")
		quit(0)
		return
	for step in range(steps):
		var from_pos: Vector2 = sim.get("p")
		sim.set("p", from_pos.lerp(target, float(step + 1) / float(steps)))
		sim.call("tick", 1.0 / 60.0, Vector2.ZERO, false, 0.0)
		advance_frames(game, 1)
	if ui != null:
		ui.set("mode", "play")
	sim.set("inside", false)
	sim.set("deep", false)
	sim.set("zone", 0)
	sim.set("hp", 100.0)
	advance_frames(game, 40)
	var cam: Camera3D = game.get("cam") as Camera3D
	if cam == null:
		print("HIDE | no_camera")
		quit(0)
		return
	print("HIDE | cam=(%.2f, %.2f, %.2f) pos=%s" % [cam.global_position.x, cam.global_position.y, cam.global_position.z, OS.get_environment("POS")])
	var want: String = OS.get_environment("HIDE_NAME")
	var hidden_count: int = 0
	if not want.is_empty():
		var matches: Array[Node] = game.find_children(want, "MeshInstance3D", true, false)
		for node in matches:
			var mi: MeshInstance3D = node as MeshInstance3D
			if mi != null and mi.visible:
				mi.visible = false
				hidden_count += 1
				print("HIDE | hid %s" % mi.name)
	print("HIDE | hidden_count=%d want=%s" % [hidden_count, want])
	advance_frames(game, 5)
	if ui != null:
		ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var texture: ViewportTexture = root.get_texture()
	if texture == null:
		print("HIDE | no_texture")
		quit(0)
		return
	var img: Image = texture.get_image()
	if img == null:
		print("HIDE | no_image")
		quit(0)
		return
	var out_path: String = OS.get_environment("OUT")
	if out_path.is_empty():
		out_path = "/downloads/probe_hide.png"
	var save_error: Error = img.save_png(out_path)
	if save_error != OK:
		print("HIDE | save_error=%d" % int(save_error))
	var w: int = img.get_width()
	var h: int = img.get_height()
	var samples: int = 0
	var black: int = 0
	var total: float = 0.0
	var peak: float = 0.0
	for y in range(0, h, 4):
		for x in range(0, w, 4):
			var color: Color = img.get_pixel(x, y)
			var luminance: float = color.r * 0.2126 + color.g * 0.7152 + color.b * 0.0722
			if luminance < 0.02:
				black += 1
			total += luminance
			peak = maxf(peak, luminance)
			samples += 1
	var black_frac: float = 0.0
	var mean: float = 0.0
	if samples > 0:
		black_frac = float(black) / float(samples)
		mean = total / float(samples)
	print("PIX | w=%d h=%d black_frac=%.4f mean=%.4f max=%.4f" % [w, h, black_frac, mean, peak])
	print("DONE")
	quit(0)
