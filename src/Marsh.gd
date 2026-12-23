extends RefCounted
# Misty marsh biome east-south: x in [115, 165], y in [29.5, 95].
const GAS_VENTS: Array[Vector2] = [
	Vector2(128.0, 48.0),
	Vector2(146.0, 62.0),
	Vector2(134.0, 78.0),
]
const PITCHERS: Array[Vector2] = [
	Vector2(124.0, 68.0),
	Vector2(152.0, 44.0),
]
const ISLANDS: Array[Vector2] = [
	Vector2(122.0, 40.0),
	Vector2(140.0, 56.0),
	Vector2(150.0, 80.0),
]
const ISLAND_RADIUS := 5.5
const VENT_RADIUS := 5.0
const PITCHER_RADIUS := 3.5
static func _on_island(q: Vector2) -> bool:
	for isl: Vector2 in ISLANDS:
		if q.distance_to(isl) <= ISLAND_RADIUS:
			return true
	return false
static func mud_drag(q: Vector2) -> float:
	if q.x < 115.0 or q.x > 165.0 or q.y < 29.5 or q.y > 95.0:
		return 1.0
	if _on_island(q):
		return 1.0
	return 0.72
static func gas_active(seconds: float) -> bool:
	return fposmod(maxf(0.0, seconds), 18.0) >= 12.0
static func make() -> Dictionary:
	return {
		'gas_on': false,
		'fireflies_seen': 0,
		'pitcher_hits': 0,
		'firefly': 0,
		'firefly_at': -100.0,
		'herb_at': -100.0,
	}
static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(['gas_on', 'fireflies_seen', 'pitcher_hits']):
		return false
	if not d.gas_on is bool:
		return false
	if not d.fireflies_seen is int or d.fireflies_seen < 0 or d.fireflies_seen > 1 << 30:
		return false
	if not d.pitcher_hits is int or d.pitcher_hits < 0 or d.pitcher_hits > 1 << 30:
		return false
	if d.has('firefly') and (not d.firefly is int or d.firefly < 0 or d.firefly > 1 << 30):
		return false
	if d.has('firefly_at') and (not d.firefly_at is float or not is_finite(d.firefly_at)):
		return false
	if d.has('herb_at') and (not d.herb_at is float or not is_finite(d.herb_at)):
		return false
	if d.has('_on_isl') and not d._on_isl is bool:
		return false
	if d.has('_pitcher_at') and (not d._pitcher_at is float or not is_finite(d._pitcher_at)):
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
static func _marsh_state(s: Variant) -> Dictionary:
	if s is Dictionary:
		if s.has('marsh') and s['marsh'] is Dictionary:
			return s['marsh']
		return s
	var m = s.get('marsh')
	if m is Dictionary:
		return m
	return make()
static func step(s: Variant, dt: float, live: bool) -> void:
	if not live or dt <= 0.0 or not is_finite(dt) or s == null:
		return
	var m := _marsh_state(s)
	var secs := float(_get_val(s, 'seconds', 0.0))
	var challenge := clampi(int(_get_val(s, 'challenge', 0)), 0, 2)
	var g := gas_active(secs)
	m['gas_on'] = g
	var p = _get_val(s, 'p', null)
	if not (p is Vector2):
		return
	var pv: Vector2 = p
	if _on_island(pv):
		if not bool(m.get('_on_isl', false)):
			m['fireflies_seen'] = int(m.fireflies_seen) + 1
		m['_on_isl'] = true
	else:
		m.erase('_on_isl')
	if challenge <= 0:
		return
	if g:
		for vent: Vector2 in GAS_VENTS:
			if pv.distance_to(vent) <= VENT_RADIUS:
				var e := float(_get_val(s, 'energy', -1.0))
				if e >= 0.0:
					_set_val(s, 'energy', maxf(10.0, e - (1.2 if challenge == 1 else 2.2) * dt))
				break
	var in_pit := false
	for pit: Vector2 in PITCHERS:
		if pv.distance_to(pit) <= PITCHER_RADIUS:
			in_pit = true
			var hp := float(_get_val(s, 'hp', -1.0))
			if hp >= 0.0:
				_set_val(s, 'hp', maxf(1.0, hp - (2.0 if challenge == 1 else 4.0) * dt))
			if secs >= float(m.get('_pitcher_at', -100.0)) + 1.0:
				m['pitcher_hits'] = int(m.pitcher_hits) + 1
				m['_pitcher_at'] = secs
			break
	if not in_pit:
		m.erase('_pitcher_at')
