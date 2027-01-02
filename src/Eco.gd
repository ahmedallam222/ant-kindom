extends RefCounted
# 07E local worker economy: one replenishable rain garden east of the pond (opt-in after the berry milestone).
# State lives in atlas.eco (plain Variants). Crew workers are ordinary s.workers entries with mission 'eco'; Brains skips them
# (Brains.owned) so nobody is ever booked twice. Nothing here grants facts or food remotely: discovery needs the player present.
const SITE:=Vector2(15,4)
const WP:=Vector2(11,17.5)
const HOME:=Vector2(0,18)
const POOL:=Vector2(9,9)
const PER:=3
const MAX_CYCLES:=4
const GROW_RATE:=1.0/30.0
const TEND_BONUS:=1.6
const TEND_MAX:=60.0
const MAX_CREW:=3
const MIN_FREE:=5
const FIND_R:=4.5
const WITNESS_R:=7.0
const NEAR_HOME:=12.0
const REACH:=2.2
const ARRIVE:=0.7
const SENSE_POOL:=6.5
const PLAN_GAP:=2.0
const SCOUT_GAP:=45.0
const ROLES:=['scout','forage','tend']
const STAGES:=['hidden','open']
const KEYS:=['stage','stock','taken','cycles','growth','yield','crew','cool','sc','trips']

static func make()->Dictionary:
	return {'stage':'hidden','stock':PER,'taken':0,'cycles':0,'growth':0.0,'yield':0,'crew':[],'cool':0.0,'sc':0.0,'trips':0}

static func whole(v:Variant)->bool:
	return v is int or (v is float and is_finite(v) and v==floorf(v))

static func num(v:Variant)->bool:
	return (v is float or v is int) and is_finite(float(v)) and float(v)>=0.0

## A worker by its own id, out of a plain workers array.
static func by_id(workers:Array,id:int)->Dictionary:
	for w in workers:
		if w is Dictionary and int(w.get('id',-1))==id: return w
	return {}

static func valid(e:Dictionary,workers:Array,team:Dictionary)->bool:
	if not e.has_all(KEYS): return false
	if not e.stage is String or e.stage not in STAGES: return false
	for k:String in ['stock','taken','cycles','yield','trips']:
		if not e[k] is int or e[k]<0: return false
	if e.stock>PER or e.cycles>MAX_CYCLES or e.stock+e.taken!=PER*(e.cycles+1) or e['yield']>e.taken: return false
	if not e.growth is float or not is_finite(e.growth) or e.growth<0.0 or e.growth>1.0: return false
	if not num(e.cool) or not num(e.sc) or not e.crew is Array or e.crew.size()>MAX_CREW: return false
	var seen:Array=[]
	var carried:=0
	for c:Variant in e.crew:
		if not c is Dictionary or not c.has_all(['id','role','ph','k','via','wait','got']): return false
		if not whole(c.id) or int(c.id)<0 or seen.has(int(c.id)): return false
		seen.append(int(c.id))
		if by_id(workers,int(c.id)).is_empty(): return false
		if team.get('members',[]).has(int(c.id)): return false
		if not c.role is String or c.role not in ROLES or not whole(c.ph) or int(c.ph)<0 or int(c.ph)>2: return false
		if not whole(c.k) or int(c.k)<0 or int(c.k)>1 or not c.via is bool or not num(c.wait) or not c.got is bool: return false
		if c.got:
			if c.role!='forage' or int(c.ph)!=2: return false
			carried+=1
	return carried<=e.taken-e['yield']

# ---- small helpers -------------------------------------------------------------------------------------------------
static func eligible(s:Variant)->bool:
	return str(s.atlas.team.stage) in ['done','cut']

static func surface(s:Variant)->bool:
	return not s.inside and not s.deep and s.zone==0

static func state(e:Dictionary)->String:
	if int(e.stock)>0: return 'ripe'
	return 'spent' if int(e.cycles)>=MAX_CYCLES else 'growing'

static func claimed(e:Dictionary)->int:
	var n:=0
	for c:Dictionary in e.crew:
		if c.role=='forage' and not c.got and int(c.ph)<2: n+=1
	return n

static func free_stock(e:Dictionary)->int:
	return maxi(0,int(e.stock)-claimed(e))

static func owns(s:Variant,id:int)->bool:
	for c:Dictionary in s.atlas.get('eco',{}).get('crew',[]):
		if int(c.id)==id: return true
	return false

static func crew_of(e:Dictionary,id:int)->int:
	for i in e.crew.size():
		if int(e.crew[i].id)==id: return i
	return -1

static func count_role(e:Dictionary,role:String)->int:
	var n:=0
	for c:Dictionary in e.crew:
		if c.role==role: n+=1
	return n

static func belief(s:Variant)->int:
	# what the colony itself believes (nest intel): -1 unknown, 0 empty, 1 ripe
	var nest:Dictionary=s.intel.get('nest',{})
	if not nest.has('garden'): return -1
	return 1 if float((nest['garden'] as Dictionary).v)>0.5 else 0

static func knows(w:Dictionary)->bool:
	var m:Dictionary=w.mem
	return m.has('garden') and float((m['garden'] as Dictionary).v)>0.5

static func flooded(s:Variant)->bool:
	return s.depth()>0.2

# role allocation: pure, so tests can state the policy. info: idle, crew, stocks, free, rain, stage, nest, scouts, tenders, knowers, state, sc
static func allocate(info:Dictionary)->Dictionary:
	var out:={'scout':0,'forage':0,'tend':0}
	var room:int=mini(MAX_CREW-int(info.crew),int(info.idle)-MIN_FREE)
	if room<=0 or info.state=='spent': return out
	if info.stage=='hidden':
		if int(info.scouts)==0 and float(info.sc)<=0.0: out.scout=1
		return out
	if info.nest==1:
		var cap:=3 if int(info.stocks)<4 else (2 if int(info.stocks)<12 else 1)
		out.forage=maxi(0,mini(mini(room,int(info.free)),mini(cap-int(info.get('active_forage',0)),int(info.knowers))))
	elif info.nest==0 and bool(info.rain) and int(info.tenders)==0:
		out.tend=1
	elif int(info.scouts)==0 and float(info.sc)<=0.0:
		out.scout=1
	return out

static func avail(s:Variant,e:Dictionary,id:int)->bool:
	var w:Dictionary=s.worker(id)
	if w.is_empty(): return false
	if not w.has('mem') or bool(w.get('load',false)) or float(w.get('delay',0.0))>0.0: return false
	if bool(w.get('ret',false)) or bool(w.get('det',false)): return false
	if not str(w.get('mission','')) in ['','scout']: return false
	if id in s.atlas.team.members or crew_of(e,id)>=0: return false
	return (w.at as Vector2).distance_to(HOME)<=NEAR_HOME

static func rank(s:Variant,e:Dictionary,id:int)->int:
	return (id*5+int(e.trips)*3)%maxi(1,s.workers.size())

static func pick(s:Variant,e:Dictionary,role:String)->int:
	var best:=-1
	var key:=1000000
	for w:Dictionary in s.workers:
		var id:int=int(w.get('id',-1))
		if id<0 or not avail(s,e,id): continue
		if role=='forage' and not knows(w): continue
		if role!='forage' and s.Brains.sugar(w) and s.remaining>0: continue
		var r:=rank(s,e,id)
		if r<key:
			key=r
			best=id
	return best

static func route_via(s:Variant,w:Dictionary)->bool:
	var d:float=s.Brains.danger(w,float(s.seconds))
	var bold:bool=float(w.c)<1.0
	return d>=s.Brains.THR or (d>=0.05 and not bold)

static func targets(c:Dictionary)->Array:
	var out:=int(c.ph)==0
	if bool(c.via): return [WP,SITE] if out else [WP,HOME]
	return [SITE] if out else [HOME]

static func engage(s:Variant,e:Dictionary,id:int,role:String)->void:
	var w:Dictionary=s.worker(id)
	if w.is_empty(): return
	var via:=route_via(s,w)
	e.crew.append({'id':id,'role':role,'ph':0,'k':0,'via':via,'wait':0.0,'got':false})
	w.mission='eco'
	w.goal=0
	w.intent='eco_'+role
	e.trips=int(e.trips)+1

static func release(s:Variant,id:int)->void:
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

static func sane(s:Variant,e:Dictionary)->bool:
	if not valid(e,s.workers,s.atlas.team): return false
	for c:Dictionary in e.crew:
		var w:Variant=s.worker(int(c.id))
		if w.is_empty() or str(w.get('mission',''))!='eco' or bool(w.get('load',false))!=bool(c.got): return false
	return true

# ---- player contract -----------------------------------------------------------------------------------------------
static func action(s:Variant)->String:
	if not surface(s) or not eligible(s) or s.cargo!='': return ''
	var e:Dictionary=s.atlas.eco
	if e.stage!='open' or not s.at(SITE,REACH): return ''
	return 'ec_pick' if free_stock(e)>0 else 'ec_info'

static func act(s:Variant,key:String)->void:
	if not key.begins_with('ec_') or action(s)!=key: return
	var e:Dictionary=s.atlas.eco
	match key:
		'ec_pick':
			e.stock=int(e.stock)-1
			e.taken=int(e.taken)+1
			s.cargo='crumb'
			s.say('ec_picked','pop')
		'ec_info':
			var st:=state(e)
			s.say('ec_info_claimed' if st=='ripe' else 'ec_info_'+st)
	s.dirty=true

# ---- simulation ----------------------------------------------------------------------------------------------------
static func step(s:Variant,dt:float,live:bool)->void:
	if not eligible(s): return
	var e:Dictionary=s.atlas.eco
	if not sane(s,e):
		for c:Variant in e.crew:
			if c is Dictionary and whole(c.get('id',-1)): release(s,int(c.id))
		e.crew=[]
		if not valid(e,s.workers,s.atlas.team):
			var fresh:=make()
			for k:String in KEYS: e[k]=fresh[k]
		s.dirty=true
	e.cool=maxf(0.0,float(e.cool)-dt)
	e.sc=maxf(0.0,float(e.sc)-dt)
	grow(s,e,dt)
	if live and e.stage=='hidden' and surface(s) and (s.p as Vector2).distance_to(SITE)<FIND_R:
		e.stage='open'
		s.fact('ec_found')
		s.dirty=true
	var i:=0
	while i<e.crew.size():
		if move(s,e,e.crew[i],dt,live): e.crew.remove_at(i)
		else: i+=1
	if float(e.cool)<=0.0:
		e.cool=PLAN_GAP
		plan(s,e,live)

static func grow(s:Variant,e:Dictionary,dt:float)->void:
	if int(e.stock)>0 or int(e.cycles)>=MAX_CYCLES or not s.rain(): return
	var bonus:=1.0
	for c:Dictionary in e.crew:
		if c.role=='tend' and int(c.ph)==1: bonus=TEND_BONUS
	e.growth=minf(1.0,float(e.growth)+dt*GROW_RATE*bonus)
	if float(e.growth)>=1.0:
		e.growth=0.0
		e.stock=PER
		e.cycles=int(e.cycles)+1
		s.dirty=true

static func plan(s:Variant,e:Dictionary,live:bool)->void:
	if not s.intel.has('nest') or e.crew.size()>=MAX_CREW: return
	if e.stage=='hidden' and not (live and surface(s) and (s.p as Vector2).distance_to(HOME)<=NEAR_HOME): return
	var idle:=0
	var knowers:=0
	for w:Dictionary in s.workers:
		var id:int=int(w.get('id',-1))
		if id<0: continue
		if avail(s,e,id):
			idle+=1
			if knows(w): knowers+=1
	var info:={'idle':idle,'crew':e.crew.size(),'stocks':s.stocks,'free':free_stock(e),'rain':s.rain(),'stage':e.stage,'nest':belief(s),
		'active_forage':count_role(e,'forage'),'scouts':count_role(e,'scout'),'tenders':count_role(e,'tend'),'knowers':knowers,'state':state(e),'sc':e.sc}
	var want:=allocate(info)
	for role:String in ROLES:
		for _n in int(want[role]):
			var id:=pick(s,e,role)
			if id<0: break
			engage(s,e,id,role)
			if role=='scout': e.sc=SCOUT_GAP
			s.dirty=true

static func speed(w:Dictionary,id:int)->float:
	return (2.2+0.1*float(id%10))*(0.92 if bool(w.get('load',false)) else 1.0)

# returns true when the worker is finished and its entry must be dropped
static func move(s:Variant,e:Dictionary,c:Dictionary,dt:float,live:bool)->bool:
	var id:int=int(c.id)
	var w:Dictionary=s.worker(id)
	if w.is_empty(): return true
	var now:float=float(s.seconds)
	var pos:Vector2=w.at
	if int(c.ph)==1:
		c.wait=maxf(0.0,float(c.wait)-dt)
		w.intent='eco_tend'
		if not s.rain() or int(e.stock)>0 or float(c.wait)<=0.0:
			s.Brains.note(w,'garden',SITE,1.0 if int(e.stock)>0 else 0.0,now)
			c.ph=2
			c.k=0
		return false
	var flood:=flooded(s)
	if flood and not bool(c.via) and pos.distance_to(POOL)<SENSE_POOL:
		c.via=true
		c.k=0
		s.Brains.note(w,'flood',POOL,1.0,now)
	var list:Array=targets(c)
	var tgt:Vector2=list[mini(int(c.k),list.size()-1)]
	pos=pos.move_toward(tgt,speed(w,id)*dt)
	w.at=pos
	w.intent=('eco_via' if bool(c.via) else 'eco_'+str(c.role)) if int(c.ph)==0 else 'eco_home'
	if pos!=tgt: return false
	if int(c.k)<list.size()-1:
		c.k=int(c.k)+1
		return false
	if int(c.ph)==0:
		match str(c.role):
			'scout':
				s.Brains.note(w,'garden',SITE,1.0 if int(e.stock)>0 else 0.0,now)
				c.ph=2
			'forage':
				if int(e.stock)>0:
					e.stock=int(e.stock)-1
					e.taken=int(e.taken)+1
					w.load=true
					c.got=true
				s.Brains.note(w,'garden',SITE,1.0 if int(e.stock)>0 else 0.0,now)
				c.ph=2
			'tend':
				c.ph=1
				c.wait=TEND_MAX
		c.k=0
		return false
	# arrived home
	if c.got:
		s.stocks+=1
		e['yield']=int(e['yield'])+1
	release(s,id)
	if s.intel.has('nest') and s.intel.has('stats'): s.Brains.visit(s,w)
	if live and e.stage=='hidden' and str(c.role)=='scout' and knows(w) and surface(s) and (s.p as Vector2).distance_to(HOME)<=WITNESS_R:
		e.stage='open'
		s.fact('ec_told')
	s.dirty=true
	return true
