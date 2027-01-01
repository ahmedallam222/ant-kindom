extends SceneTree
var game:Node
var errors:=0
func _initialize() -> void:
	call_deferred('test')
func touch(id:int,point:Vector2,on:bool) -> void:
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=point
	e.pressed=on
	game.ui._input(e)
func tap(key:String,id:int=7) -> void:
	var pt:Vector2=game.ui.centers[key].get_center()
	touch(id,pt,true)
	touch(id,pt,false)
func check(ok:bool,k:String) -> void:
	print(('PASS' if ok else 'FAIL')+' | '+k)
	if not ok: errors+=1
func test() -> void:
	game=load('res://Main.tscn').instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	check(game.ui.mode=='title','Actual title loaded')
	# World 2 is closed until World 1 has a save, so a new game starts on the first slot.
	if game.ui.slot_names[0]!='':
		print('Run this test with fresh user data to protect your second slot.')
		quit(2)
		return
	tap('slot0')
	game.set_physics_process(false)
	await process_frame
	check(game.s.inside and game.ui.mode=='play','Select empty slot via touch')
	var pos:=Vector2(210,520)
	touch(0,pos,true)
	var drag:=InputEventScreenDrag.new()
	drag.index=0
	drag.position=pos-Vector2(0,87)
	game.ui._input(drag)
	# Bite is not on the bar inside the nest any more: World.chomp() returns there with no result,
	# so the key was dead. Walk and the sense key still have to work together.
	check(not game.ui.centers.has('bite'),'T02 no dead bite key in the nest')
	touch(1,game.ui.centers.use.get_center(),true)
	check(game.ui.stick.y< -0.95 and game.s.sense,'T02 simultaneous walk and sense')
	for i in 105: game._physics_process(1.0/60)
	game.ui.reset()
	check(game.s.action()=='exit','Reach nest exit on foot')
	tap('use')
	check(not game.s.inside and game.ui.stick==Vector2.ZERO,'Exit to garden and release stick')
	await process_frame
	await process_frame
	check(game.ui.centers.has('bite'),'Bite key is back on the surface')
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(game.ui.mode=='book' and game.ui.fingers.is_empty(),'Pause with no held inputs')
	check(game.s.fx==2 and game.land.sky.glow_enabled and game.get_viewport().msaa_3d==Viewport.MSAA_4X,'Desktop starts at cinematic quality')
	game.command('quality')
	check(game.s.fx==1 and not game.s.low_fx and game.land.sun.shadow_enabled and not game.land.sky.glow_enabled,'Balanced keeps shadows without bloom')
	game.command('quality')
	check(game.s.low_fx and not game.land.sun.shadow_enabled,'Low FX reduces shadow cost')
	var kept:Dictionary=game.s.snapshot()
	check(kept.fx==0 and kept.low_fx,'Quality level is saved')
	game.command('mute')
	check(game.s.muted,'Mute via journal')
	game.command('back')
	game.command('book')
	game.command('menu')
	game.play(1)
	check(not game.s.inside,'Restore same garden after returning to title')
	game.command('use')
	game.s.p=game.s.D.NEST
	game.command('use')
	game._process(.05)
	await process_frame
	await process_frame
	check(game.s.deep and game.depth_view.visible and not game.land.nest.visible and not game.land.field.visible,'Real scene transition hides both original layers')
	tap('sneak')
	check(game.s.den.sneak,'Creep toggles via HUD')
	tap('book')
	await process_frame
	await process_frame
	tap('hand')
	tap('pin')
	check(game.s.lefty and game.s.pin.has('cave'),'Journal selects left-handed layout and cave marker')
	tap('back')
	game._process(.05)
	await process_frame
	await process_frame
	check(game.ui.centers.use.get_center().x<450,'Interaction button moved to left')
	touch(8,Vector2(1030,462),true)
	check(game.ui.fingers.get(8)=='stick','Movement is on the right in left-handed mode')
	game.ui.reset()
	game.command('book')
	game.command('menu')
	game.play(1)
	check(game.s.deep and game.s.lefty and game.s.pin.has('cave') and game.s.den.sneak,'Reopen cave with hand, marker and stealth intact')
	for k in ['0','1']:
		var path:String=game.save.base+k
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game.ambience.halt()
	game.player.stop()
	await create_timer(0.35).timeout
	print('SCENE FAILURES ',errors)
	quit(1 if errors else 0)
