extends RefCounted
const Pact=preload('res://src/RedPact.gd')
const Sea=preload('res://src/Sea.gd')
const Hunt=preload('res://src/WildHunter.gd')
const Team=preload('res://src/TeamCarry.gd')
const Wild=preload('res://src/Wilds.gd')
const Nursery=preload('res://src/Nursery.gd')
const Storm=preload('res://src/StormFall.gd')
const Eco=preload('res://src/Eco.gd')
const Council=preload('res://src/Council.gd')
const House=preload('res://src/House.gd')
const Yard=preload('res://src/Yard.gd')
const Street=preload('res://src/Street.gd')
const Climb=preload('res://src/RootClimb.gd')
const ROOMS={2:House,5:Yard,6:Street}
const LOG_CAP:=36
const NAMES={1:'z_garden',2:'z_house',3:'z_lake',4:'z_cave',5:'z_yard',6:'z_street'}
const SOUTH:=Vector2(0,14)
const LEFT:=Vector2(-21,0)
const RIGHT:=Vector2(21,0)
const HOUSE:=Vector2(-5,23)
const SCRAP:=Vector2(20,13)
const DRAIN:=Vector2(69,-12)
const PIPE:=Vector2(-19,-10)
const BELL:=Vector2(43,-13)
const VALVE:=Vector2(21,4.5)
# Exit data is symmetric; each arrival is two body lengths inward, never inside the exit volume.
const GATES:={
 1:[['to_house',HOUSE,2,Vector2(0,11.6),Vector2.UP],['to_yard',SCRAP,5,Vector2(0,11.6),Vector2.UP],['to_street',DRAIN,6,Vector2(0,11.6),Vector2.UP]],
 2:[['to_garden',SOUTH,1,Vector2(-5,20.65),Vector2.UP],['to_deep',LEFT,4,Vector2(-16.7,-10),Vector2.RIGHT],['to_yard',RIGHT,5,Vector2(-18.45,0),Vector2.RIGHT]],
 4:[['to_house',PIPE,2,Vector2(-18.45,0),Vector2.RIGHT]],
 5:[['to_garden',SOUTH,1,Vector2(20,15.45),Vector2.DOWN],['to_house',LEFT,2,Vector2(18.65,0),Vector2.LEFT],['to_street',RIGHT,6,Vector2(-18.45,0),Vector2.RIGHT]],
 6:[['to_lake',SOUTH,3,Vector2(69,-14.5),Vector2.UP],['to_yard',LEFT,5,Vector2(18.65,0),Vector2.LEFT]]}
static func make()->Dictionary:
	return {'pact':Pact.make(),'sea':Sea.make(),'hunter':Hunt.make(),'team':Team.make(),'wild':Wild.make(),'nursery':Nursery.make(),'climb':Climb.make(),'storm':Storm.make(),'eco':Eco.make(),'council':Council.make(),'visited':{},'tracks':{2:{},5:{},6:{}},'seen':{},'bell':'','tier':0,'awards':[],'ack':0,'milestones':{},'active':0.0,'last':{},'log':[],'hint':false,'ribbon':'','flags':{},'pulse':0.0,'quality':1}
static func area(s:Variant)->int:
	if s.atlas.sea.active: return 3
	if s.inside: return 0
	if s.deep: return 4
	if s.zone!=0: return s.zone
	return 3 if s.p.x>33.0 else 1
static func layer(s:Variant)->String:
	if s.atlas.sea.active: return 'sea'
	return 'z'+str(s.zone) if s.zone!=0 else ('cave' if s.deep else 'field')
static func gate_zone(s:Variant)->int:
	return 0 if s.inside else (4 if s.deep else (1 if s.zone==0 else s.zone))
static func gate(s:Variant)->Array:
	if s.lake.riding or s.yard.rides: return []
	for g:Array in GATES.get(gate_zone(s),[]):
		if s.at(g[1],1.82): return g
	return []
static func special(s:Variant)->String:
	if s.inside: return ''
	var passage:=gate(s)
	if not passage.is_empty():
		if s.cargo in ['brood','leaf']: return 'st_discard'
		return passage[0]
	if s.atlas.bell=='' and s.cargo=='':
		if s.deep and s.at(VALVE,1.72): return 'a_valve'
		if not s.deep and s.zone==0 and s.at(BELL,1.9): return 'a_bell'
	if s.zone!=0:
		var key:String=ROOMS[s.zone].action(s)
		if key!='': return key
		if s.cargo!='': return 'drop'
		var i:int=s.item_index()
		if i>=0: return 'pick_'+str(s.items[i].kind)
		return 'look'
	return ''
static func act(s:Variant,k:String)->void:
	if k.begins_with('to_'):
		var g:=gate(s)
		if g.is_empty() or g[0]!=k: return
		var dest:int=g[2]
		s.atlas.log.append([area(s),dest,s.seconds])
		if s.atlas.log.size()>LOG_CAP: s.atlas.log.pop_front()
		s.deep=dest==4
		# Zone 1 is the garden under another name, and 3/4 are the lake shore and the cave mouth: they
		# sit in the garden's expanded world, not in a room. Any other zone has nowhere to land, so the
		# fallback is declared here instead of happening quietly.
		if dest in ROOMS or dest==1 or dest==3 or dest==4:
			s.zone=0 if dest==1 or dest==3 or dest==4 else dest
		else:
			push_warning('gate %s leads to zone %d, which has no room; landing in the garden' % [k,dest])
			s.zone=0
		s.inside=false
		s.p=g[3]
		s.face=g[4]
		s.den.sneak=false
		s.velocity=Vector2.ZERO
		s.roll=0.0
		s.held=false
		s.sense=false
		s.injury=1.0
		if s.deep:
			s.den.seen=true
			s.den.grace=2.0
			s.den.last_safe=s.p
		s.atlas.visited[dest]=true
		awards(s,s.atlas)
		s.say('arrive_'+str(dest),'bell')
		s.dirty=true
		return
	if k in ['a_valve','a_bell']:
		if s.atlas.bell!='': return
		s.atlas.bell=k
		s.atlas.pulse=3.0
		s.fact('a_channel')
		s.fact('a_irrigate' if k=='a_valve' else 'a_spill')
		s.audio_event='chime'
		return
	match k:
		'look':
			s.sense=not s.sense
			s.say('a_trails' if s.sense else 'normal')
		'drop': s.drop()
		_:
			if k.begins_with('pick_'):
				var idx:int=s.item_index()
				if idx>=0 and s.cargo=='': s.cargo=s.items.pop_at(idx).kind
			else: ROOMS[s.zone].act(s,k)
static func travel(s:Variant,q:Vector2)->Vector2:
	var box:=Vector2(23,16)
	return ROOMS[s.zone].move_to(s,q.clamp(-box,box)).clamp(-box,box)
static func simulate(s:Variant,dt:float,live:bool)->void:
	for z:int in ROOMS:
		if s.atlas.visited.has(z) or z==s.zone: ROOMS[z].step(s,dt,live and s.zone==z)
	s.atlas.pulse=maxf(0,s.atlas.pulse-dt)
	if not live or s.inside: return
	var a:Dictionary=s.atlas
	var here:=area(s)
	a.visited[here]=true
	if s.zone!=0: a.tracks[s.zone][Vector2i(floori(s.p.x/2),floori(s.p.y/2))]=true
	if s.deep and s.at(VALVE,3.2) or here==3 and s.at(BELL,3.6):
		if a.bell=='': s.fact('a_sound')
	for g:Array in GATES[gate_zone(s)]:
		if s.at(g[1],4.6): a.seen[str(gate_zone(s))+g[0]]=true
	awards(s,a)

static func awards(s:Variant,a:Dictionary)->void:
	if a.visited.size()>=3 and not a.awards.has('scout'):
		a.awards.append('scout')
		s.fact('a_scout')
	if s.known.has('h_freed') and s.rescuer=='player' and not a.awards.has('healer'):
		a.awards.append('healer')
		s.fact('a_heal')
	if a.visited.size()==6 and not a.awards.has('traveller'):
		a.awards.append('traveller')
		s.fact('a_all')
static func objective(s:Variant)->String:
	if not s.known.has('h_white'): return 'obj_white'
	if not s.known.has('h_pass'): return 'obj_pass'
	if s.street.ends.size()==3: return 'obj_full'
	if not s.street.ends.has('shared'):
		if not s.known.has('h_trade'): return 'obj_trade'
		if not s.street.net: return 'obj_posts'
		return 'obj_cross'
	if not s.street.ends.has('refuge'): return 'obj_feed' if not s.street.fed else 'obj_root'
	if not s.known.has('y_resin'): return 'obj_resin'
	return 'obj_secret'
