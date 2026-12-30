extends RefCounted
# Risk-reward expedition loop: unbanked haul, nest/outpost banking, faint forfeit.
const Night = preload('res://src/NightCycle.gd')
const HOME := Vector2(0, 18)
const LOOT := ['golden_nectar', 'rare_chitin', 'spider_silk', 'royal_jelly']
const OUTPOST_COST := 3
const MAX_OUTPOSTS := 4
const OUTPOST_REACH := 2.6
const NEST_BANK_REACH := 3.2
const DEPLOY_MIN_DIST := 8.0
const LOSS_FRACTION := 0.5
const RESUPPLY_HP := 32.0
const RESUPPLY_ENERGY := 40.0
const RESUPPLY_CD := 18.0

static func _empty_loot() -> Dictionary:
	return {'golden_nectar': 0, 'rare_chitin': 0, 'spider_silk': 0, 'royal_jelly': 0}

static func make() -> Dictionary:
	return {
		'haul': _empty_loot(),
		'banked': _empty_loot(),
		'outposts': [],
		'trip_dist': 0.0,
		'trip_time': 0.0,
		'active': false,
		'last_mult': 1.0,
		'forfeit_count': 0,
		'bank_count': 0,
		'peak_haul': 0,
	}

static func _loot_ok(d: Variant) -> bool:
	if not d is Dictionary:
		return false
	for k: String in LOOT:
		if not d.has(k) or not d[k] is int or int(d[k]) < 0 or int(d[k]) > 1 << 20:
			return false
	return true

static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(make().keys()):
		return false
	if not _loot_ok(d.haul) or not _loot_ok(d.banked):
		return false
	if not d.outposts is Array or d.outposts.size() > MAX_OUTPOSTS:
		return false
	for o in d.outposts:
		if not o is Dictionary:
			return false
		if not o.get('x') is float or not o.get('z') is float:
			return false
		if not is_finite(float(o.x)) or not is_finite(float(o.z)):
			return false
		if not o.get('cd') is float or not is_finite(float(o.cd)) or float(o.cd) < 0.0:
			return false
	for k: String in ['trip_dist', 'trip_time', 'last_mult']:
		if not d[k] is float or not is_finite(d[k]) or d[k] < 0.0:
			return false
	if not d.active is bool:
		return false
	for k: String in ['forfeit_count', 'bank_count', 'peak_haul']:
		if not d[k] is int or int(d[k]) < 0:
			return false
	return true

static func ensure(d: Dictionary) -> void:
	var fresh := make()
	for k in fresh:
		if not d.has(k):
			d[k] = fresh[k].duplicate(true) if (fresh[k] is Dictionary or fresh[k] is Array) else fresh[k]
	if not d.haul is Dictionary:
		d['haul'] = _empty_loot()
	if not d.banked is Dictionary:
		d['banked'] = _empty_loot()
	for bag_key: String in ['haul', 'banked']:
		var bag: Dictionary = d[bag_key]
		for k: String in LOOT:
			if not bag.has(k) or not bag[k] is int:
				bag[k] = 0
			bag[k] = maxi(0, int(bag[k]))
	if not d.outposts is Array:
		d['outposts'] = []
	var cleaned: Array = []
	for o in d.outposts:
		if o is Dictionary and o.get('x') is float and o.get('z') is float:
			cleaned.append({
				'x': float(o.x),
				'z': float(o.z),
				'cd': maxf(0.0, float(o.get('cd', 0.0))),
			})
		if cleaned.size() >= MAX_OUTPOSTS:
			break
	d['outposts'] = cleaned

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
	var d = _get_val(s, 'expedition', null)
	if not d is Dictionary:
		d = make()
		_set_val(s, 'expedition', d)
	ensure(d)
	return d

static func haul_total(d: Dictionary) -> int:
	ensure(d)
	var n := 0
	for k: String in LOOT:
		n += int(d.haul.get(k, 0))
	return n

static func banked_total(d: Dictionary) -> int:
	ensure(d)
	var n := 0
	for k: String in LOOT:
		n += int(d.banked.get(k, 0))
	return n

static func _player(s: Variant) -> Vector2:
	var p = _get_val(s, 'p', Vector2.ZERO)
	return p if p is Vector2 else Vector2.ZERO

static func _sea_busy(s: Variant) -> bool:
	var atlas = _get_val(s, 'atlas', {})
	if not atlas is Dictionary:
		return false
	var sea = atlas.get('sea', {})
	if not sea is Dictionary:
		return false
	return bool(sea.get('active', false)) or bool(sea.get('swim', false))

static func _outdoors(s: Variant) -> bool:
	if int(_get_val(s, 'zone', 0)) != 0:
		return false
	if bool(_get_val(s, 'inside', false)) or bool(_get_val(s, 'deep', false)):
		return false
	if _sea_busy(s):
		return false
	return true

static func dist_from_nest(s: Variant) -> float:
	return _player(s).distance_to(HOME)

static func risk_mult(s: Variant) -> float:
	var dist := dist_from_nest(s)
	var dist_factor := 1.0 + clampf(dist / 48.0, 0.0, 1.85)
	var secs := float(_get_val(s, 'seconds', 0.0))
	var challenge := clampi(int(_get_val(s, 'challenge', 1)), 0, 2)
	var ni := Night.info(secs, challenge)
	var night := float(ni.get('loot_mult', 1.0))
	return dist_factor * night

static func nearest_outpost(s: Variant) -> Dictionary:
	var d := blob(s)
	var p := _player(s)
	var best := {'index': -1, 'dist': 99.0, 'x': 0.0, 'z': 0.0, 'cd': 0.0}
	for i in d.outposts.size():
		var o: Dictionary = d.outposts[i]
		var q := Vector2(float(o.x), float(o.z))
		var dist := p.distance_to(q)
		if dist < float(best.dist):
			best = {'index': i, 'dist': dist, 'x': q.x, 'z': q.y, 'cd': float(o.cd)}
	return best

static func at_bank(s: Variant) -> bool:
	if bool(_get_val(s, 'inside', false)) and int(_get_val(s, 'zone', 0)) == 0:
		return true
	if not _outdoors(s):
		return false
	if dist_from_nest(s) <= NEST_BANK_REACH:
		return true
	var near := nearest_outpost(s)
	return int(near.index) >= 0 and float(near.dist) <= OUTPOST_REACH

static func add_haul(s: Variant, kind: String, amount: int) -> int:
	if kind not in LOOT or amount <= 0:
		return 0
	var d := blob(s)
	d.haul[kind] = int(d.haul.get(kind, 0)) + amount
	d['active'] = true
	d['peak_haul'] = maxi(int(d.peak_haul), haul_total(d))
	_set_val(s, 'expedition', d)
	return amount

static func grant_forage(s: Variant, source: String) -> Dictionary:
	# Distance + night scale rarity. Near-nest garden forage stays on the old cargo loop.
	var empty := _empty_loot()
	if bool(_get_val(s, 'inside', false)) or bool(_get_val(s, 'deep', false)):
		return empty
	if dist_from_nest(s) < DEPLOY_MIN_DIST and source not in ['silk', 'pearl', 'js_loot', 'nectar']:
		return empty
	var d := blob(s)
	var mult := risk_mult(s)
	d['last_mult'] = mult
	var gained := _empty_loot()
	var units := maxi(1, int(floor(mult)))
	if source in ['silk', 'pearl', 'js_loot']:
		gained['spider_silk'] = units
	elif source in ['nectar', 'honeydew', 'lm_honey']:
		gained['golden_nectar'] = units
	elif source in ['crumb', 'sugar', 'seed']:
		if mult >= 1.55:
			gained['rare_chitin'] = maxi(1, units - 1)
		else:
			gained['golden_nectar'] = 1
	else:
		gained['golden_nectar'] = 1
	if mult >= 1.85:
		gained['rare_chitin'] = int(gained.rare_chitin) + 1
	if mult >= 2.15:
		gained['royal_jelly'] = int(gained.royal_jelly) + 1
	if mult >= 2.45:
		gained['spider_silk'] = int(gained.spider_silk) + 1
	for k: String in LOOT:
		if int(gained[k]) > 0:
			add_haul(s, k, int(gained[k]))
	_set_val(s, 'expedition', blob(s))
	return gained

static func bank(s: Variant) -> int:
	if not at_bank(s):
		return 0
	var d := blob(s)
	var moved := 0
	for k: String in LOOT:
		var n := int(d.haul.get(k, 0))
		if n <= 0:
			continue
		d.banked[k] = int(d.banked.get(k, 0)) + n
		d.haul[k] = 0
		moved += n
	if moved <= 0:
		return 0
	d['active'] = false
	d['trip_dist'] = 0.0
	d['trip_time'] = 0.0
	d['bank_count'] = int(d.bank_count) + 1
	var stocks := int(_get_val(s, 'stocks', 0))
	_set_val(s, 'stocks', stocks + moved)
	_set_val(s, 'expedition', d)
	if s is Object and s.has_method('say'):
		s.say('ex_banked', 'pop')
	return moved

# Whether the bank holds everything in cost, without spending it. spend_banked checks the same thing
# before it moves anything; this is the read-only form the colony screen needs.
static func has_banked(s: Variant, cost: Dictionary) -> bool:
	var d := blob(s)
	for k: String in LOOT:
		var need := int(cost.get(k, 0))
		if need < 0 or int(d.banked.get(k, 0)) < need:
			return false
	return true

static func spend_banked(s: Variant, cost: Dictionary) -> bool:
	var d := blob(s)
	for k: String in LOOT:
		var need := int(cost.get(k, 0))
		if need < 0 or int(d.banked.get(k, 0)) < need:
			return false
	for k: String in LOOT:
		var need := int(cost.get(k, 0))
		if need > 0:
			d.banked[k] = int(d.banked[k]) - need
	_set_val(s, 'expedition', d)
	return true

static func deploy_outpost(s: Variant) -> bool:
	if not _outdoors(s):
		return false
	var d := blob(s)
	if d.outposts.size() >= MAX_OUTPOSTS:
		return false
	if dist_from_nest(s) < DEPLOY_MIN_DIST:
		return false
	var stocks := int(_get_val(s, 'stocks', 0))
	if stocks < OUTPOST_COST:
		return false
	var p := _player(s)
	for o in d.outposts:
		if not o is Dictionary:
			continue
		if p.distance_squared_to(Vector2(float(o.get('x', 0.0)), float(o.get('z', 0.0)))) < 36.0:
			return false
	_set_val(s, 'stocks', stocks - OUTPOST_COST)
	d.outposts.append({'x': p.x, 'z': p.y, 'cd': 0.0})
	_set_val(s, 'expedition', d)
	if s is Object and s.has_method('say'):
		s.say('ex_outpost_up', 'pop')
	return true

static func resupply(s: Variant) -> bool:
	if not _outdoors(s):
		return false
	var near := nearest_outpost(s)
	if int(near.index) < 0 or float(near.dist) > OUTPOST_REACH:
		return false
	var d := blob(s)
	var o: Dictionary = d.outposts[int(near.index)]
	if float(o.cd) > 0.0:
		return false
	var hp := float(_get_val(s, 'hp', 100.0))
	var energy := float(_get_val(s, 'energy', 100.0))
	_set_val(s, 'hp', minf(100.0, hp + RESUPPLY_HP))
	_set_val(s, 'energy', minf(100.0, energy + RESUPPLY_ENERGY))
	o['cd'] = RESUPPLY_CD
	d.outposts[int(near.index)] = o
	_set_val(s, 'expedition', d)
	if s is Object and s.has_method('say'):
		s.say('ex_resupplied', 'pop')
	return true

static func on_faint(s: Variant) -> int:
	var d := blob(s)
	var total := haul_total(d)
	if total <= 0:
		return 0
	var lost_budget := int(ceil(float(total) * LOSS_FRACTION))
	if total > 1:
		lost_budget = mini(lost_budget, total - 1)
	lost_budget = clampi(lost_budget, 0, total)
	var lost := 0
	while lost < lost_budget:
		var best_k := ''
		var best_n := 0
		for k: String in LOOT:
			var n := int(d.haul.get(k, 0))
			if n > best_n:
				best_n = n
				best_k = k
		if best_k == '':
			break
		d.haul[best_k] = best_n - 1
		lost += 1
	if lost > 0:
		d['forfeit_count'] = int(d.forfeit_count) + 1
		d['active'] = haul_total(d) > 0
		if s is Object and s.has_method('say'):
			s.say('ex_forfeit', 'web')
	_set_val(s, 'expedition', d)
	return lost

static func action(s: Variant) -> String:
	var d := blob(s)
	if bool(_get_val(s, 'inside', false)) and int(_get_val(s, 'zone', 0)) == 0 and haul_total(d) > 0:
		return 'ex_bank'
	if not _outdoors(s):
		return ''
	var near := nearest_outpost(s)
	if int(near.index) >= 0 and float(near.dist) <= OUTPOST_REACH:
		if haul_total(d) > 0:
			return 'ex_bank'
		return 'ex_resupply'
	if haul_total(d) > 0 and dist_from_nest(s) <= NEST_BANK_REACH:
		return 'ex_bank'
	return ''

static func can_deploy(s: Variant) -> bool:
	if not _outdoors(s):
		return false
	var d := blob(s)
	if d.outposts.size() >= MAX_OUTPOSTS:
		return false
	if dist_from_nest(s) < DEPLOY_MIN_DIST:
		return false
	if int(_get_val(s, 'stocks', 0)) < OUTPOST_COST:
		return false
	var p := _player(s)
	for o in d.outposts:
		if not o is Dictionary:
			continue
		if p.distance_squared_to(Vector2(float(o.get('x', 0.0)), float(o.get('z', 0.0)))) < 36.0:
			return false
	return true

static func act(s: Variant, key: String) -> bool:
	match key:
		'ex_bank':
			return bank(s) > 0
		'ex_deploy':
			return deploy_outpost(s)
		'ex_resupply':
			return resupply(s)
	return false

static func step(s: Variant, dt: float, live: bool) -> void:
	if s == null or dt <= 0.0 or not is_finite(dt):
		return
	var d := blob(s)
	for i in d.outposts.size():
		var o: Dictionary = d.outposts[i]
		o['cd'] = maxf(0.0, float(o.get('cd', 0.0)) - dt)
		d.outposts[i] = o
	if live and _outdoors(s):
		var dist := dist_from_nest(s)
		if dist > 6.0 or haul_total(d) > 0:
			d['active'] = true
			d['trip_time'] = float(d.trip_time) + dt
			d['trip_dist'] = maxf(float(d.trip_dist), dist)
			d['last_mult'] = risk_mult(s)
		elif haul_total(d) <= 0:
			d['active'] = false
	_set_val(s, 'expedition', d)
