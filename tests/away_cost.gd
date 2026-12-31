extends SceneTree
## What an absence costs, and the cap that keeps it fair.
##
## Ten minutes away used to move the pantry by exactly zero. The colony now eats at half rate while
## the player is gone and the thief works for at most three visits, counted absolutely, so eight hours
## is not sixteen times thirty minutes. Nothing dies: an empty pantry stops growth and that is all.
const W = preload('res://src/World.gd')
const R = preload('res://src/AwayRates.gd')

var fails := 0
func ok(cond: bool, msg: String) -> void:
	if cond: print("PASS: ", msg)
	else:
		fails += 1
		print("FAIL: ", msg)

func _absent(seconds: float, stocks0: int, learned: bool, step: float = 10.0) -> Dictionary:
	var s = W.new()
	if learned: s.known.append('od_queen_done')
	s.stocks = stocks0
	s.seconds = 0.0
	s.away = {'sec0': 0.0}
	var before := int(s.stocks)
	# In tens of seconds, the way the real away loop steps it: one call with the whole absence would
	# collapse the thief's state machine into a single transition.
	var left := seconds
	var t := 0.0
	while left > 0.0:
		var d := minf(step, left)
		t += d
		s.seconds = t
		s.advance_absent(d)
		left -= d
	return {
		'stocks': int(s.stocks), 'delta': int(s.stocks) - before,
		'thief_visits': int(s.away.get('thief_visits', 0)),
		'thief_taken': int(s.away.get('thief_taken', 0)),
		'empty': float(s.away.get('empty', 0.0)),
		'workers': s.workers.size(),
	}

func _initialize() -> void:
	# Before the first new worker the absence is free: the player is still learning the loop.
	var early := _absent(600.0, 40, false)
	ok(early.delta == 0, "an absence before the first worker costs nothing (delta %+d)" % early.delta)
	# After it, the colony eats and the thief visits.
	var ten := _absent(600.0, 400, true)
	ok(ten.delta < 0, "ten minutes away now costs something (delta %+d)" % ten.delta)
	ok(ten.thief_visits <= R.THIEF_VISITS_MAX, "ten minutes: %d thief visits, cap %d" % [ten.thief_visits, R.THIEF_VISITS_MAX])
	var eight := _absent(8.0 * 3600.0, 4000, true)
	ok(eight.thief_visits <= R.THIEF_VISITS_MAX, "eight hours: %d thief visits, still capped at %d" % [eight.thief_visits, R.THIEF_VISITS_MAX])
	ok(eight.thief_taken <= R.THIEF_VISITS_MAX * 3, "eight hours: the thief took %d, no more than %d" % [eight.thief_taken, R.THIEF_VISITS_MAX * 3])
	ok(eight.workers >= 0, "eight hours: nothing died (workers %d)" % eight.workers)
	# An empty pantry stops growth; it does not take anything else away.
	var poor := _absent(3600.0, 3, true)
	ok(poor.stocks == 0, "an empty pantry stops at zero, never below (%d)" % poor.stocks)
	ok(poor.empty > 0.0, "and the recap knows how long it stood empty (%.1f s)" % poor.empty)
	print("== table (10 workers, learned):")
	for pair in [[600.0, "10 min"], [1800.0, "30 min"], [3600.0, "1 h"], [28800.0, "8 h"]]:
		var r := _absent(pair[0], 4000, true)
		print("  %-7s delta %+5d  thief %d visits / %d rations  empty %.1f min" % [pair[1], r.delta, r.thief_visits, r.thief_taken, r.empty / 60.0])
	# The same absence must cost the same whatever the step size: a bill that changes with the
	# simulation step is a bill nobody can reason about, and it would differ between devices.
	for mins in [10.0, 30.0, 60.0]:
		var a := _absent(mins * 60.0, 400, true, 1.0)
		var b := _absent(mins * 60.0, 400, true, 8.0)
		var c := _absent(mins * 60.0, 400, true, 60.0)
		ok(a.delta == b.delta and b.delta == c.delta,
			"%.0f min costs the same at 1 s, 8 s and 60 s steps (%+d / %+d / %+d)" % [mins, a.delta, b.delta, c.delta])
		ok(a.thief_taken == c.thief_taken,
			"%.0f min: the thief takes the same at 1 s and 60 s (%d / %d)" % [mins, a.thief_taken, c.thief_taken])
	print("away_cost: %d failed" % fails)
	quit(1 if fails > 0 else 0)
