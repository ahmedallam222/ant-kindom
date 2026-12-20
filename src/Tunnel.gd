extends RefCounted
# 07D player-dug branch beside the fungus farm. State lives in den.tunnel (schema 3, filled on load).
# Cave coordinates for the branch, garden coordinates for SURF. No preload of Depths (it preloads us).
const FACE:=Vector2(24.4,12.5)
const SUMP:=Vector2(22.6,14.4)
const MID:=Vector2(26.8,12.5)
const END:=Vector2(28.8,12.5)
const HOME_V:=Vector2(31.8,12.5)
const FARM:=Vector2(17,9)
const SURF:=Vector2(4.6,20.2)
const NEST_DOOR:=Vector2(0,18)
const BODY:=Rect2(25.4,11.55,4.2,1.9)
# Supplier legs: 0 is home (reached over the garden), 5 is the farm, like Depths.GUIDE.
const ROUTE:=[HOME_V,END,MID,FACE,Vector2(20.5,11),FARM]
const STAGES:=['none','raw','braced']
const DIG_COST:=8.0
const TXT:={
'tn_dig':['احفر فرعًا','Dig branch'],
'tn_brace':['ثبّت دعامة','Brace'],
'tn_drain':['احفر مصرفًا','Dig drain'],
'tn_fill':['اردم الفرع','Fill in'],
'tn_up':['اصعد للحديقة','Up to garden'],
'tn_down':['انزل للفرع','Into branch'],
'tn_soil':['تربة رخوة بجوار المزرعة. يمكن حفر فرع نحو الحديقة.','Loose soil beside the farm. A branch could reach the garden.'],
'tn_progress':['الجدار يلين. عضّة أخرى.','The wall gives. One more bite.'],
'tn_open':['انفتح الفرع! ثبّته ببذرتين، أو احفر مصرفًا، أو اردمه.','Branch open! Brace it with two seeds, dig a drain, or fill it in.'],
'tn_beam':['دعامة واحدة. تحتاج الثانية.','One beam set. It needs another.'],
'tn_braced':['الفرع مدعّم. العاملات ستستعمله حين يجف.','Branch braced. Workers will use it while dry.'],
'tn_sump':['بدأ المصرف. احفر مرة أخرى.','Drain started. Dig once more.'],
'tn_drained':['المصرف يسحب المطر نحو المزرعة. الفرع يبقى جافًا.','The drain carries rain to the farm. The branch stays dry.'],
'tn_fill_ask':['اضغط مجددًا لردم الفرع واسترداد الدعامات.','Press again to fill in and recover the beams.'],
'tn_filled':['رُدم الفرع. عادت البذور إلى الأرض.','Branch filled. The seeds are back on the floor.'],
'tn_wet':['الفرع غمرته مياه المطر. انتظر الجفاف أو احفر مصرفًا.','Rain has flooded the branch. Wait for it to dry or dig a drain.'],
'tn_flood_out':['الماء يتسرب! خرجتِ إلى جانب المزرعة بحمولتك.','Water seeps in! You backed out by the farm with your load.'],
'tn_collapse':['انهار الفرع غير المدعّم في المطر.','The unbraced branch collapsed in the rain.'],
'tn_shortcut':['طريق مختصر: من المزرعة إلى باب العش.','Shortcut: from the farm to the nest door.'],
'tn_surface':['خرجتِ قرب باب العش.','You came out near the nest door.'],
'tn_tired':['متعبة جدًا للحفر. استريحي قليلًا.','Too tired to dig. Rest a moment.'],
'tn_workers':['عاملة تحمل الفطر عبر فرعك.','A worker hauls fungus through your branch.'],
}

static func make() -> Dictionary:
	return {'stage':'none','digs':0,'beams':0,'drain':false,'sump':0,'spent':0,'refunds':0,'wet':false,'wet_time':0.0,'arm':0.0,'haul':false,'uses':0,'collapsed':0}

static func of(d:Dictionary) -> Dictionary:
	if not d.get('tunnel') is Dictionary: d['tunnel']=make()
	var t:Dictionary=d.tunnel
	for k in make():
		if not t.has(k): t[k]=make()[k]
	return t

static func inside(q:Vector2) -> bool:
	return BODY.has_point(q)

static func open(d:Dictionary) -> bool:
	var t:Variant=d.get('tunnel')
	return t is Dictionary and t.get('stage','none')!='none' and not t.get('wet',false)

static func worker_ok(d:Dictionary) -> bool:
	var t:Variant=d.get('tunnel')
	return t is Dictionary and t.get('stage','none')=='braced' and not t.get('wet',false)

static func length(path:Array) -> float:
	var n:=0.0
	for i in range(1,path.size()): n+=(path[i-1] as Vector2).distance_to(path[i])
	return n

static func path(d:Dictionary,guide:Array) -> Array:
	return ROUTE if bool(of(d).haul) else guide

# Called by Depths.supply when a trip starts at home: pick the road and place the runner at its home end.
static func begin(d:Dictionary,guide:Array) -> void:
	var t:=of(d)
	t.haul=worker_ok(d)
	d.runner=ROUTE[0] if t.haul else guide[0]

static func flooding(s:Variant,t:Dictionary) -> bool:
	return t.stage!='none' and not t.drain and s.rain() and not s.drained and s.atlas.bell!='a_bell'

static func action(s:Variant) -> String:
	if s.zone!=0 or s.inside or s.atlas.sea.active or s.atlas.sea.swim or s.lake.riding: return ''
	var t:=of(s.den)
	if not s.deep:
		return 'tn_down' if s.at(SURF,1.7) and open(s.den) else ''
	if s.at(END,1.6) and open(s.den): return 'tn_up'
	if s.at(SUMP,1.5) and t.stage!='none' and not t.drain and s.cargo=='': return 'tn_drain'
	if s.at(FACE,1.6):
		if t.stage=='none': return 'tn_dig' if s.cargo=='' else ''
		if s.cargo=='seed' and t.beams<2: return 'tn_brace'
		if s.cargo=='': return 'tn_fill'
	return ''

static func labour(s:Variant) -> bool:
	if s.bite>0.01: return false
	if s.energy<DIG_COST:
		s.say('tn_tired','pop')
		return false
	s.bite=0.42
	s.energy-=DIG_COST
	s.stamina_delay=0.8
	return true

static func note(s:Variant,what:String,who:String) -> void:
	s.den.history.append([what,who,s.seconds])
	if s.den.history.size()>24: s.den.history.pop_front()
	s.dirty=true

static func act(s:Variant,k:String) -> void:
	if action(s)!=k: return
	var t:=of(s.den)
	match k:
		'tn_dig':
			if not labour(s): return
			t.digs+=1
			s.audio_event='echo_sfx'
			if t.digs>=3:
				t.stage='raw'
				t.wet=false
				note(s,'branch','player')
				s.fact('tn_open')
			else: s.say('tn_progress','echo_sfx')
		'tn_brace':
			s.cargo=''
			t.beams+=1
			t.spent+=1
			if t.beams>=2:
				t.stage='braced'
				note(s,'braced','player')
				s.fact('tn_braced')
			else: s.say('tn_beam','pop')
		'tn_drain':
			if not labour(s): return
			t.sump+=1
			if t.sump>=2:
				t.drain=true
				t.wet=false
				note(s,'drain','player')
				s.fact('tn_drained')
			else: s.say('tn_sump','echo_sfx')
		'tn_fill':
			if t.arm<=0:
				t.arm=3.0
				s.say('tn_fill_ask','pop')
				return
			close(s,'player')
			s.say('tn_filled','echo_sfx')
		'tn_up':
			s.deep=false
			s.inside=false
			s.p=SURF+SURF.direction_to(NEST_DOOR)*2.0
			s.face=SURF.direction_to(NEST_DOOR)
			moved(s)
			t.uses+=1
			s.fact('tn_shortcut')
			if s.notice!='tn_shortcut': s.say('tn_surface')
		'tn_down':
			s.deep=true
			s.inside=false
			s.p=END+Vector2(-1.5,0)
			s.face=Vector2.LEFT
			moved(s)
			s.den.seen=true
			s.den.grace=2.0
			s.den.last_safe=FACE+Vector2(-1.2,0)
			s.say('under','echo_sfx')
	s.dirty=true

static func moved(s:Variant) -> void:
	s.velocity=Vector2.ZERO
	s.roll=0.0
	s.held=false
	s.sense=false
	s.den.sneak=false

# Nearest legal cave floor outside the branch, next to the face.
static func outside(i:int=0) -> Vector2:
	return FACE+Vector2(-1.1-0.45*(i%3),-0.7+0.7*(i/3%3))

# Fill or collapse: beams come back as seeds once, cargo and the ant leave the branch, a hauler re-routes.
static func close(s:Variant,who:String) -> void:
	var d:Dictionary=s.den
	var t:=of(d)
	for i in t.beams:
		s.items.append({'kind':'seed','at':outside(i),'inside':false,'deep':true,'zone':0})
	t.refunds+=t.beams
	t.beams=0
	t.stage='none'
	t.digs=0
	t.sump=0
	t.drain=false
	t.wet=false
	t.wet_time=0.0
	t.arm=0.0
	var n:=0
	for it in s.items:
		if it is Dictionary and it.get('deep',false) and inside(it.at):
			it.at=outside(3+n)
			n+=1
	if t.haul:
		var r:Vector2=d.runner
		if r.x>BODY.end.x:
			# On the garden leg: going home she simply finishes; going out she takes the nest shaft instead.
			if d.trip!='back':
				t.haul=false
				d.runner=Vector2(-18,11)
				d.leg=1
		else:
			t.haul=false
			if inside(r): d.runner=outside(6)
			d.leg=5 if d.trip=='out' else 4
	evacuate(s,false)
	note(s,'filled' if who=='player' else 'collapse',who)

static func evacuate(s:Variant,live:bool) -> void:
	if not s.deep or not inside(s.p) or open(s.den): return
	s.p=outside(0)
	s.velocity=Vector2.ZERO
	s.den.grace=maxf(float(s.den.grace),2.0)
	s.dirty=true
	if live: s.say('tn_flood_out','echo_sfx')

static func step(s:Variant,dt:float,live:bool) -> void:
	var d:Dictionary=s.den
	var t:=of(d)
	t.arm=maxf(0.0,t.arm-dt)
	if t.stage=='none':
		if live and s.deep and s.at(FACE,3.5): s.fact('tn_soil')
		return
	t.wet=flooding(s,t)
	if t.drain and s.rain(): d.harvest=clampf(d.harvest-dt*0.006,0,1)
	if t.wet and t.stage=='raw':
		t.wet_time+=dt
		if t.wet_time>=1.2:
			t.collapsed+=1
			var near:bool=live and s.deep and s.at(FACE,8)
			close(s,'rain')
			if near: s.fact('tn_collapse')
			return
	elif not t.wet: t.wet_time=0.0
	evacuate(s,live)
	if not live: return
	if not s.deep: return
	if t.wet and s.at(FACE,4) and (s.notice!='tn_wet' or s.ttl<=0) and s.notice!='tn_flood_out': s.say('tn_wet','pop')
	if t.haul and d.parcel and s.at(d.runner,4.5): s.fact('tn_workers')

# Live garden play only (World.tick): cues at the garden mouth and for the surface hauler.
static func surface(s:Variant) -> void:
	var d:Dictionary=s.den
	var t:=of(d)
	if t.stage=='none': return
	if t.wet and s.at(SURF,4) and (s.notice!='tn_wet' or s.ttl<=0): s.say('tn_wet','pop')
	if t.haul and d.parcel and d.runner.x>END.x and s.at(surface_runner(d),4.5): s.fact('tn_workers')

# Where a hauler on the garden leg is drawn: between the garden mouth and the nest door.
static func surface_runner(d:Dictionary) -> Vector2:
	var k:=clampf((float(d.runner.x)-END.x)/(HOME_V.x-END.x),0,1)
	return SURF.lerp(NEST_DOOR,k)

# Repair and load: defaults for older saves, never leave the ant inside a closed branch.
static func settle(s:Variant) -> void:
	if not s.den is Dictionary: return
	of(s.den)
	evacuate(s,false)

static func valid(data:Dictionary) -> bool:
	var d:Variant=data.get('den')
	if not d is Dictionary: return false
	if not d.has('tunnel'): return true
	var t:Variant=d.tunnel
	if not t is Dictionary: return false
	var ref:=make()
	for k in t:
		if ref.has(k) and typeof(t[k])!=typeof(ref[k]): return false
	var stage:String=t.get('stage','none')
	if stage not in STAGES: return false
	var beams:int=t.get('beams',0)
	if beams<0 or beams>2 or (stage=='braced')!=(beams==2) or (stage=='none' and beams>0): return false
	if int(t.get('spent',0))!=int(t.get('refunds',0))+beams: return false
	if int(t.get('digs',0))<0 or int(t.get('sump',0))<0 or int(t.get('sump',0))>2: return false
	if bool(t.get('drain',false)) and stage=='none': return false
	if bool(t.get('haul',false)) and d.get('runner') is Vector2 and not (d.runner as Vector2).is_finite(): return false
	return true
