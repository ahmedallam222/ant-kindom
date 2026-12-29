extends SceneTree

func _initialize() -> void:
	root.size = Vector2i(640, 360)
	var game = load("res://Main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.ui.size = Vector2(640, 360)
	for i in range(90):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
	game.command("slot0")
	var pos_text: String = OS.get_environment("POS")
	if pos_text.is_empty():
		pos_text = "-9,12"
	var pos_parts: PackedStringArray = pos_text.split(",")
	game.s.p = Vector2(pos_parts[0].to_float(), pos_parts[1].to_float())
	game.ui.mode = "play"
	game.s.inside = false
	game.s.deep = false
	game.s.zone = 0
	var hide_text: String = OS.get_environment("HIDE")
	var hidden: int = 0
	for hide_name in hide_text.split(","):
		if hide_name.is_empty():
			continue
		for node in game.find_children("*", "Node", true, false):
			if node.name == hide_name and (node is CanvasItem or node is Node3D):
				node.visible = false
				hidden += 1
	for i in range(40):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
	game.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var texture = root.get_texture()
	if texture == null:
		print("HIDE | no texture")
		quit(0)
		return
	var out_path: String = OS.get_environment("OUT")
	if out_path.is_empty():
		out_path = "/downloads/hide.png"
	texture.get_image().save_png(out_path)
	print("HIDE | %s pos=%s hidden=%d" % [out_path, pos_text, hidden])
	quit(0)