extends RefCounted
# Living aphid herds on plants: tend, harvest honeydew, defend against raids.
const Night = preload('res://src/NightCycle.gd')
const Life = preload('res://src/ColonyLife.gd')
const SITES: Array[Vector2] = [
	Vector2(-8.0, 6.5),
	Vector2(-40.0, -70.0),
	Vector2(132.0, 52.0),
]
static func make_herd(i: int) -> Dictionary:
	var at: Vector2 = SITES[i]
	return {
		'x': at.x,
		'z': at.y,
		'count': 3 + i,
		'honeydew': 0.0,
		'tended': 0.0,
		'raid': 0.0,
		'hp': 10.0,
	}
static func make() -> Array:
	var herds: Array = []
	for i in SITES.size():
		herds.append(make_herd(i))
	return herds
static func valid_herd(h: Variant) -> bool:
	if not h is Dictionary or not h.has_all(['x', 'z', 'count', 'honeydew', 'tended', 'raid', 'hp']):
		return false
	if not h.count is int or h.count < 0 or h.count > 12:
		return false
	for k: String in ['x', 'z', 'honeydew', 'tended', 'raid', 'hp']:
		if not h[k] is float or not is_finite(h[k]):
			return false
	if float(h.honeydew) < 0.0 or float(h.hp) < 0.0:
		return false
	return true
static func valid(herds: Variant) -> bool:
	if not herds is Array or herds.size() != SITES.size():
		return false
	for h in herds:
		if not valid_herd(h):
			return false
	return true
static func _player(s: Variant) -> Vector2:
	if s is Dictionary:
		var p = s.get('p', Vector2.ZERO)
		return p if p is Vector2 else Vector2.ZERO
	var q = s.get('p')
	return q if q is Vector2 else Vector2.ZERO
static func nearest(s: Variant, herds: Array) -> int:
	var p := _player(s)
	var best := -1
	var limit := 2.3
	for i in herds.size():
		var h: Dictionary = herds[i]
		var d := p.distance_to(Vector2(float(h.x), float(h.z)))
		if d < limit:
			limit = d
			best = i
	return best
static func action(s: Variant, herds: Array) -> String:
	var i := nearest(s, herds)
	if i < 0:
		return ''
	var h: Dictionary = herds[i]
	if float(h.honeydew) >= 1.0:
		return 'ah_harvest'
	return 'ah_tend'
static func tend(s: Variant, herds: Array) -> bool:
	var i := nearest(s, herds)
	if i < 0:
		return false
	var h: Dictionary = herds[i]
	h['tended'] = minf(24.0, float(h.tended) + 10.0)
	h['count'] = mini(12, int(h.count) + (1 if float(h.tended) >= 10.0 and int(h.count) < 8 else 0))
	h['hp'] = minf(10.0, float(h.hp) + 1.5)
	return true
static func harvest(s: Variant, herds: Array) -> int:
	var i := nearest(s, herds)
	if i < 0:
		return 0
	var h: Dictionary = herds[i]
	var amt := int(floor(float(h.honeydew)))
	if amt <= 0:
		return 0
	h['honeydew'] = float(h.honeydew) - float(amt)
	if s is Dictionary:
		if s.has('life') and s.life is Dictionary:
			s.life['honeydew'] = int(s.life.get('honeydew', 0)) + amt
		elif s.has('honeydew'):
			s['honeydew'] = int(s.get('honeydew', 0)) + amt
	else:
		s.life['honeydew'] = int(s.life.get('honeydew', 0)) + amt
	return amt
static func defend(herds: Array, guard: Vector2, radius: float = 4.0) -> int:
	var saved := 0
	for h in herds:
		if not h is Dictionary:
			continue
		if Vector2(float(h.x), float(h.z)).distance_to(guard) <= radius and float(h.raid) > 0.0:
			h['raid'] = maxf(0.0, float(h.raid) - 1.4)
			saved += 1
	return saved
static func step(s: Variant, herds: Array, dt: float, live: bool, eco: Dictionary) -> void:
	if dt <= 0.0 or not is_finite(dt) or herds.is_empty():
		return
	var secs := 90.0
	var challenge := 1
	var rain := false
	if s is Dictionary:
		secs = float(s.get('seconds', 90.0))
		challenge = int(s.get('challenge', 1))
		rain = bool(s.get('rain_on', false))
	else:
		secs = float(s.get('seconds'))
		challenge = int(s.get('challenge'))
		if s.has_method('rain'):
			rain = bool(s.rain())
	var ni := Night.info(secs, challenge)
	var night := String(ni.phase) in ['dusk', 'night']
	var p := _player(s)
	var wasp := Vector2(float(eco.get('wasp_x', 0.0)), float(eco.get('wasp_z', 0.0)))
	var army_on := bool(eco.get('army_active', false))
	var army := Vector2(float(eco.get('army_x', 0.0)), float(eco.get('army_z', 0.0)))
	for h in herds:
		if not h is Dictionary:
			continue
		h['tended'] = maxf(0.0, float(h.tended) - dt * 0.15)
		var rate := 0.22 * float(h.count) * (1.35 if float(h.tended) > 0.0 else 1.0)
		if rain:
			rate *= 0.55
		if night:
			rate *= 0.7
		h['honeydew'] = minf(8.0, float(h.honeydew) + rate * dt)
		var at := Vector2(float(h.x), float(h.z))
		var threatened := wasp.distance_to(at) <= 4.2 or (army_on and army.distance_to(at) <= 4.5)
		var guarded := live and p.distance_to(at) <= 4.0
		if live:
			var workers = s.get('workers') if not (s is Dictionary) else s.get('workers', [])
			if workers is Array:
				for w in workers:
					if w is Dictionary and w.get('at') is Vector2 and (w.at as Vector2).distance_to(at) <= 3.2:
						guarded = true
						h['tended'] = minf(24.0, float(h.tended) + dt * 0.8)
		if threatened and not guarded:
			h['raid'] = float(h.raid) + dt
			if float(h.raid) >= 3.5:
				h['raid'] = 0.0
				h['count'] = maxi(0, int(h.count) - 1)
				h['hp'] = maxf(0.0, float(h.hp) - 2.0)
				h['honeydew'] = maxf(0.0, float(h.honeydew) - 1.0)
		elif guarded:
			h['raid'] = maxf(0.0, float(h.raid) - dt * 1.6)
		if int(h.count) <= 0:
			h['honeydew'] = 0.0
