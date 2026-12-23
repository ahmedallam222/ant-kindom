extends RefCounted
# No scene nodes. All environmental changes, witnesses and in-transit positions live in s.lake.
const CENTER:=Vector2(54,0)
const DOCK:=Vector2(39.8,0)
const FAR:=Vector2(49.9,0)
const ROOT:=Vector2(54,-15)
const POST:=Vector2(57.8,0)
const BANK:=Vector2(68.3,0)
const REFUGE:=Vector2(73,8)
const PERCH:=[Vector2(41,-5),Vector2(49,-13),Vector2(65,-8)]
const COVER:=Vector2(37,4)
const DUR:={'warn':1.12,'strike':0.42,'rest':3.5}

static func make() -> Dictionary:
	return {'boat':DOCK,'target':DOCK,'riding':false,'frog':PERCH[0],'aim':DOCK,'phase':'idle','age':0.0,'hit':false,'miss':0,'perch':0,'relocating':false,'bridge':false,'built_by':'','fruit':true,'offered':false,'pilots':0,'party':Vector2(56.7,1.4),'route':0,'arrived':false,'rescued':false,'rest':0.0,'signal':false,'distract':0.0,'decoy':DOCK,'seen':false,'history':[],'help_pos':Vector2(28,-16),'helper_step':0}

static func land(q:Vector2, bridge:bool) -> bool:
	var radius:=q.distance_to(CENTER)
	return radius>=14.0 or radius<=4.44 or (absf(q.x-54.0)<=0.97 and q.y<=-3.2) or (bridge and q.x>56.8 and absf(q.y)<=0.94)

static func level(q:Vector2) -> float:
	if q.distance_to(CENTER)<4.55: return 0.19
	if absf(q.x-54)<1.01 and q.y>=-15 and q.y< -3.2: return 0.22
	if q.x>=57 and q.x<=69 and absf(q.y)<1 and q.distance_to(CENTER)<14: return 0.22
	return 0.0

static func action(s:Variant) -> String:
	var l:Dictionary=s.lake
	if l.riding: return 'sailing'
	if s.at(CENTER,1.85) and l.fruit and s.cargo=='': return 'pearl_get'
	if s.at(POST,1.5) and not l.bridge: return 'bridge_make'
	if s.at(BANK,1.6) and not l.bridge: return 'bridge_make'
	if s.at(REFUGE,2.2) and s.cargo=='pearl': return 'offer'
	if s.at(REFUGE,2.2) and l.arrived and not s.known.has('witness'): return 'listen_party'
	if s.at(DOCK,1.95) or s.at(FAR,1.95):
		var loc:=DOCK if s.at(DOCK,1.95) else FAR
		if l.boat.distance_to(loc)<0.08 and l.target==loc: return 'ride'
		return 'beckon'
	if s.cargo=='seed' and s.at(l.frog,10) and l.phase=='idle': return 'decoy'
	return ''

static func act(s:Variant,k:String) -> void:
	var l:Dictionary=s.lake
	match k:
		'ride':
			l.riding=true
			l.target=FAR if l.boat==DOCK else DOCK
			s.velocity=Vector2.ZERO
			s.p=l.boat
			s.say('sail','water')
		'beckon':
			l.target=DOCK if s.at(DOCK,1.95) else FAR
			s.say('called','water')
		'sailing': s.say('sail','water')
		'pearl_get':
			l.fruit=false
			s.cargo='pearl'
			s.fact('pearl_found')
		'bridge_make':
			l.bridge=true
			l.built_by='player'
			l.history.append(['log',s.seconds,s.p])
			s.fact('branch')
		'offer':
			l.offered=true
			s.cargo=''
			l.history.append(['pearl',s.seconds,s.p])
			s.fact('lit')
		'listen_party': s.fact('witness')
		'decoy':
			s.cargo=''
			l.decoy=s.p+(l.frog-s.p).normalized().rotated(0.8)*4.1
			l.distract=2.0
			warn(s,l.decoy)

static func warn(s:Variant,point:Vector2) -> void:
	var l:Dictionary=s.lake
	l.phase='warn'
	l.age=0.0
	l.aim=point
	l.hit=false
	s.say('tongue','croak')

static func frog_step(s:Variant,dt:float,away:bool) -> void:
	var l:Dictionary=s.lake
	l.age+=dt
	l.distract=maxf(0.0,l.distract-dt)
	var visible:bool=not away and not s.inside and not l.riding and not s.at(COVER,2.3) and not s.at(CENTER,4.6)
	if l.relocating:
		var point:Vector2=PERCH[l.perch]
		l.frog=l.frog.move_toward(point,dt*4.5)
		l.aim=point
		if l.frog==point:
			l.relocating=false
			l.aim=DOCK if l.perch==0 else (ROOT if l.perch==1 else BANK)
		return
	match l.phase:
		'idle':
			if visible and s.at(l.frog,7.8) and s.velocity.length()>0.85 and s.injury<=0:
				warn(s,s.p)
		'warn':
			if l.age>=DUR.warn:
				l.phase='strike'
				l.age=0.0
		'strike':
			if not l.hit and l.age>=0.14:
				l.hit=true
				if visible and s.at(l.aim,1.42) and s.roll<=0 and s.injury<=0:
					s.hp-=28
					s.injury=2.4
					l.miss=0
					s.say('frog_hit','water')
					if s.hp<=0:
						if s.has_method('note_faint'): s.note_faint()
						s.drop()
						s.p=COVER
						s.hp=100
						s.say('shore_respawn')
				else:
					l.miss+=1
					if not away and not s.inside and s.at(l.frog,12): s.fact('frog_miss')
			if l.age>=DUR.strike:
				l.phase='rest'
				l.age=0.0
		'rest':
			if l.age>=DUR.rest:
				l.phase='idle'
				l.age=0.0
				if l.miss>=2:
					l.miss=0
					l.perch=(l.perch+1)%PERCH.size()
					l.relocating=true
					if not away and not s.inside and s.at(l.frog,12): s.fact('shift')

static func convoy(s:Variant,dt:float,away:bool) -> void:
	var l:Dictionary=s.lake
	if l.arrived: return
	if s.share and not l.bridge:
		var waypoints:=[Vector2(44,-19),Vector2(69,-18),BANK]
		if l.helper_step<3:
			var q:Vector2=waypoints[l.helper_step]
			l.help_pos=l.help_pos.move_toward(q,dt*2.0)
			if l.help_pos==q: l.helper_step+=1
	if not l.bridge:
		l.party=l.party.move_toward(POST,dt*0.88)
		if l.party==POST and s.rain():
			l.rest+=dt
			if l.rest>29.0:
				l.signal=true
				if s.share and l.helper_step==3:
					l.built_by='red'
					l.bridge=true
					l.history.append(['red',s.seconds,BANK])
		return
	var dest:Vector2=[Vector2(68.75,0),Vector2(71,2),REFUGE][l.route]
	l.party=l.party.move_toward(dest,dt*(1.64 if l.offered else 1.05))
	if l.party==dest:
		l.route+=1
		if l.route==3:
			l.arrived=true
			l.rescued=l.built_by=='player'
			l.history.append(['arrival',s.seconds,REFUGE])
			if not away and not s.inside and s.at(REFUGE,7): s.fact('safe' if l.rescued else 'red_help')

static func step(s:Variant,dt:float,away:bool=false) -> void:
	var l:Dictionary=s.lake
	if l.boat!=l.target:
		var speed:float=1.45 if l.riding and s.cargo!='' else 2.55
		l.boat=l.boat.move_toward(l.target,speed*dt)
		if l.riding:
			s.p=l.boat
			if l.boat==l.target:
				l.riding=false
				l.pilots+=1
				s.dirty=true
				if not away: s.fact('ferried')
	frog_step(s,dt,away)
	convoy(s,dt,away)
	if away or s.inside or s.p.x<25: return
	if s.p.x>33: s.fact('lake')
	if s.at(DOCK,4.6): s.fact('shore')
	if s.at(ROOT,3.0): s.fact('north')
	if s.at(CENTER,4.51): s.fact('island')
	if s.at(POST,2.7) and not l.bridge: s.fact('stranded')
	if s.at(BANK,3.0) and not l.bridge: s.fact('east')
	if s.at(REFUGE,5):
		s.fact('sanctuary')
		if l.arrived: s.fact('safe' if l.rescued else 'red_help')
	if s.at(COVER,2.25): s.fact('reed_hide')
