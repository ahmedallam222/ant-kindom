extends RefCounted
# 08 · Independent kingdoms: the honeydew spring north of the cap is a finite resource claimed by two colonies.
# Each colony keeps its own ledger. Both send a physical caravan along a route; draws, clashes and grudges happen
# only where the caravans actually are. Player choices (escort, negotiate, open the ridge, mend a feud) need the
# ant on the spot. The same step runs while the player is away: caravans keep travelling, colonies eat their
# stores, but no facts, standing or items are granted remotely. State: atlas.council (schema 3, plain Variants).
const Envoy=preload('res://src/Envoy.gd')
const SPRING:=Vector2(14,-20)
const SOUTH:=Vector2(14.6,-18.4)
const NORTH:=Vector2(12.8,-22.3)
const STONE:=Envoy.STONE
const POST:=Vector2(8.2,14.2)
const GAP:=Vector2(5.8,-14.6)
const BLACK_HOME:=Vector2(5.6,16.4)
const RED_HOME:=Envoy.HOME
const OPEN:Array[Vector2]=[BLACK_HOME,Vector2(6,11.5),Vector2(6,3),Vector2(9,-6),Vector2(11.5,-13),SOUTH]
const RIDGE:Array[Vector2]=[BLACK_HOME,Vector2(6,11.5),Vector2(6,3),Vector2(4,-8),GAP,Vector2(7,-19),Vector2(10,-25),NORTH]
const RED_WAY:Array[Vector2]=[RED_HOME,Vector2(22,-17.5),Vector2(18,-18.6),SOUTH]
const SIDES:=['black','red']
const LEGS:=['rest','out','draw','wait','guard','back','off']
const TERMS:=['none','split','feud','mended']
const PEACE:=['split','mended']
const FOOD:=['crumb','sugar','fungus']
const SAP_MAX:=5
const REGROW:=60.0
const EAT:=150.0
const STORE_MAX:=9
const SPEED:=1.4
const SPEED_RAIN:=0.95
const REST:={'black':25.0,'red':20.0}
const DRAW_T:=6.0
const GUARD_T:=30.0
const TURN_WAIT:=30.0
const CLASH_R:=3.5
const ESCORT_R:=6.5
const REACH:=2.2
const FEUD:=60.0
const LAPSE:=25.0
const RETREAT:=150.0
const CLEAR_COST:=8.0
# seen bits: 0 post, 1 spring, 2 stone, 3 gap, 4 red nest
const CONFIRM:=3.0
const KEYS:=['arm','observed','gift_trip','supplied','thirsty','sap','grow','terms','tension','standing','turn','last','route','ridge','scars','clashes','routs','retreat','returned','seen','leaf_known','leaf_report_at','influence','black','red','ledger']

static func caravan(side:String)->Dictionary:
	return {'leg':'rest','u':0.0,'t':12.0 if side=='black' else 4.0,'load':0,'escort':false,'route':'open'}

static func make()->Dictionary:
	return {'envoy':Envoy.make(),'arm':0.0,'observed':'none','gift_trip':-1,'supplied':0,'thirsty':false,
		'sap':SAP_MAX,'grow':0.0,'terms':'none','tension':10.0,'standing':0,'turn':'','last':'','route':'open','ridge':0,'scars':0,'clashes':0,'routs':0,'retreat':0.0,'returned':false,'seen':0,
		'leaf_known':false,'leaf_report_at':-1.0,'influence':0.0,
		'black':caravan('black'),'red':caravan('red'),
		'ledger':{'black':{'store':1,'trips':0,'lost':0,'dry':0,'eat':0.0},'red':{'store':3,'trips':0,'lost':0,'dry':0,'eat':0.0}}}

static func num(v:Variant,lo:float,hi:float)->bool:
	return v is float and is_finite(v) and v>=lo and v<=hi

static func whole(v:Variant,lo:int,hi:int)->bool:
	return v is int and v>=lo and v<=hi

static func valid(c:Variant)->bool:
	if not c is Dictionary or not c.has_all(KEYS): return false
	if not Envoy.valid(c.get('envoy')): return false
	if not whole(c.sap,0,SAP_MAX) or not num(c.grow,0.0,1.0) or not num(c.tension,0.0,100.0) or not num(c.retreat,0.0,RETREAT): return false
	if not c.terms is String or c.terms not in TERMS or not whole(c.standing,-3,3) or not whole(c.ridge,0,2) or not whole(c.seen,0,31): return false
	if not c.turn is String or c.turn not in ['','black','red'] or not c.last is String or c.last not in ['','black','red']: return false
	if not c.route is String or c.route not in ['open','ridge'] or (c.route=='ridge' and c.ridge<2): return false
	if not whole(c.scars,0,8) or not whole(c.clashes,0,1<<30) or not whole(c.routs,0,1<<30) or not c.returned is bool: return false
	if not c.ledger is Dictionary or not c.thirsty is bool: return false
	if not c.leaf_known is bool or not (c.leaf_report_at is float and is_finite(c.leaf_report_at) and c.leaf_report_at>=-1.0): return false
	if not num(c.influence,-1.0,1.0): return false
	if not c.observed is String or c.observed not in TERMS or not num(c.arm,0.0,CONFIRM): return false
	if not whole(c.supplied,0,1<<30) or not whole(c.gift_trip,-1,1<<31): return false
	for side:String in SIDES:
		var v:Variant=c[side]
		if not v is Dictionary or not v.has_all(['leg','u','t','load','escort','route']): return false
		if not v.leg is String or v.leg not in LEGS or not v.route is String or v.route not in ['open','ridge','leaf'] or not v.escort is bool: return false
		if not whole(v.load,0,1) or not num(v.t,0.0,1000.0): return false
		if not v.u is float or not is_finite(v.u) or v.u<0.0 or v.u>length(way(side,v.route))+0.001: return false
		if v.leg=='off' and (side!='red' or c.retreat<=0.0): return false
		if v.escort and (side!='black' or v.leg=='rest'): return false
		if v.load>0 and v.leg not in ['back','guard']: return false
		var l:Variant=c.ledger.get(side)
		if not l is Dictionary or not whole(l.get('store'),0,STORE_MAX) or not num(l.get('eat'),0.0,1.0): return false
		for k:String in ['trips','lost','dry']:
			if not whole(l.get(k),0,1<<30): return false
	if c.supplied>c.ledger.black.trips or c.gift_trip>rounds(c): return false
	if c.arm>0.0 and (c.terms not in PEACE or c.sap==0): return false
	if c.black.route=='leaf' or c.red.route=='ridge': return false
	if c.red.route=='leaf':
		if c.envoy.choice!='cistern' or c.red.leg not in ['out','draw','back']: return false
		if c.red.leg in ['out','draw'] and not c.envoy.full and not bool(c.leaf_known): return false
		if c.red.leg=='back' and c.red.load==1 and c.envoy.served<1: return false
	if c.envoy.served>c.ledger.red.trips+int(c.red.load): return false
	if c.retreat>0.0 and c.red.leg!='off': return false
	if c.black.route=='ridge' and c.ridge<2: return false
	return true

# ---- geometry --------------------------------------------------------------------------------------------------------
static func way(side:String,route:String)->Array[Vector2]:
	if side=='red': return Envoy.ROAD if route=='leaf' else RED_WAY
	return RIDGE if route=='ridge' else OPEN

static func length(path:Array[Vector2])->float:
	var n:=0.0
	for i in range(1,path.size()): n+=path[i-1].distance_to(path[i])
	return n

static func point(path:Array[Vector2],u:float)->Vector2:
	var left:=maxf(0.0,u)
	for i in range(1,path.size()):
		var seg:=path[i-1].distance_to(path[i])
		if left<=seg: return path[i-1].lerp(path[i],left/maxf(seg,0.0001))
		left-=seg
	return path[path.size()-1]

static func heading(path:Array[Vector2],u:float)->Vector2:
	return point(path,u-0.3).direction_to(point(path,u+0.3))

static func pos(c:Dictionary,side:String)->Vector2:
	var v:Dictionary=c[side]
	return point(way(side,v.route),v.u)

static func other(side:String)->String:
	return 'red' if side=='black' else 'black'

static func here(s:Variant)->bool:
	return s.zone==0 and not s.inside and not s.deep and not s.lake.riding and not s.atlas.climb.on and not s.atlas.sea.active and not s.atlas.sea.swim

static func stance(c:Dictionary)->String:
	if c.terms=='feud' or c.standing<=-2: return 'rival'
	return 'ally' if c.standing>=2 and c.terms in PEACE else 'neutral'

# A caravan counts as present at the contested mouth while it works there or walks within CLASH_R of it.
static func contested(c:Dictionary,side:String)->bool:
	var v:Dictionary=c[side]
	if v.route!='open': return false
	if v.leg in ['draw','wait','guard']: return true
	return v.leg in ['out','back'] and pos(c,side).distance_to(SOUTH)<CLASH_R

# ---- simulation ------------------------------------------------------------------------------------------------------
static func step(s:Variant,dt:float,live:bool)->void:
	var c:Dictionary=s.atlas.council
	live=live and here(s)
	if c.sap<SAP_MAX:
		c.grow=float(c.grow)+dt/REGROW
		while c.grow>=1.0 and c.sap<SAP_MAX:
			c.grow-=1.0
			c.sap+=1
		if c.sap>=SAP_MAX: c.grow=0.0
	c.tension=maxf(0.0,float(c.tension)-dt*(0.05 if c.terms=='feud' else 0.12))
	if c.terms=='feud' and c.tension<LAPSE: c.terms='none'
	for side:String in SIDES:
		var l:Dictionary=c.ledger[side]
		l.eat=float(l.eat)+dt/EAT
		if l.eat>=1.0:
			l.eat-=1.0
			if l.store>0: l.store-=1
	if c.retreat>0.0:
		c.retreat=maxf(0.0,float(c.retreat)-dt)
		if c.retreat<=0.0:
			c.red.leg='rest'
			c.red.t=REST.red
			c.red.u=0.0
			c.returned=true
	if not live: c.black.escort=false
	move(s,c,'black',dt,live)
	move(s,c,'red',dt,live)
	if c.arm>0.0:
		c.arm=maxf(0.0,float(c.arm)-dt) if live and can_raid(s,c) else 0.0
	Envoy.step(s,c,dt,live)
	if live: witness(s,c)

static func move(s:Variant,c:Dictionary,side:String,dt:float,live:bool)->void:
	var v:Dictionary=c[side]
	var path:=way(side,v.route)
	var pace:float=SPEED_RAIN if s.rain() else SPEED
	match v.leg:
		'off': return
		'rest':
			v.t=maxf(0.0,float(v.t)-dt)
			if v.t<=0.0 and c.ledger[side].store<STORE_MAX: depart(c,side,false)
		'out':
			if v.escort and s.p.distance_to(pos(c,side))>ESCORT_R: return
			v.u=minf(length(path),float(v.u)+dt*pace)
			if v.u>=length(path): arrive(s,c,side,live)
		'wait':
			v.t=maxf(0.0,float(v.t)-dt)
			if c.turn!=other(side) or v.t<=0.0: arrive(s,c,side,live)
		'draw':
			v.t=maxf(0.0,float(v.t)-dt)
			if v.t<=0.0: collect(c,side)
		'guard':
			v.t=maxf(0.0,float(v.t)-dt)
			if v.t<=0.0: v.leg='back'
		'back':
			v.u=maxf(0.0,float(v.u)-dt*pace)
			if v.u<=0.0: deliver(c,side)

static func depart(c:Dictionary,side:String,escort:bool)->void:
	var v:Dictionary=c[side]
	v.leg='out'
	v.u=0.0
	v.t=0.0
	v.escort=escort
	if side=='black': v.route=c.route
	else:
		# The reds choose the leaf route from their last returned scout report, or rain-filled cistern after envoy returns.
		v.route='leaf' if c.envoy.choice=='cistern' and c.envoy.phase=='done' and (bool(c.leaf_known) or c.envoy.full) else 'open'

static func arrive(s:Variant,c:Dictionary,side:String,live:bool)->void:
	var v:Dictionary=c[side]
	var ridge:bool=v.route!='open'
	if not ridge:
		if c.terms in PEACE:
			var yields:bool=side=='black' and stance(c)=='ally'
			if c.turn==other(side) and not yields and (v.leg!='wait' or v.t>0.0):
				if v.leg!='wait':
					v.leg='wait'
					v.t=TURN_WAIT
				return
			c.turn=other(side)
		elif contested(c,other(side)):
			clash(s,c,side,live)
			return
	v.leg='draw'
	v.t=DRAW_T

# Drawing takes time at the mouth; the stock may be gone by the end, which is the finite contest itself.
static func collect(c:Dictionary,side:String)->void:
	var v:Dictionary=c[side]
	if v.route=='leaf':
		# Red-only reservation. No spring stock, turn or dispute ever changes here.
		if c.envoy.full:
			c.envoy.full=false
			c.envoy.served+=1
			c.thirsty=false
			v.load=1
		else:
			c.leaf_known=false
			c.ledger.red.dry+=1
			c.thirsty=true
		v.leg='back'
		return
	if side=='red': c.thirsty=c.sap==0
	if c.ledger[side].store>=STORE_MAX:
		v.leg='back'
		return
	if c.sap>0 and v.load==0:
		c.sap-=1
		v.load=1
		c.last=side
	elif v.load==0:
		c.ledger[side].dry+=1
		if side=='red' and c.last=='black': c.tension=minf(100.0,float(c.tension)+6.0)
		if c.terms=='none' and c.tension>=FEUD: c.terms='feud'
	if side=='red' and c.terms=='feud':
		v.leg='guard'
		v.t=GUARD_T
	else: v.leg='back'

static func deliver(c:Dictionary,side:String)->void:
	var v:Dictionary=c[side]
	var l:Dictionary=c.ledger[side]
	if v.load>0:
		l.store=mini(STORE_MAX,int(l.store)+1)
		l.trips+=1
		c.influence=clampf(float(c.influence)+(0.08 if side=='black' else -0.08),-1.0,1.0)
	v.load=0
	v.u=0.0
	v.escort=false
	v.leg='rest'
	if side=='red': v.route='open'
	v.t=REST[side]

static func clash(s:Variant,c:Dictionary,side:String,live:bool)->void:
	var black:Dictionary=c.black
	var wins:bool=live and black.escort and s.p.distance_to(pos(c,'black'))<ESCORT_R+1.0
	var lose:='red' if wins else 'black'
	var loser:Dictionary=c[lose]
	c.clashes+=1
	c.scars=mini(8,int(c.scars)+1)
	c.tension=minf(100.0,float(c.tension)+25.0)
	c.influence=clampf(float(c.influence)+(0.12 if wins else -0.12),-1.0,1.0)
	c.ledger[lose].lost+=1
	loser.load=0
	loser.leg='back'
	loser.t=0.0
	if wins and live: c.standing=maxi(-3,int(c.standing)-1)
	if c.terms=='none' and c.tension>=FEUD: c.terms='feud'
	if side!=lose:
		c[side].leg='draw'
		c[side].t=DRAW_T
	if live and s.at(SOUTH,12.0):
		s.fact('cv_clash')
		s.say('cv_won' if wins else 'cv_lost','web')
	# A beaten rival with an empty larder withdraws, then comes back later with a clean slate instead of a forever war.
	if wins and c.terms=='feud' and int(c.ledger.red.store)<=1:
		c.terms='none'
		c.tension=35.0
		c.retreat=RETREAT
		c.routs+=1
		c.turn=''
		var red:Dictionary=c.red
		red.leg='off'
		red.u=0.0
		red.load=0
		if live: s.fact('cv_rout')

static func witness(s:Variant,c:Dictionary)->void:
	var marks:=[[POST,3.0,0,'cv_hook'],[SPRING,6.0,1,'cv_spring'],[STONE,5.0,2,'cv_stone'],[GAP,4.0,3,'cv_gap'],[RED_HOME,5.0,4,'']]
	for m:Array in marks:
		if s.at(m[0],m[1]):
			if (int(c.seen)&(1<<int(m[2])))==0:
				c.seen=int(c.seen)|(1<<int(m[2]))
				s.dirty=true
			if m[3]!='': s.fact(m[3])
	if s.at(SPRING,6.0):
		if c.sap==0: s.fact('cv_dry')
		if c.scars>0: s.fact('cv_scars')
	if s.at(STONE,5.0) or (c.red.leg!='off' and s.at(pos(c,'red'),4.5)):
		if c.observed!=c.terms:
			c.observed=c.terms
			s.dirty=true
		if c.terms=='feud': s.fact('cv_feud')
	if c.black.leg=='rest' and c.ledger.black.store>1 and s.at(BLACK_HOME,4.0): s.fact('cv_pantry')
	if c.returned and c.red.leg!='off' and s.at(pos(c,'red'),7.0):
		c.returned=false
		s.fact('cv_return')
		s.dirty=true

# ---- player choices --------------------------------------------------------------------------------------------------
static func near_red(s:Variant,c:Dictionary)->bool:
	return c.red.leg!='off' and s.at(pos(c,'red'),REACH)

static func rounds(c:Dictionary)->int:
	return int(c.ledger.red.trips)+int(c.ledger.red.dry)

static func need(c:Dictionary)->bool:
	return c.terms in PEACE and rounds(c)>c.gift_trip and (c.thirsty or c.ledger.red.store<=1) and c.ledger.red.store+c.red.load<STORE_MAX

static func can_raid(s:Variant,c:Dictionary)->bool:
	return c.terms in PEACE and c.sap>0 and s.cargo=='' and s.at(NORTH,1.55)

static func action(s:Variant)->String:
	var c:Dictionary=s.atlas.council
	if s.inside and not s.deep and s.zone==0 and s.at(s.STORE,2.0) and s.cargo=='' and c.ledger.black.store>1: return 'cv_supply'
	if not here(s): return ''
	var mission:=Envoy.action(s,c.envoy)
	if mission!='': return mission
	if can_raid(s,c): return 'cv_seize_confirm' if c.arm>0.0 else 'cv_seize'
	if c.black.leg=='rest' and s.at(pos(c,'black'),REACH) and s.cargo=='': return 'cv_escort'
	if near_red(s,c) or (c.terms=='feud' and s.at(STONE,REACH)):
		var space:bool=c.ledger.red.store+c.red.load<STORE_MAX
		if c.red.route=='leaf' and c.red.leg in ['out','draw']: space=c.ledger.red.store+1<STORE_MAX
		if c.terms=='feud' and s.cargo in FOOD and space: return 'cv_mend'
		if space and need(c) and s.cargo in FOOD: return 'cv_relief'
		if c.terms=='none' and near_red(s,c):
			if s.cargo in FOOD and space: return 'cv_offer'
			if s.share: return 'cv_talk'
	if c.ridge<2 and s.at(GAP,REACH) and s.cargo=='' and s.energy>=CLEAR_COST: return 'cv_clear'
	if c.ridge>=2 and s.at(POST,REACH): return 'cv_direct' if c.route=='ridge' else 'cv_ridge'
	return ''

static func act(s:Variant,key:String)->void:
	if key=='' or key!=action(s): return
	var c:Dictionary=s.atlas.council
	if key.begins_with('ev_'):
		Envoy.act(s,c,key)
		return
	if key in ['cv_offer','cv_relief','cv_mend']:
		c.ledger.red.store+=1
		c.thirsty=false
		s.cargo=''
	if key in ['cv_offer','cv_talk','cv_relief','cv_mend']:
		c.gift_trip=rounds(c)
	match key:
		'cv_supply':
			c.ledger.black.store-=1
			c.supplied+=1
			c.influence=clampf(float(c.influence)+0.05,-1.0,1.0)
			s.stocks+=1
			s.fact('cv_pantry')
			s.say('cv_supplied','chime')
		'cv_relief':
			c.standing=mini(3,int(c.standing)+1)
			c.tension=maxf(0.0,float(c.tension)-10.0)
			c.influence=clampf(float(c.influence)-0.05,-1.0,1.0)
			s.fact('cv_helped')
			if stance(c)=='ally': s.fact('cv_ally')
			s.say('cv_ally' if stance(c)=='ally' else 'cv_helped','chime')
		'cv_seize':
			c.arm=CONFIRM
			s.say('cv_warning','web')
		'cv_seize_confirm':
			c.arm=0.0
			c.sap-=1
			c.terms='feud'
			c.tension=90.0
			c.turn=''
			c.standing=clampi(mini(-1,int(c.standing)-2),-3,3)
			s.cargo='crumb'
			s.fact('cv_breach')
			s.say('cv_breach','web')
		'cv_escort':
			depart(c,'black',true)
			s.fact('cv_hook')
			s.say('cv_escorting','chime')
		'cv_offer','cv_talk':
			c.terms='split'
			c.turn=''
			c.standing=mini(3,int(c.standing)+1)
			c.tension=maxf(0.0,float(c.tension)-20.0)
			s.fact('cv_pact')
			s.say('cv_pact','chime')
		'cv_mend':
			if c.red.leg=='guard': c.red.leg='back'
			c.terms='mended'
			c.turn=''
			c.standing=mini(3,int(c.standing)+1)
			c.tension=20.0
			s.fact('cv_mended')
			s.say('cv_mended','chime')
		'cv_clear':
			s.energy=maxf(0.0,float(s.energy)-CLEAR_COST)
			c.ridge+=1
			if c.ridge>=2:
				s.fact('cv_opened')
				s.say('cv_opened','chime')
			else: s.say('cv_push','pop')
		'cv_ridge','cv_direct':
			c.route='ridge' if key=='cv_ridge' else 'open'
			s.say('cv_set_'+c.route,'pop')
	if key in ['cv_offer','cv_talk','cv_mend','cv_seize_confirm','cv_relief']: c.observed=c.terms
	s.dirty=true

static func hint(s:Variant)->String:
	if not here(s): return ''
	var c:Dictionary=s.atlas.council
	var black:Dictionary=c.black
	if can_raid(s,c): return 'cv_warning'
	var border:=Envoy.hint(s,c.envoy)
	if border!='': return border
	if s.at(BLACK_HOME,3.0) and c.ledger.black.store>1: return 'cv_pantry'
	if black.escort and black.leg=='out':
		return 'cv_wait' if s.p.distance_to(pos(c,'black'))>ESCORT_R else 'cv_escorting'
	if black.leg=='rest' and s.at(pos(c,'black'),3.0): return 'cv_escort_hint'
	if c.red.leg!='off' and s.at(pos(c,'red'),4.5):
		if need(c): return 'cv_thirst'
		if c.ledger.red.store+c.red.load>=STORE_MAX and s.cargo in FOOD: return 'cv_full'
		if c.terms=='feud': return 'cv_mend_hint' if s.cargo in FOOD else 'cv_feud'
		if c.terms=='none': return 'cv_offer_hint' if (s.cargo in FOOD or s.share) else 'cv_need'
		return 'cv_ally' if stance(c)=='ally' else 'cv_turns'
	if c.ridge<2 and s.at(GAP,4.0): return 'cv_gap'
	if s.at(POST,3.0): return 'cv_route_hint' if c.ridge>=2 else 'cv_hook'
	if s.at(SPRING,6.0): return 'cv_dry' if c.sap==0 else 'cv_spring'
	if s.at(STONE,5.0):
		if c.retreat>0.0: return 'cv_rout'
		return 'cv_stone_'+str(c.terms)
	return ''

# Line for the stone's sign; uses only the state the stone itself displays (ledger marks scratched by both colonies).
static func ledger_line(c:Dictionary,ar:bool)->String:
	var b:Dictionary=c.ledger.black
	var r:Dictionary=c.ledger.red
	if ar: return 'السود %d · الحمر %d · الرحيق %d/%d' % [b.store,r.store,c.sap,SAP_MAX]
	return 'Black %d · Red %d · Sap %d/%d' % [b.store,r.store,c.sap,SAP_MAX]
