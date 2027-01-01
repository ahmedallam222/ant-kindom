extends 'res://tests/probes/scene.gd'
const S=preload('res://src/Sea.gd')
func refresh()->void:
	game.update_scene(.05)
	game.ui.queue_redraw()
	await process_frame
	await process_frame

func test()->void:
	game=load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	await process_frame
	# World 2 is closed until World 1 has a save, so a new game starts on the first slot.
	if game.ui.slot_names[0]!='':
		quit(2)
		return
	tap('slot0')
	var s:Variant=game.s
	s.inside=false
	s.p=s.L.DOCK
	s.cargo='seed'
	await refresh()
	check(game.ocean.reef==null and game.ui.centers.has('swim'),'lazy ocean before first swim')
	tap('swim')
	await refresh()
	check(s.atlas.sea.swim and game.actors.hero.paddling and s.action()=='sea_dive','touch Swim and paddle')
	tap('use')
	await refresh()
	check(game.ocean.visible and not game.land.field.visible and not game.depth_view.visible and not game.frontier.film.visible,'sea isolated from other geometry')
	check(game.cam.environment==game.ocean.reef._env and game.cam.position.y<0,'underwater camera environment')
	check(game.actors.hero.get_node('Seed').is_visible_in_tree() and not game.actors.hero._shadow.visible,'cargo attached, no ground shadow')
	var old_reef:Node=game.ocean.reef
	var hidden:=true
	for key in game.actors:
		if key!='hero' and game.actors[key].visible: hidden=false
	check(hidden,'no surface actors underwater')
	check(game.ui.centers.has_all(['rise','sink','run']) and not game.ui.centers.has('bite'),'touch buttons switch to depth controls')
	var pt:=Vector2(195,525)
	touch(0,pt,true)
	var drag:=InputEventScreenDrag.new()
	drag.index=0
	drag.position=pt-Vector2(0,95)
	game.ui._input(drag)
	touch(1,game.ui.centers.sink.get_center(),true)
	touch(2,game.ui.centers.run.get_center(),true)
	for j in 33: game._physics_process(1.0/60)
	await refresh()
	print("touch x, depth, energy, pitch: ",s.p.x," ",s.atlas.sea.depth," ",s.energy," ",game.actors.hero.rotation.x)
	check(absf(s.p.x-8.169)<.01 and absf(s.atlas.sea.depth-5.3375)<.01 and absf(s.energy-93.4)<.01 and game.actors.hero.rotation.x<0,'thumbstick, descent and dash together')
	check(game.cam.position.y>=-S.floor_depth(Vector2(game.cam.position.x,game.cam.position.z)),'camera clears floor')
	var pos:=S.where(s)
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await refresh()
	check(game.ui.mode=='book' and game.ui.fingers.is_empty() and S.where(s)==pos,'focus pause clears touch without displacing diver')
	tap('pin')
	tap('hand')
	tap('quality')
	tap('quality')
	check(s.pin.has('sea') and not s.pin.has('field') and s.low_fx and s.lefty,'pin and lower quality in journal')
	var dest:Vector2=game.ui.size*.5-Vector2(415.2,12)+S.POINTS[5]*2.8
	touch(8,dest,true)
	touch(8,dest,false)
	check(s.atlas.sea.aim==-1,'hidden mark cannot be selected')
	s.atlas.sea.shell=true
	await refresh()
	touch(8,dest,true)
	touch(8,dest,false)
	check(s.atlas.sea.aim==5 and s.sense and S.target(s)==5,'tap shell-disclosed passage for sonar')
	tap('back')
	await refresh()
	check(game.ui.centers.rise.get_center().x<400 and game.ocean.reef._low,'left-handed air control and low FX')
	game.command('book')
	game.command('menu')
	game.play(1)
	s=game.s
	await refresh()
	check(s.atlas.sea.active and S.where(s).is_equal_approx(pos) and s.cargo=='seed' and s.atlas.sea.aim==5,'reopen diver with depth, target and cargo')
	s.p=S.POINTS[5]
	s.atlas.sea.depth=S.level(5)
	await refresh()
	tap('use')
	await refresh()
	check(s.deep and game.depth_view.visible and not game.ocean.visible and game.cam.environment==game.depth_view.under_env,'switch to cave atmosphere')
	check(game.ocean.cave_gate.is_visible_in_tree() and not game.actors.hero.paddling,'dry-side arch visible, walk resumes')
	s.p=S.MOUTH
	tap('use')
	await refresh()
	check(game.ocean.visible and game.ocean.reef==old_reef and not game.ocean.cave_gate.is_visible_in_tree(),'return without rebuilding reef')
	touch(6,game.ui.centers.rise.get_center(),true)
	for j in 380:
		game._physics_process(1.0/60)
		if s.atlas.sea.swim: break
	await refresh()
	check(s.atlas.sea.swim and game.land.field.visible and not game.ocean.visible and game.cam.environment==null,'hold Up to regain daylight')
	check(game.ui.fingers.is_empty() and s.cargo=='seed','ascent clears depth input without dropping seed')
	for j in 32: s.tick(.05,Vector2.LEFT)
	await refresh()
	check(not s.atlas.sea.swim and game.actors.hero._shadow.visible and not game.actors.hero.paddling,'restore walking and shadows')
	for suffix in ['0','1']:
		var path:String=game.save.base+suffix
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game.ambience.halt()
	game.player.stop()
	await create_timer(.35).timeout
	print('SEA SCENE FAILURES ',errors)
	quit(1 if errors else 0)
