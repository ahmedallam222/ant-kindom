extends 'res://tests/probes/captures.gd'
const Sea=preload('res://src/Sea.gd')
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
	print('WILD_BUILD_MS ',game.wild_view.build_ms)
	var selected:=OS.get_environment('SHOT_ONLY').split(',',false)
	for shot:Array in [['mantis',-87,10.8,0,1.86,.39],['swim',44,2,0,-1.57,.35],['reef',9,0,4.4,-1.57,.54],['clam',44,-27,7.2,.61,.5],['trench',86,27,18.5,-.44,.46],['rescue',67,12,19.1,-1.57,.48],['passage',92,-8,22.8,-1.53,.56],['grotto',15.5,3,0,0,.34],['chart',50,2,10.1,-1.57,.48]]:
		var name:String=shot[0]
		if not selected.is_empty() and not selected.has(name): continue
		var s:=W.new()
		game.s=s
		game.ui.s=s
		s.inside=false
		s.seconds=22.0
		s.lang='en' if name in ['trench','swim','passage','mantis'] else 'ar'
		s.ant_name='Dew' if s.lang=='en' else 'ندى'
		s.p=Vector2(shot[1],shot[2])
		game.yaw=shot[4]
		game.pitch=shot[5]
		s.face=Vector2.UP.rotated(-game.yaw)
		if game.actors.has('hero'): game.actors.hero.rotation.y=game.yaw
		if name=='mantis':
			s.atlas.hunter.phase='windup'
			s.atlas.hunter.t=.6
			s.atlas.hunter.live=true
			s.atlas.hunter.goal=s.p
			for k in 24: game.hunt_view.sync(s,1.1+.05*k)
		elif name=='swim': s.atlas.sea.swim=true
		elif name=='grotto':
			s.deep=true
			s.den.seen=true
		else:
			s.atlas.sea.active=true
			s.atlas.sea.depth=minf(shot[3],Sea.floor_depth(s.p)-.82)
			s.atlas.sea.air=54.6
			s.sense=name=='rescue'
			if name=='rescue':
				s.atlas.sea.shell=true
				s.atlas.sea.seen[1]=true
			if name=='chart':
				for i in Sea.POINTS.size():
					s.atlas.sea.seen[i]=true
					s.known.append(Sea.KEYS[i])
				s.atlas.sea.aim=5
				s.atlas.visited={1:true,3:true,4:true}
				game.ui.mode='book'
		game.ui.bearing=game.yaw
		await capture(name)
		game.ui.mode='play'
	print('REEF_BUILD_MS ',game.ocean.load_ms)
	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	quit(1 if failed else 0)
