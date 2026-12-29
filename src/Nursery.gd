extends RefCounted
# A single tended clutch. Time is simulated world time, including Away's fixed steps.
const QUEEN:=Vector2(4,1.65)
const CAPACITY:=4
const FOUNDERS:=10
const EGG_TIME:=30.0
const GROW_TIME:=60.0
const COCOON_TIME:=30.0

static func make()->Dictionary:
	return {'stage':'idle','left':0.0,'born':0,'fed':false,'reported':0}

static func valid(n:Dictionary,workers:Array)->bool:
	if not n.has_all(['stage','left','born','fed','reported']): return false
	if not n.born is int or n.born<0 or n.born>CAPACITY or workers.size()!=FOUNDERS+n.born: return false
	if not n.left is float or not is_finite(n.left) or n.left<0 or n.left>GROW_TIME: return false
	if not n.reported is int or n.reported<0 or n.reported>n.born or not n.fed is bool: return false
	if n.stage not in ['idle','egg','larva','cocoon']: return false
	if n.stage!='idle' and n.born==CAPACITY: return false
	return (n.stage=='idle')==(n.left==0.0) and (not n.fed or n.stage=='larva')

static func action(s:Variant)->String:
	if not s.inside or not s.at(QUEEN,2.0): return ''
	var n:Dictionary=s.atlas.nursery
	if n.stage=='larva' and not n.fed and s.cargo=='fungus': return 'n_give'
	if s.cargo!='': return ''
	if n.stage=='idle' and n.born<CAPACITY: return 'n_lay' if s.stocks>=2 else 'n_need'
	return 'n_visit'

static func act(s:Variant,key:String)->void:
	if action(s)!=key: return
	var n:Dictionary=s.atlas.nursery
	match key:
		'n_lay':
			s.stocks-=2
			var first_egg: bool = not s.known.has('od_queen_done')
			if first_egg: s.known.append('od_queen_done')
			n.stage='egg'
			n.left=EGG_TIME
			s.fact('n_started')
			# The opening's second step is this egg, so the first one says what it means for the
			# colony instead of the generic line.
			s.say('od_queen_done' if first_egg else 'n_started','pop')
		'n_give':
			s.cargo=''
			n.fed=true
			s.say('n_fed','pop')
		'n_need': s.say('n_short')
		'n_visit': s.say('n_full' if n.born==CAPACITY else 'n_info_'+str(n.stage))
	s.dirty=true

static func step(s:Variant,dt:float)->void:
	var n:Dictionary=s.atlas.nursery
	if n.stage=='idle': return
	var remaining:=dt
	while remaining>0.0 and n.stage!='idle':
		var rate:=2.0 if n.fed else 1.0
		var span:=minf(remaining,float(n.left)/rate)
		n.left=maxf(0.0,float(n.left)-span*rate)
		remaining-=span
		if n.left>.000001: return
		s.dirty=true
		match n.stage:
			'egg':
				n.stage='larva'
				n.left=GROW_TIME
			'larva':
				n.stage='cocoon'
				n.fed=false
				n.left=COCOON_TIME
			'cocoon':
				var id:int=s.workers.size()
				s.workers.append({'at':s.HOME,'load':false,'goal':0,'delay':1.6,'informed':false,'side':id%2,'via':false})
				s.Brains.ensure(s.workers[id],id)
				n.born+=1
				n.stage='idle'
				n.left=0.0
			_: return
