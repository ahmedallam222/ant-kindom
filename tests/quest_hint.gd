extends SceneTree
# The journal listed ten quest names and nothing else, so a player could read «رعي المن» and still not
# know what the game wanted. Every quest now carries one line saying what it asks for, and the journal
# shows it for the tracked quest. A missing translation would leave that line blank or raw, so it is
# checked in both languages.
const W = preload('res://src/World.gd')
var Hud: GDScript = load("res://src/Hud.gd")

func _initialize() -> void:
	var fails: Array = []
	var s = W.new()
	s.atlas.ack = 3
	var ui = Hud.new()
	ui.size = Vector2(1280, 720)
	root.add_child(ui)
	ui.start(s)
	for lang in ['ar', 'en']:
		s.lang = lang
		for item in W.QuestMod.catalog():
			var qid: String = String(item.id)
			var key := 'qh_' + qid
			var t: String = ui.text(key)
			if t == key or t.strip_edges() == '':
				fails.append('%s has no %s line' % [qid, lang])
	# the hint follows the tracked quest
	W.QuestMod.track(s, 'q_aphid_ranch')
	if ui.tracked_quest() != 'q_aphid_ranch':
		fails.append('the tracked quest is %s' % ui.tracked_quest())
	# with nothing tracked it falls back to the first unfinished quest
	W.QuestMod.track(s, 'q_river_falls')
	var first: String = ui.first_open_quest()
	if first == '':
		fails.append('no open quest to point the hint at')
	# once every quest is finished there is nothing to ask for
	for item in W.QuestMod.catalog():
		s.quests['done'][String(item.id)] = true
	if ui.first_open_quest() != '':
		fails.append('a finished catalog still offers a quest')
	ui.queue_free()
	s.lang = 'ar'
	print('hint(aphid,ar)=%s  first_open=%s' % [ui.text('qh_q_aphid_ranch'), first])
	if fails.size() > 0:
		for f in fails: print('FAIL: ', f)
		print('QUEST_HINT FAIL (%d)' % fails.size())
		quit(1)
		return
	print('QUEST_HINT OK')
	quit(0)
