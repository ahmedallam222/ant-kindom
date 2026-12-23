extends RefCounted
# Macro verticality: climbable trunk, leaf bridge, elevated perch, surface-cave mouth.
const Biomes = preload('res://src/BiomeRegistry.gd')
const Depths = preload('res://src/Depths.gd')
const TRUNK := Vector2(-70.0, -50.0)
const TRUNK_TOP := 5.4
const BRIDGE_A := Vector2(108.0, 16.0)
const BRIDGE_B := Vector2(108.0, -16.0)
const BRIDGE_HALF := 2.15
const BRIDGE_RISE := 1.35
const PERCH := Vector2(-155.0, -50.0)
const PERCH_RISE := 2.4
const TUNNEL := Vector2(-20.0, -46.0)
const CAVE_MOUTH := Vector2(-23.2, 8.4) # Away from Depths.SHELL / WEST so older cave verbs stay intact.
const REACH := 2.4

static func make() -> Dictionary:
	return {
		'climb': false,
		't': 0.0,
		'perch_taken': false,
		'tunnel_open': true,
		'bridge_cross': 0,
		'cave_link': false,
	}

static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(make().keys()):
		return false
	if not d.climb is bool or not d.perch_taken is bool or not d.tunnel_open is bool:
		return false
	if d.has('cave_link') and not d.cave_link is bool:
		return false
	if not d.t is float or not is_finite(d.t) or d.t < 0.0 or d.t > 1.0:
		return false
	if not d.bridge_cross is int or d.bridge_cross < 0:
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

static func _blob(s: Variant) -> Dictionary:
	var d = _get_val(s, 'vertical', null)
	if not d is Dictionary:
		d = make()
		_set_val(s, 'vertical', d)
	ensure(d)
	return d

static func _outdoors(s: Variant) -> bool:
	if s == null:
		return false
	if int(_get_val(s, 'zone', 0)) != 0:
		return false
	if bool(_get_val(s, 'inside', false)) or bool(_get_val(s, 'deep', false)):
		return false
	return _get_val(s, 'p', null) is Vector2

static func climb_on(s: Variant) -> bool:
	return bool(_blob(s).get('climb', false))

static func climb_y(s: Variant) -> float:
	var d := _blob(s)
	var ground := 0.0
	if s is Object and s.has_method('height'):
		ground = float(s.height(TRUNK))
	elif Biomes.in_expanded(TRUNK):
		ground = Biomes.height(TRUNK)
	return ground + float(d.t) * TRUNK_TOP

static func _seg_dist(q: Vector2, a: Vector2, b: Vector2) -> float:
	return q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b))

static func on_bridge(q: Vector2) -> bool:
	return _seg_dist(q, BRIDGE_A, BRIDGE_B) <= BRIDGE_HALF

static func bridge_height(q: Vector2) -> float:
	if not on_bridge(q):
		return NAN
	var closest := Geometry2D.get_closest_point_to_segment(q, BRIDGE_A, BRIDGE_B)
	var span := BRIDGE_A.distance_to(BRIDGE_B)
	var along := BRIDGE_A.distance_to(closest) / maxf(span, 0.001)
	var ramp := smoothstep(0.0, 0.18, along) * smoothstep(0.0, 0.18, 1.0 - along)
	var base := Biomes.height(q) if Biomes.in_expanded(q) else 0.0
	return base + BRIDGE_RISE * ramp

static func perch_height(q: Vector2) -> float:
	var d := q.distance_to(PERCH)
	if d > 3.2:
		return NAN
	var base := Biomes.height(q) if Biomes.in_expanded(q) else 0.0
	return base + PERCH_RISE * (1.0 - smoothstep(1.4, 3.2, d))

static func walk_height(q: Vector2) -> float:
	var h := NAN
	var bh := bridge_height(q)
	if not is_nan(bh):
		h = bh
	var ph := perch_height(q)
	if not is_nan(ph):
		h = ph if is_nan(h) else maxf(h, ph)
	return h

static func surface_at(q: Vector2) -> float:
	return walk_height(q)

static func climb_move(s: Variant, dt: float, input: Vector2) -> void:
	var d := _blob(s)
	if not bool(d.climb):
		return
	var up := -input.y
	var climb_k := 1.0
	if s is Object:
		var mut = s.get('mutations')
		if mut is Dictionary:
			climb_k = 1.0 + 0.24 * float(mut.get('claws', 0))
	d.t = clampf(float(d.t) + up * dt * 0.42 * climb_k, 0.0, 1.0)
	_set_val(s, 'p', TRUNK)
	_set_val(s, 'velocity', Vector2.ZERO)
	_set_val(s, 'vertical', d)
	if d.t >= 0.98 and s is Object and s.has_method('fact'):
		s.fact('vt_canopy')

static func action(s: Variant) -> String:
	var d := _blob(s)
	if bool(_get_val(s, 'deep', false)) and int(_get_val(s, 'zone', 0)) == 0:
		var p: Vector2 = _get_val(s, 'p', Vector2.ZERO)
		if bool(d.get('cave_link', false)) and p.distance_to(CAVE_MOUTH) <= 2.3:
			return 'vt_up'
		return ''
	if not _outdoors(s):
		return ''
	if bool(d.climb):
		if float(d.t) >= 0.92 and not bool(d.perch_taken) and String(_get_val(s, 'cargo', '')) == '':
			return 'vt_cache'
		if float(d.t) <= 0.08:
			return 'vt_off'
		return 'vt_leave'
	var p2: Vector2 = _get_val(s, 'p', Vector2.ZERO)
	if p2.distance_to(TRUNK) <= REACH:
		return 'vt_climb'
	if p2.distance_to(TUNNEL) <= REACH:
		return 'vt_down'
	if p2.distance_to(PERCH) <= 2.2 and String(_get_val(s, 'cargo', '')) == '' and not bool(d.perch_taken):
		return 'vt_perch'
	return ''

static func act(s: Variant, key: String) -> bool:
	var d := _blob(s)
	match key:
		'vt_climb':
			if not _outdoors(s):
				return false
			d.climb = true
			d.t = 0.05
			_set_val(s, 'p', TRUNK)
			_set_val(s, 'vertical', d)
			if s is Object and s.has_method('say'):
				s.say('vt_climb_on', 'pop')
			_set_val(s, 'dirty', true)
			return true
		'vt_leave', 'vt_off':
			d.climb = false
			d.t = 0.0
			_set_val(s, 'p', TRUNK + Vector2(1.1, 0.4))
			_set_val(s, 'vertical', d)
			if s is Object and s.has_method('say'):
				s.say('vt_down_ok', 'pop')
			_set_val(s, 'dirty', true)
			return true
		'vt_cache':
			if not bool(d.climb) or bool(d.perch_taken) or String(_get_val(s, 'cargo', '')) != '':
				return false
			d.perch_taken = true
			_set_val(s, 'cargo', 'pearl')
			_set_val(s, 'vertical', d)
			if s is Object and s.has_method('say'):
				s.say('vt_cache_got', 'chime')
			_set_val(s, 'dirty', true)
			return true
		'vt_perch':
			if bool(d.perch_taken) or String(_get_val(s, 'cargo', '')) != '':
				return false
			d.perch_taken = true
			_set_val(s, 'cargo', 'seed')
			_set_val(s, 'vertical', d)
			if s is Object and s.has_method('fact'):
				s.fact('vt_perch_seen')
			if s is Object and s.has_method('say'):
				s.say('vt_perch_got', 'pop')
			_set_val(s, 'dirty', true)
			return true
		'vt_down':
			if not _outdoors(s):
				return false
			d.cave_link = true
			_set_val(s, 'vertical', d)
			_set_val(s, 'deep', true)
			_set_val(s, 'inside', false)
			_set_val(s, 'p', CAVE_MOUTH)
			_set_val(s, 'velocity', Vector2.ZERO)
			if s is Object and s.has_method('say'):
				s.say('vt_under', 'echo_sfx')
			if s is Object and s.has_method('fact'):
				s.fact('vt_tunnel')
			_set_val(s, 'dirty', true)
			return true
		'vt_up':
			if not bool(_get_val(s, 'deep', false)):
				return false
			d.cave_link = false
			_set_val(s, 'vertical', d)
			_set_val(s, 'deep', false)
			_set_val(s, 'inside', false)
			_set_val(s, 'p', TUNNEL + Vector2(0.0, 1.6))
			_set_val(s, 'velocity', Vector2.ZERO)
			if s is Object and s.has_method('say'):
				s.say('vt_surface', 'pop')
			_set_val(s, 'dirty', true)
			return true
	return false

static func step(s: Variant, dt: float, live: bool) -> void:
	if s == null or dt <= 0.0:
		return
	var d := _blob(s)
	if not bool(_get_val(s, 'deep', false)):
		d.cave_link = false
	if live and _outdoors(s) and not bool(d.climb):
		var p: Vector2 = _get_val(s, 'p', Vector2.ZERO)
		if on_bridge(p):
			d.bridge_cross = int(d.bridge_cross) + 1
		if p.distance_to(TRUNK) <= 4.0 and s is Object and s.has_method('fact'):
			s.fact('vt_trunk')
		if p.distance_to(TUNNEL) <= 4.5 and s is Object and s.has_method('fact'):
			s.fact('vt_mouth')
		if on_bridge(p) and s is Object and s.has_method('fact'):
			s.fact('vt_bridge')
	_set_val(s, 'vertical', d)
