extends RefCounted
# Real interactive verbs across all 5 expanded biomes.
const Biomes = preload('res://src/BiomeRegistry.gd')
const RiverMod = preload('res://src/River.gd')
const DesertMod = preload('res://src/Desert.gd')
const ForestMod = preload('res://src/Forest.gd')
const MarshMod = preload('res://src/Marsh.gd')
const CliffMod = preload('res://src/Cliff.gd')
const LifeMod = preload('res://src/ColonyLife.gd')

# The first food a new colony can reach. Every other harvest site is 68 m or more from HOME, which
# is a 24 s round trip running for two rations: before the player has a farm, feeding ten workers
# that way takes about three quarters of their time. This one is 32 m out, worth a single ration and
# on a 30 s cooldown, so it covers a small colony and stops being enough as the colony grows - short
# trips first, the far sites once the nest has outgrown them.
const NEAR_FOOD := Vector2(22.0, 4.0)
## Arm's length, not a field. At 4.5 m the node's prompt reached the outpost test spot at (20,0) and
## replaced the banking prompt the expedition test expects there; it is also just wrong for a pile
## half a metre wide. This matches the other garden interact radii (cookie 2.4, cap 3.5).
const NEAR_RADIUS := 2.4
const NEAR_COOLDOWN := 30.0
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
static func _outdoors_expanded(s: Variant) -> bool:
	if s == null:
		return false
	if int(_get_val(s, 'zone', 0)) != 0:
		return false
	if bool(_get_val(s, 'inside', false)) or bool(_get_val(s, 'deep', false)):
		return false
	var p = _get_val(s, 'p', null)
	if not (p is Vector2):
		return false
	# The garden counts now: the near food node sits there, a short run from the nest. Every other
	# action in this file keys off its own biome, so opening the gate costs nothing elsewhere.
	if Biomes.biome_at(p) == 'garden':
		return true
	return Biomes.in_expanded(p)
static func _add_stocks(s: Variant, amount: int) -> void:
	var st = _get_val(s, 'stocks', null)
	if st is Dictionary:
		st['crumb'] = int(st.get('crumb', 0)) + amount
	elif st is int:
		_set_val(s, 'stocks', st + amount)
## Whether the near food node has regrown. The screen reads this too, so the patch of crumbs on the
## ground can be gone while it is eaten and back when it is not: a hidden cooldown reads as a broken
## button, and the player standing on an empty patch learns the rule without being told.
static func near_food_ready(s: Variant) -> bool:
	var g = _get_val(s, 'garden', null)
	if not (g is Dictionary):
		return true
	var secs := float(_get_val(s, 'seconds', 0.0))
	# The opening pile does not rest. A rest of 30 s between the first three helpings left the new
	# player standing beside it for 30.3 s of a 33 s loop - the longest dead time in the game, in the
	# first minute, before they had any other reason to be there. The rest is a pacing tool for later,
	# when the player has something else to do while the pile recovers.
	var rest := 0.0 if int(_get_val(s, 'trips', 0)) < 3 else NEAR_COOLDOWN
	return secs >= float(g.get('crumb_at', -100.0)) + rest

static func action(s: Variant) -> String:
	if not _outdoors_expanded(s):
		return ''
	var p: Vector2 = _get_val(s, 'p', Vector2.ZERO)
	var b := Biomes.biome_at(p)
	var secs := float(_get_val(s, 'seconds', 0.0))
	var ch := int(_get_val(s, 'challenge', 1))
	if b == 'river':
		var r = _get_val(s, 'river', {})
		if r is Dictionary:
			if bool(r.get('riding', false)):
				return 'rv_leave'
			var raft_p := Vector2(float(r.get('raft_x', RiverMod.RAFT_START.x)), float(r.get('raft_z', RiverMod.RAFT_START.y)))
			if p.distance_to(raft_p) <= 4.5 or p.distance_to(RiverMod.RAFT_START) <= 4.5:
				return 'rv_board'
			if p.distance_to(RiverMod.WATERFALL) <= 6.0 and not bool(r.get('scoop', false)):
				return 'rv_scoop'
	elif b == 'desert':
		if p.distance_to(DesertMod.OASIS) <= DesertMod.OASIS_RADIUS:
			return 'ds_oasis'
	elif b == 'forest':
		var f = _get_val(s, 'forest', {})
		if ForestMod.glow_active(secs, ch) and (not (f is Dictionary) or secs >= float(f.get('glow_at', -100.0)) + 30.0):
			for site: Vector2 in ForestMod.FUNGI_SITES:
				if p.distance_to(site) <= 4.5:
					return 'fr_glow'
		if not (f is Dictionary) or secs >= float(f.get('resin_at', -100.0)) + 30.0:
			for rsite: Vector2 in ForestMod.RESIN_SITES:
				if p.distance_to(rsite) <= 4.5:
					return 'fr_resin'
	elif b == 'marsh':
		var m = _get_val(s, 'marsh', {})
		if p.distance_to(MarshMod.ISLANDS[0]) <= MarshMod.ISLAND_RADIUS and (not (m is Dictionary) or secs >= float(m.get('firefly_at', -100.0)) + 30.0):
			return 'ms_firefly'
		if p.distance_to(MarshMod.ISLANDS[1]) <= MarshMod.ISLAND_RADIUS and not MarshMod.gas_active(secs) and (not (m is Dictionary) or secs >= float(m.get('herb_at', -100.0)) + 30.0):
			return 'ms_herb'
	elif b == 'cliff':
		var c = _get_val(s, 'cliff', {})
		if p.distance_to(CliffMod.LOOKOUT) <= 5.5 and (not (c is Dictionary) or not bool(c.get('vista', false))):
			return 'cl_vista'
		if not (c is Dictionary) or secs >= float(c.get('amber_at', -100.0)) + 30.0:
			for asite: Vector2 in CliffMod.AMBER_SITES:
				if p.distance_to(asite) <= 4.5:
					return 'cl_amber'
	else:
		var g = _get_val(s, 'garden', {})
		if p.distance_to(NEAR_FOOD) <= NEAR_RADIUS and near_food_ready(s):
			return 'md_crumb'
	return ''
static func act(s: Variant, key: String) -> bool:
	if key == '' or action(s) != key:
		return false
	var life = _get_val(s, 'life', null)
	var secs := float(_get_val(s, 'seconds', 0.0))
	match key:
		'rv_board':
			var r = _get_val(s, 'river', null)
			if r is Dictionary:
				r['riding'] = true
				return true
		'rv_leave':
			var r = _get_val(s, 'river', null)
			if r is Dictionary:
				r['riding'] = false
				return true
		'rv_scoop':
			var r = _get_val(s, 'river', null)
			if r is Dictionary:
				r['scoop'] = true
			_add_stocks(s, 1)
			if life is Dictionary:
				LifeMod.gain_skill(life, 'swim', 5.0)
			return true
		'ds_oasis':
			_set_val(s, 'energy', 100.0)
			var hp := float(_get_val(s, 'hp', 100.0))
			_set_val(s, 'hp', minf(100.0, hp + 25.0))
			var d = _get_val(s, 'desert', null)
			if d is Dictionary:
				d['heat'] = 0.0
				d['oasis_visits'] = int(d.get('oasis_visits', 0)) + 1
			return true
		'fr_glow':
			_add_stocks(s, 2)
			var hp := float(_get_val(s, 'hp', 100.0))
			_set_val(s, 'hp', minf(100.0, hp + 15.0))
			var f = _get_val(s, 'forest', null)
			if f is Dictionary:
				f['glow_picked'] = int(f.get('glow_picked', 0)) + 1
				f['glow_at'] = secs
			return true
		'fr_resin':
			var f = _get_val(s, 'forest', null)
			if f is Dictionary:
				f['resin_at'] = secs
			if life is Dictionary:
				life['resin'] = int(life.get('resin', 0)) + 1
				LifeMod.gain_skill(life, 'climb', 3.0)
			return true
		'ms_firefly':
			var m = _get_val(s, 'marsh', null)
			if m is Dictionary:
				m['firefly'] = int(m.get('firefly', 0)) + 1
				m['firefly_at'] = secs
			if life is Dictionary:
				LifeMod.gain_skill(life, 'climb', 4.0)
			return true
		'ms_herb':
			var m = _get_val(s, 'marsh', null)
			if m is Dictionary:
				m['herb_at'] = secs
			var hp := float(_get_val(s, 'hp', 100.0))
			_set_val(s, 'hp', minf(100.0, hp + 20.0))
			_add_stocks(s, 1)
			return true
		'md_crumb':
			var g = _get_val(s, 'garden', null)
			if not (g is Dictionary):
				g = {}
				_set_val(s, 'garden', g)
			g['crumb_at'] = secs
			_add_stocks(s, 1)
			# A helping from the pile counts as a trip. The pile feeds the pantry directly instead of
			# filling the player's jaws, so without this the opening's third gather had nowhere to go:
			# only one carryable crumb exists beside the nest and the line kept asking for a fourth.
			if int(_get_val(s, 'trips', 0)) < 3: _set_val(s, 'trips', int(_get_val(s, 'trips', 0)) + 1)
			return true
		'cl_vista':
			var c = _get_val(s, 'cliff', null)
			if c is Dictionary:
				c['vista'] = true
				c['lookout_seen'] = true
			if life is Dictionary:
				LifeMod.gain_skill(life, 'climb', 30.0)
				LifeMod.unlock_mount(life)
			return true
		'cl_amber':
			var c = _get_val(s, 'cliff', null)
			if c is Dictionary:
				c['amber_at'] = secs
			if life is Dictionary:
				life['resin'] = int(life.get('resin', 0)) + 1
			_add_stocks(s, 2)
			return true
	return false
