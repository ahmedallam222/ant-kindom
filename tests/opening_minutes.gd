extends SceneTree
## What the opening says, and what it lets you do about it.
##
## A standing player is told od_gather and offered nothing but 'look'. That is either the action
## system not offering the verb at all (every instruction in the game broken) or the player starting
## away from anything to gather (an opening design problem). This separates the two, and records the
## notice text and its lifetime from the first frame, because the opening notice is gone by t=8.
const B = preload("res://src/BiomeInteract.gd")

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
		await process_frame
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
	for i in 6: await process_frame
	var op: Vector2 = main.ui.objective_pos()
	var near_item := {}
	var nd := 1e12
	for it in s.items:
		var d: float = Vector2(it.get('at', Vector2.ZERO)).distance_to(s.p)
		if d < nd: nd = d; near_item = it
	print("arrow points at ", str(op), " dist from spawn %.1f m" % op.distance_to(s.p))
	print("nearest item ", str(near_item), " at %.1f m, inside=%s" % [nd, str(near_item.get('inside', false))])
	print("crumb pile distance %.1f m" % B.NEAR_FOOD.distance_to(s.p))
	s.p = Vector2(1.8, -3.0)
	for i in 6: await process_frame
	_probe(main, "on the crumb 2m away")
	s.p = Vector2(0.0, -2.2)
	for i in 6: await process_frame
	print("text od_gather: ", main.ui.text('od_gather'))
	print("text od_store:  ", main.ui.text('od_store'))
	print("text od_queen:  ", main.ui.text('od_queen'))
	s.p = Vector2(0.0, -2.2)
	s.inside = true
	s.cargo = 'crumb'
	for i in 6: await process_frame
	_probe(main, "carrying a crumb")
	s.cargo = ''
	s.known.append('od_done')
	for i in 6: await process_frame
	_probe(main, "after the first store")
	print("distance spawn->exit: ", "%.1f m" % Vector2(0.0, -2.2).distance_to(main.W.EXIT) if main.get('W') != null else "")
	quit(0)
