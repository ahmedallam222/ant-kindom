extends SceneTree
# Outdoor camera must keep line-of-sight clearance near landmarks and bosses.
const W = preload('res://src/World.gd')
const CamSolve = preload('res://src/CamSolve.gd')
const Landmarks = preload('res://src/Landmarks.gd')
const Bosses = preload('res://src/Bosses.gd')
var fails := 0

func check(ok: bool, msg: String) -> void:
	print(('PASS' if ok else 'FAIL') + ' | ' + msg)
	if not ok:
		fails += 1

func _initialize() -> void:
	call_deferred('go')

func go() -> void:
	var game: Node = load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	var s := W.new()
	s.inside = false
	s.deep = false
	s.zone = 0
	s.fx = 1
	game.s = s
	game.ui.s = s
	game.ui.mode = 'play'
	game.quality()

	var sites: Array = [
		['toy', Landmarks.TOY + Vector2(2.2, 1.4)],
		['honey', Landmarks.HONEY + Vector2(2.0, -1.5)],
		['watch', Landmarks.WATCH + Vector2(-2.4, 1.8)],
		['cap', Landmarks.CAP + Vector2(2.6, 1.2)],
		['mantis', Bosses.MANTIS_HOME + Vector2(1.6, 1.1)],
		['frog', Bosses.FROG_HOME + Vector2(-1.8, 1.4)],
		['garden', Vector2(0, 4)],
	]
	for row in sites:
		s.p = row[1]
		s.face = Vector2(0, -1)
		if String(row[0]) == 'mantis':
			s.bosses.engaged = 'mantis'
			s.bosses.mantis.x = Bosses.MANTIS_HOME.x
			s.bosses.mantis.z = Bosses.MANTIS_HOME.y
		elif String(row[0]) == 'frog':
			s.bosses.engaged = 'frog'
			s.bosses.frog.x = Bosses.FROG_HOME.x
			s.bosses.frog.z = Bosses.FROG_HOME.y
		else:
			s.bosses.engaged = ''
		for i in 8:
			game.update_scene(1.0 / 60.0)
		var hero: Vector3 = game.actors.hero.position
		var cam: Vector3 = game.cam.position
		var ground: float = game.ground_y(Vector2(cam.x, cam.z))
		check(cam.y >= ground + 0.32, String(row[0]) + ': camera stays above terrain')
		check(cam.distance_to(hero) > 0.8, String(row[0]) + ': camera is not inside the hero')
		var extra: Array = []
		if game.chunk_streamer != null and game.chunk_streamer.has_method('camera_blockers'):
			extra = game.chunk_streamer.camera_blockers()
		check(CamSolve.los_clear(hero + Vector3.UP * 0.26, cam, Callable(game, 'ground_y'), extra), String(row[0]) + ': camera line of sight stays clear of landmark volumes')
		if String(row[0]) in ['mantis', 'frog']:
			var boss_p: Vector2 = Bosses.MANTIS_HOME if String(row[0]) == 'mantis' else Bosses.FROG_HOME
			var boss_v := Vector3(boss_p.x, game.ground_y(boss_p) + 0.4, boss_p.y)
			check(cam.distance_to(boss_v) > 1.1, String(row[0]) + ': camera stays outside the boss body')

	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	print('TOTAL fails=', fails)
	quit(1 if fails > 0 else 0)
