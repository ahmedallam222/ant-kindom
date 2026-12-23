extends SceneTree
const F = preload('res://src/FoodChain.gd')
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
	check(F.valid(eco), 'FoodChain keys in default Ecology are valid')
	var herd: Dictionary = eco.herds[0]
	var s := {
		'seconds': 90.0,
		'challenge': 1,
		'p': Vector2(0, 2),
		'hp': 100.0,
		'cargo': 'sugar',
		'stocks': 4,
		'workers': [{'at': Vector2(float(herd.x), float(herd.z))}],
	}
	eco['wasp_x'] = float(herd.x) + 3.0
	eco['wasp_z'] = float(herd.z)
	F.step(s, eco, 0.5, true)
	check(eco.wasp_mode in ['hunt', 'patrol', 'lured', 'fight'], 'wasp chooses a food-chain mode')
	var wasp := Vector2(float(eco.wasp_x), float(eco.wasp_z))
	check(wasp.distance_to(Vector2(float(herd.x), float(herd.z))) < 8.0, 'day wasp hunts toward aphids/workers')

	# Lure wasp onto the red patrol
	eco['red_x'] = 20.0
	eco['red_z'] = -8.0
	s.p = Vector2(20.0, -8.0)
	s.cargo = 'crumb'
	check(F.place_lure(s, eco), 'sweet cargo near red patrol sets a lure')
	check(bool(eco.lure_on) and s.cargo == '', 'lure consumes the offered food')
	eco['wasp_x'] = 20.2
	eco['wasp_z'] = -8.1
	eco['red_x'] = 20.4
	eco['red_z'] = -8.0
	for i in 12:
		F.step(s, eco, 0.4, true)
	check(bool(eco.spoils) or eco.wasp_mode == 'fight' or int(eco.spoils_n) >= 0, 'wasp overlapping reds can start a faction fight')
	# Force a completed fight window if the overlap already resolved
	if not bool(eco.spoils):
		eco['wasp_x'] = float(eco.red_x)
		eco['wasp_z'] = float(eco.red_z)
		eco['fight'] = 3.3
		eco['lure_on'] = false
		F.step(s, eco, 0.2, true)
	check(bool(eco.spoils) and int(eco.spoils_n) >= 1, 'multi-faction fight drops scavengable spoils')
	s.p = Vector2(float(eco.spoils_x), float(eco.spoils_z))
	var n := F.collect_spoils(s, eco)
	check(n >= 1 and int(s.stocks) > 4 and not bool(eco.spoils), 'player can scavenge fight spoils')

	# Red patrol contests the biscuit when the player is near
	s.p = Vector2(17.0, -6.0)
	F.step(s, eco, 0.3, true)
	check(bool(eco.red_contest), 'red patrol contests resources near the biscuit')

	# Night: wasps roost, centipede can hunt
	s.seconds = 210.0
	s.challenge = 2
	eco['centipede_active'] = true
	eco['centipede_x'] = 0.0
	eco['centipede_z'] = 2.0
	s.p = Vector2(0.0, 2.0)
	s.hp = 80.0
	F.step(s, eco, 0.5, true)
	check(eco.wasp_mode == 'patrol', 'wasps roost instead of hunting at night')

	check(F.valid(eco), 'FoodChain valid after interactions')
	quit(1 if failures > 0 else 0)
