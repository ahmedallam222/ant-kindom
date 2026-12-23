extends RefCounted
const Tunnel=preload('res://src/Tunnel.gd')
# The cavern is a separate physical layer. Only the three mouths connect it to the surface.
const NEST:=Vector2(-4.55,-2.65)
const LAKE:=Vector2(45,-16.8)
const WEST:=Vector2(-22,0)
const EAST:=Vector2(22,0)
const SHAFT:=Vector2(-18,11)
const GATE:=Vector2(0,-7.65)
const ARCHIVE:=Vector2(0,-12)
const KNOT:=Vector2(0,10)
const FARM:=Vector2(17,9)
const VENT:=Vector2(17,-10)
const SEAL:=Vector2(21,-6)
const SHELL:=Vector2(-15,5)
const NURSE_ROUTE:=[Vector2(-15,5),Vector2(-15,10),Vector2(-4,10),Vector2(0,10),Vector2(0,5),Vector2(0,-6.3),Vector2(0,-12)]
const PATROL:=[Vector2(4,5),Vector2(-4,4),Vector2(-3,-4),Vector2(4,-4)]
const DUR:={'patrol':4.0,'listen':0.44,'chase':3.15,'warn':0.85,'strike':0.38,'recover':2.1}
const SOLID:=[Rect2(-11.25,-7.25,3.5,14.5),Rect2(7.75,-7.25,3.5,14.5),Rect2(-6.42,-16,0.84,8.45),Rect2(5.58,-16,0.84,8.45),Rect2(-6.3,-8.5,4.65,1.0),Rect2(1.65,-8.5,4.65,1.0)]
const DOOR:=Rect2(-1.66,-8.5,3.32,1.0)
const GUIDE:=[Vector2(-18,11),Vector2(-14,10),Vector2(-9,10),Vector2(0,10),Vector2(9,10),Vector2(17,9),Vector2(21,4),Vector2(22,0)]
const SPOTS:={'d_shaft':SHAFT,'d_west':WEST,'d_east':EAST,'d_root':KNOT,'d_gate':GATE,'d_farm':FARM,'d_archive':ARCHIVE,'d_shell':SHELL,'d_vent':VENT,'d_resin':SEAL}
static func make() -> Dictionary:
	return {'opened':false,'digs':0,'fixed':false,'vent':'none','harvest':0.72,'farm_clock':0.0,'nursery':false,'nurse':SHELL,'nurse_i':1,'nurse_goal':'search','nurse_wait':0.0,'detour':[],'avoided':0,'last_seen':Vector2.ZERO,'guide':false,'nurse_help':false,'nurse_spoke':false,'hunter':Vector2(3,2),'aim':Vector2(4,5),'heading':Vector2.UP,'phase':'patrol','age':0.0,'patrol':0,'cool':0.0,'wave':0.0,'origin':Vector2.ZERO,'power':0.0,'kind':'','lock':0.0,'mistakes':0,'light_time':0.0,'moved':0.0,'last_safe':SHAFT,'mask':{},'sneak':false,'rings':false,'ring_owner':'','hints':false,'seen':false,'seed_at':Vector2.ZERO,'seed_timer':0.0,'delivered':0,'runner':SHAFT,'leg':1,'trip':'idle','parcel':false,'loads':0,'rest':0.0,'notified':false,'evidence':[],'grace':0.0,'history':[],'clock':0.0,'tunnel':Tunnel.make()}

static func valid(q:Vector2,d:Dictionary) -> bool:
	if Tunnel.inside(q): return Tunnel.open(d)
	if absf(q.x)>25.55 or absf(q.y)>15.55: return false
	for block:Rect2 in SOLID:
		if block.has_point(q): return false
	return d.opened or not DOOR.has_point(q)

static func segment(a:Vector2,b:Vector2,d:Dictionary) -> bool:
	var n:=maxi(1,ceili(a.distance_to(b)*3))
	for i in range(1,n+1):
		if not valid(a.lerp(b,float(i)/n),d): return false
	return true

static func slide(a:Vector2,b:Vector2,d:Dictionary) -> Vector2:
	if valid(b,d): return b
	var v:=Vector2(a.x,b.y)
	if valid(v,d): return v
	v=Vector2(b.x,a.y)
	return v if valid(v,d) else a

static func acoustic(q:Vector2) -> bool:
	return absf(q.x)<7.62 and q.y>=-7.45 and q.y<8.6

static func action(s:Variant) -> String:
	var d:Dictionary=s.den
	if s.at(WEST,2): return 'out_west'
	if s.at(EAST,2): return 'out_east'
	if s.at(SHAFT,1.8): return 'out_nest'
	if s.at(GATE,2.1) and not d.opened: return 'excavate' if s.cargo=='' else 'drop'
	if s.at(ARCHIVE,2.2) and not d.nursery: return 'inspect'
	if s.at(KNOT,2.05) and not d.fixed: return 'mend'
	if s.at(VENT,1.95) and d.vent!='open': return 'uncover'
	if s.at(SEAL,1.95) and d.vent!='sealed': return 'stopper'
	if s.at(FARM,2.35) and s.cargo=='': return 'gather' if d.harvest<=0.76 else 'check_farm'
	if s.at(d.nurse,1.85) and segment(s.p,d.nurse,d) and not d.nurse_spoke: return 'ask_nurse'
	if s.at(SHELL,1.85) and not s.known.has('shell_trail'): return 'read_shell'
	if s.cargo=='seed' and acoustic(s.p): return 'roll_seed'
	if s.cargo!='': return 'drop'
	var idx:int=s.item_index()
	if idx>=0: return 'pick_'+str(s.items[idx].kind)
	return 'look'

static func record(s:Variant,what:String,who:String) -> void:
	var d:Dictionary=s.den
	d.history.append([what,who,s.seconds])
	if d.history.size()>24: d.history.pop_front()
	s.dirty=true

static func portal(s:Variant,k:String) -> void:
	var d:Dictionary=s.den
	var down:=k.begins_with('down')
	s.inside=k=='out_nest'
	s.deep=down
	s.sense=false
	s.velocity=Vector2.ZERO
	s.roll=0.0
	s.held=false
	s.face=Vector2.UP
	d.sneak=false
	match k:
		'down_nest': s.p=SHAFT+Vector2(1.85,0)
		'down_west': s.p=WEST+Vector2(2.15,0)
		'down_east': s.p=EAST-Vector2(2.15,0)
		'out_nest': s.p=NEST+Vector2(2,0)
		'out_west': s.p=s.CRYSTAL+Vector2(0,2.45)
		'out_east': s.p=LAKE+Vector2(0,-2.3)
	if down:
		s.face=Vector2.LEFT if k=='down_east' else Vector2.RIGHT
		d.last_safe=s.p
		d.seen=true
		var landmark: String={'down_west':'d_west','down_east':'d_east','down_nest':'d_shaft'}[k]
		if not s.known.has(landmark): s.known.append(landmark)
		d.grace=2.0
		s.say('under','echo_sfx')
	else:
		s.say('nest' if s.inside else ('return_lake' if k=='out_east' else 'return_garden'))
	s.dirty=true

static func act(s:Variant,k:String) -> void:
	var d:Dictionary=s.den
	match k:
		'excavate':
			if s.bite>0.01: return
			s.bite=0.42
			d.digs+=2 if s.sense or s.known.has('shell_trail') else 1
			noise(s,s.p,11.0,'dig')
			if d.digs>=3:
				d.opened=true
				record(s,'door','player')
				s.fact('gate_clear')
			else: s.say('hollow','echo_sfx')
		'inspect':
			d.nursery=true
			s.fact('brood_secret')
			record(s,'nursery','player')
		'mend':
			d.fixed=true
			s.fact('root_mended')
			record(s,'root','player')
		'uncover','stopper':
			d.vent='open' if k=='uncover' else 'sealed'
			record(s,d.vent,'player')
			s.fact('air_open' if k=='uncover' else 'air_sealed')
			if s.notice not in ['air_open','air_sealed']: s.say('air_open' if k=='uncover' else 'air_sealed')
		'gather':
			d.harvest=minf(1.0,d.harvest+0.24)
			s.cargo='fungus'
			s.say('feed_home')
		'check_farm': s.say('dry_farm')
		'ask_nurse':
			d.nurse_spoke=true
			s.fact('nurse_said')
		'read_shell': s.fact('shell_trail')
		'roll_seed':
			var end:Vector2=s.p
			for i in 28:
				var nxt:Vector2=end+s.face*0.26
				if not acoustic(nxt) or not valid(nxt,d): break
				end=nxt
			d.seed_at=end
			d.seed_timer=2.8
			s.cargo=''
			noise(s,end,16.0,'seed')
			s.say('noise_seed','echo_sfx')
		'look':
			s.sense=not s.sense
			s.say('under_sense' if s.sense else 'normal')
		'drop': s.drop()
		_:
			if k.begins_with('pick_'):
				var idx:int=s.item_index()
				if idx>=0 and s.cargo=='': s.cargo=s.items.pop_at(idx).kind
			elif k.begins_with('out_'): portal(s,k)

static func phase(d:Dictionary,key:String) -> void:
	d.phase=key
	d.age=0.0

static func noise(s:Variant,at:Vector2,power:float,kind:String) -> void:
	var d:Dictionary=s.den
	if d.lock>0 and kind=='foot': return
	d.wave=1.0
	d.origin=at
	d.power=power
	d.kind=kind
	d.light_time=1.45
	if d.phase in ['warn','strike','recover'] or not acoustic(at) or not segment(d.hunter,at,d): return
	if d.hunter.distance_to(at)>power: return
	d.aim=at
	if kind=='seed': d.lock=2.35
	if d.phase=='patrol': phase(d,'listen')

static func predator(s:Variant,dt:float,live:bool) -> void:
	var d:Dictionary=s.den
	d.age+=dt
	d.wave=maxf(0,d.wave-dt)
	d.lock=maxf(0,d.lock-dt)
	d.cool=maxf(0,d.cool-dt)
	d.light_time=maxf(0,d.light_time-dt)
	d.seed_timer=maxf(0,d.seed_timer-dt)
	d.grace=maxf(0,d.grace-dt)
	var old:Vector2=d.hunter
	if live and d.grace==0 and d.cool==0 and acoustic(s.p) and s.velocity.length()>1.8:
		d.cool=0.44
		noise(s,s.p,13.0 if s.velocity.length()>4.4 else 7.4,'foot')
	match d.phase:
		'patrol':
			var dest:Vector2=PATROL[d.patrol]
			d.hunter=old.move_toward(dest,1.12*dt)
			if d.hunter==dest: d.patrol=(d.patrol+1)%4
		'listen':
			if d.age>=DUR.listen: phase(d,'chase')
		'chase':
			d.hunter=old.move_toward(d.aim,dt*5.95)
			if d.hunter.distance_to(d.aim)<1.35:
				phase(d,'warn')
				if live and s.at(d.hunter,8): s.say('warning','croak')
			elif d.age>DUR.chase: phase(d,'recover')
		'warn':
			if d.age>=DUR.warn:
				phase(d,'strike')
				d.rings=false
		'strike':
			if not d.rings and d.age>=0.15:
				d.rings=true
				if live and s.at(d.aim,1.48) and segment(d.hunter,s.p,d) and s.injury<=0 and s.roll<=0 and d.grace<=0:
					s.hp-=30
					s.injury=2.4
					s.say('bitten','web')
					if s.hp<=0:
						if s.has_method('note_faint'): s.note_faint()
						s.drop()
						s.p=d.last_safe
						s.hp=100
						s.velocity=Vector2.ZERO
						s.say('sheltered')
						s.dirty=true
				else:
					d.mistakes+=1
					if live and s.at(d.hunter,9) and d.kind=='seed': s.fact('trick')
			if d.age>=DUR.strike: phase(d,'recover')
		'recover':
			if d.age>=DUR.recover:
				if d.mistakes>=2:
					d.patrol=(d.patrol+2)%4
					d.mistakes=0
				phase(d,'patrol')
	var toward:Vector2=d.hunter-old if d.phase=='patrol' else d.aim-d.hunter
	if toward.length()>0.001: d.heading=toward.normalized()
	d.moved=old.distance_to(d.hunter)/maxf(dt,0.001)

static func nurse(s:Variant,dt:float,live:bool) -> void:
	var d:Dictionary=s.den
	if d.nurse_goal=='rest': return
	var cur:Vector2=d.nurse
	var danger:bool=cur.distance_to(d.hunter)<4.2 and segment(cur,d.hunter,d)
	if not d.detour.is_empty():
		d.nurse_goal='guide'
		var via:Vector2=d.detour.front()
		d.nurse=cur.move_toward(via,dt*2.08)
		if d.nurse==via: d.detour.pop_front()
		return
	if danger and d.nurse_i>=4 and d.nurse_i<=5 and d.avoided==0:
		d.last_seen=d.hunter
		d.avoided+=1
		var flank:float=-6.65 if d.hunter.x>0 else 6.65
		d.detour=[Vector2(0,9.5),Vector2(flank,9.5),Vector2(flank,-6.3),Vector2(0,-6.3)]
		d.nurse_i=5
		d.nurse_goal='shelter'
		d.nurse_wait=1.8
		d.nurse=cur.move_toward(Vector2(0,9.5),dt*2.5)
		return
	d.nurse_wait=maxf(0,d.nurse_wait-dt)
	if d.nurse_wait>0: return
	if d.nurse_i==5 and not d.opened and cur.distance_to(NURSE_ROUTE[5])<0.19:
		d.nurse_goal='dig'
		d.clock+=dt
		if d.clock>=2.8:
			d.opened=true
			d.nurse_help=true
			record(s,'door','nurse')
			if live and s.at(cur,6): s.fact('opened_by_nurse')
		return
	d.nurse_goal='guide' if d.fixed else 'search'
	var target:Vector2=NURSE_ROUTE[d.nurse_i]
	d.nurse=cur.move_toward(target,dt*1.67)
	if d.nurse==target:
		if d.nurse_i==5 and not d.opened:
			d.nurse_goal='dig'
		elif d.nurse_i==6:
			d.nurse_goal='rest'
			record(s,'arrival','nurse')
		elif d.nurse_i==2 and not d.fixed:
			d.nurse_i=1
			d.nurse_wait=1.4
		elif d.nurse_i==1 and not d.fixed and cur.x> -14.99: d.nurse_i=0
		else: d.nurse_i+=1

# A supplier is assigned only after proof arrives at home. Return empty if the player takes the last crop.
static func supply(s:Variant,dt:float,live:bool) -> void:
	var d:Dictionary=s.den
	if d.delivered<1 or not (d.fixed or d.trip!='idle' or Tunnel.worker_ok(d)): return
	if d.trip=='idle':
		d.rest=maxf(d.rest-dt,0.0)
		if d.rest>0 or s.stocks>=30: return
		Tunnel.begin(d,GUIDE)
		if not d.fixed and not d.tunnel.haul: return
		d.trip='out'
		d.leg=1
	if d.tunnel.haul and d.tunnel.wet: return
	var target:Vector2=Tunnel.path(d,GUIDE)[d.leg]
	d.runner=d.runner.move_toward(target,dt*(1.83 if d.parcel else 2.43))
	if live and s.at(d.runner,4.25) and segment(s.p,d.runner,d): s.fact('runner_seen')
	if d.runner!=target: return
	if d.trip=='out':
		if d.leg==5:
			d.parcel=d.harvest<=0.76
			if d.parcel: d.harvest=minf(1.0,d.harvest+.24)
			d.trip='back'
			d.leg=4
		else: d.leg+=1
	elif d.leg==0:
		if d.parcel and s.stocks>=30:
			d.trip='hold'
			return
		if d.parcel:
			s.stocks+=1
			d.loads+=1
			d.parcel=false
			record(s,'delivery','supplier')
		d.trip='idle'
		d.rest=6.0
	else: d.leg-=1

static func step(s:Variant,dt:float,live:bool) -> void:
	var d:Dictionary=s.den
	if not d.seen and not live: return
	var growth:float=0.0
	if d.vent=='open': growth=0.008 if s.rain() else 0.014
	elif d.vent=='sealed': growth=0.019 if s.rain() else 0.004
	elif s.drained: growth=0.003
	if s.atlas.bell=='a_valve' and s.rain() and not s.drained:
		growth+=0.006
		if live and s.at(FARM,3.2): s.fact('a_watered')
	d.harvest=clampf(d.harvest-dt*growth,0,1)
	Tunnel.step(s,dt,live)
	predator(s,dt,live)
	nurse(s,dt,live)
	supply(s,dt,live)
	if not live: return
	var cell:=Vector2i(floori(s.p.x/2.0),floori(s.p.y/2.0))
	d.mask[cell]=true
	for k:String in SPOTS:
		if not s.known.has(k) and s.at(SPOTS[k],3.45) and segment(s.p,SPOTS[k],d): s.fact(k)
	if s.at(GATE,3.5) and not d.opened: s.fact('d_gate')
	if s.at(d.hunter,6) and segment(s.p,d.hunter,d): s.fact('blind')
	if s.at(d.nurse,3) and d.nurse_goal=='rest': s.fact('nurse_return')
	if s.at(GATE,3.5) and d.nurse_help: s.fact('opened_by_nurse')
	if s.at(SHAFT,2) or s.at(WEST,2) or s.at(EAST,2): d.last_safe=s.p
	if d.nursery and s.known.has('mark') and (d.nurse_spoke or s.known.has('shell_trail')): s.fact('linked')
