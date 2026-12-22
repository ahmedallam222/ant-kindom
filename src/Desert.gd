extends RefCounted
# Sun-baked desert biome with shade oases, sand drag, antlion traps, and night scorpion patrol.
const Night = preload('res://src/NightCycle.gd')
const OASIS := Vector2(38.0, 72.0)
const OASIS_RADIUS := 7.0
const TRAPS: Array[Vector2] = [
	Vector2(10.0, 56.0),
	Vector2(62.0, 64.0),
	Vector2(28.0, 88.0),
]
const TRAP_RADIUS := 6.5
const SHADES: Array[Vector3] = [
	Vector3(38.0, 72.0, 8.5),  # oasis palm canopy
	Vector3(-8.0, 52.0, 6.0),  # rock overhang
	Vector3(74.0, 48.0, 6.5),  # canyon wall shade
]
static func in_shade(q: Vector2) -> bool:
	for sh: Vector3 in SHADES:
		if q.distance_to(Vector2(sh.x, sh.y)) <= sh.z:
			return true
	return false
static func sand_drag(q: Vector2) -> float:
	if q.y < 29.5 or q.y > 110.0:
		return 1.0
	if q.distance_to(OASIS) <= OASIS_RADIUS:
		return 1.0
	return 0.78
static func trap_pull(q: Vector2) -> Vector2:
	for t: Vector2 in TRAPS:
		var d := t - q
		var dist := d.length()
		if dist > 0.05 and dist <= TRAP_RADIUS:
			var strength := (1.0 - dist / TRAP_RADIUS) * 2.4
			return d.normalized() * strength
	return Vector2.ZERO
static func make() -> Dictionary:
	return {
		'heat': 0.0,
		'scorpion_x': 38.0,
		'scorpion_z': 84.0,
		'scorpion_active': false,
		'oasis_visits': 0,
	}
static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(make().keys()):
		return false
	if not d.scorpion_active is bool:
		return false
	if not d.oasis_visits is int or d.oasis_visits < 0 or d.oasis_visits > 1 << 30:
		return false
	for k: String in ['heat', 'scorpion_x', 'scorpion_z']:
		if not d[k] is float or not is_finite(d[k]):
			return false
	if d.heat < 0.0 or d.heat > 100.0:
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
static func _desert_state(s: Variant) -> Dictionary:
	if s is Dictionary:
		if s.has('desert') and s['desert'] is Dictionary:
			return s['desert']
		return s
	var d = s.get('desert')
	if d is Dictionary:
		return d
	return make()
static func step(s: Variant, dt: float, live: bool) -> void:
	if not live or dt <= 0.0 or not is_finite(dt) or s == null:
		return
	var d := _desert_state(s)
	var challenge := clampi(int(_get_val(s, 'challenge', 0)), 0, 2)
	var secs := float(_get_val(s, 'seconds', 90.0))
	var ni := Night.info(secs, challenge)
	var p = _get_val(s, 'p', null)
	if not (p is Vector2):
		return
	var in_oasis: bool = (p as Vector2).distance_to(OASIS) <= OASIS_RADIUS
	# Scorpion patrol active during dusk/night when challenge > 0
	var night_patrol := challenge > 0 and String(ni.phase) in ['dusk', 'night']
	d['scorpion_active'] = night_patrol
	if night_patrol:
		d['scorpion_x'] = 38.0 + cos(secs * 0.18) * 18.0
		d['scorpion_z'] = 82.0 + sin(secs * 0.18) * 12.0
	if in_oasis:
		d['heat'] = maxf(0.0, float(d.heat) - dt * 12.0)
		var energy := float(_get_val(s, 'energy', -1.0))
		if energy >= 0.0:
			_set_val(s, 'energy', minf(100.0, energy + dt * 4.0))
		var hp := float(_get_val(s, 'hp', -1.0))
		if hp >= 0.0:
			_set_val(s, 'hp', minf(100.0, hp + dt * 2.0))
		return
	# Midday heat drain outside shade during day when challenge > 0
	if challenge > 0 and String(ni.phase) == 'day' and not in_shade(p):
		var rate := 0.5 if challenge == 1 else 1.1
		d['heat'] = minf(100.0, float(d.heat) + rate * 4.0 * dt)
		var energy := float(_get_val(s, 'energy', -1.0))
		if energy >= 0.0:
			_set_val(s, 'energy', maxf(10.0, energy - rate * dt))
	else:
		d['heat'] = maxf(0.0, float(d.heat) - dt * 2.0)
	# Antlion trap inward pull (only when challenge > 0)
	if challenge > 0:
		var pull := trap_pull(p)
		if pull != Vector2.ZERO:
			_set_val(s, 'p', p + pull * dt)
