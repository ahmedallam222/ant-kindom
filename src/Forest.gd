extends RefCounted
# Mossy root forest biome with bioluminescent fungi, resin sites, and wolf spider night patrol.
const Night = preload('res://src/NightCycle.gd')
const LOG_BRIDGE := Vector2(-24.0, -64.0)
const FUNGI_SITES: Array[Vector2] = [
	Vector2(-58.0, -56.0),
	Vector2(-12.0, -78.0),
	Vector2(28.0, -62.0),
]
const RESIN_SITES: Array[Vector2] = [
	Vector2(-44.0, -82.0),
	Vector2(18.0, -48.0),
]
static func glow_active(seconds: float, challenge: int) -> bool:
	var ni := Night.info(seconds, challenge)
	return String(ni.phase) in ['dusk', 'night'] or bool(ni.night_bloom)
static func make() -> Dictionary:
	return {
		'spider_x': -24.0,
		'spider_z': -68.0,
		'spider_active': false,
		'glow_seen': 0,
		'resin_found': 0,
	}
static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(make().keys()):
		return false
	if not d.spider_active is bool:
		return false
	if not d.glow_seen is int or d.glow_seen < 0 or d.glow_seen > 1 << 30:
		return false
	if not d.resin_found is int or d.resin_found < 0 or d.resin_found > 1 << 30:
		return false
	for k: String in ['spider_x', 'spider_z']:
		if not d[k] is float or not is_finite(d[k]):
			return false
	return true
static func _get_val(s: Variant, key: String, fallback: Variant) -> Variant:
	if s is Dictionary:
		return s[key] if s.has(key) else fallback
	var v = s.get(key)
	return v if v != null else fallback
static func _forest_state(s: Variant) -> Dictionary:
	if s is Dictionary:
		if s.has('forest') and s['forest'] is Dictionary:
			return s['forest']
		return s
	var f = s.get('forest')
	if f is Dictionary:
		return f
	return make()
static func step(s: Variant, dt: float, live: bool) -> void:
	if not live or dt <= 0.0 or not is_finite(dt) or s == null:
		return
	var f := _forest_state(s)
	var challenge := clampi(int(_get_val(s, 'challenge', 0)), 0, 2)
	var secs := float(_get_val(s, 'seconds', 90.0))
	var glow := glow_active(secs, challenge)
	var patrol := challenge > 0 and glow
	f['spider_active'] = patrol
	if patrol:
		f['spider_x'] = -24.0 + sin(secs * 0.16) * 22.0
		f['spider_z'] = -68.0 + cos(secs * 0.16) * 14.0
	var p = _get_val(s, 'p', null)
	if not (p is Vector2):
		return
	if glow:
		for site: Vector2 in FUNGI_SITES:
			if p.distance_to(site) <= 4.0:
				f['glow_seen'] = int(f.glow_seen) + 1
				break
	for rsite: Vector2 in RESIN_SITES:
		if p.distance_to(rsite) <= 3.5:
			f['resin_found'] = int(f.resin_found) + 1
			break
