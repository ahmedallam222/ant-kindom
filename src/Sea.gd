extends RefCounted
# Surface swimming shares the lagoon. The submerged basin has its own XZ chart and a continuous depth axis.
const LAKE=preload('res://src/Lagoon.gd')
const MOUTH:=Vector2(15.5,-1.5)
const POINTS:=[Vector2(6,0),Vector2(24,-9),Vector2(36,16),Vector2(56,-23),Vector2(72,12),Vector2(97,-8),Vector2(88,34),Vector2(50,2),Vector2(41,-31)]
const KEYS:=['sea_eye','sea_breath','sea_nursery','sea_ridge','sea_net','sea_mouth','sea_fan','sea_ring','sea_shell']
const AIR:=[1,3,6]
const MIN_DEPTH:=.7
const BOTTOM_GAP:=.78
const MAX_AIR:=82.0
const LIM:=Vector2(108,54)
const ALT_SHORES:Array[Vector2]=[Vector2(42,0),Vector2(54,12.5),Vector2(66,0),Vector2(54,-12.5)]
static func nearest_shore(q:Vector2)->Vector2:
	var best:=ALT_SHORES[0]
	var dist:=q.distance_squared_to(best)
	for sh:Vector2 in ALT_SHORES:
		var d:=q.distance_squared_to(sh)
		if d<dist:
			dist=d
			best=sh
	return best
static func make()->Dictionary:
	return {'aim':-1,'gift':false,'scout':point(4),'swim':false,'active':false,'depth':0.0,'air':MAX_AIR,'shore':Vector2(42,0),'seen':{},'trail':{},'breach':false,'net':'tied','garden':'bare','age':0.0,'link':false,'shell':false,'alarm':false,'rescue':false,'escaped':0.0}

static func floor_depth(q:Vector2)->float:
	return 9.8+15.0*smoothstep(39.0,85.0,q.x)+1.1*sin(q.x*.137+q.y*.061)+.62*cos(q.y*.222)

static func level(i:int)->float:
	if i==0: return 3.0
	return floor_depth(POINTS[i])-(3.0 if i in AIR else 1.55)

static func point(i:int)->Vector3:
	return Vector3(POINTS[i].x,-level(i),POINTS[i].y)

static func where(s:Variant)->Vector3:
	return Vector3(s.p.x,-s.atlas.sea.depth,s.p.y)

static func valid(data:Dictionary)->bool:
	var a:Variant=data.atlas.sea
	if not a is Dictionary: return false
	if not a.aim is int or a.aim< -1 or a.aim>=POINTS.size(): return false
	if not a.scout is Vector3 or not a.scout.is_finite() or a.scout.length()>145: return false
	for k:String in ['gift','active','swim','breach','link','shell','alarm','rescue']:
		if not a.get(k) is bool: return false
	for k:String in ['depth','air','age','escaped']:
		if not a.get(k) is float or not is_finite(a[k]) or a[k]<0: return false
	if a.air>MAX_AIR or a.escaped>1 or a.age>1 or not a.trail is Dictionary or not a.seen is Dictionary: return false
	if a.net not in ['tied','cut','fed'] or a.garden not in ['bare','seeded','ripe']: return false
	if not a.shore is Vector2 or not a.shore.is_finite() or not water(a.shore): return false
	for k in a.seen:
		if not k is int or k<0 or k>=POINTS.size(): return false
	if a.aim>=0 and not a.seen.has(a.aim) and not (a.aim==5 and a.shell): return false
	if a.rescue and not a.active: return false
	if a.garden=='ripe' and a.age<1.0: return false
	for k in a.trail:
		if not k is Vector2i: return false
	if a.active or a.swim:
		if data.inside or data.deep or data.zone!=0 or data.lake.riding or (a.active and a.swim): return false
	if a.active: return data.p.x>=0 and data.p.x<=LIM.x and absf(data.p.y)<=LIM.y and a.depth>=MIN_DEPTH and a.depth<=floor_depth(data.p)-BOTTOM_GAP+.001
	return a.depth==0 and (not a.swim or water(data.p))

static func water(p:Vector2)->bool:
	var r:=p.distance_to(LAKE.CENTER)
	return r>4.44 and r<14

static func can_swim(s:Variant)->bool:
	if s.deep or s.inside or s.zone!=0 or s.lake.riding or s.atlas.sea.active or s.atlas.sea.swim: return false
	var r:float=s.p.distance_to(LAKE.CENTER)
	return r>=3.4 and r<=15.6

static func reset(s:Variant)->void:
	s.velocity=Vector2.ZERO
	s.roll=0.0
	s.held=false
	s.sense=false
	s.bite=0.0
	s.injury=maxf(s.injury,2.0)
	s.dirty=true

static func start(s:Variant)->void:
	if not can_swim(s): return
	var a:Dictionary=s.atlas.sea
	var ray:Vector2=LAKE.CENTER.direction_to(s.p)
	var outer:bool=s.p.distance_to(LAKE.CENTER)>9
	s.p=LAKE.CENTER+ray*clampf(s.p.distance_to(LAKE.CENTER),5.3,13.2)
	s.face=-ray if outer else ray
	a.swim=true
	reset(s)
	s.say('sea_float','water')

static func enter(s:Variant,from_cave:bool)->void:
	var a:Dictionary=s.atlas.sea
	if from_cave:
		if not s.deep or not s.at(MOUTH,2.3): return
		a.link=true
		s.deep=false
		s.den.sneak=false
		s.p=POINTS[5]+Vector2(-3.4,0)
		s.face=Vector2.LEFT
		a.depth=level(5)
	else:
		if not a.swim: return
		a.shore=s.p
		s.p=POINTS[0]
		s.face=Vector2.RIGHT
		a.depth=level(0)
	a.air=MAX_AIR
	a.swim=false
	a.active=true
	a.gift=false
	a.alarm=false
	a.rescue=false
	reset(s)
	s.fact('sea_first')
	s.say('sea_first','water')

static func surface(s:Variant)->void:
	var a:Dictionary=s.atlas.sea
	if not a.active: return
	s.p=a.shore
	s.face=LAKE.CENTER.direction_to(s.p)
	a.active=false
	a.swim=true
	a.depth=0.0
	a.air=MAX_AIR
	a.alarm=false
	a.rescue=false
	reset(s)
	s.say('sea_back','water')

# Both collision and display consume the same immutable spire layout, even before the first render.
static var ridges:Array[Vector4]=[]
static func formations()->Array[Vector4]:
	if not ridges.is_empty(): return ridges
	var rng:=RandomNumberGenerator.new()
	rng.seed=41874
	var groups:=0
	for attempt in 300:
		var center:=Vector2(rng.randf_range(6,102),rng.randf_range(-48,48))
		var free:=true
		for site:Vector2 in POINTS:
			if center.distance_to(site)<14: free=false
		if not free: continue
		for j in rng.randi_range(3,5):
			var q:=center+Vector2(rng.randf_range(-3,3),rng.randf_range(-3,3))
			var h:=minf(rng.randf_range(3.5,10.0),floor_depth(q)-2.8)
			ridges.append(Vector4(q.x,q.y,h,rng.randf_range(.82,1.94)))
		groups+=1
		if groups>=22: break
	return ridges

static func depth_limit(q:Vector2)->float:
	var cap:=floor_depth(q)-BOTTOM_GAP
	for rock:Vector4 in formations():
		var delta:=Vector2(rock.x-q.x,rock.y-q.y)
		if delta.length_squared()>20: continue
		var rad:float=maxf(0.0,delta.length()-.42)/rock.w
		if rad>1.93: continue
		var h:float=rock.z*maxf(0,1.0-pow(rad/1.14,1.25))
		cap=minf(cap,floor_depth(Vector2(rock.x,rock.y))-.55-h)
	return cap

static func move(s:Variant,dt:float,input:Vector2,fast:bool,axis:float)->void:
	var a:Dictionary=s.atlas.sea
	if input.length_squared()>.01: s.face=input.normalized()
	var boost:bool=fast and input.length_squared()>.01 and s.energy>1.0
	s.energy=clampf(s.energy+dt*(-12 if boost else 6),0,100)
	var speed:float=(6.8 if boost else 4.3)*(.84 if s.cargo!='' else 1.0)
	var flow:=Vector2.ZERO
	if a.active and a.depth>5.0 and s.p.x>32 and s.p.x<85 and absf(s.p.y)<13:
		var rain_mult:=1.35 if (s.rain() and not a.breach) else 1.0
		flow=Vector2((1.55 if not a.breach else -.46)*rain_mult,.37*sin(s.seconds*.48)*rain_mult)
	s.velocity=s.velocity.move_toward(input.limit_length()*speed+flow,dt*16.0)
	var q:Vector2=s.p+s.velocity*dt
	if a.swim:
		s.p=q
		if not water(q):
			a.swim=false
			reset(s)
			s.say('sea_land','water')
		return
	q=q.clamp(Vector2(0,-54),LIM)
	# Slide past cliffs. Ascending always works, even in a narrow pocket.
	if depth_limit(q)<a.depth-.32:
		var side:=Vector2(q.x,s.p.y)
		if depth_limit(side)<a.depth-.32: side=Vector2(s.p.x,q.y)
		q=side if depth_limit(side)>=a.depth-.32 else s.p
	s.p=q
	if a.rescue: axis=-1.0
	a.depth=clampf(a.depth+clampf(axis,-1,1)*dt*4.25,MIN_DEPTH,depth_limit(s.p))
	var breathing:bool=a.depth<1.15
	for i:int in AIR:
		if s.at(POINTS[i],2.9) and a.depth<=level(i)+2.4: breathing=true
	if a.depth<=MIN_DEPTH+.01 and axis<0:
		surface(s)
		return
	var cost:=1.0+float(a.depth)*.026+(.46 if boost else 0.0)
	if input.length()<0.2 and depth_limit(s.p)<floor_depth(s.p)-2.0:
		cost*=0.7
	a.air=clampf(a.air+dt*(24.0 if breathing else -cost),0,MAX_AIR)
	if a.air>25.0: a.alarm=false
	if a.air<16.0 and not a.alarm:
		a.alarm=true
		s.say('sea_low','web')
	if a.air<=0.0 and not a.rescue:
		a.rescue=true
		s.say('sea_rescue','water')
		s.dirty=true

static func near(s:Variant,r:float=2.65)->int:
	var pos:=where(s)
	for i in POINTS.size():
		if pos.distance_to(point(i))<=r: return i
	return -1

static func act_key(s:Variant)->String:
	var a:Dictionary=s.atlas.sea
	if a.swim: return 'sea_dive'
	if s.deep and s.at(MOUTH,2.3): return 'sea_tunnel'
	if not a.active: return ''
	if a.rescue: return 'sea_leave'
	var i:=near(s)
	match i:
		0: return 'sea_leave'
		1,3,6: return 'sea_inhale'
		2:
			if a.garden=='ripe' and s.cargo=='': return 'sea_pick'
			if a.garden=='bare' and (s.cargo=='seed' or a.net!='tied'): return 'sea_plant'
			return 'sea_inspect'
		4:
			if a.net=='tied': return 'sea_feed' if s.cargo=='fungus' else 'sea_cut'
		5: return 'sea_cave'
		7: return 'sea_valve'
		8:
			if not a.shell: return 'sea_listen'
	return 'sea_sonar'

static func objective(a:Dictionary)->int:
	if a.air<16: return -1
	if a.aim>=0: return a.aim
	if not a.seen.has(1): return 1
	if not a.shell: return 8
	if a.net=='tied': return 4
	if not a.link: return 5
	if a.garden=='seeded': return 7
	return 2

static func target(s:Variant)->int:
	var i:=objective(s.atlas.sea)
	if i>=0: return i
	var best:=INF
	for id:int in AIR:
		var d:float=s.p.distance_to(POINTS[id])
		if d<best:
			best=d
			i=id
	return i

static func act(s:Variant,k:String)->void:
	if k!=act_key(s): return
	var a:Dictionary=s.atlas.sea
	match k:
		'sea_dive': enter(s,false)
		'sea_tunnel': enter(s,true)
		'sea_leave': surface(s)
		'sea_cave':
			a.active=false
			a.depth=0.0
			a.air=MAX_AIR
			a.link=true
			s.deep=true
			s.den.seen=true
			s.den.grace=4.0
			s.p=MOUTH+Vector2(0,3.1)
			s.den.last_safe=s.p
			s.face=Vector2.DOWN
			reset(s)
			s.fact('sea_join')
			s.say('sea_join','echo_sfx')
		'sea_sonar':
			s.sense=not s.sense
			s.say('sea_ping' if s.sense else 'normal','echo_sfx')
		'sea_inhale':
			a.air=MAX_AIR
			s.say('sea_filled','water')
		'sea_feed','sea_cut':
			if k=='sea_feed': s.cargo=''
			a.scout=point(4)
			a.net='fed' if k=='sea_feed' else 'cut'
			s.fact('sea_friends' if k=='sea_feed' else 'sea_freed')
		'sea_plant':
			if a.net=='tied': s.cargo=''
			a.garden='seeded'
			a.age=0.0
			s.say('sea_growing','water')
		'sea_pick':
			s.cargo='fungus'
			a.garden='bare'
			a.age=0.0
			s.fact('sea_crop')
		'sea_inspect': s.say('sea_growing' if a.garden=='seeded' else 'sea_free_jaws' if a.garden=='ripe' else 'sea_help')
		'sea_valve':
			a.breach=not a.breach
			s.say('sea_reversed' if a.breach else 'sea_fast','water')
		'sea_listen':
			a.shell=true
			s.fact('sea_song')
			s.audio_event='chime'
	s.dirty=true

static func shoal(a:Dictionary)->Vector3:
	var pos:=point(4).lerp(point(2),a.escaped)
	pos.y=maxf(pos.y,1.35-depth_limit(Vector2(pos.x,pos.z)))
	return pos

# One fed fry can see a struggling diver within its local radius and physically bring a bubble.
static func scout_step(s:Variant,dt:float,live:bool)->void:
	var a:Dictionary=s.atlas.sea
	var home:=shoal(a)
	if a.net!='fed':
		a.scout=home
		return
	var pos:=where(s)
	var help:bool=live and a.active and a.alarm and not a.gift and not a.rescue and a.scout.distance_to(pos)<12.0 and home.distance_to(pos)<18
	var goal:Vector3=pos+Vector3.UP*.32 if help else home
	a.scout=a.scout.move_toward(goal,dt*(6.8 if help else 4.1))
	a.scout.y=maxf(a.scout.y,.38-depth_limit(Vector2(a.scout.x,a.scout.z)))
	if help and a.scout.distance_to(goal)<.85:
		a.gift=true
		a.air=minf(MAX_AIR,a.air+24.0)
		a.alarm=false
		s.fact('sea_aid')
		s.say('sea_aid','water')
		s.dirty=true

static func step(s:Variant,dt:float,live:bool)->void:
	var a:Dictionary=s.atlas.sea
	if a.net!='tied': a.escaped=minf(1.0,a.escaped+dt/18.0)
	if a.net!='tied': scout_step(s,dt,live)
	if a.garden=='seeded':
		a.age=minf(1.0,a.age+dt*(.036 if a.net=='fed' else .018)*(1.5 if a.breach else 1.0))
		if a.age>=1.0:
			a.garden='ripe'
			s.dirty=true
	if not live or not a.active: return
	a.trail[Vector2i(floori(s.p.x/3),floori(s.p.y/3))]=true
	var idx:=near(s,5.5)
	if a.aim>=0 and near(s)==a.aim:
		a.aim=-1
		s.dirty=true
	if idx>=0 and not a.seen.has(idx):
		a.seen[idx]=true
		s.fact(KEYS[idx])
	if s.p.x>62 and a.depth>14: s.fact('sea_dark')
