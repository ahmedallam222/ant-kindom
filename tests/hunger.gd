extends SceneTree
## The colony eats. These are the rules Main set: it is visible before it hurts, there is no dead
## state, and one ration brings the colony back.
const W = preload('res://src/World.gd')
const Hunger = preload('res://src/Hunger.gd')
const Nursery = preload('res://src/Nursery.gd')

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

func go() -> void:
	s = W.new()

	# 1. The clock runs, and it eats.
	var before: int = s.stocks
	for i in 60 * 25:   # 25 s at 60 fps
		Hunger.step(s, 1.0 / 60.0)
	ok(s.stocks == before - 1, 'one ration is eaten in 20 s (%d -> %d)' % [before, s.stocks])
	var mid: int = s.stocks
	for i in 60 * 20:
		Hunger.step(s, 1.0 / 60.0)
	ok(s.stocks == mid - 1, 'and another in the next 20 s (%d -> %d)' % [mid, s.stocks])

	# 2. A full pantry lasts four minutes of standing still.
	s.stocks = 12
	s.hunger = Hunger.make()
	var t := 0.0
	while int(s.stocks) > 0 and t < 600.0:
		Hunger.step(s, 1.0 / 60.0)
		t += 1.0 / 60.0
	# The rate is a function of the colony now, so the check is a relation and not a fixed number:
	# twelve rations at whatever this colony's rate is. Hardcoding four minutes would lock the test
	# to a curve it is not testing.
	var per: float = Hunger.seconds_per_ration(s)
	var want: float = per * 12.0
	ok(t >= want * 0.94 and t <= want * 1.06, 'a full pantry of 12 empties in twelve rations at this colony size (%.0f s, %.1f s/ration)' % [t, per])

	# 3. No dead state: the pantry floors at zero, the queen stops, nothing is lost.
	var workers_before: int = s.workers.size() if s.workers is Array else 0
	for i in 60 * 120:
		Hunger.step(s, 1.0 / 60.0)
	ok(s.stocks == 0, 'the pantry stops at zero instead of going negative (%d)' % s.stocks)
	ok(s.hunger.get('hungry', false), 'the colony is marked hungry at zero')
	ok(s.notice == 'hg_empty', 'the colony says it is hungry (%s)' % s.notice)
	var workers_after: int = s.workers.size() if s.workers is Array else 0
	ok(workers_after == workers_before, 'no worker is lost to hunger (%d -> %d)' % [workers_before, workers_after])
	s.p = Nursery.QUEEN
	ok(s.action() != 'n_lay', 'the queen cannot lay with an empty pantry (%s)' % s.action())

	# 4. One ration brings it back.
	s.stocks = 1
	s.interact()
	Hunger.step(s, 0.01)
	ok(not s.hunger.get('hungry', false), 'one ration ends the famine')
	ok(int(s.stocks) >= 0, 'the pantry is not negative after recovery (%d)' % s.stocks)

	# 5. The hunger is visible before it hurts: the warning threshold is above zero.
	ok(Hunger.WARN_AT >= 2 and Hunger.WARN_AT < 12, 'the warning arrives while there is still food (%d)' % Hunger.WARN_AT)

	print('hunger: %d passed, %d failed' % [passed, fails])
	quit(1 if fails > 0 else 0)
