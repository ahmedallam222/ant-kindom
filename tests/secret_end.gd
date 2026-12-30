extends SceneTree
# The secret street ending (seal + brood move + yard resin) had no test. This drives it the way a player
# does, from the position to the key to the act, and checks that every one of the three pieces is
# required: drop any one and the ending must not be granted.
const W = preload('res://src/World.gd')
const S = preload('res://src/Street.gd')

func setup() -> Variant:
	var s = W.new()
	s.zone = 6
	s.inside = false
	s.deep = false
	for k in ['h_white', 'h_pass', 'h_trade']:
		if not s.known.has(k): s.known.append(k)
	var st: Dictionary = S.fix(s)
	# the caravan's own arrival is covered by street_chain; here the post just has to exist
	st.chamber = 'line'
	st.settled = true
	st.kin = 'gift'
	return s

func _initialize() -> void:
	var fails: Array = []

	# 1. the line comes first: at the gap with nothing in hand the key is the line, and there is no ending
	var s = setup()
	var st: Dictionary = S.fix(s)
	s.p = S.GAP
	s.cargo = ''
	if S.action(s) != 'st_line':
		fails.append('at the gap the key is %s, not st_line' % S.action(s))
	S.act(s, 'st_line')
	if not bool(st.line):
		fails.append('st_line did not open the tunnel')
	if st.ends.has('secret'):
		fails.append('the secret was granted with only the line')

	# 2. sealing without the yard resin is refused, and says why
	s.p = S.GAP
	if S.action(s) != 'st_seal':
		fails.append('after the line the gap offers %s, not st_seal' % S.action(s))
	S.act(s, 'st_seal')
	if bool(st.sealed):
		fails.append('the gap sealed without the yard resin')
	if s.notice != 'st_need_resin':
		fails.append('sealing without resin said %s' % s.notice)

	# 3. with the resin it seals, and the ending still waits for the brood
	s.known.append('y_resin')
	s.p = S.GAP
	S.act(s, S.action(s))
	if not bool(st.sealed):
		fails.append('the gap did not seal with the yard resin')
	if st.ends.has('secret'):
		fails.append('the secret was granted before the brood moved')

	# 4. the brood: taken at the post, tucked at the refuge
	s.p = S.post(st)
	s.cargo = ''
	if S.action(s) != 'st_brood':
		fails.append('at the post the key is %s, not st_brood' % S.action(s))
	S.act(s, 'st_brood')
	if s.cargo != 'brood':
		fails.append('taking the brood left the cargo as %s' % s.cargo)
	s.p = S.REF
	if S.action(s) != 'st_tuck':
		fails.append('at the refuge carrying the brood the key is %s, not st_tuck' % S.action(s))
	S.act(s, 'st_tuck')
	if not bool(st.moved):
		fails.append('the brood did not move')
	if s.cargo != '':
		fails.append('tucking the brood left the cargo as %s' % s.cargo)

	# 5. all three pieces: the secret ending fires, and it is announced
	if not st.ends.has('secret'):
		fails.append('the secret ending was not granted with the line, the seal and the brood')
	if String(st.ending) != 'secret':
		fails.append('the ending is %s, not secret' % String(st.ending))
	if not s.known.has('st_secret'):
		fails.append('the secret ending was not announced to the player')
	var n_after: int = int(st.n)
	S.check(s, st)
	if int(st.n) != n_after:
		fails.append('the secret ending fired twice')

	# 6. drop any one piece and it must not be granted
	for missing in ['line', 'sealed', 'moved', 'resin']:
		var t = setup()
		var ts: Dictionary = S.fix(t)
		ts.line = missing != 'line'
		ts.sealed = missing != 'sealed'
		ts.moved = missing != 'moved'
		if missing != 'resin': t.known.append('y_resin')
		S.check(t, ts)
		if ts.ends.has('secret'):
			fails.append('the secret was granted without the %s' % missing)

	print('secret: line=%s sealed=%s moved=%s resin=%s ends=%s' % [str(st.line), str(st.sealed), str(st.moved), str(s.known.has('y_resin')), str(st.ends)])
	if fails.size() > 0:
		for f in fails: print('FAIL: ', f)
		print('SECRET_END FAIL (%d)' % fails.size())
		quit(1)
		return
	print('SECRET_END OK')
	quit(0)
