extends SceneTree

const W=preload('res://src/World.gd')
const CamSolve=preload('res://src/CamSolve.gd')
const Landmarks=preload('res://src/Landmarks.gd')
const Bosses=preload('res://src/Bosses.gd')

var fails:=0

func check(ok:bool,msg:String)->void:
	if ok:
		print('PASS | ',msg)
	else:
		print('FAIL | ',msg)
		fails+=1

func _initialize()->void:
	call_deferred('go')

func go()->void:
	var game=load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	var s:=W.new()
	s.inside=false
	s.deep=false
	s.zone=0
	s.fx=1
	game.s=s
	game.ui.s=s
	game.ui.mode='play'
	game.quality()
	var sites:Array=[
		['honey',Landmarks.HONEY],
		['honey_far',Landmarks.HONEY+Vector2(0.0,20.0)],
		['frog',Bosses.FROG_HOME],
		['mantis',Bosses.MANTIS_HOME],
		['garden',Vector2(0,4)],
	]
	var aspects:Array[float]=[16.0/9.0,20.0/9.0,4.0/3.0]
	for entry in sites:
		var site_name:String=entry[0]
		var site:Vector2=entry[1]
		s.p=site
		s.face=Vector2(0,-1)
		if site_name=='frog':
			s.bosses.engaged='frog'
			s.bosses.frog.x=site.x
			s.bosses.frog.z=site.y
		elif site_name=='mantis':
			s.bosses.engaged='mantis'
			s.bosses.mantis.x=site.x
			s.bosses.mantis.z=site.y
		else:
			s.bosses.engaged=''
		for step in range(8):
			game.update_scene(1.0/60.0)
		var hero:Vector3=game.actors.hero.position+Vector3.UP*0.26
		var subject:Vector3=hero
		if site_name=='honey' or site_name=='honey_far':
			subject=Vector3(Landmarks.HONEY.x,game.ground_y(Landmarks.HONEY)+7.4,Landmarks.HONEY.y)
		elif site_name=='frog' or site_name=='mantis':
			subject=Vector3(site.x,game.ground_y(site)+0.4,site.y)
		for aspect in aspects:
			var hero_ndc:Vector2=CamSolve.screen_point(hero,game.cam.global_transform,game.cam.fov,aspect)
			var subject_ndc:Vector2=CamSolve.screen_point(subject,game.cam.global_transform,game.cam.fov,aspect)
			print('FRAME | ',site_name,' | ',aspect,' | hero=',hero_ndc,' | subject=',subject_ndc)
			var label:String=site_name+' '+str(aspect)
			check(is_finite(hero_ndc.x) and is_finite(hero_ndc.y),label+': hero stays in front of the lens')
			check(absf(hero_ndc.x)<=1.0 and absf(hero_ndc.y)<=1.0,label+': hero stays on screen')
			check(is_finite(subject_ndc.x) and is_finite(subject_ndc.y),label+': subject stays in front of the lens')
			if site_name=='honey':
				check(absf(subject_ndc.y)<=0.88 and absf(subject_ndc.x)<=0.88,label+': jar rim stays inside the frame')
			elif site_name=='honey_far':
				check(absf(subject_ndc.y)>0.88 or absf(subject_ndc.x)>0.88,label+': jar rim stays outside the frame at distance')
	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	print('TOTAL fails=',fails)
	quit(1 if fails>0 else 0)
