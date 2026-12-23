extends RefCounted
# Flowing river stream math, stepping stones, and raft drift physics.
const CENTER_X := 116.0
const WATERFALL := Vector2(148.0, 0.0)
const RAFT_START := Vector2(84.0, 0.0)
const STONES: Array[Vector2] = [
	Vector2(98.0, 0.0),
	Vector2(106.0, -2.2),
	Vector2(114.0, 1.8),
	Vector2(124.0, -1.2),
	Vector2(134.0, 0.8),
]
const STONE_RADIUS := 2.4
static func channel_z(x: float) -> float:
	return sin((x - 77.0) * 0.08) * 6.5
static func half_width(rain: bool) -> float:
	return 11.5 if rain else 8.0
static func on_stone(q: Vector2) -> bool:
	for s: Vector2 in STONES:
		if q.distance_to(s) <= STONE_RADIUS:
			return true
	return false
static func in_water(q: Vector2, rain: bool) -> bool:
	if q.x < 77.0 or q.x > 155.0:
		return false
	if on_stone(q):
		return false
	return absf(q.y - channel_z(q.x)) <= half_width(rain)
static func flow_vec(q: Vector2, rain: bool) -> Vector2:
	if not in_water(q, rain):
		return Vector2.ZERO
	var speed := 3.8 if rain else 2.2
	var center_pull := (channel_z(q.x) - q.y) * 0.12
	return Vector2(speed, center_pull)
static func make() -> Dictionary:
	return {
		'raft_x': RAFT_START.x,
		'raft_z': RAFT_START.y,
		'riding': false,
		'wet_time': 0.0,
		'crossings': 0,
		'scoop': false,
	}
static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(['raft_x', 'raft_z', 'riding', 'wet_time', 'crossings']):
		return false
	if not d.riding is bool:
		return false
	if d.has('scoop') and not d.scoop is bool:
		return false
	if not d.crossings is int or d.crossings < 0 or d.crossings > 1 << 30:
		return false
	for k: String in ['raft_x', 'raft_z', 'wet_time']:
		if not d[k] is float or not is_finite(d[k]):
			return false
	if d.wet_time < 0.0 or d.raft_x < 75.0 or d.raft_x > 156.0:
		return false
	return true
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
static func _river_state(s: Variant) -> Dictionary:
	if s is Dictionary:
		if s.has('river') and s['river'] is Dictionary:
			return s['river']
		return s
	var r = s.get('river')
	if r is Dictionary:
		return r
	return make()
static func step(s: Variant, dt: float, live: bool) -> void:
	if not live or dt <= 0.0 or not is_finite(dt) or s == null:
		return
	var r := _river_state(s)
	var rain := false
	if s is Dictionary:
		rain = bool(s.get('rain_on', false))
	elif s.has_method('rain'):
		rain = bool(s.rain())
	else:
		rain = bool(_get_val(s, 'rain_on', false))
	var raft_pos := Vector2(float(r.raft_x), float(r.raft_z))
	# Gentle raft drift downstream when riding, reset past waterfall
	if bool(r.riding):
		var spd := 3.2 if rain else 2.0
		raft_pos.x += spd * dt
		raft_pos.y = lerpf(raft_pos.y, channel_z(raft_pos.x), minf(1.0, dt * 1.5))
		if raft_pos.x >= WATERFALL.x:
			raft_pos = RAFT_START
			r['riding'] = false
			r['crossings'] = int(r.crossings) + 1
			r['raft_x'] = raft_pos.x
			r['raft_z'] = raft_pos.y
			_set_val(s, 'p', Vector2(146.0, -9.0))
			return
		r['raft_x'] = raft_pos.x
		r['raft_z'] = raft_pos.y
		_set_val(s, 'p', raft_pos)
		return
	var p = _get_val(s, 'p', null)
	if not (p is Vector2):
		return
	if in_water(p, rain):
		r['wet_time'] = float(r.wet_time) + dt
		var push := flow_vec(p, rain) * dt
		var np: Vector2 = p + push
		np.x = clampf(np.x, 77.0, WATERFALL.x)
		_set_val(s, 'p', np)
	else:
		r['wet_time'] = maxf(0.0, float(r.wet_time) - dt * 0.5)
