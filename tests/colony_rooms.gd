extends SceneTree
const W = preload('res://src/World.gd')
const R = preload('res://src/ColonyRooms.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var d := R.make()
	check(R.valid(d), 'default ColonyRooms state is valid')
	check(not R.valid({}), 'valid() rejects empty dict')

	var s := W.new()
	s.inside = true
	s.deep = false
	s.zone = 0
	s.stocks = 20
	s.p = R.ROOM_POS['fungus']
	check(s.action() == 'cr_upgrade_fungus', 'fungus farm upgrade is the nest action')
	check(R.upgrade(s, 'fungus') and int(s.colony_rooms.fungus) == 1, 'fungus farm constructs from nest stocks')
	s.p = R.ROOM_POS['aphid']
	check(R.upgrade(s, 'aphid') and int(s.colony_rooms.aphid) == 1, 'aphid ranch constructs from nest stocks')

	s.expedition.banked = {'golden_nectar': 8, 'rare_chitin': 8, 'spider_silk': 8, 'royal_jelly': 8}
	s.stocks = 20
	check(R.upgrade(s, 'brood') and int(s.colony_rooms.brood) == 1, 'brood nursery upgrades with loot')
	check(R.upgrade(s, 'barracks') and int(s.colony_rooms.barracks) == 1, 'barracks upgrade with loot')
	check(R.squad_bonus(s) >= 1, 'brood nursery raises squad capacity')
	check(R.guard_bonus(s) > 0.0, 'barracks raise guard strength')
	check(R.recovery_mult(s) > 1.0, 'brood nursery raises recovery')

	var food0 := int(s.colony_rooms.food)
	var dew0 := int(s.colony_rooms.honeydew)
	R.step(s, 20.0, false)
	check(int(s.colony_rooms.food) > food0, 'fungus farm converts forage into food on tick')
	check(int(s.colony_rooms.honeydew) > dew0, 'aphid ranch produces honeydew on tick')
	check(int(s.colony_rooms.tended) > 0, 'worker haul ticks advance')
	s.stocks = 0
	s.colony_rooms.haul_progress = 20.0
	R.step(s, 0.1, false)
	check(float(s.colony_rooms.haul_progress) >= 8.0, 'empty stocks keep queued haul progress')
	check(float(s.colony_rooms.raid_ready) > 0.0, 'barracks accumulate raid readiness')

	s.p = Vector2(-3, 1)
	check(s.action() == 'cr_collect', 'store can collect room yield')
	var stocks0 := s.stocks
	var got := R.collect_food(s)
	check(got > 0 and s.stocks == stocks0 + got, 'collecting room yield banks colony food')

	s.energy = 40.0
	s.inside = true
	R.step(s, 2.0, false)
	check(s.energy > 40.0, 'brood nursery recovers energy at home')

	check(not R.upgrade(s, 'unknown'), 'unknown room is rejected')
	check(R.valid(s.colony_rooms), 'ColonyRooms valid after upgrades')
	var blob := var_to_bytes(s.colony_rooms)
	var copy: Variant = bytes_to_var(blob)
	check(copy is Dictionary and R.valid(copy), 'ColonyRooms var_to_bytes round-trip')
	var legacy := W.new()
	legacy.restore({})
	check(legacy.colony_rooms is Dictionary and R.valid(legacy.colony_rooms), 'restore defaults colony_rooms')
	quit(1 if failures > 0 else 0)
