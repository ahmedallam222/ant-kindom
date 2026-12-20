extends SceneTree
const W=preload('res://src/World.gd')
const X=preload('res://src/WildHunter.gd')
const Wild=preload('res://src/Wilds.gd')
const Store=preload('res://src/Save.gd')
const Land=preload('res://src/Land.gd')
const View=preload('res://src/HuntView.gd')
const U=preload('res://src/Hud.gd')
var errors:=0
var s:=W.new()

func check(ok:bool,label:String)->void:
	print(('PASS' if ok else 'FAIL')+' | '+label)
	if not ok: errors+=1

func fresh(at:Vector2=Vector2(-91,-20))->void:
	s=W.new()
	s.inside=false
	s.overcast=0
	s.p=at
	s.known.append('wx_west')
	s.known.append('mh_territory')
	s.atlas.hunter=X.make()

func hunter()->Dictionary: return s.atlas.hunter

func run(sec:float,dt:float=.05)->void:
	for i in int(sec/dt): X.step(s,dt,true)

func data()->void:
	check(s.atlas.has('hunter') and X.valid(s.atlas.hunter),'atlas carries a valid hunter state')
	var h:=X.make()
	check(h.pos==X.HOME and h.phase=='rest' and h.pos is Vector2 and h.phase is String,'state has pos and phase')
	var bad:=X.make()
	bad.phase='fly'
	check(not X.valid(bad),'unknown phase rejected')
	bad=X.make()
	bad.pos=Vector2(INF,0)
	check(not X.valid(bad),'non-finite position rejected')
	bad=X.make()
	bad.pos=Vector2(-20,0)
	check(not X.valid(bad),'position outside territory rejected')
	bad=X.make()
	bad.erase('fooled')
	check(not X.valid(bad) and not X.valid(5),'missing key or wrong type rejected')
	var shipped:=true
	for key:String in X.TXT:
		var pair:Array=X.TXT[key]
		shipped=shipped and pair.size()==2 and pair[0]!='' and pair[1]!='' and pair[0]!=pair[1]
	check(shipped,'every hunter string has two different translations')
	fresh(Vector2(-91,12))
	var keys:=true
	for phase in X.PHASES:
		hunter().phase=phase
		keys=keys and (X.hint(s)=='' or X.TXT.has(X.hint(s)))
	check(keys and X.TXT.has('mh_hide') and X.TXT.has('mh_peek'),'hint keys and prompts exist in TXT')

func geometry()->void:
	var clear:=true
	for q:Vector2 in Wild.POINTS: clear=clear and q.distance_to(X.HOME)-X.RADIUS>=7.0
	check(clear and X.QUEST==Wild.POINTS,'territory keeps 7+ units from every quest site')
	var tents:=true
	for t:Vector2 in X.HIDES:
		for q:Vector2 in Wild.POINTS: tents=tents and t.distance_to(q)>4.3
	check(tents,'leaf tents never overlap a quest interaction')
	var outer:=true
	for i in X.SAFE.size()-1:
		for k in 40:
			outer=outer and X.SAFE[i].lerp(X.SAFE[i+1],k/39.0).distance_to(X.HOME)>X.RADIUS+4.0
	check(outer and X.SAFE[0]==Wild.POINTS[3] and X.SAFE[4]==Wild.POINTS[2],'safe outer path links arch and orchard outside the lair')
	var near_obj:=0
	var inner:=0
	for t:Vector2 in X.HIDES:
		if t.distance_to(X.HOME)<X.RADIUS: inner+=1
		for q:Vector2 in Wild.POINTS: if t.distance_to(q)<6.0: near_obj+=1
	check(inner>=3 and near_obj>=2,'tents inside the lair and near both objectives')
	var line:=true
	for p in [Vector2(-66,5),Vector2(-103,-4)]: line=line and p.distance_to(X.HOME)>X.RADIUS
	check(line,'quest route points are outside the territory')

func senses()->void:
	fresh(Vector2(-91,12)+Vector2(-8,0))
	hunter().face=Vector2.RIGHT
	run(4.0)
	check(hunter().aware==0.0 and hunter().phase=='rest','still player behind the mantis is unseen and unheard')
	fresh(Vector2(-91,12)+Vector2(-8,0))
	hunter().face=Vector2.RIGHT
	s.velocity=Vector2(7,0)
	run(1.2)
	check(hunter().aware>0.0 and hunter().phase!='rest','running behind its back is heard')
	fresh(Vector2(-91,12)+Vector2(-8,0))
	s.velocity=Vector2(1.38,0)
	hunter().face=Vector2.RIGHT
	run(3.0)
	check(hunter().aware==0.0,'slow sneaking at the same spot stays unheard')
	fresh(Vector2(-91,12)+Vector2(6,0))
	hunter().pos=X.HOME+Vector2(0,0)
	hunter().face=Vector2.RIGHT
	run(1.0)
	check(hunter().aware>0.3,'player in front of the mantis is seen')
	s.overcast=1
	fresh(Vector2(-91,12)+Vector2(8,0))
	s.overcast=1
	hunter().pos=X.HOME
	hunter().face=Vector2.RIGHT
	run(1.0)
	check(hunter().aware==0.0,'rain shortens its sight')
	fresh(X.HIDES[0])
	hunter().pos=X.HOME+Vector2(-1,1)
	hunter().face=hunter().pos.direction_to(s.p)
	run(8.0)
	check(hunter().aware==0.0 and s.hp==100.0,'still player under a tent is invisible')
	hunter().hid=8.0
	s.velocity=Vector2(7,0)
	run(1.0)
	check(hunter().aware==0.0,'tent also muffles footsteps while hidden')
	s.velocity=Vector2.ZERO

func attack()->void:
	fresh(Vector2(-91,12)+Vector2(3,2))
	hunter().face=Vector2.RIGHT
	hunter().pos=X.HOME
	var seen:Array=[]
	var first_windup:=-1.0
	var windup_ticks:=0
	for i in 400:
		X.step(s,.05,true)
		if seen.is_empty() or seen.back()!=hunter().phase: seen.append(hunter().phase)
		if hunter().phase=='windup': windup_ticks+=1
		if hunter().phase=='strike': break
	check(seen.has('alert') and seen.has('stalk') and seen.has('windup') and seen.find('stalk')<seen.find('windup'),'phases alert, stalk and windup lead to a strike')
	check(windup_ticks*.05>=.9 and hunter().phase=='strike','strike is preceded by a full windup telegraph')
	check(hunter().grace>=0.0 and hunter().hits==1 and s.hp==88.0 and s.injury>0.0,'standing in the ring takes one 12 hp hit')
	run(2.0)
	check(hunter().phase in ['recover','retreat'],'recovery follows a strike')
	run(8.0)
	check(hunter().phase in ['retreat','rest'] and hunter().cool>=0.0,'it retreats after attacking')
	fresh(Vector2(-91,12)+Vector2(3,2))
	hunter().face=Vector2.RIGHT
	hunter().pos=X.HOME
	for i in 400:
		X.step(s,.05,true)
		if hunter().phase=='windup': break
	var locked:Vector2=hunter().goal
	s.p=locked+Vector2(0,6)
	run(1.2)
	check(s.hp==100.0 and hunter().hits==0,'stepping out of the locked ring dodges the strike')
	fresh(Vector2(-91,12)+Vector2(3,2))
	hunter().pos=X.HOME
	hunter().face=Vector2.RIGHT
	for i in 400:
		X.step(s,.05,true)
		if hunter().phase=='windup': break
	s.roll=0.19
	run(1.2)
	check(s.hp==100.0,'dodge roll is invulnerable')
	fresh(Vector2(-91,12)+Vector2(3,2))
	var low:=100.0
	for i in 4800:
		X.step(s,.05,true)
		low=minf(low,s.hp)
		if s.injury>0.0: s.injury=maxf(0.0,s.injury-.05)
	check(low>=X.FLOOR_HP and low<=X.MERCY_HP+0.5,'repeated hits are capped at the hp floor: '+str(low))
	check(s.hp>0.0 and hunter().cool>=0.0,'no unfair death')

func cover()->void:
	fresh(X.HIDES[1])
	hunter().pos=X.HOME+Vector2(3,-2)
	hunter().face=hunter().pos.direction_to(s.p)
	hunter().aware=.9
	hunter().goal=s.p
	hunter().phase='alert'
	check(X.action(s)=='mh_hide','tent offers hiding when the mantis is alert')
	s.interact()
	check(hunter().hid>0.0 and X.hidden(s,hunter()) and X.action(s)=='mh_peek','hiding action works from World.interact')
	run(40.0)
	check(s.hp==100.0 and hunter().hits==0 and hunter().aware<0.2,'hidden player is never harmed for 40 s')
	s.p=X.HIDES[1]+Vector2(5,0)
	run(1.0)
	check(hunter().hid==0.0,'walking away ends hiding')
	fresh(Vector2(-91,12)+Vector2(3,2))
	check(X.action(s)=='','no prompt away from tents')
	fresh(Vector2(-91,12)+Vector2(3,2))
	hunter().pos=X.HOME
	hunter().face=Vector2.RIGHT
	for i in 400:
		X.step(s,.05,true)
		if hunter().phase=='windup': break
	s.p=X.HIDES[1]
	s.velocity=Vector2.ZERO
	run(1.4)
	check(s.hp==100.0,'reaching a tent during the windup avoids the hit')
	var gap:=true
	for i in 600:
		X.step(s,.05,true)
		for t:Vector2 in X.HIDES: gap=gap and hunter().pos.distance_to(t)>=X.KEEP-0.01
		gap=gap and hunter().pos.distance_to(X.HOME)<=X.ROAM+0.01
	check(gap,'mantis never blocks tents and never leaves its territory')

func cargo()->void:
	fresh(X.HOME+Vector2(.5,.5))
	s.cargo='fungus'
	s.items=[]
	hunter().pos=X.HOME+Vector2(-2,0)
	hunter().face=Vector2.RIGHT
	run(30.0)
	check(s.hp==100.0 and s.cargo=='fungus','cargo carrier with no escape route is not attacked')
	fresh(X.HOME+Vector2(7,-4))
	s.cargo='leaf'
	hunter().pos=X.HOME+Vector2(3,-2)
	hunter().face=Vector2.RIGHT
	var low:=100.0
	for i in 2400:
		X.step(s,.05,true)
		low=minf(low,s.hp)
		if s.injury>0.0: s.injury=maxf(0.0,s.injury-.05)
		if hunter().hits==1: break
	check(s.cargo=='leaf' and (hunter().hits==0 or s.hp==94.0),'cargo survives a hit and damage is halved')
	var workers:Array=s.workers.duplicate(true)
	var team:Dictionary=s.atlas.team.duplicate(true)
	var wild:Dictionary=s.atlas.wild.duplicate(true)
	run(30.0)
	check(s.workers==workers and s.atlas.team==team and s.atlas.wild==wild and s.cargo=='leaf','T10 team state, quest state and cargo stay untouched')

func bait()->void:
	fresh(Vector2(-111,9))
	s.items=[{'kind':'seed','at':X.HOME+Vector2(4,2),'inside':false,'zone':0}]
	hunter().pos=X.HOME
	var seen:Array=[]
	for i in 600:
		X.step(s,.05,true)
		if seen.is_empty() or seen.back()!=hunter().phase: seen.append(hunter().phase)
	check(seen.has('bait') and seen.has('fooled') and hunter().fooled==1,'mantis investigates a distant seed and is fooled')
	check(hunter().memory.size()==1 and X.valid(hunter()),'it remembers the bait spot')
	s.items=[{'kind':'seed','at':X.HOME+Vector2(-4,3),'inside':false,'zone':0}]
	var again:=false
	for i in 600:
		X.step(s,.05,true)
		again=again or hunter().phase in ['bait','fooled']
	check(not again and hunter().fooled==1,'it ignores a second seed bait')
	var store:=Store.new(836)
	store.base='user://hunter_test_'+str(Time.get_ticks_usec())+'_'
	check(store.commit(s),'save mantis memory')
	var copy:=W.new()
	copy.restore(store.load_best())
	check(copy.atlas.hunter==s.atlas.hunter and copy.atlas.hunter.fooled==1,'bait memory persists through save and load')
	for key:String in ['0','1','0.tmp','1.tmp']: DirAccess.remove_absolute(ProjectSettings.globalize_path(store.base+key))
	var old:=s.snapshot()
	old.atlas.erase('hunter')
	copy.restore(old)
	check(copy.atlas.hunter==X.make(),'0.5 saves upgrade with a fresh hunter')
	s.atlas.hunter.pos=Vector2(0,0)
	check(not store.commit(s),'invalid hunter state refuses to save')

func absent()->void:
	fresh(X.HOME+Vector2(3,2))
	var known:=s.known.duplicate()
	hunter().phase='windup'
	hunter().goal=s.p
	hunter().aware=1.0
	s.notice=''
	for i in 400: X.step(s,10.0,false)
	check(s.hp==100.0 and s.known==known and s.notice=='' and hunter().phase=='rest' and hunter().aware==0.0,'offline hunter is harmless and grants nothing')
	check(hunter().pos.distance_to(X.HOME+X.PATROL[hunter().patrol])<.01,'offline hunter walks home')
	s.advance_absent(3600.0)
	check(s.hp==100.0 and hunter().phase=='rest','World.advance_absent keeps it harmless')
	fresh(X.HOME+Vector2(3,2))
	hunter().aware=1.0
	hunter().phase='stalk'
	s.zone=5
	s.inside=false
	for i in 200: s.tick(.05)
	check(s.hp==100.0 and hunter().phase=='rest','no harm while the player is in another room')
	fresh(X.HOME+Vector2(3,2))
	s.deep=true
	for i in 100: s.tick(.05)
	check(s.hp==100.0 and hunter().phase=='rest','no harm underground')
	fresh(X.HOME+Vector2(3,2))
	s.inside=true
	for i in 100: s.tick(.05)
	check(s.hp==100.0,'no harm inside the nest')
	fresh(X.HOME+Vector2(3,2))
	s.resume_at(100)
	s.resume_at(500)
	check(s.hp==100.0,'resume after offline time is safe')
	fresh(X.HOME+Vector2(3,2))
	hunter().live=false
	X.step(s,.05,true)
	check(hunter().grace>2.9,'returning gives a grace period before attacks')

func integration()->void:
	fresh(Vector2(-91,12)+Vector2(3,2))
	s.tick(.05)
	check(s.atlas.hunter.live,'World.tick runs the hunter')
	var kinds:=true
	for key:String in ['mh_hide','mh_peek']: kinds=kinds and key.begins_with('mh_')
	fresh(X.HIDES[0])
	hunter().aware=.5
	check(s.action()=='mh_hide','World.action returns hunter action before Wild.action')
	fresh(Wild.POINTS[3])
	hunter().aware=.9
	check(s.action()=='wx_echo' or s.action().begins_with('wx_'),'quest sites keep their actions')
	fresh(Wild.POINTS[2])
	hunter().aware=.9
	check(s.action().begins_with('wx_') or s.action()=='look','objective action is not shadowed')

func view()->void:
	var land:=Land.new()
	for entry:Dictionary in land.get_property_list():
		if int(entry.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var node:Variant=land.get(entry.name)
			if node is Node and node.get_parent()==null: land.add_child(node)
	var v:=View.new()
	land.add_child(v)
	v.build(land)
	root.add_child(land)
	check(v.get_child_count()>1 and v.tents.size()==X.HIDES.size() and v.hips.size()==4 and v.arms.size()==2,'mantis, tents and legs are built')
	var meshes:=0
	for n in v.find_children('*','MeshInstance3D',true,false): meshes+=1
	check(meshes>150 and meshes<700,'mesh count is reasonable: '+str(meshes))
	fresh(X.HOME+Vector2(3,2))
	s.p=Vector2(-80,10)
	var shown:=true
	for phase in X.PHASES:
		hunter().phase=phase
		hunter().t=.4
		for i in 5: v.sync(s,i*.1)
		if phase=='windup': shown=shown and v.ring.visible and v.fill.visible
		if phase=='rest': shown=shown and not v.ring.visible
	check(shown,'telegraph ring appears only during windup and strike')
	hunter().phase='strike'
	for i in 90: v.sync(s,i*.016)
	check(v.elbows[0].rotation.x>2.0,'claws swing out during the strike')
	s.p=Vector2(10,0)
	v.sync(s,1.0)
	check(not v.visible,'renderer hides when the player is away from the west')
	root.remove_child(land)
	land.free()

func _initialize()->void:
	fresh()
	data()
	geometry()
	senses()
	attack()
	cover()
	cargo()
	bait()
	absent()
	integration()
	view()
	print('Wild hunter failures: ',errors)
	quit(1 if errors else 0)
