extends RefCounted
# Weather cycle, flash-flood basins, living ant raft, and telegraphed human macro events.
const Biomes = preload('res://src/BiomeRegistry.gd')
const River = preload('res://src/River.gd')
const WEATHER := ['clear', 'overcast', 'rainstorm_flood']
const CLEAR_LEN := 90.0
const OVERCAST_LEN := 30.0
const FLOOD_LEN := 40.0
const POOL := Vector2(9.0, 9.0)
const RAIN_CAP := 48

static func make() -> Dictionary:
	return {
		'weather': 'clear',
		'weather_t': 0.0,
		'flood': 0.0,
		'raft': false,
		'raft_x': 0.0,
		'raft_z': 0.0,
		'rumble': 0.0,
		'hose_x': 1.0,
		'hose_z': 0.0,
		'mower_x': 0.0,
		'mower_z': 1.0,
		'cache': false,
		'cache_x': 0.0,
		'cache_z': 0.0,
		'warn': '',
		'cycle': 0,
	}

static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(make().keys()):
		return false
	if not d.weather is String or String(d.weather) not in WEATHER:
		return false
	if not d.raft is bool or not d.cache is bool:
		return false
	if not d.warn is String:
		return false
	if not d.cycle is int or int(d.cycle) < 0:
		return false
	for k: String in ['weather_t', 'flood', 'raft_x', 'raft_z', 'rumble', 'hose_x', 'hose_z', 'mower_x', 'mower_z', 'cache_x', 'cache_z']:
		if not d.get(k) is float or not is_finite(float(d[k])):
			return false
	if float(d.weather_t) < 0.0 or float(d.flood) < 0.0 or float(d.flood) > 1.05 or float(d.rumble) < 0.0:
		return false
	return true

static func ensure(d: Dictionary) -> void:
	var fresh := make()
	for k in fresh:
		if not d.has(k):
			d[k] = fresh[k]

static func _get_val(s: Variant, key: String, fallback: Variant) -> Variant:
	if s is Dictionary:
		return s[key] if s.has(key) else fallback
	var v = s.get(key)
	return v if v != null else fallback

static func _set_val(s: Variant, key: String, val: Variant) -> void:
	if s is Dictionary:
		s[key] = val
	else:
		s.set(key, val)

static func blob(s: Variant) -> Dictionary:
	var d = _get_val(s, 'world_events', null)
	if not d is Dictionary:
		d = make()
		_set_val(s, 'world_events', d)
	ensure(d)
	return d

static func _player(s: Variant) -> Vector2:
	var p = _get_val(s, 'p', Vector2.ZERO)
	return p if p is Vector2 else Vector2.ZERO

static func flooding(s: Variant) -> bool:
	var d := blob(s)
	return String(d.weather) == 'rainstorm_flood' and float(d.flood) >= 0.35

static func raft_on(s: Variant) -> bool:
	return bool(blob(s).raft)

static func in_basin(q: Vector2, flood: float) -> bool:
	if flood < 0.2:
		return false
	var reach := 2.6 + flood * 2.4
	if q.distance_squared_to(POOL) <= reach * reach:
		return true
	if River.in_water(q, true) and flood >= 0.35:
		return true
	var biome := Biomes.biome_at(q)
	if biome == 'marsh' and flood >= 0.45 and q.y > 40.0:
		return true
	if biome == 'river' and flood >= 0.4 and absf(q.y - River.channel_z(q.x)) <= River.half_width(true) + 1.5:
		return true
	return false

static func _say(s: Variant, key: String, sfx: String = 'water') -> void:
	if s is Object and s.has_method('say'):
		s.say(key, sfx)

static func _advance_weather(d: Dictionary) -> void:
	var w := String(d.weather)
	var limit := CLEAR_LEN if w == 'clear' else (OVERCAST_LEN if w == 'overcast' else FLOOD_LEN)
	if float(d.weather_t) < limit:
		return
	d['weather_t'] = 0.0
	if w == 'clear':
		d['weather'] = 'overcast'
	elif w == 'overcast':
		d['weather'] = 'rainstorm_flood'
	else:
		d['weather'] = 'clear'
		d['cycle'] = int(d.cycle) + 1
		d['flood'] = 0.0

static func _director(s: Variant) -> Dictionary:
	var d = _get_val(s, 'director', {})
	return d if d is Dictionary else {}

static func _link_raft(s: Variant, d: Dictionary) -> void:
	var p := _player(s)
	d['raft'] = true
	d['raft_x'] = p.x
	d['raft_z'] = p.y
	var workers = _get_val(s, 'workers', [])
	if workers is Array:
		var i := 0
		for w in workers:
			if not w is Dictionary or not w.get('at') is Vector2:
				continue
			var ang := float(i) * 0.9
			w['at'] = p + Vector2(cos(ang), sin(ang)) * 0.55
			w['squad'] = true
			i += 1
			if i >= 6:
				break
		_set_val(s, 'workers', workers)
	_say(s, 'wx_raft_on')

static func _break_raft(s: Variant, d: Dictionary) -> void:
	if not bool(d.raft):
		return
	d['raft'] = false
	_say(s, 'wx_raft_off', 'pop')

static func _human_cues(s: Variant, d: Dictionary, live: bool, dt: float) -> void:
	var dir := _director(s)
	var phase := String(dir.get('phase', 'idle'))
	var ev := String(dir.get('event', ''))
	d['rumble'] = maxf(0.0, float(d.rumble) - dt)
	d['warn'] = ''
	if phase not in ['telegraph', 'active']:
		return
	if ev not in ['hose_spray', 'lawn_mower', 'spray_cloud']:
		return
	var origin := Vector2(float(dir.get('x', 0.0)), float(dir.get('z', 0.0)))
	var p := _player(s)
	var away := origin.direction_to(p) if p.distance_squared_to(origin) > 0.0025 else Vector2.RIGHT
	if ev == 'hose_spray' or ev == 'spray_cloud':
		d['hose_x'] = away.x
		d['hose_z'] = away.y
		d['warn'] = 'wx_hose'
	else:
		d['mower_x'] = away.x
		d['mower_z'] = away.y
		d['rumble'] = 1.0 if phase == 'telegraph' else 0.7
		d['warn'] = 'wx_mower'
	if not live or phase != 'active':
		return
	var radius := float(dir.get('radius', 4.0))
	var reach := radius + 0.4
	if p.distance_squared_to(origin) <= reach * reach:
		# Push nearby creatures and knock a cache loose. Player damage stays with WorldDirector,
		# and a standing ant is never relocated so older garden walks keep their positions.
		var eco = _get_val(s, 'ecology', {})
		if eco is Dictionary:
			eco['wasp_x'] = float(eco.get('wasp_x', 0.0)) + away.x * 1.6
			eco['wasp_z'] = float(eco.get('wasp_z', -18.0)) + away.y * 1.6
			if eco.has('js_x'):
				eco['js_x'] = float(eco.js_x) + away.x * 0.8
				eco['js_z'] = float(eco.js_z) + away.y * 0.8
			_set_val(s, 'ecology', eco)
		if not bool(d.cache):
			d['cache'] = true
			d['cache_x'] = origin.x + away.x * 2.2
			d['cache_z'] = origin.y + away.y * 2.2
			_say(s, 'wx_cache', 'pop')

static func collect_cache(s: Variant) -> bool:
	var d := blob(s)
	if not bool(d.cache):
		return false
	var p := _player(s)
	if p.distance_squared_to(Vector2(float(d.cache_x), float(d.cache_z))) > 1.8 * 1.8:
		return false
	d['cache'] = false
	_set_val(s, 'world_events', d)
	_set_val(s, 'stocks', int(_get_val(s, 'stocks', 0)) + 2)
	return true

static func action(s: Variant) -> String:
	var d := blob(s)
	if bool(d.cache) and _player(s).distance_squared_to(Vector2(float(d.cache_x), float(d.cache_z))) <= 1.8 * 1.8:
		return 'wx_cache'
	return ''

static func step(s: Variant, dt: float, live: bool) -> void:
	if s == null or dt <= 0.0 or not is_finite(dt):
		return
	var d := blob(s)
	d['weather_t'] = float(d.weather_t) + dt
	_advance_weather(d)
	if String(d.weather) == 'rainstorm_flood':
		d['flood'] = minf(1.0, float(d.flood) + dt * 0.08)
	elif String(d.weather) == 'overcast':
		d['flood'] = minf(0.28, float(d.flood) + dt * 0.02)
	else:
		d['flood'] = maxf(0.0, float(d.flood) - dt * 0.12)
	_human_cues(s, d, live, dt)
	if live:
		var p := _player(s)
		var wet := in_basin(p, float(d.flood)) and String(d.weather) == 'rainstorm_flood'
		if wet and not bool(d.raft):
			_link_raft(s, d)
		elif bool(d.raft):
			d['raft_x'] = p.x
			d['raft_z'] = p.y
			if not wet:
				_break_raft(s, d)
	_set_val(s, 'world_events', d)

static func force_weather(s: Variant, weather: String) -> void:
	var d := blob(s)
	if weather not in WEATHER:
		return
	d['weather'] = weather
	d['weather_t'] = 0.0
	if weather == 'rainstorm_flood':
		d['flood'] = 0.7
	elif weather == 'overcast':
		d['flood'] = 0.2
	else:
		d['flood'] = 0.0
		d['raft'] = false
	_set_val(s, 'world_events', d)
