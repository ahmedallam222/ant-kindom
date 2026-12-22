extends SceneTree
const D = preload('res://src/Desert.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var d := D.make()
	check(D.valid(d), 'default Desert state is valid')
	check(D.in_shade(D.OASIS), 'oasis is in shade')
	check(not D.in_shade(Vector2(20, 80)), 'open dune not in shade')
	check(D.sand_drag(Vector2(20, 80)) < 1.0, 'loose sand slows player')
	check(D.sand_drag(D.OASIS) == 1.0, 'oasis ground has no sand drag')

	var near_trap := D.TRAPS[0] + Vector2(3.0, 0.0)
	var pull := D.trap_pull(near_trap)
	check(pull.x < 0.0, 'antlion trap pulls inward toward center')

	# Absent and calm safety
	var s := {'desert': d, 'challenge': 2, 'seconds': 90.0, 'p': Vector2(20, 80), 'energy': 60.0, 'hp': 80.0}
	D.step(s, 10.0, false)
	check(s.energy == 60.0 and d.heat == 0.0, 'no desert heat when absent')
	s.challenge = 0
	D.step(s, 10.0, true)
	check(s.energy == 60.0 and not d.scorpion_active, 'calm desert safe with no heat or scorpion')

	# Harsh midday heat drain in sun
	s.challenge = 2
	D.step(s, 5.0, true)
	check(s.energy < 60.0 and d.heat > 0.0, 'harsh midday sun raises heat and drains energy')

	# Oasis refills energy and hp
	s.p = D.OASIS
	var e_before: float = s.energy
	var h_before: float = s.hp
	D.step(s, 2.0, true)
	check(s.energy > e_before and s.hp > h_before, 'oasis refills energy and hp')

	# Night scorpion patrol
	s.seconds = 210.0
	D.step(s, 1.0, true)
	check(d.scorpion_active, 'scorpion patrol active at night when challenge > 0')

	check(not D.valid({}), 'valid() rejects empty dict')
	var blob := var_to_bytes(d)
	var copy: Variant = bytes_to_var(blob)
	check(copy is Dictionary and D.valid(copy) and copy == d, 'Desert var_to_bytes round-trip')

	quit(1 if failures > 0 else 0)
