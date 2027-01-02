extends 'res://tests/probes/captures.gd'
# 07D frames from the real scene: SHOTS=/absolute/existing/folder godot --path . --script res://tests/probes/tunnel_frames.gd
# Not an automated test; needs a display (GL Compatibility). Seed 8814, 960x540 window as pact_frames.
const D=preload('res://src/Depths.gd')
const T=preload('res://src/Tunnel.gd')
func frame(s:W,yaw:float,pitch:float,label:String)->void:
	game.yaw=yaw
	game.pitch=pitch
	if game.actors.has('hero'): game.actors.hero.rotation.y=yaw
	game.ui.bearing=yaw
	s.ttl=3.0
	await capture(label)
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
	s.lang='ar'
	s.ant_name='ندى'
	s.p=D.NEST
	s.interact()
	s.overcast=0
	s.den.grace=0
	# 1. Arabic: the soil face beside the farm, one bite in.
	s.p=T.FACE+Vector2(-1.6,-0.4)
	s.face=Vector2.RIGHT
	s.tick(.05)
	s.p=T.FACE
	s.interact()
	s.p=T.FACE+Vector2(-1.6,-0.4)
	s.tick(.05)
	s.notice='tn_soil'
	await frame(s,atan2(-1.0,0.0),.42,'tunnel_face')
	# 2. English: braced branch, carrying fungus towards the lit exit.
	for i in 2:
		s.tick(.5)
		s.p=T.FACE
		s.interact()
	for i in 2:
		s.p=T.FACE
		s.cargo='seed'
		s.interact()
	s.lang='en'
	s.ant_name='Dew'
	s.cargo='fungus'
	s.p=T.MID+Vector2(-0.6,0)
	s.face=Vector2.RIGHT
	s.tick(.05)
	s.notice='tn_braced'
	await frame(s,atan2(-1.0,0.0),.55,'tunnel_braced')
	# 3. Arabic: rain floods the branch, the ant is eased out beside the farm.
	s.lang='ar'
	s.ant_name='ندى'
	s.overcast=1
	s.tick(.05)
	s.face=Vector2.RIGHT
	await frame(s,atan2(-1.0,0.0),.6,'tunnel_flood')
	# 4. English: dry again, out of the garden mouth, a hauler passing to the door.
	s.overcast=0
	s.tick(.05)
	s.lang='en'
	s.ant_name='Dew'
	s.p=T.END
	s.interact()
	s.den.delivered=1
	s.den.tunnel.haul=true
	s.den.parcel=true
	s.den.trip='back'
	s.den.leg=0
	s.den.runner=T.HOME_V.lerp(T.END,0.35)
	s.face=T.SURF.direction_to(T.NEST_DOOR)
	s.tick(.05)
	s.notice='tn_shortcut'
	await frame(s,atan2(-s.face.x,-s.face.y),.45,'tunnel_mouth')
	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	quit(1 if failed else 0)
