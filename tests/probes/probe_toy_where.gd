extends SceneTree
# Test-only: where the toy landmark actually is in the toy-site gameplay frame. Captures the frame,
# then hides the landmark and captures again, so the difference is the crates' screen region.
#   SHOTS=/dir xvfb-run -a godot --rendering-driver opengl3 --resolution 640x360 \
#     --path /workspace/repo4 --script res://tests/probes/probe_toy_where.gd
const W = preload('res://src/World.gd')
const Landmarks = preload('res://src/Landmarks.gd')

func _initialize() -> void:
	call_deferred('go')

func go() -> void:
	var shots: String = OS.get_environment('SHOTS')
	if shots.is_empty() or DisplayServer.get_name() == 'headless':
		quit(2)
		return
	var s := W.new()
	s.p = Landmarks.TOY + Vector2(0.0, -7.0)
	s.face = Vector2(0.0, 1.0)
	s.low_fx = true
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
	game.pitch = 0.46
	game.yaw = 0.0
	for i in 40:
		game.last_focus = Vector3.ONE * 400.0
		game.update_scene(0.05)
	game.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(shots.path_join('where_on.png'))
	var block: Node = game.find_child('Block2', true, false)
	var toy: Node = block.get_parent() if block != null else null
	print('WHERE toy=%s' % ('found' if toy != null else 'MISSING'))
	if toy != null:
		toy.visible = false
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(shots.path_join('where_off.png'))
	quit(0)
