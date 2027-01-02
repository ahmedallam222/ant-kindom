extends 'res://tests/probes/captures.gd'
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
	s.atlas.team.stage='cut'
	s.atlas.team.paid=1
	s.seconds=25.0
	s.p=W.A.Eco.SITE+Vector2(0,1.85)
	s.tick(.05)
	game.yaw=0
	game.pitch=.37
	game.ui.bearing=game.yaw
	await capture('rain_garden')
	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	quit(1 if failed else 0)
