extends RefCounted
# A recurring natural event. Compute the fruit from the absolute world clock so
# neither a skipped frame nor a long offline step can reroll or duplicate it.
const SITES:Array[Vector2]=[Vector2(-15,4),Vector2(-4,8),Vector2(-15,-5)]
const INTERVAL:=360.0
const RIPE:=76.0
const WARNING:=13.0
const TXT:={
'sf_creak':['الساق تتشقق فوقك. راقب الثمرة الحمراء.','A stem creaks overhead. Watch the red fruit.'],
'sf_fruit':['ثمرة سقطت. خذ اللب أو ازرع بذرة في قشرتها.','Windfall! Take the pulp or plant a seed in the rind.'],
'sf_skin':['قشرة فارغة. الرياح تنثر الثمار في مكان آخر كل ثلاث عواصف.','Hollow rind. The wind shifts the next fall every third storm.'],
'sf_take':['خذ اللب','Take pulp'],'sf_sow':['ازرع بذرة','Plant seed'],'sf_drink':['اشرب الندى','Drink dew'],
'sf_pulp':['اللب يصلح لإطعام نوفا أو لتخزينه في الجحر.','Feed the pulp to Nova or store it at the nest.'],
'sf_root':['نبتت ورقة كأس. ستجمع ماءً للعلاج مع المطر القادم.','A cup leaf sprouts. Next rain it will hold healing water.'],
'sf_heal':['شربت الندى. ستملأ العاصفة القادمة الورقة.','You drank the dew. The next storm will refill the leaf.'],
'sf_full':['ماء الورقة يعالج الجروح. عد متى احتجت إليه.','The cup holds healing dew. Come back when hurt.']}
static func make()->Dictionary:
	return {'taken':0,'last':-1,'roots':{},'seen':0}
static func valid(v:Variant)->bool:
	if not v is Dictionary or not v.get('roots') is Dictionary: return false
	for k:String in ['taken','last','seen']:
		if not v.get(k) is int: return false
	if v.seen<0 or v.seen>7 or v.last< -1 or v.taken<0 or v.taken+v.roots.size()>v.last+1: return false
	for i:Variant in v.roots:
		if not i is int or i<0 or i>=SITES.size() or not v.roots[i] is int or v.roots[i]<0: return false
	return true
static func site(seed_id:int,index:int)->int:
	return posmod(seed_id+index,3)
static func when(seed_id:int,index:int)->float:
	return INTERVAL*index+90.0+posmod(seed_id+7*index,18)
static func cycle(s:Variant)->int:
	return maxi(0,floori(float(s.seconds)/INTERVAL))
static func rain_id(s:Variant)->int:
	return floori((float(s.seconds)-80.0)/120.0)
static func here(s:Variant)->bool:
	return s.zone==0 and not s.inside and not s.deep and not s.lake.riding and not s.atlas.climb.on and not s.atlas.sea.active and not s.atlas.sea.swim
static func phase(s:Variant,i:int)->String:
	var v:Dictionary=s.atlas.storm
	if v.roots.has(i): return 'dew' if rain_id(s)>int(v.roots[i]) else 'leaf'
	var n:=cycle(s)
	var last:=n-posmod(site(s.game_seed,n)-i,3)
	if last<0: return ''
	var age:float=s.seconds-when(s.game_seed,last)
	if age< -WARNING: return 'rind' if last>=3 else ''
	if age<0: return 'shake'
	if age<1.0: return 'fall'
	if age<RIPE and last>int(v.last): return 'fruit'
	return 'rind'
static func nearby(s:Variant,r:float)->int:
	if not here(s): return -1
	for i in SITES.size():
		if s.at(SITES[i],r): return i
	return -1
static func step(s:Variant)->void:
	var i:=nearby(s,4.7)
	if i<0: return
	var state:=phase(s,i)
	if state=='': return
	var v:Dictionary=s.atlas.storm
	if (int(v.seen)&(1<<i))==0:
		v.seen=int(v.seen)|(1<<i)
		s.dirty=true
	match state:
		'shake','fall': s.fact('sf_creak')
		'fruit': s.fact('sf_fruit')
		'rind':
			if int(v.last)!=cycle(s) or site(s.game_seed,cycle(s))!=i: s.fact('sf_skin')
static func action(s:Variant)->String:
	var i:=nearby(s,1.85)
	if i<0: return ''
	match phase(s,i):
		'fruit':
			if s.cargo=='seed': return 'sf_sow'
			if s.cargo=='': return 'sf_take'
		'dew':
			if s.hp<100.0: return 'sf_drink'
	return ''
static func hint(s:Variant)->String:
	var i:=nearby(s,4.7)
	if i<0: return ''
	match phase(s,i):
		'shake','fall': return 'sf_creak'
		'fruit': return 'sf_fruit'
		'dew': return 'sf_full' if s.hp>=100 else 'sf_drink'
	return ''
static func act(s:Variant,key:String)->void:
	if key=='' or action(s)!=key: return
	var v:Dictionary=s.atlas.storm
	var i:=nearby(s,1.85)
	var msg:='sf_heal'
	if key=='sf_drink':
		s.hp=minf(100.0,s.hp+20.0)
		v.roots[i]=rain_id(s)
	else:
		v.last=cycle(s)
		if key=='sf_sow':
			v.roots[i]=rain_id(s)
			s.cargo=''
			msg='sf_root'
		else:
			v.taken+=1
			s.cargo='crumb'
			msg='sf_pulp'
	v.seen=int(v.seen)|(1<<i)
	s.fact(msg)
	s.say(msg,'water' if key=='sf_drink' else 'pop')
	s.dirty=true

# Ease up to show the shaking stalk. Distance and time fades avoid camera cuts.
static func attention(s:Variant)->float:
	var i:=nearby(s,5.5)
	if i<0 or site(s.game_seed,cycle(s))!=i or s.atlas.storm.roots.has(i): return 0.0
	var age:float=s.seconds-when(s.game_seed,cycle(s))
	return smoothstep(-WARNING,-WARNING+1.6,age)*(1.0-smoothstep(0.0,1.1,age))*(1.0-smoothstep(3.4,5.5,s.p.distance_to(SITES[i])))
