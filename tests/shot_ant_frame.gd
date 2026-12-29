extends SceneTree

const DT: float = 1.0 / 60.0

func _initialize() -> void:
	call_deferred("go")

func advance(game: Node, iterations: int) -> void:
	for index in range(iterations):
		game.set("preview", float(game.get("preview")) + DT)
		game.call("_process", DT)

func go() -> void:
	var width: int = 960
	var height: int = 540
	var size_text: String = OS.get_environment("SIZE")
	if not size_text.is_empty():
		var size_parts: PackedStringArray = size_text.split(",", false)
		if size_parts.size() == 2:
			width = size_parts[0].strip_edges().to_int()
			height = size_parts[1].strip_edges().to_int()
	root.size = Vector2i(width, height)

	var packed: PackedScene = load("res://Main.tscn") as PackedScene
	if packed == null:
		print("AF | no_main")
		quit(0)
		return
	var game: Node = packed.instantiate()
	if game == null:
		print("AF | no_game")
		quit(0)
		return
	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(float(width), float(height))

	advance(game, 90)
	game.call("command", "slot0")

	var sim: Object = game.get("s") as Object
	if sim == null:
		print("AF | no_sim")
		quit(0)
		return

	var target: Vector2 = Vector2(9.0, 4.0)
	var pos_text: String = OS.get_environment("POS")
	if not pos_text.is_empty():
		var pos_parts: PackedStringArray = pos_text.split(",", false)
		if pos_parts.size() == 2:
			target = Vector2(pos_parts[0].strip_edges().to_float(), pos_parts[1].strip_edges().to_float())

	var steps: int = 40
	var steps_text: String = OS.get_environment("STEPS")
	if not steps_text.is_empty():
		steps = steps_text.to_int()

	for index in range(maxi(0, steps)):
		var current: Vector2 = sim.get("p")
		sim.set("p", current.lerp(target, 0.2))
		sim.call("tick", DT, Vector2.ZERO, false, 0.0)
		advance(game, 1)

	if ui != null:
		ui.set("mode", "play")
	sim.set("inside", false)
	sim.set("deep", false)
	sim.set("zone", 0)
	sim.set("hp", 100.0)
	advance(game, 40)

	var hero: Node = null
	var actors_value: Variant = game.get("actors")
	if actors_value is Dictionary:
		hero = (actors_value as Dictionary).get("hero", null) as Node
	if hero == null:
		print("AF | no_hero")
		quit(0)
		return

	if hero.has_method("ant_state"):
		hero.call("ant_state", 0.0, 0.0, 0.0)
	advance(game, 20)

	var st: String = OS.get_environment("STATE2")
	if st.is_empty():
		st = "die"
	if OS.get_environment("KILL") == "1":
		sim.set("hp", 0.0)
		print("AF | kill")
	elif hero.has_method("ant_state"):
		if st == "carry":
			hero.call("ant_state", 0.0, 1.0, 0.0)
		elif st == "bite":
			if hero.has_method("ant_bite"):
				hero.call("ant_bite")
		else:
			hero.call("ant_state", 0.0, 0.0, 1.0)

	var frame: int = 0
	var frame_text: String = OS.get_environment("FRAME")
	if not frame_text.is_empty():
		frame = frame_text.to_int()
	var gap: int = 3
	var gap_text: String = OS.get_environment("GAP")
	if not gap_text.is_empty():
		gap = gap_text.to_int()
	for index in range(maxi(0, frame) * maxi(1, gap)):
		advance(game, 1)

	if ui != null:
		ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img == null:
		print("AF | no_image")
		quit(0)
		return
	var out_path: String = OS.get_environment("OUT")
	if out_path.is_empty():
		out_path = "/downloads/ant_frame.png"
	img.save_png(out_path)
	print("AF | frame=%d state=%s %s" % [frame, st, out_path])
	print("DONE")
	quit(0)
