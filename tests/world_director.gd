extends SceneTree
const W = preload('res://src/WorldDirector.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var d := W.make()
	check(W.valid(d), 'default WorldDirector state is valid')
	var s := {'director': d, 'challenge': 1, 'place': 'surface', 'p': Vector2(0, 0), 'hp': 50.0}

	# Absent and indoors safety
	W.step(s, 30.0, false)
	check(d.phase == 'idle' and s.hp == 50.0, 'no progression or harm when absent')
	s.place = 'nest'
	W.step(s, 30.0, true)
	check(d.phase == 'idle' and s.hp == 50.0, 'no progression or harm when indoors')

	# Live outdoors transition: idle -> telegraph -> active -> cooldown -> idle
	s.place = 'surface'
	W.step(s, 25.0, true)
	check(d.phase == 'telegraph' and d.event == 'giant_step', 'idle transitions to telegraph giant_step')
	check(d.telegraph_len >= W.MIN_TELEGRAPH and d.telegraph_len <= W.MAX_TELEGRAPH, 'fair 5-10s telegraph')
	check(s.hp == 50.0, 'telegraph does not harm player')
	check(W.valid(d), 'valid during telegraph')

	W.step(s, d.telegraph_len + 0.1, true)
	check(d.phase == 'active', 'telegraph transitions to active')
	W.step(s, 0.1, true)
	check(d.hit and s.hp < 50.0 and s.hp >= 1.0, 'active hazard hits player once in balanced mode')
	var hp_after_hit: float = s.hp
	W.step(s, 0.1, true)
	check(s.hp == hp_after_hit, 'active hazard does not double-hit')

	W.step(s, d.active_len + 0.5, true)
	check(d.phase == 'cooldown', 'active transitions to cooldown')
	W.step(s, 20.0, true)
	check(d.phase == 'idle' and not d.hit, 'cooldown transitions back to idle')

	# Calm mode never harms player even during active hazard
	var calm_d := W.make()
	var calm_s := {'director': calm_d, 'challenge': 0, 'place': 'surface', 'p': Vector2(0, 0), 'hp': 50.0}
	W.step(calm_s, 25.0, true)
	W.step(calm_s, calm_d.telegraph_len + 0.1, true)
	W.step(calm_s, 0.2, true)
	check(calm_s.hp == 50.0, 'calm mode never harms player')

	# Invalid state rejected
	var bad := d.duplicate()
	bad['phase'] = 'unknown'
	check(not W.valid(bad), 'valid() rejects invalid phase')

	# Serialization round-trip
	var blob := var_to_bytes(d)
	var copy: Variant = bytes_to_var(blob)
	check(copy is Dictionary and W.valid(copy) and copy == d, 'WorldDirector var_to_bytes round-trip')

	# Late human events: lawn_mower & spray_cloud
	check(W.EVENTS.has('lawn_mower') and W.EVENTS.has('spray_cloud'), 'EVENTS includes lawn_mower and spray_cloud')
	var lm_d := W.make()
	lm_d['count'] = 3
	lm_d['timer'] = 0.0
	var lm_s := {'director': lm_d, 'challenge': 1, 'place': 'surface', 'p': Vector2(0, 0), 'hp': 50.0}
	W.step(lm_s, 0.1, true)
	check(lm_d.phase == 'telegraph' and lm_d.event == 'lawn_mower' and lm_d.telegraph_len >= 7.0 and lm_d.telegraph_len <= 10.0, 'lawn_mower picks fair 7-10s telegraph')
	check(W.valid(lm_d), 'lawn_mower state is valid')
	var sc_d := W.make()
	sc_d['count'] = 4
	sc_d['timer'] = 0.0
	var sc_s := {'director': sc_d, 'challenge': 1, 'place': 'surface', 'p': Vector2(0, 0), 'hp': 50.0}
	W.step(sc_s, 0.1, true)
	check(sc_d.phase == 'telegraph' and sc_d.event == 'spray_cloud' and sc_d.telegraph_len >= 7.0 and sc_d.telegraph_len <= 10.0, 'spray_cloud picks fair 7-10s telegraph')
	check(W.valid(sc_d), 'spray_cloud state is valid')

	quit(1 if failures > 0 else 0)
