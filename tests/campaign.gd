extends SceneTree
# Integration regression for the Atlas world (garden/house/deep/yard/street/lake) on Godot 4.4.1.
# Run:  godot --headless --path <project> --script res://tests/campaign.gd
# Style follows tests/depths.gd. Everything is driven through World.action/interact/tick.
# Fixtures used: position (s.p), clock (overcast, seconds via ticks), layer placement (zone/deep/inside) and the
# kind of cargo for pure routing checks. Progress flags (known, street.*, house.*, yard.*, atlas.*) are never written.
const W=preload('res://src/World.gd')
const A=preload('res://src/Atlas.gd')
const H=preload('res://src/House.gd')
const Y=preload('res://src/Yard.gd')
const St=preload('res://src/Street.gd')
const D=preload('res://src/Depths.gd')
const L=preload('res://src/Lagoon.gd')
const Store=preload('res://src/Save.gd')
const Words=preload('res://content/Words.gd')
const HouseWords=preload('res://src/HouseWords.gd')
const YardWords=preload('res://src/YardWords.gd')
const StreetWords=preload('res://src/StreetWords.gd')
# [gate layer, gate name, destination area]. Layer 1 holds the garden and the lake shore, 3 is the lake shore.
const EDGES:=[[1,'to_house',2],[1,'to_yard',5],[1,'to_street',6],[2,'to_garden',1],[2,'to_deep',4],[2,'to_yard',5],[4,'to_house',2],[5,'to_garden',1],[5,'to_house',2],[5,'to_street',6],[6,'to_lake',3],[6,'to_yard',5]]
const NEXT:={1:{2:'to_house',5:'to_yard',6:'to_street'},2:{1:'to_garden',4:'to_deep',5:'to_yard'},4:{2:'to_house'},5:{1:'to_garden',2:'to_house',6:'to_street'},6:{1:'to_lake',5:'to_yard'}}
const ROOMS:=[2,5,6]
const GARDEN_ONLY:=['lure','cut','drain','split','take_cookie','take','align','unplug','listen','down_west','down_east','down_nest','enter','exit','deliver','pearl_get','ride','beckon','sailing','bridge_make','offer','listen_party','decoy']
const GARDEN_FACTS:=['found','pond','echo','lake_cave','rivals','stem','vista','water_hint','threads','garden_spores','seep','biscuit','alone','mud','mark','cave']
var good:=0
var bad:=0

func check(x:bool,name:String) -> void:
	if x: good+=1
	else: bad+=1
	print(('PASS' if x else 'FAIL')+' | '+name)

func section(name:String) -> void:
	print('--- '+name)

func idle(s:W,t:float,dt:float=0.2) -> void:
	for _i in roundi(t/dt): s.tick(dt)

func walk(s:W,t:float,dir:Vector2,dt:float=0.1) -> void:
	for _i in roundi(t/dt): s.tick(dt,dir,false)

func boot() -> W:
	var s:=W.new()
	s.overcast=0
	s.p=W.EXIT
	if s.action()!='exit': check(false,'boot: nest exit is offered at EXIT, got '+s.action())
	s.interact()
	return s

func put(s:W,node:int,q:Vector2) -> void:
	s.inside=false
	s.deep=node==4
	s.zone=node if node in ROOMS else 0
	s.velocity=Vector2.ZERO
	s.p=q

func node_of(s:W) -> int:
	return A.gate_zone(s)

func gate_of(node:int,name:String) -> Array:
	for g:Array in A.GATES.get(node,[]):
		if g[0]==name: return g
	return []

func valid_spot(s:W) -> bool:
	if not s.p.is_finite(): return false
	if s.inside: return absf(s.p.x)<=6.21 and absf(s.p.y)<=5.91
	if s.deep: return D.valid(s.p,s.den)
	if s.zone!=0: return absf(s.p.x)<=23.001 and absf(s.p.y)<=16.001 and A.travel(s,s.p).distance_to(s.p)<0.01
	return absf(s.p.x)<=77.001 and absf(s.p.y)<=29.501 and (s.p.x<38.0 or L.land(s.p,s.lake.bridge))

func hop(s:W,name:String) -> bool:
	var g:Array=gate_of(node_of(s),name)
	if g.is_empty():
		check(false,'hop '+name+' exists on layer '+str(node_of(s)))
		return false
	s.p=(g[1] as Vector2)+Vector2(0,1.0)
	s.velocity=Vector2.ZERO
	var a:String=s.action()
	if a!=name:
		check(false,'hop '+name+' is offered at its gate (got '+a+')')
		return false
	s.interact()
	idle(s,0.3)
	return true

func go(s:W,target:int) -> void:
	var start:int=node_of(s)
	if start==target: return
	var prev:Dictionary={start:0}
	var queue:Array=[start]
	while not queue.is_empty():
		var n:int=queue.pop_front()
		for m in NEXT[n]:
			var mi:int=m
			if not prev.has(mi):
				prev[mi]=n
				queue.append(mi)
	if not prev.has(target):
		check(false,'route exists from '+str(start)+' to '+str(target))
		return
	var path:Array=[]
	var cur:int=target
	while cur!=start:
		path.push_front(cur)
		cur=prev[cur]
	var here:int=start
	for n:int in path:
		hop(s,NEXT[here][n])
		here=n

func use(s:W,q:Vector2,want:String,label:String) -> bool:
	s.p=q
	s.velocity=Vector2.ZERO
	var a:String=s.action()
	check(a==want,label+' offers '+want+' (got '+a+')')
	if a==want: s.interact()
	return a==want

func room_facts(s:W) -> Array:
	var out:Array=[]
	for k:String in s.known:
		if k.begins_with('h_') or k.begins_with('y_') or k.begins_with('st_') or k.begins_with('a_'): out.append(k)
	out.sort()
	return out

func roundtrip(s:W,label:String) -> void:
	s.ttl=0.0
	var snap:=s.snapshot()
	var b:=W.new()
	b.restore(snap)
	check(b.snapshot()==snap,label+': restore reproduces the snapshot')
	check(b.zone==s.zone and b.deep==s.deep and b.inside==s.inside and b.p==s.p and b.cargo==s.cargo and b.items.size()==s.items.size(),label+': layer, position, cargo and items survive')
	idle(s,12.0)
	idle(b,12.0)
	check(b.snapshot()==s.snapshot(),label+': restored world and original stay identical after 12 s of play')

# ---------------------------------------------------------------- scenario helpers
func house_facts(s:W) -> void:
	go(s,2)
	if not s.known.has('h_white'):
		s.p=H.WHITE
		s.velocity=Vector2.ZERO
		idle(s,0.6)
		check(s.known.has('h_white'),'house: the white land is witnessed on a live tick')
	if not s.known.has('h_pass'):
		use(s,H.FLAG,'h_flag','house flag')
		check(s.known.has('h_pass'),'house: planting the flag discovers the air path')

func yard_resin(s:W) -> void:
	go(s,5)
	use(s,Y.TOOTH,'y_lift','yard tooth')
	use(s,Y.HATCH,'y_take','yard hatch')
	check(s.known.has('y_resin'),'yard: the helped gear pays with resin')

func wait_chamber(s:W,limit:float) -> bool:
	var t:=0.0
	while s.street.chamber=='' and t<limit:
		idle(s,1.0)
		t+=1.0
	return s.street.chamber!=''

func end_refuge(s:W) -> void:
	house_facts(s)
	go(s,6)
	use(s,St.LEAF,'st_leaf','refuge leaf')
	use(s,St.SHADE_AT,'st_shade','refuge shade')
	check(s.street.shade=='leaf' and s.cargo=='','refuge: leaf shade placed, jaws free')
	go(s,4)
	check(s.deep and not s.inside and s.zone==0,'refuge: reached the cave through house and lamp pipe')
	use(s,D.FARM,'gather','refuge farm')
	check(s.cargo=='fungus','refuge: real fungus in the jaws')
	go(s,6)
	check(s.zone==6 and s.cargo=='fungus','refuge: fungus crossed deep, house and yard into the street')
	check(wait_chamber(s,90.0),'refuge: the caravan founded its chamber while the player was elsewhere')
	check(not s.street.ends.has('refuge'),'refuge: no ending before the feed and the link')
	use(s,St.CH_LEAF,'st_feed','refuge post')
	check(s.street.fed and s.cargo=='' and not s.street.ends.has('refuge'),'refuge: feeding alone does not end the game')
	use(s,St.REF,'st_link','refuge shelter')
	check(s.street.ending=='refuge' and s.street.ends.has('refuge') and s.known.has('st_refuge'),'refuge ending reached through feed and shelter link')

func end_secret(s:W) -> void:
	house_facts(s)
	go(s,6)
	use(s,St.GAP,'st_line','secret line')
	check(s.street.line and s.street.shade in ['line','leaf'],'secret: tunnel opened under the curb')
	use(s,St.GAP,'st_seal','secret seal without resin')
	check(not s.street.sealed and s.notice=='st_need_resin' and not s.street.ends.has('secret'),'secret: the gap refuses to seal without resin')
	yard_resin(s)
	go(s,6)
	check(wait_chamber(s,120.0),'secret: chamber exists')
	var post:Vector2=St.post(s.street)
	if s.street.kin=='':
		use(s,St.DOOR,'st_crumb','secret crumb')
		use(s,post,'st_gift','secret gift')
		check(s.street.kin=='gift' and s.cargo=='','secret: gift wins the outpost')
	use(s,post,'st_brood','secret brood')
	check(s.cargo=='brood','secret: brood in the jaws')
	var gate:Array=gate_of(6,'to_yard')
	s.p=(gate[1] as Vector2)+Vector2(0,1.0)
	check(s.action()=='st_discard','secret: brood cannot be carried through a portal')
	use(s,St.REF,'st_tuck','secret refuge tuck')
	check(s.street.moved and s.cargo=='' and not s.street.ends.has('secret'),'secret: brood moved, nothing ends yet')
	use(s,St.GAP,'st_seal','secret seal')
	check(s.street.ending=='secret' and s.street.sealed and s.known.has('st_secret'),'secret ending reached through tunnel, resin, seal and brood')

func end_shared(s:W) -> void:
	if s.zone!=0 or s.deep or s.inside: go(s,1)
	check(A.objective(s)==('obj_white' if not s.known.has('h_white') else 'obj_trade'),'shared: objective points at the first missing fact')
	use(s,W.COOKIE,'split','shared cookie')
	check(s.share,'shared: biscuit shared with the red ants')
	house_facts(s)
	check(A.objective(s)=='obj_trade','shared: objective asks for the house trade')
	var t:=0.0
	s.p=H.SLC
	s.velocity=Vector2.ZERO
	while not s.known.has('h_trade') and t<20.0:
		idle(s,1.0)
		t+=1.0
	check(s.known.has('h_trade') and t<=12.0,'shared: patient watching at the wall reveals the trade in ~9 s')
	check(A.objective(s)=='obj_posts','shared: objective asks for the posts')
	var stocks:int=s.stocks
	use(s,H.SLC,'h_mark','shared wall')
	check(s.house.a7=='trade' and s.stocks==stocks+2,'shared: the trade pays stock because the biscuit was shared')
	go(s,6)
	use(s,St.ST_W,'st_link','shared west post')
	check(not s.street.net,'shared: one post is not a network')
	use(s,St.ST_E,'st_link','shared east post')
	check(s.street.net and not s.street.ends.has('shared') and A.objective(s)=='obj_cross','shared: network is ready, columns have not crossed yet')
	var before:Array=room_facts(s)
	var hp:float=s.hp
	hop(s,'to_lake')
	check(A.area(s)==3 and s.deep==false and s.zone==0,'shared: leaving through the south gate lands at the lake shore')
	use(s,W.HOME,'enter','shared nest door')
	idle(s,130.0)
	check(s.street.pass_y>0 and s.street.pass_r>0 and s.street.net,'shared: both columns crossed while the player was away')
	check(not s.street.ends.has('shared') and not s.known.has('st_shared'),'shared: nothing is granted while away')
	check(s.hp==hp and room_facts(s)==before,'shared: nothing hurt or discovered while away')
	s.p=W.EXIT
	s.interact()
	hop(s,'to_street')
	idle(s,0.6)
	check(s.zone==6 and s.street.ends.has('shared') and s.known.has('st_shared'),'shared ending granted on the first live tick back, no soft lock')

# ---------------------------------------------------------------- sections
func contract_tests() -> void:
	section('contract')
	for k in ['zone','atlas','house','yard','street']: check(W.SAVE_FIELDS.has(k),'SAVE_FIELDS has '+k)
	var s:=W.new()
	var snap:=s.snapshot()
	check(s.zone==0 and snap.zone==0,'new world starts on zone 0')
	check(snap.atlas==A.make() and snap.house==H.make() and snap.yard==Y.make() and snap.street==St.make(),'new world carries untouched module state')
	var all_zone:=true
	for it:Dictionary in s.items:
		if not it.has('zone'): all_zone=false
	check(all_zone,'every starting item has a zone')
	var total:=0
	for k in A.GATES: total+=(A.GATES[k] as Array).size()
	check(total==EDGES.size(),'gate data holds exactly the 12 directed edges under test ('+str(total)+')')
	check(A.layer(s)=='field' and A.area(s)==0,'area() is 0 inside the nest, layer() names the field')

func edge_test(e:Array) -> void:
	var f:int=e[0]
	var name:String=e[1]
	var t:int=e[2]
	var tag:String=str(f)+' '+name+' -> '+str(t)
	var g:Array=gate_of(f,name)
	check(not g.is_empty() and int(g[2])==t,tag+': gate data points at the expected area')
	if g.is_empty(): return
	var gp:Vector2=g[1]
	var from_area:int=3 if (f==1 and gp.x>33.0) else f
	var s:=W.new()
	s.overcast=0
	put(s,f,gp+Vector2(2.4,0))
	s.cargo='crumb'
	check(s.action()!=name,tag+': just outside the radius the portal is silent')
	put(s,f,gp+Vector2(0,1.0))
	s.cargo='crumb'
	var item_count:int=s.items.size()
	check(s.action()==name,tag+': portal offered at the gate')
	s.interact()
	check(A.area(s)==t and not s.inside,tag+': area after the portal')
	check(s.deep==(t==4) and s.zone==(t if t in ROOMS else 0),tag+': deep and zone flags')
	check(s.p.is_equal_approx(g[3]),tag+': arrival point from the gate table')
	check(s.cargo=='crumb' and s.items.size()==item_count,tag+': the very same cargo, no item created or lost')
	check(s.notice=='arrive_'+str(t) and s.atlas.visited.has(t),tag+': arrival notice and visited area')
	var last:Array=s.atlas.log.back()
	check(int(last[0])==from_area and int(last[1])==t,tag+': travel log records from '+str(from_area))
	check(valid_spot(s),tag+': arrival is a legal standing spot')
	check(A.gate(s).is_empty() and not s.action().begins_with('to_'),tag+': arrival is outside every exit volume')
	var back:Array=[]
	for h:Array in A.GATES.get(t if t!=3 else 1,[]):
		if int(h[2])==from_area: back=h
	check(not back.is_empty(),tag+': a gate leads back')
	if back.is_empty(): return
	var bd:float=(back[1] as Vector2).distance_to(s.p)
	check(bd>1.9 and bd<3.2,tag+': return gate is just beyond the arrival point ('+str(snappedf(bd,0.01))+')')
	var arrival:Vector2=s.p
	s.tick(0.05)
	check(s.p.distance_to(arrival)<0.35 and A.area(s)==t and s.cargo=='crumb',tag+': first tick keeps position, layer and cargo')
	s.p=(back[1] as Vector2)+Vector2(0,1.0)
	check(s.action()==back[0],tag+': return portal offered ('+str(back[0])+')')
	s.interact()
	check(A.area(s)==from_area and s.deep==(f==4) and s.zone==(f if f in ROOMS else 0),tag+': returns to the original layer')
	var home_gap:float=s.p.distance_to(gp)
	check(home_gap>1.9 and home_gap<3.2 and s.cargo=='crumb' and valid_spot(s),tag+': round trip lands beside the original gate with the cargo')

func portal_tests() -> void:
	section('portals both ways')
	for e:Array in EDGES: edge_test(e)
	var s:=boot()
	go(s,6)
	walk(s,1.5,Vector2.DOWN)
	check(s.zone==6 and s.p.y>5.0,'walking into a gate area never travels by itself; only interact does')
	for i in 40:
		go(s,5 if i%2==1 else 6)
	check(s.atlas.log.size()==A.LOG_CAP,'travel log is capped at LOG_CAP entries')
	s=boot()
	go(s,5)
	s.p=Y.mouth(s.yard)
	check(s.action()=='y_enter','yard: the can mouth is offered')
	s.interact()
	check(s.yard.rides,'yard: riding the can')
	var gate:Array=gate_of(5,'to_garden')
	s.p=(gate[1] as Vector2)+Vector2(0,1.0)
	check(A.gate(s).is_empty() and not s.action().begins_with('to_'),'portals are closed while riding the can')
	s.p=Y.can_pos(s.yard)+s.yard.off
	check(s.action()=='y_leave','riding offers only the way down')

func foot_tests() -> void:
	section('real walking at the thresholds')
	for z in ROOMS:
		var s:=boot()
		go(s,z)
		var start:Vector2=s.p
		var t:=0.0
		while not s.action().begins_with('to_') and t<4.0:
			walk(s,0.1,Vector2.DOWN)
			t+=0.1
		var want:String='to_lake' if z==6 else 'to_garden'
		check(s.zone==z and s.action()==want and start.distance_to(s.p)>0.4,'zone '+str(z)+': walking south from the arrival point reaches the '+want+' exit on foot')
		s.interact()
		check(s.zone==0 and A.area(s)==(3 if z==6 else 1),'zone '+str(z)+': interact at the walked-to exit leaves the room')
	var s2:=boot()
	go(s2,4)
	var t2:=0.0
	while not s2.action().begins_with('to_') and t2<3.0:
		walk(s2,0.1,Vector2.LEFT)
		t2+=0.1
	check(s2.deep and s2.action()=='to_house','cave: walking west from the arrival reaches the lamp pipe')
	s2.interact()
	check(s2.zone==2 and not s2.deep,'cave: pipe leads back to the house')
	var s3:=W.new()
	s3.overcast=0
	put(s3,4,A.VALVE)
	s3.cargo='crumb'
	check(s3.action()!='a_valve','channel valve needs free jaws')
	s3.cargo=''
	check(s3.action()=='a_valve','channel valve offered with free jaws')
	s3.interact()
	check(s3.atlas.bell=='a_valve' and s3.atlas.pulse>0.0 and s3.known.has('a_channel'),'valve sounds once')
	check(s3.action()!='a_valve','a second valve use is not offered')
	var s4:=W.new()
	s4.overcast=0
	put(s4,1,A.BELL)
	check(s4.action()=='a_bell','garden bell offered at the lake shore')
	s4.interact()
	check(s4.atlas.bell=='a_bell' and s4.known.has('a_channel'),'bell rings once')
	check(s4.action()!='a_bell','a second bell use is not offered')

func cargo_tests() -> void:
	section('cargo persistence and item layers')
	var s:=boot()
	var items0:int=s.items.size()
	s.p=Vector2(-2.4,14)
	check(s.action()=='pick_crumb','garden crumb offered')
	s.interact()
	check(s.cargo=='crumb' and s.items.size()==items0-1,'crumb picked up for real')
	var seq:=['to_house','to_deep','to_house','to_yard','to_garden','to_street','to_yard','to_street','to_lake']
	var i:=0
	for name:String in seq:
		check(hop(s,name),'chain hop '+str(i)+' '+name)
		check(s.cargo=='crumb' and s.items.size()==items0-1,'chain: crumb still the same single cargo after '+name)
		i+=1
		if name=='to_street' and i==6:
			var b:=W.new()
			s.ttl=0.0
			b.restore(s.snapshot())
			check(b.cargo=='crumb' and b.zone==6,'chain: save and restore in the street keeps the cargo')
			s=b
	check(A.area(s)==3 and s.atlas.visited.size()==6,'chain: all six areas visited, ended on the lake shore')
	check(int((s.atlas.log[0] as Array)[0])==1 and int((s.atlas.log[0] as Array)[1])==2 and int((s.atlas.log.back() as Array)[0])==6 and int((s.atlas.log.back() as Array)[1])==3,'chain: log first and last hop')
	idle(s,0.5)
	check(s.known.has('a_all') and s.atlas.awards.has('traveller'),'seeing all six areas earns the traveller award on a live tick')
	check(use(s,W.HOME,'enter','nest door') and s.inside,'enter the nest from the garden')
	use(s,W.STORE,'deliver','store')
	check(s.stocks==13 and s.cargo=='','the crumb is deposited exactly once after nine portals')
	s=boot()
	s.p=Vector2(-1,5)
	check(s.action()=='pick_seed','garden seed offered')
	s.interact()
	for name:String in ['to_yard','to_house','to_garden','to_street','to_lake']: hop(s,name)
	check(s.cargo=='seed','second chain: a seed survives yard, house, garden, street and lake')
	s=boot()
	go(s,6)
	use(s,St.LEAF,'st_leaf','leaf')
	for gname:String in ['to_yard','to_lake']:
		var g:Array=gate_of(6,gname)
		s.p=(g[1] as Vector2)+Vector2(0,1.0)
		check(s.action()=='st_discard','leaf at '+gname+' must be discarded first')
		s.interact()
		check(s.zone==6 and s.cargo=='','leaf is discarded at '+gname+' and the ant stays in the street')
		use(s,St.LEAF,'st_leaf','leaf again')
	s=boot()
	go(s,2)
	s.cargo='crumb'
	var spot:=Vector2(-8,-4)
	check(use(s,spot,'drop','house drop'),'house: crumb dropped in the open')
	check(s.cargo=='' and s.items.back().kind=='crumb' and int(s.items.back().zone)==2,'house: the dropped item remembers zone 2')
	s.p=spot
	check(s.item_index()>=0 and s.action()=='pick_crumb','house: the item is found on the same layer')
	var count:int=s.items.size()
	for other in [1,4,5,6]:
		put(s,other,spot)
		check(s.item_index()==-1,'layer '+str(other)+' cannot see the house crumb at the same coordinates')
	put(s,2,spot)
	s.interact()
	check(s.cargo=='crumb' and s.items.size()==count-1,'house: the crumb is picked up again, once')
	for z in [5,6]:
		go(s,z)
		var q:=Vector2(-8,4)
		check(use(s,q,'drop','zone '+str(z)+' drop'),'zone '+str(z)+': drop works')
		check(int(s.items.back().zone)==z and s.cargo=='','zone '+str(z)+': item zone recorded')
		check(s.action()=='pick_crumb','zone '+str(z)+': pick up offered on the same layer')
		s.interact()
		check(s.cargo=='crumb','zone '+str(z)+': picked up again')
	go(s,4)
	s.p=D.NEST
	var dcount:int=s.items.size()
	check(s.action()!='pick_crumb','cave: no surface or room item is reachable from the shaft')
	check(dcount==s.items.size(),'cave: item list unchanged')

func movement_tests() -> void:
	section('room movement and garden isolation')
	for z in ROOMS:
		for row in [[Vector2(22,10),Vector2.RIGHT,'x'],[Vector2(-22,10),Vector2.LEFT,'x'],[Vector2(0,15.5),Vector2.DOWN,'y']]:
			var s:=boot()
			go(s,z)
			s.p=row[0]
			walk(s,2.5,row[1])
			var axis:String=row[2]
			var v:float=s.p.x if axis=='x' else s.p.y
			check(absf(v)<=23.0001 if axis=='x' else v<=16.0001,'zone '+str(z)+': the room stops the ant at its own wall '+str(row[1])+' ('+str(snappedf(v,0.01))+')')
			check(valid_spot(s),'zone '+str(z)+': still a legal spot after pushing the wall '+str(row[1]))
	var wet:=boot()
	wet.overcast=1
	go(wet,2)
	wet.p=Vector2(9,9)
	wet.velocity=Vector2.ZERO
	var start:Vector2=wet.p
	walk(wet,0.6,Vector2.RIGHT)
	check(wet.p.distance_to(start)>1.2,'rain and the garden pool do not slow the ant inside the house ('+str(snappedf(wet.p.distance_to(start),0.01))+')')
	var spots:Dictionary={'CAP':W.CAP,'WEB':W.WEB,'COOKIE':W.COOKIE,'POOL':W.POOL,'STEM':W.STEM,'RAMP':W.RAMP_END,'PLUG':W.PLUG,'NEST':D.NEST,'EXIT':W.EXIT,'STORE':W.STORE,'ANCHOR':W.ANCHOR}
	for z in ROOMS:
		var s:=boot()
		go(s,z)
		var trail:int=s.surface_trail.size()
		var scout0:Vector2=s.scout
		s.cargo='seed'
		var leaked:Array=[]
		var bad_actions:Array=[]
		for k:String in spots:
			s.p=spots[k]
			var a:String=s.action()
			if a in GARDEN_ONLY: bad_actions.append(k+':'+a)
			walk(s,0.5,Vector2.RIGHT)
			if s.hunt>0.0: leaked.append('hunt@'+k)
		check(bad_actions.is_empty(),'zone '+str(z)+': garden and nest actions never appear in a room '+str(bad_actions))
		check(leaked.is_empty() and s.stun==0.0,'zone '+str(z)+': the web spider ignores a walker in a room '+str(leaked))
		var gk:Array=[]
		for k:String in GARDEN_FACTS:
			if s.known.has(k): gk.append(k)
		check(gk.is_empty(),'zone '+str(z)+': garden discoveries cannot happen in a room '+str(gk))
		check(s.surface_trail.size()==trail,'zone '+str(z)+': room walking leaves no surface trail')
		check(s.scout!=scout0,'zone '+str(z)+': the garden keeps living (scout moved) while the player is in the room')
		check(s.hp==100.0,'zone '+str(z)+': health intact after the garden hotspot tour')
		s.p=W.COOKIE if z==5 else s.spider+Vector2(-1,0)
		s.face=Vector2.RIGHT
		s.cargo=''
		s.bite=0.0
		s.chomp()
		check(s.cargo=='' and s.stun==0.0 and s.taken==0,'zone '+str(z)+': jaws do not steal garden biscuits or stun the spider from a room')

func isolation_tests() -> void:
	section('offscreen safety')
	var s:=boot()
	idle(s,60.0)
	check(s.house.t==0.0 and s.yard.t==0.0 and s.street.age==0.0 and s.atlas.visited.size()==1,'rooms never visited are not simulated, the garden is the only visited area')
	go(s,2)
	go(s,5)
	go(s,6)
	go(s,1)
	use(s,W.HOME,'enter','nest door')
	var hp:float=s.hp
	var pos:Vector2=s.p
	var cargo:String=s.cargo
	var facts:Array=room_facts(s)
	var h0:float=s.house.t
	var y0:float=s.yard.t
	var s0:float=s.street.age
	idle(s,300.0)
	check(s.house.t-h0>290.0 and s.yard.t-y0>290.0 and s.street.age-s0>290.0,'visited rooms keep simulating offscreen (300 s)')
	check(s.hp==hp and s.p==pos and s.cargo==cargo,'offscreen rooms never touch health, position or cargo')
	check(room_facts(s)==facts and s.street.ending=='' and s.street.ends.is_empty(),'offscreen rooms grant no facts and no endings')
	s=boot()
	go(s,2)
	go(s,5)
	go(s,6)
	go(s,1)
	s.overcast=0
	var places:Array=[Vector2(-5.5,8.6),Vector2(3,-4),Vector2(-9.5,-3.4),Vector2(19.2,-10.8)]
	var names:Array=['house vacuum lane','street bird lane','yard gear','house fan']
	for k in places.size():
		put(s,1,places[k])
		s.hp=100.0
		idle(s,150.0)
		check(s.hp==100.0 and s.injury==0.0 and s.p==places[k],'standing on the '+names[k]+' coordinates in the garden hurts nobody')
	var control:=boot()
	go(control,2)
	put(control,2,Vector2(-5.5,8.6))
	control.hp=100.0
	idle(control,30.0)
	check(control.hp<100.0,'control: the same coordinates inside the house do hurt (vacuum sweep)')
	var r:=boot()
	go(r,6)
	idle(r,1.0)
	r.resume_at(1000)
	var rhp:float=r.hp
	var rfacts:Array=room_facts(r)
	r.resume_at(1000+600)
	check(r.hp==rhp and room_facts(r)==rfacts and r.street.ending=='' ,'absence of 10 minutes: no health change, no new room facts, no ending')
	check(valid_spot(r),'absence of 10 minutes: the ant is still on a legal spot of its layer ('+str(r.p)+' zone '+str(r.zone)+')')
	var rr:=boot()
	go(rr,5)
	rr.resume_at(5000)
	rr.resume_at(5000+300)
	check(valid_spot(rr),'absence in the yard leaves the ant on a legal yard spot ('+str(rr.p)+')')

func words_tests() -> void:
	section('texts')
	var keys:Dictionary={}
	for k:String in ['to_garden','to_house','to_deep','to_yard','to_street','to_lake']: keys[k]=true
	for i in range(1,7): keys['arrive_'+str(i)]=true
	var src:=FileAccess.get_file_as_string('res://src/Atlas.gd')
	var re:=RegEx.create_from_string("'((?:a|obj)_[a-z0-9_]+)'")
	for m in re.search_all(src): keys[m.get_string(1)]=true
	var table:Dictionary=Words.TXT.duplicate()
	table.merge(HouseWords.TXT)
	table.merge(YardWords.TXT)
	table.merge(StreetWords.TXT)
	var missing:Array=[]
	for k:String in keys:
		var pair:Variant=table.get(k)
		if not pair is Array or (pair as Array).size()!=2 or str(pair[0])=='' or str(pair[1])=='': missing.append(k)
	check(missing.is_empty(),'every key Atlas uses has Arabic and English text '+str(missing))
	var wired:Array=[]
	var sources:=FileAccess.get_file_as_string('res://src/Hud.gd')+FileAccess.get_file_as_string('res://src/Main.gd')+FileAccess.get_file_as_string('res://content/Words.gd')
	for row in [['HouseWords',HouseWords.TXT],['YardWords',YardWords.TXT],['StreetWords',StreetWords.TXT]]:
		var all_in_words:=true
		for k:String in row[1]:
			if not Words.TXT.has(k): all_in_words=false
		if not all_in_words and not sources.contains(str(row[0])): wired.append(row[0])
	check(wired.is_empty(),'Hud.text() looks keys up in Words.TXT only; these room text files are not merged into it or referenced by Hud, Main or Words '+str(wired))

func restore_tests() -> void:
	section('snapshot and restore')
	var s:=boot()
	go(s,2)
	s.p=H.WHITE
	idle(s,1.0)
	roundtrip(s,'house')
	go(s,5)
	use(s,Y.TOOTH,'y_lift','yard tooth')
	roundtrip(s,'yard')
	go(s,6)
	use(s,St.LEAF,'st_leaf','street leaf')
	use(s,St.SHADE_AT,'st_shade','street shade')
	idle(s,5.0)
	roundtrip(s,'street with the caravan under way')
	go(s,4)
	roundtrip(s,'cave')
	go(s,1)
	roundtrip(s,'lake shore')
	var snap:=s.snapshot()
	var b:=W.new()
	b.restore(snap)
	b.house.t+=100.0
	b.yard.t+=100.0
	b.street.age+=100.0
	b.atlas.visited[99]=true
	b.street.link.w=true
	check(s.snapshot()==snap,'mutating a restored world leaves the source untouched')
	var before:float=s.house.t
	s.house.t+=7.0
	check(snap.house.t==before,'a snapshot is a deep copy of the module state')
	var disk:=Store.new(974)
	disk.base='user://campaign_test_'+str(Time.get_ticks_usec())+'_'
	s.ttl=0.0
	check(disk.commit(s),'commit a mid-campaign save')
	var c:=W.new()
	var loaded:=disk.load_best()
	check(not loaded.is_empty(),'the save reads back through the checksum and shape checks')
	c.restore(loaded)
	check(c.snapshot()==s.snapshot(),'disk round trip keeps atlas, house, yard and street exactly (int and Vector2i keys included)')
	idle(s,20.0)
	idle(c,20.0)
	check(c.snapshot()==s.snapshot(),'a world loaded from disk plays on identically')
	for slot in ['0','1']:
		var path:String=disk.base+slot
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var old:=W.new().snapshot()
	for k in ['zone','atlas','house','yard','street']: old.erase(k)
	var oldstore:=Store.new(975)
	oldstore.base='user://campaign_old_'+str(Time.get_ticks_usec())+'_'
	var bytes:=var_to_bytes({'schema':2,'revision':1,'data':old})
	var ctx:=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	var out:=FileAccess.open(oldstore.base+'1',FileAccess.WRITE)
	out.store_buffer(ctx.finish())
	out.store_buffer(bytes)
	out.close()
	var old_loaded:=oldstore.load_best()
	check(not old_loaded.is_empty(),'a save written before the Atlas fields existed still loads (compatibility)')
	if not old_loaded.is_empty():
		var w:=W.new()
		w.restore(old_loaded)
		check(w.zone==0 and w.atlas==A.make() and w.house==H.make() and w.yard==Y.make() and w.street==St.make(),'an old save restores with fresh module state')
	var oldpath:String=oldstore.base+'1'
	if FileAccess.file_exists(oldpath): DirAccess.remove_absolute(ProjectSettings.globalize_path(oldpath))

func ending_tests() -> void:
	section('ending: refuge')
	var s:=boot()
	check(A.objective(s)=='obj_white','objective starts at the white land')
	end_refuge(s)
	check(s.street.ends==['refuge'] and A.objective(s)!='obj_full','only refuge so far in this run')
	section('ending: secret')
	s=boot()
	end_secret(s)
	check(s.street.ends==['secret'],'only the secret in this run')
	section('ending: shared')
	s=boot()
	end_shared(s)
	check(s.street.ends==['shared'] and A.objective(s)=='obj_feed','only shared in this run, objective moves on to feeding the outpost')

func campaign_test() -> void:
	section('one continuous campaign, all three endings')
	var s:=boot()
	end_refuge(s)
	roundtrip(s,'campaign after refuge')
	end_secret(s)
	check(s.street.ends==['refuge','secret'],'campaign: two endings in order')
	roundtrip(s,'campaign after secret')
	end_shared(s)
	check(s.street.ends==['refuge','secret','shared'] and s.street.n==3,'campaign: three distinct endings in one save')
	check(A.objective(s)=='obj_full','campaign: objective is complete')
	check(s.atlas.visited.size()==6 and s.atlas.awards.has('scout') and s.atlas.awards.has('traveller'),'campaign: scout and traveller awards earned along the way')
	roundtrip(s,'campaign complete')
	var again:=W.new()
	again.restore(s.snapshot())
	idle(again,5.0)
	check(again.street.ends==['refuge','secret','shared'],'campaign: finished state is stable after restore, no repeated endings')

func _initialize() -> void:
	contract_tests()
	portal_tests()
	foot_tests()
	cargo_tests()
	movement_tests()
	isolation_tests()
	words_tests()
	restore_tests()
	ending_tests()
	campaign_test()
	print('TOTAL ',good,' passed, ',bad,' failed')
	quit(1 if bad else 0)
