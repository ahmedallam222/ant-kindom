extends RefCounted
# Autonomous worker brains. Pure data in, data out: reads/writes only s.workers, s.intel and the few world fields named below.
const HOME:=Vector2(0,18)
const POOL:=Vector2(9,9)
const GOAL:=Vector2(0,-14.1)
const LOW:=[Vector2(0,18),Vector2(6.5,6),Vector2(6.5,-10),Vector2(0,-14.1)]
const HIGH:=[Vector2(0,18),Vector2(-9,11.5),Vector2(-9,-18.5),Vector2(0,-14.1)]
const SCOUT:=[Vector2(-6,13),Vector2(6.5,11)]
const THR:=0.3
const HALF:=40.0

static func route(high:bool) -> Array:
	return HIGH if high else LOW

## A worker carries its own id from the moment it is born; `id` is only a fallback for a save that predates ids.
static func ensure(w:Dictionary, id:int) -> void:
	if w.has('mem'):
		if not w.has('id'): w.id=id
		return
	w.id=id
	w.c=0.7+0.12*float(id%6)
	w.mem={}
	w.mission=''
	w.k=0
	w.nv=0
	w.ret=false
	w.det=false
	w.inv=false
	w.corr=false
	w.fear=0.0
	w.talk=0.0
	w.intent='wait'

static func merge(dst:Dictionary, src:Dictionary) -> void:
	for k:String in src:
		var r:Dictionary=src[k]
		if not dst.has(k) or float(r.t)>float((dst[k] as Dictionary).t): dst[k]=r.duplicate()

static func note(w:Dictionary, key:String, at:Vector2, v:float, now:float) -> void:
	(w.mem as Dictionary)[key]={'v':v,'t':now,'at':at,'src':int(w.id)}

static func sugar(w:Dictionary) -> bool:
	var m:Dictionary=w.mem
	return m.has('sugar') and float((m['sugar'] as Dictionary).v)>0.5

static func danger(w:Dictionary, now:float) -> float:
	var best:float=0.0
	var m:Dictionary=w.mem
	for k:String in ['web','flood']:
		if m.has(k):
			var r:Dictionary=m[k]
			best=maxf(best,float(r.v)*pow(0.5,maxf(0.0,now-float(r.t))/(HALF*float(w.c))))
	return best

static func bump(s:Variant, key:String) -> void:
	var st:Dictionary=s.intel.stats
	st[key]=int(st.get(key,0))+1

static func pick_route(w:Dictionary, now:float) -> void:
	var d:float=danger(w,now)
	var bold:bool=float(w.c)<1.0
	w.inv=bold and d>=0.05 and d<THR
	w.via=d>=THR or (d>=0.05 and not bold)

static func visit(s:Variant, w:Dictionary) -> void:
	var nest:Dictionary=s.intel.nest
	merge(nest,w.mem)
	if not s.block_scent: merge(w.mem,nest)
	w.nv+=1
	w.corr=false
	bump(s,'visits')

static func alarm(w:Dictionary, key:String, at:Vector2, now:float) -> void:
	note(w,key,at,1.0,now)
	if float(w.fear)>0.0: return
	w.fear=4.0
	if w.ret or w.det: return
	if w.goal==0:
		w.ret=true
		w.goal=1
		if w.mission=='haul': w.k=maxi(0,int(w.k)-1)
	elif w.mission=='haul' and not w.via:
		w.det=true
		w.goal=0
		w.k=mini(3,int(w.k)+1)

static func arrive_home(s:Variant, w:Dictionary) -> void:
	if w.load:
		s.stocks+=1
		w.load=false
	w.ret=false
	w.det=false
	w.inv=false
	w.mission=''
	w.goal=0
	w.delay=1.6
	visit(s,w)

static func tick_worker(s:Variant, w:Dictionary, dt:float, now:float) -> void:
	var pos:Vector2=w.at
	var c:float=w.c
	w.fear=maxf(0.0,float(w.fear)-dt)
	w.talk=maxf(0.0,float(w.talk)-dt)
	if w.mission=='':
		if pos.distance_to(HOME)<0.7: visit(s,w)
		w.goal=0
		w.ret=false
		if sugar(w):
			w.mission='haul'
			w.k=1
			pick_route(w,now)
		else: w.mission='scout'
	elif w.mission=='haul' and w.goal==0 and not w.det and not sugar(w):
		w.goal=1
		w.k=maxi(0,int(w.k)-1)
	var sp:Vector2=s.spider
	if pos.distance_squared_to(sp)<9.0*c*c: alarm(w,'web',sp,now)
	if pos.distance_to(POOL)<2.9+0.9*c and s.depth()>0.2: alarm(w,'flood',POOL,now)
	var haul:bool=w.mission=='haul'
	var tgt:Vector2=HOME
	if haul: tgt=route(bool(w.via))[int(w.k)]
	elif w.goal==0: tgt=SCOUT[int(w.side)]
	pos=pos.move_toward(tgt,dt*(2.2+0.1*float(int(w.id)%10))*(0.92 if w.load else 1.0))
	w.at=pos
	if pos!=tgt: return
	if not haul:
		if w.goal==0: w.goal=1
		else: arrive_home(s,w)
	elif w.goal==1:
		if int(w.k)>0: w.k-=1
		else: arrive_home(s,w)
	elif int(w.k)<3: w.k+=1
	else:
		if w.det:
			w.det=false
			w.via=true
			w.inv=false
		else:
			if not w.load:
				if s.remaining>0:
					s.remaining-=1
					w.load=true
					note(w,'sugar',GOAL,1.0,now)
				else:
					note(w,'sugar',GOAL,0.0,now)
					w.corr=true
					bump(s,'fix')
			pick_route(w,now)
		w.goal=1
		w.k=2

static func chat(s:Variant) -> void:
	var ws:Array=s.workers
	for i in ws.size():
		var a:Dictionary=ws[i]
		if owned(s,int(a.get('id',i))): continue
		if float(a.delay)>0.0 or float(a.talk)>0.0: continue
		for j in range(i+1,ws.size()):
			var b:Dictionary=ws[j]
			if owned(s,int(b.get('id',j))): continue
			if float(b.delay)>0.0 or float(b.talk)>0.0: continue
			if (a.at as Vector2).distance_squared_to(b.at)>=1.44: continue
			var ma:Dictionary=a.mem
			var mb:Dictionary=b.mem
			if ma.hash()!=mb.hash():
				merge(ma,mb)
				merge(mb,ma)
				bump(s,'talks')
			a.talk=2.0
			b.talk=2.0
			break

# Workers owned by another module (team carry, 07E garden crew) are never driven by the sugar brain.
# `id` is the worker's own number, not its position: a worker that died does not hand its job to the next one.
static func owned(s:Variant, id:int) -> bool:
	if id in s.atlas.team.members: return true
	for c:Dictionary in s.atlas.get('eco',{}).get('crew',[]):
		if int(c.id)==id: return true
	return false

static func step(s:Variant, dt:float) -> void:
	var now:float=s.seconds
	var it:Dictionary=s.intel
	if not it.has('nest'):
		it.nest={}
		it.stats={}
	var nest:Dictionary=it.nest
	if s.trail and not nest.has('sugar'): nest['sugar']={'v':1.0,'t':now,'at':GOAL,'src':-1}
	var ws:Array=s.workers
	for i in ws.size():
		var w:Dictionary=ws[i]
		var id:int=int(w.get('id',i))
		ensure(w,id)
		if owned(s,id): continue
		if float(w.delay)>0.0:
			w.delay-=dt
			w.intent='wait'
			continue
		tick_worker(s,w,dt,now)
		w.informed=sugar(w)
		w.intent=reason(w)
	chat(s)

static func reason(w:Dictionary) -> String:
	if float(w.get('delay',0.0))>0.0: return 'wait'
	if w.get('mission','') in ['team','eco']: return w.intent
	if w.get('ret',false): return 'danger'
	if w.get('corr',false): return 'correction'
	if w.get('det',false): return 'high_path'
	if w.get('mission','')=='haul':
		if w.get('inv',false): return 'investigate'
		if w.get('via',false): return 'high_path'
		return 'haul' if w.get('load',false) else 'to_sugar'
	return 'scout' if int(w.get('goal',0))==0 else 'seek_report'
