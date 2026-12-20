extends RefCounted
const D=preload('res://src/Depths.gd')
const Offline=preload('res://src/Away.gd')
var deep:=false
var den:Dictionary=D.make()
var away:Dictionary={}
var recap:Dictionary={}
var surface_trail:Dictionary={}
var pin:Dictionary={}

const Buddy=preload('res://src/Companion.gd')
var bond:Dictionary=Buddy.init()
var low_fx:=false
var muted:=false
var lefty:=false
const Brains=preload('res://src/Brains.gd')
const L=preload('res://src/Lagoon.gd')
var intel:Dictionary={}
var lake:Dictionary=L.make()
# Logical space is the XZ plane. Surface height is shared by movement and the renderer.
const HOME := Vector2(0,18)
const EXIT := Vector2(0,-5)
const STORE := Vector2(-3,1)
const CAP := Vector2(0,-16)
const PLUG := Vector2(-3.36,-16.0)
const WEB := Vector2(1,0)
const ANCHOR := Vector2(-0.6,1.2)
const LURE := Vector2(4,1)
const STEM := Vector2(-9,10)
const POOL := Vector2(9,9)
const DRAIN := Vector2(5.7,9)
const COOKIE := Vector2(17,-6)
const RED := Vector2(28,-16)
const CRYSTAL := Vector2(-24,-12)
const RAMP_END := Vector2(-9,-10)
const WALK := 4.0
const RUN := 7.0
const REACH := 1.65
const SAVE_FIELDS := ['lefty','deep','den','away','recap','surface_trail','pin','muted','bond','low_fx','lake','intel','p','face','inside','seconds','cargo','items','energy','hp','nova','scout','rescuer','spider','vibration','hunt','stun','escaped_at','stocks','remaining','known','workers','taken','share','drained','caravan','alarm','clock_base','accounted','game_seed','lang','trail','water_saved','leg','ant_name','injury','stamina_delay','bite','lure_time','overcast']
var p := Vector2(0,2)
var face := Vector2.UP
var inside := true
var seconds := 0.0
var cargo := ''
var items: Array = []
var energy := 100.0
var hp := 100.0
var nova := 'crossing'
var scout := Vector2(8,-2)
var rescuer := ''
var spider := Vector2(2,-2.6)
var vibration := WEB
var hunt := 0.0
var stun := 0.0
var escaped_at := 0.0
var stocks := 12
var remaining := 12
var known: Array = []
var workers: Array = []
var taken := 0
var share := false
var drained := false
var caravan := Vector2(28,-16)
var alarm := 0.0
var clock_base := 0
var accounted := 0
var game_seed := 8814
var lang := 'ar'
var trail := false
var water_saved := ''
var leg := false
var ant_name := 'ندى'
var injury := 0.0
var stamina_delay := 0.0
var bite := 0.0
var lure_time := 0.0
var overcast := -1
var sense := false
var notice := ''
var ttl := 0.0
var audio_event := ''
var dirty := false
var velocity := Vector2.ZERO
var roll := 0.0
var held := false
var skip_spider := false
var block_scent := false

func _init() -> void:
	items = [{'kind':'seed','at':Vector2(-1,5),'inside':false},{'kind':'seed','at':Vector2(3,4),'inside':false},{'kind':'crumb','at':Vector2(1,0),'inside':true},{'kind':'crumb','at':Vector2(-2.4,14),'inside':false}]
	for pos in [Vector2(-5.8,7.9),Vector2(5.8,7.9),Vector2(-4,-6.1),Vector2(4,-6.1)]:
		items.append({'kind':'seed','at':pos,'inside':false,'deep':true})
	for i in 10:
		workers.append({'at':HOME+Vector2(-1.0-i*0.65,0.2*sin(i)),'load':false,'goal':0,'delay':i*1.7,'informed':false,'side':i%2,'via':false})

func say(key:String, sound:String='bell') -> void:
	notice=key
	ttl=3.2
	audio_event=sound

func fact(key:String) -> void:
	if not known.has(key):
		known.append(key)
		say(key)
		dirty=true

func rain() -> bool:
	return overcast==1 if overcast>=0 else fmod(seconds,120.0)>80.0

func depth() -> float:
	return 0.38 if rain() and not drained else 0.03

static func height(q:Vector2) -> float:
	if q.x>36: return L.level(q)
	var bridge:float=3.8*clampf((10.0-q.y)/9.0,0,1)*clampf((q.y+19.0)/9.0,0,1)*clampf((2.7-absf(q.x+9.0))/1.4,0,1)
	return maxf(bridge,0.92*clampf((4.4-q.distance_to(CAP))/1.5,0,1))

func at(q:Vector2, radius:float=REACH) -> bool:
	return p.distance_squared_to(q)<radius*radius

func item_index() -> int:
	var best:float=REACH
	var result := -1
	for i in items.size():
		var d:float=p.distance_to(items[i].at)
		if items[i].get('deep',false)==deep and items[i].inside==inside and d<best and (not deep or D.segment(p,items[i].at,den)):
			best=d
			result=i
	return result

func action() -> String:
	if deep: return D.action(self)
	if inside:
		if at(D.NEST,1.64): return 'down_nest'
		if at(EXIT,1.9): return 'exit'
		if at(STORE,2) and cargo!='' and cargo not in ['seed','pearl']: return 'deliver'
	else:
		if at(CRYSTAL,2.3) and known.has('cave'): return 'down_west'
		if at(D.LAKE,1.95): return 'down_east'
		var special:=L.action(self)
		if special!='': return special
		if at(HOME,1.9): return 'enter'
		if cargo=='seed' and at(WEB,5.5) and nova in ['crossing','caught']: return 'lure'
		if at(ANCHOR) and nova in ['caught','crossing'] and cargo=='': return 'cut'
		if at(DRAIN) and not drained and cargo=='': return 'drain'
		if at(COOKIE,2.4) and taken<6 and cargo=='': return 'split' if not share else 'take_cookie'
		if at(PLUG,1.23) and not known.has('mark') and cargo=='': return 'unplug'
		if at(CAP,1.35) and not known.has('mark'): return 'align'
		if at(CAP,3.5) and cargo=='' and remaining>0: return 'take'
		if at(CRYSTAL,2.5) and not known.has('cave'): return 'listen'
	if cargo!='': return 'drop'
	var idx := item_index()
	if idx>=0: return 'pick_'+str(items[idx].kind)
	return 'look'

func drop() -> void:
	if cargo!='':
		items.append({'at':p,'inside':inside,'kind':cargo,'deep':deep})
		cargo=''

func free_scout(who:String) -> void:
	if not nova in ['caught','crossing']: return
	rescuer=who
	if who=='player':
		bond.trust+=1
		Buddy.remember(self,'saved')
	nova='prevented' if nova=='crossing' else ('injured' if who=='' else 'freed')
	escaped_at=seconds
	if who=='player': fact('prevented' if nova=='prevented' else 'freed')
	dirty=true

func interact() -> void:
	var a := action()
	dirty=true
	audio_event='pop'
	if deep:
		D.act(self,a)
		return
	match a:
		'down_west','down_east','down_nest': D.portal(self,a)
		'ride','beckon','sailing','pearl_get','bridge_make','offer','listen_party','decoy': L.act(self,a)
		'exit':
			inside=false
			p=HOME+Vector2(0,-1.87)
			face=Vector2.UP
			say('outside')
		'enter':
			inside=true
			p=EXIT+Vector2(0,1)
			face=Vector2.DOWN
			say('nest')
		'deliver':
			stocks+=1
			if cargo=='fungus':
				den.delivered+=1
				hp=minf(100,hp+25)
				fact('fungus_home')
				if den.fixed: say('supply_open')
				D.record(self,'harvest','player')
			elif cargo=='sugar':
				trail=true
				fact('route')
			else: say('stored')
			cargo=''
		'pick_seed','pick_crumb','pick_sugar','pick_pearl','pick_fungus':
			cargo=items.pop_at(item_index()).kind
			say('loaded')
		'drop': drop()
		'lure':
			cargo=''
			vibration=LURE
			hunt=5.0
			lure_time=5.0
			say('distracted','web')
		'cut':
			bite=0.42
			if lure_time<=0:
				vibration=ANCHOR
				hunt=2.3
			free_scout('player')
		'drain':
			drained=true
			if water_saved=='': water_saved='player'
			fact('channel')
		'split':
			share=true
			fact('peace')
		'take_cookie':
			taken+=1
			cargo='crumb'
		'align': fact('mark')
		'unplug':
			known.append('mark')
			fact('mud')
		'take':
			remaining-=1
			cargo='sugar'
			say('return')
		'listen': fact('cave')
		'look':
			sense=not sense
			say('smell' if sense else 'normal')

func chomp() -> void:
	if lake.riding: return
	if cargo!='':
		say('full','pop')
		return
	if bite>0: return
	if deep:
		if action()=='excavate': interact()
		else:
			bite=0.46
			D.noise(self,p,12.0,'bite')
			audio_event='echo_sfx'
		return
	bite=0.46
	audio_event='pop'
	if inside: return
	if action()=='cut':
		interact()
	elif at(spider,1.6) and face.dot(p.direction_to(spider))>0.15:
		stun=1.8
		hunt=0
	elif at(COOKIE,2.4) and taken<6:
		taken+=1
		cargo='crumb'
		say('loaded')

func walk(dt:float, input:Vector2, sprint:bool) -> void:
	if lake.riding:
		velocity=Vector2.ZERO
		return
	if input.length_squared()>0.01: face=input.normalized()
	if sprint and not held and energy>=18 and input.length()>0.1:
		roll=0.19
		energy-=18
	held=sprint
	roll=maxf(0,roll-dt)
	var run:bool=sprint and energy>0.5 and input.length()>0.1
	if run:
		energy=maxf(0,energy-12*dt)
		stamina_delay=0.8
	elif stamina_delay<=0: energy=minf(100,energy+8*dt)
	stamina_delay-=dt
	var speed:float=10.0 if roll>0 else (RUN if run else WALK)
	if cargo!='': speed*=0.78
	if deep and den.sneak and not sprint: speed=1.38
	if not inside and not deep and at(POOL,3.4) and depth()>0.2: speed*=0.4
	velocity=velocity.move_toward(input.limit_length()*speed,dt*52.0)
	var q:=p+velocity*dt
	if deep:
		var previous:=p
		p=D.slide(p,q,den)
		velocity=(p-previous)/maxf(dt,0.0001)
		return
	var bounds:=Vector2(6.2,5.9) if inside else Vector2(35.5,29.5)
	q=q.clamp(-bounds,bounds if inside else Vector2(77,29.5))
	if not inside:
		if q.x>=38.0 and not L.land(q,lake.bridge):
			if L.land(Vector2(p.x,q.y),lake.bridge): q.x=p.x
			elif L.land(Vector2(q.x,p.y),lake.bridge): q.y=p.y
			else: q=p
		if q.x<35 and absf(height(q)-height(p))>q.distance_to(p)*1.04+0.0001:
			q.x=p.x
		if q.distance_to(POOL)<2.9 and depth()>0.2 and not at(POOL,2.9): q=POOL+POOL.direction_to(q)*2.91
	p=q

func tick(dt:float, input:Vector2=Vector2.ZERO, sprint:bool=false) -> void:
	seconds+=dt
	ttl-=dt
	bite=maxf(0,bite-dt)
	injury=maxf(0,injury-dt)
	walk(dt,input,sprint)
	var nest_layer:=inside
	inside=inside or deep
	wildlife(dt)
	colony(dt)
	L.step(self,dt)
	inside=nest_layer
	D.step(self,dt,deep)
	if inside and den.loads>0: fact('runner_home')
	if inside or deep: return
	surface_trail[Vector2i(floori(p.x/3.0),floori(p.y/3.0))]=true
	if at(D.LAKE,4): fact('lake_cave')
	if at(CRYSTAL,4) and den.vent=='open': fact('garden_spores')
	if at(Vector2(11,16),4.5): fact('water_hint')
	if at(WEB,8) and nova=='caught' and not known.has('threads'): fact('threads')
	if at(STEM,2.8): fact('stem')
	if at(RAMP_END,3.0): fact('vista')
	if at(CAP,4.5): fact('found')
	if at(PLUG,2.3) and not known.has('mark'): fact('seep')
	if at(COOKIE,5.0): fact('biscuit')
	if at(POOL,5.8): fact('pond')
	if at(CRYSTAL,6): fact('echo')
	if at(RED,3): fact('rivals')
	if at(scout,2.4) and nova=='injured' and not bond.aid: fact('alone')

func wildlife(dt:float) -> void:
	stun=maxf(0,stun-dt)
	hunt=maxf(0,hunt-dt)
	lure_time=maxf(0,lure_time-dt)
	if nova=='crossing':
		scout=scout.move_toward(WEB,dt*0.77)
		if scout==WEB:
			nova='caught'
			dirty=true
	elif nova=='caught':
		if seconds>=90.0: free_scout('')
		elif lure_time>0 and spider.distance_to(LURE)<0.65: free_scout('player')
	elif nova in ['freed','prevented','injured']:
		Buddy.tick(self,dt)
	if skip_spider or stun>0: return
	if hunt<=0 and not inside and at(WEB,3.45) and velocity.length()>0.4 and nova in ['caught','crossing']:
		vibration=p
		hunt=1.55
		if injury<=0: audio_event='web'
	if hunt<=1.12 or hunt>2.5:
		spider=spider.move_toward(vibration if hunt>0 else Vector2(2,-2.6),dt*(4.9 if hunt>0 else 1.15))
	if not inside and hunt>0 and hunt<1.13 and at(spider,1.1) and injury<=0 and roll<=0:
		hp-=25
		injury=1.7
		say('danger','web')
		if hp<=0:
			drop()
			p=HOME
			hp=100
			say('hurt')
			dirty=true

func colony(dt:float) -> void:
	if rain() and not drained and water_saved=='':
		alarm+=dt
		if alarm>=12: water_saved='nurse'
	if taken<6 or leg:
		caravan=caravan.move_toward(RED if leg else COOKIE,dt*(1.45 if share else 1.12))
		if caravan==COOKIE and not leg:
			taken+=1
			leg=true
		elif leg and caravan==RED: leg=false
	Brains.step(self,dt)

func nearest_worker() -> int:
	if inside or deep or not sense: return -1
	var limit:=5.75
	var best:=-1
	for i in workers.size():
		var worker:Dictionary=workers[i]
		var d:=p.distance_to(worker.at)
		if d<limit and absf(height(p)-height(worker.at))<1.1:
			limit=d
			best=i
	return best

static func away_units(t:int) -> int:
	return mini(t,28800)*72+clampi(t-28800,0,230400)*12+maxi(0,t-259200)

func advance_absent(dt:float) -> void:
	var prev:=inside
	inside=true
	wildlife(dt)
	colony(dt)
	L.step(self,dt,true)
	inside=prev
	D.step(self,dt,false)

func resume_at(now:int) -> void:
	Offline.resume(self,now)
	var report:=Offline.report(self)
	if not report.is_empty():
		recap=report
		if deep: den.grace=3.5

func begin_play(now:int) -> void:
	if away.is_empty(): return
	clock_base=maxi(now,accounted)
	accounted=clock_base
	Offline.end_episode(self)

func snapshot() -> Dictionary:
	var d:Dictionary={}
	for k in SAVE_FIELDS: d[k]=get(k)
	return d.duplicate(true)

func restore(d:Dictionary) -> void:
	var cloned:=d.duplicate(true)
	for k in SAVE_FIELDS: set(k,cloned[k])
	velocity=Vector2.ZERO
	sense=false
	dirty=false
