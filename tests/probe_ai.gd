extends SceneTree

func _initialize() -> void:
	call_deferred("go")

func go() -> void:
	root.size = Vector2i(1280, 720)
	var game = load("res://Main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.ui.size = Vector2(1280, 720)
	for _i in range(40):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
		await process_frame
	game.command("slot0")
	for _i in range(40):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
		await process_frame
	game.ui.mode = "play"
	game.s.inside = false
	game.s.deep = false
	game.s.zone = 0
	game.s.hp = 100.0
	var pos_text := OS.get_environment("POS")
	if pos_text.is_empty():
		pos_text = "28,-14"
	var parts := pos_text.split(",")
	game.s.p = Vector2(float(parts[0]), float(parts[1]))
	for _i in range(20):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
		await process_frame
	var foes: Array = game.s.atlas.get('enemies', [])
	print("AI | foes=%d" % foes.size())
	var first_pos: Dictionary = {}
	var last_pos: Dictionary = {}
	var min_pair: float = INF
	var modes: Dictionary = {}
	var changes: int = 0
	var hp0: float = float(game.s.hp)
	for k in range(300):
		game.s.tick(1.0 / 60.0, Vector2.ZERO, false, 0.0)
		var player_pos: Vector2 = game.s.p
		for i in range(foes.size()):
			var ei: Dictionary = foes[i]
			var ai: Vector2 = ei['at']
			var indoor_i: bool = bool(ei.get('indoor', false))
			for j in range(i + 1, foes.size()):
				var ej: Dictionary = foes[j]
				var indoor_j: bool = bool(ej.get('indoor', false))
				if indoor_i == indoor_j:
					var aj: Vector2 = ej['at']
					var pair_dist: float = ai.distance_to(aj)
					if pair_dist < min_pair:
						min_pair = pair_dist
		for entry in foes:
			var e: Dictionary = entry
			var id: String = String(e.get('id', ''))
			var mode: String = String(e.get('mode', ''))
			var at: Vector2 = e['at']
			if modes.has(id) and String(modes[id]) != mode:
				changes += 1
			modes[id] = mode
			if k == 0:
				first_pos[id] = at
			if k == 299:
				last_pos[id] = at
		if k % 30 == 0:
			var report: Dictionary = {}
			var report_ids: Array = []
			for entry in foes:
				var e: Dictionary = entry
				var id: String = String(e.get('id', ''))
				report[id] = e
				report_ids.append(id)
			report_ids.sort()
			for id_value in report_ids:
				var id: String = String(id_value)
				var e: Dictionary = report[id]
				var kind: String = String(e.get('kind', ''))
				var mode: String = String(e.get('mode', ''))
				var at: Vector2 = e['at']
				var dist: float = player_pos.distance_to(at)
				var cool: float = float(e.get('cool', 0.0))
				var spd: float = float(e.get('spd', 0.0))
				print("AI | k=%3d id=%s kind=%s mode=%s at=%.2f,%.2f dist=%.2f cool=%.2f spd=%.2f" % [k, id, kind, mode, at.x, at.y, dist, cool, spd])
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
		await process_frame
	var ids: Array = first_pos.keys()
	ids.sort()
	for id_value in ids:
		var id: String = String(id_value)
		var start: Vector2 = first_pos[id]
		var finish: Vector2 = last_pos.get(id, start)
		print("AI | travel id=%s dist=%.2f" % [id, start.distance_to(finish)])
	print("AI | min_pair=%.3f" % min_pair)
	print("AI | mode_changes=%d" % changes)
	print("AI | hp %.1f -> %.1f" % [hp0, float(game.s.hp)])
	print("AI | done")
	quit(0)
