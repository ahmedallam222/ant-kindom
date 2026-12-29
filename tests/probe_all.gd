extends SceneTree

func _initialize() -> void:
	call_deferred("go")

func go() -> void:
	var w: int = 960
	var h: int = 540
	var size_parts: PackedStringArray = OS.get_environment("SIZE").split(",")
	if size_parts.size() == 2:
		w = int(size_parts[0].strip_edges())
		h = int(size_parts[1].strip_edges())
	root.size = Vector2i(w, h)

	var scene: PackedScene = load("res://Main.tscn") as PackedScene
	if scene == null:
		print("A | no_main")
		quit(0)
		return
	var game: Node = scene.instantiate()
	if game == null:
		print("A | no_game")
		quit(0)
		return
	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(w, h)

	for _i in range(90):
		game.set("preview", float(game.get("preview")) + 1.0 / 60.0)
		game.call("_process", 1.0 / 60.0)

	game.call("command", "slot0")

	var target: Vector2 = Vector2(9.0, 4.0)
	var pos_parts: PackedStringArray = OS.get_environment("POS").split(",")
	if pos_parts.size() == 2:
		target = Vector2(float(pos_parts[0].strip_edges()), float(pos_parts[1].strip_edges()))
	var steps: int = 40
	var steps_text: String = OS.get_environment("STEPS")
	if not steps_text.is_empty():
		steps = int(steps_text)

	var sim: Object = game.get("s") as Object
	if sim == null:
		print("A | no_sim")
		quit(0)
		return
	for _i in range(steps):
		var p: Vector2 = sim.get("p")
		sim.set("p", p.lerp(target, 0.2))
		sim.call("tick", 1.0 / 60.0, Vector2.ZERO, false, 0.0)
		game.set("preview", float(game.get("preview")) + 1.0 / 60.0)
		game.call("_process", 1.0 / 60.0)

	if ui != null:
		ui.set("mode", "play")
		sim.set("inside", false)
		sim.set("deep", false)
		sim.set("zone", 0)
		sim.set("hp", 100.0)
		for _i in range(40):
			game.set("preview", float(game.get("preview")) + 1.0 / 60.0)
			game.call("_process", 1.0 / 60.0)

	var cam: Camera3D = game.get("cam") as Camera3D
	if cam == null:
		print("A | no_camera")
		quit(0)
		return
	print("A | cam=(%.2f, %.2f, %.2f) pos=%s" % [cam.global_position.x, cam.global_position.y, cam.global_position.z, OS.get_environment("POS")])

	game.set_process(false)
	cam.set_process(false)
	print("A | stopped")

	if OS.get_environment("HIDE3D") == "1":
		var hidden: int = 0
		var meshes: Array[Node] = game.find_children("*", "MeshInstance3D", true, false)
		for item in meshes:
			var mesh: MeshInstance3D = item as MeshInstance3D
			if mesh != null and mesh.is_visible_in_tree():
				mesh.visible = false
				hidden += 1
		var multimeshes: Array[Node] = game.find_children("*", "MultiMeshInstance3D", true, false)
		for item in multimeshes:
			var multimesh: MultiMeshInstance3D = item as MultiMeshInstance3D
			if multimesh != null and multimesh.is_visible_in_tree():
				multimesh.visible = false
				hidden += 1
		print("A | hidden_3d=%d" % hidden)

	if OS.get_environment("HIDECANVAS") == "1":
		var hc: int = 0
		var canvas_items: Array[Node] = game.find_children("*", "CanvasItem", true, false)
		for item in canvas_items:
			var canvas: CanvasItem = item as CanvasItem
			if canvas != null and canvas.visible:
				canvas.visible = false
				hc += 1
		print("A | hidden_canvas=%d" % hc)

	if ui != null and ui.visible:
		ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw

	var viewport_texture: ViewportTexture = root.get_texture()
	if viewport_texture == null:
		print("A | no_texture")
		quit(0)
		return
	var img: Image = viewport_texture.get_image()
	if img == null:
		print("A | no_image")
		quit(0)
		return

	var out_path: String = OS.get_environment("OUT")
	if out_path.is_empty():
		out_path = "/downloads/probe_all.png"
	var save_error: Error = img.save_png(out_path)
	if save_error != OK:
		print("A | save_error=%d" % int(save_error))

	var img_w: int = img.get_width()
	var img_h: int = img.get_height()
	var pixel_count: int = img_w * img_h
	if img_w <= 0 or img_h <= 0 or pixel_count <= 0:
		print("A | empty_image")
		quit(0)
		return

	var sampled: int = 0
	var black_count: int = 0
	var sum: float = 0.0
	var max_value: float = 0.0
	var top_sum: float = 0.0
	var top_count: int = 0
	var top_height: int = img_h / 3
	for index in range(0, pixel_count, 4):
		var x: int = index % img_w
		var y: int = index / img_w
		var color: Color = img.get_pixel(x, y)
		var value: float = (color.r + color.g + color.b) / 3.0
		sum += value
		sampled += 1
		if value < 0.02:
			black_count += 1
		if value > max_value:
			max_value = value
		if y < top_height:
			top_sum += value
			top_count += 1

	var mean: float = sum / float(sampled) if sampled > 0 else 0.0
	var black_frac: float = float(black_count) / float(sampled) if sampled > 0 else 0.0
	var top_mean: float = top_sum / float(top_count) if top_count > 0 else 0.0
	print("PIX | w=%d h=%d black_frac=%.4f mean=%.4f max=%.4f top=%.4f" % [img_w, img_h, black_frac, mean, max_value, top_mean])
	print("DONE")
	quit(0)
