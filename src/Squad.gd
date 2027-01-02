extends RefCounted
# Intuitive mobile squad orders: Attack / Carry / Rally, plus automatic follow and assist.
# Workers stay data dictionaries; this module never draws pheromone lines for the player.
const ORDERS := ['follow', 'attack', 'carry', 'rally']
const ASSIST_MAX := 8
const BASE_ASSIST := 4
const FOLLOW_RANGE := 11.0
const ATTACK_RANGE := 2.4
const CARRY_RANGE := 2.2
const RALLY_RANGE := 16.0
const HITSTOP := 0.09
static func make() -> Dictionary:
	return {
		'order': 'follow',
		'target_kind': '',
		'target_x': 0.0,
		'target_z': 0.0,
		'assist': 0,
		'helpers': [],
		'hitstop': 0.0,
		'haptic': 0.0,
		'juice': '',
		'order_age': 0.0,
	}
static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(make().keys()):
		return false
	if not d.order is String or d.order not in ORDERS:
		return false
	if not d.target_kind is String or not d.juice is String:
		return false
	if not d.assist is int or d.assist < 0 or d.assist > ASSIST_MAX:
		return false
	if not d.helpers is Array or d.helpers.size() > ASSIST_MAX:
		return false
	for h in d.helpers:
		if not (h is int):
			return false
	for k: String in ['target_x', 'target_z', 'hitstop', 'haptic', 'order_age']:
		if not d[k] is float or not is_finite(d[k]) or d[k] < 0.0 and k != 'target_x' and k != 'target_z':
			return false
	if d.hitstop > 0.25 or d.haptic > 0.4:
		return false
	return true
static func _state(s: Variant) -> Dictionary:
	if s == null:
		return make()
	if s is Dictionary:
		if s.has('squad') and s['squad'] is Dictionary:
			return s['squad']
		return s
	var q = s.get('squad')
	if q is Dictionary:
		return q
	return make()
static func _player(s: Variant) -> Vector2:
	if s is Dictionary:
		var p = s.get('p', Vector2.ZERO)
		return p if p is Vector2 else Vector2.ZERO
	var p2 = s.get('p')
	return p2 if p2 is Vector2 else Vector2.ZERO
static func _workers(s: Variant) -> Array:
	if s is Dictionary:
		var w = s.get('workers', [])
		return w if w is Array else []
	var w2 = s.get('workers')
	return w2 if w2 is Array else []
## A worker by its own id, for the dict-shaped and object-shaped worlds this module accepts.
static func _by_id(s: Variant, id: int) -> Dictionary:
	for w in _workers(s):
		if w is Dictionary and int(w.get('id', -1)) == id:
			return w
	return {}
static func _eco(s: Variant) -> Dictionary:
	if s is Dictionary:
		var e = s.get('ecology', {})
		return e if e is Dictionary else {}
	var e2 = s.get('ecology')
	return e2 if e2 is Dictionary else {}
static func juice(s: Variant, kind: String, haptic: float = 0.12) -> void:
	var d := _state(s)
	d['juice'] = kind
	d['hitstop'] = HITSTOP if kind in ['hit', 'punish', 'pickup'] else 0.05
	d['haptic'] = clampf(haptic, 0.04, 0.28)
static func _clear_squad_flags(workers: Array) -> void:
	for w in workers:
		if w is Dictionary:
			w['squad'] = false
static func _owned_elsewhere(s: Variant, id: int) -> bool:
	if s is Dictionary:
		return false
	if s.has_method('get'):
		var atlas = s.get('atlas')
		if atlas is Dictionary:
			var team = atlas.get('team', {})
			if team is Dictionary and id in team.get('members', []):
				return true
			for c in atlas.get('eco', {}).get('crew', []):
				if c is Dictionary and int(c.get('id', -1)) == id:
					return true
	return false
static func _consider_threat(best: Dictionary, p: Vector2, kind: String, x: float, z: float) -> void:
	var d2 := p.distance_squared_to(Vector2(x, z))
	if d2 < float(best.d2):
		best['kind'] = kind
		best['x'] = x
		best['z'] = z
		best['d2'] = d2
		best['dist'] = sqrt(d2)

static func nearest_threat(s: Variant) -> Dictionary:
	var p := _player(s)
	var eco := _eco(s)
	var best := {'kind': '', 'x': 0.0, 'z': 0.0, 'dist': 99.0, 'd2': 9801.0}
	if bool(eco.get('js_active', false)):
		_consider_threat(best, p, 'spider', float(eco.get('js_x', 0.0)), float(eco.get('js_z', 0.0)))
	_consider_threat(best, p, 'wasp', float(eco.get('wasp_x', 0.0)), float(eco.get('wasp_z', 0.0)))
	if bool(eco.get('centipede_active', false)):
		_consider_threat(best, p, 'centipede', float(eco.get('centipede_x', 0.0)), float(eco.get('centipede_z', 0.0)))
	if bool(eco.get('army_active', false)):
		_consider_threat(best, p, 'army', float(eco.get('army_x', 0.0)), float(eco.get('army_z', 0.0)))
	if String(eco.get('rh_state', '')) == 'charge':
		_consider_threat(best, p, 'rhino', float(eco.get('rh_x', 0.0)), float(eco.get('rh_z', 0.0)))
	if bool(eco.get('red_alert', false)):
		_consider_threat(best, p, 'red', float(eco.get('red_x', 0.0)), float(eco.get('red_z', 0.0)))
	return best
static func nearest_loot(s: Variant) -> Dictionary:
	var p := _player(s)
	var best := {'kind': '', 'x': 0.0, 'z': 0.0, 'dist': 99.0, 'd2': 9801.0, 'index': -1}
	var items = s.get('items') if not (s is Dictionary) else s.get('items', [])
	if items is Array:
		for i in items.size():
			var it = items[i]
			if not it is Dictionary:
				continue
			if bool(it.get('inside', false)) or bool(it.get('deep', false)) or int(it.get('zone', 0)) != 0:
				continue
			var at = it.get('at', Vector2.ZERO)
			if not (at is Vector2):
				continue
			var d2: float = p.distance_squared_to(at)
			if d2 < float(best.d2):
				best = {'kind': String(it.get('kind', 'loot')), 'x': at.x, 'z': at.y, 'dist': sqrt(d2), 'd2': d2, 'index': i}
	var eco := _eco(s)
	if bool(eco.get('spoils', false)):
		var sp := Vector2(float(eco.get('spoils_x', 0.0)), float(eco.get('spoils_z', 0.0)))
		var sd2 := p.distance_squared_to(sp)
		if sd2 < float(best.d2):
			best = {'kind': 'spoils', 'x': sp.x, 'z': sp.y, 'dist': sqrt(sd2), 'd2': sd2, 'index': -1}
	if bool(eco.get('js_loot', false)):
		var lp := Vector2(float(eco.get('js_loot_x', 0.0)), float(eco.get('js_loot_z', 0.0)))
		var ld2 := p.distance_squared_to(lp)
		if ld2 < float(best.d2):
			best = {'kind': 'silk', 'x': lp.x, 'z': lp.y, 'dist': sqrt(ld2), 'd2': ld2, 'index': -1}
	return best
static func _set_target(d: Dictionary, kind: String, x: float, z: float) -> void:
	d['target_kind'] = kind
	d['target_x'] = x
	d['target_z'] = z
static func order_attack(s: Variant) -> Dictionary:
	var d := _state(s)
	var threat := nearest_threat(s)
	d['order'] = 'attack'
	d['order_age'] = 0.0
	if String(threat.kind) != '' and float(threat.dist) <= 14.0:
		_set_target(d, String(threat.kind), float(threat.x), float(threat.z))
	else:
		var p := _player(s)
		_set_target(d, 'front', p.x, p.y)
	juice(s, 'order', 0.08)
	_announce(s)
	return d
static func order_carry(s: Variant) -> Dictionary:
	var d := _state(s)
	var loot := nearest_loot(s)
	d['order'] = 'carry'
	d['order_age'] = 0.0
	if String(loot.kind) != '' and float(loot.dist) <= 14.0:
		_set_target(d, String(loot.kind), float(loot.x), float(loot.z))
	else:
		var p := _player(s)
		_set_target(d, 'carry', p.x, p.y)
	juice(s, 'order', 0.07)
	_announce(s)
	return d
static func order_rally(s: Variant) -> Dictionary:
	var d := _state(s)
	var p := _player(s)
	d['order'] = 'rally'
	d['order_age'] = 0.0
	_set_target(d, 'rally', p.x, p.y)
	juice(s, 'rally', 0.14)
	_announce(s)
	return d
## How many helpers the colony can put in the field: never more than its upgrades allow, and never more than
## half the ants still standing. Ten standing keeps the four the base upgrades give; losing one costs nothing,
## which is right, a single loss should be affordable; losing three drops the squad to three, and now the
## thing that was lost is a helper on the trip the player was about to take.
static func _assist_cap(s: Variant) -> int:
	return clampi(mini(_upgrade_cap(s), _workers(s).size() / 2), 0, ASSIST_MAX)

## What the colony's rooms, caste and landmarks have paid for, before the ants are counted.
static func _upgrade_cap(s: Variant) -> int:
	var cap := BASE_ASSIST
	var rooms = s.get('colony_rooms') if s is Object else (s.get('colony_rooms', {}) if s is Dictionary else {})
	if rooms is Dictionary:
		cap += int(rooms.get('brood', 0))
	var mut = s.get('mutations') if s is Object else (s.get('mutations', {}) if s is Dictionary else {})
	if mut is Dictionary:
		cap += int(mut.get('caste_guard', 0))
	var marks = s.get('landmarks') if s is Object else (s.get('landmarks', {}) if s is Dictionary else {})
	if marks is Dictionary and bool(marks.get('squad_bonus', false)):
		cap += 1
	return clampi(cap, BASE_ASSIST, ASSIST_MAX)

## A squad that came back short because the colony is short says so. A player told the wrong reason goes
## looking in the wrong place, and the upgrade is not what is missing.
static func short_of_ants(s: Variant) -> bool:
	return _workers(s).size() / 2 < _upgrade_cap(s)

## How many ants are actually answering, against what the rooms and caste have paid for. The number is the
## whole point of the cap: four helpers deal 12.8 damage a second and two deal 6.4, so a player who cannot
## see the count reads a slow fight as bad luck. It is also the one place the short colony shows itself
## without being ordered: 2/4 on the button says the colony is what is missing, not the upgrade.
static func count_text(s: Variant) -> String:
	var allow := _upgrade_cap(s)
	var answering := int(_state(s).get('assist', 0))
	return '%d/%d' % [answering, allow]

static func _announce(s: Variant) -> void:
	if not (s is Object) or not s.has_method('say'):
		return
	if short_of_ants(s):
		s.say('sq_short_colony')

## The helpers for this frame, picked the nearest-first way it always was. `keep` is who was already out on a
## committed order: if the cap fell below that number, the surplus stays out rather than being yanked home
## mid-trip. A stable cap changes nothing, so the ambient assist keeps rotating and no ant is pinned.
static func _pick_assist(s: Variant, dest: Vector2, limit: float, keep: Array = []) -> Array:
	var workers := _workers(s)
	var cap := _assist_cap(s)
	var limit2 := limit * limit
	var best_d: Array = []
	var best_i: Array = []
	best_d.resize(cap)
	best_i.resize(cap)
	var filled := 0
	for i in workers.size():
		var w = workers[i]
		if not w is Dictionary or not w.has('at') or not (w.at is Vector2):
			continue
		var id := int(w.get('id', -1))
		if id < 0:
			continue
		if bool(w.get('load', false)):
			continue
		if String(w.get('mission', '')) in ['haul', 'team', 'eco']:
			continue
		if _owned_elsewhere(s, id):
			continue
		var d2: float = (w.at as Vector2).distance_squared_to(dest)
		if d2 > limit2:
			continue
		if filled < cap:
			var slot := filled
			filled += 1
			while slot > 0 and d2 < float(best_d[slot - 1]):
				best_d[slot] = best_d[slot - 1]
				best_i[slot] = best_i[slot - 1]
				slot -= 1
			best_d[slot] = d2
			best_i[slot] = id
		# A cap of zero is a colony of one: nobody answers, and the walk below must not read best_d[-1].
		# It did, every frame a worker stood in reach, so a single-ant colony ran on an engine error.
		elif cap > 0 and d2 < float(best_d[cap - 1]):
			var slot2 := cap - 1
			while slot2 > 0 and d2 < float(best_d[slot2 - 1]):
				best_d[slot2] = best_d[slot2 - 1]
				best_i[slot2] = best_i[slot2 - 1]
				slot2 -= 1
			best_d[slot2] = d2
			best_i[slot2] = id
	var out: Array = []
	for k in filled:
		out.append(int(best_i[k]))
	if keep.size() <= cap:
		return out
	# The cap fell under the squad that is already out: the surplus stays out. Only the cap shrinking can do
	# this, never a worker walking away, so a helper is never pinned to a trip it has left.
	for k in keep:
		var id2 := int(k)
		if out.has(id2):
			continue
		var kept := _by_id(s, id2)
		if kept.is_empty() or bool(kept.get('load', false)):
			continue
		out.append(id2)
	return out
static func _move_worker(w: Dictionary, dest: Vector2, dt: float, speed: float) -> void:
	var pos: Vector2 = w.at
	w['at'] = pos.move_toward(dest, speed * dt)
static func auto_assist(s: Variant) -> int:
	# Nearby idle workers peel off to help if a threat or loot is already close.
	var d := _state(s)
	if String(d.get('order', 'follow')) != 'follow':
		return int(d.get('assist', 0))
	var threat := nearest_threat(s)
	if String(threat.kind) != '' and float(threat.dist) <= 5.5:
		d['order'] = 'attack'
		_set_target(d, String(threat.kind), float(threat.x), float(threat.z))
		return 0
	var loot := nearest_loot(s)
	var cargo = s.get('cargo') if not (s is Dictionary) else s.get('cargo', '')
	if String(cargo) == '' and String(loot.kind) != '' and float(loot.dist) <= 3.4:
		d['order'] = 'carry'
		_set_target(d, String(loot.kind), float(loot.x), float(loot.z))
	return int(d.get('assist', 0))
static func step(s: Variant, dt: float, live: bool) -> void:
	if s == null or dt <= 0.0 or not is_finite(dt):
		return
	var d := _state(s)
	d['hitstop'] = maxf(0.0, float(d.get('hitstop', 0.0)) - dt)
	d['haptic'] = maxf(0.0, float(d.get('haptic', 0.0)) - dt)
	d['order_age'] = float(d.get('order_age', 0.0)) + dt
	if float(d.order_age) > 8.0 and String(d.order) != 'follow':
		d['order'] = 'follow'
		d['target_kind'] = ''
	var workers := _workers(s)
	_clear_squad_flags(workers)
	if not live:
		d['assist'] = 0
		return
	auto_assist(s)
	var p := _player(s)
	var order := String(d.get('order', 'follow'))
	var dest := p
	var limit := FOLLOW_RANGE
	var speed := 2.6
	if order == 'attack':
		dest = Vector2(float(d.target_x), float(d.target_z))
		limit = 14.0
		speed = 3.4
	elif order == 'carry':
		dest = Vector2(float(d.target_x), float(d.target_z))
		limit = 14.0
		speed = 3.0
		var muts = s.get('mutations') if s is Object else (s.get('mutations', {}) if s is Dictionary else {})
		if muts is Dictionary:
			speed *= 1.0 + 0.22 * float(muts.get('caste_scout', 0))
	elif order == 'rally':
		dest = Vector2(float(d.target_x), float(d.target_z))
		limit = RALLY_RANGE
		speed = 3.6
	else:
		dest = p
		limit = 4.2
		speed = 2.2
	# A committed order keeps the helpers it already sent out; the ambient follow assist re-picks every frame,
	# because those helpers are only ever "nearby", and pinning them would keep four ants off the colony's
	# own work forever.
	var keep: Array = d.get('helpers', []) if order != 'follow' else []
	var ids := _pick_assist(s, dest if order != 'follow' else p, limit, keep)
	d['helpers'] = ids
	d['assist'] = ids.size()
	for id in ids:
		var w: Dictionary = _by_id(s, int(id))
		if w.is_empty():
			continue
		# Only committed orders take a worker off the sugar brain; follow stays advisory.
		w['squad'] = order != 'follow'
		var hold := dest
		if order == 'follow':
			var slot := float(int(id) % 4) * 0.7
			hold = p + Vector2(cos(slot), sin(slot)) * 1.35
		_move_worker(w, hold, dt, speed)
	if order == 'attack' and String(d.target_kind) != '':
		_assist_attack(s, dest, dt)
	elif order == 'carry':
		_assist_carry(s, dest)
static func _assist_attack(s: Variant, dest: Vector2, dt: float) -> void:
	var eco := _eco(s)
	var workers := _workers(s)
	var helpers := 0
	for w in workers:
		if w is Dictionary and bool(w.get('squad', false)) and (w.at as Vector2).distance_squared_to(dest) <= ATTACK_RANGE * ATTACK_RANGE:
			helpers += 1
	if helpers <= 0:
		return
	var kind := String(_state(s).get('target_kind', ''))
	var dmg := float(helpers) * 3.2 * dt
	var muts = s.get('mutations') if s is Object else (s.get('mutations', {}) if s is Dictionary else {})
	if muts is Dictionary:
		dmg += float(helpers) * 1.1 * float(muts.get('caste_guard', 0)) * dt
	var rooms = s.get('colony_rooms') if s is Object else (s.get('colony_rooms', {}) if s is Dictionary else {})
	if rooms is Dictionary:
		dmg += 1.4 * float(rooms.get('barracks', 0)) * dt
	if kind == 'spider' and eco.has('js_hp'):
		eco['js_hp'] = maxf(0.0, float(eco.js_hp) - dmg)
	elif kind == 'wasp' and eco.has('wasp_hp'):
		eco['wasp_hp'] = maxf(0.0, float(eco.wasp_hp) - dmg * 0.8)
	elif kind == 'centipede' and eco.has('centipede_hp'):
		eco['centipede_hp'] = maxf(0.0, float(eco.centipede_hp) - dmg)
static func _assist_carry(s: Variant, dest: Vector2) -> void:
	var cargo = s.get('cargo') if not (s is Dictionary) else s.get('cargo', '')
	if String(cargo) != '':
		return
	var workers := _workers(s)
	var ready := false
	for w in workers:
		if w is Dictionary and bool(w.get('squad', false)) and (w.at as Vector2).distance_squared_to(dest) <= CARRY_RANGE * CARRY_RANGE:
			ready = true
			break
	if not ready:
		return
	var p := _player(s)
	if p.distance_squared_to(dest) > 3.8 * 3.8:
		return
	if s is Dictionary:
		return
	# Nudge a nearby loose item into pickup range so the existing interact path can finish the carry.
	var items = s.get('items')
	if items is Array:
		for it in items:
			if it is Dictionary and it.get('at') is Vector2 and (it.at as Vector2).distance_squared_to(dest) <= 0.16:
				it['at'] = p + (it.at - p).limit_length(1.2)
				juice(s, 'pickup', 0.1)
				return
