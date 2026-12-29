extends SceneTree

const STEP: float = 1.0 / 60.0

var game: Node = null


func _initialize() -> void:
	call_deferred("go")


func advance() -> void:
	var preview: float = float(game.get("preview"))
	game.set("preview", preview + STEP)
	game.call("_process", STEP)


func report(tag: String) -> void:
	var sim: Object = game.get("s") as Object
	var live: Object = game.get("s") as Object
	var actors_value: Variant = game.get("actors")
	var hero: Node = null
	if actors_value is Dictionary:
		hero = (actors_value as Dictionary).get("hero", null) as Node
	var hero_pos: String = "null"
	if hero != null and is_instance_valid(hero):
		hero_pos = "(%.2f, %.2f, %.2f)" % [hero.global_position.x, hero.global_position.y, hero.global_position.z]
	var ui_node: Control = game.get("ui") as Control
	print("DIAG | %-22s sim_id=%s live_id=%s same=%s p=%s inside=%s zone=%s hero=%s cargo='%s' mode=%s" % [
		tag,
		str(sim.get_instance_id()) if sim != null else "null",
		str(live.get_instance_id()) if live != null else "null",
		str(sim == live),
		str(sim.get("p")) if sim != null else "null",
		str(sim.get("inside")) if sim != null else "null",
		str(sim.get("zone")) if sim != null else "null",
		hero_pos,
		str(sim.get("cargo")) if sim != null else "null",
		str(ui_node.get("mode")) if ui_node != null else "null"])


func go() -> void:
	root.size = Vector2i(960, 540)
	var scene: PackedScene = load("res://Main.tscn") as PackedScene
	game = scene.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var ui: Control = game.get("ui") as Control
	if ui != null:
		ui.size = Vector2(960, 540)

	report("after add")
	for _i in range(40):
		advance()
	report("after 40 frames")

	game.call("command", "slot0")
	report("after slot0")
	var ui_after: Control = game.get("ui") as Control
	if ui_after != null:
		ui_after.set("mode", "play")
	report("after mode=play")
	for _i in range(20):
		advance()
	report("after 20 frames")

	var sim: Object = game.get("s") as Object
	sim.set("inside", false)
	sim.set("deep", false)
	sim.set("zone", 0)
	sim.set("hp", 100.0)
	sim.set("cargo", "")
	sim.set("p", Vector2(0.0, -16.0))
	sim.call("tick", STEP, Vector2.ZERO, false, 0.0)
	advance()
	report("after set p")
	for _i in range(10):
		advance()
	report("after settle")

	print("DIAG | action=%s" % str(sim.call("action")))
	sim.call("interact")
	report("after interact 1")
	sim.call("interact")
	report("after interact 2")

	for i in range(8):
		sim.call("tick", STEP, Vector2.ZERO, false, 0.0)
		advance()
		report("frame %d" % (i + 1))
	quit(0)
