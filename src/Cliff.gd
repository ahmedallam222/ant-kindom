extends RefCounted
# Agate rock cliff north-west: x in [-165, -115], y in [-95, -29.5].
const LOOKOUT := Vector2(-142.0, -68.0)
const AMBER_SITES: Array[Vector2] = [
	Vector2(-128.0, -48.0),
	Vector2(-152.0, -76.0),
]
static func wind_gust(seconds: float) -> float:
	var wave := 0.5 + 0.5 * sin(maxf(0.0, seconds) * 0.45)
	return clampf((wave - 0.35) / 0.65, 0.0, 1.0)
static func make() -> Dictionary:
	return {
		'wind': 0.0,
		'lookout_seen': false,
		'amber_found': 0,
		'vista': false,
		'amber_at': -100.0,
	}
static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(['wind', 'lookout_seen', 'amber_found']):
		return false
	if not d.lookout_seen is bool:
		return false
	if d.has('vista') and not d.vista is bool:
		return false
	if d.has('amber_at') and (not d.amber_at is float or not is_finite(d.amber_at)):
		return false
	if d.has('_at_amber') and not d._at_amber is bool:
		return false
	if not d.amber_found is int or d.amber_found < 0 or d.amber_found > 1 << 30:
		return false
	if not d.wind is float or not is_finite(d.wind) or d.wind < 0.0 or d.wind > 1.0:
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
static func _cliff_state(s: Variant) -> Dictionary:
	if s is Dictionary:
		if s.has('cliff') and s['cliff'] is Dictionary:
			return s['cliff']
		return s
	var c = s.get('cliff')
	if c is Dictionary:
		return c
	return make()
static func step(s: Variant, dt: float, live: bool) -> void:
	if not live or dt <= 0.0 or not is_finite(dt) or s == null:
		return
	var c := _cliff_state(s)
	var secs := float(_get_val(s, 'seconds', 0.0))
	var challenge := clampi(int(_get_val(s, 'challenge', 0)), 0, 2)
	var w := wind_gust(secs)
	c['wind'] = w
	var p = _get_val(s, 'p', null)
	if not (p is Vector2):
		return
	var pv: Vector2 = p
	if pv.distance_to(LOOKOUT) <= 5.0:
		c['lookout_seen'] = true
	var in_amber := false
	for site: Vector2 in AMBER_SITES:
		if pv.distance_to(site) <= 4.0:
			in_amber = true
			break
	if in_amber:
		if not bool(c.get('_at_amber', false)):
			c['amber_found'] = int(c.amber_found) + 1
		c['_at_amber'] = true
	else:
		c.erase('_at_amber')
	if challenge > 0 and w > 0.65:
		var e := float(_get_val(s, 'energy', -1.0))
		if e >= 0.0:
			_set_val(s, 'energy', maxf(10.0, e - (0.6 if challenge == 1 else 1.2) * w * dt))
