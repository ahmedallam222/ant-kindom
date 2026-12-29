extends SceneTree
# Test-only: what frame rate does the game itself reach here, inside and outside?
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
	for i in 60:
		game.last_focus = Vector3.ONE * 400.0
		game.update_scene(0.05)
	for where in ['inside', 'outside']:
		if where == 'outside':
			s.inside = false
			s.p = Vector2(0.0, 16.0)
			for i in 40:
				game.last_focus = Vector3.ONE * 400.0
				game.update_scene(0.05)
		var frames := 12
		var t0: int = Time.get_ticks_msec()
		for i in frames:
			s.tick(1.0 / 60.0, Vector2.ZERO, false)
			game.last_focus = Vector3.ONE * 400.0
			game.update_scene(1.0 / 60.0)
			await process_frame
		var ms: float = float(Time.get_ticks_msec() - t0) / float(frames)
		print('FPS %s: %.1f ms per frame = %.1f fps (renderer=%s, fx=%d)' % [where, ms, 1000.0 / ms, RenderingServer.get_video_adapter_name(), s.fx])
	quit(0)
