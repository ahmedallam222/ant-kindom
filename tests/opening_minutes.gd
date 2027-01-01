extends SceneTree
## What the opening says, and what it lets you do about it.
##
## A standing player is told od_gather and offered nothing but 'look'. That is either the action
## system not offering the verb at all (every instruction in the game broken) or the player starting
## away from anything to gather (an opening design problem). This separates the two, and records the
## notice text and its lifetime from the first frame, because the opening notice is gone by t=8.
const B = preload("res://src/BiomeInteract.gd")

var fails := 0
func ok(cond: bool, msg: String) -> void:
	if cond: print("PASS: ", msg)
	else:
		fails += 1
		print("FAIL: ", msg)

## Fixed steps, not wall-clock frames. The engine's delta is whatever the machine gives it, so a test
## that waited on frames measured a distance in real time and passed on a fast machine while failing
## on a slow one (CI saw a 9.57 m gap where this machine saw 0.00). One tick is 1/60 s everywhere.
func _tick(main, n: int) -> void:
	for i in n:
		main.s.tick(1.0 / 60.0)
	await process_frame

func _probe(main, label: String) -> void:
	var s = main.s
	var k: String = String(main.ui.guidance_key()) if main.ui != null else ''
	print("%-22s p=%-14s key=%-14s act=%-12s cargo=%-5s stocks=%d" % [label, str(s.p), k, String(s.action()), String(s.cargo), int(s.stocks)])

func _initialize() -> void:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	# The real new game: the title screen is up until slot 0 is chosen, and until then the state is
	# the editor default - which is not where a player starts.
	for i in 8: await process_frame
	main.command('slot0')
	print("new game started; spawn p=", str(main.s.p), " inside=", main.s.inside)
	# From the very first frames: the opening notice and how long it lives.
	var notice_first := ''
	var notice_last := ''
	var t := 0.0
	for i in 240:
		main.s.tick(1.0 / 60.0)
		t += 1.0 / 60.0
		var txt: String = String(main.ui.text(String(main.s.notice))) if main.ui != null else ''
		if txt != '':
			if notice_first == '': notice_first = "t=%.2f %s" % [t, txt]
			notice_last = "t=%.2f %s" % [t, txt]
		if i in [0, 6, 30, 60, 120, 239]:
			_probe(main, "standing t=%.1f" % t)
	print("notice first: ", notice_first)
	print("notice last:  ", notice_last)
	# The same player, put next to food. If the verb appears here, the action system is fine and the
	# opening is what starts the player too far from anything.
	var s = main.s
	s.inside = false
	s.zone = 0
	s.deep = false
	s.p = B.NEAR_FOOD
	for i in 12: await process_frame
	_probe(main, "on the crumb pile")
	print("crumb prompt: ", String(B.action(s)))
	s.p = Vector2(0.0, 18.0)
	s.inside = true
	for i in 12: await process_frame
	_probe(main, "inside at the nest")
	s.inside = false
	s.p = Vector2(0.0, 18.0)
	for i in 12: await process_frame
	_probe(main, "outside at the nest")
	# What the line says at each stage, and whether it moves on when the player does the thing.
	# The arrow: what it points at, and how far that is from the spawn.
	s.p = Vector2(0.0, -2.2)
	s.inside = true
	s.cargo = ''
	await _tick(main, 6)
	var op: Vector2 = main.ui.objective_pos()
	var near_item := {}
	var nd := 1e12
	for it in s.items:
		var d: float = Vector2(it.get('at', Vector2.ZERO)).distance_to(s.p)
		if d < nd: nd = d; near_item = it
	print("arrow points at ", str(op), " dist from spawn %.1f m" % op.distance_to(s.p))
	print("nearest item ", str(near_item), " at %.1f m, inside=%s" % [nd, str(near_item.get('inside', false))])
	print("crumb pile distance %.1f m" % B.NEAR_FOOD.distance_to(s.p))
	# Does the waypoint point at the thing the line names? A line and an arrow that disagree send the
	# player somewhere the words never mentioned.
	var EDIBLE := ['crumb','seed','fungus','honeydew','nectar','sugar']
	s.p = Vector2(0.0, -2.2)
	s.inside = true
	s.cargo = ''
	await _tick(main, 6)
	var food_at := Vector2.INF
	var fd := 1e12
	for it in s.items:
		if String(it.get('kind','')) in EDIBLE and bool(it.get('inside',false)) == s.inside:
			var d2: float = Vector2(it.get('at', Vector2.ZERO)).distance_to(s.p)
			if d2 < fd: fd = d2; food_at = Vector2(it.get('at', Vector2.ZERO))
	var arrow: Vector2 = main.ui.objective_pos()
	print("CHECK od_gather: line names the nearest food, arrow at %s, food at %s, gap %.2f m" % [str(arrow), str(food_at), arrow.distance_to(food_at)])
	ok(arrow.distance_to(food_at) <= 1.0, "od_gather's arrow points at the food the line names (gap %.2f m)" % arrow.distance_to(food_at))
	s.cargo = 'crumb'
	await _tick(main, 6)
	arrow = main.ui.objective_pos()
	print("CHECK od_store: line names the pantry %s, arrow at %s, gap %.2f m" % [str(main.W.STORE), str(arrow), arrow.distance_to(main.W.STORE)])
	ok(arrow.distance_to(main.W.STORE) <= 1.0, "od_store's arrow points at the pantry (gap %.2f m)" % arrow.distance_to(main.W.STORE))
	s.cargo = ''
	s.known.append('od_done')
	# The opening now repeats gather and store three times; a fixture that jumps past it has to say so.
	s.set('trips', 3)
	await _tick(main, 6)
	arrow = main.ui.objective_pos()
	var queen: Vector2 = main.W.A.Nursery.QUEEN
	print("CHECK od_queen state: known=%s trips=%s inside=%s stage=%s" % [str(s.known), str(s.get('trips')), str(s.inside), str(s.atlas.nursery.stage)])
	print("CHECK od_queen: line names the queen %s, arrow at %s, gap %.2f m" % [str(queen), str(arrow), arrow.distance_to(queen)])
	ok(arrow.distance_to(queen) <= 1.0, "od_queen's arrow points at the queen (gap %.2f m)" % arrow.distance_to(queen))
	# The fourth od_ key: the way down.
	s.known.append('od_queen_done')
	s.p = Vector2(0.0, -2.2)
	s.inside = true
	await _tick(main, 6)
	arrow = main.ui.objective_pos()
	print("CHECK od_descend: text=[%s] arrow at %s (nest hole %s), gap %.2f m" % [main.ui.text('od_descend'), str(arrow), str(main.W.D.NEST), arrow.distance_to(main.W.D.NEST)])
	ok(arrow.distance_to(main.W.D.NEST) <= 1.0, "od_descend's arrow points at the hole in the nest floor (gap %.2f m)" % arrow.distance_to(main.W.D.NEST))
	s.p = Vector2(1.8, -3.0)
	await _tick(main, 6)
	_probe(main, "on the crumb 2m away")
	print("opening: %d passed, %d failed" % [4 - fails, fails])
	s.p = Vector2(0.0, -2.2)
	await _tick(main, 6)
	print("text od_gather: ", main.ui.text('od_gather'))
	print("text od_store:  ", main.ui.text('od_store'))
	print("text od_queen:  ", main.ui.text('od_queen'))
	s.p = Vector2(0.0, -2.2)
	s.inside = true
	s.cargo = 'crumb'
	await _tick(main, 6)
	_probe(main, "carrying a crumb")
	s.cargo = ''
	s.known.append('od_done')
	# The opening now repeats gather and store three times; a fixture that jumps past it has to say so.
	s.set('trips', 3)
	await _tick(main, 6)
	_probe(main, "after the first store")
	print("distance spawn->exit: ", "%.1f m" % Vector2(0.0, -2.2).distance_to(main.W.EXIT) if main.get('W') != null else "")
	quit(1 if fails > 0 else 0)
