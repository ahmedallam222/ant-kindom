extends SceneTree
## The opening loop, driven by hand: does the third gather hand the player to the queen?
const B = preload("res://src/BiomeInteract.gd")
func _k(main) -> String:
	return String(main.ui.guidance_key())
func _initialize() -> void:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i in 8: await process_frame
	main.command('slot0')
	for i in 20: await process_frame
	var s = main.s
	print("LOOP start key=%s trips=%d" % [_k(main), int(s.get('trips'))])
	# three gather actions: one carried crumb delivered, then two helpings from the pile
	s.cargo = 'crumb'
	s.p = main.W.STORE
	s.inside = true
	for i in 3: await process_frame
	if String(s.action()) == 'deliver':
		s.interact()
		print("LOOP after carried crumb: key=%s trips=%d stocks=%d" % [_k(main), int(s.get('trips')), int(s.stocks)])
	s.inside = false
	s.deep = false
	s.zone = 0
	s.p = B.NEAR_FOOD
	for i in 3: await process_frame
	for n in 3:
		var a := String(B.action(s))
		print("LOOP at pile: action=[%s] ready=%s trips=%d" % [a, str(B.near_food_ready(s)), int(s.get('trips'))])
		if a == 'md_crumb': B.act(s, a)
		for i in 2: await process_frame
		print("LOOP after helping %d: key=%s trips=%d stocks=%d" % [n + 1, _k(main), int(s.get('trips')), int(s.stocks)])
	quit(0)
