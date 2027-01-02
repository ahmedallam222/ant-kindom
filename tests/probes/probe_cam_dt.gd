extends SceneTree
# Test-only: does the camera settle the same way at different frame rates?
var game: Node
func _initialize() -> void:
	call_deferred('go')
func go() -> void:
	var W = preload('res://src/World.gd')
	var Landmarks = preload('res://src/Landmarks.gd')
	var results := {}
	for fps in [30, 144]:
		var s = W.new()
		s.fx = 1
		s.lang = 'ar'
		s.inside = false
		s.p = Landmarks.HONEY + Vector2(0.0, -9.0)
		game = load('res://Main.tscn').instantiate()
		root.add_child(game)
		game.s = s
		game.ui.s = s
		game.ui.mode = 'play'
		game.quality()
		game.set_physics_process(false)
		game.set_process(false)
		# settle far from the jar first, then step into its pull and watch the camera react
		s.p = Vector2(0.0, 12.0)
		for i in 60:
			game.last_focus = Vector3.ONE * 400.0
			game.update_scene(0.05)
		# Walk in from outside the jar's pull instead of teleporting, so the camera never hits its
		# 6.5 m snap and we measure the blend itself.
		s.p = Landmarks.HONEY + Vector2(6.0, -6.0)
		var dt := 1.0 / float(fps)
		var t := 0.0
		var samples: Array = []
		var goal: Vector2 = Landmarks.HONEY + Vector2(3.2, -3.2)
		while t < 1.25:
			var dir: Vector2 = (goal - s.p).normalized() if s.p.distance_to(goal) > 0.4 else Vector2.ZERO
			s.tick(dt, dir * 0.9, false)
			game.last_focus = Vector3.ONE * 400.0
			game.update_scene(dt)
			t += dt
			if absf(t - 0.033) < dt * 0.5 or absf(t - 0.066) < dt * 0.5 or absf(t - 0.1) < dt * 0.5 or absf(t - 0.2) < dt * 0.5 or absf(t - 0.4) < dt * 0.5 or absf(t - 1.2) < dt * 0.5:
				var d: float = game.cam.global_position.distance_to(Vector3(s.p.x, 0.0, s.p.y))
				var yaw_deg: float = rad_to_deg(atan2(game.cam.global_position.x - s.p.x, game.cam.global_position.z - s.p.y))
				samples.append('t=%.2f dist=%.2f yaw=%.0f' % [t, d, yaw_deg])
		results[fps] = samples
		print('CAM fps=%d: %s' % [fps, ' | '.join(samples)])
		game.queue_free()
		await process_frame
	quit(0)
