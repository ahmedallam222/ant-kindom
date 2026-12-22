extends SceneTree
const L = preload('res://src/ColonyLife.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var d := L.make()
	check(L.valid(d), 'default ColonyLife state is valid')
	L.gain_skill(d, 'climb', 30.0)
	check(d.climb == 30.0, 'gain_skill increases climb')
	check(L.set_spec(d, 'scout') and d.spec == 'scout', 'set_spec accepts valid spec')
	check(not L.set_spec(d, 'invalid'), 'set_spec rejects invalid spec')
	check(L.unlock_mount(d) and d.fly_mount, 'unlock_mount succeeds at climb >= 25')
	check(not L.unlock_mount(d), 'unlock_mount idempotent')
	check(L.found_daughter(d) and d.daughter_colony and d.generation == 2, 'found_daughter increments generation')
	check(not L.found_daughter(d), 'found_daughter only once')

	L.step(d, 20.0, false)
	check(d.honeydew == 2, 'aphids produce honeydew in dry weather')
	d['honeydew_timer'] = 0.0
	L.step(d, 20.0, true)
	check(d.honeydew == 2, 'rain slows honeydew production')

	check(L.valid(d), 'ColonyLife valid after progression')
	check(not L.valid({}), 'valid() rejects empty dict')
	var blob := var_to_bytes(d)
	var copy: Variant = bytes_to_var(blob)
	check(copy is Dictionary and L.valid(copy) and copy == d, 'ColonyLife var_to_bytes round-trip')
	quit(1 if failures > 0 else 0)
