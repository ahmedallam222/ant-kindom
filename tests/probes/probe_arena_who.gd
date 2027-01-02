extends SceneTree
# Test-only: which node draws the arena floor. Renders the same frame repeatedly, hiding one
# candidate at a time, and reports the mean brightness of the floor patch each time. Not in CI.
const W = preload('res://src/World.gd')
const Bosses = preload('res://src/Bosses.gd')

var game: Node

func _initialize() -> void:
	call_deferred('go')

func go() -> void:
	var shots: String = OS.get_environment('SHOTS')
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
	game.pitch = 0.32
	game.yaw = 0.0
	for i in 30:
		game.last_focus = Vector3.ONE * 400.0
		game.update_scene(0.05)
	var cands := _candidates(game)
	print('WHO candidates=%s' % str(cands.keys()))
	for key in cands:
		var nodes: Array = cands[key]
		for n in nodes:
			if is_instance_valid(n):
				n.visible = false
		await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		print('WHO %s floor_mean=%.1f' % [key, _floor_mean(img)])
		for n in nodes:
			if is_instance_valid(n):
				n.visible = true
		await process_frame
	quit(0)

func _floor_mean(img: Image) -> float:
	var sum: float = 0.0
	var n: int = 0
	for y in range(200, 300, 4):
		for x in range(80, 260, 4):
			var c: Color = img.get_pixel(x, y)
			sum += (c.r + c.g + c.b) / 3.0
			n += 1
	return 100.0 * sum / float(maxi(n, 1))

func _candidates(root_node: Node) -> Dictionary:
	var out := {'land': [], 'terrain': [], 'lake': [], 'meadow': []}
	_collect(root_node, out)
	return out

func _collect(n: Node, out: Dictionary) -> void:
	var sp := ''
	if n.get_script() != null:
		sp = String(n.get_script().resource_path)
	if sp.ends_with('Land.gd'):
		out['land'].append(n)
	if sp.ends_with('LakeView.gd'):
		out['lake'].append(n)
	if sp.ends_with('Meadow.gd'):
		out['meadow'].append(n)
	if n is MeshInstance3D and n.is_in_group('terrain'):
		out['terrain'].append(n)
	for c in n.get_children():
		_collect(c, out)
