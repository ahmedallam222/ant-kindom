extends RefCounted
# Adaptive fast + tactical combat module. Plain Dictionary state safe for var_to_bytes.
const MAX_COMBO := 5
const COMBO_WINDOW := 2.4
const DODGE_WINDOW := 1.2
const RALLY_CD := 12.0
const RALLY_MAX := 4
const STRIKES := ['', 'fast', 'tactical', 'rally']
static func make() -> Dictionary:
	return {
		'combo': 0,
		'combo_timer': 0.0,
		'dodge_window': 0.0,
		'rally_timer': 0.0,
		'last_strike': '',
	}
static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(make().keys()):
		return false
	if not d.combo is int or d.combo < 0 or d.combo > MAX_COMBO:
		return false
	if not d.last_strike is String or d.last_strike not in STRIKES:
		return false
	for k: String in ['combo_timer', 'dodge_window', 'rally_timer']:
		if not d[k] is float or not is_finite(d[k]) or d[k] < 0.0:
			return false
	if d.combo_timer > COMBO_WINDOW + 0.001:
		return false
	if d.dodge_window > DODGE_WINDOW + 0.001:
		return false
	if d.rally_timer > RALLY_CD + 0.001:
		return false
	if d.combo > 0 and d.combo_timer <= 0.0:
		return false
	return true
static func _state(s: Variant) -> Dictionary:
	if s == null:
		return make()
	if s is Dictionary:
		if s.has('combat') and s['combat'] is Dictionary:
			return s['combat']
		return s
	var c = s.get('combat')
	if c is Dictionary:
		return c
	return make()
static func fast_strike(s: Variant) -> Dictionary:
	var d := _state(s)
	var combo := mini(MAX_COMBO, int(d.get('combo', 0)) + 1)
	d['combo'] = combo
	d['combo_timer'] = COMBO_WINDOW
	d['last_strike'] = 'fast'
	var dmg := 8.0 + float(combo - 1) * 1.5
	return {'type': 'fast', 'damage': dmg, 'combo': combo, 'stamina': 4.0}
static func tactical_strike(s: Variant, rolled: bool) -> Dictionary:
	var d := _state(s)
	var bonus := rolled or float(d.get('dodge_window', 0.0)) > 0.0
	var combo := mini(MAX_COMBO, int(d.get('combo', 0)) + 1)
	d['combo'] = combo
	d['combo_timer'] = COMBO_WINDOW
	d['dodge_window'] = 0.0 if bonus else DODGE_WINDOW
	d['last_strike'] = 'tactical'
	var base := 12.0 + float(combo - 1) * 2.0
	var dmg := base * 1.75 if bonus else base
	return {'type': 'tactical', 'damage': dmg, 'crit': bonus, 'combo': combo, 'stamina': 9.0}
static func _available_allies(s: Variant) -> int:
	if s == null:
		return 0
	var raw = null
	if s is Dictionary:
		if s.has('free_allies'):
			raw = s['free_allies']
		elif s.has('soldiers'):
			raw = s['soldiers']
		elif s.has('workers'):
			raw = s['workers']
	else:
		raw = s.get('free_allies')
		if raw == null:
			raw = s.get('soldiers')
		if raw == null:
			raw = s.get('workers')
	if raw is int:
		return clampi(raw, 0, RALLY_MAX)
	if raw is Array:
		return clampi(raw.size(), 0, RALLY_MAX)
	return 2
static func rally(s: Variant) -> int:
	var d := _state(s)
	if float(d.get('rally_timer', 0.0)) > 0.0:
		return 0
	var count := _available_allies(s)
	d['rally_timer'] = RALLY_CD
	d['last_strike'] = 'rally'
	return count
static func step(d: Dictionary, dt: float) -> void:
	if dt <= 0.0 or not is_finite(dt):
		return
	var ct := maxf(0.0, float(d.get('combo_timer', 0.0)) - dt)
	d['combo_timer'] = ct
	if ct <= 0.0:
		d['combo'] = 0
	d['dodge_window'] = maxf(0.0, float(d.get('dodge_window', 0.0)) - dt)
	d['rally_timer'] = maxf(0.0, float(d.get('rally_timer', 0.0)) - dt)
