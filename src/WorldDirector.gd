extends RefCounted
# Surprise event director with fair telegraphs (5-10s warning) and human interventions.
const PHASES := ['idle', 'telegraph', 'active', 'cooldown']
const EVENTS := ['giant_step', 'hose_spray', 'picnic_drop', 'lawn_mower', 'spray_cloud']
const MIN_TELEGRAPH := 5.0
const MAX_TELEGRAPH := 10.0
static func make() -> Dictionary:
	return {
		'phase': 'idle',
		'event': '',
		'timer': 24.0,
		'telegraph_len': 0.0,
		'active_len': 0.0,
		'x': 0.0,
		'z': 0.0,
		'radius': 0.0,
		'count': 0,
		'hit': false,
	}
static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(make().keys()):
		return false
	if not d.phase is String or d.phase not in PHASES:
		return false
	if not d.event is String or (d.event != '' and d.event not in EVENTS):
		return false
	if not d.count is int or d.count < 0 or d.count > 1 << 30:
		return false
	if not d.hit is bool:
		return false
	for k: String in ['timer', 'telegraph_len', 'active_len', 'x', 'z', 'radius']:
		if not d[k] is float or not is_finite(d[k]):
			return false
	if d.timer < 0.0 or d.telegraph_len < 0.0 or d.active_len < 0.0 or d.radius < 0.0:
		return false
	if d.phase in ['telegraph', 'active'] and d.event == '':
		return false
	if d.phase == 'telegraph' and (d.telegraph_len < MIN_TELEGRAPH or d.telegraph_len > MAX_TELEGRAPH):
		return false
	return true
static func _get_val(s: Variant, key: String, fallback: Variant) -> Variant:
	if s == null:
		return fallback
	if s is Dictionary:
		return s[key] if s.has(key) else fallback
	var v = s.get(key)
	return v if v != null else fallback
static func _set_val(s: Variant, key: String, val: Variant) -> void:
	if s == null:
		return
	if s is Dictionary:
		s[key] = val
	else:
		s.set(key, val)
static func _is_outdoors(s: Variant) -> bool:
	var zone = _get_val(s, 'zone', null)
	if zone != null and int(zone) != 0:
		return false
	var place = _get_val(s, 'place', null)
	if place != null:
		return String(place) == 'surface'
	var ind = _get_val(s, 'indoors', null)
	if ind != null:
		return not bool(ind)
	return true
static func _director(s: Variant) -> Dictionary:
	if s is Dictionary:
		if s.has('director') and s['director'] is Dictionary:
			return s['director']
		return s
	var d = s.get('director')
	if d is Dictionary:
		return d
	return make()
static func _schedule_next(d: Dictionary, challenge: int) -> void:
	d['phase'] = 'idle'
	d['event'] = ''
	d['hit'] = false
	d['radius'] = 0.0
	if challenge <= 0:
		d['timer'] = 45.0
	elif challenge == 1:
		d['timer'] = 24.0
	else:
		d['timer'] = 14.0
static func _pick_event(d: Dictionary, s: Variant, challenge: int) -> void:
	var idx := int(d.count) % EVENTS.size()
	var ev: String = EVENTS[idx]
	var tg := 8.0 if challenge <= 0 else (6.5 if challenge == 1 else 5.5)
	if ev in ['lawn_mower', 'spray_cloud']:
		tg = 10.0 if challenge <= 0 else (8.5 if challenge == 1 else 7.0)
	var act := 2.0 if ev == 'giant_step' else (3.5 if ev in ['hose_spray', 'lawn_mower'] else 4.0)
	var rad := 3.2 if ev == 'giant_step' else (4.0 if ev == 'hose_spray' else (4.5 if ev == 'lawn_mower' else (5.0 if ev == 'spray_cloud' else 2.5)))
	var px := 0.0
	var pz := 0.0
	var p = _get_val(s, 'p', null)
	if p is Vector2:
		px = p.x
		pz = p.y
	d['phase'] = 'telegraph'
	d['event'] = ev
	d['telegraph_len'] = tg
	d['active_len'] = act
	d['timer'] = tg
	d['x'] = px
	d['z'] = pz
	d['radius'] = rad
	d['hit'] = false
	d['count'] = int(d.count) + 1
static func step(s: Variant, dt: float, live: bool) -> void:
	if dt <= 0.0 or not is_finite(dt) or s == null:
		return
	var d := _director(s)
	var challenge := clampi(int(_get_val(s, 'challenge', 0)), 0, 2)
	var outdoors := _is_outdoors(s)
	# Never progress hazards or harm player when not live or indoors.
	if not live or not outdoors:
		return
	d['timer'] = maxf(0.0, float(d.get('timer', 0.0)) - dt)
	match String(d.get('phase', 'idle')):
		'idle':
			if float(d.timer) <= 0.0:
				_pick_event(d, s, challenge)
		'telegraph':
			if float(d.timer) <= 0.0:
				d['phase'] = 'active'
				d['timer'] = float(d.active_len)
		'active':
			if not bool(d.hit) and challenge > 0 and String(d.event) in ['giant_step', 'hose_spray', 'lawn_mower', 'spray_cloud']:
				var vel = _get_val(s, 'velocity', null)
				var moving := true
				if vel is Vector2 and vel == Vector2.ZERO:
					moving = false
				var p = _get_val(s, 'p', null)
				if moving and p is Vector2 and p.distance_to(Vector2(float(d.x), float(d.z))) <= float(d.radius):
					d['hit'] = true
					var hp := float(_get_val(s, 'hp', -1.0))
					if hp >= 0.0:
						var dmg := 6.0 if challenge == 1 else 12.0
						_set_val(s, 'hp', maxf(1.0, hp - dmg))
			if float(d.timer) <= 0.0:
				d['phase'] = 'cooldown'
				d['timer'] = 10.0 if challenge == 2 else 14.0
		'cooldown':
			if float(d.timer) <= 0.0:
				_schedule_next(d, challenge)
