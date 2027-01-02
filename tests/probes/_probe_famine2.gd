extends SceneTree
func _initialize() -> void:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i in 8: await process_frame
	main.command('slot0')
	for i in 20: await process_frame
	var s = main.s
	Engine.time_scale = 20.0
	s.inside = true; s.deep = false; s.zone = 0
	s.p = main.W.A.Nursery.QUEEN
	s.stocks = 6
	for i in 3: await process_frame
	s.interact()
	for i in 3: await process_frame
	s.stocks = 0
	var t0 := float(s.seconds)
	var n := 0
	while float(s.seconds) - t0 < 25.0:
		await process_frame
		n += 1
		if n % 60 == 0:
			print("t=%.1f stocks=%d hunger=%s stage=%s no_eat=%s" % [float(s.seconds)-t0, int(s.stocks), str(s.hunger), str(s.atlas.nursery.stage), str(s.no_eat)])
	quit(0)
