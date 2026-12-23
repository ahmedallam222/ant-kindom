extends RefCounted
# Dawn/Day/Dusk/Night cycle derived purely from seconds and challenge level.
# Challenge: 0 = calm, 1 = balanced, 2 = harsh.
const DAY_LENGTH := 240.0
const PHASES := ['dawn', 'day', 'dusk', 'night']
const MIN_ENERGY := 10.0
static func info(seconds: float, challenge: int) -> Dictionary:
	var c := clampi(challenge, 0, 2)
	var u := fposmod(maxf(0.0, seconds), DAY_LENGTH) / DAY_LENGTH
	var phase := 'day'
	var light := 1.0
	var danger := 1.0
	var cold := 0.0
	var bloom := false
	var glow := 0.0
	if u < 0.125:
		phase = 'dawn'
		var k := u / 0.125
		light = lerpf(0.28, 1.0, k)
		glow = lerpf(0.65, 0.0, k)
		bloom = k < 0.4
		danger = 1.0 + (0.15 if c == 1 else (0.3 if c == 2 else 0.0)) * (1.0 - k)
	elif u < 0.625:
		phase = 'day'
		light = 1.0
		glow = 0.0
		bloom = false
		danger = 1.0
	elif u < 0.75:
		phase = 'dusk'
		var k := (u - 0.625) / 0.125
		light = lerpf(1.0, 0.22, k)
		glow = lerpf(0.0, 0.85, k)
		bloom = k > 0.55
		danger = 1.0 + (0.2 if c == 1 else (0.45 if c == 2 else 0.0)) * k
	else:
		phase = 'night'
		light = 0.18
		glow = 1.0
		bloom = true
		if c == 1:
			danger = 1.25
			cold = 0.35
		elif c == 2:
			danger = 1.55
			cold = 0.75
		else:
			danger = 1.0
			cold = 0.0
	var nocturnal := phase in ['dusk', 'night']
	var loot := 1.0
	var aggression := 1.0
	var spawn := 1.0
	if phase == 'dawn':
		loot = 1.1
		aggression = 0.95
	elif phase == 'dusk':
		loot = 1.25 + (0.1 if c == 2 else 0.0)
		aggression = 1.15 + (0.1 if c == 2 else 0.0)
		spawn = 1.2
	elif phase == 'night':
		loot = 1.45 + (0.2 if c == 1 else (0.4 if c == 2 else 0.0))
		aggression = 1.2 + (0.15 if c == 1 else (0.35 if c == 2 else 0.0))
		spawn = 1.35 + (0.15 if c == 2 else 0.0)
	return {
		'phase': phase,
		'light_factor': light,
		'danger_mult': danger,
		'cold_drain': cold,
		'night_bloom': bloom,
		'eye_glow': glow,
		'loot_mult': loot,
		'aggression': aggression,
		'spawn_mult': spawn,
		'nocturnal': nocturnal,
		'firefly': nocturnal,
	}
static func _is_outdoors(s: Variant) -> bool:
	if s == null:
		return false
	if s is Dictionary:
		if s.has('place'):
			return String(s.place) == 'surface'
		if s.has('indoors'):
			return not bool(s.indoors)
		return true
	var p = s.get('place')
	if p != null:
		return String(p) == 'surface'
	var ind = s.get('indoors')
	if ind != null:
		return not bool(ind)
	return true
static func _get_float(s: Variant, key: String, fallback: float) -> float:
	if s is Dictionary:
		return float(s[key]) if s.has(key) else fallback
	var v = s.get(key)
	return float(v) if v != null else fallback
static func _get_int(s: Variant, key: String, fallback: int) -> int:
	if s is Dictionary:
		return int(s[key]) if s.has(key) else fallback
	var v = s.get(key)
	return int(v) if v != null else fallback
static func step(s: Variant, dt: float, live: bool) -> void:
	if not live or dt <= 0.0 or not is_finite(dt) or s == null:
		return
	var challenge := _get_int(s, 'challenge', 0)
	if challenge <= 0:
		return
	if not _is_outdoors(s):
		return
	var secs := _get_float(s, 'seconds', 0.0)
	var d := info(secs, challenge)
	var drain := float(d.cold_drain)
	if drain <= 0.0:
		return
	# Mild cold energy drain; clamped so cold alone never kills the player.
	var energy := _get_float(s, 'energy', -1.0)
	if energy < 0.0:
		return
	var next_energy := maxf(minf(energy, MIN_ENERGY), energy - drain * dt)
	if s is Dictionary:
		s['energy'] = next_energy
	else:
		s.set('energy', next_energy)
