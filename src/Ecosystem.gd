extends RefCounted
# Ambient open-world creatures that keep living when the player only watches:
# pill bugs curl, snails retract, ladybugs patrol aphids, caterpillars crawl,
# spiders stalk small prey, wasps contest sweets, earthworms surface in rain.
const AphidHerd = preload('res://src/AphidHerd.gd')
const Mut = preload('res://src/Mutations.gd')
const Night = preload('res://src/NightCycle.gd')
const Wx = preload('res://src/WorldEvents.gd')
const KINDS := ['ladybug', 'snail', 'pill_bug', 'caterpillar', 'jumping_spider', 'wasp', 'earthworm', 'firefly']
const HOMES := {
	'ladybug': [Vector2(-8.0, 6.5), Vector2(-40.0, -70.0), Vector2(132.0, 52.0)],
	'snail': [Vector2(-6.0, 12.0), Vector2(18.0, 8.0), Vector2(136.0, 58.0), Vector2(-22.0, -48.0)],
	'pill_bug': [Vector2(4.0, -8.0), Vector2(-18.0, -54.0), Vector2(148.0, 52.0), Vector2(22.0, 48.0)],
	'caterpillar': [Vector2(-14.0, 4.0), Vector2(-36.0, -62.0), Vector2(122.0, 70.0)],
	'jumping_spider': [Vector2(-48.0, -40.0), Vector2(128.0, 46.0)],
	'wasp': [Vector2(0.0, -18.0), Vector2(-12.0, 78.0), Vector2(17.0, -6.0)],
	'earthworm': [Vector2(2.0, 10.0), Vector2(9.0, 9.0), Vector2(86.0, 6.0), Vector2(130.0, 50.0), Vector2(-10.0, 70.0)],
	'firefly': [Vector2(-20.0, -50.0), Vector2(122.0, 40.0), Vector2(-58.0, -56.0)],
}

static func _bug(kind: String, home: Vector2, i: int) -> Dictionary:
	return {
		'id': kind + '_' + str(i),
		'kind': kind,
		'x': home.x,
		'z': home.y,
		'hx': home.x,
		'hz': home.y,
		'state': 'idle',
		'timer': 0.0,
		'hp': 8.0 if kind != 'earthworm' else 4.0,
		'yaw': 0.0,
		'loot': false,
		'alive': true,
	}

static func make() -> Dictionary:
	var bugs: Array = []
	for kind: String in KINDS:
		var homes: Array = HOMES[kind]
		for i in homes.size():
			bugs.append(_bug(kind, homes[i], i))
	return {
		'bugs': bugs,
		'harvested': 0,
		'trails': 0,
		'observed': 0,
	}

static func _bug_ok(b: Variant) -> bool:
	if not b is Dictionary:
		return false
	if not b.get('kind') is String or String(b.kind) not in KINDS:
		return false
	if not b.get('state') is String or not b.get('id') is String:
		return false
	if not b.get('loot') is bool or not b.get('alive') is bool:
		return false
	for k: String in ['x', 'z', 'hx', 'hz', 'timer', 'hp', 'yaw']:
		if not b.get(k) is float or not is_finite(float(b[k])):
			return false
	if float(b.timer) < 0.0 or float(b.hp) < 0.0:
		return false
	return true

static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(make().keys()):
		return false
	if not d.bugs is Array or d.bugs.is_empty():
		return false
	if not d.harvested is int or int(d.harvested) < 0:
		return false
	if not d.trails is int or int(d.trails) < 0:
		return false
	if not d.observed is int or int(d.observed) < 0:
		return false
	for b in d.bugs:
		if not _bug_ok(b):
			return false
	return true

static func ensure(d: Dictionary) -> void:
	var fresh := make()
	if not d.get('bugs') is Array or d.bugs.is_empty():
		d['bugs'] = fresh.bugs.duplicate(true)
	for k: String in ['harvested', 'trails', 'observed']:
		if not d.has(k) or not d[k] is int:
			d[k] = fresh[k]
	for i in d.bugs.size():
		if not d.bugs[i] is Dictionary:
			d.bugs[i] = fresh.bugs[mini(i, fresh.bugs.size() - 1)].duplicate(true)
			continue
		var src: Dictionary = fresh.bugs[mini(i, fresh.bugs.size() - 1)]
		for k in src:
			if not d.bugs[i].has(k):
				d.bugs[i][k] = src[k]
		var hp_val = d.bugs[i].get('hp')
		if (hp_val is float or hp_val is int) and float(hp_val) < 0.0:
			d.bugs[i]['hp'] = 0.0
		var timer_val = d.bugs[i].get('timer')
		if (timer_val is float or timer_val is int) and float(timer_val) < 0.0:
			d.bugs[i]['timer'] = 0.0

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
	var d = _get_val(s, 'ecosystem', null)
	if not d is Dictionary:
		d = make()
		_set_val(s, 'ecosystem', d)
	ensure(d)
	return d

static func _player(s: Variant) -> Vector2:
	var p = _get_val(s, 'p', Vector2.ZERO)
	return p if p is Vector2 else Vector2.ZERO

static func _say(s: Variant, key: String, sfx: String = 'pop') -> void:
	if s is Object and s.has_method('say'):
		s.say(key, sfx)

static func _hurt(s: Variant, dmg: float) -> void:
	var floor_hp := 1.0
	if s is Object and s.has_method('hp_floor'):
		floor_hp = float(s.hp_floor())
	_set_val(s, 'hp', maxf(floor_hp, float(_get_val(s, 'hp', 100.0)) - dmg))

static func _raining(s: Variant) -> bool:
	var wx = _get_val(s, 'world_events', {})
	if wx is Dictionary and (bool(wx.get('shower_on', false)) or String(wx.get('weather', '')) in ['overcast', 'rainstorm_flood']):
		return true
	if s is Object and s.has_method('rain'):
		return bool(s.rain())
	return false

static func _night(s: Variant) -> bool:
	var secs := float(_get_val(s, 'seconds', 0.0))
	var ch := int(_get_val(s, 'challenge', 1))
	return String(Night.info(secs, ch).get('phase', 'day')) in ['dusk', 'night']

static func _herd_near(s: Variant, q: Vector2) -> Vector2:
	var eco = _get_val(s, 'ecology', {})
	var best := AphidHerd.SITES[0]
	var best_d := 1.0e9
	if eco is Dictionary and eco.get('herds') is Array:
		for h in eco.herds:
			if not h is Dictionary:
				continue
			var hq := Vector2(float(h.get('x', 0.0)), float(h.get('z', 0.0)))
			var d := q.distance_squared_to(hq)
			if d < best_d:
				best_d = d
				best = hq
	return best

static func _picnic(s: Variant) -> Vector2:
	var wx = _get_val(s, 'world_events', {})
	if wx is Dictionary and bool(wx.get('picnic_on', false)):
		return Vector2(float(wx.get('picnic_x', 0.0)), float(wx.get('picnic_z', 0.0)))
	return Vector2(INF, INF)

static func pos_of(b: Dictionary) -> Vector2:
	return Vector2(float(b.get('x', 0.0)), float(b.get('z', 0.0)))

static func find_kind(d: Dictionary, kind: String) -> Dictionary:
	for b in d.get('bugs', []):
		if b is Dictionary and String(b.kind) == kind and bool(b.get('alive', true)):
			return b
	return {}

static func nearest(s: Variant, kind: String = '') -> Dictionary:
	var d := blob(s)
	var p := _player(s)
	var best := {}
	var best_d := 1.0e9
	for b in d.bugs:
		if not b is Dictionary or not bool(b.get('alive', true)):
			continue
		if kind != '' and String(b.kind) != kind:
			continue
		var dist := p.distance_squared_to(pos_of(b))
		if dist < best_d:
			best_d = dist
			best = b
	return best

static func _move(b: Dictionary, dest: Vector2, dt: float, speed: float) -> void:
	var here := pos_of(b)
	var nxt := here.move_toward(dest, dt * speed)
	b['x'] = nxt.x
	b['z'] = nxt.y
	if nxt.distance_squared_to(here) > 0.00001:
		b['yaw'] = atan2(nxt.x - here.x, nxt.y - here.y)

static func _orbit(b: Dictionary, center: Vector2, secs: float, radius: float, speed: float) -> void:
	var a := secs * speed + float(b.hx) * 0.07
	b['x'] = center.x + cos(a) * radius
	b['z'] = center.y + sin(a) * radius
	b['yaw'] = a + PI * 0.5

static func step(s: Variant, dt: float, live: bool) -> void:
	if s == null or dt <= 0.0 or not is_finite(dt):
		return
	var d := blob(s)
	var p := _player(s)
	var secs := float(_get_val(s, 'seconds', 0.0))
	var rain := _raining(s)
	var night := _night(s)
	var picnic := _picnic(s)
	d['observed'] = int(d.observed) + (1 if live else 0)
	for b in d.bugs:
		if not b is Dictionary:
			continue
		b['timer'] = maxf(0.0, float(b.timer) - dt)
		var kind := String(b.kind)
		var home := Vector2(float(b.hx), float(b.hz))
		var here := pos_of(b)
		var near := live and p.distance_to(here) <= 2.6
		match kind:
			'pill_bug':
				if near and String(b.state) != 'curl':
					b['state'] = 'curl'
					b['timer'] = 3.4
					if live:
						_say(s, 'es_pill_curl', 'pop')
				elif String(b.state) == 'curl' and float(b.timer) <= 0.0:
					b['state'] = 'idle'
				if String(b.state) != 'curl':
					_orbit(b, home, secs, 1.4, 0.35)
			'snail':
				if near and String(b.state) != 'shell':
					b['state'] = 'shell'
					b['timer'] = 2.8
					if live:
						_say(s, 'es_snail_hide', 'pop')
				elif String(b.state) == 'shell' and float(b.timer) <= 0.0:
					b['state'] = 'crawl'
				if String(b.state) != 'shell':
					b['state'] = 'crawl'
					_orbit(b, home, secs, 1.8, 0.18)
					d['trails'] = mini(48, int(d.trails) + 1)
			'ladybug':
				var herd := _herd_near(s, home)
				if near:
					b['state'] = 'flutter'
					b['timer'] = 1.6
				elif float(b.timer) <= 0.0:
					b['state'] = 'patrol'
				_orbit(b, herd, secs, 2.1, 0.55 if String(b.state) != 'flutter' else 1.4)
			'caterpillar':
				b['state'] = 'crawl'
				_orbit(b, home, secs, 2.4, 0.22)
			'jumping_spider':
				var prey := _herd_near(s, home)
				var prey_d := here.distance_to(prey)
				if String(b.state) == 'crouch_telegraph':
					if float(b.timer) <= 0.0:
						b['state'] = 'pounce'
						b['timer'] = 0.35
						_move(b, prey, 1.0, 12.0)
				elif String(b.state) == 'pounce':
					if float(b.timer) <= 0.0:
						b['state'] = 'recover'
						b['timer'] = 1.1
				elif String(b.state) == 'recover':
					if float(b.timer) <= 0.0:
						b['state'] = 'patrol'
				elif prey_d < 6.5:
					b['state'] = 'stalk'
					_move(b, prey, dt, 1.6)
					if prey_d < 2.2:
						b['state'] = 'crouch_telegraph'
						b['timer'] = 0.85
						if live:
							_say(s, 'es_spider_tele', 'web')
				else:
					b['state'] = 'patrol'
					_move(b, prey, dt, 2.4)
					if pos_of(b).distance_to(prey) < 3.0:
						_orbit(b, prey, secs, 2.6, 0.4)
			'wasp':
				var sweet := picnic if picnic.x < 1.0e8 else Vector2(-12.0, 78.0)
				if picnic.x < 1.0e8:
					b['state'] = 'contest'
					_move(b, sweet, dt, 3.4)
					if live and p.distance_to(sweet) < 3.2 and here.distance_to(p) < 2.4:
						_hurt(s, dt * 3.2)
				else:
					b['state'] = 'patrol'
					_orbit(b, home, secs, 3.2, 0.48)
			'earthworm':
				var wet := rain
				if String(b.state) == 'harvested':
					# Stay harvested for the rest of this rain; bury only after it stops
					# so the next shower can emerge a fresh worm.
					b['alive'] = false
					if not wet:
						b['state'] = 'buried'
				else:
					b['alive'] = wet
					b['state'] = 'emerge' if wet else 'buried'
					if wet:
						_orbit(b, home, secs, 0.6, 0.3)
			'firefly':
				b['alive'] = night
				b['state'] = 'glow' if night else 'hidden'
				if night:
					_orbit(b, home, secs, 1.8, 0.7)
			_:
				_orbit(b, home, secs, 1.2, 0.3)
	_set_val(s, 'ecosystem', d)

static func action(s: Variant) -> String:
	var p := _player(s)
	var d := blob(s)
	for b in d.bugs:
		if not b is Dictionary or not bool(b.get('alive', true)):
			continue
		if p.distance_to(pos_of(b)) > 1.9:
			continue
		var kind := String(b.kind)
		if kind == 'earthworm':
			return 'es_worm'
		if kind == 'caterpillar' and bool(b.get('loot', false)):
			return 'es_caterpillar'
	return ''

static func act(s: Variant, key: String) -> bool:
	var d := blob(s)
	var p := _player(s)
	if key == 'es_worm':
		for b in d.bugs:
			if not b is Dictionary or String(b.kind) != 'earthworm' or not bool(b.alive):
				continue
			if p.distance_to(pos_of(b)) > 1.9:
				continue
			b['alive'] = false
			b['state'] = 'harvested'
			d['harvested'] = int(d.harvested) + 1
			_set_val(s, 'stocks', int(_get_val(s, 'stocks', 0)) + 3)
			_set_val(s, 'ecosystem', d)
			_set_val(s, 'dirty', true)
			_say(s, 'es_worm_got', 'pop')
			return true
	if key == 'es_caterpillar':
		for b in d.bugs:
			if not b is Dictionary or String(b.kind) != 'caterpillar' or not bool(b.get('loot', false)):
				continue
			if p.distance_to(pos_of(b)) > 1.9:
				continue
			b['loot'] = false
			_set_val(s, 'stocks', int(_get_val(s, 'stocks', 0)) + 2)
			_set_val(s, 'ecosystem', d)
			_set_val(s, 'dirty', true)
			_say(s, 'es_caterpillar_got', 'pop')
			return true
	return false

static func bite(s: Variant) -> bool:
	var d := blob(s)
	var p := _player(s)
	var muts = _get_val(s, 'mutations', {})
	var crush := muts is Dictionary and int(muts.get('mandibles', 0)) > 0
	var acid := muts is Dictionary and int(muts.get('acid', 0)) > 0
	for b in d.bugs:
		if not b is Dictionary or not bool(b.get('alive', true)):
			continue
		if p.distance_to(pos_of(b)) > 1.85:
			continue
		var kind := String(b.kind)
		if kind == 'pill_bug':
			if String(b.state) == 'curl' and not crush and not acid:
				b['timer'] = maxf(float(b.timer), 2.2)
				_say(s, 'es_pill_bounce', 'pop')
				_set_val(s, 'ecosystem', d)
				return true
			b['hp'] = maxf(0.0, float(b.hp) - (7.0 if crush or acid else 3.0))
			b['state'] = 'curl'
			b['timer'] = 1.2
			if float(b.hp) <= 0.0:
				b['alive'] = false
				_set_val(s, 'stocks', int(_get_val(s, 'stocks', 0)) + 1)
				_say(s, 'es_pill_flip', 'pop')
			_set_val(s, 'ecosystem', d)
			_set_val(s, 'dirty', true)
			return true
		if kind == 'snail':
			b['state'] = 'shell'
			b['timer'] = 3.2
			_say(s, 'es_snail_hide', 'pop')
			_set_val(s, 'ecosystem', d)
			return true
		if kind == 'caterpillar':
			b['hp'] = maxf(0.0, float(b.hp) - 4.0)
			b['loot'] = true
			if float(b.hp) <= 0.0:
				b['alive'] = false
			_say(s, 'es_caterpillar_drop', 'pop')
			_set_val(s, 'ecosystem', d)
			_set_val(s, 'dirty', true)
			return true
		if kind == 'ladybug':
			b['state'] = 'flutter'
			b['timer'] = 2.0
			_say(s, 'es_lady_flutter', 'pop')
			_set_val(s, 'ecosystem', d)
			return true
		if kind == 'earthworm':
			return act(s, 'es_worm')
		if kind == 'wasp':
			b['hp'] = maxf(0.0, float(b.hp) - 5.0 * Mut.bite_mult(s))
			if float(b.hp) <= 0.0:
				b['hp'] = 8.0
				b['x'] = float(b.hx)
				b['z'] = float(b.hz)
			_set_val(s, 'ecosystem', d)
			return true
		if kind == 'jumping_spider':
			b['hp'] = maxf(0.0, float(b.hp) - 4.0 * Mut.bite_mult(s))
			if float(b.hp) <= 0.0:
				b['alive'] = false
			_set_val(s, 'ecosystem', d)
			return true
	return false

static func force_state(s: Variant, kind: String, state: String) -> void:
	var d := blob(s)
	for b in d.bugs:
		if b is Dictionary and String(b.kind) == kind:
			b['state'] = state
			b['timer'] = 3.0
			if kind == 'earthworm':
				b['alive'] = state == 'emerge'
	_set_val(s, 'ecosystem', d)
