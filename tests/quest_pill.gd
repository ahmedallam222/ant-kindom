extends SceneTree
# Tracking a quest in the journal must change what the screen says. It used to change nothing: the pill
# under the goal line kept showing the campaign bounty, so the tracked quest never appeared again and
# q_aphid_ranch / q_daughter_kingdom, which share the target (0,18), could not be told apart at all.
const W = preload('res://src/World.gd')
var Hud: GDScript = load('res://src/Hud.gd')

func pill_for(s) -> String:
	var ui = Hud.new()
	ui.size = Vector2(1280, 720)
	root.add_child(ui)
	ui.start(s)
	ui.mode = 'play'
	var t: String = ui.tracked_quest()
	var out: String = t if t != '' else W.CampMod.objective_line(s)
	ui.queue_free()
	return out

func _initialize() -> void:
	var fails: Array = []
	var s = W.new()
	s.zone = 0
	s.inside = false
	# 1. nothing tracked beyond the default: the campaign line, as before
	var base: String = pill_for(s)
	if base != W.CampMod.objective_line(s):
		fails.append('default tracking changed the pill to %s' % base)
	# 2. the two quests that share a target must each name themselves
	W.QuestMod.track(s, 'q_aphid_ranch')
	var a: String = pill_for(s)
	W.QuestMod.track(s, 'q_daughter_kingdom')
	var b: String = pill_for(s)
	if a != 'q_aphid_ranch':
		fails.append('tracking q_aphid_ranch shows %s' % a)
	if b != 'q_daughter_kingdom':
		fails.append('tracking q_daughter_kingdom shows %s' % b)
	if a == b:
		fails.append('the two quests that share target (0,18) still show the same line')
	# 3. the two titles are different words, so the player can tell them apart
	var t1: String = ui_text(s, a)
	var t2: String = ui_text(s, b)
	if t1 == t2:
		fails.append('both quests read as the same title: %s' % t1)
	# 4. a finished quest stops claiming the pill
	s.quests['done']['q_daughter_kingdom'] = true
	var c: String = pill_for(s)
	if c == 'q_daughter_kingdom':
		fails.append('a completed quest still owns the pill')
	# 4b. in a room the pill starts below the notice, not on top of it
	var r = W.new()
	r.zone = 5
	r.inside = false
	r.ttl = 2.0
	r.notice = 'ny_notice'
	W.QuestMod.track(r, 'q_daughter_kingdom')
	var ui = Hud.new()
	ui.size = Vector2(1280, 720)
	root.add_child(ui)
	ui.start(r)
	var notice_bottom: float = ui.safe.y + 51.5 + float(ui.measure_notice(ui.notice_width()).h)
	var top: float = ui.quest_pill_top()
	if top < notice_bottom:
		fails.append('the room pill starts at %.1f, inside the notice that ends at %.1f' % [top, notice_bottom])
	ui.queue_free()
	# 5. the arrow target of the two quests is still the same place, which is correct: both are done at home
	if W.QuestMod.target_pos(s) == Vector2.ZERO:
		fails.append('the tracked quest has no target')
	print('pill default=%s aphid=%s daughter=%s done=%s' % [base, a, b, c])
	print('titles: %s / %s' % [t1, t2])
	if fails.size() > 0:
		for f in fails: print('FAIL: ', f)
		print('QUEST_PILL FAIL (%d)' % fails.size())
		quit(1)
		return
	print('QUEST_PILL OK')
	quit(0)

func ui_text(s, k: String) -> String:
	var ui = Hud.new()
	root.add_child(ui)
	ui.start(s)
	var t: String = ui.text(k)
	ui.queue_free()
	return t
