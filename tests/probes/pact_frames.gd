extends 'res://tests/probes/captures.gd'
func go()->void:
	if OS.get_environment('SHOTS').is_empty() or DisplayServer.get_name()=='headless':
		quit(2)
		return
	game=load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game.preview=2.4
	game.ui.mode='play'
	var s:=W.new()
	game.s=s
	game.ui.s=s
	for j in 3600: s.tick(.05)
	s.inside=false
	s.lang='ar'
	s.ant_name='ندى'
	s.p=W.COOKIE+Vector2(-1.35,1.4)
	s.face=W.COOKIE.direction_to(W.RED)
	s.tick(.05)
	game.yaw=atan2(-s.face.x,-s.face.y)
	game.pitch=.37
	game.ui.bearing=game.yaw
	await capture('tracks')
	if s.atlas.has('pact'):
		s.interact()
		s.sense=true
		s.lang='en'
		s.ant_name='Dew'
		for j in 48: s.tick(.05,W.COOKIE.direction_to(W.RED)*.73)
		game.preview=4.8
		game.pitch=.6
		await capture('escort')
	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	quit(1 if failed else 0)
