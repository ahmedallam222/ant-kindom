extends SceneTree
# Test-only: a scripted first minute, captured as frames so it can be watched as a video.
#   SHOTS=/dir FROM=0 TO=22 xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 \
#     --path <repo> --script res://tests/probes/probe_playthrough.gd
# The whole run is simulated from t=0 in every invocation; only the frames inside [FROM, TO) are
# written, so a long recording can be produced in pieces without the sim drifting.
var FPS := 5.0
const DURATION := 40.0
var game: Node

func _initialize() -> void:
	call_deferred('go')

func go() -> void:
	var shots: String = OS.get_environment('SHOTS')
	var from_t: float = float(OS.get_environment('FROM')) if not OS.get_environment('FROM').is_empty() else 0.0
	var fps_env: String = OS.get_environment('FPS')
	if not fps_env.is_empty():
		FPS = float(fps_env)
	var to_t: float = float(OS.get_environment('TO')) if not OS.get_environment('TO').is_empty() else DURATION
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
	if OS.get_environment('FAST') == '1':
		game.ui.queue_redraw()
		await process_frame
	# Let the camera settle before the recording starts, the same way the still captures do.
	for i in 60:
		game.last_focus = Vector3.ONE * 400.0
		game.update_scene(0.05)
	var dt := 1.0 / 60.0
	var shot_gap := 1.0 / FPS
	var next_shot := 0.0
	var t := 0.0
	var frame := 0
	var saved := 0
	var Nursery = preload('res://src/Nursery.gd')
	var crumb := Vector2(1.0, 0.0)
	var queen: Vector2 = Nursery.QUEEN
	var picked := false
	var delivered := false
	var laid := false
	var out := false
	while t < DURATION:
		# The scripted player, at a walking pace: look at the line, walk to the food, carry it to
		# the pantry, then take the stores to the queen. Pauses are where a person would read.
		var target := crumb
		var move := false
		if not picked:
			move = t > 1.5
		elif not delivered:
			target = W.STORE
			move = t > 3.2
		elif not laid:
			target = queen
			move = t > 7.2
		elif not out:
			target = W.EXIT
			move = t > 12.5
		else:
			target = Vector2(0.0, 16.0)
			move = t > 20.0 and s.p.distance_to(Vector2(0.0, 16.0)) > 0.6
		var dir := Vector2.ZERO
		if move and s.p.distance_to(target) > 0.5:
			dir = (target - s.p).normalized() * 0.5
		s.tick(dt, dir, false)
		# The rig animates off the scene clock, and this probe drives the scene by hand, so the clock
		# has to be advanced here too: without this every recorded frame showed a frozen rig.
		game.preview += dt
		if not picked and move and s.p.distance_to(crumb) < 1.3 and s.action() == 'pick_crumb':
			s.interact()
			picked = true
		elif picked and not delivered and s.p.distance_to(W.STORE) < 1.6 and s.action() == 'deliver':
			s.interact()
			delivered = true
		elif delivered and not laid and s.p.distance_to(queen) < 1.8 and s.action() == 'n_lay':
			s.interact()
			laid = true
		elif laid and not out and s.p.distance_to(W.EXIT) < 1.5 and s.action() == 'exit':
			s.interact()
			out = true
		game.last_focus = Vector3.ONE * 400.0
		game.update_scene(dt)
		if t >= next_shot and t >= from_t and t < to_t:
			next_shot = t + shot_gap
			game.ui.queue_redraw()
			await process_frame
			var img: Image = root.get_texture().get_image()
			img.save_png('%s/f%04d.png' % [shots, frame])
			print('FRAME %04d t=%.2f stocks=%d cargo=%s line=%s notice=%s' % [frame, t, s.stocks, s.cargo, game.ui.guidance_key(), s.notice if s.ttl > 0.0 else '-'])
			saved += 1
		frame += 1
		t += dt
	print('PLAY picked=%s delivered=%s laid=%s cargo=%s stocks=%d od=%s odq=%s saved=%d' % [str(picked), str(delivered), str(laid), s.cargo, s.stocks, str(s.known.has('od_done')), str(s.known.has('od_queen_done')), saved])
	quit(0)
