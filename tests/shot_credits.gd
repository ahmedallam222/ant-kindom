extends SceneTree

func _initialize() -> void:
	call_deferred("go")

func go() -> void:
	var size_text: String = OS.get_environment("SIZE")
	if size_text.is_empty():
		size_text = "960,540"
	var parts: PackedStringArray = size_text.split(",")
	var w: int = int(parts[0])
	var h: int = int(parts[1])
	root.size = Vector2i(w, h)
	var game: Node = load("res://Main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var ui: Control = game.get("ui") as Control
	if ui == null:
		print("SHOT | no_ui")
		quit(0)
		return
	ui.size = Vector2(w, h)
	var sim: Object = game.get("s") as Object
	if sim != null:
		var lang: String = OS.get_environment("LANG")
		sim.set("lang", lang if not lang.is_empty() else "ar")
	for i in range(60):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
	var want: String = OS.get_environment("MODE")
	if want.is_empty():
		want = "credits"
	var command: String = OS.get_environment("COMMAND")
	if not command.is_empty():
		game.call("command", command)
		var current_mode: String = str(ui.get("mode"))
		print("MODE | command=%s now=%s" % [command, current_mode])
	else:
		ui.set("mode", want)
	for i in range(10):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
	ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img == null:
		print("SHOT | no_image")
		quit(0)
		return
	var out_path: String = OS.get_environment("OUT")
	if out_path.is_empty():
		out_path = "/downloads/shot_credits.png"
	img.save_png(out_path)
	print("SHOT | %s size=%dx%d mode=%s" % [out_path, w, h, want])
	quit(0)
