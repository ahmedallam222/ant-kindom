extends SceneTree
const W=preload('res://src/World.gd')
const Store=preload('res://src/Save.gd')
const T=preload('res://src/TeamCarry.gd')
const DT:=1.0/20.0
var errors:=0

func check(ok:bool,label:String)->void:
	print(('PASS' if ok else 'FAIL')+' | '+label)
	if not ok: errors+=1

## These suites measure a mechanic, not the pantry. The hunger clock is parked so a ration eaten
## mid-test cannot be mistaken for the mechanic moving stock; hunger has its own suite.
func parked() -> W:
	var s := W.new()
	s.no_eat = true
	s.no_thief = true
	return s

func fresh(cool:float=1000000.0)->W:
	var s:=parked()
	s.inside=false
	s.overcast=0
	s.p=Vector2(0,15)
	s.remaining=0
	s.atlas.team.cool=cool
	s.tick(DT)
	for w:Dictionary in s.workers: w.delay=0.0
	return s

func run(s:W,secs:float,input:Vector2=Vector2.ZERO)->void:
	for i in int(secs/DT): s.tick(DT,input)

func walk_to(s:W,target:Vector2,limit:float=40.0)->bool:
	var t:=0.0
	while s.p.distance_to(target)>0.8 and t<limit:
		s.tick(DT,s.p.direction_to(target))
		t+=DT
	return s.p.distance_to(target)<=0.8

func team(s:W)->Dictionary:
	return s.atlas.team

func place(s:W,ids:Array,near:Vector2)->void:
	for k in ids.size(): s.workers[ids[k]].at=near+Vector2(0.7*k,0.5)

func until(s:W,stage:String,limit:float,follow:bool=false)->bool:
	var t:=0.0
	while str(team(s).stage)!=stage and t<limit:
		var inp:=Vector2.ZERO
		if follow and s.p.distance_to(team(s).pos)>3.0: inp=s.p.direction_to(team(s).pos+Vector2(2,0))
		s.tick(DT,inp)
		t+=DT
	return str(team(s).stage)==stage

func haul_world()->W:
	var s:=fresh()
	place(s,[0,1],T.START+Vector2(2,1))
	s.p=T.START+Vector2(1.5,0.5)
	s.tick(DT)
	s.interact()
	until(s,'hauling',30.0)
	return s

func _initialize()->void:
	var ws:Array=parked().workers
	var good:Dictionary=T.make()
	check(good.pos==T.START and good.stage=='idle' and good.members.is_empty() and T.valid(good,ws),'make is a valid idle berry at (-47,13)')
	check(parked().atlas.team==good and W.A.Team==T,'Atlas.make carries the team state')
	var bad_cases:Dictionary={}
	var c:Dictionary=T.make(); c.stage='flying'; bad_cases['stage']=c
	c=T.make(); c.stage='hauling'; c.members=[0,0]; c.lag=[0.0,0.0]; c.ph=[0,0]; c.wait=[0.0,0.0]; bad_cases['duplicate member']=c
	c=T.make(); c.stage='calling'; c.members=[0]; c.lag=[0.0]; c.ph=[0]; c.wait=[0.0]; bad_cases['one carrier']=c
	c=T.make(); c.stage='hauling'; c.members=[0,99]; c.lag=[0.0,0.0]; c.ph=[0,0]; c.wait=[0.0,0.0]; bad_cases['unknown worker']=c
	c=T.make(); c.pos=Vector2(NAN,0); bad_cases['nan pos']=c
	c=T.make(); c.stage='done'; bad_cases['done without pay']=c
	c=T.make(); c.paid=3; bad_cases['pay before done']=c
	c=T.make(); c.erase('trip'); bad_cases['missing key']=c
	c=T.make(); c.members=[1,2,3]; c.lag=[0.0,0.0,0.0]; c.ph=[0,0,0]; c.wait=[0.0,0.0,0.0]; bad_cases['three patrols']=c
	var rejected:=true
	for k:String in bad_cases:
		if T.valid(bad_cases[k],ws): rejected=false; print('  accepted bad case: '+k)
	check(rejected,'valid rejects malformed team states')
	var laden:=parked().workers
	laden[0].load=true
	c=T.make(); c.stage='hauling'; c.members=[0,1]; c.lag=[0.0,0.0]; c.ph=[0,0]; c.wait=[0.0,0.0]
	check(not T.valid(c,laden),'valid rejects a carrier holding private cargo')

	# patrol: workers find the berry by themselves; the player never chases them and learns nothing remotely
	var s:=parked()
	s.inside=false; s.overcast=0; s.p=Vector2(0,15); s.remaining=0
	var close:=999.0
	var stocks:=s.stocks
	var max_members:=0
	for i in 6000:
		s.tick(DT)
		max_members=maxi(max_members,team(s).members.size())
		for w:Dictionary in s.workers: close=minf(close,(w.at as Vector2).distance_to(T.START))
	var told:=false
	for w:Dictionary in s.workers:
		if (w.mem as Dictionary).has('berry') and (w.mem['berry'] as Dictionary).at==T.START: told=true
	check(close<4.5 and told,'idle scouts patrol to the berry on their own and remember it (min dist %.1f)'%close)
	check(max_members<=2 and team(s).trip>=1 and team(s).stage=='idle','patrol is limited to two scouts and they come back to the nest')
	check(not s.known.has('tc_found') and s.stocks==stocks and not team(s).found,'no discovery or payout while the player stays away')
	for i in 2400: s.advance_absent(0.5)
	check(not s.known.has('tc_found') and s.stocks==stocks and team(s).stage=='idle' and T.valid(team(s),s.workers),'absence keeps patrolling without free discovery or payout')
	var sane_pos:=true
	for w:Dictionary in s.workers: if not (w.at as Vector2).is_finite() or (w.at as Vector2).x<-155.0: sane_pos=false
	check(sane_pos,'patrols stay inside the expanded west')

	# end to end, calling at the berry, player walks the whole way
	s=parked()
	s.inside=false; s.overcast=0; s.p=Vector2(0,15); s.remaining=0
	var base:=s.stocks
	var waited:=0.0
	while waited<400.0:
		s.tick(DT); waited+=DT
		if team(s).members.size()==2 and s.workers[team(s).members[0]].at.distance_to(T.START)<5.0 and s.workers[team(s).members[1]].at.distance_to(T.START)<5.0: break
	check(team(s).members.size()==2,'two patrol scouts are in the field')
	check(walk_to(s,T.START+Vector2(1.5,0.5),60.0),'player walks to the berry through the new west')
	check(s.known.has('tc_found') and team(s).found and s.action()=='tc_call','berry is found live and offers a call')
	var ids:Array=T.answer(s,team(s))
	var tries:=0
	while ids.size()<2 and tries<2400:
		s.tick(DT); tries+=1; ids=T.answer(s,team(s))
	check(ids.size()==2,'two real workers are within reach of the call')
	var before:Array=[s.workers[ids[0]].at,s.workers[ids[1]].at]
	s.interact()
	check(team(s).stage=='calling' and team(s).members.size()==2 and team(s).members[0]!=team(s).members[1],'call recruits exactly two distinct workers')
	check(s.cargo=='' and s.stocks==base,'recruiting touches no inventory or stock')
	check(team(s).lag[0]!=team(s).lag[1],'the two workers react at different speeds')
	var crew_before:=s.workers.size()
	s.interact()
	check(team(s).members.size()==2 and s.workers.size()==crew_before,'a second interact does not recruit again')
	s.tick(DT)
	var moved:=true
	for k in 2: if (s.workers[team(s).members[k]].at as Vector2).distance_to(before[k])>speed_cap(team(s).members[k])+0.001: moved=false
	check(moved,'workers walk, never teleport')
	check(until(s,'hauling',40.0),'workers meet at the berry and lift it')
	var m:Array=team(s).members.duplicate()
	var mem_ok:=true
	for id:int in m: if not (s.workers[id].mem as Dictionary).has('berry'): mem_ok=false
	check(mem_ok,'each carrier carries her own memory of the berry')
	var last:float=team(s).pos.x
	var monotone:=true
	var near_ok:=true
	var guard:=0.0
	while team(s).stage!='done' and guard<200.0:
		var inp:=Vector2.ZERO
		if s.p.distance_to(team(s).pos)>3.0: inp=s.p.direction_to(team(s).pos+Vector2(2,0))
		s.tick(DT,inp); guard+=DT
		if team(s).pos.x<last-0.0001: monotone=false
		last=team(s).pos.x
		if team(s).stage=='hauling':
			for id:int in m: if (s.workers[id].at as Vector2).distance_to(team(s).pos)>2.2: near_ok=false
	check(monotone and near_ok,'the pair physically escorts the berry toward HOME')
	check(team(s).stage=='done' and s.stocks==base+T.REWARD and team(s).paid==T.REWARD,'berry arrives and pays once')
	check(team(s).members.is_empty() and s.known.has('tc_done'),'workers are released on arrival')
	var all_free:=true
	for id:int in m: if s.workers[id].load or s.workers[id].mission=='team': all_free=false
	check(all_free and s.cargo=='' and s.items.size()==8,'release made no inventory or world item')
	for i in 4: s.interact()
	run(s,30.0)
	# The rain crew may now recruit a former carrier. It must have exactly one owner.
	check(s.stocks==base+T.REWARD and team(s).paid==T.REWARD,'no second berry payout before the first garden delivery')
	for id:int in m:
		var role:String=s.workers[id].mission
		check(id not in team(s).members and (role in ['','scout','haul'] or (role=='eco' and W.A.Eco.owns(s,id))),'former carrier released or exclusively booked for garden '+str(id))
	check(s.action()!='tc_call' and not T.bite(s),'a delivered berry offers nothing further')

	# pause when the player leaves, layer change, absence, resume
	s=haul_world()
	check(team(s).stage=='hauling','test haul starts')
	var mid:Vector2=team(s).pos
	s.p=mid+Vector2(30,0)
	run(s,0.5)
	var hold:Vector2=team(s).pos
	check(team(s).stage=='paused',"team waits when the player is beyond sight")
	run(s,20.0)
	check(team(s).pos==hold and team(s).stage=='paused','paused berry does not creep')
	s.p=hold+Vector2(5,0)
	run(s,3.0)
	check(team(s).stage=='hauling' and team(s).pos.x>hold.x,'team resumes when the player comes back')
	hold=team(s).pos
	var known_n:int=s.known.size()
	var rest:int=s.stocks
	s.inside=true
	run(s,20.0)
	check(team(s).stage=='paused' and team(s).pos==hold,'entering the nest layer pauses the carry')
	for i in 1200: s.advance_absent(0.5)
	check(team(s).stage=='paused' and team(s).pos==hold and s.stocks==rest and s.known.size()==known_n,'absence moves nothing, pays nothing, finds nothing')
	s.inside=false
	s.p=hold+Vector2(4,0)
	run(s,3.0)
	check(team(s).stage=='hauling' and team(s).pos.x>hold.x,'return outdoors resumes after the absence')
	s.deep=true
	hold=team(s).pos
	run(s,5.0)
	check(team(s).pos==hold,'another layer (deep) also pauses it')
	s.deep=false
	s.zone=5
	run(s,2.0)
	check(team(s).pos==hold,'another room zone pauses too')
	s.zone=0
	s.p=hold+Vector2(4,0)

	# save/load mid-transport
	var store:=Store.new(910)
	store.base='user://team_'+str(Time.get_ticks_usec())+'_'
	run(s,4.0)
	check(store.commit(s),'save mid-transport')
	var snap:Dictionary=store.load_best()
	var back:=parked()
	back.restore(snap)
	check(back.snapshot()==s.snapshot() and T.valid(team(back),back.workers),'exact disk round trip of the carry')
	var pay_a:int=s.stocks
	for i in 3000:
		s.tick(DT,s.p.direction_to(team(s).pos+Vector2(2,0)) if s.p.distance_to(team(s).pos)>3.0 else Vector2.ZERO)
		back.tick(DT,back.p.direction_to(team(back).pos+Vector2(2,0)) if back.p.distance_to(team(back).pos)>3.0 else Vector2.ZERO)
	for world:W in [s,back]:
		check(team(world).stage=='done' and team(world).paid==T.REWARD,'one berry payout per timeline')
		var garden:Dictionary=world.atlas.eco
		check(garden.cycles==0 and garden.stock==0 and garden.taken==3 and garden['yield']==3,'dry garden contributes exactly three harvested pods')
		check(world.stocks==pay_a+T.REWARD+3,'exact balance: one berry plus three pods')
	check(s.snapshot()==back.snapshot(),'original and restored timelines match after garden recruitment')
	check(store.commit(back) and store.load_best().atlas.team.stage=='done','delivered state saves')
	var after:=parked()
	after.restore(store.load_best())
	var st:int=after.stocks
	run(after,10.0)
	after.interact()
	check(after.stocks==st and team(after).paid==T.REWARD and team(after).members.is_empty(),'loading a delivered berry cannot pay twice')
	var broken:W=haul_world()
	team(broken).members=[3,3]
	check(not store.commit(broken),'save rejects an impossible carry without overwriting the good slot')
	check(store.load_best().atlas.team.stage=='done','previous save is intact')

	# solo cut
	s=fresh()
	s.p=T.START+Vector2(1.5,0.5)
	base=s.stocks
	check(s.action()=='tc_call','berry offers call before cutting')
	s.chomp()
	check(team(s).stage=='cut' and s.stocks==base+T.CUT_REWARD and T.CUT_REWARD<T.REWARD and s.bite>0,'a bite cuts the berry solo for a smaller reward')
	run(s,1.0)
	s.chomp()
	run(s,40.0)
	s.interact()
	check(s.stocks==base+T.CUT_REWARD and team(s).members.is_empty() and s.action()!='tc_call','cut pays once and removes the claim')
	s.restore(s.snapshot())
	check(T.valid(team(s),s.workers) and team(s).stage=='cut','cut survives save/load')
	s=fresh()
	place(s,[0,1],T.START+Vector2(2,1))
	s.p=T.START+Vector2(1.5,0.5)
	s.interact()
	check(team(s).stage=='calling','called team on its way')
	s.p=T.START+Vector2(1.5,0.5)
	s.chomp()
	check(team(s).stage=='cut' and team(s).members.is_empty() and s.workers[0].mission!='team' and s.workers[1].mission!='team','cut before lift releases the called workers')
	s=haul_world()
	base=s.stocks
	s.p=team(s).pos+Vector2(1.0,0.5)
	s.chomp()
	check(team(s).stage=='hauling' and s.stocks==base and s.cargo=='' and s.notice=='tc_busy','biting a berry already being carried is consumed and harmless')

	# scent handoff at the nest, distance rules, no telepathy
	s=fresh()
	s.p=Vector2(0,17)
	check(s.action()!='tc_scent','no scent before the berry is known')
	team(s).found=true
	for k in s.workers.size(): s.workers[k].at=HOME_far(k)
	check(s.action()!='tc_scent','no handoff when no worker is at the door')
	for k in s.workers.size(): s.workers[k].at=W.HOME+Vector2(-1.0-k*0.4,0.3)
	check(s.action()=='tc_scent','scent handoff when two unladen workers touch the player at HOME')
	s.cargo='seed'
	check(s.action()!='tc_scent','laden player does not hand off')
	s.cargo=''
	var door:Array=[]
	for w:Dictionary in s.workers: door.append(w.at)
	s.interact()
	check(team(s).stage=='calling' and team(s).members.size()==2,'handoff recruits two')
	var mem2:Array=team(s).members.duplicate()
	var bad:=false
	for id:int in mem2:
		if (s.workers[id].at as Vector2).distance_to(door[id])>0.001: bad=true
	check(not bad,'workers start where they stood, not at the berry')
	run(s,5.0)
	check(s.workers[mem2[0]].at.distance_to(T.START)>30.0 and s.workers[mem2[0]].mission=='team','they travel on their own, individually')
	run(s,40.0)
	check(team(s).stage=='calling' and s.workers[mem2[0]].at.distance_to(T.START)<2.5,'they wait at the berry for the player (no free action)')
	s.p=T.START+Vector2(4,0)
	run(s,1.0)
	check(team(s).stage=='hauling','player arrival starts the carry')
	run(s,2.0)
	var wait_mid:Vector2=team(s).pos
	check(until(s,'done',200.0,true) and wait_mid.x<team(s).pos.x,'handoff team delivers too')
	check(s.stocks==12+T.REWARD,'single payment after handoff')

	# nobody near: no telepathy
	s=fresh()
	for k in s.workers.size(): s.workers[k].at=W.HOME+Vector2(-1.0-k*0.4,0.3)
	s.p=T.START+Vector2(1.5,0.5)
	s.interact()
	check(team(s).stage=='idle' and s.notice=='tc_none' and team(s).members.is_empty(),'call at the berry cannot summon workers from the nest')
	s.p=T.START+Vector2(3.4,0)
	check(s.action()!='tc_call','call needs to be at the berry')
	s.p=T.START+Vector2(1,0)
	s.workers[2].at=T.START+Vector2(6,0)
	s.interact()
	check(team(s).stage=='idle','one scout is not two')
	s.workers[3].at=T.START+Vector2(12,0)
	s.interact()
	check(team(s).stage=='idle','far scout does not answer')
	s.workers[3].at=T.START+Vector2(-5,1)
	s.workers[2].load=true
	s.interact()
	check(team(s).stage=='idle','laden worker does not answer')
	s.workers[2].load=false
	s.interact()
	check(team(s).stage=='calling' and team(s).members==[2,3] or team(s).members==[3,2],'two unladen nearby workers answer')

	# Brains integration
	s=haul_world()
	var mm:Array=team(s).members.duplicate()
	var mem_before:Array=[]
	for id:int in mm: mem_before.append((s.workers[id].mem as Dictionary).duplicate(true))
	var other:int=5
	var other_at:Vector2=s.workers[other].at
	for i in 30: W.Brains.step(s,DT)
	check(s.workers[mm[0]].mission=='team' and s.workers[mm[1]].mission=='team','Brains leaves carriers alone')
	check(s.workers[other].at!=other_at,'ordinary workers still run Brains')
	team(s).members=[mm[0],mm[1]]
	s.workers[mm[1]].mission=''
	s.tick(DT)
	check(team(s).stage=='idle' and team(s).members.is_empty(),'an inconsistent carry heals to an idle berry instead of crashing')

	for suffix:String in ['0','1','0.tmp','1.tmp']:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(store.base+suffix))
	print('TeamCarry failures: ',errors)
	quit(1 if errors else 0)

func speed_cap(id:int)->float:
	return T.speed(id)*DT*3.0

func HOME_far(k:int)->Vector2:
	return Vector2(-30.0-k,8.0)
