extends SceneTree

func _initialize() -> void:
	call_deferred("go")

func go() -> void:
	root.size = Vector2i(640, 360)
	var t0: int = Time.get_ticks_usec()
	var game = load("res://Main.tscn").instantiate()
	root.add_child(game)
	var t1: int = Time.get_ticks_usec()
	print("PERF | build_ms=%.1f" % [float(t1 - t0) / 1000.0])
	game.set_physics_process(false)
	game.ui.size = Vector2(640, 360)
	var tw: int = Time.get_ticks_usec()
	for _i in range(40):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
		await process_frame
	print("PERF | warmup_ms=%.1f" % [float(Time.get_ticks_usec() - tw) / 1000.0])
	game.command("slot0")
	for _i in range(40):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
		await process_frame
	var positions: Array[String] = ["-9,12", "28,-14"]
	for pos in positions:
		var tick_us: int = 0
		var view_us: int = 0
		var frame_max_us: int = 0
		game.ui.mode = "play"
		game.s.inside = false
		game.s.deep = false
		game.s.zone = 0
		game.s.hp = 100.0
		var parts: PackedStringArray = pos.split(",")
		var world_position: Vector2 = Vector2(parts[0].to_float(), parts[1].to_float())
		game.s.p = world_position
		for _i in range(20):
			game.preview += 1.0 / 60.0
			game._process(1.0 / 60.0)
			await process_frame
		for _i in range(120):
			var a: int = Time.get_ticks_usec()
			game.s.tick(1.0 / 60.0, Vector2.ZERO, false, 0.0)
			var b: int = Time.get_ticks_usec()
			game.preview += 1.0 / 60.0
			game._process(1.0 / 60.0)
			var c: int = Time.get_ticks_usec()
			tick_us += b - a
			view_us += c - b
			frame_max_us = maxi(frame_max_us, c - a)
			await process_frame
		print("PERF | pos=%s tick_ms_avg=%.2f view_ms_avg=%.2f frame_ms_avg=%.2f frame_ms_max=%.2f" % [pos, tick_us / 120.0 / 1000.0, view_us / 120.0 / 1000.0, (tick_us + view_us) / 120.0 / 1000.0, frame_max_us / 1000.0])
		var meshes: Array = game.find_children("*", "MeshInstance3D", true, false)
		var nodes: Array = game.find_children("*", "Node3D", true, false)
		print("PERF | pos=%s meshes=%d nodes=%d" % [pos, meshes.size(), nodes.size()])
		var visible_meshes: int = 0
		for entry in meshes:
			var mi: MeshInstance3D = entry as MeshInstance3D
			if mi == null:
				continue
			if mi.is_visible_in_tree():
				visible_meshes += 1
		print("PERF | pos=%s visible_meshes=%d" % [pos, visible_meshes])
	print("PERF | done")
	quit(0)