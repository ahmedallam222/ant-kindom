extends RefCounted
# Upgradeable underground chambers with autonomous worker production.
const Expedition = preload('res://src/Expedition.gd')
const ROOMS := ['fungus', 'aphid', 'brood', 'barracks']
const MAX_LEVEL := 3
const FUNGUS_INTERVAL := 12.0
const APHID_INTERVAL := 14.0
const ROOM_POS := {
	'fungus': Vector2(-4.2, 3.1),
	'aphid': Vector2(-1.2, 3.8),
	'brood': Vector2(1.8, 3.6),
	'barracks': Vector2(4.4, -3.2),
}

static func make() -> Dictionary:
	return {
		'fungus': 0,
		'aphid': 0,
		'brood': 0,
		'barracks': 0,
		'fungus_timer': 0.0,
		'aphid_timer': 0.0,
		'food': 0,
		'honeydew': 0,
		'worker_phase': 0.0,
		'haul_progress': 0.0,
		'tended': 0,
		'raid_ready': 0.0,
	}

static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(make().keys()):
		return false
	for k: String in ROOMS:
		if not d[k] is int or int(d[k]) < 0 or int(d[k]) > MAX_LEVEL:
			return false
	for k: String in ['fungus_timer', 'aphid_timer', 'worker_phase', 'haul_progress', 'raid_ready']:
		if not d[k] is float or not is_finite(d[k]) or d[k] < 0.0:
			return false
	for k: String in ['food', 'honeydew', 'tended']:
		if not d[k] is int or int(d[k]) < 0 or int(d[k]) > 1 << 20:
			return false
	return true

static func ensure(d: Dictionary) -> void:
	var fresh := make()
	for k in fresh:
		if not d.has(k):
			d[k] = fresh[k]
	for k: String in ROOMS:
		d[k] = clampi(int(d.get(k, 0)), 0, MAX_LEVEL)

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
	var d = _get_val(s, 'colony_rooms', null)
	if not d is Dictionary:
		d = make()
		_set_val(s, 'colony_rooms', d)
	ensure(d)
	return d

static func cost_for(room: String, level: int) -> Dictionary:
	var n := level + 1
	match room:
		'fungus':
			# The first rank is the one that has to arrive early: before a farm exists the colony is fed
			# by hand, and the nearest two-ration site is 24 s of running away. Ranks two and three are
			# not discounted, so the curve still has somewhere to go.
			return {'stocks': 2 if level == 0 else 2 + n, 'golden_nectar': n, 'rare_chitin': 0, 'spider_silk': 0, 'royal_jelly': 0}
		'aphid':
			return {'stocks': 2 + n, 'golden_nectar': n, 'rare_chitin': 0, 'spider_silk': n, 'royal_jelly': 0}
		'brood':
			return {'stocks': 3 + n, 'golden_nectar': 0, 'rare_chitin': n, 'spider_silk': 0, 'royal_jelly': n}
		'barracks':
			return {'stocks': 3 + n, 'golden_nectar': 0, 'rare_chitin': n + 1, 'spider_silk': 0, 'royal_jelly': 0}
	return {'stocks': 99, 'golden_nectar': 99, 'rare_chitin': 99, 'spider_silk': 99, 'royal_jelly': 99}

# What the next rank actually costs, which is not always cost_for: the first fungus and aphid rank
# are built from nest stocks alone so a new colony is not soft-locked. The screen and the charge read
# this same function, so the row cannot promise one price and take another.
static func effective_cost(s: Variant, room: String) -> Dictionary:
	var level := int(blob(s).get(room, 0))
	if level >= MAX_LEVEL:
		return {'stocks': 0, 'golden_nectar': 0, 'rare_chitin': 0, 'spider_silk': 0, 'royal_jelly': 0}
	var cost := cost_for(room, level)
	if level == 0 and room in ['fungus', 'aphid']:
		cost['golden_nectar'] = 0
		cost['rare_chitin'] = 0
		cost['spider_silk'] = 0
		cost['royal_jelly'] = 0
	return cost

# Whether the next rank can be paid for right now, by the same two rules upgrade() charges with.
static func can_afford(s: Variant, room: String) -> bool:
	if room not in ROOMS:
		return false
	if int(blob(s).get(room, 0)) >= MAX_LEVEL:
		return false
	var cost := effective_cost(s, room)
	if int(_get_val(s, 'stocks', 0)) < int(cost.stocks):
		return false
	var loot := {
		'golden_nectar': int(cost.golden_nectar),
		'rare_chitin': int(cost.rare_chitin),
		'spider_silk': int(cost.spider_silk),
		'royal_jelly': int(cost.royal_jelly),
	}
	return Expedition.has_banked(s, loot)

static func upgrade(s: Variant, room: String) -> bool:
	if room not in ROOMS:
		return false
	var d := blob(s)
	var level := int(d.get(room, 0))
	if level >= MAX_LEVEL:
		return false
	var cost := effective_cost(s, room)
	var stocks := int(_get_val(s, 'stocks', 0))
	if stocks < int(cost.stocks):
		return false
	var loot_cost := {
		'golden_nectar': int(cost.golden_nectar),
		'rare_chitin': int(cost.rare_chitin),
		'spider_silk': int(cost.spider_silk),
		'royal_jelly': int(cost.royal_jelly),
	}
	var loot_needed := int(loot_cost.golden_nectar) + int(loot_cost.rare_chitin) + int(loot_cost.spider_silk) + int(loot_cost.royal_jelly)
	if loot_needed > 0 and not Expedition.spend_banked(s, loot_cost):
		return false
	_set_val(s, 'stocks', stocks - int(cost.stocks))
	d = blob(s)
	d[room] = level + 1
	_set_val(s, 'colony_rooms', d)
	if s is Object and s.has_method('say'):
		s.say('cr_' + room, 'pop')
	return true

static func collect_food(s: Variant) -> int:
	var d := blob(s)
	var n := int(d.food) + int(d.honeydew)
	if n <= 0:
		return 0
	d['food'] = 0
	d['honeydew'] = 0
	_set_val(s, 'stocks', int(_get_val(s, 'stocks', 0)) + n)
	_set_val(s, 'colony_rooms', d)
	if s is Object and s.has_method('say'):
		s.say('cr_collect', 'pop')
	return n

static func squad_bonus(s: Variant) -> int:
	return int(blob(s).get('brood', 0))

static func recovery_mult(s: Variant) -> float:
	return 1.0 + 0.18 * float(blob(s).get('brood', 0))

static func guard_bonus(s: Variant) -> float:
	return 1.4 * float(blob(s).get('barracks', 0))

static func nearest_room(s: Variant) -> String:
	if not bool(_get_val(s, 'inside', false)) or int(_get_val(s, 'zone', 0)) != 0:
		return ''
	var p: Vector2 = _get_val(s, 'p', Vector2.ZERO)
	if not (p is Vector2):
		return ''
	var best := ''
	var best_d := 1.85
	for room: String in ROOMS:
		var dist: float = p.distance_to(ROOM_POS[room])
		if dist < best_d:
			best_d = dist
			best = room
	return best

static func action(s: Variant) -> String:
	if not bool(_get_val(s, 'inside', false)):
		return ''
	var d := blob(s)
	if int(d.food) + int(d.honeydew) > 0 and _player_near_store(s):
		return 'cr_collect'
	var room := nearest_room(s)
	if room == '':
		return ''
	if int(d.get(room, 0)) < MAX_LEVEL:
		return 'cr_upgrade_' + room
	return 'cr_inspect_' + room

static func _player_near_store(s: Variant) -> bool:
	var p: Vector2 = _get_val(s, 'p', Vector2.ZERO)
	return p is Vector2 and p.distance_to(Vector2(-3, 1)) <= 2.2

static func act(s: Variant, key: String) -> bool:
	if key == 'cr_collect':
		return collect_food(s) > 0
	if key.begins_with('cr_upgrade_'):
		return upgrade(s, key.substr(11))
	if key.begins_with('cr_inspect_'):
		if s is Object and s.has_method('say'):
			s.say(key, 'pop')
		return true
	return false

static func step(s: Variant, dt: float, rain: bool) -> void:
	if s == null or dt <= 0.0 or not is_finite(dt):
		return
	var d := blob(s)
	d['worker_phase'] = fposmod(float(d.worker_phase) + dt * 0.7, TAU)
	var workers = _get_val(s, 'workers', [])
	var crew := 0
	if workers is Array:
		crew = workers.size()
	var labor := 1.0 + 0.08 * float(mini(crew, 10))
	# Visible haul loop: workers shuttle forage into fungus stores.
	if int(d.fungus) > 0:
		d['haul_progress'] = float(d.haul_progress) + dt * labor * (0.55 + 0.2 * float(d.fungus))
		while float(d.haul_progress) >= 8.0:
			d['haul_progress'] = float(d.haul_progress) - 8.0
			d['tended'] = int(d.tended) + 1
			var stocks := int(_get_val(s, 'stocks', 0))
			if stocks > 0:
				_set_val(s, 'stocks', stocks - 1)
				d['fungus_timer'] = float(d.fungus_timer) + 4.0
	var fungus_lv := int(d.fungus)
	if fungus_lv > 0:
		var rate := 0.55 if rain else 1.0
		# The farm's output is a function of the farm, not of how many ants the colony has. It used to
		# grow with the crew, which meant the same thing that created the colony's appetite also
		# answered it: success cancelled the pressure out, and "another worker or a farm upgrade" was
		# not a real choice because a worker did both. A worker adds appetite now; a farm adds food.
		# Only investing in the farm keeps the two level.
		d['fungus_timer'] = float(d.fungus_timer) + dt * rate
		var need := FUNGUS_INTERVAL / float(fungus_lv)
		while float(d.fungus_timer) >= need:
			d['fungus_timer'] = float(d.fungus_timer) - need
			d['food'] = int(d.food) + fungus_lv
	var aphid_lv := int(d.aphid)
	if aphid_lv > 0:
		var rate2 := 0.5 if rain else 1.0
		d['aphid_timer'] = float(d.aphid_timer) + dt * rate2
		var need2 := APHID_INTERVAL / float(aphid_lv)
		while float(d.aphid_timer) >= need2:
			d['aphid_timer'] = float(d.aphid_timer) - need2
			d['honeydew'] = int(d.honeydew) + aphid_lv
	if int(d.barracks) > 0:
		d['raid_ready'] = minf(100.0, float(d.raid_ready) + dt * (1.2 + float(d.barracks)))
	# Brood nursery speeds worker recovery by topping energy while the player is home.
	if int(d.brood) > 0 and bool(_get_val(s, 'inside', false)):
		var energy := float(_get_val(s, 'energy', 100.0))
		_set_val(s, 'energy', minf(100.0, energy + 3.0 * float(d.brood) * dt * recovery_mult(s)))
	_set_val(s, 'colony_rooms', d)
