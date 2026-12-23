extends SceneTree
const W = preload('res://src/World.gd')
const B = preload('res://src/Bosses.gd')
const M = preload('res://src/Mutations.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var d := B.make()
	check(B.valid(d), 'default Bosses state is valid')
	check(not B.valid({}), 'valid() rejects empty dict')

	var s := W.new()
	s.inside = false
	s.deep = false
	s.zone = 0
	s.challenge = 1
	s.hp = 100.0
	s.roll = 0.0
	s.p = B.MANTIS_HOME
	B.step(s, 0.2, true)
	check(String(s.bosses.engaged) == 'mantis', 'entering the forest arena engages the mantis')
	check(String(s.bosses.mantis.phase) in ['camouflage_ambush', 'dual_scythe_telegraph'], 'mantis starts from ambush or telegraph')

	s.bosses.mantis.phase = 'dual_scythe_telegraph'
	s.bosses.mantis.timer = 0.0
	s.bosses.engaged = 'mantis'
	B.step(s, 1.0, true)
	check(String(s.bosses.mantis.phase) == 'leap_strike', 'scythe telegraph advances to leap_strike')

	s.p = Vector2(float(s.bosses.mantis.aim_x), float(s.bosses.mantis.aim_z))
	s.hp = 100.0
	s.roll = 0.0
	B.step(s, 0.4, true)
	check(String(s.bosses.mantis.phase) == 'exposed_thorax_window', 'leap resolves into exposed thorax window')
	check(s.hp < 100.0, 'unrolled leap damages the player')
	check(bool(s.bosses.mantis.weak), 'thorax window marks the weak point')

	s.roll = 0.19
	s.hp = 100.0
	s.bosses.mantis.phase = 'leap_strike'
	s.bosses.mantis.timer = 0.0
	s.bosses.mantis.x = s.p.x
	s.bosses.mantis.z = s.p.y
	s.bosses.engaged = 'mantis'
	B.step(s, 0.4, true)
	check(s.hp == 100.0, 'roll during leap avoids mantis damage')

	var hp_before := float(s.bosses.mantis.hp)
	s.bosses.mantis.weak = true
	s.bosses.mantis.phase = 'exposed_thorax_window'
	B.hurt(s, 'mantis', 10.0, true)
	check(float(s.bosses.mantis.hp) < hp_before - 10.0, 'weak-point window deals bonus mantis damage')

	s.mutations.mandibles = 2
	s.mutations.acid = 1
	var armored := float(s.bosses.mantis.hp)
	B.hurt(s, 'mantis', 8.0, true)
	check(float(s.bosses.mantis.hp) < armored, 'crushing mandibles add armor-break damage on the weak point')
	s.p = B.pos_of(s.bosses.mantis)
	s.face = Vector2.RIGHT
	s.bosses.mantis.x = s.p.x + 1.2
	s.bosses.mantis.z = s.p.y
	M.spray(s)
	check(float(s.mutations.acid_cd) > 0.0, 'formic acid can be sprayed at the mantis')

	s.bosses.mantis.hp = 40.0
	s.bosses.mantis.enraged = false
	B.hurt(s, 'mantis', 1.0, false)
	check(bool(s.bosses.mantis.enraged), 'mantis enrages at or below 50% HP')

	s.bosses.engaged = 'mantis'
	s.p = B.MANTIS_HOME + Vector2(40, 0)
	B.step(s, 0.2, true)
	check(String(s.bosses.engaged) == '', 'leaving the arena resets the mantis encounter')
	check(is_equal_approx(float(s.bosses.mantis.hp), B.MANTIS_HP), 'retreat restores mantis HP')

	s.p = B.MANTIS_HOME
	s.bosses.engaged = 'mantis'
	s.hp = 1.0
	B.on_faint(s)
	check(String(s.bosses.engaged) == '', 'faint resets the engaged boss')

	s.p = B.FROG_HOME
	s.hp = 100.0
	s.roll = 0.0
	s.bosses.frog.phase = 'idle'
	s.bosses.engaged = ''
	B.step(s, 0.2, true)
	check(String(s.bosses.engaged) == 'frog', 'entering the pond arena engages the frog')
	s.bosses.frog.phase = 'throat_swell_telegraph'
	s.bosses.frog.timer = 0.0
	s.bosses.engaged = 'frog'
	B.step(s, 1.1, true)
	check(String(s.bosses.frog.phase) == 'sticky_tongue_lash', 'throat swell advances to tongue lash')
	s.p = Vector2(float(s.bosses.frog.aim_x), float(s.bosses.frog.aim_z))
	s.hp = 100.0
	s.roll = 0.0
	B.step(s, 0.2, true)
	check(s.hp < 100.0, 'unrolled tongue lash damages the player')
	s.bosses.frog.phase = 'splash_jump_shockwave'
	s.bosses.frog.timer = 0.0
	s.bosses.frog.aim_x = s.p.x
	s.bosses.frog.aim_z = s.p.y
	s.hp = 100.0
	s.roll = 0.19
	B.step(s, 0.45, true)
	check(String(s.bosses.frog.phase) == 'recovery_window', 'splash jump opens a recovery window')
	check(s.hp == 100.0, 'roll during splash avoids frog damage')

	s.bosses.frog.hp = 30.0
	B.hurt(s, 'frog', 1.0, false)
	check(bool(s.bosses.frog.enraged), 'frog enrages below 50% HP')

	B.hurt(s, 'mantis', 200.0, true)
	check(bool(s.bosses.mantis.defeated) and bool(s.bosses.mantis.loot), 'mantis defeat drops trophy loot')
	check(int(s.expedition.haul.royal_jelly) >= 2, 'mantis defeat grants royal jelly')
	s.p = Vector2(float(s.bosses.mantis.loot_x), float(s.bosses.mantis.loot_z))
	check(B.action(s) == 'bs_loot_mantis', 'mantis spoils are interactable')
	check(B.collect(s, 'mantis') == 'trophy_mantis', 'mantis trophy can be collected')

	B.hurt(s, 'frog', 200.0, true)
	check(bool(s.bosses.frog.defeated) and bool(s.bosses.frog.unlock), 'frog defeat unlocks Pond Mastery')
	s.p = Vector2(float(s.bosses.frog.loot_x), float(s.bosses.frog.loot_z))
	check(B.collect(s, 'frog') == 'trophy_frog', 'Pond Mastery trophy can be collected')

	check(B.valid(s.bosses), 'Bosses valid after both defeats')
	var blob := var_to_bytes(s.bosses)
	var copy: Variant = bytes_to_var(blob)
	check(copy is Dictionary and B.valid(copy), 'Bosses var_to_bytes round-trip')

	var legacy := W.new()
	legacy.restore({'schema': 3})
	check(legacy.bosses is Dictionary and B.valid(legacy.bosses), 'restore defaults bosses for legacy blobs')
	quit(1 if failures > 0 else 0)
