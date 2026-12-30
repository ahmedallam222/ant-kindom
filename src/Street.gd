extends RefCounted
# Z6 BEYOND THE WALL. A21 last shade, A22 sky drum, A23 kin outpost, A24 beyond crumbs, 3 endings.
# Pure logic on XZ Vector2. All state lives in s.street. live=false means the player is elsewhere:
# the world keeps moving but grants no facts, hurt or endings.
const YARD:=Vector2(-21,0)
const LAKE:=Vector2(0,14)
const SAFE:=Vector2(0,11.2)
const CAR0:=Vector2(-18,4)
const SHADE_AT:=Vector2(-6,5)
const LEAF:=Vector2(11,8.2)
const TREE:=Vector2(14.5,10.2)
const REF:=Vector2(18.4,12.6)
const CH_LEAF:=Vector2(10.5,3.4)
const CH_LINE:=Vector2(5.4,-10.2)
const GAP:=Vector2(9.9,-10.3)
const WHEEL:=Vector2(3,-5.2)
const ROLL:=-6.5
const BELL0:=Vector2(8.4,-6.8)
const LEAD:=Vector2(-6.5,-1.6)
const ST_W:=Vector2(-15.5,-2.2)
const ST_E:=Vector2(16.8,-2.2)
const DOOR:=Vector2(18.9,0.2)
const LAMP:=Vector2(-8,-8.8)
const POST2:=Vector2(12.5,-9.2)
const OPEN_X:=Vector2(-3.5,9.5)
const SPEED:=0.95
const PATH_LEAF:Array=[Vector2(-18,4),Vector2(-12,4.2),Vector2(-6,5),Vector2(3,5.5),Vector2(10.5,3.4)]
const PATH_LINE:Array=[Vector2(-18,4),Vector2(-12,-1),Vector2(-5,-8),Vector2(2,-9.6),Vector2(5.4,-10.2)]
const SPOTS:Dictionary={'st_pave':Vector2(0,10.5),'st_wheel':Vector2(3,-3),'st_bell':Vector2(8.4,-6.8),'st_bird':Vector2(-8,-8.8),'st_tree':Vector2(14.5,10.2),'st_neon':Vector2(18.6,-6.5),'st_sky':Vector2(-2,-10.5),'st_garden':Vector2(-19.5,12),'st_old':Vector2(-11,12),'st_gap':Vector2(9.9,-10.3),'st_east':Vector2(16.8,-2.2),'st_west':Vector2(-15.5,-2.2),'st_damp':Vector2(18.4,12.6)}
const RAD:Dictionary={'st_pave':5.5,'st_wheel':5.0,'st_bell':2.8,'st_bird':7.0,'st_tree':4.2,'st_neon':6.0,'st_sky':3.0,'st_garden':4.5,'st_old':3.8,'st_gap':2.8,'st_east':3.2,'st_west':3.2,'st_damp':3.2}

static func make() -> Dictionary:
	return {'age':0.0,'shade':'','line':false,'sealed':false,'chamber':'','call':false,'escort':false,'settled':false,'kin':'','fed':false,'moved':false,'mode':'open','rings':0,'habit':0,'habit_t':0.0,'ring_t':-99.0,'rolled':false,'lost':0,'hint':0.0,'net':false,'pass_y':0,'pass_r':0,'ending':'','ends':[],'n':0,'end_t':0.0,'cut':false,
		'car':{'st':'wait','p':CAR0,'age':0.0,'wp':1},
		'bird':{'ph':'perch','age':0.0,'p':LAMP,'perch':0,'aim':LAMP,'src':LAMP,'tgt':'','hit':true,'scare':0.0},
		'cy':{'x':ST_W.x,'dir':1,'n':4,'hold':0.0},'cr':{'x':ST_E.x,'dir':-1,'n':3,'hold':0.0},
		'link':{'w':false,'e':false,'r':false}}

static func fix(s:Variant) -> Dictionary:
	var st:Dictionary=s.street
	var d:Dictionary=make()
	for k:String in d:
		if not st.has(k): st[k]=d[k]
	s.street=st
	return st

static func bike(st:Dictionary) -> Vector2:
	return WHEEL+Vector2(ROLL,0) if st.rolled else WHEEL

static func bell_at(st:Dictionary) -> Vector2:
	return BELL0+Vector2(ROLL,0) if st.rolled else BELL0

static func post(st:Dictionary) -> Vector2:
	return CH_LEAF if st.chamber=='leaf' else CH_LINE

static func patrol(st:Dictionary,i:int) -> Vector2:
	var a:float=float(st.age)*0.4+PI*i
	return post(st)+Vector2(cos(a),sin(a))*1.7

static func lane_z(st:Dictionary,x:float) -> float:
	if st.mode!='chain': return -2.2
	if x<-4.2 or x>10.2: return -2.2
	if x<-3.4: return lerpf(-2.2,-4.2,(x+4.2)/0.8)
	if x<9.4: return -4.2
	return lerpf(-4.2,-2.2,(x-9.4)/0.8)

static func warm(s:Variant,st:Dictionary) -> bool:
	return (s.share or s.rescuer=='player') and not st.call

static func solids(st:Dictionary) -> Array:
	var b:Vector2=bike(st)
	return [[b,0.6],[b+Vector2(-14,0),0.6],[TREE,1.2],[LAMP,0.5],[POST2,0.5],[Vector2(-13,9.5),0.9]]

static func move_to(s:Variant,q:Vector2) -> Vector2:
	var st:Dictionary=fix(s)
	var r:=q
	for o:Array in solids(st):
		var c:Vector2=o[0]
		var rad:float=float(o[1])+0.32
		if r.distance_to(c)<rad:
			var away:Vector2=r-c
			r=c+(away.normalized() if away.length()>0.0001 else Vector2.RIGHT)*rad
	r.x=clampf(r.x,-23.0,22.5)
	r.y=clampf(r.y,-11.6,16.0)
	if r.x>19.6 and r.y<7.4:
		if s.p.x<=19.6: r.x=19.6
		else: r.y=7.4
	return r

static func covered(s:Variant,q:Vector2) -> bool:
	var st:Dictionary=s.street
	if q.distance_to(TREE)<3.4 or (q.x>16.6 and q.x<19.7 and q.y>-8.0 and q.y<2.0): return true
	if q.x>OPEN_X.x-0.3 and q.x<OPEN_X.y+0.3 and absf(q.y+4.2)<1.25: return true
	if st.shade=='leaf' and q.distance_to(SHADE_AT)<2.7: return true
	if st.line and q.distance_to(GAP)<1.2: return true
	return st.chamber!='' and q.distance_to(post(st))<1.3

static func hurt(s:Variant,amount:float) -> void:
	s.hp-=amount
	s.injury=2.2
	s.dirty=true
	s.say('st_hit','web')
	if s.hp<=0.0:
		if s.has_method('note_faint'): s.note_faint()
		if s.cargo in ['leaf','brood']: s.cargo=''
		else: s.drop()
		s.p=SAFE
		s.velocity=Vector2.ZERO
		s.hp=100.0
		s.say('st_safe','pop')

static func action(s:Variant) -> String:
	var st:Dictionary=fix(s)
	var c:String=s.cargo
	var lk:Dictionary=st.link
	var has_post:bool=st.chamber!=''
	var pp:Vector2=post(st)
	var near_post:bool=has_post and s.at(pp,2.4)
	if c=='leaf' and st.shade=='' and s.at(SHADE_AT,2.6): return 'st_shade'
	if c=='fungus' and near_post: return 'st_feed'
	if c=='brood' and s.at(REF,2.6): return 'st_tuck'
	if c in ['seed','crumb','pearl','sugar'] and near_post and st.kin=='': return 'st_gift'
	if c in ['','leaf','brood','crumb','seed','pearl','sugar','fungus'] and s.at(bell_at(st),1.7): return 'st_ring'
	if c=='':
		if s.at(LEAF,1.8): return 'st_leaf'
		if s.at(DOOR,1.8): return 'st_crumb'
		if s.at(GAP,1.8):
			if not st.line: return 'st_line'
			if not st.sealed: return 'st_seal'
		if s.at(LEAD,2.2) and st.mode=='open': return 'st_lead'
		if (s.at(ST_W,1.9) and not lk.w) or (s.at(ST_E,1.9) and not lk.e) or (s.at(REF,2.0) and not lk.r): return 'st_link'
		if near_post:
			if not st.settled: return 'st_settle'
			if st.kin=='': return 'st_greet'
			return 'st_brood'
	if c in ['leaf','brood']: return 'st_discard'
	return ''

static func ring(s:Variant,st:Dictionary) -> void:
	st.rings+=1
	st.ring_t=st.age
	if s.known.has('st_rang'): s.say('st_ring2','bell')
	else: s.fact('st_rang')
	var b:Dictionary=st.bird
	var scare:float=maxf(0.0,12.0-4.0*st.habit)
	if scare>0.0:
		b.ph='away'
		b.age=0.0
		b.scare=scare
		b.hit=true
		s.fact('st_scared')
	st.habit+=1
	st.habit_t=0.0
	if st.rings>=3 and not st.rolled:
		st.rolled=true
		st.mode='chain'
		s.fact('st_groove')

static func act(s:Variant,k:String) -> void:
	var st:Dictionary=fix(s)
	var lk:Dictionary=st.link
	s.dirty=true
	match k:
		'st_leaf': s.cargo='leaf'
		'st_crumb': s.cargo='crumb'
		'st_discard': s.cargo=''
		'st_shade':
			st.shade='leaf'
			s.cargo=''
			s.fact('st_shaded')
		'st_line':
			st.line=true
			if st.shade=='': st.shade='line'
			s.fact('st_tunnel')
		'st_seal':
			if s.known.has('y_resin'):
				st.sealed=true
				s.fact('st_sealed')
			else: s.say('st_need_resin','pop')
		'st_ring': ring(s,st)
		'st_lead':
			st.mode='chain'
			s.fact('st_chain')
		'st_link':
			if s.at(ST_W,1.9) and not lk.w: lk.w=true
			elif s.at(ST_E,1.9) and not lk.e: lk.e=true
			elif s.at(REF,2.0) and not lk.r: lk.r=true
			s.say('st_link_ok','pop')
			if lk.w and lk.e and not st.net:
				st.net=true
				s.fact('st_linked')
		'st_settle':
			st.settled=true
			s.fact('st_settled')
		'st_greet':
			if warm(s,st):
				st.kin='greet'
				s.fact('st_kin')
			else: s.say('st_wary','pop')
		'st_gift':
			st.settled=true
			st.kin='gift'
			st.call=false
			s.cargo=''
			s.fact('st_kin')
		'st_feed':
			st.settled=true
			if st.kin=='': st.kin='gift'
			st.fed=true
			st.call=false
			s.cargo=''
			s.fact('st_fed')
		'st_brood':
			s.cargo='brood'
			s.say('st_brood_ok','pop')
		'st_tuck':
			st.moved=true
			s.cargo=''
			s.fact('st_moved')
	check(s,st)

static func finish(s:Variant,st:Dictionary,e:String) -> void:
	st.ending=e
	st.ends.append(e)
	st.n+=1
	st.end_t=st.age
	s.dirty=true
	s.fact('st_'+e)

static func check(s:Variant,st:Dictionary) -> void:
	if not (s.known.has('h_white') and s.known.has('h_pass')): return
	var ends:Array=st.ends
	if st.net and st.pass_y>0 and st.pass_r>0 and s.known.has('h_trade') and not ends.has('shared'): finish(s,st,'shared')
	elif st.fed and st.link.r and not ends.has('refuge'): finish(s,st,'refuge')
	elif st.line and st.sealed and st.moved and s.known.has('y_resin') and not ends.has('secret'): finish(s,st,'secret')

static func reset_goals(s:Variant) -> void:
	var st:Dictionary=fix(s)
	st.ending=''
	st.ends=[]
	st.pass_y=0
	st.pass_r=0
	st.fed=false
	st.moved=false
	st.sealed=false
	for e:String in ['shared','refuge','secret']: s.known.erase('st_'+e)
	s.dirty=true

static func caravan(s:Variant,st:Dictionary,h:float,live:bool) -> void:
	var car:Dictionary=st.car
	if car.st=='arrived': return
	if car.st=='wait':
		car.age+=h
		# 150 s of nothing before a scout showed up was dead time, not a challenge: the player had
		# already pressed lead and had nothing to read. 28 s keeps the beat and keeps the reason.
		if st.shade=='' and car.age>=28.0:
			st.shade='scout'
			st.call=true
		if st.shade!='':
			car.st='march'
			car.wp=1
		return
	var pts:Array=PATH_LEAF if st.shade=='leaf' else PATH_LINE
	var sp:float=0.55 if st.shade=='scout' else 1.2
	if live and s.at(car.p,3.4):
		sp*=1.3
		st.escort=true
	var goal:Vector2=pts[car.wp]
	car.p=car.p.move_toward(goal,sp*h)
	if car.p==goal:
		car.wp+=1
		if car.wp>=pts.size():
			car.st='arrived'
			st.chamber='leaf' if st.shade=='leaf' else 'line'

static func columns(s:Variant,st:Dictionary,h:float) -> void:
	var lk:Dictionary=st.link
	var linked:bool=lk.w and lk.e
	st.cut=linked and s.rain() and not lk.r
	if st.cut: return
	for g:String in ['cy','cr']:
		var c:Dictionary=st[g]
		if c.hold>0.0:
			c.hold-=h
			continue
		var lo:float=ST_W.x
		var hi:float=ST_E.x
		if not linked:
			if g=='cy': hi=-1.2
			else: lo=1.4
		c.x+=c.dir*SPEED*h
		if c.dir>0 and c.x>=hi:
			c.x=hi
			c.dir=-1
			c.hold=3.0
			c.n=mini(4,c.n+1)
			if linked: st.pass_y+=1
		elif c.dir<0 and c.x<=lo:
			c.x=lo
			c.dir=1
			c.hold=3.0
			c.n=mini(4,c.n+1)
			if linked: st.pass_r+=1

static func pick(s:Variant,st:Dictionary,b:Dictionary) -> void:
	b.tgt=''
	var q:Vector2=s.p
	if q.x>OPEN_X.x and q.x<OPEN_X.y and q.y>-9.5 and q.y<0.5 and not covered(s,q):
		b.tgt='ant'
		b.aim=q
	elif st.mode=='open':
		for g:String in ['cy','cr']:
			var c:Dictionary=st[g]
			if c.x>OPEN_X.x-1.0 and c.x<OPEN_X.y+1.0:
				b.tgt=g
				b.aim=Vector2(c.x+c.dir*SPEED*1.75,-2.2)
				break
	if b.tgt=='':
		b.ph='perch'
		b.age=0.0
		b.perch=(b.perch+1)%2
		return
	b.ph='warn'
	b.age=0.0
	b.src=Vector2(b.aim)+Vector2(-4.0,-3.5)
	if s.at(b.aim,14.0): s.say('st_warn','web')

static func strike(s:Variant,st:Dictionary,b:Dictionary) -> void:
	if b.tgt=='ant':
		if s.at(b.aim,1.45) and s.roll<=0.0 and s.injury<=0.0 and not covered(s,s.p): hurt(s,25.0)
	elif b.tgt!='':
		var c:Dictionary=st[b.tgt]
		var aim:Vector2=b.aim
		if st.mode=='open' and absf(c.x-aim.x)<2.8:
			c.n=maxi(1,c.n-1)
			c.hold=4.0
			st.lost+=1
			s.fact('st_loss')

static func bird(s:Variant,st:Dictionary,h:float,live:bool) -> void:
	var b:Dictionary=st.bird
	var perch:Vector2=LAMP if b.perch==0 else POST2
	if not live:
		if b.ph!='perch':
			b.ph='perch'
			b.age=0.0
			b.p=perch
		return
	b.age+=h
	match b.ph:
		'perch':
			b.p=perch
			if b.age>=6.0:
				b.ph='scan'
				b.age=0.0
		'scan':
			if b.age>=3.5: pick(s,st,b)
		'warn':
			var src:Vector2=b.src
			b.p=Vector2(b.p).move_toward(src,12.0*h)
			if b.age>=1.3:
				b.ph='dive'
				b.age=0.0
				b.hit=false
				b.src=b.p
		'dive':
			var v0:Vector2=b.src
			var aim:Vector2=b.aim
			b.p=v0.lerp(aim,clampf(b.age/0.45,0.0,1.0))
			if not b.hit and b.age>=0.35:
				b.hit=true
				strike(s,st,b)
			if b.age>=0.7:
				b.ph='rest'
				b.age=0.0
		'rest':
			b.p=Vector2(b.p).move_toward(perch,9.0*h)
			if b.age>=7.0:
				b.ph='perch'
				b.age=0.0
		'away':
			b.p=Vector2(b.p).move_toward(Vector2(-4,-28),12.0*h)
			if b.age>=b.scare:
				b.ph='rest'
				b.age=0.0

static func step(s:Variant,dt:float,live:bool) -> void:
	var st:Dictionary=fix(s)
	var n:int=clampi(ceili(dt/0.25),1,400)
	var h:float=dt/float(n)
	for _i in n:
		st.age+=h
		caravan(s,st,h,live)
		columns(s,st,h)
		bird(s,st,h,live)
		if st.habit>0:
			st.habit_t+=h
			if st.habit_t>=90.0:
				st.habit-=1
				st.habit_t=0.0
	if live: watch(s,st,dt)

static func watch(s:Variant,st:Dictionary,dt:float) -> void:
	st.hint=maxf(0.0,st.hint-dt)
	for k:String in SPOTS:
		if s.at(SPOTS[k],RAD.get(k,4.0)): s.fact(k)
	var car:Dictionary=st.car
	if car.st!='arrived' and s.at(car.p,7.0): s.fact('st_caravan')
	if st.shade=='leaf' and s.at(SHADE_AT,6.0): s.fact('st_shaded')
	if st.line and s.at(GAP,5.0): s.fact('st_tunnel')
	if st.shade=='scout' and (s.at(car.p,8.0) or s.at(post(st),8.0)): s.fact('st_scout')
	if st.chamber!='' and s.at(post(st),6.0):
		s.fact('st_arrived')
		if st.call: s.fact('st_call')
	if st.rolled and s.at(WHEEL,10.0): s.fact('st_groove')
	if st.habit>=3: s.fact('st_habit')
	if st.cut: s.fact('st_cut')
	if not st.net and absf(st.cy.x-st.cr.x)<5.0 and s.at(Vector2((st.cy.x+st.cr.x)*0.5,-2.2),9.0): s.fact('st_standoff')
	if st.net and st.pass_y>0 and st.pass_r>0: s.fact('st_cross')
	if st.hint<=0.0 and s.ttl<=0.0 and st.ends.size()<3: hint(s,st)
	check(s,st)

static func hint(s:Variant,st:Dictionary) -> void:
	var key:=''
	var near_st:bool=s.at(ST_E,4.5) or s.at(ST_W,4.5)
	var at_post:bool=st.chamber!='' and s.at(post(st),4.0)
	if near_st or s.at(REF,4.0) or s.at(GAP,4.0) or at_post:
		if not s.known.has('h_white'): key='st_need_white'
		elif not s.known.has('h_pass'): key='st_need_pass'
		elif near_st and st.net and not s.known.has('h_trade') and not st.ends.has('shared'): key='st_need_trade'
		elif s.at(GAP,4.0) and st.line and not st.sealed and not s.known.has('y_resin'): key='st_need_resin'
		elif at_post and st.settled and not st.fed and s.cargo!='fungus' and not st.ends.has('refuge'): key='st_need_fungus'
		elif st.fed and not st.link.r and not st.ends.has('refuge') and (s.at(REF,4.0) or at_post): key='st_need_link'
	if key!='':
		s.say(key,'pop')
		st.hint=20.0
