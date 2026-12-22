extends SceneTree
const R = preload('res://src/River.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var d := R.make()
	check(R.valid(d), 'default River state is valid')
	check(R.half_width(true) > R.half_width(false), 'rain widens river channel')
	check(R.on_stone(R.STONES[0]), 'stone position detected')
	check(not R.in_water(R.STONES[0], false), 'stepping stone keeps player out of water')

	var mid := Vector2(116.0, R.channel_z(116.0))
	check(R.in_water(mid, false), 'channel center is in water')
	var dry_flow := R.flow_vec(mid, false)
	var rain_flow := R.flow_vec(mid, true)
	check(dry_flow.x > 0.0 and rain_flow.x > dry_flow.x, 'rain strengthens downstream +X flow')

	# Absent safety
	var s := {'river': d, 'p': mid, 'rain_on': false}
	R.step(s, 5.0, false)
	check(s.p == mid and d.wet_time == 0.0, 'no drift or wet_time when absent')

	# Live current push
	R.step(s, 1.0, true)
	check(s.p.x > mid.x and d.wet_time > 0.0, 'live current pushes player downstream')

	# Raft riding and waterfall crossing reset
	d['riding'] = true
	d['raft_x'] = R.WATERFALL.x - 1.0
	d['raft_z'] = 0.0
	R.step(s, 2.0, true)
	check(not d.riding and d.crossings == 1 and d.raft_x == R.RAFT_START.x, 'raft resets past waterfall and counts crossing')

	check(not R.valid({}), 'valid() rejects empty dict')
	var blob := var_to_bytes(d)
	var copy: Variant = bytes_to_var(blob)
	check(copy is Dictionary and R.valid(copy) and copy == d, 'River var_to_bytes round-trip')

	quit(1 if failures > 0 else 0)
