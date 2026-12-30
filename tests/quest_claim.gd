extends SceneTree
# A finished quest used to keep its reward locked in the journal: nothing on screen said the quest was
# done, and the stocks and the skill only arrived if the player opened the book and tapped the row.
const W = preload('res://src/World.gd')
var Hud: GDScript = load("res://src/Hud.gd")

func _initialize() -> void:
	var fails: Array = []
	var s = W.new()
	s.atlas.ack = 3
	# 1. finishing a quest says so on screen, once
	var before: String = s.notice
	s.life['daughter_colony'] = true
	W.QuestMod.step(s, 1.0 / 60.0, true)
	if not bool(s.quests['done'].get('q_daughter_kingdom', false)):
		fails.append('the quest did not complete when its condition was met')
	if s.notice == before:
		fails.append('the quest completed without saying anything on screen')
	if s.ttl <= 0.0:
		fails.append('the completion notice has no time to be read (ttl %s)' % str(s.ttl))
	var said: String = s.notice
	# 2. and it does not repeat every frame
	s.ttl = 0.0
	s.notice = ''
	W.QuestMod.step(s, 1.0 / 60.0, true)
	if s.notice != '':
		fails.append('the completion notice fires again on the next frame')
	# 3. the play screen offers the claim, with the quest's own name
	var ui = Hud.new()
	ui.size = Vector2(1280, 720)
	root.add_child(ui)
	ui.start(s)
	if ui.claimable_quest() != 'q_daughter_kingdom':
		fails.append('the claimable quest is %s' % ui.claimable_quest())
	var row: String = ui.text('q_claim') + ' · ' + ui.text('q_daughter_kingdom')
	# 4. claiming pays once, and the offer goes away
	var stocks0: int = int(s.stocks)
	if not W.QuestMod.claim(s, 'q_daughter_kingdom'):
		fails.append('claiming a finished quest failed')
	if int(s.stocks) != stocks0 + 5:
		fails.append('claim paid %d stocks instead of 5' % (int(s.stocks) - stocks0))
	if W.QuestMod.claim(s, 'q_daughter_kingdom'):
		fails.append('the same quest paid twice')
	if int(s.stocks) != stocks0 + 5:
		fails.append('the second claim still moved the stocks')
	if ui.claimable_quest() != '':
		fails.append('a claimed quest is still offered on screen')
	ui.queue_free()
	print('notice=%s said=%s stocks %d -> %d row=%s' % [before, said, stocks0, int(s.stocks), row])
	if fails.size() > 0:
		for f in fails: print('FAIL: ', f)
		print('QUEST_CLAIM FAIL (%d)' % fails.size())
		quit(1)
		return
	print('QUEST_CLAIM OK')
	quit(0)
