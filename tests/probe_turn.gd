extends SceneTree
# Test-only: does the hero body follow the direction it walks, and how fast?
var game: Node
func _initialize() -> void:
	call_deferred('go')
func go() -> void:
	var W = preload('res://src/World.gd')
	var s = W.new()
	s.p = Vector2(0.0, 12.0)
	s.inside = false
	s.zone = 0
	s.face = Vector2(0.0, -1.0)
	s.fx = 1
	s.lang = 'ar'
	s.seconds = 32.0
	game = load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.s = s
	game.ui.s = s
	game.ui.mode = 'play'
	game.quality()
	game.set_physics_process(false)
	game.set_process(false)
	for i in 10:
		game.update_scene(0.05)
	var dirs := [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]
	var names := ['north', 'east', 'south', 'west']
	for fps in [30, 60, 120, 144]:
		game.dt_last = 1.0 / float(fps)
		s.face = Vector2(0.0, -1.0)
		for i in 30:
			game.actor('hero', 'player', s.p, s.inside, s.face, 2.4)
		s.face = Vector2(1.0, 0.0)
		var tgt: float = atan2(-1.0, 0.0)
		var fr := -1
		for i in 200:
			game.actor('hero', 'player', s.p, s.inside, s.face, 2.4)
			if absf(wrapf(game.actors.hero.rotation.y - tgt, -PI, PI)) < deg_to_rad(10.0):
				fr = i + 1
				break
		print('TURN fps=%d -> 90 deg settled within 10 deg after %d frames = %.3f s' % [fps, fr, float(fr) / float(fps)])
	game.dt_last = 0.0
	for d in 4:
		s.face = dirs[d]
		var target: float = atan2(-dirs[d].x, -dirs[d].y)
		var start: float = game.actors.hero.rotation.y
		var line := PackedStringArray()
		var frames_to_10 := -1
		for i in 14:
			game.actor('hero', 'player', s.p, s.inside, s.face, 2.4)
			var r: float = game.actors.hero.rotation.y
			var err: float = absf(wrapf(r - target, -PI, PI))
			line.append('%.0f' % rad_to_deg(err))
			if frames_to_10 < 0 and err < deg_to_rad(10.0):
				frames_to_10 = i + 1
		print('TURN -> %-5s start_err=%.0f deg | err per frame: %s | within 10 deg after %d frames' % [names[d], rad_to_deg(absf(wrapf(start - target, -PI, PI))), ' '.join(line), frames_to_10])
	# standing still: does the body drift?
	s.face = Vector2(0, -1)
	for i in 20:
		game.actor('hero', 'player', s.p, s.inside, s.face, 0.0)
	var r1: float = game.actors.hero.rotation.y
	for i in 40:
		game.actor('hero', 'player', s.p, s.inside, s.face, 0.0)
	var r2: float = game.actors.hero.rotation.y
	print('TURN standing still: rotation %.3f -> %.3f rad (drift %.4f)' % [r1, r2, absf(r2 - r1)])
	quit(0)
