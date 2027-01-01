extends 'res://tests/probes/captures.gd'
# 07B in-game frames: torn web after the storm, then Nova escorted to the nurse.
# SHOTS=/absolute/existing/folder godot --path . --script res://tests/probes/nova_frames.gd
const Care=preload('res://src/NovaCare.gd')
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
	for j in 1900: s.tick(.05)
	s.inside=false
	s.lang='ar'
	s.ant_name='ندى'
	s.overcast=1
	s.p=W.WEB+Vector2(-1.2,2.4)
	s.face=s.p.direction_to(W.WEB)
	s.sense=true
	s.tick(.05)
	game.yaw=atan2(-s.face.x,-s.face.y)
	game.pitch=.33
	game.ui.bearing=game.yaw
	await capture('nova_torn')
	s.overcast=0
	s.lang='en'
	s.ant_name='Dew'
	for j in 600:
		if s.at(s.scout,1.0): break
		s.tick(.04,(s.scout-s.p).limit_length())
	s.interact()
	for j in 420:
		var ahead:Vector2=s.scout+s.scout.direction_to(Care.NURSE)*1.4
		s.tick(.04,(ahead-s.p).limit_length()*.6)
	s.face=s.p.direction_to(Care.NURSE)
	game.yaw=atan2(-s.face.x,-s.face.y)
	game.preview=4.8
	game.pitch=.5
	game.ui.bearing=game.yaw
	await capture('nova_escort')
	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	quit(1 if failed else 0)
