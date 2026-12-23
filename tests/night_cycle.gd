extends SceneTree
const N = preload('res://src/NightCycle.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var dawn := N.info(0.0, 1)
	var day := N.info(90.0, 1)
	var dusk := N.info(165.0, 1)
	var night_calm := N.info(210.0, 0)
	var night_bal := N.info(210.0, 1)
	var night_harsh := N.info(210.0, 2)
	check(dawn.phase == 'dawn', 'dawn phase at t=0')
	check(day.phase == 'day' and day.light_factor == 1.0 and day.cold_drain == 0.0, 'day phase full light and no cold drain')
	check(dusk.phase == 'dusk' and dusk.light_factor < 1.0, 'dusk phase dims light')
	check(night_calm.phase == 'night' and night_calm.night_bloom and night_calm.eye_glow == 1.0, 'night bloom and eye glow')
	check(night_calm.cold_drain == 0.0 and night_calm.danger_mult == 1.0, 'calm night has no cold drain or danger spike')
	check(night_bal.cold_drain > 0.0 and night_harsh.cold_drain > night_bal.cold_drain, 'harsh night drains faster than balanced')
	check(night_harsh.danger_mult > night_bal.danger_mult, 'harsh night danger_mult higher than balanced')
	check(float(night_bal.loot_mult) > 1.0 and bool(night_bal.firefly), 'night exposes loot_mult and firefly cues')
	check(float(day.aggression) == 1.0 and not bool(day.nocturnal), 'day aggression and nocturnal flags stay calm')

	# Absent / indoors / calm safety
	var s := {'seconds': 210.0, 'challenge': 2, 'place': 'surface', 'energy': 50.0}
	N.step(s, 10.0, false)
	check(s.energy == 50.0, 'no cold drain when absent (!live)')
	s.place = 'nest'
	N.step(s, 10.0, true)
	check(s.energy == 50.0, 'no cold drain when indoors')
	s.place = 'surface'
	s.challenge = 0
	N.step(s, 10.0, true)
	check(s.energy == 50.0, 'no cold drain in calm mode')

	# Balanced/harsh outdoors drain, never drops to zero
	s.challenge = 2
	N.step(s, 10.0, true)
	check(s.energy < 50.0 and s.energy >= N.MIN_ENERGY, 'harsh night outdoors drains energy mildly')
	N.step(s, 1000.0, true)
	check(s.energy >= N.MIN_ENERGY, 'cold drain never kills player')

	# Serialization round-trip
	var blob := var_to_bytes(night_bal)
	var copy: Variant = bytes_to_var(blob)
	check(copy is Dictionary and copy == night_bal, 'NightCycle info var_to_bytes round-trip')

	quit(1 if failures > 0 else 0)
