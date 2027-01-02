extends SceneTree
## One clean run, four numbers. Every walk goes through Wk.step(), so a stall is the bot's answer
## (false) and not a silent gap in the line.
const Wk = preload("res://tests/probes/_walk.gd")
const H = preload("res://src/House.gd")

var t0 := 0.0
var acts := 0
var last_verb := ''
var verb_log := []          # [t, verb]
var key_log := []           # [t, key, text]
var last_key := ''
var empty_since := -1.0
var empty_best := [0.0, -1.0, -1.0]   # length, from, to
var walk_fails := 0
var line_at := {}
var marks := [15.0, 30.0, 60.0, 90.0]
var next_mark := 0
var loop_time := -1.0
var trips3_time := -1.0

var last_dbg := -1

func _note(a: String, s) -> void:
	acts += 1
	last_verb = a
	verb_log.append([float(s.seconds) - t0, a])

func _act(main) -> bool:
	var s = main.s
	var a: String = String(s.action())
	var gk := String(main.ui.guidance_key())
	# 'look' toggles the sense and moves nothing: pressing it is how the bot sat still for minutes.
	if a == 'look': return false
	if a == 'drop' and String(s.cargo) == 'crumb': return false
	if a == 'drop' and gk == 'dp_out': return false
	if a != '': print("ACT t=%.1f a=[%s] gk=%s p=%s inside=%s" % [float(s.seconds) - t0, a, gk, str(s.p), str(s.inside)]); _note(a, s); s.interact(); return true
	if gk == 'od_gather' and s.p.distance_to(main.B.NEAR_FOOD) <= 2.4 and main.B.near_food_ready(s):
		print("PILE t=%.1f d=%.2f ready=%s trips=%d" % [float(s.seconds) - t0, s.p.distance_to(main.B.NEAR_FOOD), str(main.B.near_food_ready(s)), int(s.get('trips'))])
		_note('md_crumb', s); main.B.act(s, 'md_crumb'); return true
	var b: String = String(main.B.action(s))
	if b != '':
		var okb: bool = main.B.act(s, b)
		if b == 'md_crumb' and int(t0 + float(s.seconds) - t0) >= 0:
			print("BIO t=%.1f b=%s ok=%s trips=%s stocks=%s known_od_done=%s" % [float(s.seconds) - t0, b, str(okb), str(s.get('trips')), str(s.get('stocks')), str(s.known.has('od_done'))])
		_note(b, s); return true
	var n: String = String(main.W.A.Nursery.action(s))
	if n != '': _note(n, s); main.W.A.Nursery.act(s, n); return true
	var d: String = String(main.W.D.action(s))
	if d != '': _note(d, s); main.W.D.act(s, d); return true
	var hh: String = String(H.action(s))
	if hh != '': _note(hh, s); H.act(s, hh); return true
	return false

func _initialize() -> void:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i in 8: await process_frame
	main.command('slot0')
	for i in 20: await process_frame
	var s = main.s
	Engine.time_scale = 20.0
	t0 = float(s.seconds)
	Wk.reset()
	var frames := 0
	var t := 0.0
	var horizon := float(OS.get_environment('HORIZON')) if OS.get_environment('HORIZON') != '' else 600.0
	while t < horizon and frames < 40000:
		frames += 1
		await process_frame
		t = float(s.seconds) - t0
		if main.ui != null and main.ui.pending_ending():
			main.ui.dismiss_ending()
			print("DISMISSED ending card at t=%.1f" % t)
		var k: String = String(main.ui.guidance_key()) if main.ui != null else ''
		var txt: String = String(main.ui.text(k)) if main.ui != null else ''
		if k != last_key:
			key_log.append([t, k, txt])
			last_key = k
		# The line is empty only when it has nothing to say: an ending card waiting is not a gap.
		if txt.strip_edges() == '' and not (main.ui != null and main.ui.pending_ending()):
			if empty_since < 0.0: empty_since = t
		else:
			if empty_since >= 0.0:
				var len_e: float = t - empty_since
				if len_e > float(empty_best[0]) and empty_since >= 60.0:
					empty_best = [len_e, empty_since, t]
				empty_since = -1.0
		if next_mark < marks.size() and t >= float(marks[next_mark]):
			line_at[marks[next_mark]] = txt
			next_mark += 1
		if trips3_time < 0.0 and int(s.get('trips')) >= 3: trips3_time = t
		if loop_time < 0.0 and k == 'od_queen': loop_time = t
		var target: Vector2 = main.ui.objective_pos() if main.ui != null else s.p
		if int(t / 5.0) != last_dbg:
			last_dbg = int(t / 5.0)
			print("DBG t=%.1f p=%s inside=%s zone=%s cargo=%s key=%s target=%s d=%.1f" % [t, str(s.p), str(s.inside), str(s.zone), str(s.cargo), k, str(target), s.p.distance_to(target)])
		if Wk.step(main, target):
			if not _act(main):
				# Standing on the arrow with nothing to press: the arrow is a nest-floor spot seen from
				# the garden, where the wall stops the player at zero distance. The way in is the mouth.
				if not bool(s.inside) and not bool(s.deep) and int(s.zone) == 0 and Wk._via == Vector2.INF:
					Wk._via = main.W.HOME
					Wk._no_progress = 0
	if empty_since >= 0.0:
		var len_e: float = t - empty_since
		if len_e > float(empty_best[0]) and empty_since >= 60.0:
			empty_best = [len_e, empty_since, t]
	print("=== STATIONS (key changes) ===")
	for r in key_log:
		print("  %6.1f  %-16s [%s]" % [r[0], r[1], r[2]])
	print("=== GAPS from 60 s ===")
	var best := 0.0; var best_from := -1.0; var best_to := -1.0
	for i in range(1, key_log.size()):
		var a: float = key_log[i][0]
		var b: float = key_log[i - 1][0]
		if b >= 60.0 and a - b > best:
			best = a - b; best_from = b; best_to = a
	print("LONGEST_KEY_GAP %.1f s  (%.1f -> %.1f)" % [best, best_from, best_to])
	print("LONGEST_EMPTY_LINE %.1f s  (%.1f -> %.1f)" % [float(empty_best[0]), float(empty_best[1]), float(empty_best[2])])
	print("=== VERBS in the first 61 s ===")
	var seen := {}
	for v in verb_log:
		if float(v[0]) <= 61.0:
			seen[v[1]] = int(seen.get(v[1], 0)) + 1
			print("  %6.1f  %s" % [v[0], v[1]])
	print("DISTINCT_VERBS_61 %d : %s" % [seen.size(), str(seen.keys())])
	print("=== OPENING LOOP ===")
	print("TRIPS3_AT %.1f   QUEEN_KEY_AT %.1f" % [trips3_time, loop_time])
	print("=== LINE AT ===")
	for m in marks: print("  t=%5.1f  [%s]" % [m, String(line_at.get(m, '(not reached)'))])
	print("walk_fails=%d frames=%d sim=%.1f" % [walk_fails, frames, t])
	quit(0)
