extends RefCounted
# Multi-faction food chain: wasps hunt prey, red patrols contest resources, lure fights drop spoils.
const Night = preload('res://src/NightCycle.gd')
const COOKIE := Vector2(17.0, -6.0)
const RED_HOME := Vector2(28.0, -16.0)
static func make() -> Dictionary:
	return {
		'wasp_hp': 22.0,
		'wasp_mode': 'patrol',
		'centipede_hp': 28.0,
		'red_x': 24.0,
		'red_z': -12.0,
		'red_alert': false,
		'red_contest': false,
		'lure_x': 0.0,
		'lure_z': 0.0,
		'lure_on': false,
		'fight': 0.0,
		'spoils': false,
		'spoils_x': 0.0,
		'spoils_z': 0.0,
		'spoils_n': 0,
	}
static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(make().keys()):
		return false
	if not d.wasp_mode is String or d.wasp_mode not in ['patrol', 'hunt', 'lured', 'fight']:
		return false
	if not d.red_alert is bool or not d.red_contest is bool or not d.lure_on is bool or not d.spoils is bool:
		return false
	if not d.spoils_n is int or d.spoils_n < 0:
		return false
	for k: String in ['wasp_hp', 'centipede_hp', 'red_x', 'red_z', 'lure_x', 'lure_z', 'fight', 'spoils_x', 'spoils_z']:
		if not d[k] is float or not is_finite(d[k]):
			return false
	return true
static func _player(s: Variant) -> Vector2:
	if s is Dictionary:
		var p = s.get('p', Vector2.ZERO)
		return p if p is Vector2 else Vector2.ZERO
	var q = s.get('p')
	return q if q is Vector2 else Vector2.ZERO
static func _secs(s: Variant) -> float:
	return float(s.get('seconds', 0.0) if s is Dictionary else s.get('seconds'))
static func _challenge(s: Variant) -> int:
	return int(s.get('challenge', 1) if s is Dictionary else s.get('challenge'))
static func place_lure(s: Variant, eco: Dictionary) -> bool:
	var cargo := String(s.get('cargo', '') if s is Dictionary else s.get('cargo'))
	if cargo not in ['crumb', 'sugar', 'honeydew', 'nectar']:
		return false
	var p := _player(s)
	var red := Vector2(float(eco.get('red_x', 24.0)), float(eco.get('red_z', -12.0)))
	if p.distance_to(red) > 8.0 and p.distance_to(COOKIE) > 8.0:
		return false
	eco['lure_on'] = true
	eco['lure_x'] = p.x
	eco['lure_z'] = p.y
	if s is Dictionary:
		s['cargo'] = ''
	else:
		s.cargo = ''
	return true
static func collect_spoils(s: Variant, eco: Dictionary) -> int:
	if not bool(eco.get('spoils', false)):
		return 0
	var p := _player(s)
	if p.distance_to(Vector2(float(eco.spoils_x), float(eco.spoils_z))) > 1.9:
		return 0
	var n := maxi(1, int(eco.get('spoils_n', 1)))
	eco['spoils'] = false
	eco['spoils_n'] = 0
	if s is Dictionary:
		s['stocks'] = int(s.get('stocks', 0)) + n
	else:
		s.stocks = int(s.stocks) + n
		if s.has_method('say'):
			s.say('fc_spoils', 'pop')
	return n
static func _nearest_prey(s: Variant, eco: Dictionary, wasp: Vector2) -> Vector2:
	var best := wasp
	var best_d := 22.0
	var herds = eco.get('herds', [])
	if herds is Array:
		for h in herds:
			if h is Dictionary and int(h.get('count', 0)) > 0:
				var at := Vector2(float(h.x), float(h.z))
				var d := wasp.distance_to(at)
				if d < best_d:
					best_d = d
					best = at
	var workers = s.get('workers') if not (s is Dictionary) else s.get('workers', [])
	if workers is Array:
		for w in workers:
			if w is Dictionary and w.get('at') is Vector2:
				var d: float = wasp.distance_to(w.at)
				if d < best_d:
					best_d = d
					best = w.at
	var p := _player(s)
	if wasp.distance_to(p) < best_d:
		best = p
	return best
static func step(s: Variant, eco: Dictionary, dt: float, live: bool) -> void:
	if dt <= 0.0 or not is_finite(dt) or eco.is_empty():
		return
	var secs := _secs(s)
	var challenge := _challenge(s)
	var ni := Night.info(secs, challenge)
	var night := String(ni.phase) in ['dusk', 'night']
	var aggro := float(ni.get('aggression', 1.0))
	var loot_mult := float(ni.get('loot_mult', 1.0))
	# Red rival patrol contests the biscuit and reacts to nearby threats.
	var red := Vector2(float(eco.get('red_x', 24.0)), float(eco.get('red_z', -12.0)))
	var p := _player(s)
	var wasp := Vector2(float(eco.get('wasp_x', 0.0)), float(eco.get('wasp_z', -18.0)))
	eco['red_contest'] = p.distance_to(COOKIE) <= 7.0 or wasp.distance_to(COOKIE) <= 6.0
	eco['red_alert'] = bool(eco.red_contest) or p.distance_to(red) <= 5.0 or wasp.distance_to(red) <= 5.5
	var red_dest := COOKIE if bool(eco.red_contest) else RED_HOME + Vector2(sin(secs * 0.18) * 4.0, cos(secs * 0.14) * 3.0)
	if wasp.distance_to(red) <= 6.0:
		red_dest = wasp
	red = red.move_toward(red_dest, dt * (1.8 * aggro))
	eco['red_x'] = red.x
	eco['red_z'] = red.y
	# Wasp hunting / lure / fight
	var mode := String(eco.get('wasp_mode', 'patrol'))
	if bool(eco.get('lure_on', false)):
		mode = 'lured'
		var lure := Vector2(float(eco.lure_x), float(eco.lure_z))
		wasp = wasp.move_toward(lure, dt * 3.4)
		if wasp.distance_to(lure) <= 1.2:
			eco['lure_on'] = false
	elif live and challenge > 0 and not night:
		var prey := _nearest_prey(s, eco, wasp)
		if wasp.distance_to(prey) <= 16.0:
			mode = 'hunt'
			wasp = wasp.move_toward(prey, dt * 2.2 * aggro)
		else:
			mode = 'patrol'
			wasp = Vector2(cos(secs * 0.25) * 28.0, -18.0 + sin(secs * 0.25) * 16.0)
	elif night and wasp.distance_to(red) > 3.2:
		# Wasps roost at night unless a lure or red patrol already pulled them into a fight.
		mode = 'patrol'
		wasp = Vector2(cos(secs * 0.12) * 10.0, -22.0 + sin(secs * 0.12) * 6.0)
	elif night:
		mode = 'fight' if wasp.distance_to(red) <= 2.8 else 'patrol'
	else:
		mode = 'patrol'
		wasp = Vector2(cos(secs * 0.25) * 28.0, -18.0 + sin(secs * 0.25) * 16.0)
	if wasp.distance_to(red) <= 2.8 and challenge > 0:
		mode = 'fight'
		eco['fight'] = float(eco.get('fight', 0.0)) + dt
		eco['wasp_hp'] = maxf(0.0, float(eco.get('wasp_hp', 22.0)) - 4.5 * dt)
		if float(eco.fight) >= 3.2:
			eco['fight'] = 0.0
			eco['spoils'] = true
			eco['spoils_x'] = (wasp.x + red.x) * 0.5
			eco['spoils_z'] = (wasp.y + red.y) * 0.5
			eco['spoils_n'] = maxi(1, int(round(2.0 * loot_mult)))
			eco['wasp_hp'] = 22.0
			wasp = Vector2(cos(secs * 0.25) * 28.0, -18.0)
			mode = 'patrol'
	else:
		eco['fight'] = maxf(0.0, float(eco.get('fight', 0.0)) - dt * 0.4)
	eco['wasp_mode'] = mode
	eco['wasp_x'] = wasp.x
	eco['wasp_z'] = wasp.y
	# Centipede hunts workers and herds at night.
	if bool(eco.get('centipede_active', false)):
		var cx := float(eco.get('centipede_x', -40.0))
		var cz := float(eco.get('centipede_z', -40.0))
		var cent := Vector2(cx, cz)
		var prey := _nearest_prey(s, eco, cent)
		if live and cent.distance_to(prey) <= 14.0:
			cent = cent.move_toward(prey, dt * 2.0 * aggro)
		else:
			cent = Vector2(-40.0 + sin(secs * 0.2) * 18.0, -40.0 + cos(secs * 0.2) * 12.0)
		eco['centipede_x'] = cent.x
		eco['centipede_z'] = cent.y
		if live and cent.distance_to(p) <= 2.8:
			var hp := float(s.get('hp', 100.0) if s is Dictionary else s.get('hp'))
			var floor_hp := 1.0
			if s is Object and s.has_method('hp_floor'):
				floor_hp = float(s.hp_floor())
			hp = maxf(floor_hp, hp - 2.5 * aggro * dt * (1.0 if challenge == 1 else 1.5))
			if s is Dictionary:
				s['hp'] = hp
			else:
				s.hp = hp
	if float(eco.get('wasp_hp', 22.0)) <= 0.0:
		eco['wasp_hp'] = 22.0
		eco['wasp_x'] = 26.0
		eco['wasp_z'] = -20.0
