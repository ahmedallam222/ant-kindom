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
		fails+=1
		print('FAIL | ',msg)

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

	var sites:Array=[['honey',Landmarks.HONEY],['frog',Bosses.FROG_HOME],['mantis',Bosses.MANTIS_HOME],['garden',Vector2(0,4)]]
	var aspects:Array[float]=[16.0/9.0,20.0/9.0,4.0/3.0]

	for entry in sites:
		var site_name:String=entry[0]
		var site:Vector2=entry[1]
		s.p=site
		s.face=Vector2(0,-1)
		if site_name=='frog':
			s.bosses.engaged='frog'
			s.bosses.frog.x=Bosses.FROG_HOME.x
			s.bosses.frog.z=Bosses.FROG_HOME.y
		elif site_name=='mantis':
			s.bosses.engaged='mantis'
			s.bosses.mantis.x=Bosses.MANTIS_HOME.x
			s.bosses.mantis.z=Bosses.MANTIS_HOME.y
		else:
			s.bosses.engaged=''

		for i in range(8):
			game.update_scene(1.0/60.0)

		var hero_p:Vector3=game.actors.hero.position+Vector3.UP*0.26
		var subject_p:Vector3
		if site_name=='honey':
			subject_p=Vector3(site.x,game.ground_y(site)+7.4,site.y)
		elif site_name=='frog' or site_name=='mantis':
			subject_p=Vector3(site.x,game.ground_y(site)+0.4,site.y)
		else:
			subject_p=hero_p

		for aspect in aspects:
			var hero_ndc:Vector2=CamSolve.screen_point(hero_p,game.cam.global_transform,game.cam.fov,aspect)
			var subject_ndc:Vector2=CamSolve.screen_point(subject_p,game.cam.global_transform,game.cam.fov,aspect)
			print('FRAME | ',site_name,' | ',aspect,' | hero=',hero_ndc,' | subject=',subject_ndc)

			var label:String='%s %s' % [site_name,aspect]
			check(is_finite(hero_ndc.x) and is_finite(hero_ndc.y),label+': hero is in front of the camera')
			check(absf(hero_ndc.x)<=1.0 and absf(hero_ndc.y)<=1.0,label+': hero stays on screen')
			check(is_finite(subject_ndc.x) and is_finite(subject_ndc.y),label+': subject is in front of the camera')

	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	print('TOTAL fails=',fails)
	quit(1 if fails>0 else 0)
