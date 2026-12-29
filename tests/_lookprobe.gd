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
	if OS.get_environment('STOCKS') != '':
		game.s.stocks = int(OS.get_environment('STOCKS'))
	game.set_physics_process(false)
	game.set_process(false)
	for i in 90:
		game.last_focus = Vector3.ONE * 400.0
		game.update_scene(0.05)
	game.ui.queue_redraw()
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png('/tmp/look4/%s.png' % OS.get_environment('TAG'))
	print('SHOT')
	quit(0)
