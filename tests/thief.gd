extends SceneTree
## One thief, one behaviour: it takes rations and leaves. These are the limits Main set: it is
## predictable, it is small, it never empties the pantry, and one foraging trip makes up for it.
const W = preload('res://src/World.gd')
const Thief = preload('res://src/Thief.gd')
const Hunger = preload('res://src/Hunger.gd')

var s
var passed: int = 0
var fails: int = 0

func ok(c: bool, m: String) -> void:
	if c:
		passed += 1
		print('PASS | ', m)
	else:
		fails += 1
		print('FAIL | ', m)

func _initialize() -> void:
	call_deferred('go')

func run_until(phase: String, limit: float = 200.0) -> float:
	var t := 0.0
	while String(s.thief.get('phase', '')) != phase and t < limit:
		Thief.step(s, 1.0 / 60.0)
		t += 1.0 / 60.0
	return t

func go() -> void:
	s = W.new()
	s.p = Vector2(400.0, 400.0)   # out of the way

	# 1. It comes, it takes three, and it says so.
	s.stocks = 12
	var t := run_until('leaving')
	ok(t <= Thief.PERIOD + Thief.WARN + 1.0, 'the first visit arrives within its period (%.0f s)' % t)
	ok(s.stocks == 12 - Thief.STEAL, 'it takes %d rations (%d -> %d)' % [Thief.STEAL, 12, s.stocks])
	ok(s.notice == 'th_steal', 'the steal is said out loud, not silent (%s)' % s.notice)

	# 2. It never takes the pantry below zero.
	s.stocks = 2
	s.thief = Thief.make()
	run_until('leaving')
	ok(s.stocks == 0, 'a nearly empty pantry goes to zero, not below (%d)' % s.stocks)
	s.stocks = 0
	s.thief = Thief.make()
	run_until('leaving')
	ok(s.stocks == 0, 'an empty pantry stays at zero (%d)' % s.stocks)

	# 3. It is predictable: the HUD can count down to it.
	ok(Thief.SHOW_AT < Thief.PERIOD, 'the countdown starts before it arrives (%.0f < %.0f s)' % [Thief.SHOW_AT, Thief.PERIOD])
	s.thief = Thief.make()
	ok(is_equal_approx(Thief.seconds_left(s), Thief.PERIOD), 'a fresh clock reads the full period')

	# 4. Getting to it stops it, with nothing but the bite that already exists.
	s.stocks = 12
	s.thief = Thief.make()
	run_until('incoming')
	s.p = Thief.pos(s)
	Thief.step(s, 1.0 / 60.0)
	ok(s.thief.get('phase') == 'fleeing', 'the player reaching it makes it run (%s)' % s.thief.get('phase'))
	run_until('away')
	ok(s.stocks == 12, 'nothing is stolen when it is stopped (%d)' % s.stocks)

	# 5. One foraging trip makes up for a visit: the loss costs less time than the period.
	var recover: float = float(Thief.STEAL) * Hunger.SECONDS_PER_RATION
	ok(recover < Thief.PERIOD, 'a visit costs %.0f s of pantry, less than the %.0f s between visits' % [recover, Thief.PERIOD])

	print('thief: %d passed, %d failed' % [passed, fails])
	quit(1 if fails > 0 else 0)
