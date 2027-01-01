extends SceneTree
## What the opening's gather arrow is allowed to name.
##
## The arrow is the only directional guidance a new player has, and it named two things the step it
## was guiding could not use: a seed in the depths (the depths sit under the garden on the same
## plane) and a seed on the ground (the pantry refuses seeds, so the line said "store it in the
## pantry" and the only verb there was "drop"). Each one ended with a player carrying an item back
## and forth while the line never moved.
const B = preload("res://src/BiomeInteract.gd")
var fails := 0

func _ok(cond: bool, msg: String) -> void:
	if cond: print("PASS: ", msg)
	else: fails += 1; print("FAIL: ", msg)

func _fresh() -> Node:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	return main

func _initialize() -> void:
	var main = await _fresh()
	for i in 8: await process_frame
	main.command('slot0')
	for i in 20: await process_frame
	var s = main.s
	# 1. A seed in the depths under the garden must not be named while the player stands in the garden.
	s.inside = false; s.deep = false; s.zone = 0
	s.p = Vector2(-4.0, 7.0)
	s.items.append({'kind': 'seed', 'at': Vector2(-5.8, 7.9), 'inside': false, 'deep': true, 'zone': 0})
	for i in 3: await process_frame
	_ok(main.ui.objective_pos().distance_to(Vector2(-5.8, 7.9)) > 1.0, "a seed in the depths is not named from the garden")
	# 2. A seed on the garden floor must not be named while the pantry refuses seeds.
	s.items.append({'kind': 'seed', 'at': Vector2(-2.56, 1.22), 'inside': false, 'deep': false, 'zone': 0})
	for i in 3: await process_frame
	_ok(main.ui.objective_pos().distance_to(Vector2(-2.56, 1.22)) > 1.0, "a seed on the ground is not named as gather")
	# 3. A crumb on the garden floor is exactly what the step wants, and is named.
	s.items.append({'kind': 'crumb', 'at': Vector2(-1.0, 6.0), 'inside': false, 'deep': false, 'zone': 0})
	for i in 3: await process_frame
	_ok(main.ui.objective_pos().distance_to(Vector2(-1.0, 6.0)) < 1.0, "a crumb on the ground is named")
	# 4. Picking is the player's own space, not just distance: an item on another layer in reach is
	#    not pickable, and the same item on the player's own layer is.
	s.items.append({'kind': 'crumb', 'at': s.p + Vector2(0.4, 0.0), 'inside': false, 'deep': true, 'zone': 0})
	var i1: int = s.item_index()
	_ok(i1 == -1 or int(s.items[i1].get('deep', false)) == int(s.deep), "an item on another layer is never picked")
	# 5. The pile's own verb does something when pressed. World.action returned 'md_crumb' and
	#    World.act never routed it back to the biome module, so the button at the pile did nothing.
	s.inside = false; s.deep = false; s.zone = 0; s.cargo = ''
	s.p = B.NEAR_FOOD
	for i in 3: await process_frame
	var pile_verb: String = String(s.action())
	var stocks_before: int = int(s.get('stocks'))
	s.interact()
	for i in 2: await process_frame
	_ok(pile_verb == 'md_crumb', "the pile offers its own verb (got [%s])" % pile_verb)
	_ok(int(s.get('stocks')) > stocks_before, "pressing the pile's verb adds to the pantry")
	# 6. The queen's verb is offered and does something when pressed: a verb the game shows and then
	#    ignores is the same defect as the pile's dead 'md_crumb'.
	s.known.append('od_done'); s.set('trips', 3); s.cargo = ''
	s.inside = true; s.deep = false; s.zone = 0
	s.p = main.W.A.Nursery.QUEEN
	for i in 3: await process_frame
	var q_verb: String = String(s.action())
	s.interact()
	for i in 3: await process_frame
	_ok(q_verb == 'n_lay', "the queen offers her verb (got [%s])" % q_verb)
	_ok(s.known.has('od_queen_done'), "pressing the queen's verb lays the first egg")
	print("gather_arrow: %d failed" % fails)
	quit(0 if fails == 0 else 1)
