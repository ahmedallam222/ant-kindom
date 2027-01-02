extends SceneTree
# Test-only: find a gameplay camera at the toy landmark that actually shows the block tops, then
# capture that view with the top dressing on and off. Not in CI.
#   SHOTS=/dir xvfb-run -a godot --rendering-driver opengl3 --resolution 640x360 \
#     --path /workspace/repo4 --script res://tests/probes/probe_toy_views.gd
const W = preload('res://src/World.gd')
const Landmarks = preload('res://src/Landmarks.gd')

var game: Node

func _initialize() -> void:
	call_deferred('go')

func go() -> void:
	var shots: String = OS.get_environment('SHOTS')
	if shots.is_empty() or DisplayServer.get_name() == 'headless':
		quit(2)
		return
	var s := W.new()
	s.p = Landmarks.TOY + Vector2(0.0, -9.0)
	s.face = Vector2(0.0, -1.0)
	s.low_fx = true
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
	var tops: Node = game.find_child('ToyTops', true, false)
	print('VIEWS | ToyTops=%s pieces=%s' % ['found' if tops != null else 'MISSING', str(tops.instance_total()) if tops != null else '0'])
	var views := [
		{'name': 'v1', 'p': Vector2(0.0, -9.0), 'pitch': 0.32, 'yaw': 0.0},
		{'name': 'v2', 'p': Vector2(0.0, -9.0), 'pitch': 0.62, 'yaw': 0.0},
		{'name': 'v3', 'p': Vector2(-5.0, -6.0), 'pitch': 0.50, 'yaw': 0.6},
	]
	for v in views:
		s.p = Landmarks.TOY + (v['p'] as Vector2)
		game.pitch = float(v['pitch'])
		game.yaw = float(v['yaw'])
		for i in 40:
			game.last_focus = Vector3.ONE * 400.0
			game.update_scene(0.05)
		game.ui.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(shots.path_join('toy_%s.png' % v['name']))
		var cam: Camera3D = game.get('cam')
		var hero: Node3D = game.get('actors').get('hero')
		print('VIEWS | %s hero=(%.2f,%.2f,%.2f) cam=(%.2f,%.2f,%.2f)' % [v['name'],
			hero.global_position.x, hero.global_position.y, hero.global_position.z,
			cam.global_position.x, cam.global_position.y, cam.global_position.z])
	quit(0)
