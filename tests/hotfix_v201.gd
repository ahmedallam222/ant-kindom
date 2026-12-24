extends SceneTree
# 2.0.1 regression gate: ecosystem HP clamp + save, harvested worms stay harvested in rain,
# and ModelLib.mesh_of keeps every sub-mesh of compound GLB props.
const W = preload('res://src/World.gd')
const Eco = preload('res://src/Ecosystem.gd')
const Wx = preload('res://src/WorldEvents.gd')
const Save = preload('res://src/Save.gd')
const Models = preload('res://src/ModelLib.gd')
var fails := 0

func check(ok: bool, msg: String) -> void:
	print(('PASS' if ok else 'FAIL') + ' | ' + msg)
	if not ok:
		fails += 1

func _initialize() -> void:
	call_deferred('go')

func _world() -> W:
	var s := W.new()
	s.inside = false
	s.deep = false
	s.zone = 0
	s.challenge = 1
	s.hp = 100.0
	s.overcast = 0
	s.seconds = 0.0
	s.p = Vector2(0, 18)
	return s

func _bug_of(s: W, kind: String) -> Dictionary:
	for b in s.ecosystem.bugs:
		if b is Dictionary and String(b.kind) == kind:
			return b
	return {}

func _mesh_tris(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	var total := 0
	for i in mesh.get_surface_count():
		var arr: Array = mesh.surface_get_arrays(i)
		if arr.size() > Mesh.ARRAY_INDEX and arr[Mesh.ARRAY_INDEX] != null:
			total += int(arr[Mesh.ARRAY_INDEX].size() / 3)
		elif arr.size() > Mesh.ARRAY_VERTEX and arr[Mesh.ARRAY_VERTEX] != null:
			total += int(arr[Mesh.ARRAY_VERTEX].size() / 3)
	return total

func _cleanup_save(store: Save) -> void:
	for k in ['0', '1', '0.tmp', '1.tmp']:
		var path := ProjectSettings.globalize_path(store.base + k)
		if FileAccess.file_exists(store.base + k):
			DirAccess.remove_absolute(path)

func _assert_kill_save(s: W, kind: String, label: String) -> void:
	var bug := _bug_of(s, kind)
	check(not bug.is_empty() and float(bug.hp) == 0.0 and not bool(bug.alive), label + ' leaves hp at 0.0')
	check(Eco.valid(s.ecosystem), label + ' keeps ecosystem valid')
	var store := Save.new(91)
	store.base = 'user://hotfix201_' + kind + '_' + str(Time.get_ticks_usec()) + '_'
	check(store.commit(s), label + ' Save.commit succeeds')
	var loaded: Dictionary = store.load_best()
	check(not loaded.is_empty() and loaded.get('ecosystem') is Dictionary and Eco.valid(loaded.ecosystem), label + ' load_best reloads a valid ecosystem')
	_cleanup_save(store)

func _kill_pill(mandibles: int, acid: int, label: String) -> void:
	var s := _world()
	s.mutations.mandibles = mandibles
	s.mutations.acid = acid
	var pill := _bug_of(s, 'pill_bug')
	check(not pill.is_empty(), label + ' pill bug is present')
	pill['state'] = 'idle'
	s.p = Eco.pos_of(pill)
	var crush := mandibles > 0 or acid > 0
	var hits := 2 if crush else 3
	for i in hits:
		pill = _bug_of(s, 'pill_bug')
		pill['state'] = 'idle'
		s.p = Eco.pos_of(pill)
		check(Eco.bite(s), label + ' bite ' + str(i + 1) + ' lands')
	_assert_kill_save(s, 'pill_bug', label)

func go() -> void:
	check(W.SCHEMA == 3, 'save schema stays 3')

	# Bug 1: killing blows must clamp HP so Save.commit can verify the .tmp file.
	_kill_pill(0, 0, 'pill_bug without mutations')
	_kill_pill(1, 0, 'pill_bug with mandibles')
	_kill_pill(0, 1, 'pill_bug with acid')

	var spider_world := _world()
	spider_world.mutations.mandibles = 1
	var spider := _bug_of(spider_world, 'jumping_spider')
	check(not spider.is_empty(), 'jumping spider is present')
	spider_world.p = Eco.pos_of(spider)
	check(Eco.bite(spider_world), 'mandibles bite 1 hits the jumping spider')
	spider = _bug_of(spider_world, 'jumping_spider')
	spider_world.p = Eco.pos_of(spider)
	check(Eco.bite(spider_world), 'mandibles bite 2 kills the jumping spider')
	_assert_kill_save(spider_world, 'jumping_spider', 'jumping_spider with mandibles')

	var clamp_world := _world()
	var wounded := _bug_of(clamp_world, 'caterpillar')
	wounded['hp'] = -3.5
	wounded['timer'] = -1.25
	Eco.ensure(clamp_world.ecosystem)
	wounded = _bug_of(clamp_world, 'caterpillar')
	check(float(wounded.hp) == 0.0 and float(wounded.timer) == 0.0, 'ensure clamps negative hp and timer to 0.0')
	check(Eco.valid(clamp_world.ecosystem), 'ensure clamp restores a valid ecosystem')
	check(not Eco._bug_ok({'id': 'x', 'kind': 'caterpillar', 'state': 'idle', 'loot': false, 'alive': true, 'x': 0.0, 'z': 0.0, 'hx': 0.0, 'hz': 0.0, 'timer': 0.0, 'hp': -0.1, 'yaw': 0.0}), '_bug_ok still rejects negative hp')

	var bad_hp := _world()
	_bug_of(bad_hp, 'caterpillar')['hp'] = {}
	Eco.ensure(bad_hp.ecosystem)
	check(not Eco.valid(bad_hp.ecosystem), 'ensure leaves a Dictionary hp for valid() to reject')
	var bad_hp_arr := _world()
	_bug_of(bad_hp_arr, 'pill_bug')['hp'] = []
	Eco.ensure(bad_hp_arr.ecosystem)
	check(not Eco.valid(bad_hp_arr.ecosystem), 'ensure leaves an Array hp for valid() to reject')
	var bad_timer := _world()
	_bug_of(bad_timer, 'snail')['timer'] = {}
	Eco.ensure(bad_timer.ecosystem)
	check(not Eco.valid(bad_timer.ecosystem), 'ensure leaves a Dictionary timer for valid() to reject')
	var bad_timer_arr := _world()
	_bug_of(bad_timer_arr, 'wasp')['timer'] = []
	Eco.ensure(bad_timer_arr.ecosystem)
	check(not Eco.valid(bad_timer_arr.ecosystem), 'ensure leaves an Array timer for valid() to reject')

	# Bug 2: harvested earthworms stay harvested for the rest of the rain shower.
	var rain_world := _world()
	Wx.force_surprise(rain_world, 'sunshower')
	check(bool(rain_world.world_events.shower_on), 'sunshower starts rain')
	Eco.step(rain_world, 0.2, true)
	var worm := Eco.find_kind(rain_world.ecosystem, 'earthworm')
	check(not worm.is_empty() and bool(worm.alive) and String(worm.state) == 'emerge', 'earthworm emerges in rain')
	rain_world.p = Eco.pos_of(worm)
	check(Eco.act(rain_world, 'es_worm'), 'earthworm harvest succeeds')
	worm = _bug_of(rain_world, 'earthworm')
	check(not bool(worm.alive) and String(worm.state) == 'harvested', 'harvest marks the earthworm harvested')
	for i in 8:
		Eco.step(rain_world, 0.2, true)
	worm = _bug_of(rain_world, 'earthworm')
	check(not bool(worm.alive) and String(worm.state) == 'harvested', 'harvested earthworm stays harvested while rain continues')
	rain_world.p = Eco.pos_of(worm)
	check(not Eco.act(rain_world, 'es_worm'), 'harvested earthworm cannot be harvested again during the same rain')

	Eco.force_state(rain_world, 'earthworm', 'emerge')
	worm = _bug_of(rain_world, 'earthworm')
	check(bool(worm.alive) and String(worm.state) == 'emerge', 'force_state can still emerge an earthworm')

	rain_world.world_events.shower_on = false
	rain_world.world_events.weather = 'clear'
	rain_world.overcast = 0
	Eco.step(rain_world, 0.2, true)
	worm = _bug_of(rain_world, 'earthworm')
	check(not bool(worm.alive) and String(worm.state) == 'buried', 'earthworm buries after rain stops')

	Wx.force_surprise(rain_world, 'sunshower')
	Eco.step(rain_world, 0.2, true)
	worm = Eco.find_kind(rain_world.ecosystem, 'earthworm')
	check(not worm.is_empty() and bool(worm.alive) and String(worm.state) == 'emerge', 'earthworm emerges again on the next rain')

	# Harvested worms that were never force-emerged also bury, then re-emerge.
	var cycle := _world()
	Wx.force_surprise(cycle, 'sunshower')
	Eco.step(cycle, 0.2, true)
	worm = Eco.find_kind(cycle.ecosystem, 'earthworm')
	cycle.p = Eco.pos_of(worm)
	check(Eco.act(cycle, 'es_worm'), 'cycle harvest succeeds')
	cycle.world_events.shower_on = false
	cycle.world_events.weather = 'clear'
	cycle.overcast = 0
	Eco.step(cycle, 0.2, true)
	worm = _bug_of(cycle, 'earthworm')
	check(String(worm.state) == 'buried' and not bool(worm.alive), 'harvested earthworm becomes buried after rain')
	Wx.force_surprise(cycle, 'sunshower')
	Eco.step(cycle, 0.2, true)
	worm = Eco.find_kind(cycle.ecosystem, 'earthworm')
	check(not worm.is_empty() and bool(worm.alive) and String(worm.state) == 'emerge', 'buried earthworm emerges on the next rain')

	# Bug 3: mesh_of must keep every sub-mesh of compound props.
	for id in ['acorn', 'pinecone', 'mushroom_cluster']:
		var inst: Node3D = Models.instantiate(String(id))
		var expected := Models.triangle_count(inst)
		inst.free()
		var mesh: Mesh = Models.mesh_of(String(id))
		check(mesh != null, String(id) + ' mesh_of returns a mesh')
		if mesh == null:
			continue
		var got := _mesh_tris(mesh)
		check(got == expected and expected > 0, String(id) + ' combined mesh keeps every triangle (' + str(got) + '/' + str(expected) + ')')
		check(mesh.get_surface_count() > 0, String(id) + ' combined mesh has surfaces')
		var mats_ok := true
		for i in mesh.get_surface_count():
			if mesh.surface_get_material(i) == null:
				mats_ok = false
		check(mats_ok, String(id) + ' combined mesh has a material on every surface')

	print('TOTAL fails=', fails)
	quit(1 if fails > 0 else 0)
