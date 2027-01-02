extends SceneTree
# Test-only A/B capture at the toy landmark: the same world, the same settled camera, once with the
# block-top dressing shown and once with it hidden. Not in CI.
#   SHOTS=/dir xvfb-run -a godot --rendering-driver opengl3 --resolution 640x360 \
#     --path /workspace/repo4 --script res://tests/probes/probe_toy_ab.gd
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
	var p: Vector2 = Landmarks.TOY + Vector2(0.0, -7.0)
	s.p = p
	s.face = Vector2(0.0, 1.0)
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
	game.pitch = 0.46
	game.yaw = PI
	for i in 40:
		game.last_focus = Vector3.ONE * 400.0
		game.update_scene(0.05)
	game.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(shots.path_join('toy_after.png'))
	var tops: Node = game.find_child('ToyTops', true, false)
	print('AB | ToyTops=%s' % ('found' if tops != null else 'MISSING'))
	if tops != null:
		tops.visible = false
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(shots.path_join('toy_before.png'))
	var cam: Camera3D = game.get('cam')
	print('AB | cam=(%.2f, %.2f, %.2f)' % [cam.global_position.x, cam.global_position.y, cam.global_position.z])
	quit(0)
