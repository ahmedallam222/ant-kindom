extends SceneTree
# Test-only: the frog site with the frog faded, and with the frog gone entirely. Answers whether the
# hero is actually behind the frog or somewhere else in the frame. Not in CI.
#   SHOTS=/dir xvfb-run -a godot --rendering-driver opengl3 --resolution 640x360 \
#     --path /workspace/repo4 --script res://tests/probes/probe_boss3.gd
const W = preload('res://src/World.gd')
const Bosses = preload('res://src/Bosses.gd')

func _initialize() -> void:
	call_deferred('go')

func go() -> void:
	var shots: String = OS.get_environment('SHOTS')
	if shots.is_empty() or DisplayServer.get_name() == 'headless':
		quit(2)
		return
	var s := W.new()
	var p: Vector2 = Bosses.FROG_HOME
	s.bosses.engaged = 'frog'
	s.bosses.frog.x = p.x
	s.bosses.frog.z = p.y + 2.0
	s.p = p
	s.face = Vector2(0.0, -1.0)
	# Quality is explicit: FX=<0|1|2> picks a preset, LOWQ=1 forces the low path.
	s.fx = int(OS.get_environment('FX')) if not OS.get_environment('FX').is_empty() else -1
	s.low_fx = OS.get_environment('LOWQ') == '1'
	s.lang = 'ar'
	s.inside = false
	s.seconds = 32.0
	var game: Node = load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.s = s
	game.ui.s = s
	game.ui.mode = 'play'
	game.quality()
	game.set_physics_process(false)
	game.set_process(false)
	game.pitch = 0.32
	game.yaw = 0.0
	for i in 40:
		game.last_focus = Vector3.ONE * 400.0
		game.update_scene(0.05)
	game.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(shots.path_join('boss3_faded.png'))
	var frog: Node3D = game.find_child('Model_boss_pond_frog', true, false)
	var hero: Node3D = game.get('actors').get('hero')
	var cam: Camera3D = game.get('cam')
	var chest: Vector3 = hero.global_position + Vector3.UP * 0.26
	var sp: Vector2 = cam.unproject_position(chest)
	print('B3 frog=%s hero=(%.2f,%.2f,%.2f) frog_at=(%.2f,%.2f,%.2f) cam=(%.2f,%.2f,%.2f)' % [
		'found' if frog != null else 'MISSING',
		hero.global_position.x, hero.global_position.y, hero.global_position.z,
		frog.global_position.x if frog != null else -999.0,
		frog.global_position.y if frog != null else -999.0,
		frog.global_position.z if frog != null else -999.0,
		cam.global_position.x, cam.global_position.y, cam.global_position.z])
	print('B3 hero_screen=(%.1f,%.1f) behind=%s dist=%.2f' % [sp.x, sp.y,
		str(cam.is_position_behind(chest)), cam.global_position.distance_to(chest)])
	if frog != null:
		frog.visible = false
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(shots.path_join('boss3_nofrog.png'))
	quit(0)
