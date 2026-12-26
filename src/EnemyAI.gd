extends RefCounted
# Independent enemy brains: patrol, react to the player, separate from each other.
# Pure data in/out: reads s.p/s.inside/s.deep/s.zone/s.caravan, writes s.atlas['enemies'].

const CFG := {
	'red': {'n': 2, 'speed': 1.25, 'aggro': 6.0, 'reach': 0.9, 'dmg': 6.0, 'cool': 1.8, 'run': 1.9, 'sep': 0.62, 'patrol': 4.2, 'hit': 0.9},
	'guard': {'n': 2, 'speed': 1.0, 'aggro': 5.0, 'reach': 1.0, 'dmg': 9.0, 'cool': 2.4, 'run': 1.7, 'sep': 0.55, 'patrol': 1.3, 'hit': 0.9},
}
const ORDER := ['red', 'guard']
const POSTS := [Vector2(1.7, -3.5), Vector2(-1.7, -3.5)]
const LOSE := 1.7
const WP_WAIT := 0.8
const ARRIVE := 0.45
const LEASH := 2.4
const SEP_PUSH := 2.6
const HOME_ARRIVE := 0.4
const WINDUP := 0.2
const NEST := Vector2(0.0, 18.0)

static func make_one(kind: String, at: Vector2, home: Vector2, id: String, indoor: bool, i: int) -> Dictionary:
	var route: Array[Vector2] = []
	var radius: float = float(CFG[kind]['patrol'])
	for k in range(4):
		var a: float = float(i) * 0.7 + float(k) * PI * 0.5
		route.append(home + Vector2(cos(a), sin(a)) * radius)
	return {
		'id': id,
		'kind': kind,
		'indoor': indoor,
		'at': at,
		'home': home,
		'route': route,
		'wp': 0,
		't': 0.0,
		'cool': 0.0,
		'mode': 'patrol',
		'dir': Vector2(0.0, -1.0),
		'spd': 0.0,
		'alert': 0.0,
	}

static func ensure(s: Variant) -> Array:
	if s == null or not (s.atlas is Dictionary):
		return []
	var list: Array = s.atlas.get('enemies', [])
	if list is Array and list.size() > 0 and list[0] is Dictionary:
		var first: Dictionary = list[0]
		if first.has('kind') and first.has('at') and first.has('route'):
			return list
	var fresh: Array = []
	for kind in ORDER:
		var n: int = int(CFG[kind]['n'])
		for i in range(n):
			var at: Vector2
			var home: Vector2
			var indoor: bool
			var id: String
			if String(kind) == 'red':
				var base: Vector2 = s.caravan if s.get('caravan') is Vector2 else Vector2.ZERO
				at = base + Vector2(0.73 * float(i) + 0.35, 0.6 * float(i) + 0.2)
				indoor = false
				id = 'r' + str(i)
				home = at
			else:
				at = POSTS[i]
				indoor = true
				id = 'g' + str(i)
				home = at
			fresh.append(make_one(String(kind), at, home, id, indoor, i))
	s.atlas['enemies'] = fresh
	return fresh

static func step(s: Variant, dt: float, now: float, live: bool) -> void:
	var list: Array = ensure(s)
	if list.is_empty():
		return
	var pq: Vector2 = s.p if s.get('p') is Vector2 else Vector2.ZERO
	var live_layer: bool = live and not bool(s.get('deep')) and int(s.get('zone')) == 0
	var player_inside: bool = bool(s.get('inside'))
	for entry in list:
		var e: Dictionary = entry
		var cfg: Dictionary = CFG[String(e['kind'])]
		var at: Vector2 = e['at']
		var home: Vector2 = e['home']
		e['cool'] = maxf(0.0, float(e['cool']) - dt)
		var can_react: bool = live_layer and bool(e['indoor']) == player_inside
		var dist: float = at.distance_to(pq)
		if String(e['mode']) == 'windup':
			e['t'] = float(e['t']) - dt
			if float(e['t']) <= 0.0:
				e['mode'] = 'strike'
				e['t'] = 0.35
				e['alert'] = 0.0
				e['cool'] = float(cfg['cool'])
				var hit_dmg: float = float(cfg['dmg'])
				s.hp = float(s.hp) - hit_dmg
				s.injury = float(cfg['hit'])
				s.velocity = e['at'].direction_to(pq) * 6.0
				if float(s.hp) <= 0.0:
					s.note_faint()
					s.drop()
					s.p = NEST
					s.hp = 100.0
					s.say('hurt')
					s.dirty = true
		if String(e['mode']) == 'strike':
			e['t'] = float(e['t']) - dt
			if float(e['t']) <= 0.0:
				e['mode'] = 'chase' if (can_react and dist <= float(cfg['aggro']) * LOSE) else 'return'
		elif String(e['mode']) != 'windup' and can_react and dist <= float(cfg['aggro']):
			e['mode'] = 'chase'
		elif String(e['mode']) == 'chase' and (not can_react or dist > float(cfg['aggro']) * LOSE):
			e['mode'] = 'return'
		elif String(e['mode']) != 'windup':
			e['alert'] = 0.0
		var mode: String = String(e['mode'])
		var target: Vector2 = at
		var speed: float = 0.0
		match mode:
			'patrol':
				var route: Array = e['route']
				target = route[int(e['wp'])]
				speed = float(cfg['speed'])
				if at.distance_to(target) <= ARRIVE:
					e['t'] = float(e['t']) - dt
					if float(e['t']) <= 0.0:
						e['wp'] = (int(e['wp']) + 1) % route.size()
						e['t'] = WP_WAIT
			'chase':
				if target.distance_to(pq) > float(cfg['reach']) * 0.75:
					target = pq
					speed = float(cfg['speed']) * float(cfg['run'])
				else:
					speed = 0.0
			'return':
				target = home
				speed = float(cfg['speed'])
				if at.distance_to(home) <= HOME_ARRIVE:
					e['mode'] = 'patrol'
			'windup':
				target = at
				speed = 0.0
				e['alert'] = 1.0
			'strike':
				target = at
				speed = 0.0
		var before: Vector2 = at
		var next: Vector2 = at.move_toward(target, speed * dt)
		if mode != 'chase':
			next = home + (next - home).limit_length(float(cfg['patrol']) * LEASH)
		e['at'] = next
		var moved: Vector2 = next - before
		if moved.length() > 0.0001:
			e['dir'] = moved.normalized()
			e['spd'] = moved.length() / maxf(dt, 0.0001)
		else:
			e['spd'] = 0.0
		if mode == 'chase' and can_react and dist <= float(cfg['reach']) and float(e['cool']) <= 0.0 and float(s.get('roll')) <= 0.0 and float(s.get('injury')) <= 0.0:
			e['mode'] = 'windup'
			e['t'] = WINDUP
			e['alert'] = 1.0
	for i in range(list.size()):
		for j in range(i + 1, list.size()):
			var a: Dictionary = list[i]
			var b: Dictionary = list[j]
			if bool(a['indoor']) != bool(b['indoor']):
				continue
			var sep: float = maxf(float(CFG[String(a['kind'])]['sep']), float(CFG[String(b['kind'])]['sep']))
			var pa: Vector2 = a['at']
			var pb: Vector2 = b['at']
			var d: Vector2 = pb - pa
			var l: float = d.length()
			if l > 0.0001 and l < sep:
				var push: Vector2 = d / l * ((sep - l) * 0.5)
				a['at'] = pa - push.limit_length(SEP_PUSH * dt)
				b['at'] = pb + push.limit_length(SEP_PUSH * dt)

	for entry in list:
		var e: Dictionary = entry
		if bool(e['indoor']):
			continue
		var at2: Vector2 = e['at']
		at2.x = clampf(at2.x, -35.0, 76.5)
		at2.y = clampf(at2.y, -29.0, 29.0)
		e['at'] = at2
