extends SceneTree
# Test-only: frame one named creature at close range so material changes can be judged on pixels.
const W = preload('res://src/World.gd')
var game: Node
func _initialize() -> void:
	call_deferred('go')
func grab() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()
func go() -> void:
	var site: String = OS.get_environment('SITE')
	var tag: String = OS.get_environment('TAG')
	var shots: String = OS.get_environment('SHOTS')
	var want: String = OS.get_environment('WANT')
	var dist: float = float(OS.get_environment('DIST'))
	if site.is_empty() or tag.is_empty() or shots.is_empty() or want.is_empty():
		quit(2)
		return
	if dist <= 0.0:
		dist = 0.6
	var parts: PackedStringArray = site.split(',')
	var s := W.new()
	s.p = Vector2(parts[0].to_float(), parts[1].to_float())
	s.face = Vector2(0.0, -1.0)
	s.low_fx = true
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
	game.yaw = 0.0
	game.pitch = 0.25
	for i in 30:
		game.last_focus = Vector3.ONE * 400.0
		game.update_scene(0.05)
	var target: Node3D = null
	var best := 1e9
	var anchor := Vector3(s.p.x, 0.0, s.p.y)
	for n in game.find_children(want + '*', '', true, false):
		if n is Node3D:
			var d: float = n.global_position.distance_to(anchor)
			if d > 0.05 and d < best:
				best = d
				target = n
	if target == null:
		print('TARGET none')
		quit(3)
		return
	print('TARGET ', target.name, ' at ', target.global_position)
	var cam: Camera3D = game.get('cam')
	cam.fov = 45.0
	cam.global_position = target.global_position + Vector3(0.0, dist * 0.45, dist)
	cam.look_at(target.global_position)
	# No further update_scene: it drives the follow camera back to the player.
	await process_frame
	await process_frame
	var img: Image = await grab()
	img.save_png(shots.path_join(tag + '.png'))
	print('SHOT | ', tag, ' saved')
	quit()
