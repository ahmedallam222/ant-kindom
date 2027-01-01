extends SceneTree
# Controlled camera checks of the real game scene. No access to a player slot.
const W=preload('res://src/World.gd')
var game:Node
var failed:=false
func _initialize()->void:
	call_deferred('go')

func capture(label:String)->void:
	game.last_focus=Vector3.ONE*400
	game.update_scene(.05)
	game.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	var dest:=OS.get_environment('SHOTS').path_join(label+'.png')
	if image.save_png(dest)!=OK: failed=true
	print('CAPTURE ',label)

func go()->void:
	if OS.get_environment('SHOTS').is_empty() or DisplayServer.get_name()=='headless':
		quit(2)
		return
	game=load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game.preview=1.3
	var selected:=OS.get_environment('SHOT_ONLY').split(',',false)
	if selected.is_empty() or selected.has('title'): await capture('title')
	var s:=W.new()
	game.s=s
	game.ui.s=s
	game.ui.mode='play'
	s.ant_name='ندى'
	s.lang='ar'
	s.seconds=32.0
	s.inside=false
	for row:Array in [['berry',1,Vector2(-43,13),1.57,.29],['blue',1,Vector2(-62,-21),.58,.28],['orchard',1,Vector2(-79,35),.76,.53],['silk',1,Vector2(-64,8),.61,.31],['arch',1,Vector2(-145,6),.12,.2],['nursery',0,Vector2(2.65,2.85),-.62,.68],['garden',1,Vector2(0,12),0.0,.32],['house',2,Vector2(0,11.6),0.0,.36],['yard',5,Vector2(-11,13),.79,.41],['street',6,Vector2(-2,5),-.35,.38],['lagoon',3,Vector2(38,1),-1.55,.34],['cave',4,Vector2(-17,9),.15,.29],['bell',3,Vector2(42,-10),-.3,.42]]:
		var area:int=row[1]
		if not selected.is_empty() and not selected.has(row[0]): continue
		s=W.new()
		game.s=s
		game.ui.s=s
		s.inside=area==0
		s.zone=area if area in W.A.ROOMS else 0
		s.deep=area==4
		s.p=row[2]
		game.yaw=row[3]
		if game.actors.has('hero'): game.actors.hero.rotation.y=game.yaw
		game.pitch=row[4]
		s.face=Vector2.UP.rotated(-game.yaw)
		if area==0:
			s.interact()
			W.A.Nursery.step(s,32.0)
		else: s.atlas.visited[area]=true
		if row[0]=='berry':
			s.atlas.team.found=true
			for id in 2:
				s.Brains.ensure(s.workers[id],id)
				s.workers[id].at=W.A.Team.slot(s.atlas.team,id,id)
			s.A.Team.take(s,s.atlas.team,[0,1])
			s.atlas.team.stage='hauling'
		if row[0]=='orchard':
			s.atlas.wild.garden='flower'
			s.atlas.wild.growth=1.0
		if row[0]=='arch': s.atlas.wild.open=true
		s.lang='en' if row[0] in ['blue','arch'] else 'ar'
		s.ant_name='Dew' if s.lang=='en' else 'ندى'
		s.seconds=604.0 if row[0] in ['blue','arch'] else 32.0
		s.ttl=0
		s.cargo='leaf' if area==6 else ''
		await capture(row[0])
	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	quit(1 if failed else 0)
