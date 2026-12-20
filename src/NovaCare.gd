extends RefCounted
# 07B. Nova after the storm: if she escaped the web alone (rescuer==''), the
# player may feed her (Companion 'nurse_nova') or escort her on foot to a nurse
# at the nest mouth. State lives in bond.care; older saves simply lack it.
# Progress only moves while the player is present and close. No absence credit,
# no change to the rescuer, trust is recorded once through bond.aid.
const NURSE:=Vector2(2.4,15.6)
const WEB:=Vector2(1,0)
const RANGE:=6.0
const REJOIN:=4.0
const NEAR:=2.4
const STAGES:=['none','leading','waiting','home']
const TXT:={
	'nv_lead':['رافق نوفا للممرضة','Escort Nova to a nurse'],
	'nv_torn':['خيط ممزق وآثار جرّ في الطين. نجت نملة مصابة من هنا.','Torn silk and drag marks in the mud. An injured ant escaped here.'],
	'nv_choice':['نوفا مصابة. أطعمها، أو رافقها إلى الممرضة عند باب الجحر.','Nova is hurt. Feed her, or escort her to the nurse at the nest door.'],
	'nv_start':['نوفا تعرج نحو الممرضة. ابقَ قريبًا منها.','Nova limps toward the nurse. Stay close to her.'],
	'nv_rain':['المطر يُبطئ نوفا. ابقَ بجانبها.','Rain slows Nova. Stay beside her.'],
	'nv_wait':['توقفت نوفا. عُد إليها، علامتها الفيروزية على الخريطة.','Nova stopped. Return to her teal marker on the map.'],
	'nv_back':['نوفا تتابع المسير معك.','Nova walks on with you.'],
	'nv_nursed':['عالجت الممرضة نوفا. تتذكّر أنك رافقتها.','The nurse treated Nova. She remembers you walked with her.']}

static func make()->Dictionary:
	return {'stage':'none','progress':0.0,'from':Vector2.ZERO}

static func get_state(s:Variant)->Dictionary:
	var c:Variant=s.bond.get('care')
	return c if c is Dictionary else make()

static func valid(data:Dictionary)->bool:
	var b:Variant=data.get('bond')
	if not b is Dictionary: return false
	if not b.has('care'): return b.get('order')!='escort'
	var c:Variant=b.care
	if not c is Dictionary or c.get('stage') not in STAGES: return false
	if not c.get('progress') is float or not is_finite(c.progress) or c.progress<0 or c.progress>1: return false
	if not c.get('from') is Vector2 or not c.from.is_finite(): return false
	var escorting:bool=c.stage in ['leading','waiting']
	if (b.get('order')=='escort')!=escorting: return false
	match c.stage:
		'none': return c.progress==0.0
		'home': return c.progress==1.0 and b.get('aid')==true and data.get('nova')=='injured'
	return data.get('nova')=='injured' and b.get('aid')==false and c.progress<1.0

static func here(s:Variant)->bool:
	return s.zone==0 and not s.inside and not s.deep and not s.lake.riding and not s.atlas.sea.active and not s.atlas.sea.swim

static func pos(c:Dictionary)->Vector2:
	return (c.from as Vector2).lerp(NURSE,c.progress)

static func escorting(s:Variant)->bool:
	return get_state(s).stage in ['leading','waiting']

static func open(s:Variant)->bool:
	return s.nova=='injured' and not s.bond.aid and get_state(s).stage=='none'

static func action(s:Variant)->String:
	if not here(s) or not open(s) or not s.known.has('alone'): return ''
	if s.cargo!='' or not s.at(s.scout,NEAR) or absf(s.height(s.p)-s.height(s.scout))>1.15: return ''
	return 'nv_lead'

static func note(s:Variant,key:String)->void:
	var b:Dictionary=s.bond
	b.memory.append([key,s.seconds,s.scout])
	if b.memory.size()>10: b.memory.pop_front()
	b.number+=1
	s.dirty=true

static func act(s:Variant,key:String)->void:
	if key=='' or key!=action(s): return
	var c:=make()
	c.stage='leading'
	c.from=s.scout
	s.bond['care']=c
	s.bond.order='escort'
	s.bond.track.clear()
	note(s,'escort')
	s.fact('nv_start')
	s.say('nv_start','chime')

static func hint(s:Variant)->String:
	if not here(s): return ''
	var c:=get_state(s)
	if c.stage=='leading': return 'nv_rain' if s.rain() else 'nv_start'
	if c.stage=='waiting' and s.at(s.scout,25): return 'nv_wait'
	if open(s) and s.known.has('alone') and s.at(s.scout,6): return 'nv_choice'
	if s.nova=='injured' and s.at(WEB,5): return 'nv_torn'
	return ''

# Live play only: World.tick calls this after the surface early-return guard.
static func step(s:Variant,dt:float)->void:
	if not here(s): return
	if s.nova=='injured' and s.at(WEB,5): s.fact('nv_torn')
	var c:Variant=s.bond.get('care')
	if not c is Dictionary or c.stage not in ['leading','waiting']: return
	if s.bond.aid:
		# She was fed on the way: the existing heal path wins, the escort ends.
		s.bond['care']=make()
		s.bond.order='wait'
		s.dirty=true
		return
	var d:float=s.p.distance_to(s.scout)
	if c.stage=='waiting':
		if d>REJOIN: return
		c.stage='leading'
		s.dirty=true
		s.say('nv_back','pop')
	elif d>RANGE:
		c.stage='waiting'
		s.dirty=true
		s.say('nv_wait','web')
		return
	var length:float=maxf((c.from as Vector2).distance_to(NURSE),.01)
	var pace:=.7 if s.rain() else 1.2
	c.progress=minf(1.0,c.progress+dt*pace/length)
	s.scout=pos(c)
	if c.progress>=1.0:
		c.progress=1.0
		c.stage='home'
		s.scout=NURSE
		s.bond.aid=true
		s.bond.trust+=1
		s.bond.order='wait'
		note(s,'nursed')
		s.fact('nv_nursed')
		s.audio_event='chime'
		s.dirty=true
