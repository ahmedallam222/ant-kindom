extends SceneTree
## The first minute: a new player must be told what to do from the first frame, finish the first
## task inside the nest, and SEE something change when they do.
const W = preload('res://src/World.gd')
const A = preload('res://src/Atlas.gd')
const Nursery = preload('res://src/Nursery.gd')

var s
var ui
var fails: int = 0
var passed: int = 0

func ok(c: bool, m: String) -> void:
	if c:
		passed += 1
		print('PASS | ', m)
	else:
		fails += 1
		print('FAIL | ', m)

func _initialize() -> void:
	call_deferred('go')

func go() -> void:
	s = W.new()
	var Hud: GDScript = load('res://src/Hud.gd')
	ui = Hud.new()
	root.add_child(ui)
	ui.start(s)
	ui.mode = 'play'

	# 1. From the very first frame, indoors, with empty hands, there is a line.
	ok(s.inside, 'a new game starts inside the nest')
	ok(s.cargo == '', 'a new game starts with empty hands')
	ok(ui.guidance_key() == 'od_gather', 'the first frame shows the first task (%s)' % ui.guidance_key())
	var line_ar: String = ui.text(ui.guidance_key())
	ok(line_ar.length() > 0 and line_ar != ui.guidance_key(), 'the first task has real words: %s' % line_ar)

	# 2. Picking food up moves the line to the delivery.
	s.cargo = 'crumb'
	ok(ui.guidance_key() == 'od_store', 'carrying food changes the line to the delivery (%s)' % ui.guidance_key())

	# 3. Delivering pays off visibly: the pantry number jumps and the line moves on.
	var before: int = s.stocks
	var at_store: Vector2 = s.p
	s.p = W.STORE
	ok(s.action() == 'deliver', 'standing at the pantry with food offers the delivery action')
	s.interact()
	ok(s.stocks == before + 1, 'the first delivery banks one ration like every other (%d -> %d)' % [before, s.stocks])
	ok(s.known.has('od_done'), 'the first delivery is recorded so it never repeats')
	ok(s.notice == 'od_reward', 'the first delivery says something (%s)' % s.notice)
	s.p = at_store

	# 4. The opening is a loop, not a tour: gather and store repeat three times, and only then does the
	# line hand the player to the queen. One delivery is not a habit.
	ok(ui.guidance_key() == 'od_gather', 'after one delivery the line asks for another trip (%s)' % ui.guidance_key())
	s.set('trips', 3)
	ok(ui.guidance_key() == 'od_queen', 'after the third trip the line asks for the queen (%s)' % ui.guidance_key())
	var queen: Vector2 = Nursery.QUEEN
	var back: Vector2 = s.p
	s.p = queen
	s.cargo = ''
	var stocks_before_egg: int = s.stocks
	ok(s.action() == 'n_lay', 'standing at the queen with 2+ stores offers the egg (%s)' % s.action())
	s.interact()
	ok(s.known.has('od_queen_done'), 'laying the first egg is recorded')
	ok(s.stocks == stocks_before_egg - 2, 'the egg costs 2 stores (%d -> %d)' % [stocks_before_egg, s.stocks])
	ok(s.notice == 'od_queen_done', 'laying the egg says what happened (%s)' % s.notice)
	s.p = back

	# 5. The line never falls back to the first task, and never goes blank indoors.
	ok(not ['od_gather','od_store','od_queen'].has(ui.guidance_key()), 'after the payoff the first task is done (%s)' % ui.guidance_key())
	ok(ui.guidance_key() != '', 'the line indoors is never empty after the opening (%s)' % ui.guidance_key())
	# The descent is the next task: the opening is 1.6 m away and the depths are the working part of the
	# game, so the 148 m house quest waits until the player has been below once.
	ok(ui.guidance_key() == 'od_descend', 'after the payoff the line asks for the way down (%s)' % ui.guidance_key())
	ok(ui.objective_pos() == W.D.NEST, 'the arrow points at the way down, not the house (%s)' % str(ui.objective_pos()))
	s.known.append('d_shaft')
	# The order of the line is now: what is local and concrete, then the colony campaign's chapter, then the
	# story chain. Indoors with nothing local to do, the chapter is the honest answer to "what now".
	var chapter:=String(W.CampMod.blob(s).get('chapter',''))
	ok(ui.guidance_key() == chapter, 'below the nest once, the line names the campaign chapter (%s)' % ui.guidance_key())
	var all_done:=W.CampMod.blob(s)
	for ch in W.CampMod.CHAPTERS: all_done.done[String(ch.id)]=true
	s.quests['campaign']=all_done
	ui.line_key=''
	ok(ui.guidance_key() == A.objective(s), 'with the campaign finished the story chain gets the line (%s)' % ui.guidance_key())
	# Back above ground, with the descent already done, nothing asks for it again: d_shaft is a fact
	# that stays set, and the line and the arrow both read it in both directions.
	ok(ui.guidance_key() != 'od_descend', 'coming back up does not ask for the descent again (%s)' % ui.guidance_key())
	ok(ui.objective_pos() != W.D.NEST, 'coming back up the arrow leaves the way down (%s)' % str(ui.objective_pos()))

	# 6. A second delivery pays the normal amount only.
	s.cargo = 'crumb'
	s.p = W.STORE
	var before2: int = s.stocks
	s.interact()
	ok(s.stocks == before2 + 1, 'later deliveries pay the normal amount (%d -> %d)' % [before2, s.stocks])

	# 7. The line below. Underground it used to be empty, and the arrow pointed at the tracked quest
	# 150 m away on the surface - through rock. Both name the next depth task now.
	s.inside = false
	s.deep = true
	s.cargo = ''
	ok(ui.guidance_key().begins_with('dp_'), 'the line below names a depth task (%s)' % ui.guidance_key())
	ok(ui.objective_pos() != W.QuestMod.target_pos(s), 'the arrow below does not point at the surface quest')
	s.den['nurse_spoke'] = true
	ok(ui.guidance_key() == 'dp_gate', 'after the nurse the line asks for the gate (%s)' % ui.guidance_key())
	s.den['opened'] = true
	ok(ui.guidance_key() == 'dp_archive', 'after the gate the line asks for the record (%s)' % ui.guidance_key())
	s.den['nursery'] = true
	ok(ui.guidance_key() == 'dp_mend', 'after the record the line asks for the knot (%s)' % ui.guidance_key())
	s.den['fixed'] = true
	ok(ui.guidance_key() == 'dp_vent', 'after the knot the line asks for the vent (%s)' % ui.guidance_key())
	s.den['vent'] = 'open'
	ok(ui.guidance_key() == 'dp_farm', 'with the vent open the line asks for the farm (%s)' % ui.guidance_key())
	s.cargo = 'fungus'
	ok(ui.guidance_key() == 'dp_out', 'carrying a load the line points at the way up (%s)' % ui.guidance_key())
	# 8. A notice no longer takes the line's place outside the opening: notices fire constantly below.
	s.ttl = 3.0
	ok(ui.shows_goal(), 'a notice does not hide the goal line (%s)' % ui.guidance_key())

	print('opening: %d passed, %d failed' % [passed, fails])
	quit(1 if fails > 0 else 0)
