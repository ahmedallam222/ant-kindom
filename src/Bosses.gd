extends RefCounted
# Two iconic macro-world bosses with readable multi-phase AI and faint/retreat resets.
const Mut = preload('res://src/Mutations.gd')
const Expedition = preload('res://src/Expedition.gd')
const MANTIS_HOME := Vector2(-22.0, -62.0)
const FROG_HOME := Vector2(92.0, 10.0)
const MANTIS_ARENA := 14.0
const FROG_ARENA := 13.0
const MANTIS_HP := 96.0
const FROG_HP := 88.0
const MANTIS_PHASES := ['camouflage_ambush', 'dual_scythe_telegraph', 'leap_strike', 'exposed_thorax_window', 'defeated']
const FROG_PHASES := ['idle', 'throat_swell_telegraph', 'sticky_tongue_lash', 'splash_jump_shockwave', 'recovery_window', 'defeated']

static func _boss(home: Vector2, hp: float, phase: String) -> Dictionary:
	return {
		'x': home.x,
		'z': home.y,
		'hp': hp,
		'max_hp': hp,
		'phase': phase,
		'timer': 0.0,
		'aim_x': home.x,
		'aim_z': home.y,
		'enraged': false,
		'defeated': false,
		'trophy': false,
		'loot': false,
		'loot_x': home.x,
		'loot_z': home.y,
		'unlock': false,
		'weak': false,
		'hits': 0,
	}

static func make() -> Dictionary:
	return {
		'engaged': '',
		'mantis': _boss(MANTIS_HOME, MANTIS_HP, 'camouflage_ambush'),
		'frog': _boss(FROG_HOME, FROG_HP, 'idle'),
	}

static func _boss_ok(d: Variant, phases: Array, hp_max: float) -> bool:
	if not d is Dictionary:
		return false
	for k: String in ['x', 'z', 'hp', 'max_hp', 'timer', 'aim_x', 'aim_z', 'loot_x', 'loot_z']:
		if not d.get(k) is float or not is_finite(float(d[k])):
			return false
	if not d.get('phase') is String or String(d.phase) not in phases:
		return false
	if float(d.hp) < 0.0 or float(d.hp) > hp_max + 0.05:
		return false
	if float(d.timer) < 0.0:
		return false
	for k: String in ['enraged', 'defeated', 'trophy', 'loot', 'unlock', 'weak']:
		if not d.get(k) is bool:
			return false
	if not d.get('hits') is int or int(d.hits) < 0:
		return false
	return true

static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(['engaged', 'mantis', 'frog']):
		return false
	if not d.engaged is String or String(d.engaged) not in ['', 'mantis', 'frog']:
		return false
	return _boss_ok(d.mantis, MANTIS_PHASES, MANTIS_HP) and _boss_ok(d.frog, FROG_PHASES, FROG_HP)

static func ensure(d: Dictionary) -> void:
	var fresh := make()
	if not d.has('engaged') or not d.engaged is String:
		d['engaged'] = ''
	for key: String in ['mantis', 'frog']:
		if not d.get(key) is Dictionary:
			d[key] = fresh[key].duplicate(true)
		else:
			for k in fresh[key]:
				if not d[key].has(k):
					d[key][k] = fresh[key][k]

static func blob(s: Variant) -> Dictionary:
	var d = _get_val(s, 'bosses', null)
	if not d is Dictionary:
		d = make()
		_set_val(s, 'bosses', d)
	ensure(d)
	return d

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

static func _player(s: Variant) -> Vector2:
	var p = _get_val(s, 'p', Vector2.ZERO)
	return p if p is Vector2 else Vector2.ZERO

static func _hp(s: Variant) -> float:
	return float(_get_val(s, 'hp', 100.0))

static func _set_hp(s: Variant, hp: float) -> void:
	_set_val(s, 'hp', hp)

static func _roll(s: Variant) -> float:
	return float(_get_val(s, 'roll', 0.0))

static func pos_of(b: Dictionary) -> Vector2:
	return Vector2(float(b.get('x', 0.0)), float(b.get('z', 0.0)))

static func hud(s: Variant) -> Dictionary:
	var d := blob(s)
	var key := String(d.engaged)
	if key == '':
		return {'on': false}
	var b: Dictionary = d[key]
	if bool(b.defeated):
		return {'on': false}
	return {
		'on': true,
		'id': key,
		'name_key': 'boss_' + key,
		'hp': float(b.hp),
		'max_hp': float(b.max_hp),
		'phase': String(b.phase),
		'enraged': bool(b.enraged),
		'weak': bool(b.weak),
	}

static func _say(s: Variant, key: String, sfx: String = 'web') -> void:
	if s is Object and s.has_method('say'):
		s.say(key, sfx)

static func _fact(s: Variant, key: String) -> void:
	if s is Object and s.has_method('fact'):
		s.fact(key)

static func _hurt_player(s: Variant, dmg: float) -> void:
	var floor_hp := 1.0
	if s is Object and s.has_method('hp_floor'):
		floor_hp = float(s.hp_floor())
	_set_hp(s, maxf(floor_hp, _hp(s) - dmg))

static func reset_encounter(s: Variant, reason: String = 'retreat') -> void:
	var d := blob(s)
	var key := String(d.engaged)
	if key == '':
		return
	var home := MANTIS_HOME if key == 'mantis' else FROG_HOME
	var hp := MANTIS_HP if key == 'mantis' else FROG_HP
	var phase := 'camouflage_ambush' if key == 'mantis' else 'idle'
	if not d.get(key) is Dictionary:
		d['engaged'] = ''
		_set_val(s, 'bosses', d)
		return
	var b: Dictionary = d[key]
	if bool(b.get('defeated', false)):
		d['engaged'] = ''
		_set_val(s, 'bosses', d)
		return
	b['x'] = home.x
	b['z'] = home.y
	b['hp'] = hp
	b['phase'] = phase
	b['timer'] = 0.0
	b['enraged'] = false
	b['weak'] = false
	d[key] = b
	d['engaged'] = ''
	_set_val(s, 'bosses', d)
	if reason == 'retreat' or reason == 'faint':
		_say(s, 'mt_reset' if key == 'mantis' else 'fg_reset', 'bell')

static func on_faint(s: Variant) -> void:
	reset_encounter(s, 'faint')

static func _drop(b: Dictionary, home: Vector2) -> void:
	b['defeated'] = true
	b['hp'] = 0.0
	b['phase'] = 'defeated'
	b['loot'] = true
	b['trophy'] = true
	b['unlock'] = true
	b['weak'] = false
	b['loot_x'] = float(b.x)
	b['loot_z'] = float(b.z)
	b['x'] = home.x
	b['z'] = home.y

static func hurt(s: Variant, which: String, amount: float, weak_bonus: bool = false) -> bool:
	var d := blob(s)
	if which not in ['mantis', 'frog']:
		return false
	var b: Dictionary = d[which]
	if bool(b.defeated) or float(b.hp) <= 0.0:
		return false
	var dmg := amount
	if bool(b.weak) or weak_bonus:
		dmg *= 1.55
		if which == 'mantis':
			dmg *= 1.0 + Mut.armor_break(s)
	b['hp'] = maxf(0.0, float(b.hp) - dmg)
	b['hits'] = int(b.hits) + 1
	if float(b.hp) <= float(b.max_hp) * 0.5:
		b['enraged'] = true
	if float(b.hp) <= 0.0:
		_drop(b, MANTIS_HOME if which == 'mantis' else FROG_HOME)
		d[which] = b
		d['engaged'] = ''
		_set_val(s, 'bosses', d)
		_grant_defeat(s, which)
		return true
	d[which] = b
	_set_val(s, 'bosses', d)
	return false

static func _grant_defeat(s: Variant, which: String) -> void:
	Expedition.add_haul(s, 'royal_jelly', 2 if which == 'mantis' else 1)
	Expedition.add_haul(s, 'rare_chitin', 2)
	_say(s, 'mt_down' if which == 'mantis' else 'fg_down', 'chime')
	_fact(s, 'trophy_mantis' if which == 'mantis' else 'trophy_frog')

static func apply_acid(s: Variant, which: String, dmg: float) -> void:
	var d := blob(s)
	if which not in ['mantis', 'frog']:
		return
	var b: Dictionary = d[which]
	var bonus := which == 'mantis' and bool(b.weak)
	hurt(s, which, dmg * (1.25 if bonus else 1.0), bonus)

static func collect(s: Variant, which: String) -> String:
	var d := blob(s)
	if which not in ['mantis', 'frog']:
		return ''
	var b: Dictionary = d[which]
	if not bool(b.loot):
		return ''
	var p := _player(s)
	if p.distance_squared_to(Vector2(float(b.loot_x), float(b.loot_z))) > 1.9 * 1.9:
		return ''
	b['loot'] = false
	d[which] = b
	_set_val(s, 'bosses', d)
	Expedition.add_haul(s, 'golden_nectar', 2)
	_set_val(s, 'stocks', int(_get_val(s, 'stocks', 0)) + 2)
	return 'trophy_mantis' if which == 'mantis' else 'trophy_frog'

static func action(s: Variant) -> String:
	var d := blob(s)
	var p := _player(s)
	if bool(d.mantis.loot) and p.distance_squared_to(Vector2(float(d.mantis.loot_x), float(d.mantis.loot_z))) <= 1.9 * 1.9:
		return 'bs_loot_mantis'
	if bool(d.frog.loot) and p.distance_squared_to(Vector2(float(d.frog.loot_x), float(d.frog.loot_z))) <= 1.9 * 1.9:
		return 'bs_loot_frog'
	return ''

static func act(s: Variant, a: String) -> void:
	if a == 'bs_loot_mantis':
		collect(s, 'mantis')
	elif a == 'bs_loot_frog':
		collect(s, 'frog')

static func try_chomp(s: Variant) -> bool:
	var d := blob(s)
	var p := _player(s)
	var bite := 8.0 * Mut.bite_mult(s)
	if not bool(d.mantis.defeated) and p.distance_squared_to(pos_of(d.mantis)) <= 2.15 * 2.15:
		var weak := bool(d.mantis.weak) or String(d.mantis.phase) == 'exposed_thorax_window'
		hurt(s, 'mantis', bite * (1.35 if weak else 1.0), weak)
		return true
	if not bool(d.frog.defeated) and p.distance_squared_to(pos_of(d.frog)) <= 2.2 * 2.2:
		var window := bool(d.frog.weak) or String(d.frog.phase) == 'recovery_window'
		hurt(s, 'frog', bite * (1.4 if window else 0.85), window)
		return true
	return false

static func _tele_time(enraged: bool, base: float) -> float:
	return base * (0.62 if enraged else 1.0)

static func _step_mantis(s: Variant, d: Dictionary, dt: float, live: bool) -> void:
	var b: Dictionary = d.mantis
	if bool(b.defeated):
		d['mantis'] = b
		return
	var p := _player(s)
	var here := pos_of(b)
	var home := MANTIS_HOME
	b['timer'] = float(b.timer) + dt
	var dist2 := p.distance_squared_to(here)
	var in_arena := p.distance_squared_to(home) <= MANTIS_ARENA * MANTIS_ARENA
	if live and String(d.engaged) == 'mantis' and (not in_arena or _hp(s) <= 1.0):
		d['mantis'] = b
		reset_encounter(s, 'faint' if _hp(s) <= 1.0 else 'retreat')
		return
	if live and in_arena and dist2 <= 8.5 * 8.5 and String(d.engaged) == '':
		d['engaged'] = 'mantis'
		_say(s, 'mt_warn')
		_fact(s, 'boss_mantis')
	var phase := String(b.phase)
	var enraged := bool(b.enraged)
	match phase:
		'camouflage_ambush':
			here = here.move_toward(home + Vector2(sin(float(b.timer) * 0.4) * 1.4, cos(float(b.timer) * 0.33) * 1.1), dt * 0.7)
			b['weak'] = false
			if live and String(d.engaged) == 'mantis' and dist2 <= 6.2 * 6.2:
				b['aim_x'] = p.x
				b['aim_z'] = p.y
				b['phase'] = 'dual_scythe_telegraph'
				b['timer'] = 0.0
				_say(s, 'mt_telegraph')
		'dual_scythe_telegraph':
			b['weak'] = false
			if float(b.timer) >= _tele_time(enraged, 0.95):
				b['aim_x'] = p.x
				b['aim_z'] = p.y
				b['phase'] = 'leap_strike'
				b['timer'] = 0.0
				_say(s, 'mt_leap')
		'leap_strike':
			var aim := Vector2(float(b.aim_x), float(b.aim_z))
			here = here.move_toward(aim, dt * (16.0 if enraged else 12.5))
			if float(b.timer) >= (0.28 if enraged else 0.36) or here.distance_squared_to(aim) <= 0.0625:
				if live and p.distance_squared_to(here) <= 1.55 * 1.55 and _roll(s) <= 0.0:
					_hurt_player(s, 16.0 if enraged else 12.0)
				b['phase'] = 'exposed_thorax_window'
				b['timer'] = 0.0
				b['weak'] = true
				_say(s, 'mt_window')
		'exposed_thorax_window':
			b['weak'] = true
			here = here.move_toward(home, dt * 1.2)
			if float(b.timer) >= (0.85 if enraged else 1.25):
				b['weak'] = false
				if enraged and live and String(d.engaged) == 'mantis':
					b['phase'] = 'dual_scythe_telegraph'
					b['timer'] = 0.0
					_say(s, 'mt_enrage')
				else:
					b['phase'] = 'camouflage_ambush'
					b['timer'] = 0.0
		_:
			b['phase'] = 'camouflage_ambush'
			b['timer'] = 0.0
	b['x'] = here.x
	b['z'] = here.y
	d['mantis'] = b
	_set_val(s, 'bosses', d)

static func _step_frog(s: Variant, d: Dictionary, dt: float, live: bool) -> void:
	var b: Dictionary = d.frog
	if bool(b.defeated):
		d['frog'] = b
		return
	var p := _player(s)
	var here := pos_of(b)
	var home := FROG_HOME
	b['timer'] = float(b.timer) + dt
	var dist2 := p.distance_squared_to(here)
	var in_arena := p.distance_squared_to(home) <= FROG_ARENA * FROG_ARENA
	if live and String(d.engaged) == 'frog' and (not in_arena or _hp(s) <= 1.0):
		d['frog'] = b
		reset_encounter(s, 'faint' if _hp(s) <= 1.0 else 'retreat')
		return
	if live and in_arena and dist2 <= 8.0 * 8.0 and String(d.engaged) == '':
		d['engaged'] = 'frog'
		_say(s, 'fg_warn', 'croak')
		_fact(s, 'boss_frog')
	var phase := String(b.phase)
	var enraged := bool(b.enraged)
	match phase:
		'idle':
			here = here.move_toward(home + Vector2(sin(float(b.timer) * 0.35) * 1.6, cos(float(b.timer) * 0.28) * 1.2), dt * 0.8)
			b['weak'] = false
			if live and String(d.engaged) == 'frog' and dist2 <= 6.4 * 6.4:
				b['phase'] = 'throat_swell_telegraph'
				b['timer'] = 0.0
				_say(s, 'fg_telegraph', 'croak')
		'throat_swell_telegraph':
			b['weak'] = false
			if float(b.timer) >= _tele_time(enraged, 1.05):
				b['aim_x'] = p.x
				b['aim_z'] = p.y
				b['phase'] = 'sticky_tongue_lash'
				b['timer'] = 0.0
				_say(s, 'fg_tongue', 'croak')
		'sticky_tongue_lash':
			var aim := Vector2(float(b.aim_x), float(b.aim_z))
			if live and float(b.timer) >= 0.12 and p.distance_squared_to(aim) <= 1.45 * 1.45 and _roll(s) <= 0.0:
				_hurt_player(s, 11.0 if enraged else 8.0)
				# Sticky tug toward the frog, never an instant kill.
				var pulled := p.move_toward(here, 1.1)
				_set_val(s, 'p', pulled)
			if float(b.timer) >= 0.32:
				b['phase'] = 'splash_jump_shockwave'
				b['timer'] = 0.0
				b['aim_x'] = p.x
				b['aim_z'] = p.y
				_say(s, 'fg_splash', 'water')
		'splash_jump_shockwave':
			var aim2 := Vector2(float(b.aim_x), float(b.aim_z))
			here = here.move_toward(aim2, dt * (11.0 if enraged else 8.5))
			if float(b.timer) >= (0.34 if enraged else 0.42):
				if live and p.distance_squared_to(here) <= 2.4 * 2.4 and _roll(s) <= 0.0:
					_hurt_player(s, 13.0 if enraged else 10.0)
				b['phase'] = 'recovery_window'
				b['timer'] = 0.0
				b['weak'] = true
				_say(s, 'fg_window')
		'recovery_window':
			b['weak'] = true
			here = here.move_toward(home, dt * 1.0)
			if float(b.timer) >= (0.8 if enraged else 1.2):
				b['weak'] = false
				if enraged and live and String(d.engaged) == 'frog':
					b['phase'] = 'throat_swell_telegraph'
					b['timer'] = 0.0
					_say(s, 'fg_enrage', 'croak')
				else:
					b['phase'] = 'idle'
					b['timer'] = 0.0
		_:
			b['phase'] = 'idle'
			b['timer'] = 0.0
	b['x'] = here.x
	b['z'] = here.y
	d['frog'] = b
	_set_val(s, 'bosses', d)

static func step(s: Variant, dt: float, live: bool) -> void:
	if s == null or dt <= 0.0 or not is_finite(dt):
		return
	var d := blob(s)
	_step_mantis(s, d, dt, live)
	d = blob(s)
	_step_frog(s, d, dt, live)
	_set_val(s, 'bosses', d)
