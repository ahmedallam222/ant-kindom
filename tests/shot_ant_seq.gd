extends SceneTree

const DT: float = 1.0 / 60.0

func _initialize() -> void:
	call_deferred("go")

func advance_simulation(game: Node) -> void:
	game.set("preview", float(game.get("preview")) + DT)
	game.call("_process", DT)

func go() -> void:
	var w: int = 960
	var h: int = 540
	var size_parts: PackedStringArray = OS.get_environment("SIZE").split(",")
	if size_parts.size() >= 2:
		w = size_parts[0].strip_edges().to_int()
		h = size_parts[1].strip_edges().to_int()
	root.size = Vector2i(w, h)

	var packed: PackedScene = load("res://Main.tscn") as PackedScene
	if packed == null:
		print("SEQ | no_scene")
		quit(0)
		return

	var game: Node = packed.instantiate()
	if game == null:
		print("SEQ | no_instance")
		quit(0)
		return

	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(w, h)

	for _i in range(90):
		advance_simulation(game)

	game.call("command", "slot0")

	var target: Vector2 = Vector2(9.0, 4.0)
	var pos_parts: PackedStringArray = OS.get_environment("POS").split(",")
	if pos_parts.size() >= 2:
		target = Vector2(pos_parts[0].strip_edges().to_float(), pos_parts[1].strip_edges().to_float())

	var steps: int = 40
	var steps_text: String = OS.get_environment("STEPS")
	if not steps_text.is_empty():
		steps = maxi(0, steps_text.to_int())

	var sim: Object = game.get("s") as Object
	for _i in range(steps):
		if sim != null:
			var p_value: Variant = sim.get("p")
			if p_value is Vector2:
				var p: Vector2 = p_value
				sim.set("p", p.move_toward(target, 0.25))
			sim.call("tick", DT, Vector2.ZERO, false, 0.0)
		advance_simulation(game)

	if ui != null:
		ui.set("mode", "play")
	if sim != null:
		sim.set("inside", false)
		sim.set("deep", false)
		sim.set("zone", 0)
		sim.set("hp", 100.0)

	for _i in range(40):
		advance_simulation(game)

	var hero: Node = null
	var actors_value: Variant = game.get("actors")
	if actors_value is Dictionary:
		hero = (actors_value as Dictionary).get("hero", null) as Node
	if hero == null:
		print("SEQ | no_hero")
		quit(0)
		return

	if hero.has_method("ant_state"):
		hero.call("ant_state", 0.0, 0.0, 0.0)
	for _i in range(20):
		advance_simulation(game)

	var st: String = OS.get_environment("STATE2")
	if st.is_empty():
		st = "die"
	if hero.has_method("ant_state"):
		if st == "carry":
			hero.call("ant_state", 0.0, 1.0, 0.0)
		else:
			hero.call("ant_state", 0.0, 0.0, 1.0)

	var frames: int = 10
	var frames_text: String = OS.get_environment("FRAMES")
	if not frames_text.is_empty():
		frames = maxi(0, frames_text.to_int())

	var gap: int = 3
	var gap_text: String = OS.get_environment("GAP")
	if not gap_text.is_empty():
		gap = maxi(0, gap_text.to_int())

	var out: String = OS.get_environment("OUT")
	if out.is_empty():
		out = "res://tests/shot_ant_seq"

	for k in range(frames):
		for _j in range(gap):
			advance_simulation(game)
		if ui != null:
			ui.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		if img == null:
			print("SEQ | no_image %d" % k)
			continue
		var path: String = out + "_" + ("%02d" % k) + ".png"
		img.save_png(path)
		print("SEQ | frame=%d %s" % [k, path])

	print("DONE")
	quit(0)
