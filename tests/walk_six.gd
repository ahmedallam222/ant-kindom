extends SceneTree
## Six walks, one function. Each has to return true or the bot's numbers are not numbers.
const Wk = preload("res://tests/probes/_walk.gd")
const B = preload("res://src/BiomeInteract.gd")
var fails := 0
func _ok(cond: bool, msg: String) -> void:
	if cond: print("PASS: ", msg)
	else: fails += 1; print("FAIL: ", msg)

func _initialize() -> void:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i in 8: await process_frame
	main.command('slot0')
	for i in 20: await process_frame
	var s = main.s
	# 1. inside -> outside
	s.inside = true; s.deep = false; s.zone = 0; s.p = Vector2(0.0, -2.2)
	for i in 3: await process_frame
	_ok(await Wk.go_to(main, B.NEAR_FOOD), "inside to outside: the pile")
	# 2. outside -> inside
	s.p = B.NEAR_FOOD
	for i in 3: await process_frame
	_ok(await Wk.go_to(main, main.W.STORE), "outside to inside: the pantry")
	# 3. inside -> inside
	s.inside = true; s.deep = false; s.zone = 0; s.p = Vector2(0.0, -2.2)
	for i in 3: await process_frame
	_ok(await Wk.go_to(main, main.W.A.Nursery.QUEEN), "inside to inside: the queen")
	# 4. outside -> outside
	s.inside = false; s.deep = false; s.zone = 0; s.p = Vector2(0.0, 20.0)
	for i in 3: await process_frame
	_ok(await Wk.go_to(main, B.NEAR_FOOD), "outside to outside: the pile")
	# 5. target exactly on the door
	s.inside = true; s.deep = false; s.zone = 0; s.p = Vector2(0.0, -2.2)
	for i in 3: await process_frame
	_ok(await Wk.go_to(main, main.W.EXIT), "target on the door itself")
	# 6. a point behind the house wall
	s.inside = false; s.deep = false; s.zone = 0; s.p = Vector2(0.0, 20.0)
	for i in 3: await process_frame
	# Behind the nest, from the far side of it: the walk has to go round, not through.
	var house: Vector2 = Vector2(0.0, -12.0)
	_ok(await Wk.go_to(main, house), "a point past the house wall")
	print("walk_six: %d failed" % fails)
	quit(1 if fails > 0 else 0)
