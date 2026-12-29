extends SceneTree
# 07C: climb the old stem beside STEM, hang under the high branch, come down the aerial root.
# Movement is driven only through World.tick with joystick-equivalent input; nothing is teleported.
const W=preload('res://src/World.gd')
const Store=preload('res://src/Save.gd')
const C=preload('res://src/RootClimb.gd')
var s:=W.new()
var errors:=0
var passed:=0
var game:Node

func check(ok:bool,label:String)->void:
	print(('PASS' if ok else 'FAIL')+' | '+label)
	if ok: passed+=1
	else: errors+=1

func walk(q:Vector2,fast:bool=false)->bool:
	for j in 1500:
		if s.at(q,.25): return true
		s.tick(.04,(q-s.p).limit_length(),fast)
	return false

# Hold the virtual joystick (screen space, y<0 = up) for a number of frames.
func hold(local:Vector2,frames:int,dt:float=.04)->Dictionary:
	var worst:=0.0
	var jump:=0.0
	var last:Transform3D=C.pose(s)
	var under:=false
	var top:=false
	for j in frames:
		if not C.on(s): break
		s.tick(dt,C.stick(s,local))
		if not C.on(s): break
		var x:=C.pose(s)
		var c:Dictionary=s.atlas.climb
		var f:=C.frame(c.t)
		var dir:Vector3=x.basis.y
		var expected:float=C.radius(c.t,c.side)
		worst=maxf(worst,absf((x.origin-f.c).length()-expected))
		worst=maxf(worst,absf(dir.dot(f.tan)))
		jump=maxf(jump,x.origin.distance_to(last.origin))
		last=x
		if dir.y< -.8: under=true
		if dir.y>.75: top=true
	return {'gap':worst,'jump':jump,'under':under,'top':top}

func climb_route()->void:
	s=W.new()
	check(walk(W.EXIT) and s.action()=='exit','leave the nest on foot')
	s.interact()
	check(walk(Vector2(-2.4,14.6)) and s.action()=='pick_crumb','walk to a garden crumb')
	s.interact()
	check(s.cargo=='crumb','carry the crumb')
	check(walk(Vector2(-9,12)) and walk(C.START),'walk to the old stem beside STEM')
	check(s.known.has('rc_base') and s.action()=='rc_climb','bilingual cue and climb prompt at the stem foot')
	var hp:=s.hp
	s.interact()
	check(C.on(s) and s.atlas.climb.t==0.0 and s.cargo=='crumb','grip the root with cargo')
	check(s.action()=='rc_off' and s.velocity==Vector2.ZERO,'near the foot the action steps off')
	s.chomp()
	check(s.bite==0.0,'jaws stay closed while gripping')
	var leg:=hold(Vector2(0,-1),95)
	var c:Dictionary=s.atlas.climb
	var f:=C.frame(c.t)
	check(C.on(s) and f.tan.y>.85,'stick up climbs the vertical stem')
	check(leg.gap<.002 and leg.jump<.2,'continuous surface contact, no jumps: gap '+str(snappedf(leg.gap,.0001))+' step '+str(snappedf(leg.jump,.001)))
	var x:=C.pose(s)
	check(absf(x.basis.y.y)<.35 and x.origin.y>2.0,'body normal is horizontal on the stem')
	check(absf(x.basis.y.dot(-x.basis.z))<.001,'forward stays tangent to the bark')
	check(s.action()=='rc_leave','mid stem offers a safe let go')
	roundtrip()
	c=s.atlas.climb
	check(C.on(s) and s.cargo=='crumb' and C.pose(s).origin.distance_to(x.origin)<.001,'reload mid climb keeps grip, pose and cargo')
	leg=hold(Vector2(0,-1),160)
	check(leg.under and s.known.has('rc_under'),'walk underneath the high branch')
	check(leg.gap<.002 and leg.jump<.2,'contact kept through the bend')
	var t0:float=s.atlas.climb.t
	leg=hold(Vector2(1,0),70)
	check(leg.top and s.known.has('rc_vista') and absf(s.atlas.climb.t-t0)<.01,'sideways stick circles the branch to the top')
	hold(Vector2(-1,0),70)
	check(C.pose(s).basis.y.y< -.5,'circle back underneath')
	leg=hold(Vector2(0,-1),900)
	check(not C.on(s) and s.p.distance_to(C.FINISH)<.05,'descend the aerial root and step off')
	check(s.known.has('rc_route') and s.atlas.climb.trips==1 and s.cargo=='crumb' and s.hp==hp,'upper road complete with cargo, unharmed')
	check(C.START.distance_to(C.FINISH)<C.length(),'ground road is shorter than the upper road')
	check(walk(C.FINISH+Vector2(0,-2.5)),'normal walking resumes after the descent')

func roundtrip()->void:
	var store:=Store.new(708)
	store.base='user://root_test_'+str(Time.get_ticks_usec())+'_'
	var ok:=store.commit(s)
	check(ok,'commit a slot during the climb')
	if not ok: return
	var copy:=W.new()
	copy.restore(store.load_best())
	check(copy.atlas.climb==s.atlas.climb and copy.p==s.p,'restore climb state')
	s=copy
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.base+'1'))

func fall()->void:
	s=W.new()
	s.inside=false
	s.p=C.FINISH
	s.cargo='seed'
	s.interact()
	check(C.on(s) and s.atlas.climb.t==C.length(),'climb from the far end too')
	hold(Vector2(0,-1),110)
	var y:float=C.pose(s).origin.y
	check(y>4.0 and s.action()=='rc_leave','up on the aerial root')
	s.interact()
	check(not C.on(s) and s.cargo=='seed' and s.hp==100.0 and s.atlas.climb.falls==1,'safe let go keeps the seed and health')
	check(s.p.is_finite() and s.known.has('rc_fall') and s.atlas.climb.drop_h>3.0,'lands below with a fall cue')
	var before:=s.p
	for j in 20: s.tick(.04,Vector2(1,0))
	check(s.p.x>before.x+1.0,'walks off after landing')
	for t in [8.0,13.0,17.0,22.0]:
		s=W.new()
		s.inside=false
		s.p=C.START
		s.interact()
		s.atlas.climb.t=t
		C.repair(s)
		s.interact()
		var q:=s.p
		var ok:=walk(q+Vector2(0,1.5)) or walk(q+Vector2(0,-1.5))
		check(not C.on(s) and ok,'drop at '+str(t)+' lands on walkable ground')

func frozen()->void:
	s=W.new()
	s.inside=false
	s.nova='freed'
	s.rescuer='player'
	s.bond.trust=1
	s.bond.order='follow'
	s.scout=C.START+Vector2(1,0)
	s.taken=6
	s.atlas.pact.stage='guiding'
	s.atlas.pact.progress=.3
	s.p=C.START
	s.interact()
	var twin:=W.new()
	twin.restore(s.snapshot())
	for j in 100:
		s.tick(.04,C.stick(s,Vector2(0,-1)))
		twin.seconds+=.04
		twin.ttl-=.04
		twin.advance_absent(.04)
	check(s.scout==twin.scout and s.bond.order==twin.bond.order and s.bond.order=='wait','nova escort freezes exactly as if away')
	check(s.atlas.pact==twin.atlas.pact and s.atlas.pact.progress==.3,'red scout escort holds during the climb')
	check(s.workers==twin.workers and s.caravan==twin.caravan,'colony keeps simulating as if away')

func ground()->void:
	s=W.new()
	s.inside=false
	s.p=Vector2(-9,12)
	var fresh:Dictionary=C.make()
	check(walk(C.START) and walk(Vector2(-8,2)) and walk(C.FINISH) and walk(Vector2(-2,-8)),'ground road under the branch is unchanged')
	check(s.atlas.climb==fresh,'walking never grips the stem')
	s.p=C.START
	for layer in ['inside','deep','house','riding','sea']:
		var other:=W.new()
		other.restore(s.snapshot())
		match layer:
			'inside': other.inside=true
			'deep': other.deep=true
			'house': other.zone=2
			'riding': other.lake.riding=true
			'sea': other.atlas.sea.swim=true
		C.act(other,'rc_climb')
		check(not C.on(other),'no grip from '+layer)

func rain()->void:
	var out:Array=[]
	for r in [0,1]:
		s=W.new()
		s.inside=false
		s.overcast=r
		s.p=C.START
		s.interact()
		hold(Vector2(0,-1),30)
		out.append(s.atlas.climb.t)
	check(out[0]>out[1] and out[1]>0,'wet bark slows the climb')

func absence()->void:
	s=W.new()
	s.inside=false
	s.p=C.START
	s.cargo='sugar'
	s.interact()
	hold(Vector2(0,-1),60)
	var t:float=s.atlas.climb.t
	s.clock_base=1000
	s.accounted=1000
	s.resume_at(1060)
	check(C.on(s) and s.atlas.climb.t==t and s.cargo=='sugar','short absence keeps the grip')
	s.resume_at(9000)
	check(not C.on(s) and s.p==W.HOME and s.cargo=='sugar','long absence shelters at home, not stranded on bark')

func saves()->void:
	s=W.new()
	s.inside=false
	s.p=C.START
	s.interact()
	for bad in [{'t':NAN},{'t':999.0},{'side':9.0},{'dir':0},{'on':'yes'},{'yaw':INF}]:
		var data:=s.snapshot()
		data.atlas.climb.merge(bad,true)
		check(not C.valid(data),'reject climb '+str(bad))
	var data:=s.snapshot()
	data.deep=true
	check(not C.valid(data),'reject grip below ground')
	var legacy:=W.new()
	legacy.atlas.erase('climb')
	var store:=Store.new(709)
	store.base='user://root_legacy_'+str(Time.get_ticks_usec())+'_'
	check(store.commit(legacy),'write a pre-07C slot')
	var loaded:=store.load_best()
	check(not loaded.is_empty() and loaded.atlas.climb==C.make(),'pre-07C slot loads with climb defaults')
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.base+'1'))
	var copy:=W.new()
	var old:=s.snapshot()
	old.atlas.erase('climb')
	copy.restore(old)
	check(copy.atlas.climb==C.make(),'restore fills climb state')
	var words:=true
	for key in C.TXT:
		var pair:Array=C.TXT[key]
		if pair.size()!=2 or pair[0].is_empty() or pair[1].is_empty(): words=false
	check(words,'Arabic and English for every climb key')

func scene()->void:
	game=load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.ui.mode='play'
	s=W.new()
	game.s=s
	game.ui.s=s
	s.inside=false
	s.p=C.START
	s.interact()
	game.ui.stick=Vector2.UP
	game.yaw=s.atlas.climb.yaw+PI
	game._physics_process(.04)
	check(C.on(s) and s.atlas.climb.t>0,'camera drag before first render keeps stick forward on bark')
	game.ui.stick=Vector2.ZERO
	if not C.on(s): s.interact()
	for j in 200:
		s.tick(.04,C.stick(s,Vector2(0,-1)))
		game.update_scene(.04)
	var hero:Node3D=game.actors.hero
	var x:=C.pose(s)
	check(hero.global_transform.origin.distance_to(x.origin)<.01 and hero.global_transform.basis.y.normalized().dot(x.basis.y)>.99,'hero body follows the bark normal')
	check(hero.surface_curl>0 and not hero._shadow.visible,'feet wrap the bark curvature')
	var cam:Camera3D=game.cam
	var to_hero:=(x.origin-cam.global_position)
	check(cam.global_position.y>.3 and to_hero.length()>2.0 and to_hero.length()<9.0,'camera stays near and above ground')
	check((cam.global_position-x.origin).dot(x.basis.y)>0,'camera sits on the open side of the bark')
	check(game.root_view.mesh_triangles()>2000,'organic stem mesh built: '+str(game.root_view.mesh_triangles())+' triangles')
	check(absf(game.yaw-s.atlas.climb.yaw)<.0001,'joystick mapping uses the live camera yaw')
	game.ui.queue_redraw()
	# The opening task owns the line in a fresh colony; this test is about the climb hint.
	for k in ['od_done', 'od_queen_done']:
		if not s.known.has(k): s.known.append(k)
	check(game.ui.guidance_key().begins_with('rc_') and game.ui.text('rc_leave')!='rc_leave','HUD guidance and action words')
	s.interact()
	for j in 30:
		s.tick(.04)
		game.update_scene(.04)
	check(not C.on(s) and absf(hero.rotation.x)<.001 and absf(hero.rotation.z)<.001 and hero.surface_curl==0.0,'pose resets after letting go')
	s.p=C.FINISH
	game.yaw=0.0
	game.last_focus=Vector3.ONE*400
	game.update_scene(.05)
	check(cam.position.z< -5.05 and cam.position.y>1.5,'landing camera clears the hanging root')
	game.ambience.halt()
	game.player.stop()
	game.free()

func _initialize()->void:
	call_deferred('run')

func run()->void:
	climb_route()
	fall()
	frozen()
	ground()
	rain()
	absence()
	saves()
	scene()
	await process_frame
	print('ROOT CLIMB PASSED ',passed,' FAILURES ',errors)
	quit(1 if errors else 0)
