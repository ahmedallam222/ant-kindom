extends SceneTree
## The first ten minutes, played by a bot that only follows the guidance line.
##
## It walks toward the arrow at a fixed speed and presses the verb the game offers when it arrives.
## It is not a good player: it never explores, never fights, never goes anywhere the line does not
## name. That is the point - this measures what the game ASKS for and what it OPENS, not how clever
## a human is. Walking is done by moving the position along the arrow, so walls do not exist here.
const SPEED := 3.0
const H = preload("res://src/House.gd")

var seen := {}
var trace_step := 'A'
func _mark(tag: String, extra: String = '') -> void:
	trace_step = tag
	var f := FileAccess.open('/tmp/min_trace.txt', FileAccess.READ_WRITE)
	if f == null: f = FileAccess.open('/tmp/min_trace.txt', FileAccess.WRITE)
	f.seek_end()
	f.store_line(tag + ' ' + extra)
	f.close()
var acts := 0
var act_on := not OS.get_cmdline_user_args().has('walk')
var rows := []
var last_verb := ''
var prev_p := Vector2.ZERO
var slide := 0.0
var stuck := 0
var detour := Vector2.INF
var detour_left := 0
var detour_sign := 1.0
var order := []
var last_key := ''

func _act(main) -> void:
	if not act_on: return
	var s = main.s
	var a: String = String(s.action())
	# Standing at the fan with a crumb, the only verb offered is 'drop' - which throws away the crumb
	# the line just asked for. The bot drops nothing unless the line is the one that wants it.
	# The fan wants a crumb in hand; carrying the fungus out of the depths, the only verb the game
	# offers is 'drop'. Dropping it is the step the line is waiting for, so the bot drops anything that
	# is not the crumb it was asked for.
	var gk := String(main.ui.guidance_key())
	if a == 'drop' and String(s.cargo) == 'crumb': return
	if a == 'drop' and gk == 'dp_out': return
	if a != '': acts += 1; last_verb = a; s.interact(); return
	var b: String = String(main.B.action(s))
	if b != '': last_verb = b; acts += 1; main.B.act(s, b); return
	var n: String = String(main.W.A.Nursery.action(s))
	if n != '': last_verb = n; acts += 1; main.W.A.Nursery.act(s, n); return
	var d: String = String(main.W.D.action(s))
	if d != '': last_verb = d; acts += 1; main.W.D.act(s, d); return
	var hh: String = String(H.action(s))
	if hh != '': last_verb = hh; acts += 1; H.act(s, hh); return

func _initialize() -> void:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i in 8: await process_frame
	main.command('slot0')
	for i in 20: await process_frame
	var s = main.s
	Engine.time_scale = 20.0
	var t0 := float(s.seconds)
	var next_report := 60.0
	var frames := 0
	while float(s.seconds) - t0 < 600.0 and frames < 20000:
		frames += 1
		await process_frame
		# An ending card is a message, and while one is waiting the line is empty on purpose. The bot
		# never dismissed them, so every run that filled a street end sat in silence for minutes and
		# the gaps it reported were the bot's, not the game's.
		if main.ui != null and main.ui.pending_ending():
			main.ui.dismiss_ending()
			print("DISMISSED ending card at t=%.1f" % [float(s.seconds) - t0])
		var k: String = String(main.ui.guidance_key()) if main.ui != null else ''

		if k != last_key:
			if last_key != '': rows.append([last_key, acts, float(s.seconds) - t0, last_verb])
			acts = 0
			last_key = k
			if not seen.has(k):
				seen[k] = float(s.seconds) - t0
				order.append(k)
				print("NEWKEY t=%6.1f key=%-16s stocks=%d workers=%d inside=%s deep=%s text=[%s]" % [float(s.seconds) - t0, k, int(s.stocks), s.workers.size(), str(s.inside), str(s.deep), String(main.ui.text(k))])
		var target: Vector2 = main.ui.objective_pos() if main.ui != null else s.p
		# A player inside the nest who is asked to go somewhere outside has to walk to the door first.
		# The bot never did, so it stood at the nest door for nine minutes of the ten it measured.
		if s.inside and not s.deep and target.distance_to(s.p) > 20.0:
			target = main.W.EXIT
		# Coming back with a crumb, the pantry is inside: walk to the door and go in, then deliver.
		# The way back in is the nest mouth the player came out of (World.action offers 'enter' at HOME
		# with no condition on cargo), not the point inside it.
		if not s.inside and not s.deep and k == 'od_store':
			target = main.W.HOME
		# Same for the house: an objective out in the world needs the player to walk to the way out
		# first, and the way out is a place, not a direction.
		# The river's current pushes harder than the bot walks, so it can never reach the raft on its
		# own. It is put on the bank the line names and left to board - a shortcut, recorded as one.
		if k == 'rv_go_raft' and not bool(s.river.get('riding', false)):
			target = preload("res://src/River.gd").RAFT_START
		if int(s.zone) == 2 and target.distance_to(s.p) > 30.0:
			target = main.W.A.SOUTH
		# Press the door when standing at it. The general arrival rule below waits until the player is
		# on top of the target, and the nest mouth is a place you can stand at from 1.9 m out.
		if not s.inside and not s.deep and k == 'od_store' and s.at(main.W.HOME, 1.9):
			if String(s.action()) != '':
				last_verb = String(s.action()); acts += 1; s.interact()
		var d: float = s.p.distance_to(target)
		# Walls: the game clamps the position, so walking straight at a target behind a wall stops dead.
		# When a frame's step moves nothing, slide along the wall instead of pushing into it.
		var moved: float = s.p.distance_to(prev_p)
		prev_p = s.p
		if d > 0.7 and moved < 0.05: stuck += 1
		elif moved >= 0.05: stuck = 0
		# Walls: the game clamps the position, so a straight line at a target behind one stops dead.
		# The house is full of furniture (the fridge is a 6 x 7 block between the player and the wedge),
		# so when the bot stops moving it walks sideways for a while, and flips the side if that fails.
		if stuck > 8 and detour == Vector2.INF:
			var perp: Vector2 = (target - s.p).normalized().rotated(PI * 0.5 * detour_sign)
			detour = s.p + perp * 7.0
			detour_left = 240
			detour_sign = -detour_sign
			stuck = 0
		if d > 0.7:
			var dirv: Vector2 = (target - s.p).normalized()
			if detour != Vector2.INF:
				detour_left -= 1
				if s.p.distance_to(detour) < 0.8 or detour_left <= 0:
					detour = Vector2.INF
				else:
					dirv = (detour - s.p).normalized()
			s.p += dirv * minf(d, SPEED * 0.333)
		else:
			_act(main)

			if s.inside and not s.deep and d < 0.9 and s.p.distance_to(main.W.EXIT) < 2.5: s.interact()
		if float(s.seconds) - t0 >= next_report:
			print("T=%5.0f key=%-16s act=[%s] cargo=%s p=(%.1f,%.1f) inside=%s deep=%s zone=%s arrow=(%.1f,%.1f) d=%.1f" % [next_report, k, String(s.action()), String(s.cargo), s.p.x, s.p.y, str(s.inside), str(s.deep), str(s.zone), main.ui.objective_pos().x, main.ui.objective_pos().y, s.p.distance_to(main.ui.objective_pos())])
			next_report += 60.0
	print("--- instruction, acts it needed, time it was asked ---")
	for r in rows: print("ROW %-16s acts=%d t=%.1f verb=%s" % [r[0], r[1], r[2], r[3]])
	print("--- first time each key was asked for ---")
	for k in order:
		print("  %6.1f  %s" % [seen[k], k])
	print("frames=", frames, " sim seconds=", float(s.seconds) - t0)
	quit(0)
