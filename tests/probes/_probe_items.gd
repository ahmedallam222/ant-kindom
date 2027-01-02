extends SceneTree
func _initialize() -> void:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i in 8: await process_frame
	main.command('slot0')
	for i in 20: await process_frame
	var s = main.s
	print("p=%s inside=%s zone=%s key=%s obj=%s cargo=%s" % [str(s.p), str(s.inside), str(s.zone), String(main.ui.guidance_key()), str(main.ui.objective_pos()), str(s.cargo)])
	for it in s.items:
		var at: Vector2 = it.get('at', Vector2.ZERO)
		if at.distance_to(Vector2(-5.76, 7.96)) < 6.0:
			print("ITEM kind=%s at=%s inside=%s zone=%s deep=%s" % [str(it.get('kind','')), str(at), str(it.get('inside','')), str(it.get('zone',0)), str(it.get('deep',false))])
	# Stand there and see what the game offers.
	s.p = Vector2(-5.76, 7.96); s.inside = false; s.deep = false; s.zone = 0
	for i in 4: await process_frame
	print("AT POINT p=%s action=[%s] obj=%s key=%s" % [str(s.p), String(s.action()), str(main.ui.objective_pos()), String(main.ui.guidance_key())])
	quit(0)
