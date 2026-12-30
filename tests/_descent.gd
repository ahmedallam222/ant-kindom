extends SceneTree
var game:Node
func _initialize() -> void: call_deferred('go')
func _vis() -> String:
	var parts:Array=[]
	for k in game.ui.labels.keys():
		var l:Label=game.ui.labels[k]
		if l.visible and l.text.strip_edges()!='':
			parts.append('%s=%s' % [k, l.text.replace('\n',' | ')])
	return ' ; '.join(parts)
func shot(tag:String) -> void:
	RenderingServer.force_draw()
	var img:Image = root.get_texture().get_image()
	img.save_png('/tmp/desc/%s.png' % tag)
	print('SHOT %s p=%s inside=%s deep=%s notice=%s vis=[%s]' % [tag, str(game.s.p), str(game.s.inside), str(game.s.deep), str(game.s.notice), _vis()])
func walk(toward:Vector2,limit:int,stop:float) -> void:
	for i in limit:
		var d:Vector2 = toward - game.s.p
		if d.length() < stop: break
		game.ui.stick = d.normalized().rotated(game.yaw)
		await process_frame
	game.ui.stick = Vector2.ZERO
	for i in 3: await process_frame
func go() -> void:
	var W = preload('res://src/World.gd')
	var s = W.new()
	s.fx = 1
	s.lang = 'ar'
	s.p = W.NEST_SPAWN
	# Past the opening: crumb carried, pantry filled, queen's first egg taken.
	for k in ['od_done','od_queen_done']: s.known.append(k)
	game = load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.s = s
	game.ui.s = s
	game.ui.mode = 'play'
	game.quality()
	game.yaw = 1.38
	for i in 30: await process_frame
	print('GOALKEY 01 =', game.ui.guidance_key())
	shot('01_nest_after_opening')
	await walk(W.D.NEST, 900, 1.1)
	print('AT SHAFT p=%s action=[%s]' % [str(game.s.p), str(game.s.action())])
	shot('02_at_the_way_down')
	game.s.interact()
	for i in 25: await process_frame
	print('AFTER DESCEND goal=', game.ui.guidance_key(), ' obj=', str(W.QuestMod.target_pos(game.s)))
	shot('03_just_below')
	await walk(W.D.KNOT, 900, 1.5)
	print('AT KNOT p=%s action=[%s] goal=[%s]' % [str(game.s.p), str(game.s.action()), game.ui.guidance_key()])
	shot('04_the_knot')
	await walk(W.D.FARM, 900, 1.5)
	print('AT FARM p=%s action=[%s] goal=[%s]' % [str(game.s.p), str(game.s.action()), game.ui.guidance_key()])
	shot('05_the_farm')
	print('DONE')
	quit(0)
