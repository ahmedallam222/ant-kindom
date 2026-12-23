extends SceneTree
const W = preload('res://src/World.gd')
const E = preload('res://src/Expedition.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var d := E.make()
	check(E.valid(d), 'default Expedition state is valid')
	check(not E.valid({}), 'valid() rejects empty dict')

	var s := W.new()
	s.inside = false
	s.deep = false
	s.zone = 0
	s.challenge = 1
	s.seconds = 90.0
	s.p = Vector2(0, 18)
	s.stocks = 12
	var near := E.risk_mult(s)
	s.p = Vector2(-70, -50)
	s.seconds = 210.0
	var far_night := E.risk_mult(s)
	check(far_night > near + 0.4, 'far night risk multiplier exceeds nest daytime')

	s.p = Vector2(-70, -50)
	var gained := E.grant_forage(s, 'silk')
	check(int(gained.spider_silk) >= 1, 'far forage grants spider silk')
	check(E.haul_total(s.expedition) > 0, 'haul accumulates unbanked loot')
	check(bool(s.expedition.active), 'trip becomes active while hauling')

	var before := E.haul_total(s.expedition)
	check(E.bank(s) == 0, 'cannot bank far from nest or outpost')
	s.p = Vector2(0, 18)
	s.inside = true
	var banked := E.bank(s)
	check(banked == before and E.haul_total(s.expedition) == 0, 'nest banking clears unbanked haul')
	check(E.banked_total(s.expedition) == before, 'banked loot stores the haul')
	check(s.stocks == 12 + before, 'banking also credits nest stocks')

	s.inside = false
	s.p = Vector2(20, 0)
	s.stocks = 10
	check(E.can_deploy(s), 'outpost deploy is available far from the nest')
	check(s.action() != 'ex_deploy', 'deploy does not steal the world interact prompt')
	check(E.deploy_outpost(s), 'deploy field supply outpost for resource cost')
	check(s.expedition.outposts.size() == 1, 'outpost is recorded')
	check(s.stocks == 7, 'outpost spends 3 stocks')
	check(not E.deploy_outpost(s), 'cannot stack a second outpost on the same spot')

	E.add_haul(s, 'royal_jelly', 3)
	check(s.action() == 'ex_bank', 'outpost offers banking action')
	s.interact()
	check(E.haul_total(s.expedition) == 0, 'outpost banks the haul')

	s.hp = 40.0
	s.energy = 20.0
	s.expedition.outposts[0]['cd'] = 0.0
	check(E.resupply(s), 'outpost resupplies the player')
	check(s.hp > 40.0 and s.energy > 20.0, 'resupply restores hp and energy')
	check(not E.resupply(s), 'resupply respects cooldown')

	E.add_haul(s, 'golden_nectar', 4)
	E.add_haul(s, 'rare_chitin', 2)
	var haul_before := E.haul_total(s.expedition)
	var lost := E.on_faint(s)
	check(lost > 0 and lost < haul_before, 'faint forfeits a portion, never the whole haul')
	check(E.haul_total(s.expedition) == haul_before - lost, 'remainder stays with the player')
	check(E.haul_total(s.expedition) > 0, 'progress is never soft-locked to zero from a mixed haul')
	s.expedition.haul = {'golden_nectar': 1, 'rare_chitin': 1, 'spider_silk': 0, 'royal_jelly': 0}
	var split_lost := E.on_faint(s)
	check(split_lost == 1 and E.haul_total(s.expedition) == 1, 'split one-unit kinds still keep one haul unit')

	E.step(s, 1.0, true)
	check(E.valid(s.expedition), 'Expedition valid after loop')
	var blob := var_to_bytes(s.expedition)
	var copy: Variant = bytes_to_var(blob)
	check(copy is Dictionary and E.valid(copy), 'Expedition var_to_bytes round-trip')

	var legacy := W.new()
	legacy.restore({'schema': 3})
	check(legacy.expedition is Dictionary and E.valid(legacy.expedition), 'restore defaults expedition for legacy blobs')
	quit(1 if failures > 0 else 0)
