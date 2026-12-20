extends RefCounted
# Late A03. The scout stays on the caravan trail. Progress is a signed distance
# from the biscuit, never a timer or the player's raw position.
const START:=Vector2(17,-6)
const END:=Vector2(28,-16)
const RANGE:=5.8
const REJOIN:=3.6
const REACH:=2.35
const STAGES:=['none','guiding','waiting','home','signed']
const FOOD:=['crumb','fungus','sugar']
const TXT:={
	'rp_tracks':['انتهى البسكويت. رافق الكشافة أو قدّم طعامًا للعش الأحمر.','Biscuit gone. Escort the scout or bring food to the red nest.'],
	'rp_empty':['بقي الفتات فقط. مرّت القافلة من هنا.','Only crumbs remain. The caravan passed this way.'],
	'rp_lead':['رافق','Escort'],'rp_seal':['اتّفق','Agree'],'rp_offer':['قدّم طعامًا','Give food'],
	'rp_start':['اتبع أثر العنبر نحو العش الأحمر. ابقَ قريبًا من الكشافة.','Follow the amber trail to the red nest. Stay close to the scout.'],
	'rp_wait':['توقفت الكشافة. عُد إلى العلامة البرتقالية في الخريطة.','The scout stopped. Return to the orange marker on the map.'],
	'rp_rain':['المطر يُبطئ الكشافة. امشِ على مهل.','Rain slows the scout. Take short steps.'],
	'rp_back':['لحقت بك الكشافة. واصل نحو العش الأحمر.','The scout caught up. Keep going toward the red nest.'],
	'rp_home':['وصلت الكشافة. اختم الاتفاق عند العش الأحمر.','Scout home. Seal your pact at the red nest.'],
	'rp_terms':['قدّم فتاتًا أو سكرًا أو فطرًا، أو رافق الكشافة من أثر البسكويت.','Offer crumbs, sugar or fungus, or escort the scout from the biscuit trail.'],
	'rp_cost':['تقديم ما تحمله للحمر يستهلكه ويعقد اتفاقًا.','Offering your food spends it and seals a pact with the red ants.'],
	'rp_saved':['رافقت الكشافة إلى بيتها. أصبح الحمر حلفاءك.','You brought the scout home. The red ants are now allies.'],
	'rp_fed':['الحمر قبلوا طعامك. اتفقتم على التعاون.','The red ants accepted your food. You have a pact.'],
	'rp_truce':['هدنة مع الحرّاس. عُد إلى الحائط وجدّد علامة التجارة.','Guard truce. Return to the wall to renew the trade mark.'],
	'rp_repair':['يمكن إصلاح النزاع. جدّد علامة التجارة عند الحائط.','Repair the dispute by renewing your mark at the wall.']}

static func make()->Dictionary:
	return {'stage':'none','progress':0.0,'via':'','offering':'','truce':false}

static func valid(data:Dictionary)->bool:
	var a:Variant=data.atlas.pact
	if not a is Dictionary or a.get('stage') not in STAGES: return false
	if not a.progress is float or not is_finite(a.progress) or a.progress<0 or a.progress>1: return false
	if not a.truce is bool or not a.via is String or not a.offering is String: return false
	if a.stage=='none': return a.progress==0.0 and a.via=='' and a.offering=='' and not a.truce
	if data.taken!=6 or not data.share is bool or (a.stage=='signed')!=data.share: return false
	if a.stage=='signed':
		if a.via=='escort': return a.progress==1.0 and a.offering==''
		return a.via=='food' and a.offering in FOOD and a.progress<1.0
	if a.via!='' or a.offering!='' or a.truce: return false
	return (a.stage=='home')==(a.progress==1.0)

static func here(s:Variant)->bool:
	return s.zone==0 and not s.inside and not s.deep and not s.lake.riding and not s.atlas.sea.active and not s.atlas.sea.swim

static func pos(a:Dictionary)->Vector2:
	return START.lerp(END,a.progress)

static func pending(s:Variant)->bool:
	return s.taken==6 and not s.share and here(s)

static func action(s:Variant)->String:
	if not pending(s): return ''
	var a:Dictionary=s.atlas.pact
	if s.at(END,REACH):
		if a.stage=='home': return 'rp_seal'
		if s.cargo in FOOD and a.stage in ['none','waiting']: return 'rp_offer'
	if a.stage=='none' and s.at(START,REACH) and s.cargo=='' and s.item_index()==-1: return 'rp_lead'
	return ''

static func act(s:Variant,key:String)->void:
	if key=='' or key!=action(s): return
	var a:Dictionary=s.atlas.pact
	if key=='rp_lead':
		a.stage='guiding'
		s.fact('rp_tracks')
		s.fact('rp_start')
		s.say('rp_start','chime')
		return
	if key=='rp_offer':
		a.via='food'
		a.offering=s.cargo
		s.cargo=''
	else: a.via='escort'
	a.stage='signed'
	s.share=true
	s.fact('rp_fed' if key=='rp_offer' else 'rp_saved')
	# A previous failed trade becomes negotiable again, but no supplies until
	# the player returns to the wall and places the mark in person.
	if s.house.a7=='dispute':
		s.house.a7='secret'
		a.truce=true
		s.fact('rp_truce')
	s.audio_event='chime'
	s.dirty=true

static func hint(s:Variant)->String:
	if not pending(s): return ''
	var a:Dictionary=s.atlas.pact
	if a.stage=='home': return 'rp_home'
	if action(s)=='rp_offer': return 'rp_cost'
	if a.stage=='waiting' and s.at(pos(a),25): return 'rp_wait'
	if a.stage=='guiding': return 'rp_rain' if s.rain() else 'rp_start'
	if s.at(END,5): return 'rp_terms'
	if s.at(START,5): return 'rp_tracks'
	return ''

static func step(s:Variant,dt:float)->void:
	if not pending(s): return
	var a:Dictionary=s.atlas.pact
	if s.at(START,5): s.fact('rp_tracks')
	if a.stage not in ['guiding','waiting']: return
	var d:float=s.p.distance_to(pos(a))
	if a.stage=='waiting':
		if d>REJOIN: return
		a.stage='guiding'
		s.dirty=true
		s.say('rp_back','pop')
	elif d>RANGE:
		a.stage='waiting'
		s.dirty=true
		s.say('rp_wait','web')
		return
	var length:=START.distance_to(END)
	var along:float=(s.p-START).dot(START.direction_to(END))
	var goal:=1.0 if s.at(END,REACH) else clampf((along-.75)/length,0,.965)
	var pace:=1.85 if s.rain() else 3.45
	a.progress=move_toward(a.progress,maxf(a.progress,goal),dt*pace/length)
	if a.progress>=1.0:
		a.stage='home'
		s.fact('rp_home')
		s.dirty=true
