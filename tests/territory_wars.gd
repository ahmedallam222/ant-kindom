extends SceneTree
const W = preload('res://src/World.gd')
const T = preload('res://src/Territory.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var d := T.make()
	check(T.valid(d), 'default Territory state is valid')
	check(not T.valid({}), 'valid() rejects empty dict')
	check(d.sectors.size() == T.SECTORS.size(), 'six open-world sectors exist')
	check(String(d.sectors.red_gate.owner) == 'red', 'red gate starts under rival control')

	var s := W.new()
	s.inside = false
	s.deep = false
	s.zone = 0
	s.challenge = 1
	s.p = T.home_of('forest_watch')
	s.squad.order = 'follow'
	T.step(s, 0.4, true)
	check(T.sector_at(s) == 'forest_watch', 'player standing in a sector is detected')
	var inf0 := float(s.territory.sectors.forest_watch.influence)
	s.squad_attack()
	check(float(s.territory.sectors.forest_watch.influence) > inf0, 'Attack raises sector influence')
	s.squad_rally()
	check(float(s.territory.sectors.forest_watch.influence) > inf0, 'Rally also contests the sector')

	for i in 8:
		s.squad.order = 'attack'
		T.on_squad_order(s)
	check(String(s.territory.sectors.forest_watch.owner) == 'player', 'repeated Attack/Rally captures the sector')
	check(int(s.territory.owned) >= 1, 'owned count tracks captured sectors')
	check(float(s.territory.haul_mult) > 1.0, 'captured sectors grant faster haul')
	check(T.safer(s), 'standing in an owned sector is a safer route')
	check(int(s.expedition.haul.rare_chitin) >= 1, 'capture grants bonus rare loot')

	s.territory.sectors.forest_watch.raid_t = 0.05
	s.p = Vector2(0, 18)
	T.step(s, 0.1, true)
	check(int(s.territory.raids) >= 1, 'capturing a sector schedules a reactive counter-raid')
	check(float(s.territory.sectors.forest_watch.influence) < 0.86, 'unguarded counter-raid pushes influence back')

	var patrol_moved := false
	var before := Vector2(float(s.territory.sectors.red_gate.patrol_x), float(s.territory.sectors.red_gate.patrol_z))
	s.seconds = 12.0
	T.step(s, 0.5, true)
	var after := Vector2(float(s.territory.sectors.red_gate.patrol_x), float(s.territory.sectors.red_gate.patrol_z))
	patrol_moved = before.distance_to(after) > 0.05
	check(patrol_moved, 'rival patrols rove around their outpost')
	var convoy := Vector2(float(s.territory.sectors.red_gate.convoy_x), float(s.territory.sectors.red_gate.convoy_z))
	check(convoy.distance_to(T.home_of('red_gate')) < 8.0, 'supply convoy stays on the sector circuit')

	var rows: Array = T.summary(s)
	check(rows.size() == 6, 'territory summary lists every sector')
	check(T.valid(s.territory), 'Territory valid after war loop')
	var blob := var_to_bytes(s.territory)
	var copy: Variant = bytes_to_var(blob)
	check(copy is Dictionary and T.valid(copy), 'Territory var_to_bytes round-trip')

	var legacy := W.new()
	legacy.restore({'schema': 3})
	check(legacy.territory is Dictionary and T.valid(legacy.territory), 'restore defaults territory for legacy blobs')
	quit(1 if failures > 0 else 0)
