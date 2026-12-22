extends SceneTree
const C = preload('res://src/Combat.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var d := C.make()
	check(C.valid(d), 'default Combat state is valid')
	var s := {'combat': d, 'free_allies': 3}

	var f1 := C.fast_strike(s)
	var f2 := C.fast_strike(s)
	check(f1.type == 'fast' and f1.combo == 1, 'first fast strike combo=1')
	check(f2.combo == 2 and f2.damage > f1.damage, 'fast strike combo increases damage')
	check(C.valid(d), 'Combat state valid after fast strikes')

	var t_no_roll := C.tactical_strike(s, false)
	var t_roll := C.tactical_strike(s, true)
	check(t_roll.crit and t_roll.damage > t_no_roll.damage, 'rolled tactical strike boosts damage')
	check(d.dodge_window == 0.0, 'dodge window consumed after crit strike')

	var r1 := C.rally(s)
	var r2 := C.rally(s)
	check(r1 == 3 and r2 == 0, 'rally summons available allies and respects cooldown')
	check(C.valid(d), 'Combat state valid after rally')

	C.step(d, 3.0)
	check(d.combo == 0 and d.combo_timer == 0.0, 'step decays combo_timer and resets combo')
	check(d.rally_timer < C.RALLY_CD, 'step decays rally_timer')
	C.step(d, 20.0)
	check(d.rally_timer == 0.0, 'rally cooldown finishes')

	# Invalid state rejected
	var bad := d.duplicate()
	bad['combo'] = 99
	check(not C.valid(bad), 'valid() rejects out-of-range combo')
	check(not C.valid({}), 'valid() rejects empty dict')

	# Serialization round-trip
	var blob := var_to_bytes(d)
	var copy: Variant = bytes_to_var(blob)
	check(copy is Dictionary and C.valid(copy) and copy == d, 'Combat var_to_bytes round-trip')

	quit(1 if failures > 0 else 0)
