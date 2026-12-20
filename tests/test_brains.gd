extends SceneTree
const W=preload('res://src/World.gd')
const B=preload('res://src/Brains.gd')
const Save=preload('res://src/Save.gd')
var failed:int=0
var passed:int=0
func check(value:bool,test:String) -> void:
	if value:
		passed+=1
		print('PASS | ',test)
	else:
		failed+=1
		print('FAIL | ',test)
func loads(s:W) -> int:
	var n:int=0
	for w:Dictionary in s.workers: n+=int(w.load)
	return n
func sound(s:W) -> bool:
	return s.remaining>=0 and s.remaining+loads(s)+s.stocks==24 and s.items.size()==8 and s.items.filter(func(o:Dictionary)->bool: return o.get('deep',false) and o.kind=='seed').size()==4
func mem(s:W,key:String) -> int:
	var n:int=0
	for w:Dictionary in s.workers: n+=int((w.mem as Dictionary).has(key))
	return n
func fresh(trail:bool=false) -> W:
	var s:=W.new()
	s.trail=trail
	s.skip_spider=true
	return s
# runs t seconds; collects reason keys, checks conservation, learning-before-loading and step size
func run(s:W,t:float,seen:Dictionary={}) -> Dictionary:
	var r:Dictionary={'sound':true,'early':false,'jump':false,'near':99.0,'high':0}
	for _i in roundi(t*60):
		var before:Array=[]
		for w:Dictionary in s.workers: before.append([w.at,B.sugar(w) if w.has('mem') else false,w.load])
		s.tick(1.0/60)
		for i in s.workers.size():
			var w:Dictionary=s.workers[i]
			seen[B.reason(w)]=true
			if w.load and not before[i][2] and not before[i][1]: r.early=true
			if w.load and int(w.nv)==0: r.early=true
			if (w.at as Vector2).distance_to(before[i][0])>3.2/60+0.0001: r.jump=true
			r.near=minf(r.near,(w.at as Vector2).distance_to(s.spider))
			if w.via and w.mission=='haul': r.high+=1
		if not sound(s): r.sound=false
	return r
func place(w:Dictionary,at:Vector2) -> void:
	w.at=at
	w.delay=0.0
	w.mission='scout'
	w.goal=0
func _initialize() -> void:
	# routes: no steep root slopes on either route, low route clear of idle spider and pool footprint
	for high in [false,true]:
		var pts:Array=B.route(high)
		var steep:bool=false
		var clear:float=99.0
		var wet:float=99.0
		for i in pts.size()-1:
			var a:Vector2=pts[i]
			var b:Vector2=pts[i+1]
			for n in 201:
				var q0:Vector2=a.lerp(b,n/201.0)
				var q1:Vector2=a.lerp(b,(n+1)/201.0)
				if absf(W.height(q1)-W.height(q0))>q0.distance_to(q1)*1.04: steep=true
				clear=minf(clear,q0.distance_to(Vector2(2,-2.6)))
				wet=minf(wet,q0.distance_to(W.POOL)-2.9)
		check(not steep,'R1 route high='+str(high)+' has no steep slope')
		if not high: check(clear>3.9 and wet>0.3,'R1 low route clear of idle spider and flood footprint')
	# no report: scouting only, nothing taken, nobody near the lid
	var s:=fresh()
	var seen:Dictionary={}
	var r:=run(s,60,seen)
	var far:float=0.0
	for w:Dictionary in s.workers: far=maxf(far,(w.at as Vector2).distance_to(W.HOME))
	check(s.remaining==12 and loads(s)==0 and far<16 and mem(s,'sugar')==0,'K1 no report: scouts stay near, nothing taken')
	check(seen.has('scout') and seen.has('seek_report') and not r.jump,'K1 scout reasons visible, no teleporting')
	# report transmission through nest only
	s=fresh(true)
	seen={}
	r=run(s,100,seen)
	check(not r.early and s.stocks>12 and r.sound and not r.jump,'K2 haul only after learning at nest, inventory conserved')
	check(seen.has('to_sugar') and seen.has('haul') and int(s.intel.stats.visits)>0,'K2 haul reasons and nest visits')
	# blocked scent: nest teaches nothing; unblock teaches
	s=fresh(true)
	s.block_scent=true
	r=run(s,45)
	check(s.remaining==12 and mem(s,'sugar')==0,'K3 block_scent blocks nest learning')
	s.block_scent=false
	run(s,60)
	check(s.remaining<12 or s.stocks>12,'K3 learning resumes when unblocked')
	# close proximity exchange, only when close
	s=fresh()
	var ws:Array=s.workers
	for w:Dictionary in ws: B.ensure(w,ws.find(w))
	place(ws[0],Vector2(3,10))
	place(ws[1],Vector2(3.5,10))
	place(ws[2],Vector2(-5,13))
	ws[0].mem['sugar']={'v':1.0,'t':1.0,'at':B.GOAL,'src':-2}
	s.tick(1.0/60)
	check(B.sugar(ws[1]) and not B.sugar(ws[2]),'X1 rumor passes to a close worker, not a distant one')
	# negative correction supersedes stale rumor on contact only
	ws[0].mem['sugar']={'v':1.0,'t':1.0,'at':B.GOAL,'src':-2}
	ws[1].mem['sugar']={'v':0.0,'t':9.0,'at':B.GOAL,'src':1}
	ws[2].mem['sugar']={'v':1.0,'t':1.0,'at':B.GOAL,'src':-2}
	ws[0].talk=0.0
	ws[1].talk=0.0
	place(ws[0],Vector2(3,10))
	place(ws[1],Vector2(3.5,10))
	place(ws[2],Vector2(-5,13))
	s.tick(1.0/60)
	check(not B.sugar(ws[0]) and B.sugar(ws[2]),'X2 correction supersedes on contact only')
	# depletion: stale rumor persists at nest until a corrector physically arrives, then everyone learns
	s=fresh(true)
	s.remaining=0
	var stale:bool=false
	var fixed:bool=false
	for _i in 120*60:
		s.tick(1.0/60)
		var nv:Dictionary=s.intel.nest.get('sugar',{})
		if s.seconds<15 and float(nv.get('v',0))>0.5: stale=true
	var nest:Dictionary=s.intel.nest
	fixed=float((nest.sugar as Dictionary).v)<0.5 and int(s.intel.stats.get('fix',0))>0
	check(stale and fixed and s.remaining==0 and loads(s)==0 and s.stocks==12,'D1 stale report corrected by a visiting worker, nothing created')
	var any_informed:bool=false
	for w:Dictionary in s.workers: any_informed=any_informed or w.informed
	check(not any_informed,'D1 corrected workers stop hauling')
	# danger on the low route: discover, report, route change, learned danger avoided
	s=fresh(true)
	s.spider=Vector2(6.5,-3)
	seen={}
	r=run(s,120,seen)
	check(mem(s,'web')>0 and (s.intel.nest as Dictionary).has('web'),'S1 workers discover spider and report it to the nest')
	check(seen.has('danger') and seen.has('high_path') and r.high>0,'S1 retreat and high-root path reasons')
	check(r.near>1.4 and r.sound and s.stocks>12,'S1 keep distance, deliveries still happen by high root')
	var ctrl:=fresh(true)
	var rc:=run(ctrl,120)
	check(rc.high==0 and ctrl.stocks>12,'S2 control without danger stays on the low route')
	# flood footprint
	s=fresh(true)
	s.overcast=1
	seen={}
	run(s,50,seen)
	check(mem(s,'flood')>0 and seen.has('danger'),'F1 flooded footprint discovered and avoided')
	s=fresh(true)
	s.overcast=1
	s.drained=true
	run(s,50)
	check(mem(s,'flood')==0,'F2 drained pond is not a danger')
	# old information decays; caution differs
	s=fresh()
	var bold:Dictionary=s.workers[0]
	var shy:Dictionary=s.workers[5]
	B.ensure(bold,0)
	B.ensure(shy,5)
	bold.mem['web']={'v':1.0,'t':0.0,'at':Vector2.ZERO,'src':0}
	shy.mem['web']={'v':1.0,'t':0.0,'at':Vector2.ZERO,'src':5}
	check(B.danger(bold,28.0)<0.51 and B.danger(shy,28.0)>0.6,'O1 cautious ants remember danger longer')
	B.pick_route(bold,28.0*3.0)
	B.pick_route(shy,28.0*3.0)
	check(bold.inv and not bold.via and shy.via and B.reason({'mission':'haul','inv':true,'via':false,'goal':0,'load':false})=='investigate','O2 stale rumor: bold investigates, cautious stays high')
	B.pick_route(bold,2000.0)
	check(not bold.via and not bold.inv,'O3 very old danger forgotten')
	# save and restore keep memory and behaviour
	s=fresh(true)
	s.spider=Vector2(6.5,-3)
	run(s,50)
	var clone:=W.new()
	clone.skip_spider=true
	clone.restore(s.snapshot())
	check(clone.snapshot()==s.snapshot(),'V1 restore reproduces workers and intel')
	run(s,30)
	run(clone,30)
	check(clone.snapshot()==s.snapshot(),'V1 restored world evolves identically')
	var f:=Save.new(89)
	f.base='user://test_brains_'+str(Time.get_ticks_usec())+'_'
	check(f.commit(s),'V2 save with brains state')
	var back:=W.new()
	back.restore(f.load_best())
	check(back.snapshot()==s.snapshot() and mem(back,'web')>0,'V2 disk round trip keeps memory')
	for k in ['0','1']: DirAccess.remove_absolute(ProjectSettings.globalize_path(f.base+k))
	print('TOTAL ',passed,' passed, ',failed,' failed')
	quit(1 if failed else 0)
