extends SceneTree
const W=preload('res://src/World.gd')
const A=preload('res://src/Atlas.gd')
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
	s.inside=false
	s.p=A.HOUSE
	game.update_scene(.1)
	check(game.land.field.visible and game.frontier.rooms.is_empty(),'lazy rooms before first entry')
	game.ui.stick=Vector2.RIGHT
	game.command('use')
	game.update_scene(.1)
	check(s.zone==2 and game.frontier.rooms[2].visible and game.ui.stick==Vector2.ZERO,'house entry releases held touch')
	check(not game.actors.spider.visible and not game.land.field.visible and not game.depth_view.visible,'surface and cave hidden')
	check(game.cam.environment==game.frontier.skies[2] and game.frontier.film.get_parent().layer<game.ui.get_parent().layer,'room environment and UI ordering')
	s.p=Vector2(-9,0)
	s.cargo='crumb'
	s.drop()
	game.update_scene(.1)
	check(game.loose.back().visible and game.actors.hero.position.y==0 and game.loose.back().position.y<.3,'no garden root height in house')
	s.p=A.RIGHT
	game.command('use')
	game.update_scene(.1)
	check(s.zone==5 and not game.frontier.rooms[2].visible and not game.loose.back().visible,'switch to yard hides house and dropped crumb')
	s.yard.rides=true
	s.yard.grip=true
	s.yard.cs='lift'
	s.yard.ck=.5
	s.p=A.Yard.can_pos(s.yard)
	game.update_scene(.1)
	check(game.actors.hero.position.y>=3.4 and game.cam.position.y>game.actors.hero.position.y,'camera and ant ride raised can')
	s.yard.rides=false
	s.yard.grip=false
	s.p=A.RIGHT
	game.command('use')
	s.cargo='brood'
	game.update_scene(.1)
	var hero:Node3D=game.actors.hero
	check(s.zone==6 and hero.get_node('Brood').visible and not hero.get_node('Leaf').visible,'carried brood only')
	s.cargo='leaf'
	game.update_scene(.1)
	check(hero.get_node('Leaf').visible and not hero.get_node('Brood').visible,'carried leaf only')
	s.cargo=''
	s.p=A.SOUTH
	game.command('use')
	game.update_scene(.1)
	check(s.zone==0 and game.cam.environment==null and game.land.sun.visible and not game.frontier.light.visible,'restore garden sun and sky')
	s.p=A.BELL
	game.command('use')
	game._physics_process(.016)
	var chime_stream:AudioStream=game.audio.sounds.chime
	var chime_voice:bool=false
	for v in game.audio.voices:
		if v.playing and v.stream==chime_stream: chime_voice=true
	check(chime_voice and chime_stream!=game.audio.sounds.bell,'distinct channel chime plays')
	s.low_fx=true
	game.quality()
	game.update_scene(.1)
	check(not game.frontier.film.visible and not game.land.sun.shadow_enabled,'disable postprocess and shadows at low quality')
	game.ambience.halt()
	game.player.stop()
	await create_timer(.4).timeout
	print('Frontier failures: ',errors)
	quit(1 if errors else 0)
