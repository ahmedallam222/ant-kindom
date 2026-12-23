extends SceneTree
const W = preload('res://src/World.gd')
const L = preload('res://src/Landmarks.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var d := L.make()
	check(L.valid(d), 'default landmark state is valid')
	check(L.IDS.size() == 4, 'four landmark ids')
	check(L.site('honey') == L.HONEY and L.site('watch') == L.WATCH, 'honey and watch sites')
	check(L.site('cap') == L.CAP and L.site('toy') == L.TOY, 'cap and toy sites')

	var s := W.new()
	s.inside = false
	s.deep = false
	s.zone = 0
	s.cargo = ''
	s.p = L.HONEY
	L.discover(s)
	check(bool(s.landmarks.seen_honey), 'honey jar is discovered on approach')
	check(s.known.has('lm_honey'), 'honey discovery records a fact')
	check(L.action(s) == 'lm_honey_raid', 'honey jar starts a wasp-raid adventure')
	check(L.act(s, 'lm_honey_raid'), 'honey raid can be started')
	for i in 3:
		check(L.bite(s), 'fending a honey wasp advances the raid')
	check(int(s.landmarks.honey_stage) >= 2, 'cleared wasps open the golden core')
	check(L.action(s) == 'lm_honey', 'honey jar offers the golden core')
	check(L.act(s, 'lm_honey'), 'tapping the golden core succeeds')
	check(s.cargo == 'nectar' and bool(s.landmarks.honey_taken) and bool(s.landmarks.nectar_bonus), 'honey core grants nectar and a permanent yield bonus')
	s.cargo = ''
	check(L.action(s) != 'lm_honey', 'honey reward does not repeat')

	s.ecology = W.EcoLifeMod.make()
	s.ecology['wasp_x'] = 0.0
	s.ecology['wasp_z'] = -18.0
	s.ecology['red_x'] = 24.0
	s.ecology['red_z'] = -12.0
	s.p = L.HONEY
	s.hp = 100.0
	s.roll = 0.0
	for i in 40:
		L.step(s, 0.2, true)
	var wasp := Vector2(float(s.ecology.wasp_x), float(s.ecology.wasp_z))
	var red := Vector2(float(s.ecology.red_x), float(s.ecology.red_z))
	check(wasp.distance_to(L.HONEY) < Vector2(0.0, -18.0).distance_to(L.HONEY) - 8.0, 'honey hotspot attracts the wasp')
	check(red.distance_to(L.HONEY) < Vector2(24.0, -12.0).distance_to(L.HONEY) - 8.0, 'honey hotspot attracts rival red ants')
	check(wasp.distance_to(L.HONEY) < 14.0, 'wasp closes on the honey jar')
	check(red.distance_to(L.HONEY) < 16.0, 'red patrol closes on the honey jar')
	check(float(s.landmarks.honey_hot) > 0.4, 'standing in the honey pool raises hotspot heat')
	check(s.hp < 100.0, 'honey gold-rush hotspot is hazardous without a roll')

	s.p = L.WATCH
	L.discover(s)
	check(bool(s.landmarks.seen_watch) and s.known.has('lm_watch'), 'wristwatch is discovered')
	var opened := false
	var closed := false
	for t in 48:
		var secs := float(t) * 0.2
		if L.watch_open(secs):
			opened = true
		else:
			closed = true
	check(opened and closed, 'wristwatch hands open and close a timed gap')
	s.seconds = 0.0
	while L.watch_open(s.seconds) and s.seconds < 20.0:
		s.seconds += 0.05
	check(not L.watch_open(s.seconds), 'found a closed-hand moment')
	check(L.watch_blocks(L.WATCH, L.WATCH_TREASURE, s.seconds), 'closed hands block the treasure corridor')
	s.p = L.WATCH_TREASURE
	s.cargo = ''
	check(L.action(s) != 'lm_watch', 'treasure stays locked while hands cover it')
	while not L.watch_open(s.seconds) and s.seconds < 40.0:
		s.seconds += 0.05
	check(L.watch_open(s.seconds), 'hands later leave the corridor open')
	check(L.action(s) == 'lm_watch', 'open hands allow the watch treasure action')
	check(L.act(s, 'lm_watch') and bool(s.landmarks.watch_taken) and bool(s.landmarks.haste_bonus), 'watch treasure can be taken in the gap')

	s.p = L.CAP
	s.cargo = ''
	L.discover(s)
	check(bool(s.landmarks.seen_cap), 'bottle-cap arena is discovered')
	check(L.action(s) == 'lm_cap_wave' and L.act(s, 'lm_cap_wave'), 'bottle-cap arena starts a wave gauntlet')
	for i in 80:
		L.step(s, 0.2, true)
		if int(s.landmarks.cap_stage) >= 2:
			break
	check(int(s.landmarks.cap_stage) >= 2, 'surviving the arena waves opens the reward')
	s.cargo = ''
	check(L.action(s) == 'lm_cap' and L.act(s, 'lm_cap'), 'bottle-cap arena yields rare loot')
	check(s.cargo == 'pearl' and bool(s.landmarks.cap_taken) and bool(s.landmarks.attack_bonus), 'cap loot is a pearl with a squad attack bonus')

	s.p = L.TOY
	s.cargo = ''
	L.discover(s)
	check(bool(s.landmarks.seen_toy), 'toy fortress is discovered')
	check(L.action(s) == 'lm_toy_scout' and L.act(s, 'lm_toy_scout'), 'first trapped scout can be rescued')
	check(L.act(s, 'lm_toy_scout') and int(s.landmarks.toy_saved) >= 2, 'second scout rescue opens the cache')
	check(L.action(s) == 'lm_toy' and L.act(s, 'lm_toy'), 'toy fortress cache can be claimed')
	check(s.cargo == 'sugar' and s.known.has('lm_toy_vista') and bool(s.landmarks.squad_bonus), 'toy cache grants sugar, a vantage fact, and a squad bonus')

	check(L.valid(s.landmarks), 'landmark state stays valid after play')
	var blob := var_to_bytes(s.landmarks)
	var copy: Variant = bytes_to_var(blob)
	check(copy is Dictionary and L.valid(copy), 'landmarks var_to_bytes round-trip')
	var old := {'honey_taken': true}
	L.ensure(old)
	check(old.has('watch_taken') and old.honey_taken == true, 'ensure fills missing landmark keys')
	quit(1 if failures > 0 else 0)
