extends RefCounted
# Living ecology: wasp, centipede, army ants, plus Phase 1 food-chain creatures.
const Night = preload('res://src/NightCycle.gd')
const JumpingSpider = preload('res://src/JumpingSpider.gd')
const RhinoBeetle = preload('res://src/RhinoBeetle.gd')
const AphidHerd = preload('res://src/AphidHerd.gd')
const FoodChain = preload('res://src/FoodChain.gd')
static func make() -> Dictionary:
	var d := {
		'wasp_x': 0.0,
		'wasp_z': -18.0,
		'centipede_x': -40.0,
		'centipede_z': -40.0,
		'centipede_active': false,
		'army_x': 60.0,
		'army_z': 20.0,
		'army_active': false,
		'herds': AphidHerd.make(),
	}
	d.merge(JumpingSpider.make())
	d.merge(RhinoBeetle.make())
	d.merge(FoodChain.make())
	return d
static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(['wasp_x', 'wasp_z', 'centipede_x', 'centipede_z', 'centipede_active', 'army_x', 'army_z', 'army_active']):
		return false
	if not d.centipede_active is bool or not d.army_active is bool:
		return false
	for k: String in ['wasp_x', 'wasp_z', 'centipede_x', 'centipede_z', 'army_x', 'army_z']:
		if not d[k] is float or not is_finite(d[k]):
			return false
	# Older schema-3 ecology blobs stay valid; Phase 1 keys are checked when present.
	if d.has('js_state') and not JumpingSpider.valid(d):
		return false
	if d.has('rh_state') and not RhinoBeetle.valid(d):
		return false
	if d.has('herds') and not AphidHerd.valid(d.herds):
		return false
	if d.has('wasp_mode') and not FoodChain.valid(d):
		return false
	return true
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
static func ensure(eco: Dictionary) -> void:
	var fresh := make()
	for k in fresh:
		if not eco.has(k):
			eco[k] = fresh[k].duplicate(true) if (fresh[k] is Dictionary or fresh[k] is Array) else fresh[k]
static func step(s: Variant, eco: Dictionary, dt: float, live: bool) -> void:
	if not live or dt <= 0.0 or not is_finite(dt) or s == null:
		return
	ensure(eco)
	var secs := float(_get_val(s, 'seconds', 0.0))
	var challenge := clampi(int(_get_val(s, 'challenge', 0)), 0, 2)
	var ni := Night.info(secs, challenge)
	var night_on := String(ni.phase) in ['dusk', 'night']
	var spawn := float(ni.get('spawn_mult', 1.0))
	eco['wasp_x'] = cos(secs * 0.25) * 28.0
	eco['wasp_z'] = -18.0 + sin(secs * 0.25) * 16.0
	eco['centipede_active'] = night_on and challenge > 0
	if bool(eco.centipede_active):
		eco['centipede_x'] = -40.0 + sin(secs * 0.2) * 18.0
		eco['centipede_z'] = -40.0 + cos(secs * 0.2) * 12.0
	eco['army_active'] = challenge > 0 and fposmod(secs, 60.0) >= 35.0
	if bool(eco.army_active):
		eco['army_x'] = 40.0 + sin(secs * 0.15) * 24.0
		eco['army_z'] = 18.0 + cos(secs * 0.12) * 14.0
	# Night expeditions spawn extra hunting pressure.
	if night_on and challenge > 0 and spawn > 1.2:
		eco['centipede_active'] = true
	var wasp_before := Vector2(float(eco.wasp_x), float(eco.wasp_z))
	FoodChain.step(s, eco, dt, live)
	JumpingSpider.step(s, eco, dt, live)
	RhinoBeetle.step(s, eco, dt, live)
	if eco.get('herds') is Array:
		AphidHerd.step(s, eco.herds, dt, live, eco)
	if challenge <= 0:
		return
	var vel = _get_val(s, 'velocity', null)
	if vel is Vector2 and vel == Vector2.ZERO:
		return
	var p = _get_val(s, 'p', null)
	if not (p is Vector2):
		return
	var pv: Vector2 = p
	var dmg := 0.0
	var wasp_now := Vector2(float(eco.wasp_x), float(eco.wasp_z))
	if pv.distance_squared_to(wasp_now) <= 6.25 or pv.distance_squared_to(wasp_before) <= 6.25:
		dmg += 1.5
	if bool(eco.centipede_active) and pv.distance_squared_to(Vector2(float(eco.centipede_x), float(eco.centipede_z))) <= 7.84:
		dmg += 2.5
	if bool(eco.army_active) and pv.distance_squared_to(Vector2(float(eco.army_x), float(eco.army_z))) <= 9.0:
		dmg += 2.0
	if dmg > 0.0:
		var hp := float(_get_val(s, 'hp', -1.0))
		if hp >= 0.0:
			var scale := float(ni.get('aggression', 1.0))
			var floor_hp := 1.0
			if s is Object and s.has_method('hp_floor'):
				floor_hp = float(s.hp_floor())
			_set_val(s, 'hp', maxf(floor_hp, hp - dmg * (1.0 if challenge == 1 else 1.5) * scale * dt))
