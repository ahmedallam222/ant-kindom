extends SceneTree
# Test-only: the frog arena with the ground dressing shown and hidden, same settled camera. Shows
# exactly what the dressing contributes there. Not in CI.
#   SHOTS=/dir xvfb-run -a godot --rendering-driver opengl3 --resolution 640x360 \
#     --path /workspace/repo4 --script res://tests/probes/probe_arena_ab.gd
const W = preload('res://src/World.gd')
const Bosses = preload('res://src/Bosses.gd')

var game: Node
var sc: Node

func _initialize() -> void:
	call_deferred('go')

func go() -> void:
	var shots: String = OS.get_environment('SHOTS')
	if shots.is_empty() or DisplayServer.get_name() == 'headless':
		quit(2)
		return
	var s := W.new()
	s.p = Bosses.FROG_HOME + Vector2(0.0, -4.0)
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
	game.pitch = 0.42
	game.yaw = PI
	for i in 30:
		game.last_focus = Vector3.ONE * 400.0
		game.update_scene(0.05)
	for i in 4:
		await process_frame
	game.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(shots.path_join('arena_on.png'))
	sc = _find_scatter(game)
	print('ARENA scatter=%s total=%d' % ['found' if sc != null else 'MISSING', sc.instance_total() if sc != null else 0])
	if sc != null:
		sc.visible = false
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(shots.path_join('arena_off.png'))
	var cam: Camera3D = game.get('cam')
	print('ARENA cam=(%.2f,%.2f,%.2f)' % [cam.global_position.x, cam.global_position.y, cam.global_position.z])
	quit(0)

func _find_scatter(n: Node) -> Node:
	if n.get_script() != null and String(n.get_script().resource_path).ends_with('GroundScatter.gd'):
		return n
	for c in n.get_children():
		var r: Node = _find_scatter(c)
		if r != null:
			return r
	return null
