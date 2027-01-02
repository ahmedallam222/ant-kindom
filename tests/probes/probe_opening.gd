extends SceneTree
# Test-only: the first frame a new player sees.
var game: Node
func _initialize() -> void:
	call_deferred('go')
func go() -> void:
	var shots: String = OS.get_environment('SHOTS')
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
	print('OPEN p=%s inside=%s zone=%d hp=%.0f energy=%.0f objective=%s' % [str(s.p), str(s.inside), s.zone, s.hp, s.energy, s.objective(s) if s.has_method('objective') else 'n/a'])
	for i in 60:
		game.last_focus = Vector3.ONE * 400.0
		game.update_scene(0.05)
	game.ui.queue_redraw()
	await process_frame
	game.ui.queue_redraw()
	RenderingServer.force_draw()
	var img: Image = root.get_texture().get_image()
	img.save_png(shots + '/opening.png')
	print('OPEN saved %s' % shots)
	quit(0)
