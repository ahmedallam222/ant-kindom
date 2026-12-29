extends SceneTree
# 07E: local worker economy (rain garden). Headless, logic + one small scene check. Run with an isolated XDG_DATA_HOME.
const W=preload('res://src/World.gd')
const E=preload('res://src/Eco.gd')
const B=preload('res://src/Brains.gd')
const Store=preload('res://src/Save.gd')
const HudScript=preload('res://src/Hud.gd')
const DT:=1.0/20.0
var failed:=0
var passed:=0

func check(ok:bool,label:String)->void:
	if ok: passed+=1
	else: failed+=1
	print(('PASS' if ok else 'FAIL')+' | '+label)

func world(milestone:bool=true)->W:
	var s:=W.new()
	s.skip_spider=true
	s.inside=false
	s.overcast=0
	s.p=Vector2(0,14.5)
	if milestone:
		s.atlas.team.stage='done'
		s.atlas.team.found=true
		s.atlas.team.paid=4
	s.tick(DT)
	for w:Dictionary in s.workers: w.delay=0.0
	return s

func eco(s:W)->Dictionary:
	return s.atlas.eco

func loads(s:W)->int:
	var n:=0
	for w:Dictionary in s.workers: n+=int(w.load)
	return n

func carried(s:W)->int:
	var n:=0
	for c:Dictionary in eco(s).crew: n+=int(c.got)
	return n

# one tick plus the invariants that must hold on every step
var bad:=""
var max_jump:=0.0
var crew_max:=0
var well_fed_peak:=0
func tick(s:W,input:Vector2=Vector2.ZERO)->void:
	var before:Array=s.workers.map(func(w:Dictionary)->Vector2: return w.at)
	s.tick(DT,input)
	var e:=eco(s)
	if e.stock+e.taken!=E.PER*(e.cycles+1) or e.stock<0 or e.stock>E.PER: bad="stock accounting"
	if not E.valid(e,s.workers,s.atlas.team): bad="valid() failed mid-run"
	var seen:Array=[]
	crew_max=maxi(crew_max,e.crew.size())
	if s.stocks==12 and not s.trail and e.stage=='open' and s.overcast==0: well_fed_peak=maxi(well_fed_peak,E.count_role(e,'forage'))
	for c:Dictionary in e.crew:
		var id:int=int(c.id)
		if seen.has(id): bad="duplicate crew"
		seen.append(id)
		if id in s.atlas.team.members: bad="crew is also team"
		var w:Dictionary=s.workers[id]
		if w.mission!='eco' or not B.reason(w).begins_with('eco_'): bad="crew mission/intent"
		if w.load!=c.got: bad="load flag != got"
	if carried(s)>e.taken-e['yield']: bad="carried more than taken"
	for i in s.workers.size():
		var d:float=(s.workers[i].at as Vector2).distance_to(before[i])
		if i in seen: max_jump=maxf(max_jump,d)

func run(s:W,secs:float,input:Vector2=Vector2.ZERO)->void:
	for i in int(secs/DT): tick(s,input)

func until(s:W,cond:Callable,limit:float)->bool:
	var t:=0.0
	while not cond.call() and t<limit:
		tick(s)
		t+=DT
	return cond.call()

func opened()->W:
	var s:=world()
	until(s,func()->bool: return eco(s).stage=='open' and eco(s).crew.is_empty(),150.0)
	return s

func write_save(slot:int,d:Dictionary,schema:int=3)->void:
	var bytes:=var_to_bytes({'schema':schema,'revision':1,'data':d})
	var ctx:=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	var f:=FileAccess.open('user://garden_%d_1'%slot,FileAccess.WRITE)
	f.store_buffer(ctx.finish())
	f.store_buffer(bytes)
	f.close()

func _initialize()->void:
	var only:=OS.get_environment('ONLY').split(',',false)
	for name:String in ['state','gating','discovery','forage','regrowth','danger','booking','player','allocation','away','saves','words','view']:
		if only.is_empty() or name in only: call('test_'+name)
	print('economy: %d passed, %d failed'%[passed,failed])
	quit(1 if failed>0 else 0)

func test_state()->void:
	var ws:=W.new().workers
	var team:Dictionary=W.new().atlas.team
	var good:=E.make()
	check(E.valid(good,ws,team) and W.new().atlas.eco==good and W.A.Eco==E,'make is valid and Atlas.make carries it')
	var cases:Dictionary={}
	var c:=E.make(); c.stage='ripe'; cases['stage']=c
	c=E.make(); c.stock=2; cases['stock without taken']=c
	c=E.make(); c.stock=9; c.taken=0; cases['over capacity']=c
	c=E.make(); c.growth=1.5; cases['growth']=c
	c=E.make(); c.cycles=7; c.stock=0; c.taken=E.PER*8; cases['cycles']=c
	c=E.make(); c['yield']=1; cases['yield above taken']=c
	c=E.make(); c.erase('trips'); cases['missing key']=c
	c=E.make(); c.growth=NAN; cases['nan']=c
	c=E.make(); c.crew=[{'id':0,'role':'forage','ph':0,'k':0,'via':false,'wait':0.0,'got':false},{'id':0,'role':'scout','ph':0,'k':0,'via':false,'wait':0.0,'got':false}]; cases['duplicate worker']=c
	c=E.make(); c.crew=[{'id':99,'role':'scout','ph':0,'k':0,'via':false,'wait':0.0,'got':false}]; cases['unknown worker']=c
	c=E.make(); c.crew=[{'id':1,'role':'dance','ph':0,'k':0,'via':false,'wait':0.0,'got':false}]; cases['role']=c
	c=E.make(); c.crew=[{'id':1,'role':'scout','ph':2,'k':0,'via':false,'wait':0.0,'got':true}]; cases['scout carrying']=c
	c=E.make(); c.crew=[{'id':1,'role':'forage','ph':2,'k':0,'via':false,'wait':0.0,'got':true}]; cases['carry without taking']=c
	c=E.make(); for i in 4: c.crew.append({'id':i,'role':'scout','ph':0,'k':0,'via':false,'wait':0.0,'got':false}); cases['crew too large']=c
	var rejected:=true
	for k:String in cases:
		if E.valid(cases[k],ws,team): rejected=false; print('  accepted bad case: '+k)
	check(rejected,'valid rejects malformed garden states')
	var tm:={'members':[1]}
	c=E.make(); c.crew=[{'id':1,'role':'scout','ph':0,'k':0,'via':false,'wait':0.0,'got':false}]
	check(not E.valid(c,ws,tm),'valid rejects a worker who is already a team member')
	c=E.make(); c.stock=0; c.taken=3; c.crew=[{'id':1,'role':'forage','ph':2,'k':0,'via':false,'wait':0.0,'got':true}]
	check(E.valid(c,ws,team),'a forager may carry a unit the garden really gave up')

func test_gating()->void:
	var s:=world(false)
	run(s,300.0,Vector2.ZERO)
	check(eco(s)==E.make(),'before the berry milestone the economy state never changes')
	var none:=true
	for i in s.workers.size(): if E.owns(s,i): none=false
	check(none,'before the milestone no worker is owned by the garden')
	s.p=E.SITE+Vector2(1,1)
	run(s,2.0)
	check(eco(s).stage=='hidden' and not s.known.has('ec_found'),'standing on the site before the milestone discovers nothing')
	check(E.action(s)=='' ,'no garden action before discovery')
	var cut:=world(false)
	cut.atlas.team.stage='cut'
	cut.atlas.team.paid=1
	cut.atlas.team.found=true
	check(E.eligible(cut) and not E.eligible(W.new()),'cutting the berry also counts as the milestone')
	var food:=world(false)
	var before:=food.stocks
	var rb2:int=food.eaten_and_stolen()
	run(food,120.0)
	check(food.stocks+(food.eaten_and_stolen()-rb2)==before and food.remaining==12,'early-game food is untouched (the only fall is the rations the colony ate)')

func test_discovery()->void:
	# far from the nest: nobody scouts on the player's behalf
	var far:=world()
	far.p=Vector2(-20,-10)
	run(far,200.0)
	check(eco(far).stage=='hidden' and eco(far).crew.is_empty() and eco(far).trips==0,'no scout is sent while the player is far from the nest')
	far.advance_absent(600.0)
	var k0:Array=far.known.duplicate()
	far.advance_absent(3600.0)
	check(eco(far).stage=='hidden' and eco(far).crew.is_empty() and eco(far).stock==E.PER and far.known==k0,'absence never discovers the garden or grants knowledge')
	# witnessed report
	var s:=world()
	var scout:=-1
	var closest:=99.0
	var t:=0.0
	while eco(s).stage!='open' and t<150.0:
		tick(s)
		t+=DT
		for c:Dictionary in eco(s).crew:
			if c.role=='scout':
				scout=int(c.id)
				closest=minf(closest,(s.workers[scout].at as Vector2).distance_to(E.SITE))
	check(eco(s).stage=='open' and s.known.has('ec_told') and not s.known.has('ec_found'),'a scout reporting at the nest door in front of the player opens the garden')
	check(scout>=0 and closest<1.0,'the scout really walked to the garden ('+str(snappedf(closest,0.01))+')')
	check(scout>=0 and E.knows(s.workers[scout]),'the scout carries the knowledge in her own memory')
	check(E.belief(s)==1,'the nest now believes the garden is ripe')
	check(bad=="",'invariants held during the scouting trip '+bad)
	# the player is away when she reports: the colony knows, the player does not
	var u:=world()
	until(u,func()->bool: return not eco(u).crew.is_empty(),30.0)
	u.p=Vector2(-25,-10)
	run(u,80.0)
	check(eco(u).stage=='hidden' and not u.known.has('ec_told') and E.belief(u)==1,'unwitnessed report: nest knows, player does not')
	check(not u.known.has('ec_found'),'no remote knowledge facts were awarded')
	# direct discovery is witnessed too
	var d:=world()
	d.p=E.SITE+Vector2(2,1)
	run(d,1.0)
	check(eco(d).stage=='open' and d.known.has('ec_found'),'walking up to the plant discovers it')
	# a player who comes back to the nest later still gets the report
	u.p=Vector2(0,14.5)
	check(until(u,func()->bool: return eco(u).stage=='open',200.0),'returning to the nest later gets a witnessed report')

func test_forage()->void:
	var plentiful:=world()
	well_fed_peak=0
	run(plentiful,50.0)
	check(well_fed_peak==1,'planning twice cannot bypass the one-forager limit with twelve rations')
	var s:=opened()
	var stocks0:int=s.stocks
	var r0:int=s.eaten_and_stolen()
	var at_start:int=eco(s).stock
	run(s,200.0)
	var e:=eco(s)
	check(at_start==E.PER and e.stock==0 and e.taken==E.PER and e['yield']==E.PER,'workers carried all three pods: stock '+str(e.stock)+' yield '+str(e['yield']))
	check(s.stocks+(s.eaten_and_stolen()-r0)==stocks0+E.PER,'rations rose by exactly the garden yield, once each')
	check(carried(s)==0 and loads(s)==0,'nobody keeps a phantom load')
	check(crew_max<=E.MAX_CREW,'crew never exceeds the cap ('+str(crew_max)+')')
	check(max_jump<=3.2*DT+0.0001,'crew move at walking speed ('+str(snappedf(max_jump,0.001))+')')
	check(bad=="",'invariants held while foraging '+bad)
	var after:int=s.stocks
	var r1:int=s.eaten_and_stolen()
	run(s,300.0)
	check(s.stocks+(s.eaten_and_stolen()-r1)==after and eco(s).stock==0,'a dry garden stays empty and nothing is invented')

func test_regrowth()->void:
	var s:=opened()
	run(s,200.0)
	check(eco(s).stock==0,'garden emptied')
	run(s,200.0)
	check(eco(s).cycles==0 and eco(s).growth==0.0,'no regrowth without rain')
	s.overcast=1
	run(s,12.0)
	check(eco(s).stock==0 and eco(s).growth>0.0 and eco(s).growth<1.0,'rain starts the regrowth gradually')
	run(s,30.0)
	check(eco(s).cycles==1,'rain refills the garden once')
	var tended:=false
	var s2:=opened()
	run(s2,200.0)
	s2.overcast=1
	var t:=0.0
	while eco(s2).cycles<1 and t<80.0:
		tick(s2)
		t+=DT
		for c:Dictionary in eco(s2).crew:
			if c.role=='tend' and int(c.ph)==1: tended=true
	check(tended,'a worker tends the bare garden in the rain')
	check(t<28.0,'tending speeds regrowth ('+str(snappedf(t,0.1))+' s vs 30 s)')
	# finite: exhaust every cycle through alternating weather
	var f:=opened()
	var base:int=f.stocks
	var rb:int=f.eaten_and_stolen()
	var guard:=0
	while guard<200 and not (eco(f).cycles==E.MAX_CYCLES and eco(f).stock==0 and eco(f).crew.is_empty()):
		f.overcast=1
		run(f,45.0)
		f.overcast=0
		run(f,80.0)
		guard+=1
	var e:=eco(f)
	check(e.cycles==E.MAX_CYCLES and e['yield']==E.PER*(E.MAX_CYCLES+1) and E.state(e)=='spent','garden is finite: '+str(e['yield'])+' rations over '+str(e.cycles)+' regrowths')
	check(f.stocks+(f.eaten_and_stolen()-rb)==base+e['yield'],'food gained equals worker yield exactly (no inflation)')
	var gained:int=f.stocks
	var rg:int=f.eaten_and_stolen()
	f.overcast=1
	run(f,150.0)
	f.overcast=0
	run(f,150.0)
	check(f.stocks+(f.eaten_and_stolen()-rg)==gained and eco(f).stock==0 and eco(f).growth==0.0,'a spent garden never bears again')
	check(bad=="",'invariants held over every cycle '+bad)

func test_danger()->void:
	var wet:=opened()
	wet.overcast=1
	# refill and watch every crew step near the pond while it is flooded
	var nearest:=99.0
	var vias:=0
	var tick_no:=0
	while tick_no<int(240.0/DT):
		if tick_no%int(90.0/DT)==0: wet.overcast=1
		tick(wet)
		tick_no+=1
		if not wet.depth()>0.2: continue
		for c:Dictionary in eco(wet).crew:
			nearest=minf(nearest,(wet.workers[int(c.id)].at as Vector2).distance_to(E.POOL))
			if c.via: vias+=1
	check(vias>0,'flood makes workers take the detour ('+str(vias)+' crew-steps)')
	check(nearest>2.85,'no worker entered the flooded pond ('+str(snappedf(nearest,0.01))+')')
	var dry:=opened()
	var dry_near:=99.0
	var dry_vias:=0
	for i in int(120.0/DT):
		tick(dry)
		for c:Dictionary in eco(dry).crew:
			dry_near=minf(dry_near,(dry.workers[int(c.id)].at as Vector2).distance_to(E.POOL))
			if c.via: dry_vias+=1
	check(dry_vias==0 and dry_near<2.5,'with no danger they take the short road across the dry pond ('+str(snappedf(dry_near,0.01))+')')
	# remembered danger (spider web) sends a worker the long way from the start
	var web:=opened()
	run(web,200.0)
	for w:Dictionary in web.workers: B.note(w,'web',web.spider,1.0,web.seconds)
	web.atlas.eco.stock=0
	web.atlas.eco.taken=E.PER
	web.atlas.eco.stock=0
	web.overcast=1
	web.atlas.eco.crew=[]
	var picked:=false
	var via_all:=true
	for i in int(120.0/DT):
		tick(web)
		for c:Dictionary in eco(web).crew:
			if c.role=='forage' or c.role=='tend' or c.role=='scout':
				picked=true
				if not c.via: via_all=false
	check(picked and via_all,'workers who remember danger start on the alternative path')
	check(bad=="",'invariants held in the danger runs '+bad)

func test_booking()->void:
	# nobody who belongs to another job is ever taken
	var s:=world()
	s.atlas.team.members=[0,1]
	s.atlas.team.stage='done'
	var e:=eco(s)
	check(not E.avail(s,e,0) and not E.avail(s,e,1) and E.avail(s,e,2),'team members are not available to the garden')
	s.workers[2].mission='haul'
	check(not E.avail(s,e,2),'hauling workers are not available')
	s.workers[2].mission=''
	s.workers[2].load=true
	check(not E.avail(s,e,2),'loaded workers are not available')
	s.workers[2].load=false
	s.workers[2].at=Vector2(-30,0)
	check(not E.avail(s,e,2),'workers far from the nest are not available')
	s.workers[2].at=E.HOME
	E.engage(s,e,2,'scout')
	check(B.owned(s,2) and not E.avail(s,e,2),'an engaged worker is owned and unavailable')
	var pos:Vector2=s.workers[2].at
	s.atlas.eco.cool=100.0
	B.step(s,DT)
	check(s.workers[2].at==pos and s.workers[2].mission=='eco','the sugar brain leaves a garden worker alone')
	# sugar path and garden at once: food is conserved, workers are never both
	var m:=W.new()
	m.skip_spider=true
	m.inside=false
	m.overcast=0
	m.trail=true
	m.p=Vector2(0,14.5)
	m.atlas.team.stage='done'; m.atlas.team.found=true; m.atlas.team.paid=4
	m.tick(DT)
	for w:Dictionary in m.workers: w.delay=0.0
	var both:=false
	var ok:=true
	for i in int(240.0/DT):
		tick(m)
		for c:Dictionary in eco(m).crew:
			var w:Dictionary=m.workers[int(c.id)]
			if w.mission=='haul': both=true
		if m.remaining+loads(m)+m.stocks+m.eaten_and_stolen()-eco(m)['yield']-carried(m)!=24: ok=false
	check(not both and ok,'sugar hauling and garden crews never share a worker and food is conserved')
	check(m.remaining<12 and eco(m)['yield']>=0,'the sugar route still works (remaining '+str(m.remaining)+')')
	check(bad=="",'invariants held in the booking runs '+bad)
	# a crew entry whose worker was taken elsewhere is dropped without harm
	var g:=opened()
	until(g,func()->bool: return not eco(g).crew.is_empty(),30.0)
	var id:int=int(eco(g).crew[0].id)
	g.workers[id].mission='haul'
	g.tick(DT)
	check(eco(g).crew.is_empty() and E.valid(eco(g),g.workers,g.atlas.team),'a conflicting crew entry is dissolved safely')

func test_player()->void:
	var s:=opened()
	s.atlas.eco.crew=[]
	s.p=E.SITE+Vector2(0.5,0.5)
	check(s.action()=='ec_pick','at a ripe plant the action is pick')
	s.interact()
	check(s.cargo=='crumb' and eco(s).stock==2 and eco(s).taken==1,'player picks one pod and the stock drops')
	check(s.action()=='drop','carrying: the usual drop action')
	s.cargo=''
	eco(s).stock=0
	eco(s).taken=E.PER
	check(s.action()=='ec_info','an empty plant gives information')
	s.interact()
	check(s.notice=='ec_info_growing','the info explains it needs rain')
	var h:=world()
	h.p=E.SITE
	check(h.action()!='ec_pick','a plant the player has not discovered cannot be picked')

func test_allocation()->void:
	var base:={'idle':9,'crew':0,'stocks':8,'free':3,'rain':false,'stage':'open','nest':1,'scouts':0,'tenders':0,'knowers':9,'state':'ripe','sc':0.0}
	var a:=E.allocate(base)
	check(a.forage==2 and a.scout==0 and a.tend==0,'mid stocks: two foragers')
	var hungry:=base.duplicate(); hungry.stocks=2
	check(E.allocate(hungry).forage==3,'hungry colony: more foragers')
	var rich:=base.duplicate(); rich.stocks=20
	check(E.allocate(rich).forage==1,'well-fed colony: one forager')
	var few:=base.duplicate(); few.idle=6
	check(E.allocate(few).forage==1,'a thin colony keeps '+str(E.MIN_FREE)+' workers free')
	few.idle=E.MIN_FREE
	check(E.allocate(few)=={'scout':0,'forage':0,'tend':0},'nobody is assigned when the colony is at its minimum')
	var some:=base.duplicate(); some.knowers=1
	check(E.allocate(some).forage==1,'only workers who know the garden are sent')
	var busy:=base.duplicate(); busy.crew=2
	check(E.allocate(busy).forage==1,'crew cap counts current crew')
	var empty:=base.duplicate(); empty.nest=0; empty.free=0; empty.state='growing'; empty.rain=true
	check(E.allocate(empty).tend==1 and E.allocate(empty).forage==0,'empty garden in rain: one tender')
	empty.tenders=1
	check(E.allocate(empty).tend==0,'only one tender at a time')
	var dry:=empty.duplicate(); dry.rain=false; dry.tenders=0
	check(E.allocate(dry).scout==1,'dry and unknown: a checking scout')
	dry.sc=20.0
	check(E.allocate(dry).scout==0,'scout checks are spaced')
	var hid:=base.duplicate(); hid.stage='hidden'; hid.nest=-1
	check(E.allocate(hid).scout==1 and E.allocate(hid).forage==0,'before the player knows: scouting only')
	var spent:=base.duplicate(); spent.state='spent'
	check(E.allocate(spent)=={'scout':0,'forage':0,'tend':0},'a spent garden needs nobody')

func test_away()->void:
	var s:=opened()
	var stocks0:int=s.stocks
	var r0:int=s.eaten_and_stolen()
	var known0:Array=s.known.duplicate()
	s.clock_base=0
	var t0:=Time.get_ticks_msec()
	s.resume_at(1000)
	s.resume_at(1000+8*3600)
	var ms:=Time.get_ticks_msec()-t0
	var e:=eco(s)
	check(e['yield']>0 and e['yield']<=E.PER*(E.MAX_CYCLES+1) and s.stocks<=stocks0+E.PER*(E.MAX_CYCLES+1),'8 h away: garden yield is bounded ('+str(e['yield'])+')')
	check(s.stocks+(s.eaten_and_stolen()-r0)-stocks0==e['yield'] and carried(s)==0 and loads(s)==0,'8 h away: rations equal yield plus what the colony ate, nothing stuck in a worker\'s arms')
	check(E.valid(e,s.workers,s.atlas.team) and s.known==known0,'8 h away: valid state and no knowledge granted')
	print('  8 h absence with garden took %d ms'%ms)
	check(ms<20000,'absence simulation stays fast')
	var one:=opened()
	var two:=opened()
	one.resume_at(500)
	two.resume_at(500)
	one.resume_at(500+7200)
	two.resume_at(500+3000)
	two.resume_at(500+5100)
	two.resume_at(500+7200)
	check(eco(one)==eco(two) and one.stocks==two.stocks,'one absence equals the same absence split in three')
	# idle crew do not starve anyone: nothing is ever subtracted
	var m:=opened()
	var start_stocks:int=m.stocks
	var lowest:int=start_stocks
	var r_m:int=m.eaten_and_stolen()
	for i in 40:
		m.advance_absent(30.0)
		lowest=mini(lowest,m.stocks)
	# Absence has no clock, so the only thing that may ever lower the pantry while away is nothing at
	# all: no ration is eaten offline, and no worker is charged for standing still.
	check(lowest>=start_stocks and m.eaten_and_stolen()==r_m,'no punishment while away: stocks never fell (from %d, lowest %d)'%[start_stocks,lowest])

func test_saves()->void:
	var s:=opened()
	until(s,func()->bool: return carried(s)>0,120.0)
	check(carried(s)>0,'reached a moment when a worker carries a pod')
	var store:=Store.new(7)
	check(store.commit(s),'save commits with a worker mid-trip')
	var data:=Store.new(7).load_best()
	check(not data.is_empty() and data.atlas.eco==eco(s),'saved state round-trips')
	var r:=W.new()
	r.restore(data)
	var yield0:int=eco(r)['yield']
	var stock_a:=s.stocks
	var stock_b:=r.stocks
	for i in int(60.0/DT):
		s.tick(DT)
		r.tick(DT)
	check(eco(r)==eco(s) and r.stocks==s.stocks and eco(r)['yield']==eco(s)['yield'],'continuing after load equals continuing without saving')
	check(eco(r)['yield']==yield0+1 or eco(r)['yield']>yield0,'the carried pod is delivered once after load')
	check(r.stocks-stock_b==s.stocks-stock_a and carried(r)==0,'rations after load match, no double payment')
	# older save without eco
	var old:=opened().snapshot()
	old.atlas.erase('eco')
	write_save(8,old)
	var loaded:=Store.new(8).load_best()
	check(not loaded.is_empty() and loaded.atlas.eco==E.make(),'a save from before 07E loads with a fresh garden')
	var o:=W.new()
	o.restore(loaded)
	o.tick(DT)
	check(E.valid(eco(o),o.workers,o.atlas.team),'and keeps a valid state after restore')
	# an old save that already passed the berry gets the offer too
	check(E.eligible(o),'old milestone saves are eligible')
	# corrupt garden rejected
	var broken:=opened().snapshot()
	broken.atlas.eco.stock=2
	write_save(9,broken)
	check(Store.new(9).load_best().is_empty(),'a save with inconsistent garden stock is rejected')
	broken=opened().snapshot()
	broken.atlas.eco.crew=[{'id':0,'role':'forage','ph':2,'k':0,'via':false,'wait':0.0,'got':true}]
	write_save(10,broken)
	check(Store.new(10).load_best().is_empty(),'a carried pod nobody took is rejected')
	var team_conflict:=world().snapshot()
	team_conflict.atlas.team.members=[3]
	team_conflict.atlas.eco.crew=[{'id':3,'role':'scout','ph':0,'k':0,'via':false,'wait':0.0,'got':false}]
	write_save(11,team_conflict)
	check(Store.new(11).load_best().is_empty(),'a worker booked by both team and garden is rejected')
	# crew pointing at a worker whose mission disagrees heals at runtime
	var d:=opened()
	until(d,func()->bool: return not d.atlas.eco.crew.is_empty(),30.0)
	var id:int=int(eco(d).crew[0].id)
	d.workers[id].mission=''
	d.tick(DT)
	check(eco(d).crew.is_empty() and d.workers[id].mission=='' ,'inconsistent crew heals without crashing')
	# language survives the round trip
	var ar:=opened()
	ar.lang='en'
	var en_back:=W.new()
	en_back.restore(ar.snapshot())
	check(en_back.lang=='en' and eco(en_back)==eco(ar),'English save keeps the garden')

func test_words()->void:
	var words:Dictionary=HudScript.words()
	var keys:Array=['ec_pick','ec_info','ec_found','ec_told','ec_picked','ec_info_claimed','ec_info_growing','ec_info_spent','ai_eco_scout','ai_eco_forage','ai_eco_tend','ai_eco_via','ai_eco_home']
	var ok:=true
	for k:String in keys:
		var pair:Variant=words.get(k)
		if not pair is Array or pair.size()!=2 or str(pair[0])=='' or str(pair[1])=='': ok=false; print('  missing '+k); continue
		var has_ar:=false
		for ch in str(pair[0]):
			if ch.unicode_at(0)>=0x600 and ch.unicode_at(0)<=0x6FF: has_ar=true
		var ascii:=true
		for ch in str(pair[1]):
			if ch.unicode_at(0)>0x24F: ascii=false
		if not has_ar or not ascii: ok=false; print('  bad language in '+k)
	check(ok,'every garden string exists in Arabic and English')
	var emitted:=true
	for role:String in E.ROLES:
		if not words.has('ai_eco_'+role): emitted=false
	check(emitted and words.has('ai_eco_via') and words.has('ai_eco_home'),'every crew intent has a label')
	var s:=world()
	var wk:Dictionary=s.workers[0]
	E.engage(s,eco(s),0,'forage')
	check(words.has('ai_'+B.reason(wk)),'the HUD label for a live crew intent exists ('+B.reason(wk)+')')

func test_view()->void:
	var land:=preload('res://src/Land.gd').new()
	root.add_child(land)
	land.build(8814)
	var v:=preload('res://src/EcoView.gd').new()
	land.field.add_child(v)
	v.build(land)
	var meshes:=0
	var stack:Array=[v]
	while not stack.is_empty():
		var n:Node=stack.pop_back()
		if n is MeshInstance3D: meshes+=1
		stack.append_array(n.get_children())
	check(meshes>20 and meshes<80,'garden plant is small and real ('+str(meshes)+' meshes)')
	var s:=world(false)
	s.p=E.SITE+Vector2(6,0)
	v.sync(s,0.0)
	check(not v.visible,'plant is hidden before the milestone')
	s=world()
	s.p=E.SITE+Vector2(6,0)
	v.sync(s,0.0)
	var shown:=0
	for p in v.pods: shown+=int(p.visible)
	check(v.visible and shown==E.PER and v.living.visible and not v.dead.visible,'ripe plant shows its three pods near the player')
	check(absf(v.position.x-E.SITE.x)<0.01 and absf(v.position.z-E.SITE.y)<0.01,'plant stands at the garden site')
	eco(s).stock=1
	eco(s).taken=E.PER*(1)+E.PER-1
	eco(s).cycles=1
	v.sync(s,1.0)
	shown=0
	for p in v.pods: shown+=int(p.visible)
	check(shown==1,'pods follow the stock')
	eco(s).stock=0
	eco(s).taken=E.PER*(1)+E.PER
	eco(s).growth=0.5
	v.sync(s,2.0)
	check(not v.pods[0].visible and v.living.scale.x<1.0 and v.living.scale.x>0.3,'a regrowing plant is small and podless')
	eco(s).cycles=E.MAX_CYCLES
	eco(s).taken=E.PER*(E.MAX_CYCLES+1)
	v.sync(s,3.0)
	check(v.dead.visible and not v.living.visible,'an exhausted plant looks dead')
	s.p=Vector2(-35,0)
	v.sync(s,4.0)
	check(not v.visible,'distant plant is not drawn')
