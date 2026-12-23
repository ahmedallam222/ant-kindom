extends SceneTree
const W = preload('res://src/World.gd')
const E = preload('res://src/WorldEvents.gd')
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		print('PASS: ' + msg)
	else:
		failures += 1
		push_error('FAIL: ' + msg)
func _initialize() -> void:
	var d := E.make()
	check(E.valid(d), 'default WorldEvents state is valid')
	check(not E.valid({}), 'valid() rejects empty dict')

	var s := W.new()
	s.inside = false
	s.deep = false
	s.zone = 0
	s.challenge = 1
	s.hp = 100.0
	s.p = Vector2(0, 18)
	check(String(s.world_events.weather) == 'clear', 'weather starts clear')
	E.force_weather(s, 'overcast')
	check(String(s.world_events.weather) == 'overcast', 'weather can move to overcast')
	E.force_weather(s, 'rainstorm_flood')
	check(E.flooding(s), 'rainstorm raises floodwater')
	check(float(s.world_events.flood) >= 0.35, 'flood meter rises with the storm')

	s.p = E.POOL
	E.step(s, 0.2, true)
	check(bool(s.world_events.raft), 'entering floodwater forms a living ant raft')
	check(E.raft_on(s), 'raft flag is readable for walk and HUD')
	s.p = Vector2(0, 18)
	E.step(s, 0.2, true)
	check(not bool(s.world_events.raft), 'raft breaks apart on dry ground')

	E.force_weather(s, 'rainstorm_flood')
	s.p = Vector2(100.0, 0.0)
	E.step(s, 0.2, true)
	check(bool(s.world_events.raft), 'river floodwater also links the raft')

	s.director.phase = 'telegraph'
	s.director.event = 'hose_spray'
	s.director.x = 4.0
	s.director.z = 4.0
	s.director.radius = 4.0
	s.director.timer = 6.0
	s.p = Vector2(4.0, 4.0)
	E.force_weather(s, 'clear')
	E.step(s, 0.2, true)
	check(String(s.world_events.warn) == 'wx_hose', 'garden hose spray telegraphs a directional warning')

	s.director.phase = 'active'
	s.hp = 100.0
	s.ecology.wasp_x = 4.0
	s.ecology.wasp_z = 4.0
	var wasp_before := Vector2(float(s.ecology.wasp_x), float(s.ecology.wasp_z))
	E.step(s, 0.2, true)
	var wasp_after := Vector2(float(s.ecology.wasp_x), float(s.ecology.wasp_z))
	check(wasp_after.distance_to(wasp_before) > 0.2, 'active hose spray pushes nearby creatures')
	check(s.hp >= 1.0, 'hose spray never instant-kills')
	check(bool(s.world_events.cache), 'human event knocks loose a bonus cache')
	s.p = Vector2(float(s.world_events.cache_x), float(s.world_events.cache_z))
	check(E.action(s) == 'wx_cache', 'cache is interactable')
	var stocks := s.stocks
	check(E.collect_cache(s), 'cache can be collected')
	check(s.stocks == stocks + 2, 'cache grants bonus food')

	s.director.phase = 'telegraph'
	s.director.event = 'lawn_mower'
	s.director.x = s.p.x
	s.director.z = s.p.y
	E.step(s, 0.2, true)
	check(String(s.world_events.warn) == 'wx_mower', 'lawnmower telegraphs a rumble warning')
	check(float(s.world_events.rumble) > 0.0, 'lawnmower rumble cue is active')
	s.director.phase = 'active'
	s.hp = 80.0
	var stand := s.p
	E.step(s, 0.2, true)
	check(s.hp >= 1.0, 'lawnmower tremor never instant-kills')
	check(s.p == stand, 'standing still during a telegraphed tremor keeps position')

	s.world_events.weather = 'clear'
	s.world_events.weather_t = E.CLEAR_LEN
	E.step(s, 0.05, true)
	check(String(s.world_events.weather) == 'overcast', 'clear weather advances to overcast')
	s.world_events.weather_t = E.OVERCAST_LEN
	E.step(s, 0.05, true)
	check(String(s.world_events.weather) == 'rainstorm_flood', 'overcast advances to rainstorm flood')

	check(E.valid(s.world_events), 'WorldEvents valid after storm and human events')
	var blob := var_to_bytes(s.world_events)
	var copy: Variant = bytes_to_var(blob)
	check(copy is Dictionary and E.valid(copy), 'WorldEvents var_to_bytes round-trip')

	var legacy := W.new()
	legacy.restore({'schema': 3})
	check(legacy.world_events is Dictionary and E.valid(legacy.world_events), 'restore defaults world_events for legacy blobs')
	quit(1 if failures > 0 else 0)
