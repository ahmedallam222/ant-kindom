extends RefCounted
# Open-world jumping spider: patrol → stalk → crouch_telegraph → pounce → recover.
# Distinct from the garden web spider that guards Nova.
const Night = preload('res://src/NightCycle.gd')
const STATES := ['patrol', 'stalk', 'crouch_telegraph', 'pounce', 'recover']
const HOME := Vector2(-52.0, -36.0)
const MAX_HP := 36.0
static func make() -> Dictionary:
	return {
		'js_x': HOME.x,
		'js_z': HOME.y,
		'js_state': 'patrol',
		'js_timer': 0.0,
		'js_hp': MAX_HP,
		'js_active': true,
		'js_aim_x': HOME.x,
		'js_aim_z': HOME.y,
		'js_loot': false,
		'js_loot_x': HOME.x,
		'js_loot_z': HOME.y,
		'js_kills': 0,
	}
static func valid(d: Variant) -> bool:
	if not d is Dictionary:
		return false
	if not d.has_all(make().keys()):
		return false
	if not d.js_state is String or d.js_state not in STATES:
		return false
	if not d.js_active is bool or not d.js_loot is bool:
		return false
	if not d.js_kills is int or d.js_kills < 0:
		return false
	for k: String in ['js_x', 'js_z', 'js_timer', 'js_hp', 'js_aim_x', 'js_aim_z', 'js_loot_x', 'js_loot_z']:
		if not d[k] is float or not is_finite(d[k]):
			return false
	if float(d.js_hp) < 0.0 or float(d.js_hp) > MAX_HP + 0.01:
		return false
	if float(d.js_timer) < 0.0:
		return false
	return true
static func pos(eco: Dictionary) -> Vector2:
	return Vector2(float(eco.get('js_x', HOME.x)), float(eco.get('js_z', HOME.y)))
static func _night(s: Variant) -> Dictionary:
	var secs := 90.0
	var challenge := 1
	if s is Dictionary:
		secs = float(s.get('seconds', 90.0))
		challenge = int(s.get('challenge', 1))
	else:
		secs = float(s.get('seconds'))
		challenge = int(s.get('challenge'))
	return Night.info(secs, challenge)
static func _player(s: Variant) -> Vector2:
	if s is Dictionary:
		var p = s.get('p', Vector2.ZERO)
		return p if p is Vector2 else Vector2.ZERO
	var p2 = s.get('p')
	return p2 if p2 is Vector2 else Vector2.ZERO
static func _set_state(eco: Dictionary, state: String, timer: float) -> void:
	eco['js_state'] = state
	eco['js_timer'] = timer
static func _drop_loot(eco: Dictionary, loot_mult: float) -> void:
	eco['js_loot'] = true
	eco['js_loot_x'] = float(eco.js_x)
	eco['js_loot_z'] = float(eco.js_z)
	eco['js_active'] = false
	eco['js_hp'] = 0.0
	eco['js_kills'] = int(eco.get('js_kills', 0)) + 1
	if loot_mult >= 1.5:
		eco['js_rare'] = true
static func hurt(eco: Dictionary, amount: float, loot_mult: float = 1.0) -> bool:
	if not bool(eco.get('js_active', false)):
		return false
	eco['js_hp'] = maxf(0.0, float(eco.get('js_hp', MAX_HP)) - amount)
	if float(eco.js_hp) <= 0.0:
		_drop_loot(eco, loot_mult)
		return true
	if String(eco.get('js_state', '')) == 'recover':
		eco['js_hp'] = maxf(0.0, float(eco.js_hp) - amount * 0.35)
		if float(eco.js_hp) <= 0.0:
			_drop_loot(eco, loot_mult)
			return true
	return false
static func collect_loot(s: Variant, eco: Dictionary) -> String:
	if not bool(eco.get('js_loot', false)):
		return ''
	var p := _player(s)
	if p.distance_to(Vector2(float(eco.js_loot_x), float(eco.js_loot_z))) > 1.8:
		return ''
	eco['js_loot'] = false
	var rare := bool(eco.get('js_rare', false))
	eco['js_rare'] = false
	return 'pearl' if rare else 'silk'
static func step(s: Variant, eco: Dictionary, dt: float, live: bool) -> void:
	if dt <= 0.0 or not is_finite(dt) or eco.is_empty():
		return
	if not bool(eco.get('js_active', true)) and float(eco.get('js_hp', 0.0)) <= 0.0:
		# Respawn after a rest so the forest hunt stays alive across a long session.
		eco['js_timer'] = float(eco.get('js_timer', 0.0)) + dt
		if float(eco.js_timer) >= 48.0:
			eco['js_active'] = true
			eco['js_hp'] = MAX_HP
			eco['js_x'] = HOME.x
			eco['js_z'] = HOME.y
			_set_state(eco, 'patrol', 0.0)
		return
	var ni := _night(s)
	var nocturnal := String(ni.phase) in ['dusk', 'night']
	var challenge := 1
	if s is Dictionary:
		challenge = int(s.get('challenge', 1))
	else:
		challenge = int(s.get('challenge'))
	eco['js_active'] = challenge > 0 or nocturnal
	if not bool(eco.js_active):
		_set_state(eco, 'patrol', 0.0)
		return
	var p := _player(s)
	var here := pos(eco)
	var aggro := float(ni.get('aggression', 1.0))
	var stalk_r := (9.5 if nocturnal else 7.2) * aggro
	var crouch_r := 3.4 if nocturnal else 2.9
	var state := String(eco.get('js_state', 'patrol'))
	eco['js_timer'] = float(eco.get('js_timer', 0.0)) + dt
	match state:
		'patrol':
			var t := 0.0
			if s is Dictionary:
				t = float(s.get('seconds', 0.0))
			else:
				t = float(s.get('seconds'))
			var dest := HOME + Vector2(sin(t * 0.21) * 7.5, cos(t * 0.17) * 5.5)
			here = here.move_toward(dest, dt * (1.6 if nocturnal else 1.25))
			if live and p.distance_squared_to(here) <= stalk_r * stalk_r:
				_set_state(eco, 'stalk', 0.0)
		'stalk':
			here = here.move_toward(p, dt * (2.4 * aggro))
			if not live or p.distance_squared_to(here) > (stalk_r + 2.0) * (stalk_r + 2.0):
				_set_state(eco, 'patrol', 0.0)
			elif p.distance_squared_to(here) <= crouch_r * crouch_r:
				eco['js_aim_x'] = p.x
				eco['js_aim_z'] = p.y
				_set_state(eco, 'crouch_telegraph', 0.0)
		'crouch_telegraph':
			# Readable crouch: spider freezes and aims. Player can sidestep or roll.
			var wind := 0.72 / maxf(0.85, aggro)
			if float(eco.js_timer) >= wind:
				_set_state(eco, 'pounce', 0.0)
		'pounce':
			var aim := Vector2(float(eco.js_aim_x), float(eco.js_aim_z))
			here = here.move_toward(aim, dt * 14.0)
			if float(eco.js_timer) >= 0.32 or here.distance_squared_to(aim) <= 0.04:
				_resolve_pounce(s, eco, here, live)
				_set_state(eco, 'recover', 0.0)
		'recover':
			here = here.move_toward(HOME, dt * 1.1)
			if float(eco.js_timer) >= 1.15:
				_set_state(eco, 'stalk' if live and p.distance_squared_to(here) <= stalk_r * stalk_r else 'patrol', 0.0)
		_:
			_set_state(eco, 'patrol', 0.0)
	eco['js_x'] = here.x
	eco['js_z'] = here.y
static func _resolve_pounce(s: Variant, eco: Dictionary, here: Vector2, live: bool) -> void:
	if not live:
		return
	var p := _player(s)
	var roll := 0.0
	var hp := 100.0
	if s is Dictionary:
		roll = float(s.get('roll', 0.0))
		hp = float(s.get('hp', 100.0))
	else:
		roll = float(s.get('roll'))
		hp = float(s.get('hp'))
	var hit := p.distance_squared_to(here) <= 1.35 * 1.35
	if hit and roll > 0.0:
		# Dodge-and-punish: a roll during the pounce opens a recover window.
		_set_state(eco, 'recover', 0.0)
		eco['js_timer'] = 0.0
		if s is Dictionary:
			s['squad_punish'] = true
		elif s.get('squad') is Dictionary:
			s.squad['juice'] = 'punish'
		return
	if hit:
		var dmg := 14.0 * float(_night(s).get('aggression', 1.0))
		var floor_hp := 1.0
		if s is Object and s.has_method('hp_floor'):
			floor_hp = float(s.hp_floor())
		hp = maxf(floor_hp, hp - dmg)
		if s is Dictionary:
			s['hp'] = hp
		else:
			s.hp = hp
			if s.has_method('say'):
				s.say('js_pounce', 'web')
