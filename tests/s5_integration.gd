extends SceneTree
const W = preload('res://src/World.gd')
const Store = preload('res://src/Save.gd')
const Bio = preload('res://src/BiomeInteract.gd')
const Pher = preload('res://src/Pheromone.gd')
const Fight = preload('res://src/Combat.gd')
const Life = preload('res://src/ColonyLife.gd')
const Q = preload('res://src/Quests.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var s := W.new()
	s.inside = false
	s.deep = false
	s.zone = 0
	s.seconds = 210.0

	# 1. BiomeInteract in all 5 biomes
	s.p = Vector2(148.0, 0.0)
	check(s.action() == 'rv_scoop', 'rv_scoop action detected')
	s.interact()
	check(bool(s.river.get('scoop', false)), 'rv_scoop executed via World')
	s.p = Vector2(38.0, 72.0)
	check(s.action() == 'ds_oasis', 'ds_oasis action detected')
	s.interact()
	check(int(s.desert.oasis_visits) == 1, 'ds_oasis executed via World')
	s.p = Vector2(-44.0, -82.0)
	check(s.action() == 'fr_resin', 'fr_resin action detected')
	s.interact()
	check(int(s.life.get('resin', 0)) == 1, 'fr_resin executed via World')
	s.p = Vector2(122.0, 40.0)
	check(s.action() == 'ms_firefly', 'ms_firefly action detected')
	s.interact()
	check(int(s.marsh.get('firefly', 0)) == 1, 'ms_firefly executed via World')
	s.p = Vector2(-142.0, -68.0)
	check(s.action() == 'cl_vista', 'cl_vista action detected')
	s.interact()
	check(bool(s.life.fly_mount), 'cl_vista unlocks fly_mount')

	# 2. Pheromone + Combat.rally
	s.p = Vector2(10.0, 0.0)
	check(Pher.drop(s, 'rally', 1.0) and Pher.drop(s, 'food', 1.0), 'drop rally and food pheromones')
	var rcount := Fight.rally(s)
	check(rcount >= 0 and Fight.valid(s.combat), 'Combat.rally runs cleanly')
	var p0 := float(s.pheromones.nodes[0].power)
	Pher.step(s, 2.0, true)
	check(float(s.pheromones.nodes[0].power) < p0, 'Pheromone.step decays power')

	# 3. ColonyLife progression + flying bypass
	check(Life.light_torch(s.life) and float(s.life.torch) > 0.0, 'light_torch burns resin')
	s.life['honeydew'] = 4
	var got := Life.collect_honeydew(s)
	check(got == 4, 'collect_honeydew converts honeydew to stocks')
	check(Life.upgrade_aphids(s) and int(s.life.aphids) == 3, 'upgrade_aphids grows aphids')
	check(Life.found_daughter(s.life) and int(s.life.generation) == 2, 'found_daughter increments generation')
	check(Life.toggle_fly(s.life) and bool(s.life.flying), 'toggle_fly enables aerial flight')

	# Verify flight moves faster in marsh than grounded walk
	s.p = Vector2(130.0, 60.0)
	s.velocity = Vector2.ZERO
	s.life['flying'] = false
	s.walk(0.1, Vector2(1.0, 0.0), false)
	var dx_walk := s.p.x - 130.0
	s.p = Vector2(130.0, 60.0)
	s.velocity = Vector2.ZERO
	s.life['flying'] = true
	s.walk(0.1, Vector2(1.0, 0.0), false)
	var dx_fly := s.p.x - 130.0
	check(dx_fly > dx_walk, 'flying bypasses marsh mud drag in World.walk()')

	# 4. Quests tracking, completion, waypoint unlock & travel
	Q.track(s, 'q_cliff_wings')
	s.tick(0.05, Vector2.ZERO)
	check(bool(s.quests.done.get('q_river_falls', false)), 'q_river_falls auto-completed')
	check(bool(s.quests.done.get('q_cliff_wings', false)), 'q_cliff_wings auto-completed')
	check(Q.travel(s, 'home') and s.p == Q.WAYPOINTS['home'], 'Q.travel returns home')

	# 5. Save & Restore round-trip
	var f := Store.new(991)
	f.base = 'user://s5_int_' + str(Time.get_ticks_usec()) + '_'
	check(f.commit(s), 'save full S5 state')
	var loaded: Variant = f.load_best()
	check(loaded is Dictionary and not loaded.is_empty(), 'reload full S5 save')
	if loaded is Dictionary:
		var copy := W.new()
		copy.restore(loaded)
		check(copy.quests.done.size() == s.quests.done.size(), 'quests survive round-trip')
		check(copy.pheromones.nodes.size() == s.pheromones.nodes.size(), 'pheromones survive round-trip')
		check(bool(copy.life.flying) == bool(s.life.flying), 'life.flying survives round-trip')
		# Clean up temp save files
		for suf: String in ['0', '1', '0.tmp', '1.tmp', 'a.sav', 'b.sav']:
			var fp := ProjectSettings.globalize_path(f.base + suf)
			if FileAccess.file_exists(f.base + suf):
				DirAccess.remove_absolute(fp)

	quit(1 if failures > 0 else 0)
