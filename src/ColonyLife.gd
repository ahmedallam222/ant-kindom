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
		'resin': 0,
		'torch': 0.0,
		'flying': false,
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
	if not d.resin is int or d.resin < 0 or d.resin > 999:
		return false
	if not d.torch is float or not is_finite(d.torch) or d.torch < 0.0 or d.torch > 180.0:
		return false
	if not d.flying is bool:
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
# Founding the daughter colony is the biggest reward in the catalogue, and it used to be one free tap
# in the journal from the first minute. It now needs the colony to have raised two new workers from the
# queen (the brood it is made of) and the nest to have been below once, and it costs stocks.
const DAUGHTER_STOCKS:=6
const DAUGHTER_BROOD:=2
static func can_found_daughter(s: Variant) -> bool:
	if s == null: return false
	if bool(s.life.get('daughter_colony', false)): return false
	if not s.known.has('d_shaft'): return false
	if int(s.atlas.nursery.get('born', 0)) < DAUGHTER_BROOD: return false
	return int(s.stocks) >= DAUGHTER_STOCKS
static func found_daughter_colony(s: Variant) -> bool:
	if not can_found_daughter(s): return false
	s.stocks = int(s.stocks) - DAUGHTER_STOCKS
	found_daughter(s.life)
	s.dirty = true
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
static func light_torch(life: Dictionary) -> bool:
	var r := int(life.get('resin', 0))
	if r <= 0:
		return false
	life['resin'] = r - 1
	life['torch'] = minf(180.0, float(life.get('torch', 0.0)) + 60.0)
	return true
static func collect_honeydew(s: Variant) -> int:
	if s == null:
		return 0
	var life: Dictionary = s.life
	var amt := int(life.get('honeydew', 0))
	if amt <= 0:
		return 0
	life['honeydew'] = 0
	s.stocks = int(s.stocks) + amt
	return amt
static func upgrade_aphids(s: Variant) -> bool:
	if s == null:
		return false
	var life: Dictionary = s.life
	var count := int(life.get('aphids', 0))
	if count >= MAX_APHIDS or int(s.stocks) < 2:
		return false
	s.stocks = int(s.stocks) - 2
	life['aphids'] = count + 1
	return true
static func toggle_fly(life: Dictionary) -> bool:
	if not bool(life.get('fly_mount', false)):
		return false
	life['flying'] = not bool(life.get('flying', false))
	return true
static func step(life: Dictionary, dt: float, rain: bool) -> void:
	if dt <= 0.0 or not is_finite(dt):
		return
	var torch := float(life.get('torch', 0.0))
	if torch > 0.0:
		life['torch'] = maxf(0.0, torch - dt * (1.4 if rain else 1.0))
	var aphids := int(life.get('aphids', 0))
	if aphids <= 0:
		return
	var rate := 0.5 if rain else 1.0
	var t := float(life.get('honeydew_timer', 0.0)) + dt * rate
	while t >= HONEYDEW_INTERVAL:
		t -= HONEYDEW_INTERVAL
		life['honeydew'] = int(life.get('honeydew', 0)) + aphids
	life['honeydew_timer'] = t
