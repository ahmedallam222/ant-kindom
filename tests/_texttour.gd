extends SceneTree
## Walks every surface a player can put on screen and asks the HUD to draw in each one, so the
## words it would use get recorded. The point is not the count of keys - it is the keys that stay
## unseen, which are either dead strings or paths that stopped working.
const TABS:=['journal','p1','p2','p3','p4','p5']

func _initialize() -> void:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i in 20: await process_frame
	main.command('slot0')
	for i in 10: await process_frame
	var s = main.s
	var ui = main.ui
	# The whole game world, layer by layer.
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
	# The screens that are not the world.
	ui.mode='title'
	for i in 4:
		ui.queue_redraw()
		await process_frame
	ui.mode='credits'
	for i in 4:
		ui.queue_redraw()
		await process_frame
	ui.mode='book'
	for tab in TABS:
		ui.book_tab=tab
		for i in 4:
			ui.queue_redraw()
			await process_frame
	ui.mode='play'
	s.inside=false; s.deep=false; s.zone=0
	for i in 4:
		ui.queue_redraw()
		await process_frame
	var seen:Array=ui.seen_keys.keys()
	seen.sort()
	var f=FileAccess.open('/tmp/seen.tsv',FileAccess.WRITE)
	for k in seen: f.store_line(String(k))
	f.close()
	print('TOUR seen=%d' % seen.size())
	quit(0)
