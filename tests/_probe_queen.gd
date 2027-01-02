extends SceneTree
const N = preload("res://src/Nursery.gd")
func _initialize() -> void:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i in 8: await process_frame
	main.command('slot0')
	for i in 20: await process_frame
	var s = main.s
	s.known.append('od_done')
	s.set('trips', 3)
	s.cargo = ''
	s.inside = true; s.deep = false; s.zone = 0
	var q: Vector2 = main.W.A.Nursery.QUEEN
	print("QUEEN at ", str(q))
	for d in [Vector2.ZERO, Vector2(1.0,0.0), Vector2(1.6,0.0), Vector2(-1.6,0.0), Vector2(0.0,1.6)]:
		s.p = q + d
		for i in 3: await process_frame
		print("  p=%s d=%.1f action=[%s] nursery=[%s] key=%s obj=%s" % [str(s.p), d.length(), String(s.action()), String(N.action(s)), String(main.ui.guidance_key()), str(main.ui.objective_pos())])
	quit(0)
