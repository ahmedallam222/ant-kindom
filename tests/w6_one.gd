extends SceneTree

const B = preload('res://src/Bosses.gd')

func _initialize() -> void:
	call_deferred('go')

func go() -> void:
	root.size = Vector2i(1280, 720)
	var game: Node = load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	if 'ui' in game:
		game.ui.size = Vector2(1280, 720)
		game.ui.queue_redraw()
	for i in range(40):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
		await process_frame
	game.command('slot0')
	for i in range(40):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
		await process_frame
	game.ui.mode = 'play'
	game.s.inside = false
	game.s.deep = false
	game.s.zone = 0
	game.s.hp = maxf(game.s.hp, 60.0)
	var which: String = OS.get_environment('SHOT')
	if which == 'boss':
		game.s.p = B.MANTIS_HOME
	else:
		game.s.p = Vector2(-9.0, 12.0)
	for i in range(24):
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
		await process_frame
	var sprint: bool = which == 'run'
	for i in range(40):
		game.s.tick(1.0 / 60.0, Vector2(0, -1), sprint, 0.0)
		game.preview += 1.0 / 60.0
		game._process(1.0 / 60.0)
		await process_frame
	if 'ui' in game:
		game.ui.queue_redraw()
	for i in range(3):
		await process_frame
	await RenderingServer.frame_post_draw
	var nm: String = 'w6_' + which + '.png'
	root.get_texture().get_image().save_png('/downloads/' + nm)
	print('SHOT ', nm, ' mode=', game.ui.mode, ' speed=', game.s.velocity.length(), ' engaged=', game.s.bosses.get('engaged', ''))
	quit(0)
