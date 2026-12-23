extends RefCounted
# Z5 SCRAP YARD logic (A17 carried can, A18 three suns, A19 dead clock, A20 market after rain).
# All state lives in s.yard (plain Dictionary, var_to_bytes-safe). Step runs also when away (live=false) and never
# touches s.p / hp / facts then. Coordinates are XZ (Vector2.y == world z).
const EXIT_G:=Vector2(0,14)
const EXIT_H:=Vector2(-21,0)
const EXIT_S:=Vector2(21,0)
const SAFE:=Vector2(0,10.6)
const PR:=0.42
const NODES:=[Vector2(-15,10),Vector2(5,-9),Vector2(14,4)]
const SHELT:=[Vector2(-10,3),Vector2(0.5,-6),Vector2(11,0)]
const WATCH:=Vector2(-3,-13.6)
const GEAR:=Vector2(-9.5,-3.4)
const TOOTH:=Vector2(-10.6,-6.4)
const LEVER:=Vector2(-5.8,-4.5)
const HATCH:=Vector2(-13.1,-4.6)
const CORE:=Vector2(13.5,-9.4)
const COVER:=Vector2(14.5,-3.6)
const PAPER:=Vector2(13.1,-5.8)
const RS:=Vector2(18.5,12.5)
const MK:=[Vector2(9,6),Vector2(-8,8.5)]
const FIB:=[Vector2(-4,5),Vector2(-16,4),Vector2(3,-1)]
const PUD:=Vector2(6,6)
const PUDR:=6.5
const DEMAND:=['crumb','sugar','fungus']
const SUN_C:=Vector2(14,-8)
const ORBIT:=[5.4,7.2,3.4]
const PHASE:=[0.0,2.1,4.2]
const OMEGA:=0.09
const MAIN:=[Vector2(-14,-8),Vector2(-10.6,-6.4),Vector2(-7.5,-8.5),Vector2(-5.2,-10.0)]
const ALT:=[Vector2(-14,-8),Vector2(-14,-12.5),Vector2(-9,-14),Vector2(-5.2,-10.0)]
const SPOTS:Dictionary={'y_can':Vector2(-15,10),'y_clock':Vector2(-3,-9.6),'y_glass':Vector2(13.5,-9.4),'y_market':Vector2(9,6),'y_source':Vector2(18.5,12.5)}
const CIRC:=[Vector3(18.5,12.5,0.75),Vector3(8.2,-3.5,0.55),Vector3(10.5,-2.2,0.45),Vector3(18.5,-5,0.6),Vector3(19.5,-12.5,0.5),Vector3(8,-9,0.5),Vector3(15,-14.6,0.5)]
const BOX:=[Rect2(-14,-3.65,0.4,0.5),Rect2(-12.6,-3.65,1.8,0.5),Rect2(-8.2,-3.65,3.2,0.5),Rect2(9.75,-12.25,0.5,5.75),Rect2(10,-12.25,7,0.5),Rect2(10,-6.75,2.4,0.5),Rect2(13.8,-6.75,3.2,0.5),Rect2(16.75,-12.25,0.5,2.25),Rect2(16.75,-8.6,0.5,2.1),Rect2(-5.7,-16,5.4,3.8)]
const HATCH_BOX:=Rect2(-13.6,-3.65,1.0,0.5)
const PAPER_BOX:=Rect2(12.4,-6.75,1.4,0.5)
const GEAR_BOX:=Rect2(-10.8,-3.65,2.6,0.5)

static func make() -> Dictionary:
	return {'t':0.0,'flood':0.0,'dry':0.0,'cn':0,'cs':'idle','ct':40.0,'ck':0.0,'res':'home','res_t':0.0,'warned':false,'rides':false,'off':Vector2(0.4,0.8),'grip':false,'jolted':false,'moves':0,'thread':0.0,'gt':0.0,'gear':'run','tooth':false,'helped':false,'grudge':false,'hatch':false,'rp':0.0,'gift':false,'mk':0,'demand':0,'watched':false,'credit':0,'fib':[0.0,0.0,0.0],'fibers':0,'deals':0,'tr':Vector2(9,6),'ts':'stall','tt':0.0,'tail':0.0,'cut':false,'cover':0,'heat':0.0,'fly':0.0,'first':false}

static func dark(t:float) -> float:
	var ph:=fmod(t,240.0)
	return clampf((ph-146.0)/8.0,0.0,1.0)*(1.0-clampf((ph-232.0)/8.0,0.0,1.0))

static func glint(t:float,k:int) -> Vector2:
	var a:float=float(PHASE[k])+OMEGA*t
	var r:float=ORBIT[k]
	return SUN_C+Vector2(cos(a)*r,sin(a)*r*0.8)

static func hot_on(y:Dictionary,t:float,k:int) -> bool:
	return dark(t)<0.5 and k!=int(y.cover)

static func fly(t:float) -> Vector2:
	return SUN_C+Vector2(7.5*sin(0.23*t),4.5*sin(0.17*t+1.0))

static func fly_shadow(t:float) -> Vector2:
	return fly(t)+Vector2(1.7,0.9)

static func can_pos(y:Dictionary) -> Vector2:
	var a:Vector2=NODES[int(y.cn)]
	if y.cs!='lift': return a
	var b:Vector2=NODES[(int(y.cn)+1)%NODES.size()]
	var k:float=clampf(float(y.ck),0.0,1.0)
	return a.lerp(b,k*k*(3.0-2.0*k))

static func can_height(y:Dictionary) -> float:
	return 3.4*sin(PI*clampf(float(y.ck),0.0,1.0)) if y.cs=='lift' else 0.0

static func mouth(y:Dictionary) -> Vector2:
	return can_pos(y)+Vector2(0,2.35)

static func thread_foot(y:Dictionary) -> Vector2:
	return can_pos(y)+Vector2(-2.4,1.1)

static func stall(y:Dictionary) -> Vector2:
	return MK[int(y.mk)]

static func gear_phase(y:Dictionary) -> String:
	if y.gear!='run': return 'rest'
	var g:float=y.gt
	return 'rest' if g<6.0 else ('warn' if g<7.5 else 'turn')

static func route(y:Dictionary) -> Array:
	return ALT if y.grudge else MAIN

static func route_len(pts:Array) -> float:
	var l:=0.0
	for i in range(1,pts.size()):
		var a:Vector2=pts[i-1]
		l+=a.distance_to(pts[i])
	return l

static func route_at(pts:Array,u:float) -> Vector2:
	var rest:=u
	for i in range(1,pts.size()):
		var a:Vector2=pts[i-1]
		var b:Vector2=pts[i]
		var l:=a.distance_to(b)
		if rest<=l: return a.lerp(b,rest/maxf(l,0.001))
		rest-=l
	return pts[pts.size()-1]

# Roach i of the convoy: position and whether it carries a seed (walking toward the watch).
static func roach(y:Dictionary,i:int) -> Dictionary:
	var pts:Array=route(y)
	var l:=route_len(pts)
	var u:float=maxf(0.0,float(y.rp)-i*0.8)
	var m:=fposmod(u,2.0*l)
	return {'at':route_at(pts,m if m<l else 2.0*l-m),'load':m<l}

static func jam_stop() -> float:
	var a:Vector2=MAIN[0]
	return a.distance_to(TOOTH)

static func turning(y:Dictionary) -> bool:
	return gear_phase(y)=='turn'

static func resolve(y:Dictionary,q:Vector2) -> Vector2:
	var circles:Array=CIRC.duplicate()
	var c:=can_pos(y)
	if not y.rides and y.cs!='lift': circles.append(Vector3(c.x,c.y,2.1))
	var m:Vector2=stall(y)
	circles.append(Vector3(m.x,m.y,0.95))
	if int(y.mk)==1: circles.append(Vector3(MK[0].x,MK[0].y,0.5))
	var boxes:Array=BOX.duplicate()
	if not y.hatch: boxes.append(HATCH_BOX)
	if not y.cut: boxes.append(PAPER_BOX)
	if turning(y): boxes.append(GEAR_BOX)
	for _i in 3:
		for o:Vector3 in circles:
			if o.z<=0.0: continue
			var d:=q-Vector2(o.x,o.y)
			var l:=d.length()
			var need:=o.z+PR
			if l<need: q=Vector2(o.x,o.y)+(d/l*need if l>0.0001 else Vector2(need,0))
		for r:Rect2 in boxes:
			var cp:=Vector2(clampf(q.x,r.position.x,r.end.x),clampf(q.y,r.position.y,r.end.y))
			var d:=q-cp
			var l:=d.length()
			if l>=PR: continue
			if l>0.0001: q=cp+d/l*PR
			else:
				var edges:=[q.x-r.position.x,r.end.x-q.x,q.y-r.position.y,r.end.y-q.y]
				var best:float=edges.min()
				if best==edges[0]: q.x=r.position.x-PR
				elif best==edges[1]: q.x=r.end.x+PR
				elif best==edges[2]: q.y=r.position.y-PR
				else: q.y=r.end.y+PR
	return Vector2(clampf(q.x,-23.0,23.0),clampf(q.y,-16.0,16.0))

static func move_to(s:Variant,q:Vector2) -> Vector2:
	var y:Dictionary=s.yard
	if y.rides:
		var c:=can_pos(y)
		return c+(q-c).limit_length(0.9)
	var from:Vector2=s.p
	if float(y.flood)>0.15 and from.distance_to(PUD)<PUDR:
		q=from+(q-from)*(1.0-0.5*minf(1.0,float(y.flood)))
	return resolve(y,q)

static func action(s:Variant) -> String:
	var y:Dictionary=s.yard
	var known:Array=s.known
	if y.rides:
		if y.cs!='idle' and not y.grip: return 'y_grip'
		return 'y_leave'
	if y.cs!='lift':
		if y.res=='home' and not y.warned and s.at(thread_foot(y),1.9): return 'y_warn'
		if s.at(mouth(y),1.7): return 'y_enter'
	if y.gear=='run' and not y.grudge and s.at(LEVER,1.5): return 'y_stall'
	if s.at(TOOTH,1.6) and (not y.tooth or y.gear=='jam'): return 'y_lift'
	if y.helped and y.tooth and not y.gift and s.at(HATCH,1.8) and not known.has('y_resin'): return 'y_take'
	if not y.cut and s.at(PAPER,1.6): return 'y_cut'
	if s.at(COVER,1.7): return 'y_cover'
	var st:=stall(y)
	if s.at(st,2.3) and not known.has('y_resin'):
		if s.cargo!='' or int(y.fibers)>=3: return 'y_trade'
		if not y.watched: return 'y_watch'
	if int(y.mk)==1 and s.at(MK[0],1.9) and not known.has('y_stale'): return 'y_read'
	if s.at(RS,2.5) and not known.has('y_resin') and (float(y.tail)>=5.0 or not known.has('y_source')): return 'y_taste'
	if s.cargo=='' and int(y.fibers)<3:
		for i in 3:
			if float(y.fib[i])<=0.0 and s.at(FIB[i],1.5): return 'y_pluck'
	return ''

static func act(s:Variant,k:String) -> void:
	var y:Dictionary=s.yard
	s.dirty=true
	match k:
		'y_enter':
			y.rides=true
			y.off=Vector2(0.3,0.9)
			s.p=can_pos(y)+y.off
			s.velocity=Vector2.ZERO
			s.say('y_in','pop')
		'y_grip':
			y.grip=true
			s.say('y_gripped','pop')
		'y_leave':
			var c:=can_pos(y)
			y.rides=false
			y.off=Vector2(0.3,0.9)
			s.p=resolve(y,c+Vector2(0,2.9 if y.cs!='idle' else 2.7))
			s.velocity=Vector2.ZERO
			if y.cs=='lift' and not y.grip: hurt(s,y,12.0,'y_fall')
			else: s.say('y_out','pop')
			y.grip=false
		'y_warn':
			y.warned=true
			y.res='fled'
			y.res_t=0.0
			y.thread=2.0
			s.fact('y_can_warn')
		'y_stall':
			y.gear='jam'
			y.gt=0.0
			y.grudge=true
			y.helped=false
			y.hatch=false
			y.tooth=false
			y.rp=0.0
			s.fact('y_stalled')
		'y_lift':
			if y.grudge:
				y.grudge=false
				y.rp=0.0
				s.fact('y_repair')
			else:
				y.helped=true
				y.hatch=true
				s.fact('y_tooth')
			y.tooth=true
			y.gear='run'
		'y_take':
			y.gift=true
			s.fact('y_grease')
			s.fact('y_resin')
		'y_cut':
			y.cut=true
			s.fact('y_papercut')
		'y_cover':
			y.cover=1-int(y.cover)
			s.fact('y_shaded')
			s.say('y_moved','pop')
		'y_watch':
			y.watched=true
			s.fact('y_watched')
			s.say('y_want_'+str(DEMAND[int(y.demand)]),'bell')
		'y_trade':
			var value:=1
			if s.cargo!='':
				if s.cargo==DEMAND[int(y.demand)]: value=2
				s.cargo=''
			else:
				value=2
				y.fibers=int(y.fibers)-3
			y.credit=int(y.credit)+value
			y.deals=int(y.deals)+1
			y.demand=(int(y.demand)+1)%3
			y.watched=false
			s.fact('y_deal')
			if int(y.credit)>=2: s.fact('y_resin')
			else: s.say('y_more','bell')
		'y_taste':
			if float(y.tail)>=5.0:
				s.fact('y_tail')
				s.fact('y_resin')
			else: s.fact('y_source')
		'y_read': s.fact('y_stale')
		'y_pluck':
			for i in 3:
				if float(y.fib[i])<=0.0 and s.at(FIB[i],1.5):
					y.fib[i]=75.0
					y.fibers=int(y.fibers)+1
					break
			if not s.known.has('y_fibers'): s.fact('y_fibers')
			else: s.say('y_plucked','pop')

static func hurt(s:Variant,y:Dictionary,amount:float,key:String) -> void:
	if s.roll>0.0 or s.injury>0.0: return
	s.hp-=amount
	s.injury=1.7
	s.say(key,'pop')
	s.dirty=true
	if s.hp<=0.0: faint(s,y)

static func faint(s:Variant,y:Dictionary) -> void:
	if s.has_method('note_faint'): s.note_faint()
	s.drop()
	y.rides=false
	y.grip=false
	y.heat=0.0
	s.p=SAFE
	s.face=Vector2.UP
	s.hp=100.0
	s.velocity=Vector2.ZERO
	s.say('y_faint','bell')

static func step(s:Variant,dt:float,live:bool) -> void:
	var y:Dictionary=s.yard
	if not live and y.rides:
		y.rides=false
		y.grip=false
	var n:=clampi(ceili(dt/(0.25 if live else 1.0)),1,64)
	var d:float=dt/float(n)
	for _i in n: sim(s,y,d,live)
	if live: observe(s,y,dt)

static func sim(s:Variant,y:Dictionary,d:float,live:bool) -> void:
	y.t=float(y.t)+d
	y.flood=clampf(float(y.flood)+(0.05*d if s.rain() else -0.04*d),0.0,1.0)
	if int(y.mk)==0 and float(y.flood)>0.5:
		y.mk=1
		y.demand=(int(y.demand)+1)%3
		y.watched=false
		y.dry=0.0
	elif int(y.mk)==1:
		if float(y.flood)<0.1:
			y.dry=float(y.dry)+d
			if float(y.dry)>12.0:
				y.mk=0
				y.demand=(int(y.demand)+1)%3
				y.watched=false
				y.dry=0.0
		else: y.dry=0.0
	for i in 3: y.fib[i]=maxf(0.0,float(y.fib[i])-d)
	var site:Vector2=stall(y)
	var tr:Vector2=y.tr
	match y.ts:
		'stall':
			y.tr=tr.move_toward(site,1.2*d)
			y.tt=float(y.tt)+d
			if float(y.tt)>=18.0:
				y.ts='go'
				y.tt=0.0
				y.tail=0.0
		'go':
			y.tr=tr.move_toward(RS+Vector2(-1.4,-0.2),1.7*d)
			if y.tr==RS+Vector2(-1.4,-0.2):
				y.ts='dip'
				y.tt=0.0
		'dip':
			y.tt=float(y.tt)+d
			if float(y.tt)>=4.0: y.ts='back'
		'back':
			y.tr=tr.move_toward(site,1.7*d)
			if y.tr==site:
				y.ts='stall'
				y.tt=0.0
	if y.gear=='run':
		var before:String=gear_phase(y)
		y.gt=float(y.gt)+d
		if float(y.gt)>=16.0: y.gt=float(y.gt)-16.0
		if live and before!='turn' and gear_phase(y)=='turn':
			var q:Vector2=s.p
			if absf(q.y-GEAR.y)<0.75 and q.x>GEAR_BOX.position.x-0.3 and q.x<GEAR_BOX.end.x+0.3 and not y.rides:
				s.p=Vector2(q.x,GEAR.y+(1.6 if q.y>GEAR.y else -1.6))
				hurt(s,y,25.0,'y_crush')
	else: y.gt=0.0
	var l:=route_len(route(y))
	var speed:=0.9*d
	if y.grudge or y.tooth: y.rp=fmod(float(y.rp)+speed,2.0*l*1000.0)
	else: y.rp=minf(float(y.rp)+speed,jam_stop())
	y.thread=maxf(0.0,float(y.thread)-d)
	match y.cs:
		'idle':
			y.ct=float(y.ct)+d
			if float(y.ct)>=100.0:
				y.cs='shake'
				y.ct=0.0
		'shake':
			y.ct=float(y.ct)+d
			if float(y.ct)>=7.0:
				y.cs='lift'
				y.ct=0.0
				y.ck=0.0
				y.jolted=false
				if y.res=='home': y.res='carried'
		'lift':
			y.ck=float(y.ck)+d/10.0
			if live and y.rides and not y.grip and not y.jolted and float(y.ck)>0.12:
				y.jolted=true
				y.off=Vector2(0.3,0.9)
				hurt(s,y,18.0,'y_jolt')
			if float(y.ck)>=1.0:
				y.cn=(int(y.cn)+1)%NODES.size()
				y.cs='idle'
				y.ct=0.0
				y.ck=0.0
				y.moves=int(y.moves)+1
				y.grip=false
				y.jolted=false
				y.res_t=0.0
				if y.res=='carried': y.res='dazed'
				if live and not y.rides:
					var landing:Vector2=NODES[int(y.cn)]
					if s.p.distance_to(landing)<2.55:
						var out:Vector2=s.p-landing
						s.p=resolve(y,landing+(out.normalized() if out.length()>0.01 else Vector2.DOWN)*2.65)
						hurt(s,y,30.0,'y_squash')
	if y.cs=='idle' and (y.res=='fled' or y.res=='dazed'):
		y.res_t=float(y.res_t)+d
		if float(y.res_t)>=(12.0 if y.res=='fled' else 25.0):
			y.res='home'
			y.warned=false

static func observe(s:Variant,y:Dictionary,dt:float) -> void:
	var t:float=s.seconds
	if not y.first:
		y.first=true
		s.fact('y_yard')
	var c:=can_pos(y)
	if y.rides:
		y.off=(Vector2(s.p)-c).limit_length(0.9)
		s.p=c+y.off
	else:
		var q:Vector2=s.p
		if float(y.flood)>0.2 and q.distance_to(PUD)<PUDR:
			q+=Vector2(1.0,0.6).normalized()*0.9*float(y.flood)*dt
		s.p=resolve(y,q)
	if y.rides and y.cs=='idle' and int(y.moves)>0: s.fact('y_can_ride')
	if y.rides and y.cs=='lift' and float(y.ck)>0.9: s.fact('y_can_ride')
	if s.at(c,5.0): s.fact('y_can')
	if y.cs=='lift' and not y.rides and y.res=='carried' and s.at(c,14.0): s.fact('y_can_moved')
	if s.at(SPOTS.y_clock,5.0): s.fact('y_clock')
	if s.at(SPOTS.y_glass,2.8): s.fact('y_glass')
	if s.at(stall(y),4.0): s.fact('y_market')
	if int(y.mk)==1 and float(y.flood)>0.4: s.fact('y_flood')
	if gear_phase(y)!='turn' and absf(Vector2(s.p).y-GEAR.y)<0.6 and absf(Vector2(s.p).x-GEAR.x)<1.3: s.fact('y_under')
	if dark(t)<0.5 and not s.known.has('y_sun'):
		if s.at(fly_shadow(t),2.3): y.fly=float(y.fly)+dt
		if float(y.fly)>=4.0: s.fact('y_sun')
	var hot:=false
	if s.roll<=0.0:
		for k in 3:
			if hot_on(y,t,k) and s.at(glint(t,k),1.3): hot=true
	if hot:
		y.heat=float(y.heat)+0.75*dt
		if float(y.heat)>0.3: s.fact('y_hot')
		if float(y.heat)>=1.0:
			y.heat=0.35
			hurt(s,y,12.0,'y_burn')
	else: y.heat=maxf(0.0,float(y.heat)-0.9*dt)
	if y.ts=='go':
		var dist:float=Vector2(s.p).distance_to(y.tr)
		if dist<4.5: y.tail=minf(10.0,float(y.tail)+dt)
		elif dist>8.0: y.tail=maxf(0.0,float(y.tail)-0.6*dt)
	if s.hp<=0.0: faint(s,y)
