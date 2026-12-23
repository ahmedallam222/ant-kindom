extends SceneTree
const C = preload('res://src/Cliff.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var d := C.make()
	check(C.valid(d), 'default Cliff state is valid')
	var w := C.wind_gust(3.5)
	check(w >= 0.0 and w <= 1.0, 'wind_gust bounded 0..1')

	var s := {'cliff': d, 'seconds': 3.5, 'challenge': 2, 'p': C.LOOKOUT, 'energy': 60.0}
	C.step(s, 2.0, false)
	check(not d.lookout_seen and s.energy == 60.0, 'absent cliff step is safe')
	s.challenge = 0
	C.step(s, 2.0, true)
	check(d.lookout_seen and s.energy == 60.0, 'calm cliff discovers lookout without drain')
	s.challenge = 2
	s.p = C.AMBER_SITES[0]
	C.step(s, 0.1, true)
	var a1: int = d.amber_found
	C.step(s, 0.1, true)
	check(a1 == 1 and d.amber_found == 1, 'amber site discovered once per visit')
	check(s.energy <= 60.0, 'cliff wind handled safely')

	check(not C.valid({}), 'valid() rejects empty dict')
	var blob := var_to_bytes(d)
	var copy: Variant = bytes_to_var(blob)
	check(copy is Dictionary and C.valid(copy) and copy == d, 'Cliff var_to_bytes round-trip')
	quit(1 if failures > 0 else 0)
