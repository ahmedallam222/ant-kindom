extends SceneTree

const WARMUP_SCRIPT_PATH := "res://src/Warmup.gd"
const FRAME_DELTA := 1.0 / 60.0

var failures := 0


func check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: " + message)
	else:
		failures += 1
		print("FAIL: " + message)


func _initialize() -> void:
	call_deferred("go")


func run_frames(game: Node, count: int) -> void:
	for _i in range(count):
		game.call("_process", FRAME_DELTA)


func go() -> void:
	var packed: PackedScene = load("res://Main.tscn") as PackedScene
	check(packed != null, "Main.tscn loads")
	if packed == null:
		_finish()
		return
	var game: Node = packed.instantiate()
	root.add_child(game)
	run_frames(game, 40)

	var warmup: Node = game.get("warmup") as Node
	check(warmup != null, "Game owns a warm-up node")
	if warmup == null:
		_finish()
		return
	check(warmup.get_script() != null and (warmup.get_script() as Script).resource_path == WARMUP_SCRIPT_PATH,
		"Warm-up node runs res://src/Warmup.gd")
	check(warmup.is_inside_tree(), "Warm-up node is in the scene tree")

	var player_camera: Camera3D = game.get("cam") as Camera3D
	check(player_camera != null, "Game exposes its player camera as cam")
	if player_camera == null:
		_finish()
		return

	warmup.call("collect", game)
	var pending_before: int = int(warmup.call("pending"))
	check(pending_before > 0, "collect() queues materials (pending=%d)" % pending_before)

	warmup.call("step", player_camera)
	var probes: Array = warmup.get("probes")
	check(probes.size() > 0, "step() creates probes (probes=%d)" % probes.size())

	var warm_camera: Camera3D = warmup.get("warm_camera") as Camera3D
	check(warm_camera != null, "Warm-up owns its own camera")

	var checked: int = 0
	var leaked: int = 0
	var warm_seen: int = 0
	for probe in probes:
		if probe is GeometryInstance3D:
			checked += 1
			if ((probe as GeometryInstance3D).layers & player_camera.cull_mask) != 0:
				leaked += 1
			if warm_camera != null and ((probe as GeometryInstance3D).layers & warm_camera.cull_mask) != 0:
				warm_seen += 1
	check(checked > 0, "At least one warm-up probe was checked")
	check(leaked == 0, "No probe is on a layer the player camera renders (%d checked, %d leaked)" % [checked, leaked])
	check(warm_seen == checked and checked > 0,
		"Every probe is on a layer the warm camera renders (%d of %d)" % [warm_seen, checked])

	var pending_after: int = pending_before
	for _i in range(4):
		warmup.call("step", player_camera)
	pending_after = int(warmup.call("pending"))
	check(pending_after < pending_before,
		"Queue drains as probes are stepped (pending %d -> %d)" % [pending_before, pending_after])

	_finish()


func _finish() -> void:
	print("TOTAL fails=%d" % failures)
	quit(1 if failures > 0 else 0)
