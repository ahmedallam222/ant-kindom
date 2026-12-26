extends SceneTree

const W = preload('res://src/World.gd')
const DT: float = 1.0 / 60.0

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	call_deferred('go')


func check(ok: bool, msg: String) -> void:
	if ok:
		passed += 1
		print('PASS | ' + msg)
	else:
		failed += 1
		print('FAIL | ' + msg)


func go() -> void:
	var s = W.new()
	s.inside = true
	s.deep = false
	s.zone = 0
	s.p = W.NEST_SPAWN

	var frames: int = 0
	var prompted: bool = false
	for i in range(180):
		s.tick(DT, Vector2(0, -1), false)
		frames = i + 1
		if s.action() == 'exit':
			prompted = true
			break

	var prompt_p: Vector2 = s.p
	var left_nest: bool = false
	if prompted:
		s.interact()
		left_nest = not s.inside

	check(prompted and frames <= 60, 'exit prompt appeared within 60 frames')
	check(prompted and left_nest, 'interact at exit prompt leaves nest')
	print('EXIT | frames=%d t=%.3f p=(%.3f,%.3f)' % [
		frames, float(frames) * DT, prompt_p.x, prompt_p.y
	])

	var still = W.new()
	still.inside = true
	still.deep = false
	still.zone = 0
	still.p = W.EXIT + Vector2(0, 0.6)
	for i in range(60):
		still.tick(DT, Vector2.ZERO, false)

	var still_inside: bool = still.inside
	check(still_inside, 'standing still never exits')
	print('EXIT | still_inside=' + str(still_inside))

	print('nest_exit: %d passed, %d failed' % [passed, failed])
	quit(1 if failed > 0 else 0)
