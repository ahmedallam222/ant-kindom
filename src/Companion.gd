extends RefCounted
const Pond=preload('res://src/Lagoon.gd')
const Care=preload('res://src/NovaCare.gd')
# A scout follows only a short, witnessed line of footprints. It can never teleport across the lake.
static func init() -> Dictionary:
	return {'order':'guide','trust':0,'aid':false,'memory':[],'track':[],'caution':0.0,'at_risk':false,'voice':'','lost':0.0,'warned':false,'number':0}

static func in_reach(s:Variant) -> bool:
	return not s.atlas.sea.active and not s.atlas.sea.swim and not s.inside and not s.deep and s.zone==0 and not s.lake.riding and s.nova not in ['crossing','caught'] and s.at(s.scout,3.8) and absf(s.height(s.p)-s.height(s.scout))<1.15

static func prompt(s:Variant) -> String:
	if not in_reach(s): return ''
	if s.nova=='injured' and not s.bond.aid:
		return 'nurse_nova' if s.cargo in ['sugar','crumb'] else 'talk_nova'
	return 'stop_nova' if s.bond.order=='follow' else 'call_nova'

static func remember(s:Variant,key:String) -> void:
	var b:Dictionary=s.bond
	b.memory.append([key,s.seconds,s.scout])
	if b.memory.size()>10: b.memory.pop_front()
	b.number+=1
	s.dirty=true

static func request(s:Variant) -> void:
	var b:Dictionary=s.bond
	var k:=prompt(s)
	match k:
		'nurse_nova':
			s.cargo=''
			# Focus loss may trigger a save before the next simulation tick.
			if Care.escorting(s): b.care=Care.make()
			b.aid=true
			b.trust+=1
			b.order='wait'
			remember(s,'healed')
			s.fact('healed')
		'talk_nova': s.say('refuses')
		'stop_nova':
			b.order='wait'
			b.track.clear()
			remember(s,'wait')
			s.say('waiting')
		'call_nova':
			if b.trust<1: return
			b.order='follow'
			b.lost=0.0
			b.track=[s.p]
			remember(s,'follow')
			s.say('following')

static func tick(s:Variant,dt:float) -> void:
	var b:Dictionary=s.bond
	if b.order=='guide':
		var goal:=Vector2(-1.7,-15.8)
		var waiting:bool=s.rescuer=='player' and not s.inside and s.zone==0 and s.scout.distance_to(s.p)>6.5 and s.seconds-s.escaped_at<24
		if not waiting: s.scout=s.scout.move_toward(goal,dt*(1.0 if s.nova=='injured' else 2.1))
		if s.scout==goal: b.order='wait'
		return
	if b.order!='follow': return
	if s.inside or s.zone!=0 or s.lake.riding or s.scout.distance_to(s.p)>8.0:
		b.lost+=dt
		if b.lost>2.5:
			b.order='wait'
			b.track.clear()
			remember(s,'out_of_range')
		return
	b.lost=0.0
	if s.scout.distance_to(s.lake.frog)<9.0 and not b.warned:
		b.warned=true
		remember(s,'frog')
		s.fact('nova_warning')
	if (s.scout.distance_to(s.lake.frog)<6.75 or (s.scout.distance_to(s.spider)<1.75 and not s.skip_spider)):
		if not b.at_risk:
			b.at_risk=true
			s.say('nova_shelter')
			remember(s,'danger')
		b.order='wait'
		b.track.clear()
		return
	b.at_risk=false
	if b.track.is_empty() or b.track.back().distance_to(s.p)>0.21: b.track.append(s.p)
	if b.track.size()>54:
		b.track.clear()
		b.order='wait'
		s.say('waiting')
		return
	if b.track.is_empty() or s.scout.distance_to(s.p)<1.1: return
	var after:Vector2=s.scout.move_toward(b.track.front(),dt*5.3)
	if not Pond.land(after,s.lake.bridge) or (s.rain() and not s.drained and after.distance_to(Vector2(9,9))<2.95):
		b.order='wait'
		b.track.clear()
		s.say('nova_shelter')
		return
	s.scout=after
	if s.scout==b.track.front(): b.track.pop_front()
