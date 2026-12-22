extends RefCounted
# Stage 10 colony life & progression: skills, specialization, aphid ranching, generation & fly mount.
const SKILLS := ['climb', 'swim', 'combat', 'diplomacy']
const SPECS := ['', 'scout', 'warrior', 'builder', 'healer']
const MAX_APHIDS := 8
const HONEYDEW_INTERVAL := 15.0
static func make() -> Dictionary:
	return {
		'climb': 0.0,
		'swim': 0.0,
		'combat': 0.0,
		'diplomacy': 0.0,
		'spec': '',
		'aphids': 2,
		'honeydew_timer': 0.0,
		'honeydew': 0,
		'generation': 1,
		'daughter_colony': false,
		'fly_mount': false,
	}
static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(make().keys()):
		return false
	for k: String in SKILLS:
		if not d[k] is float or not is_finite(d[k]) or d[k] < 0.0 or d[k] > 100.0:
			return false
	if not d.spec is String or d.spec not in SPECS:
		return false
	if not d.aphids is int or d.aphids < 0 or d.aphids > MAX_APHIDS:
		return false
	if not d.honeydew_timer is float or not is_finite(d.honeydew_timer) or d.honeydew_timer < 0.0:
		return false
	if not d.honeydew is int or d.honeydew < 0 or d.honeydew > 1 << 30:
		return false
	if not d.generation is int or d.generation < 1 or d.generation > 1 << 20:
		return false
	if not d.daughter_colony is bool or not d.fly_mount is bool:
		return false
	return true
static func gain_skill(life: Dictionary, kind: String, amount: float) -> void:
	if kind not in SKILLS or amount <= 0.0 or not is_finite(amount):
		return
	life[kind] = clampf(float(life.get(kind, 0.0)) + amount, 0.0, 100.0)
static func set_spec(life: Dictionary, spec: String) -> bool:
	if spec not in SPECS:
		return false
	life['spec'] = spec
	return true
static func found_daughter(life: Dictionary) -> bool:
	if bool(life.get('daughter_colony', false)):
		return false
	life['daughter_colony'] = true
	life['generation'] = int(life.get('generation', 1)) + 1
	return true
static func unlock_mount(life: Dictionary) -> bool:
	if bool(life.get('fly_mount', false)):
		return false
	if int(life.get('generation', 1)) >= 1 and float(life.get('climb', 0.0)) >= 25.0:
		life['fly_mount'] = true
		return true
	return false
static func step(life: Dictionary, dt: float, rain: bool) -> void:
	if dt <= 0.0 or not is_finite(dt):
		return
	var aphids := int(life.get('aphids', 0))
	if aphids <= 0:
		return
	var rate := 0.5 if rain else 1.0
	var t := float(life.get('honeydew_timer', 0.0)) + dt * rate
	while t >= HONEYDEW_INTERVAL:
		t -= HONEYDEW_INTERVAL
		life['honeydew'] = int(life.get('honeydew', 0)) + aphids
	life['honeydew_timer'] = t
