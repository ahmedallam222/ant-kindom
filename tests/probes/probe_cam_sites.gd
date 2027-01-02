extends SceneTree
# Test-only capture probe for the camera standoff comparison. Not in CI.
# SITE=<name> SHOTS=/dir xvfb-run -a godot --rendering-driver opengl3 --resolution 640x360 \
#   --path /workspace/clean --script res://tests/probes/probe_cam_sites.gd
const W = preload('res://src/World.gd')
const Landmarks = preload('res://src/Landmarks.gd')
const Vertical = preload('res://src/Vertical.gd')
const Bosses = preload('res://src/Bosses.gd')

var game: Node

func _initialize() -> void:
	call_deferred('go')

func go() -> void:
	var site: String = OS.get_environment('SITE')
	var shots: String = OS.get_environment('SHOTS')
	if site.is_empty() or shots.is_empty() or DisplayServer.get_name() == 'headless':
		quit(2)
		return
	var s := W.new()
	var p := Vector2(0.0, 12.0)
	match site:
		'honey_behind':
			p = Landmarks.HONEY + Vector2(0.0, -4.0)
		'trunk_behind':
			p = Vertical.TRUNK + Vector2(0.0, -4.0)
		'toy_behind':
			p = Landmarks.TOY + Vector2(0.0, -5.0)
		'boss_frog':
			p = Bosses.FROG_HOME
			s.bosses.engaged = 'frog'
			# The frog must sit between the lens and the hero for this site to mean anything: the
			# lens sits behind the hero at +Z, so a boss two metres in front of the hero is on the
			# line of sight. The first version put the frog exactly on the hero, which no camera
			# can fix and which made the site look unfixable.
			s.bosses.frog.x = p.x
			s.bosses.frog.z = p.y + 2.0
		'open_garden':
			p = Vector2(0.0, 12.0)
		_:
			quit(3)
			return
	s.p = p
	s.face = Vector2(0.0, -1.0)
	# Quality is explicit: FX=<0|1|2> picks a preset, LOWQ=1 forces the low path.
	s.fx = int(OS.get_environment('FX')) if not OS.get_environment('FX').is_empty() else -1
	s.low_fx = OS.get_environment('LOWQ') == '1'
	s.lang = 'ar'
	s.inside = false
	s.seconds = 32.0
	game = load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.s = s
	game.ui.s = s
	game.ui.mode = 'play'
	game.quality()
	game.set_physics_process(false)
	game.set_process(false)
	game.pitch = 0.32
	game.yaw = 0.0
	# update_scene advances the camera. Awaiting a frame in between only renders, and at 640x360 in
	# software GL a rendered frame costs about 360 ms, so the camera settles first and the frame is
	# drawn once, for the capture.
	var t1: int = Time.get_ticks_msec()
	for i in 40:
		game.last_focus = Vector3.ONE * 400.0
		game.update_scene(0.05)
	print('TIME | 40 update_scene = %d ms' % (Time.get_ticks_msec() - t1))
	game.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var cam: Camera3D = game.get('cam')
	var hero: Node3D = game.get('actors').get('hero')
	if root.get_texture().get_image().save_png(shots.path_join(site + '.png')) != OK:
		quit(1)
		return
	print('CAM | %s hero=(%.2f, %.2f, %.2f) cam=(%.2f, %.2f, %.2f) dist=%.2f' % [
		site, hero.global_position.x, hero.global_position.y, hero.global_position.z,
		cam.global_position.x, cam.global_position.y, cam.global_position.z,
		cam.global_position.distance_to(hero.global_position + Vector3.UP * 0.26)])
	quit(0)
