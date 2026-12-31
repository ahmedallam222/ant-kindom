extends SceneTree
func _initialize() -> void:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i in 20: await process_frame
	main.command('slot0')
	for i in 10: await process_frame
	var s = main.s
	var ui = main.ui
	# A sweep of the states a player can be in. Each one forces the HUD to draw itself, so every
	# line it would put on screen asks text() for its key.
	var states=[
		{'inside':true,'deep':false,'zone':0},
		{'inside':false,'deep':false,'zone':0},
		{'inside':false,'deep':false,'zone':1},
		{'inside':false,'deep':false,'zone':2},
		{'inside':false,'deep':false,'zone':3},
		{'inside':false,'deep':false,'zone':4},
		{'inside':false,'deep':false,'zone':5},
		{'inside':false,'deep':false,'zone':6},
		{'inside':false,'deep':true,'zone':0},
	]
	for st in states:
		s.inside=bool(st.inside); s.deep=bool(st.deep); s.zone=int(st.zone)
		for i in 4:
			ui.queue_redraw()
			await process_frame
	print('TOUR seen=%d' % ui.seen_keys.size())
	var f=FileAccess.open('/tmp/seen.tsv',FileAccess.WRITE)
	var ks:Array=ui.seen_keys.keys(); ks.sort()
	for k in ks: f.store_line(String(k))
	f.close()
	quit(0)
