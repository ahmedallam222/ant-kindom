extends RefCounted
const Biomes := preload('res://src/BiomeRegistry.gd')
# Dynamic 4-type pheromone scent field (food, danger, rally, home), max 48 beacons.
const TYPES := ['food', 'danger', 'rally', 'home']
const MAX_NODES := 48
static func make() -> Dictionary:
	return {'nodes': []}
static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has('nodes') or not d.nodes is Array:
		return false
	if d.nodes.size() > MAX_NODES:
		return false
	for n in d.nodes:
		if not n is Dictionary or not n.has_all(['kind', 'x', 'z', 'power']):
			return false
		if not n.kind is String or n.kind not in TYPES:
			return false
		for k: String in ['x', 'z', 'power']:
			if not n[k] is float or not is_finite(n[k]):
				return false
		if float(n.power) <= 0.0:
			return false
	return true
static func _get_val(s: Variant, key: String, fallback: Variant) -> Variant:
	if s is Dictionary:
		return s[key] if s.has(key) else fallback
	var v = s.get(key)
	return v if v != null else fallback
static func _pheromone_dict(s: Variant) -> Dictionary:
	if s is Dictionary:
		if s.has('pheromones') and s['pheromones'] is Dictionary:
			return s['pheromones']
		if s.has('pheromone') and s['pheromone'] is Dictionary:
			return s['pheromone']
		return s
	var pds = s.get('pheromones')
	if pds is Dictionary:
		return pds
	var pd = s.get('pheromone')
	if pd is Dictionary:
		return pd
	return make()
static func drop(s: Variant, kind: String, power: float = 1.0) -> bool:
	if s == null or kind not in TYPES or power <= 0.0 or not is_finite(power):
		return false
	var pd := _pheromone_dict(s)
	if not pd.has('nodes') or not pd.nodes is Array:
		pd['nodes'] = []
	var p = _get_val(s, 'p', Vector2.ZERO)
	if not (p is Vector2):
		return false
	var nodes: Array = pd['nodes']
	if nodes.size() >= MAX_NODES:
		var weak_idx := 0
		var weak_p := float(nodes[0].power)
		for i in range(1, nodes.size()):
			var pw := float(nodes[i].power)
			if pw < weak_p:
				weak_p = pw
				weak_idx = i
		nodes.remove_at(weak_idx)
	nodes.append({'kind': kind, 'x': float(p.x), 'z': float(p.y), 'power': float(power)})
	return true
static func strongest(pd: Dictionary, q: Vector2, kind: String, max_dist: float = 28.0) -> Dictionary:
	if not pd.has('nodes') or not pd.nodes is Array:
		return {}
	var best: Dictionary = {}
	var best_score := 0.0
	for n in pd.nodes:
		if not n is Dictionary or String(n.get('kind', '')) != kind:
			continue
		var pos := Vector2(float(n.get('x', 0.0)), float(n.get('z', 0.0)))
		var dist := q.distance_to(pos)
		if dist > max_dist:
			continue
		var score := float(n.get('power', 0.0)) / (1.0 + dist * 0.1)
		if score > best_score:
			best_score = score
			best = n
	return best
static func step(s: Variant, dt: float, live: bool) -> void:
	if s == null or dt <= 0.0 or not is_finite(dt):
		return
	var pd := _pheromone_dict(s)
	if not pd.has('nodes') or not pd.nodes is Array:
		return
	var raining := false
	if s is Dictionary:
		raining = bool(s.get('rain_on', false))
	elif s.has_method('rain'):
		raining = bool(s.rain())
	else:
		raining = bool(_get_val(s, 'rain_on', false))
	var decay := (0.09 if raining else 0.03) * dt
	var nodes: Array = pd['nodes']
	var kept: Array = []
	for n in nodes:
		if not n is Dictionary:
			continue
		var pw := float(n.get('power', 0.0)) - decay
		if pw > 0.01:
			n['power'] = pw
			kept.append(n)
	pd['nodes'] = kept
	if not live:
		return
	var workers = _get_val(s, 'workers', null)
	if workers is Array:
		for w in workers:
			if not w is Dictionary or bool(w.get('busy', false)) or String(w.get('cargo', '')) != '' or not w.has('p') or not (w.p is Vector2):
				continue
			var wp: Vector2 = w.p
			var target := strongest(pd, wp, 'food', 20.0)
			if target.is_empty():
				target = strongest(pd, wp, 'rally', 20.0)
			if not target.is_empty():
				var tp := Vector2(float(target.x), float(target.z))
				var nxt := wp.move_toward(tp, 1.8 * dt)
				w['p'] = Biomes.clamp_world(wp, nxt)
