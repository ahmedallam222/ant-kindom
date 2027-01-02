extends 'res://tests/probes/captures.gd'
# 07C reference frames. Same rules as pact_frames: SHOTS=/absolute/existing/dir, a display, GL Compatibility.
# Every state is reached by World.tick with joystick input from the stem foot; seed 8814, 960x540 suggested.
const C=preload('res://src/RootClimb.gd')

func drive(s:Variant,local:Vector2,frames:int)->void:
	for j in frames:
		if not C.on(s): return
		s.tick(.04,C.stick(s,local))
		game.update_scene(.04)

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
	s.seconds=32.0
	s.inside=false
	s.lang='ar'
	s.ant_name='ندى'
	s.cargo='crumb'
	s.p=C.START+Vector2(0,-1.2)
	s.face=Vector2(0,1)
	s.tick(.05)
	game.yaw=atan2(-s.face.x,-s.face.y)+.35
	game.pitch=.36
	game.ui.bearing=game.yaw
	await capture('root_foot')
	s.p=C.START
	s.interact()
	drive(s,Vector2(0,-1),75)
	game.preview=3.1
	await capture('root_stem')
	s.lang='en'
	s.ant_name='Dew'
	drive(s,Vector2(0,-1),150)
	game.preview=4.4
	await capture('root_under')
	drive(s,Vector2(1,0),32)
	game.preview=5.0
	await capture('root_vista')
	drive(s,Vector2(-1,0),32)
	drive(s,Vector2(0,-1),900)
	game.preview=6.2
	await capture('root_down')
	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	quit(1 if failed else 0)
