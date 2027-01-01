extends 'res://tests/probes/captures.gd'
const F=preload('res://src/StormFall.gd')
func go()->void:
	if OS.get_environment('SHOTS').is_empty() or DisplayServer.get_name()=='headless':
		quit(2)
		return
	game=load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game.preview=3.2
	game.ui.mode='play'
	var s:=W.new()
	game.s=s
	game.ui.s=s
	s.inside=false
	s.game_seed=8814
	s.p=F.SITES[0]+Vector2(0,1.63)
	game.yaw=0.0
	game.ui.bearing=game.yaw
	game.pitch=.16
	s.seconds=F.when(s.game_seed,0)-6.0
	s.tick(.05)
	await capture('storm_warning')
	for frame in 170: s.tick(.05)
	game.pitch=.36
	await capture('storm_fruit')
	s.cargo='seed'
	s.interact()
	await capture('storm_planted')
	s.hp=55
	for frame in 2400: s.tick(.05)
	s.lang='en'
	s.ant_name='Dew'
	await capture('storm_dew')
	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	quit(1 if failed else 0)
