extends SceneTree
const W=preload('res://src/World.gd')
const E=preload('res://src/Envoy.gd')
var game:Node
var fails:=0
func check(ok:bool,title:String)->void:
	if not ok: fails+=1
	print(('PASS' if ok else 'FAIL')+' | '+title)
func finger(i:int,pressed:bool)->void:
	var t:=InputEventScreenTouch.new()
	t.position=game.ui.centers.use.get_center()
	t.index=i
	t.pressed=pressed
	game.ui._input(t)
func _initialize()->void: call_deferred('go')
func go()->void:
	root.disable_3d=true
	game=load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.ui.mode='play'
	var s:=W.new()
	game.s=s
	game.ui.s=s
	s.inside=false
	s.cargo='crumb'
	s.p=E.FOLD+Vector2(0,1.2)
	for i in 350: s.tick(.05)
	var state:=s.snapshot()
	for lang:String in ['ar','en']:
		for left:bool in [true,false]:
			s.restore(state)
			s.lefty=left
			s.lang=lang
			game.ui.mode='play'
			game.ui.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			var tag:='%s left=%s '%[lang,left]
			check(game.ui.centers.has('use') and game.ui.text(s.action())!='ev_fund',tag+'funding button translated')
			finger(1,true)
			finger(2,true)
			finger(1,false)
			finger(2,false)
			check(s.action()=='ev_accept' and s.cargo=='crumb',tag+'two simultaneous fingers do not pay')
			game.command('book')
			game.command('back')
			check(s.action()=='ev_fund',tag+'journal cancels pending payment')
			finger(3,true)
			finger(3,false)
			game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
			check(s.action()=='ev_fund' and s.cargo=='crumb',tag+'loss of focus cancels confirmation')
			for i in 2:
				finger(i,true)
				finger(i,false)
			check(s.cargo=='' and s.atlas.council.envoy.choice=='cistern',tag+'two discrete taps complete the cup')
	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	print('Touch failures: ',fails)
	quit(1 if fails else 0)
