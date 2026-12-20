extends RefCounted
# Western gardens are continuous terrain, not another portal or separate coordinate layer.
const EDGE:=-35.5
const POINTS:=[Vector2(-47,13),Vector2(-65,-26),Vector2(-82,32),Vector2(-103,-4),Vector2(-128,-42),Vector2(-137,39),Vector2(-146,0),Vector2(-66,5),Vector2(-107,52)]
const NAMES:=['tc_found','wx_caps','wx_bloom','wx_spire','wx_north','wx_south','wx_vault','wx_web','wx_pool']
const SEALS:=[4,5]
const PATROL:=[7,1,3,4,6]
const RADIUS:=2.55
static func make()->Dictionary:
	return {'beetle':POINTS[7],'route':0,'trust':0,'seals':0,'open':false,'pollen':false,'garden':'bare','growth':0.0,'harvest':0,'dew':false,'seen':{},'ping':0.0,'pulse':0.0,'path':-1}

static func valid(w:Dictionary)->bool:
	if not w.beetle is Vector2 or not w.beetle.is_finite() or not w.seen is Dictionary: return false
	if w.garden not in ['bare','root','flower']: return false
	for key:String in ['open','pollen','dew']:
		if not w[key] is bool: return false
	for key:String in ['route','trust','seals','harvest','path']:
		if not w[key] is int: return false
	for key:String in ['growth','ping','pulse']:
		if not w[key] is float or not is_finite(w[key]) or w[key]<0.0: return false
	return w.route>=0 and w.route<PATROL.size() and w.trust>=0 and w.trust<=2 and w.seals>=0 and w.seals<=3 and w.path>=-1 and w.path<POINTS.size() and w.harvest>=0

static func height(q:Vector2)->float:
	var a:=smoothstep(0,26,EDGE-q.x)
	var h:=1.77+.82*sin(q.x*.085+sin(q.y*.061))+.56*cos(q.y*.14)+.35*sin((q.y-q.x)*.166)
	return .03+a*h

static func bounds(p:Vector2,q:Vector2)->Vector2:
	# Slide along the two re-entrant corners instead of snapping across the meadow edge.
	if q.x<EDGE:
		q.x=maxf(-155.0,q.x)
		q.y=clampf(q.y,-65,65)
	elif absf(p.y)>29.5:
		q.x=EDGE-.001
		q.y=clampf(q.y,-65,65)
	else: q.y=clampf(q.y,-29.5,29.5)
	return q

static func region(q:Vector2)->String:
	if q.x< -119: return 'wx_violet'
	if q.y< -15: return 'wx_blue'
	if q.y>18: return 'wx_gold'
	return 'wx_verge'

static func nearby(s:Variant,r:float=RADIUS)->int:
	for i in range(1,POINTS.size()):
		if s.at(POINTS[i],r): return i
	return -1

static func target(w:Dictionary)->int:
	if w.open: return 3
	if w.trust>0 and w.route==PATROL.size()-1 or w.seals==3: return 6
	if w.seals==0 and w.trust==0: return 7
	if w.trust>0 and w.route<PATROL.size()-1: return PATROL[w.route+1]
	return 4 if not (w.seals & 1) else 5

static func action(s:Variant)->String:
	if s.p.x>=EDGE or s.zone!=0 or s.inside or s.deep: return ''
	var w:Dictionary=s.atlas.wild
	var i:=nearby(s)
	if s.cargo!='':
		if i==7 and w.trust==0 and s.cargo=='fungus': return 'wx_feed'
		if i==2 and w.garden=='bare' and s.cargo=='seed': return 'wx_plant'
		return ''
	match i:
		1: return 'wx_spores' if not w.pollen else 'wx_glow'
		2:
			if w.garden=='flower': return 'wx_pick'
			if w.garden=='root': return 'wx_water' if w.dew else 'wx_check'
			return 'wx_sow' if w.pollen else 'wx_hint'
		3: return 'wx_return' if w.open else 'wx_echo'
		4,5: return 'wx_tune' if not (w.seals & (1 << (i-4))) else 'wx_echo'
		6:
			if w.open: return 'wx_return'
			return 'wx_unlock' if w.seals==3 or (w.trust>0 and w.route==4) else 'wx_echo'
		7:
			if w.trust==0: return 'wx_unwind'
		8: return 'wx_drink' if not w.dew else 'wx_rest'
	if w.trust>0 and s.at(w.beetle,2.2): return 'wx_follow'
	return ''

static func bite(s:Variant)->bool:
	var w:Dictionary=s.atlas.wild
	if w.trust!=0 or not s.at(POINTS[7],RADIUS): return false
	w.trust=1
	s.fact('wx_freed')
	return true

static func act(s:Variant,k:String)->void:
	var w:Dictionary=s.atlas.wild
	if action(s)!=k: return
	match k:
		'wx_unwind':
			w.trust=1
			s.fact('wx_freed')
		'wx_feed':
			s.cargo=''
			w.trust=2
			s.fact('wx_friend')
		'wx_follow': s.say('wx_guiding')
		'wx_spores':
			w.pollen=true
			w.path=2
			w.ping=35.0
			s.fact('wx_dust')
			s.say('wx_dust')
		'wx_glow':
			w.path=2
			w.ping=35.0
			s.say('wx_dust')
		'wx_plant','wx_sow':
			if k=='wx_plant': s.cargo=''
			else: w.pollen=false
			w.garden='root'
			w.growth=0.0
			s.fact('wx_roots')
			s.say('wx_roots')
		'wx_check':
			w.path=8
			w.ping=28.0
			s.say('wx_roots')
		'wx_hint':
			w.path=1
			w.ping=35.0
			s.say('wx_hint_text')
		'wx_drink','wx_rest':
			w.dew=true
			s.hp=minf(100,s.hp+18)
			s.energy=100.0
			w.path=2
			w.ping=26.0
			s.say('wx_dew')
		'wx_water':
			w.dew=false
			w.growth=1.0
			w.garden='flower'
			s.say('wx_ripe')
		'wx_pick':
			w.garden='bare'
			w.harvest+=1
			w.growth=0.0
			s.cargo='fungus'
			s.fact('wx_food')
			s.say('wx_food')
		'wx_tune','wx_echo':
			if k=='wx_tune': w.seals|=1 << (nearby(s)-4)
			w.path=target(w)
			if w.path==7 and nearby(s)==6: w.path=4
			w.ping=40.0
			w.pulse=4.0
			s.say('wx_both' if w.seals==3 else 'wx_signal','chime')
		'wx_unlock':
			w.open=true
			w.ping=0.0
			s.fact('wx_pass')
			s.audio_event='chime'
		'wx_return':
			s.p=POINTS[3 if nearby(s)==6 else 6]+Vector2(0,3.4)
			s.velocity=Vector2.ZERO
			s.say('wx_cross','chime')
	s.dirty=true

static func step(s:Variant,dt:float,live:bool)->void:
	var w:Dictionary=s.atlas.wild
	w.ping=maxf(0.0,w.ping-dt)
	w.pulse=maxf(0.0,w.pulse-dt)
	if w.garden=='root':
		w.growth=minf(1.0,w.growth+dt*(.045 if s.rain() else .003))
		if w.growth>=1.0:
			w.garden='flower'
			s.dirty=true
	if w.trust>0 and w.route<4:
		var pace:=2.55 if w.trust==2 else 2.05
		var next:Vector2=POINTS[PATROL[w.route+1]]
		if live and s.at(w.beetle,13) and (not s.rain() or w.trust==2 or w.route==0):
			w.beetle=w.beetle.move_toward(next,dt*pace)
			if w.beetle==next:
				w.route+=1
				s.dirty=true
				if w.route==4: s.fact('wx_guide_end')
	if not live or s.p.x>=EDGE: return
	if not s.known.has('wx_west'): s.fact('wx_west')
	var i:=nearby(s,6.0)
	if i>=1 and not w.seen.has(i):
		w.seen[i]=true
		s.fact(NAMES[i])
	if i==2 and w.garden=='flower': s.fact('wx_ripe')
