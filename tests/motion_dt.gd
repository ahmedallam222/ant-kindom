extends SceneTree
## Frame-rate independence for eased motion.
##
## A fixed fraction per frame (`lerp(x, target, 0.45)`) makes the same motion run faster on faster
## hardware: the hero turned four times quicker at 120 fps than at 30. Every motion listed here is
## measured in SECONDS at several frame rates and must agree within TOLERANCE. Any new eased value
## belongs in this list.
const Motion = preload('res://src/Motion.gd')
const TOLERANCE := 0.05   # 5 % spread across the frame rates that are finer than one frame
const FRAMES := [30, 60, 120, 144]
# 30 fps can only report times in steps of 1/30 s, so it is checked against one frame of slack
# instead of a percentage: a 0.15 s motion lands on 0.167 s there and 0.150 s at 60 fps.
const COARSE := 30

var passed: int = 0
var fails: int = 0
var game: Node

func _initialize() -> void:
	call_deferred('go')

func check(ok: bool, msg: String) -> void:
	if ok:
		passed += 1
		print('PASS | ' + msg)
	else:
		fails += 1
		print('FAIL | ' + msg)

## Remaining error of an eased approach after exactly `at` seconds, interpolated between the two
## frames that bracket that moment. Sampling the continuous curve instead of the first frame past a
## threshold keeps each frame rate's own frame quantisation out of the measurement.
func _error_at(seconds: float, fps: int, at: float) -> float:
	var dt := 1.0 / float(fps)
	var x := 0.0
	var t := 0.0
	var px := 0.0
	var pt := 0.0
	while t < at:
		px = x
		pt = t
		x = Motion.approach(x, 1.0, dt, seconds)
		t += dt
	var frac: float = clampf((at - pt) / dt, 0.0, 1.0)
	return 1.0 - lerpf(px, x, frac)

func _report(name: String, times: Array) -> void:
	var lo: float = INF
	var hi: float = 0.0
	var line := PackedStringArray()
	for i in times.size():
		line.append('%d fps %.3f s' % [FRAMES[i], float(times[i])])
		if int(FRAMES[i]) == COARSE:
			continue
		lo = minf(lo, float(times[i]))
		hi = maxf(hi, float(times[i]))
	var spread: float = (hi - lo) / maxf(lo, 0.000001)
	print('MOTION | %s: %s' % [name, ', '.join(line)])
	check(lo < INF and spread <= TOLERANCE, '%s settles in the same time at 60/120/144 fps (spread %.1f %%)' % [name, spread * 100.0])
	var coarse: float = float(times[FRAMES.find(COARSE)])
	check(absf(coarse - lo) <= 1.0 / float(COARSE) + 0.001, '%s at 30 fps is within one frame of the fine rates (%.3f vs %.3f s)' % [name, coarse, lo])

func go() -> void:
	# 1. The shared easing unit itself.
	for settle in [0.15, 0.4]:
		var errs: Array = []
		for fps in FRAMES:
			errs.append(_error_at(settle, fps, settle))
		var lo := INF
		var hi := 0.0
		var line := PackedStringArray()
		for i in errs.size():
			line.append('%d fps %.3f' % [FRAMES[i], float(errs[i])])
			lo = minf(lo, float(errs[i]))
			hi = maxf(hi, float(errs[i]))
		print('MOTION | Motion.approach(%.2f s) remaining error at t=%.2f s: %s' % [settle, settle, ', '.join(line)])
		check((hi - lo) / maxf(lo, 0.000001) <= TOLERANCE, 'Motion.approach(%.2f s) has the same remaining error at every frame rate (spread %.1f %%)' % [settle, 100.0 * (hi - lo) / maxf(lo, 0.000001)])
		check(absf(float(errs[1]) - 0.1) <= 0.02, 'Motion.approach(%.2f s) is within 10 %% of the target at its stated time (%.3f)' % [settle, float(errs[1])])

	# 2. The hero's body turn, through the real actor path.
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
	var turn_errs: Array = []
	for fps in FRAMES:
		var dt := 1.0 / float(fps)
		game.dt_last = dt
		s.face = Vector2(0.0, -1.0)
		for i in 60:
			game.actor('hero', 'player', s.p, s.inside, s.face, 2.4)
		s.face = Vector2(1.0, 0.0)
		var target: float = atan2(-1.0, 0.0)
		var t := 0.0
		var pe := 0.0
		var ce := 0.0
		var pt := 0.0
		while t < 0.15:
			pe = ce
			pt = t
			game.actor('hero', 'player', s.p, s.inside, s.face, 2.4)
			ce = absf(wrapf(game.actors.hero.rotation.y - target, -PI, PI))
			t += dt
		var frac: float = clampf((0.15 - pt) / dt, 0.0, 1.0)
		turn_errs.append(lerpf(pe, ce, frac))
	var tlo := INF
	var thi := 0.0
	var tline := PackedStringArray()
	for i in turn_errs.size():
		tline.append('%d fps %.1f deg' % [FRAMES[i], rad_to_deg(float(turn_errs[i]))])
		tlo = minf(tlo, float(turn_errs[i]))
		thi = maxf(thi, float(turn_errs[i]))
	print('MOTION | hero body turn (90 deg) remaining at t=0.15 s: %s' % ', '.join(tline))
	check((thi - tlo) / maxf(tlo, 0.000001) <= TOLERANCE, 'hero body turn leaves the same remaining angle at every frame rate (spread %.1f %%)' % [100.0 * (thi - tlo) / maxf(tlo, 0.000001)])
	check(rad_to_deg(float(turn_errs[1])) <= 12.0, 'hero body turn is within 12 deg of the target after 0.15 s (%.1f deg)' % rad_to_deg(float(turn_errs[1])))

	# 3. The camera's swing around the honey jar, walking in at each frame rate.
	var Landmarks = preload('res://src/Landmarks.gd')
	var yaws: Array = []
	for fps in FRAMES:
		var dt := 1.0 / float(fps)
		game.dt_last = dt
		s.p = Landmarks.HONEY + Vector2(6.0, -6.0)
		for i in 60:
			game.last_focus = Vector3.ONE * 400.0
			game.update_scene(0.05)
		var goal: Vector2 = Landmarks.HONEY + Vector2(3.2, -3.2)
		var t := 0.0
		while t < 1.2:
			var dir: Vector2 = (goal - s.p).normalized() if s.p.distance_to(goal) > 0.4 else Vector2.ZERO
			s.tick(dt, dir * 0.9, false)
			game.last_focus = Vector3.ONE * 400.0
			game.update_scene(dt)
			t += dt
		yaws.append(rad_to_deg(atan2(game.cam.global_position.x - s.p.x, game.cam.global_position.z - s.p.y)))
	var ylo: float = yaws[0]
	var yhi: float = yaws[0]
	var yline := PackedStringArray()
	for i in yaws.size():
		yline.append('%d fps %.0f deg' % [FRAMES[i], float(yaws[i])])
		ylo = minf(ylo, float(yaws[i]))
		yhi = maxf(yhi, float(yaws[i]))
	print('MOTION | honey-jar camera swing after 1.2 s: %s' % ', '.join(yline))
	check(absf(yhi - ylo) <= 5.0, 'the camera ends in the same place around the jar at every frame rate (%.1f deg apart)' % absf(yhi - ylo))

	print('motion_dt: %d passed, %d failed' % [passed, fails])
	quit(1 if fails > 0 else 0)
