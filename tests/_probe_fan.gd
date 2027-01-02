extends SceneTree
func _initialize() -> void:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i in 8: await process_frame
	main.command('slot0')
	for i in 20: await process_frame
	var s = main.s
	s.known.append('od_done'); s.known.append('od_queen_done')
	s.set('trips', 3)
	s.inside = false; s.deep = false; s.zone = 2
	s.cargo = 'crumb'
	for probe in [Vector2(6.75,-14.9), Vector2(8.0,-14.9), Vector2(10.0,-14.9), Vector2(14.0,-14.9), Vector2(16.0,-14.9), Vector2(6.75,-10.0), Vector2(6.75,-18.0)]:
		s.p = probe
		for i in 4: await process_frame
		print("PROBE want=%s got=%s action=[%s] key=%s obj=%s" % [str(probe), str(s.p), String(s.action()), String(main.ui.guidance_key()), str(main.ui.objective_pos())])
	quit(0)
