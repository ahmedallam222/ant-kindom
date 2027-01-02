extends 'res://tests/probes/captures.gd'
# 08 controlled frames: hook signpost, escorted caravan, clash scars at the spring, feud guards, ridge route, mended stone.
const C=preload('res://src/Council.gd')
func shot(s:W,label:String,at:Vector2,yaw:float,pitch:float)->void:
	s.p=at
	if label not in ['council_raid','council_breach']: s.ttl=0.0
	game.yaw=yaw
	game.ui.bearing=yaw
	game.pitch=pitch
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
	s.inside=false
	s.lang='ar'
	s.ant_name='ندى'
	s.skip_spider=true
	s.seconds=30.0
	var c:Dictionary=s.atlas.council
	await shot(s,'council_hook',C.POST+Vector2(0,2.2),0.0,.3)
	C.depart(c,'black',true)
	c.black.u=6.0
	s.tick(.05)
	await shot(s,'council_escort',C.pos(c,'black')+Vector2(.4,2.0),.3,.32)
	c.scars=4
	c.sap=2
	c.red.leg='draw'
	c.red.t=5.0
	c.red.u=C.length(C.RED_WAY)
	c.black.u=C.length(C.OPEN)-3.0
	await shot(s,'council_spring',C.SOUTH+Vector2(-2.5,3.0),.55,.34)
	c.terms='feud'
	c.tension=80.0
	c.red.leg='guard'
	c.red.t=30.0
	c.black.leg='rest'
	c.black.u=0.0
	c.black.escort=false
	await shot(s,'council_feud',C.STONE+Vector2(-1.0,2.6),.4,.3)
	c.ridge=2
	c.route='ridge'
	C.depart(c,'black',false)
	c.black.u=C.length(C.RIDGE)-9.0
	await shot(s,'council_ridge',C.GAP+Vector2(1.0,-2.5),2.6,.42)
	c.terms='mended'
	c.tension=20.0
	c.ledger.black.store=5
	s.lang='en'
	s.ant_name='Dew'
	await shot(s,'council_mended',C.STONE+Vector2(0,2.4),0.0,.26)
	s.lang='ar'
	s.ant_name='ندى'
	s.p=C.NORTH
	s.interact()
	await shot(s,'council_raid',C.NORTH,3.14,.49)
	s.interact()
	await shot(s,'council_breach',C.STONE+Vector2(.5,1.55),.05,.44)
	s.interact()
	s.inside=true
	s.ttl=0.0
	await shot(s,'council_pantry',W.STORE+Vector2(.2,1.1),.1,.62)
	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	quit(1 if failed else 0)
