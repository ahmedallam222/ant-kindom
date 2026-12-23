extends RefCounted
# Heavy armored rhinoceros beetle: roam, feed-to-ally, telegraphed horn charge.
const Biomes = preload('res://src/BiomeRegistry.gd')
const Night = preload('res://src/NightCycle.gd')
const STATES := ['roam', 'idle', 'telegraph', 'charge', 'recover', 'ally']
const HOME := Vector2(18.0, 52.0)
const WAYPOINTS: Array[Vector2] = [
	Vector2(18.0, 52.0),
	Vector2(42.0, 64.0),
	Vector2(-8.0, 58.0),
	Vector2(8.0, 40.0),
]
const SWEETS := ['sugar', 'crumb', 'honeydew', 'nectar']
static func make() -> Dictionary:
	return {
		'rh_x': HOME.x,
		'rh_z': HOME.y,
		'rh_state': 'roam',
		'rh_timer': 0.0,
		'rh_ally': 0.0,
		'rh_wp': 0,
		'rh_aim_x': HOME.x,
		'rh_aim_z': HOME.y,
		'rh_fed': 0,
	}
static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(make().keys()):
		return false
	if not d.rh_state is String or d.rh_state not in STATES:
		return false
	if not d.rh_wp is int or d.rh_wp < 0 or d.rh_wp >= WAYPOINTS.size():
		return false
	if not d.rh_fed is int or d.rh_fed < 0:
		return false
	for k: String in ['rh_x', 'rh_z', 'rh_timer', 'rh_ally', 'rh_aim_x', 'rh_aim_z']:
		if not d[k] is float or not is_finite(d[k]):
			return false
	if float(d.rh_ally) < 0.0 or float(d.rh_timer) < 0.0:
		return false
	return true
static func pos(eco: Dictionary) -> Vector2:
	return Vector2(float(eco.get('rh_x', HOME.x)), float(eco.get('rh_z', HOME.y)))
static func _player(s: Variant) -> Vector2:
	if s is Dictionary:
		var p = s.get('p', Vector2.ZERO)
		return p if p is Vector2 else Vector2.ZERO
	var q = s.get('p')
	return q if q is Vector2 else Vector2.ZERO
static func _cargo(s: Variant) -> String:
	if s is Dictionary:
		return String(s.get('cargo', ''))
	return String(s.get('cargo'))
static func near(s: Variant, eco: Dictionary, radius: float = 2.4) -> bool:
	return _player(s).distance_to(pos(eco)) <= radius
static func can_feed(s: Variant, eco: Dictionary) -> bool:
	return near(s, eco, 2.6) and _cargo(s) in SWEETS
static func feed(s: Variant, eco: Dictionary) -> bool:
	if not can_feed(s, eco):
		return false
	if s is Dictionary:
		s['cargo'] = ''
	else:
		s.cargo = ''
	eco['rh_fed'] = int(eco.get('rh_fed', 0)) + 1
	eco['rh_ally'] = minf(60.0, float(eco.get('rh_ally', 0.0)) + 36.0)
	eco['rh_state'] = 'ally'
	eco['rh_timer'] = 0.0
	return true
static func provoke(s: Variant, eco: Dictionary) -> bool:
	if not near(s, eco, 2.2):
		return false
	if float(eco.get('rh_ally', 0.0)) > 0.0:
		return false
	eco['rh_state'] = 'telegraph'
	eco['rh_timer'] = 0.0
	var p := _player(s)
	eco['rh_aim_x'] = p.x
	eco['rh_aim_z'] = p.y
	return true
static func _ally_target(eco: Dictionary) -> Vector2:
	if bool(eco.get('js_active', false)):
		return Vector2(float(eco.get('js_x', 0.0)), float(eco.get('js_z', 0.0)))
	if bool(eco.get('centipede_active', false)):
		return Vector2(float(eco.get('centipede_x', 0.0)), float(eco.get('centipede_z', 0.0)))
	return Vector2(float(eco.get('wasp_x', 0.0)), float(eco.get('wasp_z', 0.0)))
static func step(s: Variant, eco: Dictionary, dt: float, live: bool) -> void:
	if dt <= 0.0 or not is_finite(dt) or eco.is_empty():
		return
	eco['rh_ally'] = maxf(0.0, float(eco.get('rh_ally', 0.0)) - dt)
	eco['rh_timer'] = float(eco.get('rh_timer', 0.0)) + dt
	var here := pos(eco)
	var p := _player(s)
	var state := String(eco.get('rh_state', 'roam'))
	if float(eco.rh_ally) > 0.0 and state not in ['telegraph', 'charge', 'recover']:
		state = 'ally'
		eco['rh_state'] = 'ally'
	match state:
		'roam':
			var wp: int = int(eco.get('rh_wp', 0))
			var dest: Vector2 = WAYPOINTS[wp]
			here = here.move_toward(dest, dt * 1.35)
			if here.distance_to(dest) <= 0.4:
				eco['rh_wp'] = (wp + 1) % WAYPOINTS.size()
			if live and p.distance_to(here) <= 3.0:
				eco['rh_state'] = 'idle'
				eco['rh_timer'] = 0.0
		'idle':
			if p.distance_to(here) > 4.2:
				eco['rh_state'] = 'roam'
		'ally':
			var prey := _ally_target(eco)
			var hold := p + Vector2(-1.4, 0.8)
			if live and prey.distance_to(p) < 12.0:
				here = here.move_toward(prey, dt * 2.6)
				if here.distance_to(prey) <= 1.8:
					_ally_hit(eco, prey)
			else:
				here = here.move_toward(hold, dt * 2.2)
			if float(eco.rh_ally) <= 0.0:
				eco['rh_state'] = 'roam'
		'telegraph':
			# Horn lowers; player can roll aside before the charge.
			if float(eco.rh_timer) >= 0.85:
				var aim := _player(s) if live else Vector2(float(eco.rh_aim_x), float(eco.rh_aim_z))
				eco['rh_aim_x'] = aim.x
				eco['rh_aim_z'] = aim.y
				eco['rh_state'] = 'charge'
				eco['rh_timer'] = 0.0
		'charge':
			var aim := Vector2(float(eco.rh_aim_x), float(eco.rh_aim_z))
			here = here.move_toward(aim, dt * 11.0)
			if live and p.distance_to(here) <= 1.5:
				var roll := float(s.get('roll', 0.0) if s is Dictionary else s.get('roll'))
				if roll <= 0.0:
					var hp := float(s.get('hp', 100.0) if s is Dictionary else s.get('hp'))
					var floor_hp := 1.0
					if s is Object and s.has_method('hp_floor'):
						floor_hp = float(s.hp_floor())
					hp = maxf(floor_hp, hp - 18.0)
					if s is Dictionary:
						s['hp'] = hp
					else:
						s.hp = hp
						if s.has_method('say'):
							s.say('rh_charge', 'web')
			if float(eco.rh_timer) >= 0.55 or here.distance_to(aim) <= 0.25:
				eco['rh_state'] = 'recover'
				eco['rh_timer'] = 0.0
		'recover':
			if float(eco.rh_timer) >= 1.3:
				eco['rh_state'] = 'roam'
				eco['rh_timer'] = 0.0
		_:
			eco['rh_state'] = 'roam'
	here = Biomes.clamp_world(here, here)
	eco['rh_x'] = here.x
	eco['rh_z'] = here.y
static func _ally_hit(eco: Dictionary, prey: Vector2) -> void:
	if bool(eco.get('js_active', false)) and prey.distance_to(Vector2(float(eco.js_x), float(eco.js_z))) <= 1.9:
		eco['js_hp'] = maxf(0.0, float(eco.get('js_hp', 36.0)) - 8.0)
		if float(eco.js_hp) <= 0.0:
			eco['js_active'] = false
			eco['js_loot'] = true
			eco['js_loot_x'] = float(eco.js_x)
			eco['js_loot_z'] = float(eco.js_z)
	if prey.distance_to(Vector2(float(eco.get('wasp_x', 0.0)), float(eco.get('wasp_z', 0.0)))) <= 2.0:
		eco['wasp_hp'] = maxf(0.0, float(eco.get('wasp_hp', 22.0)) - 7.0)
