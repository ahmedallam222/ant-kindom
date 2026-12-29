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

	# 4. The next step is the queen, not a story quest: the stores just filled buy a worker.
	ok(ui.guidance_key() == 'od_queen', 'after the pantry the line asks for the queen (%s)' % ui.guidance_key())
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
	ok(not ui.guidance_key().begins_with('od_'), 'after the payoff the first task is done (%s)' % ui.guidance_key())
	ok(ui.guidance_key() != '', 'the line indoors is never empty after the opening (%s)' % ui.guidance_key())
	ok(ui.guidance_key() == A.objective(s), 'indoors the line falls through to the main objective')

	# 6. A second delivery pays the normal amount only.
	s.cargo = 'crumb'
	s.p = W.STORE
	var before2: int = s.stocks
	s.interact()
	ok(s.stocks == before2 + 1, 'later deliveries pay the normal amount (%d -> %d)' % [before2, s.stocks])

	print('opening: %d passed, %d failed' % [passed, fails])
	quit(1 if fails > 0 else 0)
