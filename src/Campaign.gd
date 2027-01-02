extends RefCounted
# Multi-chapter colony campaign plus repeating expedition bounties.
# Progress lives inside the schema-3 quests extra dict.
const Landmarks = preload('res://src/Landmarks.gd')
const Territory = preload('res://src/Territory.gd')
## `reward` is rations, and a ration is 20 s of the colony's clock. It used to be three for every chapter,
## which made the founding eight rations of gathering pay the same as both bosses and every sector: a chapter
## that takes an evening paid one minute of colony life. The reward follows the work now.
const CHAPTERS := [
	{'id': 'ch_forage', 'title_key': 'ch_forage', 'target': Vector2(0.0, 18.0), 'reward': 3},
	{'id': 'ch_landmarks', 'title_key': 'ch_landmarks', 'target': Vector2(-12.0, 78.0), 'reward': 6},
	{'id': 'ch_mutate', 'title_key': 'ch_mutate', 'target': Vector2(0.0, 18.0), 'reward': 6},
	{'id': 'ch_territory', 'title_key': 'ch_territory', 'target': Vector2(22.0, -12.0), 'reward': 10},
	{'id': 'ch_bosses', 'title_key': 'ch_bosses', 'target': Vector2(-22.0, -62.0), 'reward': 12},
	{'id': 'ch_survive', 'title_key': 'ch_survive', 'target': Vector2(0.0, 0.0), 'reward': 10},
]
const BOUNTIES := [
	{'id': 'b_worm', 'title_key': 'b_worm', 'reward': 3},
	{'id': 'b_picnic', 'title_key': 'b_picnic', 'reward': 4},
	{'id': 'b_cover', 'title_key': 'b_cover', 'reward': 3},
	{'id': 'b_herd', 'title_key': 'b_herd', 'reward': 2},
]

static func make() -> Dictionary:
	return {
		'chapter': 'ch_forage',
		'done': {},
		'claimed': {},
		'bounty': 'b_worm',
		'bounty_done': false,
		'bounty_claimed': false,
		'bounty_cycle': 0,
		'events_seen': 0,
		'worms': 0,
		'picnics': 0,
		'covers': 0,
	}

static func valid(d: Variant) -> bool:
	if not d is Dictionary or not d.has_all(make().keys()):
		return false
	if not d.chapter is String or not d.done is Dictionary or not d.claimed is Dictionary:
		return false
	if not d.bounty is String or not d.bounty_done is bool or not d.bounty_claimed is bool:
		return false
	for k: String in ['bounty_cycle', 'events_seen', 'worms', 'covers', 'picnics']:
		if not d[k] is int or int(d[k]) < 0:
			return false
	return true

static func ensure_quests(qd: Dictionary) -> Dictionary:
	if not qd.get('campaign') is Dictionary:
		qd['campaign'] = make()
	var c: Dictionary = qd.campaign
	var fresh := make()
	for k in fresh:
		if not c.has(k):
			c[k] = fresh[k].duplicate(true) if (fresh[k] is Dictionary) else fresh[k]
	qd['campaign'] = c
	return c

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

static func blob(s: Variant) -> Dictionary:
	var qd = _get_val(s, 'quests', null)
	if not qd is Dictionary:
		qd = {'campaign': make()}
		_set_val(s, 'quests', qd)
	return ensure_quests(qd)

static func _complete(s: Variant, cid: String) -> bool:
	match cid:
		'ch_forage':
			var st = _get_val(s, 'stocks', 0)
			var n := 0
			if st is Dictionary:
				n = int(st.get('crumb', 0))
			elif st is int or st is float:
				n = int(st)
			return n >= 8 or int(_get_val(s, 'taken', 0)) > 0
		'ch_landmarks':
			var lm = _get_val(s, 'landmarks', {})
			if not lm is Dictionary:
				return false
			return bool(lm.get('honey_taken', false)) and bool(lm.get('watch_taken', false)) and bool(lm.get('cap_taken', false)) and bool(lm.get('toy_taken', false))
		'ch_mutate':
			var m = _get_val(s, 'mutations', {})
			if not m is Dictionary:
				return false
			return int(m.get('mandibles', 0)) + int(m.get('acid', 0)) + int(m.get('claws', 0)) + int(m.get('caste_guard', 0)) + int(m.get('caste_scout', 0)) + int(m.get('caste_medic', 0)) > 0
		'ch_territory':
			var t = _get_val(s, 'territory', {})
			if not t is Dictionary or not t.get('sectors') is Dictionary:
				return false
			for id: String in Territory.SECTORS:
				var sec = t.sectors.get(id, {})
				if not sec is Dictionary or String(sec.get('owner', '')) != 'player':
					return false
			return true
		'ch_bosses':
			var b = _get_val(s, 'bosses', {})
			if not b is Dictionary:
				return false
			var mantis = b.get('mantis', {})
			var frog = b.get('frog', {})
			return mantis is Dictionary and frog is Dictionary and bool(mantis.get('defeated', false)) and bool(frog.get('defeated', false))
		'ch_survive':
			var c := blob(s)
			var wx = _get_val(s, 'world_events', {})
			var seen := int(c.events_seen)
			if wx is Dictionary and int(wx.get('cycle', 0)) > 0:
				seen += 1
			return seen >= 2
	return false

static func _bounty_ready(s: Variant, bid: String) -> bool:
	var c := blob(s)
	match bid:
		'b_worm':
			return int(c.worms) > 0
		'b_picnic':
			return int(c.picnics) > 0
		'b_cover':
			return int(c.covers) > 0
		'b_herd':
			var eco = _get_val(s, 'ecology', {})
			if eco is Dictionary and eco.get('herds') is Array:
				for h in eco.herds:
					if h is Dictionary and float(h.get('tended', 0.0)) > 0.0:
						return true
			return false
	return false

static func note(s: Variant, key: String) -> void:
	var c := blob(s)
	if key == 'worm':
		c['worms'] = int(c.worms) + 1
	elif key == 'picnic':
		c['picnics'] = int(c.picnics) + 1
	elif key == 'cover':
		c['covers'] = int(c.covers) + 1
	elif key == 'event':
		c['events_seen'] = int(c.events_seen) + 1
	var qd = _get_val(s, 'quests', {})
	if qd is Dictionary:
		qd['campaign'] = c
		_set_val(s, 'quests', qd)

## How far along the current chapter is, as a pair the journal can print: what the player has, what the
## chapter needs. A chapter that shows only its name tells the player nothing about whether they are close.
static func progress(s: Variant, cid: String) -> Array:
	match cid:
		'ch_forage':
			var st = _get_val(s, 'stocks', 0)
			var n := 0
			if st is Dictionary:
				n = int(st.get('crumb', 0))
			elif st is int or st is float:
				n = int(st)
			return [mini(n, 8), 8]
		'ch_landmarks':
			var lm = _get_val(s, 'landmarks', {})
			var got := 0
			if lm is Dictionary:
				for k: String in ['honey_taken', 'watch_taken', 'cap_taken', 'toy_taken']:
					if bool(lm.get(k, false)): got += 1
			return [got, 4]
		'ch_mutate':
			var m = _get_val(s, 'mutations', {})
			var any := 0
			if m is Dictionary:
				for k: String in ['mandibles', 'acid', 'claws', 'caste_guard', 'caste_scout', 'caste_medic']:
					if int(m.get(k, 0)) > 0: any = 1
			return [any, 1]
		'ch_territory':
			var t = _get_val(s, 'territory', {})
			var own := 0
			var all := Territory.SECTORS.size()
			if t is Dictionary and t.get('sectors') is Dictionary:
				for id: String in Territory.SECTORS:
					var sec = t.sectors.get(id, {})
					if sec is Dictionary and String(sec.get('owner', '')) == 'player': own += 1
			return [own, all]
		'ch_bosses':
			var b = _get_val(s, 'bosses', {})
			var down := 0
			if b is Dictionary:
				for k: String in ['mantis', 'frog']:
					var one = b.get(k, {})
					if one is Dictionary and bool(one.get('defeated', false)): down += 1
			return [down, 2]
		'ch_survive':
			var c := blob(s)
			var seen := int(c.events_seen)
			var wx = _get_val(s, 'world_events', {})
			if wx is Dictionary and int(wx.get('cycle', 0)) > 0: seen += 1
			return [mini(seen, 2), 2]
	return [0, 1]

static func step(s: Variant, dt: float, live: bool) -> void:
	if s == null or dt <= 0.0 or not live:
		return
	var c := blob(s)
	var finished := ''
	for ch in CHAPTERS:
		var cid := String(ch.id)
		if _complete(s, cid):
			if not bool(c.done.get(cid, false)): finished = cid
			c.done[cid] = true
	var next := String(c.chapter)
	for ch in CHAPTERS:
		var cid := String(ch.id)
		if not bool(c.done.get(cid, false)):
			next = cid
			break
		next = cid
	c['chapter'] = next
	# A chapter finishing is the session's news, and it used to happen in silence: the player had to open the
	# journal to find out. It takes the line for a moment and says where the reward is.
	if finished != '' and s is Object and s.has_method('say'):
		_set_val(s, 'changed', 'camp_done')
		_set_val(s, 'changed_until', float(_get_val(s, 'seconds', 0.0)) + 4.0)
		s.say('camp_done', 'chime')
	if bool(c.done.get('ch_forage', false)):
		var secs := float(_get_val(s, 'seconds', 0.0))
		var cycle := int(floor(secs / 180.0))
		if cycle != int(c.bounty_cycle):
			c['bounty_cycle'] = cycle
			c['bounty'] = String(BOUNTIES[cycle % BOUNTIES.size()].id)
			c['bounty_done'] = false
			c['bounty_claimed'] = false
			c['worms'] = 0
			c['picnics'] = 0
			c['covers'] = 0
		if _bounty_ready(s, String(c.bounty)):
			c['bounty_done'] = true
	var qd = _get_val(s, 'quests', {})
	if qd is Dictionary:
		qd['campaign'] = c
		_set_val(s, 'quests', qd)

## What a chapter pays, in rations. Three for everything used to be the whole table.
static func chapter_reward(cid: String) -> int:
	for ch in CHAPTERS:
		if String(ch.id) == cid:
			return int(ch.get('reward', 3))
	return 3

static func claim_chapter(s: Variant, cid: String) -> bool:
	var c := blob(s)
	if not bool(c.done.get(cid, false)) or bool(c.claimed.get(cid, false)):
		return false
	c.claimed[cid] = true
	_set_val(s, 'stocks', int(_get_val(s, 'stocks', 0)) + chapter_reward(cid))
	var qd = _get_val(s, 'quests', {})
	if qd is Dictionary:
		qd['campaign'] = c
	_set_val(s, 'dirty', true)
	if s is Object and s.has_method('say'):
		s.say('ch_claim', 'chime')
	return true

static func claim_bounty(s: Variant) -> bool:
	var c := blob(s)
	if not bool(c.bounty_done) or bool(c.bounty_claimed):
		return false
	c['bounty_claimed'] = true
	var reward := 2
	for b in BOUNTIES:
		if String(b.id) == String(c.bounty):
			reward = int(b.reward)
	_set_val(s, 'stocks', int(_get_val(s, 'stocks', 0)) + reward)
	var qd = _get_val(s, 'quests', {})
	if qd is Dictionary:
		qd['campaign'] = c
	_set_val(s, 'dirty', true)
	if s is Object and s.has_method('say'):
		s.say('b_claim', 'chime')
	return true

static func objective_line(s: Variant) -> String:
	var c := blob(s)
	if bool(c.done.get('ch_forage', false)) and not bool(c.bounty_claimed) and String(c.bounty) != '':
		return String(c.bounty)
	return String(c.chapter)

static func target_pos(s: Variant) -> Vector2:
	var c := blob(s)
	var cid := String(c.chapter)
	for ch in CHAPTERS:
		if String(ch.id) == cid:
			return ch.target as Vector2
	return Vector2(0.0, 18.0)
