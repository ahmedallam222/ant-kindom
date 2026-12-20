extends SceneTree
const W=preload('res://src/World.gd')
const Y=preload('res://src/Yard.gd')
const Words=preload('res://src/YardWords.gd')
const Store=preload('res://src/Save.gd')
var passed:=0
var failed:=0
func expect(ok:bool,name:String) -> void:
	if ok: passed+=1
	else: failed+=1
	print(('PASS' if ok else 'FAIL')+' | '+name)
func fresh(q:Vector2=Y.SAFE) -> W:
	var s:=W.new()
	s.zone=5
	s.inside=false
	s.yard=Y.make()
	s.p=q
	return s
func tick(s:W,d:Vector2=Vector2.ZERO,live:bool=true,dt:float=1.0/60.0,speed:float=4.0) -> void:
	s.seconds+=dt
	s.injury=maxf(0.0,s.injury-dt)
	s.roll=maxf(0.0,s.roll-dt)
	s.ttl-=dt
	if live:
		s.velocity=d*speed
		s.p=Y.move_to(s,s.p+d*speed*dt)
	Y.step(s,dt,live)
func run(s:W,t:float,d:Vector2=Vector2.ZERO) -> void:
	for i in roundi(t*60): tick(s,d)
func sink(s:W) -> bool: return s.known.has('y_resin')
func clear(y:Dictionary,q:Vector2) -> bool: return Y.resolve(y,q).distance_to(q)<0.001
func _initialize() -> void:
	var s:=fresh()
	for n in 3:
		s.yard.cn=n
		var bad:=0
		for ex:Vector2 in [Y.EXIT_G,Y.EXIT_H,Y.EXIT_S]:
			for i in 48:
				for r in [0.0,1.2,2.8]:
					var pt:Vector2=ex+Vector2.from_angle(i*TAU/48.0)*r
					pt=Vector2(clampf(pt.x,-23,23),clampf(pt.y,-16,16))
					if not clear(s.yard,pt): bad+=1
		expect(bad==0,'exits clear within 2.8, can at node %d'%n)
	s=fresh(Vector2(-19,10))
	run(s,6,Vector2.RIGHT)
	expect(s.p.distance_to(Y.NODES[0])>2.5 and not s.yard.rides,'can is solid, walking into it slides')
	s=fresh(Y.GEAR+Vector2(0,1.4))
	s.yard.gt=1.0
	run(s,1.5,Vector2.UP)
	expect(s.p.y<-4.4,'A19 cross under gear at rest')
	expect(s.known.has('y_under'),'A19 under-gear fact')
	s=fresh(Y.GEAR+Vector2(0,1.4))
	s.yard.gt=9.0
	run(s,1.5,Vector2.UP)
	expect(s.p.y>-3.0,'turning gear blocks passage')
	s=fresh(Y.GEAR+Vector2(0.2,0))
	s.yard.gt=7.4
	run(s,0.4)
	expect(s.hp<100.0 and absf(s.p.y-Y.GEAR.y)>1.0,'gear turn crushes and flings player out')
	s=fresh(Y.TOOTH+Vector2(0.5,0))
	expect(Y.action(s)=='y_lift','tooth offers y_lift')
	Y.act(s,'y_lift')
	expect(s.yard.hatch and s.yard.helped and s.known.has('y_tooth'),'lift tooth opens hatch')
	s.p=Y.HATCH
	expect(Y.action(s)=='y_take','roach gift offered')
	Y.act(s,'y_take')
	expect(sink(s) and s.known.has('y_grease'),'resin from roach grease')
	s.p=Vector2(-13.1,-2.0)
	run(s,1.5,Vector2.UP)
	expect(s.p.y<-4.0,'hatch passage works')
	s=fresh(Y.LEVER)
	expect(Y.action(s)=='y_stall','lever offers y_stall')
	Y.act(s,'y_stall')
	run(s,10)
	expect(s.yard.gear=='jam' and s.yard.grudge and not s.yard.hatch and Y.route(s.yard)==Y.ALT,'sabotage: grudge, rerouted roaches, gear stopped')
	s.p=Y.TOOTH
	s.yard.tooth=false
	expect(Y.action(s)=='y_lift','repair offered after sabotage')
	Y.act(s,'y_lift')
	expect(not s.yard.grudge and s.yard.gear=='run' and not s.yard.helped and not sink(s),'repair resumes gear but gives no gift')
	s=fresh(Y.MK[0])
	expect(Y.action(s)=='y_watch','market observe')
	Y.act(s,'y_watch')
	expect(s.notice=='y_want_crumb' and s.known.has('y_watched'),'market demand revealed')
	s.cargo='crumb'
	expect(Y.action(s)=='y_trade','trade offered with cargo')
	Y.act(s,'y_trade')
	expect(sink(s) and s.cargo=='','A20 matching cargo buys resin')
	s=fresh(Y.MK[0])
	s.cargo='fungus'
	Y.act(s,'y_trade')
	expect(not sink(s) and s.notice=='y_more','mismatching cargo is half a price')
	s.cargo='crumb'
	Y.act(s,'y_trade')
	expect(sink(s),'second offer completes resin')
	s=fresh()
	var n:=0
	for i in 3:
		s.p=Y.FIB[i]
		if Y.action(s)=='y_pluck':
			Y.act(s,'y_pluck')
			n+=1
	expect(n==3 and s.yard.fibers==3,'pluck fibers at three snags without cargo')
	s.p=Y.MK[0]
	expect(Y.action(s)=='y_trade','fibers trade offered')
	Y.act(s,'y_trade')
	expect(sink(s) and s.yard.fibers==0,'resin from fibers with no cargo')
	s.p=Y.FIB[0]
	run(s,0.1)
	expect(Y.action(s)=='','plucked snag empty, regrows later')
	run(s,80)
	expect(Y.action(s)=='y_pluck','snag regrows')
	s=fresh(Y.MK[0])
	s.yard.tt=17.9
	var got:=false
	for i in 3000:
		var dir:Vector2=Vector2.ZERO
		var gap:float=s.p.distance_to(s.yard.tr)
		if s.yard.ts in ['go','back'] and gap>2.0: dir=s.p.direction_to(s.yard.tr)
		elif s.yard.ts=='dip' and s.p.distance_to(Y.RS+Vector2(-2.0,0))>0.3: dir=s.p.direction_to(Y.RS+Vector2(-2.0,0))
		tick(s,dir,true,1.0/60.0,4.3)
		if s.p.distance_to(Y.RS)<2.2 and Y.action(s)=='y_taste':
			Y.act(s,'y_taste')
			got=true
			break
	expect(got and s.known.has('y_tail') and sink(s),'A20 tailing the trader to the resin source gives resin')
	s=fresh(Y.RS+Vector2(-2,0))
	expect(Y.action(s)=='y_taste','source can be found alone')
	Y.act(s,'y_taste')
	expect(s.known.has('y_source') and not sink(s) and Y.action(s)=='','alone: source known, no permit yet')
	s.yard.mk=0
	s.seconds=82.0
	for i in 60*30: tick(s,Vector2.ZERO,false)
	expect(s.yard.mk==1 and s.yard.flood>0.5,'flood moves market to dry site (away)')
	s.p=Y.MK[0]
	s.known=[]
	expect(Y.action(s)=='y_read','stale report at old site')
	s=fresh(Vector2(-15,12.9))
	s.yard.ct=99.99
	run(s,0.3)
	var warn:Vector2=Y.thread_foot(s.yard)
	s.p=warn
	expect(Y.action(s)=='y_warn','thread offers warning')
	Y.act(s,'y_warn')
	expect(s.yard.res=='fled' and s.known.has('y_can_warn'),'A17 warn residents')
	run(s,7.5)
	expect(s.yard.cs=='lift' and s.yard.res=='fled','empty can lifts after warning')
	run(s,10.2)
	expect(s.yard.cn==1 and s.yard.cs=='idle' and s.yard.moves==1,'can set at second node')
	run(s,13)
	expect(s.yard.res=='home','residents return')
	s=fresh(Y.mouth(Y.make()))
	s.yard.ct=99.9
	expect(Y.action(s)=='y_enter','enter can')
	Y.act(s,'y_enter')
	run(s,0.3)
	expect(Y.action(s)=='y_grip','grip offered while shaking' )
	Y.act(s,'y_grip')
	run(s,8)
	expect(s.yard.cs=='lift' and s.hp==100.0 and s.p.distance_to(Y.can_pos(s.yard))<1.0,'gripped rider keeps health and travels')
	var pos:Vector2=s.p
	run(s,4)
	expect(s.p.distance_to(pos)>2.0,'rider moves with can')
	var f:=Store.new(977)
	f.base='user://yard_test_'+str(Time.get_ticks_usec())+'_'
	expect(f.commit(s),'save mid-lift')
	var other:=W.new()
	other.restore(f.load_best())
	run(s,8)
	run(other,8)
	expect(other.snapshot()==s.snapshot() and s.yard.cn==1,'save roundtrip mid-lift identical after landing')
	expect(Y.action(s)=='y_leave' and s.yard.rides,'exit remains after landing')
	Y.act(s,'y_leave')
	expect(not s.yard.rides and not clear(s.yard,Y.can_pos(s.yard)),'leave can onto ground outside it')
	for slot in ['0','1']: DirAccess.remove_absolute(ProjectSettings.globalize_path(f.base+slot))
	s=fresh(Y.mouth(Y.make()))
	s.yard.ct=99.9
	Y.act(s,'y_enter')
	run(s,10)
	expect(s.hp<100.0 and s.known.has('y_can_ride')==false,'ungripped rider jolted')
	run(s,10)
	expect(s.known.has('y_can_ride'),'ride fact after arrival')
	s=fresh(Y.mouth(Y.make())+Vector2(5,0))
	s.yard.cs='lift'
	s.yard.ck=0.995
	s.yard.cn=0
	s.p=Y.NODES[1]+Vector2(0.4,0.1)
	run(s,0.3)
	expect(s.hp<100.0 and s.p.distance_to(Y.NODES[1])>2.5,'can landing squashes bystander and flings')
	s=fresh(Y.NODES[0]+Vector2(0,5))
	s.yard.ct=99.9
	run(s,10)
	expect(s.yard.res=='carried' or s.yard.res=='dazed','unwarned residents are carried')
	run(s,10)
	run(s,26)
	expect(s.yard.res=='home' and s.known.has('y_can_moved'),'survivors recover and fact recorded')
	s=fresh(Y.glint(10.0,2))
	s.seconds=10.0
	run(s,2.5)
	expect(s.hp<100.0 and s.known.has('y_hot'),'A18 hot light burns')
	s=fresh(Y.glint(10.0,0))
	s.seconds=10.0
	s.yard.cover=0
	run(s,2.5)
	expect(s.hp==100.0,'shade cover cools spot 0')
	s.yard.cover=1
	s.p=Y.glint(s.seconds,0)
	run(s,2.5)
	expect(s.hp<100.0,'moving cover heats the other lane')
	s=fresh(Y.glint(160.0,2))
	s.seconds=160.0
	run(s,3)
	expect(s.hp==100.0,'night extinguishes hot spots')
	s=fresh(Y.glint(10.0,2))
	s.seconds=10.0
	s.hp=4.0
	s.cargo='seed'
	s.yard.heat=0.98
	run(s,0.5)
	expect(s.hp==100.0 and s.p==Y.SAFE and s.cargo=='','faint: drop cargo, safe spawn, hp 100')
	s=fresh(Y.fly_shadow(5.0))
	s.seconds=5.0
	for i in 60*6:
		var target:Vector2=Y.fly_shadow(s.seconds)
		tick(s,s.p.direction_to(target) if s.p.distance_to(target)>0.5 else Vector2.ZERO)
	expect(s.known.has('y_sun'),'A18 follow fly shadow reveals sun')
	s=fresh(Y.PAPER+Vector2(0,1))
	expect(Y.action(s)=='y_cut' and not clear(s.yard,Vector2(13.1,-6.5)),'paper barrier solid')
	Y.act(s,'y_cut')
	expect(clear(s.yard,Vector2(13.1,-6.5)) and s.known.has('y_papercut'),'cut opens corridor')
	s=fresh(Y.COVER)
	expect(Y.action(s)=='y_cover','cover post')
	s=fresh(Vector2(20,-9.3))
	run(s,3,Vector2.LEFT)
	expect(s.p.x<15.5,'east doorway reaches glass core without cutting')
	s=fresh(Vector2(0,0))
	s.hp=77.0
	var before:Dictionary=s.yard.duplicate(true)
	for i in 200: tick(s,Vector2.ZERO,false,5.0)
	expect(s.p==Vector2.ZERO and s.hp==77.0 and s.known.is_empty(),'away: no facts, hurt or movement')
	expect(s.yard.moves>=3 and s.yard.t>900.0 and before!=s.yard,'away: yard keeps living')
	s=fresh()
	s.yard.rides=true
	tick(s,Vector2.ZERO,false)
	expect(not s.yard.rides,'away drops stale rider flag')
	var grid:={}
	var q:=Vector2.ZERO
	var queue:=[Y.SAFE]
	grid[Vector2i(roundi(Y.SAFE.x*2),roundi(Y.SAFE.y*2))]=true
	s=fresh()
	while not queue.is_empty():
		var c:Vector2=queue.pop_back()
		for d in [Vector2(0.5,0),Vector2(-0.5,0),Vector2(0,0.5),Vector2(0,-0.5)]:
			var nq:Vector2=c+d
			var key:=Vector2i(roundi(nq.x*2),roundi(nq.y*2))
			if grid.has(key) or absf(nq.x)>23 or absf(nq.y)>16 or not clear(s.yard,nq): continue
			grid[key]=true
			queue.append(nq)
	var reach:=true
	for target:Vector2 in [Y.EXIT_H,Y.EXIT_S,Y.MK[0]+Vector2(0,1.6),Y.MK[1]+Vector2(0,1.6),Y.RS+Vector2(-2,0),Y.TOOTH,Y.LEVER,Y.HATCH,Y.COVER,Y.PAPER+Vector2(0,0.7),Vector2(15,-9.3),Y.FIB[0],Y.FIB[1],Y.FIB[2],Y.mouth(s.yard),Y.thread_foot(s.yard),Y.SPOTS.y_clock]:
		if not grid.has(Vector2i(roundi(target.x*2),roundi(target.y*2))): reach=false; print('unreachable ',target)
	expect(reach,'every interaction point reachable on foot')
	var src:=FileAccess.get_file_as_string('res://src/Yard.gd')
	var rx:=RegEx.new()
	rx.compile("'(y_[a-z_]+)'")
	var miss:=[]
	for m in rx.search_all(src):
		var key:String=m.get_string(1)
		if not Words.TXT.has(key) and not key.begins_with('y_want_'): miss.append(key)
	for d in Y.DEMAND: if not Words.TXT.has('y_want_'+d): miss.append(d)
	expect(miss.is_empty(),'all text keys exist '+str(miss))
	var longest:=0
	for key:String in Words.TXT:
		if not key.begins_with('y_'): longest=99
		if key.length()<9 and key in ['y_enter','y_leave','y_grip','y_warn','y_cut','y_cover','y_lift','y_stall','y_take','y_pluck','y_watch','y_trade','y_taste','y_read']:
			for l in 2: longest=maxi(longest,Words.TXT[key][l].length())
	expect(longest<=7,'labels fit 7 chars and keys prefixed (%d)'%longest)
	print('TOTAL passed=%d failed=%d'%[passed,failed])
	quit(1 if failed>0 else 0)
