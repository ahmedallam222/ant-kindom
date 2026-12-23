extends SceneTree
const N = preload('res://src/NightCycle.gd')
const E = preload('res://src/Ecology.gd')
const J = preload('res://src/JumpingSpider.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var day := N.info(90.0, 1)
	var night := N.info(210.0, 1)
	var harsh := N.info(210.0, 2)
	check(float(day.loot_mult) == 1.0 and not bool(day.nocturnal), 'day loot multiplier is baseline')
	check(float(night.loot_mult) > float(day.loot_mult), 'night raises loot rarity multiplier')
	check(float(harsh.loot_mult) > float(night.loot_mult), 'harsh night pays more than balanced night')
	check(float(night.aggression) > float(day.aggression), 'night raises creature aggression')
	check(bool(night.firefly) and bool(night.nocturnal), 'night enables firefly atmosphere cues')
	check(float(night.spawn_mult) > float(day.spawn_mult), 'night raises nocturnal spawn pressure')

	var eco := E.make()
	var s := {'seconds': 90.0, 'challenge': 2, 'p': Vector2(0, -18), 'hp': 80.0, 'velocity': Vector2(1, 0)}
	E.step(s, eco, 0.4, true)
	check(not bool(eco.centipede_active), 'centipede sleeps during harsh day')
	s.seconds = 210.0
	E.step(s, eco, 0.4, true)
	check(bool(eco.centipede_active), 'centipede hunts on harsh night')
	check(bool(eco.js_active), 'jumping spider is active at night')

	var day_s := {'seconds': 90.0, 'challenge': 1, 'p': J.HOME, 'hp': 100.0, 'roll': 0.0}
	var night_s := {'seconds': 210.0, 'challenge': 1, 'p': J.HOME, 'hp': 100.0, 'roll': 0.0}
	var eco_day := E.make()
	var eco_night := E.make()
	eco_day['js_state'] = 'stalk'
	eco_night['js_state'] = 'stalk'
	eco_day['js_x'] = J.HOME.x
	eco_night['js_x'] = J.HOME.x
	day_s.p = J.HOME + Vector2(2.0, 0)
	night_s.p = J.HOME + Vector2(2.0, 0)
	J.step(day_s, eco_day, 0.2, true)
	J.step(night_s, eco_night, 0.2, true)
	check(eco_night.js_state in ['stalk', 'crouch_telegraph'], 'nocturnal spider keeps hunting pressure')

	# Night spoils pay more
	var F = load('res://src/FoodChain.gd')
	var eco_n := E.make()
	eco_n['red_x'] = 4.0
	eco_n['red_z'] = 4.0
	eco_n['wasp_x'] = 4.1
	eco_n['wasp_z'] = 4.0
	eco_n['fight'] = 3.3
	var sn := {'seconds': 210.0, 'challenge': 2, 'p': Vector2(4, 4), 'hp': 90.0, 'cargo': '', 'stocks': 0, 'workers': []}
	F.step(sn, eco_n, 0.2, true)
	var night_spoils := int(eco_n.spoils_n)
	var eco_d := E.make()
	eco_d['red_x'] = 4.0
	eco_d['red_z'] = 4.0
	eco_d['wasp_x'] = 4.1
	eco_d['wasp_z'] = 4.0
	eco_d['fight'] = 3.3
	var sd := {'seconds': 90.0, 'challenge': 2, 'p': Vector2(4, 4), 'hp': 90.0, 'cargo': '', 'stocks': 0, 'workers': []}
	F.step(sd, eco_d, 0.2, true)
	check(night_spoils >= int(eco_d.spoils_n) and night_spoils >= 2, 'night fight spoils scale with loot_mult')

	check(E.valid(eco), 'Ecology remains valid after day/night steps')
	quit(1 if failures > 0 else 0)
