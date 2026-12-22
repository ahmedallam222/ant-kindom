extends SceneTree
const E = preload('res://src/Ecology.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var eco := E.make()
	check(E.valid(eco), 'default Ecology state is valid')
	var s := {'seconds': 210.0, 'challenge': 2, 'p': Vector2(0, -18), 'hp': 80.0}
	E.step(s, eco, 1.0, false)
	check(not eco.centipede_active and s.hp == 80.0, 'absent ecology step is safe')
	s.challenge = 0
	E.step(s, eco, 1.0, true)
	check(not eco.centipede_active and not eco.army_active and s.hp == 80.0, 'calm ecology has no hostile patrols')
	s.challenge = 2
	E.step(s, eco, 1.0, true)
	check(eco.centipede_active, 'centipede active at night in harsh mode')
	s.p = Vector2(float(eco.wasp_x), float(eco.wasp_z))
	E.step(s, eco, 1.0, true)
	check(s.hp < 80.0, 'wasp contact damages player in harsh mode')

	check(E.valid(eco), 'Ecology valid after step')
	check(not E.valid({}), 'valid() rejects empty dict')
	var blob := var_to_bytes(eco)
	var copy: Variant = bytes_to_var(blob)
	check(copy is Dictionary and E.valid(copy) and copy == eco, 'Ecology var_to_bytes round-trip')
	quit(1 if failures > 0 else 0)
