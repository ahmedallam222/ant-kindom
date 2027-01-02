extends RefCounted
# T10: two real workers carry one giant berry from the far west to HOME. State lives in atlas.team (plain Variants).
# Workers are ordinary s.workers entries; this module owns the ones listed in members (Brains skips them).
# idle members = patrol scouts that wander out to the berry and back; calling/hauling/paused members = the carrying pair.
const START:=Vector2(-47,13)
const HOME:=Vector2(0,18)
const STAGES:=['idle','calling','hauling','paused','done','cut']
const REWARD:=4
const CUT_REWARD:=1
const REACH:=2.4
const BITE_REACH:=2.6
const CALL_R:=9.0
const HOME_R:=4.5
const FIND_R:=5.5
const LEAVE:=16.0
const RESUME:=9.0
const PATROL_FIRST:=75.0
const PATROL_GAP:=8.0
const PATROL_REST:=25.0
const SLOT:=1.1
const LO:=Vector2(-160,-70)
const HI:=Vector2(6,70)

static func make()->Dictionary:
	return {'pos':START,'members':[],'stage':'idle','found':false,'paid':0,'lag':[],'ph':[],'wait':[],'cool':PATROL_FIRST,'trip':0}

static func whole(v:Variant)->bool:
	return v is int or (v is float and is_finite(v) and v==floorf(v))

## A worker by its own id, out of a plain workers array. Used where the world itself is not at hand.
static func by_id(workers:Array,id:int)->Dictionary:
	for w in workers:
		if w is Dictionary and int(w.get('id',-1))==id: return w
	return {}

static func valid(d:Dictionary,workers:Array)->bool:
	if not d.has_all(['pos','members','stage','found','paid','lag','ph','wait','cool','trip']): return false
	if not d.pos is Vector2 or not d.pos.is_finite() or d.pos.x<LO.x or d.pos.x>HI.x or d.pos.y<LO.y or d.pos.y>HI.y: return false
	if not d.stage is String or d.stage not in STAGES or not d.found is bool: return false
	if not d.members is Array or not d.lag is Array or not d.ph is Array or not d.wait is Array: return false
	if not d.paid is int or not (d.cool is float or d.cool is int) or not is_finite(float(d.cool)) or d.cool<0: return false
	if not d.trip is int or d.trip<0: return false
	var n:int=d.members.size()
	if d.lag.size()!=n or d.ph.size()!=n or d.wait.size()!=n: return false
	var want:int=-1
	match d.stage:
		'idle': want=-1
		'calling','hauling','paused': want=2
		_: want=0
	if want>=0 and n!=want: return false
	if n>2: return false
	var seen:Array=[]
	for i in n:
		var m:Variant=d.members[i]
		if not whole(m) or int(m)<0 or seen.has(int(m)): return false
		seen.append(int(m))
		var w:Variant=by_id(workers,int(m))
		if w.is_empty() or bool(w.get('load',false)): return false
		if not whole(d.ph[i]) or int(d.ph[i])<0 or int(d.ph[i])>2: return false
		if not (d.lag[i] is float or d.lag[i] is int) or not is_finite(float(d.lag[i])) or d.lag[i]<0: return false
		if not (d.wait[i] is float or d.wait[i] is int) or not is_finite(float(d.wait[i])) or d.wait[i]<0: return false
	match d.stage:
		'done': return d.paid==REWARD and d.found
		'cut': return d.paid==CUT_REWARD
	return d.paid==0

# ---- helpers -------------------------------------------------------------------------------------------------------
static func speed(id:int)->float:
	return 2.2+0.1*float(id%10)

static func lag_of(w:Dictionary,id:int)->float:
	return 0.25+maxf(0.0,float(w.get('c',1.0))-0.7)*1.4+0.2*float(id%3)

static func surface(s:Variant)->bool:
	return not s.inside and not s.deep and s.zone==0

static func avail(s:Variant,t:Dictionary,id:int)->bool:
	var w:Dictionary=s.worker(id)
	if w.is_empty(): return false
	if not w.has('mem') or bool(w.get('load',false)) or float(w.get('delay',0.0))>0.0: return false
	if bool(w.get('ret',false)) or bool(w.get('det',false)): return false
	if not str(w.get('mission','')) in ['','scout','team']: return false
	if s.Brains.danger(w,float(s.seconds))>=s.Brains.THR: return false
	return true

static func slot(t:Dictionary,k:int,id:int)->Vector2:
	var dir:Vector2=(HOME-(t.pos as Vector2)).normalized()
	var side:float=1.0 if k==0 else -1.0
	return (t.pos as Vector2)+dir.orthogonal()*side*(SLOT+0.12*sin(float(id)))+dir*0.15*side

static func ring(id:int)->Vector2:
	return Vector2(2.4+0.2*float(id%4),0.0).rotated(float(id)*1.7)

static func note(s:Variant,t:Dictionary,id:int)->void:
	s.Brains.note(s.worker(id),'berry',t.pos,1.0,float(s.seconds))

static func release(s:Variant,id:int,home:bool)->void:
	var w:Dictionary=s.worker(id)
	if w.is_empty(): return
	w.mission=''
	w.goal=0
	w.ret=false
	w.det=false
	w.inv=false
	w.load=false
	w.delay=1.6
	w.intent='wait'
	if home and s.intel.has('nest') and s.intel.has('stats'): s.Brains.visit(s,w)

static func clear(t:Dictionary)->void:
	t.members=[]
	t.lag=[]
	t.ph=[]
	t.wait=[]

static func release_all(s:Variant,t:Dictionary,home:bool)->void:
	for m:Variant in t.members:
		release(s,int(m),home)
	clear(t)

static func take(s:Variant,t:Dictionary,ids:Array)->void:
	for m:Variant in t.members:
		if not ids.has(int(m)): release(s,int(m),false)
	clear(t)
	for id:int in ids:
		var w:Dictionary=s.worker(id)
		if w.is_empty(): continue
		t.members.append(id)
		t.lag.append(lag_of(w,id))
		t.ph.append(0)
		t.wait.append(0.0)
		w.mission='team'
		w.goal=0
		w.intent='wait'
		note(s,t,id)
	t.stage='calling'

# the two workers physically beside the berry who answer a call (patrol scouts count: they are real workers there)
static func answer(s:Variant,t:Dictionary)->Array:
	var found:Array=[]
	for w:Dictionary in s.workers:
		var id:int=int(w.get('id',-1))
		if id<0: continue
		if not (t.members.has(id) or avail(s,t,id)): continue
		if bool(w.get('load',false)) or (w.at as Vector2).distance_to(t.pos)>CALL_R: continue
		found.append([(w.at as Vector2).distance_to(t.pos),id])
	found.sort()
	return found.slice(0,2).map(func(e:Array)->int: return int(e[1])) if found.size()>=2 else []

# workers touching the player's scent at the nest door; the ones who already smelled the berry go first
static func scent(s:Variant,t:Dictionary)->Array:
	var found:Array=[]
	for w:Dictionary in s.workers:
		var id:int=int(w.get('id',-1))
		if id<0: continue
		if not (t.members.has(id) or avail(s,t,id)): continue
		var d:float=(w.at as Vector2).distance_to(s.p)
		if d>HOME_R or (w.at as Vector2).distance_to(HOME)>HOME_R+1.5: continue
		found.append([0 if (w.mem as Dictionary).has('berry') else 1,d,id])
	found.sort()
	return found.slice(0,2).map(func(e:Array)->int: return int(e[2])) if found.size()>=2 else []

# ---- contract ------------------------------------------------------------------------------------------------------
static func action(s:Variant)->String:
	if not surface(s) or s.cargo!='': return ''
	var t:Dictionary=s.atlas.team
	match str(t.stage):
		'idle':
			if s.at(t.pos,REACH): return 'tc_call'
			if t.found and s.at(HOME,1.9) and not s.sense and scent(s,t).size()==2: return 'tc_scent'
		'calling','hauling','paused':
			if s.at(t.pos,REACH) and not s.at(HOME,1.9): return 'tc_status'
	return ''

static func act(s:Variant,key:String)->void:
	if not key.begins_with('tc_') or action(s)!=key: return
	var t:Dictionary=s.atlas.team
	match key:
		'tc_call':
			t.found=true
			var ids:Array=answer(s,t)
			if ids.is_empty(): s.say('tc_none')
			else:
				take(s,t,ids)
				s.say('tc_call_ok','pop')
		'tc_scent':
			take(s,t,scent(s,t))
			s.say('tc_scent_ok','pop')
		'tc_status': s.say('tc_info_'+str(t.stage))
	s.dirty=true

static func bite(s:Variant)->bool:
	if not surface(s): return false
	var t:Dictionary=s.atlas.team
	if str(t.stage) in ['done','cut'] or not s.at(t.pos,BITE_REACH): return false
	s.bite=0.46
	s.audio_event='pop'
	s.dirty=true
	if str(t.stage) in ['idle','calling']:
		release_all(s,t,false)
		t.stage='cut'
		t.paid=CUT_REWARD
		t.found=true
		s.stocks+=CUT_REWARD
		s.fact('tc_cut')
	else: s.say('tc_busy','pop')
	return true

static func sane(s:Variant,t:Dictionary)->bool:
	if not valid(t,s.workers): return false
	for m:Variant in t.members:
		var w:Dictionary=s.worker(int(m))
		if w.is_empty(): return false
		if str(w.get('mission',''))!='team' and str(t.stage)!='idle': return false
	return true

static func step(s:Variant,dt:float,live:bool)->void:
	var t:Dictionary=s.atlas.team
	if str(t.stage) in ['done','cut']: return
	if not sane(s,t):
		for m:Variant in t.members:
			if whole(m): release(s,int(m),false)
		clear(t)
		t.stage='idle'
		t.paid=0
		s.dirty=true
	if live and not t.found and (s.p as Vector2).distance_to(t.pos)<FIND_R:
		t.found=true
		s.fact('tc_found')
	t.cool=maxf(0.0,float(t.cool)-dt)
	match str(t.stage):
		'idle': patrol(s,t,dt)
		'calling': calling(s,t,dt,live)
		_: haul(s,t,dt,live)

static func patrol(s:Variant,t:Dictionary,dt:float)->void:
	var i:=0
	while i<t.members.size():
		var id:int=int(t.members[i])
		var w:Dictionary=s.worker(id)
		if w.is_empty():
			t.members.remove_at(i)
			t.lag.remove_at(i)
			t.ph.remove_at(i)
			t.wait.remove_at(i)
			continue
		var at:Vector2=w.at
		var tgt:Vector2=t.pos+ring(id)
		match int(t.ph[i]):
			0:
				if at.distance_to(tgt)<0.4:
					t.ph[i]=1
					t.wait[i]=14.0+float(id%5)*4.0
			1:
				t.wait[i]=maxf(0.0,float(t.wait[i])-dt)
				tgt=t.pos+Vector2(2.6,0.0).rotated(float(t.wait[i])*0.45+float(id))
				if float(t.wait[i])<=0.0: t.ph[i]=2
			_:
				tgt=HOME
		w.at=at.move_toward(tgt,speed(id)*dt)
		w.intent='scout' if int(t.ph[i])<2 else 'seek_report'
		if (w.at as Vector2).distance_to(t.pos)<4.2: note(s,t,id)
		if int(t.ph[i])==2 and (w.at as Vector2).distance_to(HOME)<0.7:
			release(s,id,true)
			t.members.remove_at(i)
			t.lag.remove_at(i)
			t.ph.remove_at(i)
			t.wait.remove_at(i)
			t.trip=int(t.trip)+1
			t.cool=maxf(float(t.cool),PATROL_REST)
			continue
		i+=1
	if t.members.size()<2 and float(t.cool)<=0.0:
		var best:=-1
		var key:=1000000
		for w:Dictionary in s.workers:
			var id:int=int(w.get('id',-1))
			if id<0 or t.members.has(id) or not avail(s,t,id): continue
			if (w.at as Vector2).distance_to(HOME)>9.0: continue
			if s.Brains.sugar(w) and s.remaining>0: continue
			var rank:int=(id*5+int(t.trip)*3)%maxi(1,s.workers.size())
			if rank<key:
				key=rank
				best=id
		if best>=0:
			var w:Dictionary=s.worker(best)
			if w.is_empty(): return
			t.members.append(best)
			t.lag.append(0.0)
			t.ph.append(0)
			t.wait.append(0.0)
			t.cool=PATROL_GAP
			w.mission='scout'
			w.goal=0
			w.intent='scout'

static func calling(s:Variant,t:Dictionary,dt:float,live:bool)->void:
	if not live: return
	var ready:=0
	for k in 2:
		var id:int=int(t.members[k])
		var w:Dictionary=s.worker(id)
		if w.is_empty(): return
		t.lag[k]=maxf(0.0,float(t.lag[k])-dt)
		if float(t.lag[k])>0.0:
			w.intent='wait'
			continue
		var to:Vector2=slot(t,k,id)
		w.at=(w.at as Vector2).move_toward(to,speed(id)*dt)
		w.intent='seek_report'
		if (w.at as Vector2).distance_to(to)<0.35:
			ready+=1
			w.intent='wait'
	if ready==2 and (s.p as Vector2).distance_to(t.pos)<=LEAVE:
		t.stage='hauling'
		var a:Dictionary=s.worker(int(t.members[0]))
		var b:Dictionary=s.worker(int(t.members[1]))
		if a.is_empty() or b.is_empty(): return
		s.Brains.merge(a.mem,b.mem)
		s.Brains.merge(b.mem,a.mem)
		s.say('tc_lift','pop')
		s.dirty=true

static func haul(s:Variant,t:Dictionary,dt:float,live:bool)->void:
	var d:float=(s.p as Vector2).distance_to(t.pos)
	if str(t.stage)=='hauling':
		if not live or d>LEAVE:
			t.stage='paused'
			s.dirty=true
			if live: s.say('tc_wait')
			return
	else:
		if live and d<=RESUME:
			t.stage='hauling'
			s.say('tc_resume','pop')
			s.dirty=true
		else: return
	var ok:=true
	var sp:float=100.0
	for k in 2:
		var id:int=int(t.members[k])
		var w:Dictionary=s.worker(id)
		if w.is_empty(): return
		var to:Vector2=slot(t,k,id)
		w.at=(w.at as Vector2).move_toward(to,speed(id)*dt)
		w.intent='haul'
		sp=minf(sp,speed(id)*0.5)
		if (w.at as Vector2).distance_to(to)>0.5: ok=false
	if ok: t.pos=(t.pos as Vector2).move_toward(HOME,sp*dt)
	if (t.pos as Vector2).distance_to(HOME)>1.0: return
	release_all(s,t,true)
	t.stage='done'
	t.paid=REWARD
	s.stocks+=REWARD
	s.fact('tc_done')
	s.dirty=true
