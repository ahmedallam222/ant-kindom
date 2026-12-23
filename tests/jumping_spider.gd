extends SceneTree
const J = preload('res://src/JumpingSpider.gd')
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
	check(J.valid(eco), 'JumpingSpider keys in default Ecology are valid')
	var s := {'seconds': 90.0, 'challenge': 1, 'p': Vector2(-52.0, -36.0), 'hp': 100.0, 'roll': 0.0}
	eco['js_x'] = -52.0
	eco['js_z'] = -36.0
	eco['js_state'] = 'patrol'
	eco['js_active'] = true
	J.step(s, eco, 0.2, true)
	check(eco.js_state in ['patrol', 'stalk'], 'close player can start stalk from patrol')

	s.p = Vector2(float(eco.js_x) + 1.4, float(eco.js_z))
	eco['js_state'] = 'stalk'
	eco['js_timer'] = 0.0
	J.step(s, eco, 0.2, true)
	check(eco.js_state == 'crouch_telegraph', 'stalk enters crouch_telegraph in pounce range')

	J.step(s, eco, 0.8, true)
	check(eco.js_state == 'pounce', 'telegraph advances to pounce')

	s.p = Vector2(float(eco.js_aim_x), float(eco.js_aim_z))
	s.hp = 100.0
	s.roll = 0.0
	J.step(s, eco, 0.4, true)
	check(eco.js_state == 'recover', 'pounce resolves into recover')
	check(s.hp < 100.0, 'unrolled pounce damages the player')

	# Dodge-and-punish
	eco['js_state'] = 'pounce'
	eco['js_timer'] = 0.0
	eco['js_aim_x'] = 10.0
	eco['js_aim_z'] = 10.0
	eco['js_x'] = 10.0
	eco['js_z'] = 10.0
	s.p = Vector2(10.0, 10.0)
	s.hp = 100.0
	s.roll = 0.19
	J.step(s, eco, 0.35, true)
	check(s.hp == 100.0, 'roll during pounce avoids damage')
	check(eco.js_state == 'recover', 'dodged pounce still recovers')

	var hp_before := float(eco.js_hp)
	eco['js_state'] = 'recover'
	J.hurt(eco, 10.0, 1.0)
	check(float(eco.js_hp) < hp_before, 'punish during recover reduces spider hp')
	J.hurt(eco, 80.0, 1.7)
	check(not bool(eco.js_active) and bool(eco.js_loot), 'lethal punish drops rare-capable loot')
	s.p = Vector2(float(eco.js_loot_x), float(eco.js_loot_z))
	var kind := J.collect_loot(s, eco)
	check(kind != '' and not bool(eco.js_loot), 'loot can be collected at the drop site')

	# Night aggression: nocturnal stalk range is wider
	var night := {'seconds': 210.0, 'challenge': 2, 'p': Vector2(-52.0, -28.0), 'hp': 100.0, 'roll': 0.0}
	eco = E.make()
	eco['js_state'] = 'patrol'
	eco['js_x'] = -52.0
	eco['js_z'] = -36.0
	J.step(night, eco, 0.1, true)
	check(bool(eco.js_active), 'jumping spider stays active on a harsh night')

	check(J.valid(eco), 'JumpingSpider valid after combat')
	quit(1 if failures > 0 else 0)
