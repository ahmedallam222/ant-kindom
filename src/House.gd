extends RefCounted
# Z2 HOUSE (A05-A08). Pure logic, no nodes. All state is primitives/Vector2 in s.house, so it saves as-is.
const CARPET:=Rect2(-19.0,5.0,27.0,8.4)
const DOCK_W:=Vector2(-18.6,8.5)
const DOCK_E:=Vector2(18.6,8.5)
const FOLDS:Array[Vector2]=[Vector2(-15.0,9.4),Vector2(-7.0,8.0),Vector2(3.5,9.8)]
const LEGS:Array[Vector2]=[Vector2(-12.0,2.6),Vector2(-3.5,2.6),Vector2(-12.0,-10.0),Vector2(-3.5,-10.0)]
const KNOT:=Vector2(-11.0,4.4)
const CRUMBS:Array[Vector2]=[Vector2(-0.5,-7.5),Vector2(1.5,-10.5),Vector2(-1.5,-3.0)]
const HONEY:=Vector2(2.4,-3.2)
const HIDE:=Vector2(5.2,-13.6)
const PLUG:=Vector2(6.3,-15.4)
const SLC:=Vector2(-6.0,-13.0)
const PAPER:=Vector2(-16.4,-13.6)
const SIDE:=Vector2(-16.6,-15.6)
const H_IN:=Vector2(0.8,-14.4)
const H_OUT:=Vector2(-12.8,-14.4)
const CRACK_E:=Vector2(6.4,-14.4)
const CRACK_W:=Vector2(-19.5,-14.4)
const FAN:=Vector2(19.2,-10.8)
const WHITE:=Vector2(16.6,-6.9)
const PRINTS:Array[Vector2]=[Vector2(19.0,-7.0),Vector2(20.6,-7.6),Vector2(22.0,-8.8),Vector2(22.3,-10.6),Vector2(22.3,-12.4),Vector2(21.9,-13.4)]
const HIVE:=Vector2(21.8,-14.7)
const WEDGE:=Vector2(15.6,-14.9)
const FLAG:=Vector2(22.3,-12.6)
const SAFE:=Vector2(6.0,14.2)
const FRIDGE:=Rect2(7.0,-16.0,6.0,7.0)
const SLAB:=Rect2(14.6,-14.2,6.4,0.7)
const FLAP:=Rect2(16.8,-15.7,1.2,1.5)
const PERIOD:=30.0
const SPOTS:Dictionary={'h_carpet':Vector2(-5.5,9.2),'h_fold':Vector2(-7.0,8.0),'h_thread':Vector2(-11.0,6.5),'h_pulse':HONEY,'h_freed':HONEY,'h_crowd':HONEY,'h_trade':SLC,'h_vent':PLUG,'h_fan':FAN,'h_white':WHITE,'h_prints':Vector2(19.0,-7.0),'h_hive':HIVE,'h_pass':Vector2(16.0,-14.9)}
const EXITS:Array[Vector2]=[Vector2(0,14),Vector2(-21,0),Vector2(21,0)]

static func make() -> Dictionary:
	return {'t':0.0,'vp':DOCK_E,'vd':-1,'vph':'rest','vt':9.0,'passes':0,'ci':0,'strip':-100.0,'tied':false,'spare':false,
		'honey':'stuck','age':0.0,'hard':false,'floor':0,'by':'','bp':HONEY,'bph':'stuck','plug':'in',
		'watch':0.0,'cover':0.0,'a7':'','fan':'stall','ft':4.0,'wedge':false,'flag':false}

static func crumb_at(h:Dictionary) -> Vector2:
	return CRUMBS[int(h.ci)%CRUMBS.size()]

static func sheltered(q:Vector2) -> bool:
	for f in FOLDS:
		if q.distance_to(f)<1.55: return true
	return false

static func guard(h:Dictionary,i:int) -> Vector2:
	return Vector2(-6.0+cos(h.t*0.6+i*PI)*3.8,-12.4+sin(h.t*0.9+i*PI)*0.9)

# Convoy: two colonies swap loads inside the wall. Returns {id,at,dir,load,kind} for walkers in the open.
static func convoy(h:Dictionary) -> Array:
	var out:Array=[]
	for g in 2:
		for i in 3:
			var u:float=fposmod(float(h.t)-i*1.0,PERIOD)
			var a:Vector2=CRACK_E if g==0 else CRACK_W
			var door:Vector2=H_IN if g==0 else H_OUT
			var emerge:Vector2=H_OUT if g==0 else H_IN
			var away:Vector2=CRACK_W if g==0 else CRACK_E
			if u<8.0:
				out.append({'id':g*3+i,'at':a.lerp(door,u/8.0),'dir':a.direction_to(door),'load':true,'kind':'worker' if g==0 else 'red'})
			elif u>=20.0 and u<28.0:
				out.append({'id':g*3+i,'at':emerge.lerp(away,(u-20.0)/8.0),'dir':emerge.direction_to(away),'load':true,'kind':'worker' if g==0 else 'red'})
	return out

# Shadow x positions inside the wall (seen through the three slits): [{x, g}]
static func shadows(h:Dictionary) -> Array:
	var out:Array=[]
	for g in 2:
		for i in 3:
			var u:float=fposmod(float(h.t)-i*1.0,PERIOD)
			if u>=8.0 and u<20.0:
				var f:float=(u-8.0)/12.0
				out.append({'x':lerpf(H_IN.x,H_OUT.x,f) if g==0 else lerpf(H_OUT.x,H_IN.x,f),'g':g})
	return out

static func action(s:Variant) -> String:
	var h:Dictionary=s.house
	if s.at(KNOT,1.7) and not h.tied and not h.spare: return 'h_tug'
	if s.cargo=='' and s.at(crumb_at(h),1.9): return 'h_crumb'
	if h.honey=='stuck' and s.at(HONEY,3.0):
		if s.cargo=='crumb': return 'h_pave'
		if h.spare: return 'h_line'
		if h.hard: return 'h_chip'
	if s.at(PAPER,1.9) and h.cover<=0.0: return 'h_cover'
	if h.a7=='secret' and s.at(SLC,3.4): return 'h_mark'
	if s.cargo=='crumb' and not h.wedge and s.at(WEDGE,1.9): return 'h_wedge'
	if not h.flag and s.at(FLAG,1.9): return 'h_flag'
	return ''

static func act(s:Variant,k:String) -> void:
	var h:Dictionary=s.house
	match k:
		'h_tug':
			h.tied=true
			s.say('h_tied','pop')
		'h_crumb':
			s.cargo='crumb'
			s.say('h_took','pop')
		'h_pave':
			h.floor+=1
			s.cargo=''
			if h.floor>=2: release(s,h,'player',true)
			else: s.say('h_layer','pop')
		'h_line':
			h.spare=false
			release(s,h,'line',true)
		'h_chip': release(s,h,'player',true)
		'h_cover':
			h.cover=26.0
			s.say('h_covered','pop')
		'h_mark':
			h.a7='trade' if s.share else 'dispute'
			if h.a7=='trade':
				s.stocks+=2
				s.say('h_swap_ok')
			else: s.say('h_swap_bad','web')
		'h_wedge':
			h.wedge=true
			s.cargo=''
			s.fact('h_pass')
		'h_flag':
			h.flag=true
			s.fact('h_pass')
			s.say('h_flagged','pop')

static func release(s:Variant,h:Dictionary,by:String,seen:bool) -> void:
	if h.honey!='stuck': return
	h.honey='free'
	h.by=by
	h.bph='walk'
	h.hard=false
	if seen and by!='crowd': s.fact('h_freed')

static func move_to(s:Variant,q:Vector2) -> Vector2:
	var h:Dictionary=s.house
	var p0:Vector2=s.p
	var out:=q
	if h.honey=='stuck' and (q.distance_to(HONEY)<1.5 or p0.distance_to(HONEY)<1.5): out=p0+(q-p0)*0.4
	for l in LEGS: out=_circle(out,l,0.95)
	out=_circle(out,FAN,0.95)
	if h.honey=='stuck' and h.hard: out=_circle(out,HONEY,1.25)
	out=_rect(out,FRIDGE)
	out=_rect(out,SLAB)
	if not h.wedge: out=_rect(out,FLAP)
	return out

static func _circle(q:Vector2,c:Vector2,r:float) -> Vector2:
	if q.distance_to(c)>=r: return q
	var d:=q-c
	if d.length()<0.001: d=Vector2.DOWN
	return c+d.normalized()*r

static func _rect(q:Vector2,r:Rect2) -> Vector2:
	var g:=r.grow(0.25)
	if not g.has_point(q): return q
	var l:float=q.x-g.position.x
	var rt:float=g.end.x-q.x
	var u:float=q.y-g.position.y
	var d:float=g.end.y-q.y
	var m:float=minf(minf(l,rt),minf(u,d))
	if m==l: return Vector2(g.position.x,q.y)
	if m==rt: return Vector2(g.end.x,q.y)
	if m==u: return Vector2(q.x,g.position.y)
	return Vector2(q.x,g.end.y)

static func step(s:Variant,dt:float,live:bool) -> void:
	var h:Dictionary=s.house
	var n:int=clampi(ceili(dt/0.25),1,480)
	var d:float=dt/float(n)
	for _i in n: _tick(s,h,d,live)

static func _tick(s:Variant,h:Dictionary,dt:float,live:bool) -> void:
	h.t+=dt
	h.ft-=dt
	if h.ft<=0.0:
		h.fan='stall' if h.fan=='on' else 'on'
		h.ft=6.5 if h.fan=='stall' else 11.0
	h.cover=maxf(0.0,h.cover-dt)
	_vac(s,h,dt,live)
	_beetle(s,h,dt,live)
	if live:
		_wall(s,h,dt)
		_field(s,h,dt)
		if s.hp<=0.0: faint(s)

static func faint(s:Variant) -> void:
	if s.has_method('note_faint'): s.note_faint()
	s.drop()
	s.p=SAFE
	s.hp=100.0
	s.injury=1.0
	s.say('h_lost')

static func _hit(s:Variant,amount:float,dest:Vector2,key:String,sound:String) -> void:
	s.hp-=amount
	s.injury=1.7
	s.p=move_to(s,dest)
	s.say(key,sound)

static func _vac(s:Variant,h:Dictionary,dt:float,live:bool) -> void:
	var pos:Vector2=h.vp
	var ph:String=h.vph
	var tx:float=DOCK_E.x if h.vd>0 else DOCK_W.x
	if ph=='rest':
		h.vt-=dt
		if h.vt<=0.0:
			h.vph='warn'
			h.vt=2.4
	elif ph=='warn':
		h.vt-=dt
		if h.vt<=0.0: h.vph='sweep'
	elif ph=='jam':
		h.vt-=dt
		if h.vt<=0.0: h.vph='sweep'
	elif ph=='sweep':
		var before:float=pos.x
		pos.x=move_toward(pos.x,tx,5.4*dt)
		var zt:float=DOCK_E.y
		if live and CARPET.grow(1.5).has_point(s.p) and absf(s.p.x-pos.x)<12.0: zt=clampf(s.p.y,6.9,10.3)
		pos.y=move_toward(pos.y,zt,1.7*dt)
		if h.tied and (before-KNOT.x)*(pos.x-KNOT.x)<=0.0:
			pos.x=KNOT.x
			h.tied=false
			h.spare=true
			h.vph='jam'
			h.vt=8.0
			if live and s.at(pos,16.0): s.fact('h_thread')
		elif pos.x==tx:
			h.vph='rest'
			h.vt=11.0
			h.vd=-h.vd
			h.passes+=1
			h.ci=(int(h.ci)+1)%CRUMBS.size()
			h.strip=pos.y
			pos.y=DOCK_E.y
	h.vp=pos
	if not live: return
	ph=h.vph
	if ph!='warn' and ph!='sweep': return
	var q:Vector2=s.p
	var off:=pos-q
	var dist:float=off.length()
	if sheltered(q):
		if dist<6.0: s.fact('h_fold')
		return
	if dist<9.0 and absf(off.y)<4.4:
		var k:float=(1.0-dist/9.0)*(1.1 if ph=='warn' else 4.6)
		s.p=move_to(s,q+off.normalized()*k*dt)
	if ph=='sweep' and dist<2.3 and s.injury<=0.0 and s.roll<=0.0:
		var side:float=1.0 if q.y>=pos.y else -1.0
		_hit(s,30.0,Vector2(q.x,pos.y+side*3.5),'h_hit','web')

static func _beetle(s:Variant,h:Dictionary,dt:float,live:bool) -> void:
	if h.honey=='stuck':
		h.age+=dt
		if h.age>=300.0: h.hard=true
		if h.age>=540.0: release(s,h,'crowd',false)
		elif live and s.at(HONEY,8.0): s.fact('h_pulse')
	elif h.bph=='walk':
		var bp:Vector2=h.bp
		bp=bp.move_toward(HIDE,0.9*dt)
		h.bp=bp
		if bp.distance_to(PLUG)<2.6: h.plug='out'
		if bp==HIDE: h.bph='hide'
		if live and h.by=='crowd' and s.at(bp,9.0): s.fact('h_crowd')

static func _wall(s:Variant,h:Dictionary,dt:float) -> void:
	if h.a7=='' and s.at(SLC,6.8) and s.velocity.length()<1.4:
		h.watch+=(1.0+(0.6 if h.plug=='out' else 0.0)+(3.5 if h.cover>0.0 else 0.0))*dt
		if h.watch>=9.0:
			h.a7='secret'
			s.fact('h_trade')
	else: h.watch=maxf(0.0,h.watch-0.5*dt)
	if h.plug=='out' and s.at(PLUG,6.0): s.fact('h_vent')
	if h.a7=='dispute' and s.injury<=0.0 and s.roll<=0.0:
		for i in 2:
			var g:Vector2=guard(h,i)
			if s.p.distance_to(g)<1.5:
				_hit(s,10.0,s.p+g.direction_to(s.p)*2.2,'h_nip','web')
				break

static func _field(s:Variant,h:Dictionary,dt:float) -> void:
	if s.at(Vector2(-5.5,9.2),7.6): s.fact('h_carpet')
	if s.at(FAN,7.0): s.fact('h_fan')
	if s.at(WHITE,3.8): s.fact('h_white')
	if s.at(PRINTS[0],2.4): s.fact('h_prints')
	if s.at(HIVE,2.8): s.fact('h_hive')
	if h.fan!='on': return
	var q:Vector2=s.p
	var off:=FAN-q
	var d:float=off.length()
	if d<2.6:
		if s.injury<=0.0 and s.roll<=0.0:
			var dir:=-off if d>0.01 else Vector2.DOWN
			_hit(s,14.0,FAN+dir.normalized()*3.3,'h_hit','web')
		return
	if d<5.8: s.p=move_to(s,q+off.normalized()*6.0*pow(1.0-d/5.8,1.2)*dt)
	if q.x<FAN.x and q.x>FAN.x-9.0 and absf(q.y-FAN.y)<3.0: s.p=move_to(s,s.p+Vector2(-2.4*dt,0))
