extends SceneTree

const Critter = preload('res://src/Critter.gd')

const STEP: float = 1.0 / 60.0


func _initialize() -> void:
	call_deferred("go")


func advance(game: Node) -> void:
	var preview: float = float(game.get("preview"))
	game.set("preview", preview + STEP)
	game.call("_process", STEP)


func warm(game: Node, count: int) -> void:
	for _i in range(count):
		advance(game)


func hero_node(game: Node) -> Node:
	var actors_value: Variant = game.get("actors")
	if actors_value is Dictionary:
		return (actors_value as Dictionary).get("hero", null) as Node
	return null


func save_frame(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img != null:
		img.save_png(path)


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

	var scene: PackedScene = load("res://Main.tscn") as PackedScene
	if scene == null:
		print("DONE")
		quit(0)
		return

	var game: Node = scene.instantiate()
	root.add_child(game)
	game.set_physics_process(false)

	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(w, h)

	var sim: Object = game.get("s") as Object
	if sim == null:
		push_error("ABORT: world state read as null from Main.s (expected RefCounted)")
		print("ABORT | sim=null")
		quit(1)
		return

	warm(game, 90)
	game.call("command", "slot0")

	var target: Vector2 = Vector2(9.0, 4.0)
	var pos_text: String = OS.get_environment("POS")
	if not pos_text.is_empty():
		var pos_parts: PackedStringArray = pos_text.split(",")
		if pos_parts.size() >= 2:
			target = Vector2(float(pos_parts[0]), float(pos_parts[1]))

	for _step in range(600):
		var current: Vector2 = target
		var current_value: Variant = sim.get("p")
		if current_value is Vector2:
			current = current_value
		var next: Vector2 = current.move_toward(target, 0.2)
		sim.set("p", next)
		sim.call("tick", STEP, Vector2.ZERO, false, 0.0)
		advance(game)
		if next.is_equal_approx(target):
			break

	if ui != null:
		ui.set("mode", "play")
	sim.set("inside", false)
	sim.set("deep", false)
	sim.set("zone", 0)
	sim.set("hp", 100.0)
	warm(game, 40)

	var hero: Node = hero_node(game)
	if hero == null or not is_instance_valid(hero):
		push_error("ABORT: actors[hero] is null")
		print("ABORT | hero=null")
		quit(1)
		return
	print("D | hero_path=%s" % str(hero.get_path()))

	var tag: String = OS.get_environment("TAG")
	if tag.is_empty():
		tag = "die"
	var out_dir: String = OS.get_environment("OUT")
	if out_dir.is_empty():
		out_dir = "/downloads"

	await save_frame("%s/%s_f00.png" % [out_dir, tag])
	print("D | f00 hp=%s faint=%s dying=%s pos=(%.2f, %.2f, %.2f)" % [
		str(sim.get("hp")), str(sim.get("faint_left")), str(hero.get("_dying")),
		hero.global_position.x, hero.global_position.y, hero.global_position.z])

	sim.set("hp", 0.0)

	var shots: Array[int] = [75]
	var done: int = 0
	while done < 80:
		sim.call("tick", STEP, Vector2.ZERO, false, 0.0)
		advance(game)
		done += 1
		var pos: Vector3 = hero.global_position
		var cam: Camera3D = game.get("cam") as Camera3D
		var cpos: Vector3 = Vector3.ZERO
		var cdist: float = -1.0
		if cam != null:
			cpos = cam.global_position
			cdist = cpos.distance_to(pos)
		if done >= 40:
			print("D | f%02d hp=%s dying=%s pos=(%.2f, %.2f, %.2f) cam=(%.2f, %.2f, %.2f) dist=%.2f" % [
				done, str(sim.get("hp")), str(hero.get("_dying")), pos.x, pos.y, pos.z, cpos.x, cpos.y, cpos.z, cdist])
		if done in shots:
			await save_frame("%s/%s_f%02d.png" % [out_dir, tag, done])

	print("DONE")
	quit(0)
