extends RefCounted
# Orchid mantis: one local ambush predator between the orchard and the echo arch (west wilds).
# It only simulates while the player is live on the western surface. Offline, indoors or away it idles at home,
# never hurts, never grants facts. Cargo is never changed or damaged; hp never drops below FLOOR_HP.
const HOME:=Vector2(-91,12)
const RADIUS:=11.5
const ROAM:=10.4
const EDGE:=-35.5
const GRACE:=3.0
const WINDUP:=0.95
const WINDUP_CARGO:=1.3
const TELE:=1.9
const STRIKE_AT:=4.6
const DAMAGE:=12.0
const FLOOR_HP:=40.0
const MERCY_HP:=48.0
const KEEP:=2.6
const HIDES:=[Vector2(-95.6,17.2),Vector2(-85.3,6.8),Vector2(-96.8,7.4),Vector2(-86.2,28.6),Vector2(-99.2,-0.5)]
const SAFE:=[Vector2(-103,-4),Vector2(-111,9),Vector2(-108,24),Vector2(-96,32),Vector2(-82,32)]
const QUEST:=[Vector2(-47,13),Vector2(-65,-26),Vector2(-82,32),Vector2(-103,-4),Vector2(-128,-42),Vector2(-137,39),Vector2(-146,0),Vector2(-66,5),Vector2(-107,52)]
const PATROL:=[Vector2(0,0),Vector2(4,2),Vector2(-3,-3),Vector2(2,6),Vector2(-5,1)]
const PHASES:=['rest','alert','stalk','windup','strike','recover','retreat','bait','fooled']
const TXT:={
'mh_territory':['منطقة صيد السرعوف الأوركيدي. تحرّك بهدوء أو دُر حولها.','Orchid mantis hunting ground. Move quietly or go around.'],
'mh_watch':['السرعوف الوردي يلتفت نحوك.','The pink mantis turns toward you.'],
'mh_windup':['يرفع مخالبه! ابتعد عن الحلقة الحمراء.','Claws rising! Leave the red ring.'],
'mh_hit':['ضربة مخلب. حمولتك سليمة، اختبئ تحت خيمة الورق.','Claw hit. Your cargo is safe; reach a leaf tent.'],
'mh_dodged':['أخطأت المخالب. ابتعد قبل الضربة التالية.','The claws missed. Get clear before the next one.'],
'mh_fooled':['انخدع السرعوف بالبذرة. سيتذكر الحيلة.','The mantis fell for the seed. It will remember.'],
'mh_hidden':['أنت مختبئ تحت الأوراق. ابقَ ساكنًا.','Hidden under the leaves. Stay still.'],
'mh_hide':['اختبئ','Hide'],
'mh_peek':['اخرج','Leave'],
'mh_hint_hidden':['ساكن تحت الأوراق: لا يراك ولا يسمعك.','Still under leaves: it cannot see or hear you.'],
'mh_hint_dodge':['الحلقة الحمراء مكان الضربة. تحرّك جانبًا أو تدحرج.','The red ring marks the strike. Step aside or roll.'],
'mh_hint_tent':['اركض إلى خيمة الأوراق الفيروزية وابقَ ساكنًا.','Run to a cyan leaf tent and stay still.'],
'mh_hint_fooled':['السرعوف يشمّ البذرة.','The mantis is sniffing the seed.'],
'mh_hint_bait':['السرعوف يتتبع البذرة. ابتعد بصمت.','The mantis follows the seed. Slip away quietly.'],
'mh_hint_back':['يتراجع السرعوف. هذه فرصتك للابتعاد.','The mantis backs off. Your chance to leave.'],
'mh_hint_quiet':['السرعوف يسمع الركض ويرى أمامه فقط. امشِ ببطء.','It hears running and sees only ahead. Walk slowly.'],
'mh_hint_edge':['الممر الخارجي الآمن يلتف حول عرينه.','The outer path loops safely around its lair.']}

static func make()->Dictionary:
	return {'pos':HOME,'face':Vector2.RIGHT,'goal':HOME,'phase':'rest','t':0.0,'dur':WINDUP,'aware':0.0,'grace':0.0,'cool':0.0,'hid':0.0,'warn':0.0,'fooled':0,'memory':[],'hits':0,'patrol':0,'live':false}

static func valid(h:Variant)->bool:
	if not h is Dictionary: return false
	for key:String in ['pos','face','goal','phase','t','dur','aware','grace','cool','hid','warn','fooled','memory','hits','patrol','live']:
		if not h.has(key): return false
	for key:String in ['pos','face','goal']:
		if not h[key] is Vector2 or not h[key].is_finite(): return false
	if not h.phase is String or h.phase not in PHASES: return false
	for key:String in ['t','dur','aware','grace','cool','hid','warn']:
		if not h[key] is float or not is_finite(h[key]) or h[key]<0.0 or h[key]>600.0: return false
	if h.aware>1.5 or h.face.length_squared()<0.01: return false
	for key:String in ['fooled','hits','patrol']:
		if not h[key] is int: return false
	if h.fooled<0 or h.fooled>99 or h.hits<0 or h.patrol<0 or h.patrol>=PATROL.size() or not h.live is bool: return false
	if not h.memory is Array or h.memory.size()>8: return false
	for q in h.memory:
		if not q is Vector2 or not q.is_finite(): return false
	return h.pos.distance_to(HOME)<=ROAM+0.6

static func near_hide(q:Vector2,r:float)->bool:
	for t:Vector2 in HIDES:
		if q.distance_to(t)<r: return true
	return false

static func hidden(s:Variant,h:Dictionary)->bool:
	var me:Vector2=s.p
	if not near_hide(me,1.7): return false
	return h.hid>0.0 or s.velocity.length()<3.2

static func noise(spd:float,rain:bool)->float:
	var r:=0.0 if spd<0.25 else (12.0 if spd>5.4 else (6.2 if spd>1.9 else 2.4))
	return r*(0.6 if rain else 1.0)

static func fit(q:Vector2)->Vector2:
	var d:=q-HOME
	if d.length()>ROAM: q=HOME+d.normalized()*ROAM
	for t:Vector2 in HIDES:
		var e:=q-t
		if e.length()<KEEP: q=t+(e.normalized() if e.length()>0.001 else Vector2.RIGHT)*KEEP
	return HOME+(q-HOME).limit_length(ROAM)

static func move(h:Dictionary,to:Vector2,speed:float,dt:float)->void:
	var q:Vector2=h.pos.move_toward(to,speed*dt)
	if q.distance_squared_to(h.pos)>0.0001: h.face=h.pos.direction_to(q)
	h.pos=fit(q)

static func turn(h:Dictionary,to:Vector2,dt:float)->void:
	var dir:Vector2=h.pos.direction_to(to)
	if dir.length_squared()>0.01: h.face=h.face.slerp(dir,minf(1.0,dt*6.0))

static func enter(h:Dictionary,phase:String)->void:
	h.phase=phase
	h.t=0.0

static func escape(me:Vector2)->bool:
	var best:=RADIUS-me.distance_to(HOME)
	for t:Vector2 in HIDES: best=minf(best,me.distance_to(t))
	return best<=6.5

static func can_strike(s:Variant,h:Dictionary,me:Vector2)->bool:
	if h.cool>0.0 or h.grace>0.0 or s.hp<=MERCY_HP or hidden(s,h) or near_hide(me,2.3): return false
	return s.cargo=='' or escape(me)

static func bait_pos(s:Variant,h:Dictionary)->Array:
	if h.fooled>0 or s.p.distance_to(h.pos)>30.0: return []
	for it in s.items:
		if it.get('kind','')!='seed' or it.get('inside',false) or it.get('deep',false) or it.get('zone',0)!=0: continue
		var q:Vector2=it.at
		if q.distance_to(HOME)>ROAM-0.8 or near_hide(q,KEEP+0.3) or h.pos.distance_to(q)>9.0: continue
		var known:=false
		for m:Vector2 in h.memory: known=known or m.distance_to(q)<1.5
		if not known: return [q]
	return []

static func bait_here(s:Variant,q:Vector2)->bool:
	for it in s.items:
		if it.get('kind','')=='seed' and not it.inside and not it.get('deep',false) and it.get('zone',0)==0 and it.at.distance_to(q)<0.8: return true
	return false

static func idle(h:Dictionary,dt:float)->void:
	h.live=false
	h.phase='rest'
	h.t=0.0
	h.aware=0.0
	h.hid=0.0
	h.cool=0.0
	h.grace=0.0
	move(h,HOME+PATROL[h.patrol],1.1,dt)

static func strike(s:Variant,h:Dictionary,me:Vector2)->void:
	var hit:bool=not hidden(s,h) and not near_hide(me,1.0) and me.distance_to(h.goal)<TELE and s.roll<=0.0 and s.injury<=0.0
	if hit:
		var dmg:float=DAMAGE*(0.5 if s.cargo!='' else 1.0)
		dmg=minf(dmg,maxf(0.0,s.hp-FLOOR_HP))
		s.hp-=dmg
		s.injury=1.7
		s.velocity=h.pos.direction_to(me)*8.5
		h.hits+=1
		s.say('mh_hit','web')
	elif me.distance_to(h.goal)<TELE+2.5:
		s.say('mh_dodged','pop')
	s.dirty=true
	h.cool=6.0
	enter(h,'strike')

static func step(s:Variant,dt:float,live:bool)->void:
	var h:Dictionary=s.atlas.hunter
	var me:Vector2=s.p
	if not live or me.x>=EDGE or s.hp<=0.0 or not me.is_finite():
		idle(h,dt)
		return
	dt=clampf(dt,0.0,0.25)
	if not h.live:
		h.live=true
		h.grace=GRACE
	h.grace=maxf(0.0,h.grace-dt)
	h.cool=maxf(0.0,h.cool-dt)
	h.warn=maxf(0.0,h.warn-dt)
	h.hid=maxf(0.0,h.hid-dt)
	h.t=minf(60.0,h.t+dt)
	if h.hid>0.0 and not near_hide(me,2.2): h.hid=0.0
	var home_d:=me.distance_to(HOME)
	if home_d<RADIUS+5.0: s.fact('mh_territory')
	var cover:=hidden(s,h)
	var d:float=h.pos.distance_to(me)
	var rain:bool=s.rain()
	var sees:=false
	var hears:=false
	if not cover and home_d<RADIUS+3.0:
		var vr:=6.5 if rain else 9.5
		var dir:Vector2=h.pos.direction_to(me) if d>0.01 else h.face
		sees=d<vr and (h.face.dot(dir)>0.25 or d<1.8)
		hears=d<noise(s.velocity.length(),rain)
	if cover: h.aware=maxf(0.0,h.aware-0.7*dt)
	elif sees or hears:
		var gain:float=maxf(1.1 if hears else 0.0,0.9+0.8*(1.0-d/9.5) if sees else 0.0)
		h.aware=minf(1.0,h.aware+gain*dt)
		if h.phase not in ['windup','strike','bait']: h.goal=me
	else: h.aware=maxf(0.0,h.aware-0.2*dt)
	match h.phase:
		'rest':
			var spot:Vector2=HOME+PATROL[h.patrol]
			if h.pos.distance_to(spot)>0.7: move(h,spot,1.1,dt)
			elif h.t>3.0:
				h.patrol=(h.patrol+1)%PATROL.size()
				h.t=0.0
			var bait:=bait_pos(s,h)
			if h.aware>=0.3:
				if h.warn<=0.0 and not cover:
					h.warn=20.0
					s.say('mh_watch','pop')
				enter(h,'alert')
			elif not bait.is_empty() and h.aware<0.2:
				h.goal=bait[0]
				enter(h,'bait')
		'alert':
			turn(h,h.goal,dt)
			if h.aware<0.04: enter(h,'rest')
			elif h.aware>=0.65 and home_d<=RADIUS+0.5 and h.grace<=0.0 and s.hp>MERCY_HP: enter(h,'stalk')
		'stalk':
			if s.hp<=MERCY_HP or h.t>14.0:
				h.cool=maxf(h.cool,30.0 if s.hp<=MERCY_HP else 4.0)
				enter(h,'retreat')
			elif cover or h.aware<0.05: enter(h,'alert')
			else:
				move(h,h.goal,2.5 if sees else 1.8,dt)
				d=h.pos.distance_to(me)
				if home_d<=RADIUS+0.5 and d<=STRIKE_AT and (sees or d<2.8) and can_strike(s,h,me):
					h.goal=me
					h.dur=WINDUP_CARGO if s.cargo!='' else WINDUP
					s.say('mh_windup','web')
					enter(h,'windup')
				elif h.pos.distance_to(h.goal)<0.8 and not (sees or hears): enter(h,'alert')
		'windup':
			turn(h,h.goal,dt)
			if h.t>=h.dur: strike(s,h,me)
		'strike':
			var gap:float=h.pos.distance_to(h.goal)
			if gap>1.3: move(h,h.pos+h.pos.direction_to(h.goal)*minf(12.0*dt,gap-1.3),1000.0,1.0)
			if h.t>=0.3: enter(h,'recover')
		'recover':
			if h.t>=1.5: enter(h,'retreat')
		'retreat':
			move(h,HOME+PATROL[h.patrol],2.8,dt)
			h.aware=minf(h.aware,0.2)
			if h.t>=3.5 and h.pos.distance_to(HOME+PATROL[h.patrol])<1.5: enter(h,'rest')
		'bait':
			if h.aware>=0.5 or not bait_here(s,h.goal) or h.t>12.0: enter(h,'alert' if h.aware>=0.5 else 'rest')
			else:
				move(h,h.goal,2.0,dt)
				if h.pos.distance_to(h.goal)<1.0:
					h.fooled+=1
					if h.memory.size()<8: h.memory.append(h.goal)
					s.say('mh_fooled','chime')
					s.dirty=true
					h.aware=0.0
					enter(h,'fooled')
		'fooled':
			h.aware=0.0
			if h.t>=3.5: enter(h,'retreat')

static func action(s:Variant)->String:
	if s.p.x>=EDGE or s.zone!=0 or s.inside or s.deep: return ''
	var me:Vector2=s.p
	if not near_hide(me,1.7): return ''
	var h:Dictionary=s.atlas.hunter
	if h.hid>0.0: return 'mh_peek'
	if h.aware>0.05 or h.phase in ['alert','stalk','windup','strike','recover']: return 'mh_hide'
	return ''

static func act(s:Variant,k:String)->void:
	if action(s)!=k: return
	var h:Dictionary=s.atlas.hunter
	match k:
		'mh_hide':
			h.hid=8.0
			s.say('mh_hidden','pop')
		'mh_peek': h.hid=0.0
	s.dirty=true

static func hint(s:Variant)->String:
	if s.p.x>=EDGE or s.zone!=0 or s.inside or s.deep: return ''
	var h:Dictionary=s.atlas.hunter
	var me:Vector2=s.p
	var hd:=me.distance_to(HOME)
	if hd>RADIUS+9.0: return ''
	if hidden(s,h): return 'mh_hint_hidden'
	match h.phase:
		'windup','strike': return 'mh_hint_dodge'
		'stalk','alert': return 'mh_hint_tent'
		'fooled': return 'mh_hint_fooled'
		'bait': return 'mh_hint_bait'
		'recover','retreat': return 'mh_hint_back'
	return 'mh_hint_quiet' if hd<RADIUS+3.0 else 'mh_hint_edge'
