extends SceneTree
const W=preload('res://src/World.gd')
const X=preload('res://src/Wilds.gd')
const Store=preload('res://src/Save.gd')
const U=preload('res://src/Hud.gd')
var errors:=0
var s:=W.new()
func check(ok:bool,label:String)->void:
	print(('PASS' if ok else 'FAIL')+' | '+label)
	if not ok: errors+=1

func walk(q:Vector2)->bool:
	for frame in 2600:
		if s.at(q,.28): return true
		s.tick(.03333333,s.p.direction_to(q))
	return false

func route()->void:
	s.overcast=0
	check(walk(W.EXIT) and s.action()=='exit','nest exit on foot')
	s.interact()
	check(walk(X.POINTS[0]) and s.action()=='tc_call','unbroken walk to west berry')
	check(walk(X.POINTS[7]) and s.action()=='wx_unwind','silk rendezvous')
	s.interact()
	check(s.atlas.wild.trust==1 and s.known.has('wx_freed'),'free the silk beetle without food')
	for p in range(1,X.PATROL.size()):
		for frame in 1500:
			if s.atlas.wild.route>=p: break
			var d:Vector2=s.atlas.wild.beetle-s.p
			s.tick(.05,d.normalized() if d.length()>1.3 else Vector2.ZERO)
		check(s.atlas.wild.route==p,'follow beetle to waypoint '+str(p))
		if p==1:
			var pos:Vector2=s.atlas.wild.beetle
			s.overcast=1
			for j in 80: s.tick(.05)
			check(s.atlas.wild.beetle==pos,'unfed beetle shelters through rain')
			s.overcast=0
	check(s.action()=='wx_unlock' and s.atlas.wild.seals==0,'guide alone opens an alternate route')
	s.interact()
	check(s.atlas.wild.open and s.action()=='wx_return','gate opens permanently')
	s.interact()
	check(s.at(X.POINTS[3],4) and s.action()!='wx_return','arrival outside trigger prevents bounce')
	check(walk(X.POINTS[3]) and s.action()=='wx_return','return by arch')
	s.interact()
	check(s.at(X.POINTS[6],4),'return trip reaches vale')
	for goal:Vector2 in [Vector2(-154,64),Vector2(-154,-64),Vector2(-36,-62),Vector2(-36,11),Vector2(-24,13),W.HOME]:
		check(walk(goal),'walk to '+str(goal))

func orchard()->void:
	s=W.new()
	s.inside=false
	s.p=X.POINTS[1]
	s.interact()
	check(s.atlas.wild.pollen and s.atlas.wild.path==2,'gather pollen and find orchard')
	check(walk(X.POINTS[2]) and s.action()=='wx_sow','follow trail to plant')
	s.interact()
	check(s.atlas.wild.garden=='root' and not s.atlas.wild.pollen,'single pollen cost')
	s.overcast=1
	s.resume_at(500)
	var before:=s.known.duplicate()
	s.resume_at(620)
	check(s.atlas.wild.garden=='flower' and s.known==before and s.cargo=='','rain grows crop while away without discovery or payout')
	s.begin_play(620)
	s.tick(.02)
	check(s.action()=='wx_pick' and s.known.has('wx_ripe'),'ripe crop discovered on return')
	s.interact()
	check(s.cargo=='fungus' and s.atlas.wild.harvest==1 and s.action()!='wx_pick','single harvest in jaws')
	check(walk(X.POINTS[7]) and s.action()=='wx_feed','carry crop to beetle')
	s.interact()
	check(s.cargo=='' and s.atlas.wild.trust==2,'feed for wet-weather guide')
	s.atlas.wild.route=1
	s.atlas.wild.beetle=X.POINTS[1]
	s.p=X.POINTS[1]
	s.tick(.1)
	check(s.atlas.wild.beetle!=s.p,'fed beetle keeps going in rain')
	var pos:Vector2=s.atlas.wild.beetle
	s.p=X.POINTS[8]
	s.tick(.1)
	check(s.atlas.wild.beetle==pos,'guide waits at distance')
	s.interact()
	s.p=X.POINTS[2]
	s.cargo='seed'
	s.interact()
	check(s.cargo=='' and s.action()=='wx_water','second planting via garden seed')
	s.interact()
	check(not s.atlas.wild.dew and s.action()=='wx_pick','spring dew produces immediate harvest')

func persistence()->void:
	s=W.new()
	s.inside=false
	s.p=X.POINTS[6]
	check(s.action()=='wx_echo','gate initially sealed')
	for i in [4,5]:
		s.p=X.POINTS[i]
		s.interact()
		check(s.action()=='wx_echo','seal cannot pay twice: '+str(i))
	s.p=X.POINTS[6]
	check(s.action()=='wx_unlock' and s.atlas.wild.trust==0,'two seals bypass guide')
	s.interact()
	var store:=Store.new(836)
	store.base='user://wilds_test_'+str(Time.get_ticks_usec())+'_'
	check(store.commit(s),'save opened vault')
	var copy:=W.new()
	copy.restore(store.load_best())
	check(copy.snapshot()==s.snapshot() and copy.action()=='wx_return','vault route persists')
	s.atlas.wild.route=88
	check(not store.commit(s) and store.load_best()==copy.snapshot(),'invalid route rejected with prior slot intact')
	for key:String in ['0','1','0.tmp','1.tmp']: DirAccess.remove_absolute(ProjectSettings.globalize_path(store.base+key))
	var old:=copy.snapshot()
	old.atlas.erase('wild')
	old.atlas.erase('team')
	copy.restore(old)
	check(copy.atlas.wild==X.make() and copy.atlas.team==W.A.Team.make(),'0.4 state upgrades without replacing old facts')
	var complete:=true
	for key:String in preload('res://content/WildWords.gd').TXT:
		var pair:Array=U.words()[key]
		complete=complete and pair.size()==2 and pair[0]!='' and pair[1]!='' and pair[0]!=pair[1]
	check(complete,'every expansion string has two different nonempty translations')
	check(X.bounds(Vector2(-36,60),Vector2(-35,60)).y==60,'no teleport at re-entrant boundary')

func _initialize()->void:
	route()
	orchard()
	persistence()
	print('Wilds failures: ',errors)
	quit(1 if errors else 0)
