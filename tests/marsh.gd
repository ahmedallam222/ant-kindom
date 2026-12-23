extends SceneTree
const M = preload('res://src/Marsh.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var d := M.make()
	check(M.valid(d), 'default Marsh state is valid')
	check(M.mud_drag(Vector2(130, 60)) < 1.0, 'mud slows player inside marsh')
	check(M.mud_drag(M.ISLANDS[0]) == 1.0, 'island has no mud drag')
	check(M.mud_drag(Vector2(0, 0)) == 1.0, 'outside marsh has no mud drag')
	check(not M.gas_active(5.0) and M.gas_active(14.0), 'gas vents pulse periodically')

	var s := {'marsh': d, 'seconds': 14.0, 'challenge': 2, 'p': M.GAS_VENTS[0], 'energy': 60.0, 'hp': 80.0}
	M.step(s, 2.0, false)
	check(s.energy == 60.0 and not d.gas_on, 'absent marsh step is safe')
	s.challenge = 0
	M.step(s, 2.0, true)
	check(s.energy == 60.0 and d.gas_on, 'calm marsh updates gas flag without draining energy')
	s.challenge = 2
	M.step(s, 2.0, true)
	check(s.energy < 60.0, 'harsh marsh gas drains energy')

	s.p = M.PITCHERS[0]
	M.step(s, 0.1, true)
	var hp_after: float = s.hp
	var ph1: int = d.pitcher_hits
	s.seconds = 14.2
	M.step(s, 0.1, true)
	check(hp_after < 80.0 and ph1 == 1 and d.pitcher_hits == 1, 'pitcher damages player and throttles hit counter')
	s.seconds = 15.2
	M.step(s, 0.1, true)
	check(d.pitcher_hits == 2, 'pitcher increments hit counter again after 1s')

	s.p = M.ISLANDS[0]
	M.step(s, 0.1, true)
	var f1: int = d.fireflies_seen
	M.step(s, 0.1, true)
	check(f1 == 1 and d.fireflies_seen == 1, 'island increments fireflies_seen once per visit')

	check(not M.valid({}), 'valid() rejects empty dict')
	var blob := var_to_bytes(d)
	var copy: Variant = bytes_to_var(blob)
	check(copy is Dictionary and M.valid(copy) and copy == d, 'Marsh var_to_bytes round-trip')
	quit(1 if failures > 0 else 0)
