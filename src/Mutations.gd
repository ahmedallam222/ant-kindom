extends RefCounted
# Tangible mutations and squad castes funded by banked expedition loot.
const Expedition = preload('res://src/Expedition.gd')
const Night = preload('res://src/NightCycle.gd')
const JumpingSpider = preload('res://src/JumpingSpider.gd')
const Bosses = preload('res://src/Bosses.gd')
const MUTATIONS := ['mandibles', 'acid', 'claws']
const CASTES := ['guard', 'scout', 'medic']
const MAX_RANK := 3
const ACID_CD := 6.0
const ACID_RANGE := 4.6
const ACID_DOT := 4.0
const ACID_DMG := 11.0

static func make() -> Dictionary:
	return {
		'mandibles': 0,
		'acid': 0,
		'claws': 0,
		'caste_guard': 0,
		'caste_scout': 0,
		'caste_medic': 0,
		'acid_cd': 0.0,
		'acid_dot': 0.0,
		'acid_target': '',
		'spray_t': 0.0,
		'spray_x': 0.0,
		'spray_z': 0.0,
	}

static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(make().keys()):
		return false
	for k: String in MUTATIONS:
		if not d[k] is int or int(d[k]) < 0 or int(d[k]) > MAX_RANK:
			return false
	for k: String in ['caste_guard', 'caste_scout', 'caste_medic']:
		if not d[k] is int or int(d[k]) < 0 or int(d[k]) > MAX_RANK:
			return false
	if not d.acid_target is String:
		return false
	for k: String in ['acid_cd', 'acid_dot', 'spray_t', 'spray_x', 'spray_z']:
		if not d[k] is float or not is_finite(d[k]):
			return false
	if float(d.acid_cd) < 0.0 or float(d.acid_cd) > ACID_CD + 0.05:
		return false
	if float(d.acid_dot) < 0.0 or float(d.spray_t) < 0.0:
		return false
	return true

static func ensure(d: Dictionary) -> void:
	var fresh := make()
	for k in fresh:
		if not d.has(k):
			d[k] = fresh[k]
	for k: String in MUTATIONS:
		d[k] = clampi(int(d.get(k, 0)), 0, MAX_RANK)
	for k: String in ['caste_guard', 'caste_scout', 'caste_medic']:
		d[k] = clampi(int(d.get(k, 0)), 0, MAX_RANK)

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
	var d = _get_val(s, 'mutations', null)
	if not d is Dictionary:
		d = make()
		_set_val(s, 'mutations', d)
	ensure(d)
	return d

static func cost_for(kind: String, rank: int) -> Dictionary:
	var n := rank + 1
	match kind:
		'mandibles':
			return {'golden_nectar': 0, 'rare_chitin': n, 'spider_silk': n, 'royal_jelly': 0}
		'acid':
			return {'golden_nectar': n, 'rare_chitin': n, 'spider_silk': 0, 'royal_jelly': 0}
		'claws':
			return {'golden_nectar': 0, 'rare_chitin': 0, 'spider_silk': n, 'royal_jelly': n}
		'guard':
			return {'golden_nectar': 0, 'rare_chitin': n + 1, 'spider_silk': 0, 'royal_jelly': 0}
		'scout':
			return {'golden_nectar': n, 'rare_chitin': 0, 'spider_silk': n, 'royal_jelly': 0}
		'medic':
			return {'golden_nectar': n, 'rare_chitin': 0, 'spider_silk': 0, 'royal_jelly': n}
	return {'golden_nectar': 99, 'rare_chitin': 99, 'spider_silk': 99, 'royal_jelly': 99}

static func rank_of(s: Variant, kind: String) -> int:
	var d := blob(s)
	if kind in MUTATIONS:
		return int(d.get(kind, 0))
	var key := 'caste_' + kind
	return int(d.get(key, 0))

static func unlock(s: Variant, kind: String) -> bool:
	var d := blob(s)
	var key := kind if kind in MUTATIONS else ('caste_' + kind)
	if kind not in MUTATIONS and kind not in CASTES:
		return false
	var rank := int(d.get(key, 0))
	if rank >= MAX_RANK:
		return false
	if not Expedition.spend_banked(s, cost_for(kind, rank)):
		return false
	d = blob(s)
	d[key] = rank + 1
	_set_val(s, 'mutations', d)
	if s is Object and s.has_method('say'):
		s.say('mu_' + kind, 'pop')
	return true

static func bite_mult(s: Variant) -> float:
	return 1.0 + 0.28 * float(rank_of(s, 'mandibles'))

static func armor_break(s: Variant) -> float:
	var r := rank_of(s, 'mandibles')
	return 0.0 if r <= 0 else (0.35 + 0.15 * float(r))

static func climb_mult(s: Variant) -> float:
	return 1.0 + 0.24 * float(rank_of(s, 'claws'))

static func stamina_bonus(s: Variant) -> float:
	return 2.4 * float(rank_of(s, 'claws'))

static func dodge_bonus(s: Variant) -> float:
	return 0.18 * float(rank_of(s, 'claws'))

static func squad_cap_bonus(s: Variant) -> int:
	return rank_of(s, 'guard')

static func haul_speed_mult(s: Variant) -> float:
	return 1.0 + 0.22 * float(rank_of(s, 'scout'))

static func medic_heal(s: Variant) -> float:
	return 1.6 * float(rank_of(s, 'medic'))

static func guard_damage(s: Variant) -> float:
	return 1.1 * float(rank_of(s, 'guard'))

static func can_spray(s: Variant) -> bool:
	var d := blob(s)
	return int(d.acid) > 0 and float(d.acid_cd) <= 0.0

static func spray(s: Variant) -> Dictionary:
	var d := blob(s)
	if int(d.acid) <= 0:
		return {'ok': false, 'reason': 'locked'}
	if float(d.acid_cd) > 0.0:
		return {'ok': false, 'reason': 'cooldown'}
	if bool(_get_val(s, 'inside', false)) or bool(_get_val(s, 'deep', false)):
		return {'ok': false, 'reason': 'indoors'}
	var atlas = _get_val(s, 'atlas', {})
	if atlas is Dictionary:
		var sea = atlas.get('sea', {})
		if sea is Dictionary and (bool(sea.get('active', false)) or bool(sea.get('swim', false))):
			return {'ok': false, 'reason': 'sea'}
	var raw_p = _get_val(s, 'p', Vector2.ZERO)
	var raw_face = _get_val(s, 'face', Vector2.UP)
	var p: Vector2 = raw_p if raw_p is Vector2 else Vector2.ZERO
	var face: Vector2 = raw_face if raw_face is Vector2 else Vector2.UP
	if face.length_squared() < 0.01:
		face = Vector2.UP
	face = face.normalized()
	var reach := ACID_RANGE + 0.35 * float(d.acid)
	var aim := p + face * reach
	d['acid_cd'] = ACID_CD
	d['spray_t'] = 0.45
	d['spray_x'] = aim.x
	d['spray_z'] = aim.y
	var eco = _get_val(s, 'ecology', {})
	var hit := ''
	var dmg := ACID_DMG + 3.0 * float(d.acid)
	if eco is Dictionary:
		var loot_mult := 1.0
		var secs := float(_get_val(s, 'seconds', 0.0))
		var challenge := clampi(int(_get_val(s, 'challenge', 1)), 0, 2)
		loot_mult = float(Night.info(secs, challenge).get('loot_mult', 1.0))
		hit = _hit_ecology(eco, p, face, aim, reach, dmg, loot_mult)
		if hit == '':
			hit = _hit_bosses(s, p, face, aim, reach, dmg)
		if hit != '':
			d['acid_dot'] = ACID_DOT
			d['acid_target'] = hit
	_set_val(s, 'mutations', d)
	if eco is Dictionary:
		_set_val(s, 'ecology', eco)
	if s is Object and s.has_method('say'):
		s.say('mu_acid_spray', 'pop')
	return {'ok': true, 'hit': hit, 'damage': dmg, 'aim': aim}

static func _ensure_hp(eco: Dictionary) -> void:
	if not eco.has('wasp_hp'):
		eco['wasp_hp'] = 22.0
	if not eco.has('centipede_hp'):
		eco['centipede_hp'] = 28.0
	if not eco.has('rh_hp'):
		eco['rh_hp'] = 48.0
	if not eco.has('js_hp'):
		eco['js_hp'] = 36.0

static func _in_spray(p: Vector2, face: Vector2, q: Vector2, reach: float) -> bool:
	var to := q - p
	var dist := to.length()
	if dist <= 1.15:
		return true
	if dist > reach + 0.8:
		return false
	if face.length_squared() < 0.01:
		return false
	return face.normalized().dot(to / dist) >= 0.35

static func _hit_ecology(eco: Dictionary, p: Vector2, face: Vector2, aim: Vector2, reach: float, dmg: float, loot_mult: float) -> String:
	_ensure_hp(eco)
	var cands: Array = [
		['spider', Vector2(float(eco.get('js_x', -52.0)), float(eco.get('js_z', -36.0))), 'js_hp', 'js_active'],
		['wasp', Vector2(float(eco.get('wasp_x', 0.0)), float(eco.get('wasp_z', -18.0))), 'wasp_hp', ''],
		['centipede', Vector2(float(eco.get('centipede_x', -40.0)), float(eco.get('centipede_z', -40.0))), 'centipede_hp', 'centipede_active'],
		['rhino', Vector2(float(eco.get('rh_x', 18.0)), float(eco.get('rh_z', 52.0))), 'rh_hp', ''],
	]
	var best := ''
	var best_d := reach + 0.8
	for c in cands:
		if String(c[3]) != '' and not bool(eco.get(String(c[3]), true)):
			continue
		var q: Vector2 = c[1]
		if not _in_spray(p, face, q, reach):
			continue
		var dist := minf(p.distance_to(q), aim.distance_to(q))
		if dist <= best_d:
			best_d = dist
			best = String(c[0])
			if best == 'spider':
				JumpingSpider.hurt(eco, dmg, loot_mult)
			else:
				var hp_key := String(c[2])
				eco[hp_key] = maxf(0.0, float(eco.get(hp_key, 0.0)) - dmg)
	return best

static func _hit_bosses(s: Variant, p: Vector2, face: Vector2, aim: Vector2, reach: float, dmg: float) -> String:
	var blob_b = _get_val(s, 'bosses', {})
	if not blob_b is Dictionary:
		return ''
	Bosses.ensure(blob_b)
	var best := ''
	var best_d := reach + 0.8
	for which: String in ['mantis', 'frog']:
		var b: Dictionary = blob_b.get(which, {})
		if bool(b.get('defeated', false)):
			continue
		var q := Bosses.pos_of(b)
		if not _in_spray(p, face, q, reach):
			continue
		var dist := minf(p.distance_to(q), aim.distance_to(q))
		if dist <= best_d:
			best_d = dist
			best = which
	if best != '':
		Bosses.apply_acid(s, best, dmg)
	return best

static func step(s: Variant, dt: float, live: bool) -> void:
	if s == null or dt <= 0.0 or not is_finite(dt):
		return
	var d := blob(s)
	d['acid_cd'] = maxf(0.0, float(d.acid_cd) - dt)
	d['spray_t'] = maxf(0.0, float(d.spray_t) - dt)
	var dot := float(d.acid_dot)
	if live and dot > 0.0:
		d['acid_dot'] = maxf(0.0, dot - dt)
		var eco = _get_val(s, 'ecology', {})
		if eco is Dictionary:
			_ensure_hp(eco)
			var tick := (3.0 + float(d.acid)) * dt
			var loot_mult := 1.0
			var secs := float(_get_val(s, 'seconds', 0.0))
			var challenge := clampi(int(_get_val(s, 'challenge', 1)), 0, 2)
			loot_mult = float(Night.info(secs, challenge).get('loot_mult', 1.0))
			match String(d.acid_target):
				'spider':
					JumpingSpider.hurt(eco, tick, loot_mult)
				'wasp':
					eco['wasp_hp'] = maxf(0.0, float(eco.wasp_hp) - tick)
				'centipede':
					eco['centipede_hp'] = maxf(0.0, float(eco.centipede_hp) - tick)
				'rhino':
					eco['rh_hp'] = maxf(0.0, float(eco.rh_hp) - tick * 0.7)
				'mantis', 'frog':
					Bosses.apply_acid(s, String(d.acid_target), tick)
			_set_val(s, 'ecology', eco)
		if float(d.acid_dot) <= 0.0:
			d['acid_target'] = ''
	# Medic caste slowly restores player HP while outdoors with the squad.
	if live and int(d.caste_medic) > 0:
		var hp := float(_get_val(s, 'hp', 100.0))
		if hp > 0.0 and hp < 100.0:
			_set_val(s, 'hp', minf(100.0, hp + medic_heal(s) * dt))
	_set_val(s, 'mutations', d)
