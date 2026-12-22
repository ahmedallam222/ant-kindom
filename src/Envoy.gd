extends RefCounted
# Independent messenger. Position is distance along home -> shelter -> council.
# The rain cup is a one-place buffer, reserved by the outbound red caravan.
const FOLD:=Vector2(19,-11)
const HOME:=Vector2(26.6,-16.6)
const STONE:=Vector2(10,-14.5)
const ROAD:Array[Vector2]=[HOME,FOLD]
const CHOICES:=['','accord','cistern']
const PHASES:=['home','out','wait','lead','stone','back','done']
const TETHER:=3.6
const GRACE:=28.0
const WINDOW:=50.0
const RECHARGE:=16.0
const CONFIRM:=5.0
const FOOD:=['crumb','sugar','fungus']
static func make()->Dictionary:
	return {'phase':'home','u':0.0,'timer':6.0,'choice':'','arm':0.0,'water':0.0,'full':false,'served':0,'rain_id':-1,'missed':false}
static func first()->float: return HOME.distance_to(FOLD)
static func end()->float: return first()+FOLD.distance_to(STONE)
static func location(e:Dictionary)->Vector2:
	if e.u<=first(): return HOME.lerp(FOLD,float(e.u)/first())
	return FOLD.lerp(STONE,(float(e.u)-first())/(end()-first()))
static func valid(e:Variant)->bool:
	if not e is Dictionary or not e.has_all(make().keys()): return false
	if not e.phase is String or e.phase not in PHASES or not e.choice is String or e.choice not in CHOICES: return false
	if not e.full is bool or not e.missed is bool: return false
	if not e.served is int or e.served<0 or e.served>1<<30 or not e.rain_id is int or e.rain_id< -1: return false
	for k:String in ['u','timer','water','arm']:
		if not e[k] is float or not is_finite(e[k]) or e[k]<0.0: return false
	if e.u>end()+.0001 or e.timer>WINDOW or e.arm>CONFIRM or e.water>=RECHARGE: return false
	if e.choice!='cistern' and (e.full or e.water>0 or e.served>0 or e.rain_id!=-1): return false
	if e.full and (e.rain_id<0 or e.water>0.0): return false
	if e.arm>0.0 and e.phase!='wait': return false
	if e.choice!='' and e.phase not in ['back','done']: return false
	match e.phase:
		'home': return e.u==0.0
		'out': return e.u<=first()
		'wait': return is_equal_approx(e.u,first())
		'lead': return e.u>=first() and e.timer<=GRACE
		'stone': return is_equal_approx(e.u,end())
		'done': return e.u==0.0 and e.choice!=''
	return true
static func waiting(s:Variant,e:Dictionary)->bool:
	return e.phase=='lead' and not s.at(location(e),TETHER)
static func retreat(e:Dictionary)->void:
	e.phase='back'
	e.missed=e.choice==''
	e.arm=0.0
	e.timer=0.0
static func catch_rain(s:Variant,e:Dictionary,dt:float)->void:
	var cycle:=floori(s.seconds/120.0)
	if e.choice!='cistern' or e.full or cycle<=e.rain_id: return
	if not s.rain():
		e.water=0.0
		return
	e.water+=dt
	if e.water>=RECHARGE:
		e.water=0.0
		e.full=true
		e.rain_id=cycle
static func step(s:Variant,c:Dictionary,dt:float,live:bool)->void:
	var e:Dictionary=c.envoy
	catch_rain(s,e,dt)
	var pace:=dt*(.92 if s.rain() else 1.55)
	if e.arm>0.0:
		e.arm=maxf(0.0,float(e.arm)-dt) if live and s.at(FOLD,2.1) and s.cargo in FOOD else 0.0
	if (not live and e.phase in ['lead','stone']) or (c.retreat>0.0 and e.phase in ['wait','out','lead','stone']): retreat(e)
	match e.phase:
		'home':
			e.timer=maxf(0.0,float(e.timer)-dt)
			if e.timer<=0.0 and c.retreat<=0.0: e.phase='out'
		'out':
			e.u=minf(first(),float(e.u)+pace)
			if e.u>=first():
				e.phase='wait'
				e.timer=WINDOW
		'wait','stone':
			e.timer=maxf(0.0,float(e.timer)-dt)
			if e.timer<=0.0: retreat(e)
		'lead':
			if waiting(s,e):
				e.timer=maxf(0.0,float(e.timer)-dt)
				if e.timer<=0.0: retreat(e)
			else:
				e.timer=GRACE
				e.u=minf(end(),float(e.u)+pace)
				if e.u>=end():
					e.phase='stone'
					e.timer=WINDOW
		'back':
			e.u=maxf(0.0,float(e.u)-pace)
			if e.u<=0.0:
				e.phase='home' if e.choice=='' else 'done'
				e.timer=24.0
				if e.phase=='done':
					c.leaf_known=e.full
					c.leaf_report_at=float(s.seconds)
	if not live: return
	if s.at(FOLD,4.0):
		s.fact('ev_fold')
		if e.choice=='cistern':
			if e.full: s.fact('ev_water')
			elif e.served>0: s.fact('ev_drained')
		elif e.missed and e.phase in ['home','back']: s.fact('ev_tracks')
	if e.phase=='stone' and s.at(STONE,3.0): s.fact('ev_arrival')
static func action(s:Variant,e:Dictionary)->String:
	if e.phase=='stone' and s.at(STONE,2.1) and s.cargo=='': return 'ev_ratify'
	if e.phase!='wait' or not s.at(FOLD,2.1): return ''
	if s.cargo in FOOD: return 'ev_accept' if e.arm>0.0 else 'ev_fund'
	return 'ev_guide' if s.cargo=='' else ''
static func act(s:Variant,c:Dictionary,key:String)->void:
	var e:Dictionary=c.envoy
	if key=='' or key!=action(s,e): return
	match key:
		'ev_guide':
			e.phase='lead'
			e.timer=GRACE
			e.arm=0.0
			s.say('ev_follow','chime')
		'ev_fund':
			e.arm=CONFIRM
			s.say('ev_cost','pop')
		'ev_accept':
			e.choice='cistern'
			s.cargo=''
			retreat(e)
			c.influence=clampf(float(c.influence)-0.1,-1.0,1.0)
			s.fact('ev_built')
		'ev_ratify':
			e.choice='accord'
			retreat(e)
			c.terms='mended' if c.terms=='feud' else 'split'
			c.observed=c.terms
			c.turn=''
			c.tension=minf(15.0,c.tension)
			c.standing=mini(3,int(c.standing)+1)
			c.influence=clampf(float(c.influence)+0.05,-1.0,1.0)
			if c.red.leg=='guard': c.red.leg='back'
			s.fact('cv_pact')
			s.fact('ev_signed')
	s.dirty=true
static func hint(s:Variant,e:Dictionary)->String:
	if e.phase=='lead': return 'ev_wait' if waiting(s,e) else 'ev_follow'
	if e.phase=='stone' and s.at(STONE,4.0): return 'ev_arrival'
	if s.at(FOLD,4.5):
		if e.choice=='cistern': return 'ev_water' if e.full else ('ev_drained' if e.served>0 else 'ev_built')
		if e.choice=='accord': return 'ev_seal'
		if e.phase=='wait': return 'ev_cost' if e.arm>0.0 else 'ev_options'
		return 'ev_tracks' if e.missed else 'ev_fold'
	if e.choice=='' and s.at(s.COOKIE,3.8) and not s.known.has('ev_fold'): return 'ev_rumor'
	return ''
