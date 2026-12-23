extends RefCounted
# Living rival-colony territory: contested sectors, patrols, convoys, counter-raids, capture perks.
const Squad = preload('res://src/Squad.gd')
const Expedition = preload('res://src/Expedition.gd')
const SECTORS := ['red_gate', 'forest_watch', 'river_ford', 'desert_well', 'marsh_reed', 'cliff_pass']
const HOMES := {
	'red_gate': Vector2(22.0, -12.0),
	'forest_watch': Vector2(-18.0, -55.0),
	'river_ford': Vector2(88.0, 12.0),
	'desert_well': Vector2(18.0, 58.0),
	'marsh_reed': Vector2(132.0, 52.0),
	'cliff_pass': Vector2(-140.0, -58.0),
}
const RADIUS := 9.5
const OWNERS := ['player', 'red', 'contested']

static func _sector(id: String, owner: String, influence: float) -> Dictionary:
	var home: Vector2 = HOMES[id]
	return {
		'id': id,
		'owner': owner,
		'influence': influence,
		'patrol_x': home.x + 1.4,
		'patrol_z': home.y - 1.1,
		'convoy_x': home.x - 2.0,
		'convoy_z': home.y + 1.6,
		'convoy_t': 0.0,
		'raid_t': 0.0,
		'captured': owner == 'player',
	}

static func make() -> Dictionary:
	var sectors := {}
	for id: String in SECTORS:
		var owner := 'red' if id in ['red_gate', 'forest_watch', 'river_ford', 'marsh_reed'] else 'contested'
		var inf := 0.18 if owner == 'red' else 0.48
		sectors[id] = _sector(id, owner, inf)
	return {
		'sectors': sectors,
		'owned': 0,
		'raids': 0,
		'captures': 0,
		'haul_mult': 1.0,
		'safe_mult': 1.0,
		'loot_bonus': 0,
		'contest_t': 0.0,
	}

static func _sector_ok(d: Variant, id: String) -> bool:
	if not d is Dictionary:
		return false
	if String(d.get('id', '')) != id:
		return false
	if not d.get('owner') is String or String(d.owner) not in OWNERS:
		return false
	if not d.get('influence') is float or not is_finite(float(d.influence)):
		return false
	if float(d.influence) < 0.0 or float(d.influence) > 1.0:
		return false
	for k: String in ['patrol_x', 'patrol_z', 'convoy_x', 'convoy_z', 'convoy_t', 'raid_t']:
		if not d.get(k) is float or not is_finite(float(d[k])):
			return false
	if float(d.convoy_t) < 0.0 or float(d.raid_t) < 0.0:
		return false
	if not d.get('captured') is bool:
		return false
	return true

static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(make().keys()):
		return false
	if not d.sectors is Dictionary:
		return false
	for id: String in SECTORS:
		if not _sector_ok(d.sectors.get(id, {}), id):
			return false
	if not d.owned is int or int(d.owned) < 0 or int(d.owned) > SECTORS.size():
		return false
	if not d.raids is int or int(d.raids) < 0:
		return false
	if not d.captures is int or int(d.captures) < 0:
		return false
	if not d.loot_bonus is int or int(d.loot_bonus) < 0:
		return false
	for k: String in ['haul_mult', 'safe_mult']:
		if not d.get(k) is float or not is_finite(float(d[k])) or float(d[k]) < 0.5:
			return false
	if not d.get('contest_t') is float or not is_finite(float(d.contest_t)) or float(d.contest_t) < 0.0:
		return false
	return true

static func ensure(d: Dictionary) -> void:
	var fresh := make()
	for k in fresh:
		if k == 'sectors':
			continue
		if not d.has(k):
			d[k] = fresh[k]
	if not d.get('sectors') is Dictionary:
		d['sectors'] = fresh.sectors.duplicate(true)
	else:
		for id: String in SECTORS:
			if not d.sectors.get(id) is Dictionary:
				d.sectors[id] = fresh.sectors[id].duplicate(true)
			else:
				for k in fresh.sectors[id]:
					if not d.sectors[id].has(k):
						d.sectors[id][k] = fresh.sectors[id][k]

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
	var d = _get_val(s, 'territory', null)
	if not d is Dictionary:
		d = make()
		_set_val(s, 'territory', d)
	ensure(d)
	return d

static func _player(s: Variant) -> Vector2:
	var p = _get_val(s, 'p', Vector2.ZERO)
	return p if p is Vector2 else Vector2.ZERO

static func _squad_order(s: Variant) -> String:
	var q = _get_val(s, 'squad', {})
	if q is Dictionary:
		return String(q.get('order', 'follow'))
	return 'follow'

static func home_of(id: String) -> Vector2:
	return HOMES.get(id, Vector2.ZERO)

static func sector_at(s: Variant, q: Vector2 = Vector2.INF) -> String:
	var p := q if q != Vector2.INF else _player(s)
	var best := ''
	var best_d2 := RADIUS * RADIUS
	for id: String in SECTORS:
		var dist2 := p.distance_squared_to(home_of(id))
		if dist2 <= best_d2:
			best_d2 = dist2
			best = id
	return best

static func owned_count(d: Dictionary) -> int:
	var n := 0
	for id: String in SECTORS:
		if String(d.sectors[id].owner) == 'player':
			n += 1
	return n

static func refresh_perks(d: Dictionary) -> void:
	var n := owned_count(d)
	d['owned'] = n
	d['haul_mult'] = 1.0 + 0.08 * float(n)
	d['safe_mult'] = maxf(0.55, 1.0 - 0.07 * float(n))
	d['loot_bonus'] = n

static func haul_mult(s: Variant) -> float:
	return float(blob(s).get('haul_mult', 1.0))

static func safer(s: Variant) -> bool:
	var id := sector_at(s)
	if id == '':
		return false
	return String(blob(s).sectors[id].owner) == 'player'

static func _say(s: Variant, key: String) -> void:
	if s is Object and s.has_method('say'):
		s.say(key, 'bell')

static func press(s: Variant, id: String, amount: float) -> void:
	var d := blob(s)
	if id not in SECTORS:
		return
	var sec: Dictionary = d.sectors[id]
	sec['influence'] = clampf(float(sec.influence) + amount, 0.0, 1.0)
	if float(sec.influence) >= 0.86 and String(sec.owner) != 'player':
		sec['owner'] = 'player'
		sec['captured'] = true
		sec['raid_t'] = 10.0
		d['captures'] = int(d.captures) + 1
		_say(s, 'tw_capture')
		if s is Object and s.has_method('fact'):
			s.fact('tw_perk')
		Expedition.add_haul(s, 'rare_chitin', 1)
	elif float(sec.influence) <= 0.14 and String(sec.owner) == 'player':
		sec['owner'] = 'red'
		sec['captured'] = false
		_say(s, 'tw_lost')
	elif float(sec.influence) > 0.14 and float(sec.influence) < 0.86:
		sec['owner'] = 'contested'
	d.sectors[id] = sec
	refresh_perks(d)
	_set_val(s, 'territory', d)

static func on_squad_order(s: Variant) -> void:
	var order := _squad_order(s)
	if order not in ['attack', 'rally']:
		return
	var id := sector_at(s)
	if id == '':
		return
	press(s, id, 0.16 if order == 'attack' else 0.11)
	var d := blob(s)
	d['contest_t'] = 8.0
	_set_val(s, 'territory', d)
	Squad.juice(s, 'hit', 0.1)

static func step(s: Variant, dt: float, live: bool) -> void:
	if s == null or dt <= 0.0 or not is_finite(dt):
		return
	var d := blob(s)
	d['contest_t'] = maxf(0.0, float(d.get('contest_t', 0.0)) - dt)
	var secs := float(_get_val(s, 'seconds', 0.0))
	var p := _player(s)
	for i in SECTORS.size():
		var id: String = SECTORS[i]
		if not d.sectors.get(id) is Dictionary:
			continue
		var sec: Dictionary = d.sectors[id]
		var home := home_of(id)
		sec['patrol_x'] = home.x + sin(secs * 0.31 + float(i)) * 3.4
		sec['patrol_z'] = home.y + cos(secs * 0.27 + float(i)) * 2.8
		sec['convoy_t'] = float(sec.convoy_t) + dt
		var loop := fposmod(float(sec.convoy_t), 18.0) / 18.0
		sec['convoy_x'] = home.x + lerpf(-4.5, 4.5, loop)
		sec['convoy_z'] = home.y + sin(loop * TAU) * 1.8
		# Patrols only bite after an explicit Attack/Rally, never from auto-assist.
		if live and float(d.get('contest_t', 0.0)) > 0.0 and p.distance_squared_to(Vector2(float(sec.patrol_x), float(sec.patrol_z))) <= 1.7 * 1.7:
			if String(sec.owner) != 'player':
				var hp := float(_get_val(s, 'hp', 100.0))
				var floor_hp := 1.0
				if s is Object and s.has_method('hp_floor'):
					floor_hp = float(s.hp_floor())
				_set_val(s, 'hp', maxf(floor_hp, hp - 3.5 * dt * float(d.get('safe_mult', 1.0))))
		if float(sec.raid_t) > 0.0:
			sec['raid_t'] = maxf(0.0, float(sec.raid_t) - dt)
			if float(sec.raid_t) <= 0.0 and String(sec.owner) == 'player':
				# Counter-raid: reds push influence back unless the player holds the sector.
				var hold := live and p.distance_squared_to(home) <= RADIUS * RADIUS
				sec['influence'] = clampf(float(sec.influence) - (0.08 if hold else 0.22), 0.0, 1.0)
				d['raids'] = int(d.raids) + 1
				if live:
					_say(s, 'tw_raid')
				if float(sec.influence) < 0.5:
					sec['owner'] = 'contested'
					sec['captured'] = false
		elif String(sec.owner) == 'red' and live:
			sec['influence'] = clampf(float(sec.influence) - 0.01 * dt, 0.0, 1.0)
		d.sectors[id] = sec
	refresh_perks(d)
	_set_val(s, 'territory', d)

static func summary(s: Variant) -> Array:
	var d := blob(s)
	var rows: Array = []
	for id: String in SECTORS:
		var sec: Dictionary = d.sectors[id]
		rows.append({
			'id': id,
			'owner': String(sec.owner),
			'influence': float(sec.influence),
		})
	return rows
