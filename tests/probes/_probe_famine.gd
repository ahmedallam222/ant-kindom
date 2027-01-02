extends SceneTree
## What happens today at an empty pantry, measured before anything is changed.
func _initialize() -> void:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i in 8: await process_frame
	main.command('slot0')
	for i in 20: await process_frame
	var s = main.s
	Engine.time_scale = 20.0
	# Lay the first clutch, then empty the pantry under it.
	s.stocks = 6
	s.inside = true; s.deep = false; s.zone = 0
	s.p = main.W.A.Nursery.QUEEN
	for i in 3: await process_frame
	print("before: action=[%s] stocks=%d stage=%s" % [String(s.action()), int(s.stocks), str(s.atlas.nursery.stage)])
	if String(s.action()) == 'n_lay': s.interact()
	for i in 3: await process_frame
	s.stocks = 0
	print("after lay: stocks=%d stage=%s left=%.1f born=%d workers=%d" % [int(s.stocks), str(s.atlas.nursery.stage), float(s.atlas.nursery.left), int(s.atlas.nursery.born), s.workers.size()])
	var t0 := float(s.seconds)
	var next_report := 10.0
	while float(s.seconds) - t0 < 180.0:
		await process_frame
		var t := float(s.seconds) - t0
		if t >= next_report:
			print("T=%5.0f stage=%-7s left=%5.1f born=%d workers=%d stocks=%d hungry=%s key=%-12s text=[%s]" % [t, str(s.atlas.nursery.stage), float(s.atlas.nursery.left), int(s.atlas.nursery.born), s.workers.size(), int(s.stocks), str(s.hunger.get('hungry', false)), String(main.ui.guidance_key()), String(main.ui.text(String(main.ui.guidance_key())))])
			next_report += 10.0
	quit(0)
