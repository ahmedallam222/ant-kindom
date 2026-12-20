extends SceneTree
const W=preload('res://src/World.gd')
var fails:=0
func check(ok:bool,msg:String)->void:
	print(('PASS' if ok else 'FAIL')+' | '+msg)
	if not ok: fails+=1
func _initialize()->void:
	call_deferred('go')
func go()->void:
	var game:Node=load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	var s:=W.new()
	game.s=s
	game.ui.s=s
	game.ui.mode='play'
	s.inside=false
	s.p=Vector2(9,0)
	s.atlas.sea.active=true
	s.atlas.sea.depth=4.4
	s.atlas.sea.air=40.0
	var ocean:Node=game.ocean
	game.update_scene(.05)
	var old:=weakref(ocean.reef) as WeakRef
	var count:=ocean.get_child_count()
	var gate:=weakref(ocean.cave_gate) as WeakRef
	game._notification(Node.NOTIFICATION_OS_MEMORY_WARNING)
	check(ocean.reef==old.get_ref() and ocean.reef!=null,'memory pressure never frees visible reef')
	s.atlas.sea.active=false
	s.atlas.sea.swim=true
	s.p=Vector2(45,2)
	game.update_scene(.05)
	check(ocean.reef==old.get_ref(),'short surface interval stays warm')
	s.atlas.sea.swim=false
	s.p=Vector2.ZERO
	var start:=s.snapshot()
	for i in 150: game.update_scene(.1)
	await process_frame
	check(old.get_ref()==null and ocean.get_child_count()==0,'reef freed outside lagoon after grace period')
	check(gate.get_ref()!=null,'deep cave arch still owned by cave')
	check(s.snapshot()==start,'render budget never rewrites simulation')
	s.atlas.sea.active=true
	s.p=Vector2(9,0)
	game.update_scene(.05)
	check(ocean.get_child_count()==count and game.cam.environment==ocean.reef._env and s.atlas.sea.air==40.0,'rebuilding preserves air and node count')
	s.atlas.sea.active=false
	s.p=Vector2(45,2)
	game.update_scene(.05)
	game._notification(Node.NOTIFICATION_OS_MEMORY_WARNING)
	await process_frame
	check(ocean.reef==null and not ocean.visible,'background reef released under memory pressure')
	s.overcast=1
	s.p=Vector2(1,3)
	for i in 40: game.update_scene(.1)
	var meadow:Node=game.land.meadow
	check(meadow._gnd_mat.get_shader_parameter('wetness')==1.0,'rain wets soil gradually')
	check(meadow._fol_mat.get_shader_parameter('touch_at')==Vector3(1,0,3),'contact follows real surface position')
	s.overcast=0
	game.update_scene(.1)
	check(meadow._gnd_mat.get_shader_parameter('wetness')>.8,'wet soil persists after rain')
	s.low_fx=true
	game.update_scene(.1)
	check(meadow._gnd_mat.get_shader_parameter('cheap')==true,'low FX limits soil samples')
	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	print('Budget failures: ',fails)
	quit(1 if fails else 0)
