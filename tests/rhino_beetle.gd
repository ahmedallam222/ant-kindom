extends SceneTree
const R = preload('res://src/RhinoBeetle.gd')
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
	check(R.valid(eco), 'RhinoBeetle keys in default Ecology are valid')
	var s := {'p': Vector2(float(eco.rh_x), float(eco.rh_z)), 'cargo': 'sugar', 'hp': 100.0, 'roll': 0.0, 'seconds': 90.0, 'challenge': 1}
	check(R.can_feed(s, eco), 'sweet cargo near the beetle can be offered')
	check(R.feed(s, eco), 'feeding nectar/sugar allies the beetle')
	check(s.cargo == '' and float(eco.rh_ally) > 0.0 and eco.rh_state == 'ally', 'feed consumes cargo and starts ally timer')
	R.step(s, eco, 1.0, true)
	check(eco.rh_state == 'ally' and float(eco.rh_ally) > 0.0, 'ally state persists while timer remains')

	eco['rh_ally'] = 0.0
	eco['rh_state'] = 'idle'
	s.cargo = ''
	s.p = Vector2(float(eco.rh_x), float(eco.rh_z))
	check(R.provoke(s, eco), 'biting/provoking starts a telegraphed charge')
	check(eco.rh_state == 'telegraph', 'provoke enters telegraph')
	R.step(s, eco, 0.9, true)
	check(eco.rh_state == 'charge', 'telegraph advances to charge')
	s.hp = 100.0
	s.roll = 0.0
	s.p = Vector2(float(eco.rh_aim_x), float(eco.rh_aim_z))
	R.step(s, eco, 0.2, true)
	check(s.hp < 100.0, 'charge hits a player who does not roll')

	eco['rh_state'] = 'charge'
	eco['rh_timer'] = 0.0
	eco['rh_x'] = float(eco.rh_aim_x)
	eco['rh_z'] = float(eco.rh_aim_z)
	s.hp = 100.0
	s.roll = 0.19
	R.step(s, eco, 0.1, true)
	check(s.hp == 100.0, 'roll avoids the horn charge')

	# Ally helps smash a nearby jumping spider
	eco = E.make()
	eco['rh_ally'] = 20.0
	eco['rh_state'] = 'ally'
	eco['js_active'] = true
	eco['js_hp'] = 36.0
	eco['js_x'] = float(eco.rh_x)
	eco['js_z'] = float(eco.rh_z)
	s.p = Vector2(float(eco.rh_x) + 1.0, float(eco.rh_z))
	R.step(s, eco, 0.2, true)
	check(float(eco.js_hp) < 36.0, 'allied beetle damages a nearby heavy predator')

	check(R.valid(eco), 'RhinoBeetle valid after ally combat')
	var blob := var_to_bytes(eco)
	var copy: Variant = bytes_to_var(blob)
	check(copy is Dictionary and R.valid(copy), 'Rhino ecology round-trip')
	quit(1 if failures > 0 else 0)
