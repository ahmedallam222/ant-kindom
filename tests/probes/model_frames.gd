extends SceneTree
# Visual stills of studio glTF landmarks, hero ant, spider, beetle, and bosses.
const W = preload('res://src/World.gd')
const Landmarks = preload('res://src/Landmarks.gd')
const Bosses = preload('res://src/Bosses.gd')

var shot_cam: Camera3D

func _initialize() -> void:
	call_deferred('go')

func _shot(game: Node, path: String, cam_pos: Vector3, look: Vector3) -> void:
	game.update_scene(1.0 / 60.0)
	game.cam.current = false
	shot_cam.current = true
	shot_cam.position = cam_pos
	shot_cam.look_at(look)
	await process_frame
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(path)
	print('SHOT ', path)

func go() -> void:
	var shots := OS.get_environment('SHOTS')
	if shots == '':
		shots = '/tmp/model_frames'
	DirAccess.make_dir_recursive_absolute(shots)
	shot_cam = Camera3D.new()
	shot_cam.fov = 48.0
	shot_cam.near = 0.05
	shot_cam.far = 260.0
	root.add_child(shot_cam)
	var game: Node = load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	await process_frame
	var fresh := W.new()
	fresh.inside = false
	fresh.deep = false
	fresh.zone = 0
	fresh.fx = 2
	game.s = fresh
	game.ui.s = fresh
	game.ui.mode = 'play'
	game.ui.visible = false
	game.ui.zoom = 1.0
	game.quality()

	var sites := [
		['honey_jar', Landmarks.HONEY + Vector2(0.0, 8.5), Landmarks.HONEY, Vector3(6.4, 5.6, 9.2), Vector3(0.0, 3.2, 0.0)],
		['wristwatch', Landmarks.WATCH + Vector2(0.0, 6.5), Landmarks.WATCH, Vector3(4.2, 4.4, 6.6), Vector3(0.0, 0.45, 0.0)],
		['bottle_cap', Landmarks.CAP + Vector2(0.0, 9.5), Landmarks.CAP, Vector3(7.2, 5.6, 10.4), Vector3(0.0, 0.7, 0.0)],
		['toy_blocks', Landmarks.TOY + Vector2(0.0, 9.0), Landmarks.TOY, Vector3(6.2, 4.8, 8.8), Vector3(0.0, 2.2, 0.0)],
		['hero_ant', Vector2(0.0, 1.6), Vector2(0.0, 0.4), Vector3(0.85, 0.62, 1.15), Vector3(0.0, 0.22, 0.0)],
	]
	for row in sites:
		game.s.p = row[1]
		var dest: Vector2 = row[2]
		game.s.face = (dest - game.s.p).normalized()
		game.s.bosses.engaged = ''
		for i in 12:
			game.update_scene(1.0 / 60.0)
		var gy: float = game.ground_y(dest)
		var origin := Vector3(dest.x, gy, dest.y)
		if String(row[0]) == 'hero_ant':
			origin = game.actors.hero.global_position
		await _shot(game, shots.path_join(String(row[0]) + '.png'), origin + row[3], origin + row[4])

	game.s.ecology = W.EcoLifeMod.make()
	game.s.ecology['js_active'] = true
	game.s.ecology['js_x'] = 6.0
	game.s.ecology['js_z'] = 8.0
	game.s.ecology['rh_x'] = 10.0
	game.s.ecology['rh_z'] = 6.0
	game.s.p = Vector2(6.0, 9.5)
	game.s.face = Vector2(0.0, -1.0)
	for i in 10:
		game.update_scene(1.0 / 60.0)
	var spider := Vector3(6.0, game.ground_y(Vector2(6.0, 8.0)) + 0.28, 8.0)
	await _shot(game, shots.path_join('jumping_spider.png'), spider + Vector3(1.35, 0.95, 1.7), spider)
	game.s.p = Vector2(10.0, 7.7)
	game.s.face = Vector2(0.0, -1.0)
	for i in 10:
		game.update_scene(1.0 / 60.0)
	var beetle := Vector3(10.0, game.ground_y(Vector2(10.0, 6.0)) + 0.32, 6.0)
	await _shot(game, shots.path_join('rhino_beetle.png'), beetle + Vector3(2.15, 1.85, 2.7), beetle + Vector3(0.0, 0.42, 0.0))
	game.s.p = Vector2(8.0, 9.0)
	for i in 8:
		game.update_scene(1.0 / 60.0)
	await _shot(game, shots.path_join('jumping_spider_rhino.png'), Vector3(8.0, game.ground_y(Vector2(8.0, 7.0)) + 2.6, 11.0), Vector3(8.0, 0.35, 7.0))

	game.s.p = Bosses.MANTIS_HOME + Vector2(0.0, 4.2)
	game.s.face = Vector2(0.0, -1.0)
	game.s.bosses.engaged = 'mantis'
	game.s.bosses.mantis.x = Bosses.MANTIS_HOME.x
	game.s.bosses.mantis.z = Bosses.MANTIS_HOME.y
	game.s.bosses.mantis.defeated = false
	game.s.bosses.mantis.phase = 'idle'
	for i in 12:
		game.update_scene(1.0 / 60.0)
	var mantis := Vector3(Bosses.MANTIS_HOME.x, game.ground_y(Bosses.MANTIS_HOME) + 0.55, Bosses.MANTIS_HOME.y)
	await _shot(game, shots.path_join('orchid_mantis.png'), mantis + Vector3(1.55, 1.15, 2.05), mantis + Vector3(0.0, 0.15, 0.0))

	game.s.p = Bosses.FROG_HOME + Vector2(0.0, 4.4)
	game.s.face = Vector2(0.0, -1.0)
	game.s.bosses.engaged = 'frog'
	game.s.bosses.frog.x = Bosses.FROG_HOME.x
	game.s.bosses.frog.z = Bosses.FROG_HOME.y
	game.s.bosses.frog.defeated = false
	game.s.bosses.frog.phase = 'idle'
	for i in 12:
		game.update_scene(1.0 / 60.0)
	var frog := Vector3(Bosses.FROG_HOME.x, game.ground_y(Bosses.FROG_HOME) + 0.4, Bosses.FROG_HOME.y)
	await _shot(game, shots.path_join('pond_frog.png'), frog + Vector3(2.5, 1.8, 3.2), frog)

	game.ambience.halt()
	game.player.stop()
	game.free()
	shot_cam.free()
	await process_frame
	quit(0)
