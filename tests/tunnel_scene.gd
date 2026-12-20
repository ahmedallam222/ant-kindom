extends SceneTree
# 07D branch in the real Main scene (headless): plug, beams, flood, garden mouth, surface hauler, camera.
const W=preload('res://src/World.gd')
const D=preload('res://src/Depths.gd')
const T=preload('res://src/Tunnel.gd')
var errors:=0
var game:Node
func _initialize()->void:
	call_deferred('test')
func check(ok:bool,label:String)->void:
	print(('PASS' if ok else 'FAIL')+' | '+label)
	if not ok: errors+=1
func test()->void:
	game=load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.ui.mode='play'
	var s:=W.new()
	game.s=s
	game.ui.s=s
	s.p=D.NEST
	s.interact()
	s.overcast=0
	s.p=T.FACE
	game.update_scene(.1)
	var view:Node=game.depth_view.branch
	check(game.depth_view.visible and view.plug.visible and not view.exit_ring.visible,'Plug fills the wall gap before digging')
	for i in 3:
		s.interact()
		s.tick(.5)
	game.update_scene(.1)
	check(not view.plug.visible and view.exit_ring.visible and not view.beams[0].visible,'Dug branch opens with a lit exit')
	for i in 2:
		s.cargo='seed'
		s.interact()
	s.p=T.MID
	s.face=Vector2.RIGHT
	game.update_scene(.1)
	check(view.beams[0].visible and view.beams[1].visible,'Both beams drawn')
	check(game.cam.position.z>11.0 and game.cam.position.z<14.0 or game.cam.position.y>1.2,'Camera stays inside the narrow branch or rises above it')
	s.overcast=1
	s.tick(1.0/60)
	game.update_scene(.1)
	check(view.water.visible and not T.inside(s.p),'Flood water drawn and ant outside')
	s.overcast=0
	s.tick(1.0/60)
	s.p=T.END
	s.interact()
	game.update_scene(.1)
	check(not game.depth_view.visible and view.mouth.visible and game.land.field.visible,'Garden mouth visible on the surface')
	s.den.delivered=1
	s.den.tunnel.haul=true
	s.den.runner=T.HOME_V.lerp(T.END,0.5)
	game.update_scene(.1)
	check(view.hauler.visible and view.hauler.position.distance_to(game.land.xyz(T.surface_runner(s.den)))<0.01,'Surface hauler walks between mouth and door')
	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	print('TOTAL errors ',errors)
	quit(1 if errors else 0)
