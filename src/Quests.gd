extends RefCounted
# Structured 10-quest tracker, one-time rewards, and 7 fast-travel waypoints.
const LifeMod = preload('res://src/ColonyLife.gd')
const Camp = preload('res://src/Campaign.gd')
const WAYPOINTS := {
	'home': Vector2(0.0, 18.0),
	'lagoon': Vector2(40.0, 0.0),
	'river': Vector2(84.0, 0.0),
	'desert': Vector2(38.0, 72.0),
	'forest': Vector2(-20.0, -50.0),
	'marsh': Vector2(132.0, 52.0),
	'cliff': Vector2(-142.0, -68.0),
}
const CATALOG := [
	{'id': 'q_river_falls', 'title_key': 'q_river_falls', 'target': Vector2(148.0, 0.0), 'reward_stocks': 2, 'reward_skill': 'swim', 'reward_amount': 8.0},
	{'id': 'q_desert_oasis', 'title_key': 'q_desert_oasis', 'target': Vector2(38.0, 72.0), 'reward_stocks': 2, 'reward_skill': 'climb', 'reward_amount': 5.0},
	{'id': 'q_forest_glow', 'title_key': 'q_forest_glow', 'target': Vector2(-58.0, -56.0), 'reward_stocks': 3, 'reward_skill': 'climb', 'reward_amount': 6.0},
	{'id': 'q_marsh_firefly', 'title_key': 'q_marsh_firefly', 'target': Vector2(122.0, 40.0), 'reward_stocks': 2, 'reward_skill': 'swim', 'reward_amount': 6.0},
	{'id': 'q_cliff_wings', 'title_key': 'q_cliff_wings', 'target': Vector2(-142.0, -68.0), 'reward_stocks': 3, 'reward_skill': 'climb', 'reward_amount': 10.0},
	{'id': 'q_aphid_ranch', 'title_key': 'q_aphid_ranch', 'target': Vector2(0.0, 18.0), 'reward_stocks': 3, 'reward_skill': 'diplomacy', 'reward_amount': 8.0},
	{'id': 'q_daughter_kingdom', 'title_key': 'q_daughter_kingdom', 'target': Vector2(0.0, 18.0), 'reward_stocks': 5, 'reward_skill': 'diplomacy', 'reward_amount': 12.0},
	{'id': 'q_human_survivor', 'title_key': 'q_human_survivor', 'target': Vector2(0.0, 0.0), 'reward_stocks': 3, 'reward_skill': 'combat', 'reward_amount': 8.0},
	{'id': 'q_border_intel', 'title_key': 'q_border_intel', 'target': Vector2(19.0, -11.0), 'reward_stocks': 2, 'reward_skill': 'diplomacy', 'reward_amount': 10.0},
	{'id': 'q_night_prowl', 'title_key': 'q_night_prowl', 'target': Vector2(0.0, -20.0), 'reward_stocks': 3, 'reward_skill': 'combat', 'reward_amount': 10.0},
]
static func catalog() -> Array:
	return CATALOG.duplicate(true)
static func make() -> Dictionary:
	return {
		'active': 'q_river_falls',
		'done': {},
		'claimed': {},
		'wps': {'home': true},
		'night_sec': 0.0,
		'human_seen': 0,
		'campaign': Camp.make(),
	}
static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(make().keys()):
		return false
	if not d.active is String or not d.done is Dictionary or not d.claimed is Dictionary or not d.wps is Dictionary:
		return false
	if not d.night_sec is float or not is_finite(d.night_sec) or float(d.night_sec) < 0.0:
		return false
	if not d.human_seen is int or int(d.human_seen) < 0:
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
static func _quests_dict(s: Variant) -> Dictionary:
	if s is Dictionary:
		if s.has('quests') and s['quests'] is Dictionary:
			return s['quests']
		return s
	var q = s.get('quests')
	if q is Dictionary:
		return q
	return make()
static func target_pos(s: Variant) -> Vector2:
	var qd := _quests_dict(s)
	var act_id := String(qd.get('active', 'q_river_falls'))
	for item in CATALOG:
		if String(item.id) == act_id:
			return item.target as Vector2
	return Vector2.ZERO
static func track(s: Variant, qid: String) -> bool:
	for item in CATALOG:
		if String(item.id) == qid:
			var qd := _quests_dict(s)
			qd['active'] = qid
			return true
	return false
static func claim(s: Variant, qid: String) -> bool:
	if s == null:
		return false
	var qd := _quests_dict(s)
	if not bool(qd.done.get(qid, false)) or bool(qd.claimed.get(qid, false)):
		return false
	for item in CATALOG:
		if String(item.id) == qid:
			qd.claimed[qid] = true
			var st = _get_val(s, 'stocks', null)
			if st is Dictionary:
				st['crumb'] = int(st.get('crumb', 0)) + int(item.reward_stocks)
			elif st is int:
				_set_val(s, 'stocks', st + int(item.reward_stocks))
			var life = _get_val(s, 'life', null)
			if life is Dictionary:
				LifeMod.gain_skill(life, String(item.reward_skill), float(item.reward_amount))
			return true
	return false
static func step(s: Variant, dt: float, live: bool) -> void:
	if not live or s == null or dt <= 0.0 or not is_finite(dt):
		return
	var qd := _quests_dict(s)
	var p = _get_val(s, 'p', null)
	if p is Vector2:
		var pv: Vector2 = p
		for wp_id: String in WAYPOINTS.keys():
			if not bool(qd.wps.get(wp_id, false)) and pv.distance_to(WAYPOINTS[wp_id]) <= 12.0:
				qd.wps[wp_id] = true
	var secs := float(_get_val(s, 'seconds', 0.0))
	var ch := int(_get_val(s, 'challenge', 0))
	if ch > 0 and fposmod(secs, 240.0) >= 150.0:
		qd['night_sec'] = float(qd.get('night_sec', 0.0)) + dt
	var dir = _get_val(s, 'director', null)
	if dir is Dictionary and String(dir.get('phase', 'idle')) == 'active' and p is Vector2:
		var dp := Vector2(float(dir.get('x', 0.0)), float(dir.get('z', 0.0)))
		if not dir.has('x') or (p as Vector2).distance_to(dp) <= float(dir.get('radius', 0.0)) + 8.0:
			qd['human_seen'] = int(qd.get('human_seen', 0)) + 1
	var r = _get_val(s, 'river', {})
	var d = _get_val(s, 'desert', {})
	var f = _get_val(s, 'forest', {})
	var m = _get_val(s, 'marsh', {})
	var c = _get_val(s, 'cliff', {})
	var l = _get_val(s, 'life', {})
	var checks := {
		'q_river_falls': r is Dictionary and (bool(r.get('scoop', false)) or int(r.get('crossings', 0)) > 0),
		'q_desert_oasis': d is Dictionary and int(d.get('oasis_visits', 0)) > 0,
		'q_forest_glow': f is Dictionary and (int(f.get('glow_picked', 0)) > 0 or int(f.get('glow_seen', 0)) > 0),
		'q_marsh_firefly': m is Dictionary and (int(m.get('firefly', 0)) > 0 or int(m.get('fireflies_seen', 0)) > 0),
		'q_cliff_wings': c is Dictionary and bool(c.get('vista', false)),
		'q_aphid_ranch': l is Dictionary and (int(l.get('aphids', 0)) >= 3 or int(l.get('honeydew', 0)) >= 4),
		'q_daughter_kingdom': l is Dictionary and bool(l.get('daughter_colony', false)),
		'q_human_survivor': int(qd.get('human_seen', 0)) > 0,
		'q_border_intel': false,
		'q_night_prowl': float(qd.get('night_sec', 0.0)) >= 30.0,
	}
	var atlas = _get_val(s, 'atlas', null)
	if atlas is Dictionary and atlas.has('council') and atlas.council is Dictionary:
		checks['q_border_intel'] = float(atlas.council.get('leaf_report_at', -1.0)) >= 0.0
	for item in CATALOG:
		var qid := String(item.id)
		if bool(checks.get(qid, false)) and not bool(qd.done.get(qid, false)):
			qd.done[qid] = true
			# A quest used to finish in silence: nothing on screen said so and the reward sat locked in
			# the journal until the player happened to open it. Say it once, at the moment it happens.
			if s != null and not (s is Dictionary) and s.has_method('say'):
				s.say('q_done_cue')
		elif bool(checks.get(qid, false)):
			qd.done[qid] = true
	Camp.ensure_quests(qd)
	Camp.step(s, dt, live)
static func travel(s: Variant, wp_id: String) -> bool:
	if s == null or not WAYPOINTS.has(wp_id):
		return false
	if int(_get_val(s, 'zone', 0)) != 0 or bool(_get_val(s, 'inside', false)) or bool(_get_val(s, 'deep', false)):
		return false
	var rv = _get_val(s, 'river', null)
	if rv is Dictionary and bool(rv.get('riding', false)):
		return false
	var lk = _get_val(s, 'lake', null)
	if lk is Dictionary and bool(lk.get('riding', false)):
		return false
	var atlas = _get_val(s, 'atlas', null)
	if atlas is Dictionary and atlas.has('sea') and atlas.sea is Dictionary:
		if bool(atlas.sea.get('active', false)) or bool(atlas.sea.get('swim', false)):
			return false
	var qd := _quests_dict(s)
	if not bool(qd.wps.get(wp_id, false)):
		return false
	_set_val(s, 'p', WAYPOINTS[wp_id])
	_set_val(s, 'velocity', Vector2.ZERO)
	_set_val(s, 'dirty', true)
	return true
