extends SceneTree
const W = preload('res://src/World.gd')
const S = preload('res://src/Squad.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var d := S.make()
	check(S.valid(d), 'default Squad state is valid')
	var s := W.new()
	s.inside = false
	s.deep = false
	s.zone = 0
	s.p = Vector2(0, 2)
	s.challenge = 1
	s.ecology = W.EcoLifeMod.make()
	s.ecology['js_active'] = true
	s.ecology['js_x'] = 1.2
	s.ecology['js_z'] = 2.4
	for i in s.workers.size():
		s.workers[i].at = Vector2(0.4 * float(i), 2.2)
		s.workers[i].load = false

	S.order_attack(s)
	check(s.squad.order == 'attack' and s.squad.target_kind == 'spider', 'Attack marks the nearest threat')
	S.step(s, 0.4, true)
	check(int(s.squad.assist) > 0, 'Attack pulls nearby workers into assist')
	var moved := false
	for w in s.workers:
		if bool(w.get('squad', false)):
			moved = true
	check(moved, 'assisting workers receive the squad flag')

	S.order_rally(s)
	check(s.squad.order == 'rally', 'Rally sets squad order')
	S.step(s, 0.5, true)
	check(int(s.squad.assist) > 0, 'Rally gathers nearby workers')

	s.items.append({'kind': 'crumb', 'at': Vector2(0.6, 2.1), 'inside': false, 'zone': 0})
	s.cargo = ''
	S.order_carry(s)
	check(s.squad.order == 'carry' and s.squad.target_kind != '', 'Carry marks nearby loot')
	S.step(s, 0.4, true)
	check(int(s.squad.assist) > 0, 'Carry assigns helpers')

	s.squad.order = 'follow'
	s.squad.order_age = 0.0
	s.ecology['js_x'] = s.p.x + 1.0
	s.ecology['js_z'] = s.p.y
	S.auto_assist(s)
	check(s.squad.order == 'attack', 'automatic squad assist engages a close threat')

	S.juice(s, 'hit', 0.16)
	check(float(s.squad.hitstop) > 0.0 and float(s.squad.haptic) > 0.0, 'hit juice sets hit-stop and haptic')
	S.step(s, 0.2, true)
	check(float(s.squad.hitstop) == 0.0, 'hit-stop decays')

	s.squad_attack()
	check(s.squad.order == 'attack', 'World.squad_attack issues Attack')
	s.squad_carry()
	check(s.squad.order == 'carry', 'World.squad_carry issues Carry')
	s.squad_rally()
	check(s.squad.order == 'rally', 'World.squad_rally issues Rally')

	check(S.valid(s.squad), 'Squad valid after orders')
	check(not S.valid({}), 'valid() rejects empty dict')
	var blob := var_to_bytes(s.squad)
	var copy: Variant = bytes_to_var(blob)
	check(copy is Dictionary and S.valid(copy), 'Squad var_to_bytes round-trip')
	quit(1 if failures > 0 else 0)
