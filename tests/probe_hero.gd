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


func dump_critters(game: Node, cam_pos: Vector3, prefix: String) -> void:
	for child in game.get_children():
		if child is Critter:
			var critter: Node = child as Node
			var pos: Vector3 = critter.global_position
			print(prefix + "critter path=%s name=%s pos=(%.2f, %.2f, %.2f) d_to_cam=%.2f dying=%s climbing=%s carrying=%s" % [
				str(critter.get_path()),
				str(critter.name),
				pos.x,
				pos.y,
				pos.z,
				pos.distance_to(cam_pos),
				str(critter.get("_dying")),
				str(critter.get("_climbing")),
				str(critter.get("_carrying"))
			])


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
	warm(game, 90)
	game.call("command", "slot0")

	var target: Vector2 = Vector2(9.0, 4.0)
	var pos_text: String = OS.get_environment("POS")
	if not pos_text.is_empty():
		var pos_parts: PackedStringArray = pos_text.split(",")
		if pos_parts.size() >= 2:
			target = Vector2(float(pos_parts[0]), float(pos_parts[1]))

	if sim != null:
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
		if sim != null:
			sim.set("inside", false)
			sim.set("deep", false)
			sim.set("zone", 0)
			sim.set("hp", 100.0)
	warm(game, 40)

	var cam: Camera3D = game.get("cam") as Camera3D
	var cam_pos: Vector3 = Vector3.ZERO
	if cam != null:
		cam_pos = cam.global_position

	var actors_value: Variant = game.get("actors")
	var hero: Node = null
	if actors_value is Dictionary:
		hero = (actors_value as Dictionary).get("hero", null) as Node
	var hero_path: String = "null"
	if hero != null and is_instance_valid(hero):
		hero_path = str(hero.get_path())
	print("H | hero_path=%s" % hero_path)

	if cam != null:
		dump_critters(game, cam_pos, "H | ")

	print("SIM | " + (sim.get_class() if sim != null else "null"))
	if sim != null:
		sim.set("hp", 0.0)
	for _t in range(3):
		sim.call("tick", 1.0/60.0, Vector2.ZERO, false, 0.0)
	print("SIM | zone=" + str(sim.get("zone")) + " inside=" + str(sim.get("inside")) + " deep=" + str(sim.get("deep")) + " faint=" + str(sim.get("faint_left")) + " hp=" + str(sim.get("hp")))
	warm(game, 20)

	if cam != null:
		dump_critters(game, cam_pos, "H | after ")

	print("SIM | hp=" + (str(sim.get("hp")) if sim != null else "null") + " faint_left=" + (str(sim.get("faint_left")) if sim != null else "null"))
	print("DONE")
	quit(0)
