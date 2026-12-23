extends RefCounted
# Four human-scale landmarks, each a multi-stage adventure with a permanent colony reward.
const Night = preload('res://src/NightCycle.gd')
const Mut = preload('res://src/Mutations.gd')
const IDS: Array[String] = ['honey', 'watch', 'cap', 'toy']
const HONEY := Vector2(-12.0, 78.0)
const WATCH := Vector2(42.0, -72.0)
const CAP := Vector2(148.0, 72.0)
const TOY := Vector2(-132.0, -82.0)
const DISCOVER := 9.0
const REACH := 3.6
const WATCH_TREASURE := Vector2(42.0, -69.4)
const HONEY_POOL := 4.2
const TOY_SCOUT_A := Vector2(-130.4, -80.2)
const TOY_SCOUT_B := Vector2(-133.6, -79.1)

static func site(id: String) -> Vector2:
	match id:
		'honey':
			return HONEY
		'watch':
			return WATCH
		'cap':
			return CAP
		'toy':
			return TOY
	return Vector2.ZERO

static func make() -> Dictionary:
	return {
		'honey_taken': false,
		'watch_taken': false,
		'cap_taken': false,
		'toy_taken': false,
		'honey_hot': 0.0,
		'watch_angle': 0.0,
		'seen_honey': false,
		'seen_watch': false,
		'seen_cap': false,
		'seen_toy': false,
		'honey_stage': 0,
		'honey_wasps': 3,
		'watch_stage': 0,
		'cap_stage': 0,
		'cap_wave': 0,
		'cap_timer': 0.0,
		'toy_stage': 0,
		'toy_saved': 0,
		'nectar_bonus': false,
		'haste_bonus': false,
		'attack_bonus': false,
		'squad_bonus': false,
	}

static func valid(d: Variant) -> bool:
	if not d is Dictionary:
		return false
	if not d.has_all(make().keys()):
		return false
	for k in ['honey_taken', 'watch_taken', 'cap_taken', 'toy_taken', 'seen_honey', 'seen_watch', 'seen_cap', 'seen_toy', 'nectar_bonus', 'haste_bonus', 'attack_bonus', 'squad_bonus']:
		if not d[k] is bool:
			return false
	if not d.honey_hot is float or not is_finite(d.honey_hot) or d.honey_hot < 0.0:
		return false
	if not d.watch_angle is float or not is_finite(d.watch_angle):
		return false
	for k: String in ['honey_stage', 'honey_wasps', 'watch_stage', 'cap_stage', 'cap_wave', 'toy_stage', 'toy_saved']:
		if not d[k] is int or int(d[k]) < 0:
			return false
	if not d.cap_timer is float or not is_finite(d.cap_timer) or d.cap_timer < 0.0:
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

static func _outdoors(s: Variant) -> bool:
	if s == null:
		return false
	if int(_get_val(s, 'zone', 0)) != 0:
		return false
	if bool(_get_val(s, 'inside', false)) or bool(_get_val(s, 'deep', false)):
		return false
	return _get_val(s, 'p', null) is Vector2

static func _blob(s: Variant) -> Dictionary:
	var d = _get_val(s, 'landmarks', null)
	if not d is Dictionary:
		d = make()
		_set_val(s, 'landmarks', d)
	ensure(d)
	return d

static func hand_angle(seconds: float) -> float:
	return fposmod(maxf(0.0, seconds) * 0.85, TAU)

static func watch_open(seconds: float) -> bool:
	# Treasure corridor faces +Z (north). Hands block when they cover that heading.
	var a := hand_angle(seconds)
	var toward := absf(angle_difference(a, 0.0))
	var toward_opp := absf(angle_difference(a, PI))
	return toward > 0.72 and toward_opp > 0.72

static func in_honey_pool(q: Vector2) -> bool:
	return q.distance_to(HONEY) <= HONEY_POOL

static func nectar_mult(s: Variant) -> float:
	var d := _blob(s)
	return 1.35 if bool(d.get('nectar_bonus', false)) else 1.0

static func haste_mult(s: Variant) -> float:
	var d := _blob(s)
	return 1.12 if bool(d.get('haste_bonus', false)) else 1.0

static func attack_mult(s: Variant) -> float:
	var d := _blob(s)
	return 1.18 if bool(d.get('attack_bonus', false)) else 1.0

static func squad_bonus(s: Variant) -> int:
	var d := _blob(s)
	return 1 if bool(d.get('squad_bonus', false)) else 0

static func discover(s: Variant) -> void:
	if not _outdoors(s):
		return
	var p: Vector2 = _get_val(s, 'p', Vector2.ZERO)
	var d := _blob(s)
	for id in IDS:
		if p.distance_to(site(id)) <= DISCOVER:
			var key := 'seen_' + id
			if not bool(d.get(key, false)):
				d[key] = true
				_set_val(s, 'landmarks', d)
				if s is Object and s.has_method('fact'):
					s.fact('lm_' + id)
				if s is Object and s.has_method('say'):
					s.say('lm_' + id + '_seen', 'chime')
				_set_val(s, 'dirty', true)

static func action(s: Variant) -> String:
	if not _outdoors(s):
		return ''
	var p: Vector2 = _get_val(s, 'p', Vector2.ZERO)
	var cargo := String(_get_val(s, 'cargo', ''))
	var d := _blob(s)
	var secs := float(_get_val(s, 'seconds', 0.0))
	if cargo != '':
		return ''
	if p.distance_to(HONEY) <= REACH and not bool(d.honey_taken):
		if int(d.honey_stage) < 2:
			return 'lm_honey_raid'
		return 'lm_honey'
	if p.distance_to(WATCH_TREASURE) <= 2.2 and not bool(d.watch_taken) and watch_open(secs):
		return 'lm_watch'
	if p.distance_to(CAP) <= REACH and not bool(d.cap_taken):
		if int(d.cap_stage) < 2:
			return 'lm_cap_wave'
		return 'lm_cap'
	if not bool(d.toy_taken):
		if int(d.toy_saved) < 2:
			if p.distance_to(TOY_SCOUT_A) <= 2.2 or p.distance_to(TOY_SCOUT_B) <= 2.2 or p.distance_to(TOY) <= REACH + 0.6:
				return 'lm_toy_scout'
		elif p.distance_to(TOY) <= REACH + 0.6:
			return 'lm_toy'
	return ''

static func _add_stocks(s: Variant, n: int) -> void:
	var st = _get_val(s, 'stocks', 0)
	if st is int:
		_set_val(s, 'stocks', int(st) + n)
	elif st is Dictionary:
		st['crumb'] = int(st.get('crumb', 0)) + n

static func act(s: Variant, key: String) -> bool:
	if not _outdoors(s):
		return false
	var d := _blob(s)
	var secs := float(_get_val(s, 'seconds', 0.0))
	var ni := Night.info(secs, int(_get_val(s, 'challenge', 1)))
	var loot := float(ni.get('loot_mult', 1.0)) * nectar_mult(s)
	var p: Vector2 = _get_val(s, 'p', Vector2.ZERO)
	match key:
		'lm_honey_raid':
			if bool(d.honey_taken) or p.distance_to(HONEY) > REACH:
				return false
			d['honey_stage'] = 1
			d['honey_wasps'] = maxi(1, int(d.honey_wasps))
			_set_val(s, 'landmarks', d)
			if s is Object and s.has_method('say'):
				s.say('lm_honey_hot', 'web')
			_set_val(s, 'dirty', true)
			return true
		'lm_honey':
			if bool(d.honey_taken) or int(d.honey_stage) < 2 or String(_get_val(s, 'cargo', '')) != '':
				return false
			d.honey_taken = true
			d['honey_stage'] = 3
			d['nectar_bonus'] = true
			_set_val(s, 'cargo', 'nectar')
			_add_stocks(s, int(round(2.0 * loot)))
			if s is Object and s.has_method('say'):
				s.say('lm_honey_got', 'pop')
				s.say('lm_honey_bonus', 'chime')
			_set_val(s, 'dirty', true)
			return true
		'lm_watch':
			if bool(d.watch_taken) or not watch_open(secs) or String(_get_val(s, 'cargo', '')) != '':
				return false
			d.watch_taken = true
			d['watch_stage'] = 2
			d['haste_bonus'] = true
			_set_val(s, 'cargo', 'nectar')
			_add_stocks(s, int(round(3.0 * loot)))
			if s is Object and s.has_method('say'):
				s.say('lm_watch_got', 'chime')
				s.say('lm_watch_bonus', 'chime')
			_set_val(s, 'dirty', true)
			return true
		'lm_cap_wave':
			if bool(d.cap_taken) or p.distance_to(CAP) > REACH:
				return false
			d['cap_stage'] = 1
			d['cap_wave'] = maxi(1, int(d.cap_wave))
			d['cap_timer'] = 4.5
			_set_val(s, 'landmarks', d)
			if s is Object and s.has_method('say'):
				s.say('lm_cap_wave_n', 'web')
			_set_val(s, 'dirty', true)
			return true
		'lm_cap':
			if bool(d.cap_taken) or int(d.cap_stage) < 2 or String(_get_val(s, 'cargo', '')) != '':
				return false
			d.cap_taken = true
			d['cap_stage'] = 3
			d['attack_bonus'] = true
			_set_val(s, 'cargo', 'pearl')
			_add_stocks(s, 1)
			if s is Object and s.has_method('say'):
				s.say('lm_cap_got', 'pop')
				s.say('lm_cap_bonus', 'chime')
			_set_val(s, 'dirty', true)
			return true
		'lm_toy_scout':
			if bool(d.toy_taken) or int(d.toy_saved) >= 2:
				return false
			d['toy_saved'] = mini(2, int(d.toy_saved) + 1)
			d['toy_stage'] = 1 if int(d.toy_saved) < 2 else 2
			_set_val(s, 'landmarks', d)
			if s is Object and s.has_method('say'):
				s.say('lm_toy_saved' if int(d.toy_saved) >= 2 else 'lm_toy_scout', 'chime')
			_set_val(s, 'dirty', true)
			return true
		'lm_toy':
			if bool(d.toy_taken) or int(d.toy_saved) < 2 or String(_get_val(s, 'cargo', '')) != '':
				return false
			d.toy_taken = true
			d['toy_stage'] = 3
			d['squad_bonus'] = true
			_set_val(s, 'cargo', 'sugar')
			_add_stocks(s, int(round(2.0 * loot)))
			if s is Object and s.has_method('fact'):
				s.fact('lm_toy_vista')
			if s is Object and s.has_method('say'):
				s.say('lm_toy_got', 'chime')
				s.say('lm_toy_bonus', 'chime')
			_set_val(s, 'dirty', true)
			return true
	return false

static func bite(s: Variant) -> bool:
	if not _outdoors(s):
		return false
	var d := _blob(s)
	var p: Vector2 = _get_val(s, 'p', Vector2.ZERO)
	if int(d.honey_stage) == 1 and p.distance_to(HONEY) <= HONEY_POOL + 1.2:
		d['honey_wasps'] = maxi(0, int(d.honey_wasps) - 1)
		if int(d.honey_wasps) <= 0:
			d['honey_stage'] = 2
			if s is Object and s.has_method('say'):
				s.say('lm_honey_raid_ok', 'chime')
		_set_val(s, 'landmarks', d)
		_set_val(s, 'dirty', true)
		return true
	if int(d.cap_stage) == 1 and p.distance_to(CAP) <= 5.0:
		d['cap_timer'] = maxf(0.0, float(d.cap_timer) - 1.1 * Mut.bite_mult(s) * attack_mult(s))
		_set_val(s, 'landmarks', d)
		return true
	return false

static func watch_blocks(from: Vector2, to: Vector2, seconds: float) -> bool:
	if watch_open(seconds):
		return false
	# Closed hands block the short corridor between the watch body and the treasure.
	var mid := WATCH.lerp(WATCH_TREASURE, 0.55)
	return from.distance_to(mid) <= 2.6 or to.distance_to(mid) <= 2.4

static func step(s: Variant, dt: float, live: bool) -> void:
	if s == null or dt <= 0.0:
		return
	var d := _blob(s)
	var secs := float(_get_val(s, 'seconds', 0.0))
	d.watch_angle = hand_angle(secs)
	var p: Vector2 = _get_val(s, 'p', Vector2.ZERO)
	if live and _outdoors(s) and in_honey_pool(p):
		d.honey_hot = minf(1.0, float(d.honey_hot) + dt * 0.55)
	else:
		d.honey_hot = maxf(0.0, float(d.honey_hot) - dt * 0.25)
	if live and _outdoors(s) and int(d.cap_stage) == 1:
		d['cap_timer'] = maxf(0.0, float(d.cap_timer) - dt)
		if float(d.cap_timer) <= 0.0:
			d['cap_wave'] = int(d.cap_wave) + 1
			if int(d.cap_wave) > 3:
				d['cap_stage'] = 2
				d['cap_timer'] = 0.0
			else:
				d['cap_timer'] = 4.5
				if s is Object and s.has_method('say'):
					s.say('lm_cap_wave_n', 'web')
			var hp := float(_get_val(s, 'hp', 100.0))
			if p.distance_to(CAP) <= 5.2 and float(_get_val(s, 'roll', 0.0)) <= 0.0:
				_set_val(s, 'hp', maxf(1.0, hp - 3.5))
	_set_val(s, 'landmarks', d)
	if not live or not _outdoors(s):
		return
	discover(s)
	# Gold-rush hotspot: pull wasp and red patrol toward the honey while the player is near.
	if in_honey_pool(p) or p.distance_to(HONEY) <= DISCOVER:
		var eco = _get_val(s, 'ecology', null)
		if eco is Dictionary:
			var wx := float(eco.get('wasp_x', 0.0))
			var wz := float(eco.get('wasp_z', -18.0))
			var wasp := Vector2(wx, wz).move_toward(HONEY, dt * 18.0)
			eco['wasp_x'] = wasp.x
			eco['wasp_z'] = wasp.y
			var rx := float(eco.get('red_x', 24.0))
			var rz := float(eco.get('red_z', -12.0))
			var red := Vector2(rx, rz).move_toward(HONEY + Vector2(1.4, -0.8), dt * 14.0)
			eco['red_x'] = red.x
			eco['red_z'] = red.y
			_set_val(s, 'ecology', eco)
	if live and in_honey_pool(p) and float(d.honey_hot) > 0.45:
		var roll := float(_get_val(s, 'roll', 0.0))
		if roll <= 0.0:
			var hp := float(_get_val(s, 'hp', 100.0))
			_set_val(s, 'hp', maxf(1.0, hp - dt * 4.5 * float(d.honey_hot)))
