extends SceneTree


func _initialize() -> void:
	call_deferred("go")


func read_vec2(key: String, fallback: Vector2) -> Vector2:
	var text: String = OS.get_environment(key)
	var parts: PackedStringArray = text.split(",", false)
	if parts.size() >= 2:
		var x_text: String = parts[0].strip_edges()
		var y_text: String = parts[1].strip_edges()
		if x_text.is_valid_float() and y_text.is_valid_float():
			return Vector2(x_text.to_float(), y_text.to_float())
	return fallback


func read_path(key: String, fallback: String) -> String:
	var path: String = OS.get_environment(key)
	if path.is_empty():
		return fallback
	return path


func advance(game: Node) -> void:
	var dt: float = 1.0 / 60.0
	var preview_value: Variant = game.get("preview")
	var preview: float = 0.0
	if preview_value is float or preview_value is int:
		preview = float(preview_value)
	game.set("preview", preview + dt)
	game.call("_process", dt)


func warm_up(game: Node, count: int) -> void:
	for _i: int in range(count):
		advance(game)


func capture(path: String, ui: Control) -> void:
	if ui != null:
		ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img == null:
		print("ANT | no_image")
		return
	img.save_png(path)


func go() -> void:
	var size_value: Vector2 = read_vec2("SIZE", Vector2(960.0, 540.0))
	var w: int = int(size_value.x)
	var h: int = int(size_value.y)
	root.size = Vector2i(w, h)

	var scene: PackedScene = load("res://Main.tscn") as PackedScene
	if scene == null:
		print("ANT | no_main")
		quit(0)
		return
	var game: Node = scene.instantiate()
	if game == null:
		print("ANT | no_main")
		quit(0)
		return
	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(w, h)

	warm_up(game, 90)
	game.call("command", "slot0")

	var target: Vector2 = read_vec2("POS", Vector2(9.0, 4.0))
	var steps: int = 40
	var steps_text: String = OS.get_environment("STEPS")
	if steps_text.is_valid_int():
		steps = maxi(0, steps_text.to_int())

	var sim: Object = game.get("s") as Object
	for _step: int in range(steps):
		if sim != null:
			var p_value: Variant = sim.get("p")
			if p_value is Vector2:
				var p: Vector2 = p_value
				sim.set("p", p.lerp(target, 0.2))
			sim.call("tick", 1.0 / 60.0, Vector2.ZERO, false, 0.0)
		advance(game)

	if ui != null:
		ui.set("mode", "play")
	if sim != null:
		sim.set("inside", false)
		sim.set("deep", false)
		sim.set("zone", 0)
		sim.set("hp", 100.0)
	warm_up(game, 40)

	var hero: Node = null
	var actors_value: Variant = game.get("actors")
	if actors_value is Dictionary:
		hero = (actors_value as Dictionary).get("hero", null) as Node
	print("ANT | hero=%s" % [hero != null])
	if hero == null:
		print("ANT | no_hero")
		quit(0)
		return

	var out1: String = read_path("OUT1", "/downloads/ant_normal.png")
	var out2: String = read_path("OUT2", "/downloads/ant_state2.png")

	if hero.has_method("ant_state"):
		hero.call("ant_state", 0.0, 0.0, 0.0)
	warm_up(game, 30)
	await capture(out1, ui)
	print("ANT | shot1 %s" % out1)

	var st: String = OS.get_environment("STATE2")
	if st.is_empty():
		st = "die"
	if hero.has_method("ant_state"):
		if st == "die":
			hero.call("ant_state", 0.0, 0.0, 1.0)
		elif st == "carry":
			hero.call("ant_state", 0.0, 1.0, 0.0)
		elif st == "climb":
			hero.call("ant_state", 1.0, 0.0, 0.0)
	if st == "bite" and hero.has_method("ant_bite"):
		hero.call("ant_bite")
	warm_up(game, 40)
	await capture(out2, ui)
	print("ANT | shot2 %s state=%s" % [out2, st])

	print("DONE")
	quit(0)
