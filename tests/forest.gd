extends SceneTree
const F = preload('res://src/Forest.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var d := F.make()
	check(F.valid(d), 'default Forest state is valid')
	check(not F.glow_active(90.0, 1), 'fungi glow off during midday')
	check(F.glow_active(210.0, 1), 'fungi glow active at night')

	# Absent and calm safety
	var s := {'forest': d, 'challenge': 2, 'seconds': 210.0, 'p': F.FUNGI_SITES[0]}
	F.step(s, 2.0, false)
	check(not d.spider_active and d.glow_seen == 0, 'no patrol or discovery when absent')
	s.challenge = 0
	F.step(s, 1.0, true)
	check(not d.spider_active, 'spider patrol off in calm mode')
	check(d.glow_seen > 0, 'glowing fungi can still be discovered in calm mode')

	# Harsh night patrol + resin discovery (gated per visit, not per tick)
	s.challenge = 2
	s.p = F.RESIN_SITES[0]
	F.step(s, 1.0, true)
	var r1: int = d.resin_found
	F.step(s, 0.1, true)
	check(d.spider_active and r1 == 1 and d.resin_found == 1, 'night wolf spider active and resin discovered once per visit')
	s.p = F.FUNGI_SITES[0]
	F.step(s, 0.1, true)
	var g1: int = d.glow_seen
	F.step(s, 0.1, true)
	check(d.glow_seen == g1, 'glow_seen does not inflate on repeated ticks')

	# Day disables spider patrol
	s.seconds = 90.0
	F.step(s, 1.0, true)
	check(not d.spider_active, 'wolf spider inactive during daytime')

	check(not F.valid({}), 'valid() rejects empty dict')
	var blob := var_to_bytes(d)
	var copy: Variant = bytes_to_var(blob)
	check(copy is Dictionary and F.valid(copy) and copy == d, 'Forest var_to_bytes round-trip')

	quit(1 if failures > 0 else 0)
