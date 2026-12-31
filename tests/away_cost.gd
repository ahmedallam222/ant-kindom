extends SceneTree
## What an absence costs, and the rule that the cost cannot depend on how the absence was sliced.
##
## Ten minutes away used to move the pantry by exactly zero: hunger ran only in the live loop and the
## thief only while the player could stop it. The bill is now computed once from how long the player
## was gone - a pure function of (seconds, workers, stocks) - so one resume and a hundred slices of
## the same absence land on the same pantry. tests/nursery.gd catches the partition case; this checks
## the prices themselves and the cap that keeps eight hours from being sixteen times thirty minutes.
const W = preload('res://src/World.gd')
const R = preload('res://src/AwayRates.gd')

var fails := 0
func ok(cond: bool, msg: String) -> void:
	if cond: print("PASS: ", msg)
	else:
		fails += 1
		print("FAIL: ", msg)

func _world(learned: bool, stocks: int) -> Variant:
	var s = W.new()
	if learned: s.known.append('od_queen_done')
	s.stocks = stocks
	return s

## The real path: resume the same absence in `parts` equal slices and report what changed.
func _resume(seconds: float, stocks0: int, learned: bool, parts: int) -> Dictionary:
	var s = _world(learned, stocks0)
	var before := int(s.stocks)
	# The first resume only sets the baseline clock (Away.resume treats clock_base 0 as "start here"),
	# so the absence itself runs from the second call on.
	s.resume_at(1)
	var step := seconds / float(parts)
	var t := 0.0
	for i in parts:
		t += step
		s.resume_at(1 + int(round(t)))
	return {'delta': int(s.stocks) - before, 'stocks': int(s.stocks), 'snapshot': s.snapshot()}

func _initialize() -> void:
	# Before the first new worker the absence is free: the player is still learning the loop.
	var early := _resume(600.0, 40, false, 1)
	ok(early.delta == 0, "an absence before the first worker costs nothing (delta %+d)" % early.delta)
	var ten := _resume(600.0, 400, true, 1)
	ok(ten.delta < 0, "ten minutes away now costs something (delta %+d)" % ten.delta)
	# The cap: three visits, counted, so a long absence is not a longer punishment for theft.
	for mins in [10.0, 30.0, 60.0, 480.0]:
		var b := R.absence(mins * 60.0, 10, 4000)
		ok(int(b.visits) <= R.THIEF_VISITS_MAX, "%.0f min: %d thief visits, cap %d" % [mins, int(b.visits), R.THIEF_VISITS_MAX])
		ok(int(b.stolen) <= R.THIEF_VISITS_MAX * 3, "%.0f min: the thief takes %d, no more than %d" % [mins, int(b.stolen), R.THIEF_VISITS_MAX * 3])
	# Nothing dies, and an empty pantry stops at zero.
	var poor := _resume(3600.0, 3, true, 1)
	ok(poor.stocks == 0, "an empty pantry stops at zero, never below (%d)" % poor.stocks)
	# The property that matters: the bill is the same however the absence is sliced.
	for mins in [10.0, 30.0]:
		var one := _resume(mins * 60.0, 400, true, 1)
		var two := _resume(mins * 60.0, 400, true, 2)
		var ten_parts := _resume(mins * 60.0, 400, true, 10)
		var many := _resume(mins * 60.0, 400, true, 100)
		ok(one.stocks == two.stocks and two.stocks == ten_parts.stocks and ten_parts.stocks == many.stocks,
			"%.0f min costs the same sliced 1/2/10/100 ways (%d / %d / %d / %d)" % [mins, one.stocks, two.stocks, ten_parts.stocks, many.stocks])
		ok(str(one.snapshot) == str(many.snapshot), "%.0f min: the whole state matches between 1 and 100 slices" % mins)
	# The away clock is dilated: the first eight real hours advance 72 sim units per second, and the
	# bill is charged on simulated time, so the table prints both.
	print("== table (10 workers, learned, pantry 4000):")
	for pair in [[600.0, "10 min"], [1800.0, "30 min"], [3600.0, "1 h"], [28800.0, "8 h"]]:
		var sim := float(W.away_units(int(pair[0]))) / 360.0
		var r := _resume(pair[0], 4000, true, 1)
		var b := R.absence(sim, 10, 4000)
		print("  %-7s real -> %5.1f sim min  delta %+5d  thief %d visits / %d rations  ate %d  empty %.1f min" % [pair[1], sim / 60.0, r.delta, int(b.visits), int(b.stolen), int(b.eaten), float(b.empty) / 60.0])
	print("away_cost: %d failed" % fails)
	quit(1 if fails > 0 else 0)
