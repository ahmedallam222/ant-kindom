extends SceneTree
var game
func _initialize():
	var site = OS.get_environment('SITES') if OS.get_environment('SITES') != '' else 'honey_behind'
	var Scene = load('res://src/Main.tscn')
	game = Scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var pos = game.s.p
	for i in range(200):
		game.s.p = pos
		await process_frame
	print('SITES world ready %s' % site)
	var sites = load('res://tests/probes/probe_all_sites.gd').SITES
	var tgt = null
	for s in sites:
		if s['name'] == site: tgt = s
	game.s.p = tgt['pos']
	var t0 = Time.get_ticks_msec()
	for i in range(30):
		await process_frame
		print('SITES frame %d at %d ms' % [i, Time.get_ticks_msec() - t0])
	quit(0)
