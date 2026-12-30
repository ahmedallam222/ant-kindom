extends SceneTree
var game: Node
func _initialize() -> void:
	call_deferred('go')
func go() -> void:
	var W = preload('res://src/World.gd')
	var s = W.new()
	s.fx = 1
	s.lang = 'ar'
	game = load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.s = s
	game.ui.s = s
	game.ui.mode = 'play'
	game.quality()
	game.set_physics_process(false)
	game.set_process(false)
	for i in 90:
		game.last_focus = Vector3.ONE * 400.0
		game.update_scene(0.05)
	var cam: Camera3D = game.cam
	print('CAM %s' % cam.global_position)
	print('NEST_ORIGIN %s' % game.land.nest.transform.origin)
	for x in [-3.0,-1.5,0.0,1.5,3.0]:
		var p := Vector3(x,2.0,0.55)
		var sp := cam.unproject_position(p)
		print('X %.1f -> screen %.0f,%.0f dist %.1f' % [x, sp.x, sp.y, cam.global_position.distance_to(p)])
	quit(0)
