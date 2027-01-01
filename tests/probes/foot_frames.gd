extends 'res://tests/probes/captures.gd'
# G1 footing reference frames. Same rules as root_frames: SHOTS=/absolute/existing/dir, a display, GL Compatibility.
# Hero walks the garden ramp, stops on it, walks the aerial root and circles it. Seed-free controlled states, 960x540.
const C=preload('res://src/RootClimb.gd')

func run_ground(s:Variant,input:Vector2,frames:int)->void:
	for j in frames:
		s.tick(.04,input)
		game.preview+=.04
		game.update_scene(.04)

func run_bark(s:Variant,local:Vector2,frames:int)->void:
	for j in frames:
		if not C.on(s): return
		s.tick(.04,C.stick(s,local))
		game.preview+=.04
		game.update_scene(.04)

func go()->void:
	if OS.get_environment('SHOTS').is_empty() or DisplayServer.get_name()=='headless':
		quit(2)
		return
	game=load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game.preview=2.0
	game.ui.mode='play'
	game.ui.zoom=.75
	var s:=W.new()
	game.s=s
	game.ui.s=s
	s.seconds=32.0
	s.inside=false
	s.lang='en'
	s.ant_name='Dew'
	s.p=Vector2(-9,12)
	s.face=Vector2.UP
	s.tick(.05)
	game.yaw=.9
	game.pitch=.2
	game.ui.bearing=game.yaw
	run_ground(s,Vector2.ZERO,6)
	await capture('foot_ramp_base')
	run_ground(s,Vector2(0,-1),90)
	game.yaw=1.2
	await capture('foot_ramp_climb')
	run_ground(s,Vector2.ZERO,40)
	await capture('foot_ramp_stand')
	s.p=C.START+Vector2(0,-1.2)
	s.tick(.05)
	s.p=C.START
	s.interact()
	game.yaw=atan2(-s.face.x,-s.face.y)+.5
	run_bark(s,Vector2(0,-1),60)
	game.preview+=.2
	await capture('foot_bark_stem')
	run_bark(s,Vector2(0,-1),160)
	await capture('foot_bark_branch')
	run_bark(s,Vector2(1,0),24)
	await capture('foot_bark_circle')
	run_bark(s,Vector2.ZERO,30)
	await capture('foot_bark_stand')
	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	quit(1 if failed else 0)
