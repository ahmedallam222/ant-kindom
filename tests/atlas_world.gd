extends SceneTree
# World <-> Atlas integration: zone, atlas/house/yard/street fields, schema 3 saves, region isolation,
# items by zone, off-screen rooms, absence, faint/cargo safety. Run: --script res://tests/atlas_world.gd
const W=preload('res://src/World.gd')
const A=preload('res://src/Atlas.gd')
const B=preload('res://src/Companion.gd')
const Store=preload('res://src/Save.gd')
var passed:=0
var failed:=0

func check(ok:bool,name:String) -> void:
	if ok: passed+=1
	else: failed+=1
	print(('PASS' if ok else 'FAIL')+' | '+name)

func out() -> W:
	var s:=W.new()
	s.inside=false
	s.overcast=0
	return s

func in_room(z:int,q:Vector2) -> W:
	var s:=out()
	s.zone=z
	s.p=q
	return s

func run(s:W,t:float,input:Vector2=Vector2.ZERO) -> void:
	for _i in roundi(t*60.0): s.tick(1.0/60.0,input,false)

func temp_store() -> Store:
	var f:=Store.new(77)
	f.base='user://atlas_test_'+str(Time.get_ticks_usec())+'_'
	return f

func wipe(f:Store) -> void:
	for k in ['0','1','0.tmp','1.tmp']: DirAccess.remove_absolute(ProjectSettings.globalize_path(f.base+k))

func write_old(f:Store,schema:int,data:Dictionary) -> String:
	var path:String=f.base+'1'
	var bytes:=var_to_bytes({'schema':schema,'revision':1,'data':data})
	var ctx:=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	var o:=FileAccess.open(path,FileAccess.WRITE)
	o.store_buffer(ctx.finish())
	o.store_buffer(bytes)
	o.close()
	return path

func _initialize() -> void:
	# --- fields and schema ---
	var s:=W.new()
	check(s.zone==0 and s.atlas==A.make() and s.house==A.House.make() and s.yard==A.Yard.make() and s.street==A.Street.make(),'defaults: zone 0 and fresh atlas/house/yard/street')
	for k in ['zone','atlas','house','yard','street']: check(W.SAVE_FIELDS.has(k),'SAVE_FIELDS has '+k)
	var snap:=s.snapshot()
	var twin:=W.new()
	twin.restore(snap)
	check(twin.snapshot()==snap,'snapshot/restore identical')
	snap.atlas.visited[2]=true
	check(not s.atlas.visited.has(2),'snapshot is a deep copy')
	var partial:=s.snapshot()
	for k in ['zone','atlas','house','yard','street']: partial.erase(k)
	twin=W.new()
	twin.restore(partial)
	check(twin.zone==0 and twin.atlas==A.make() and twin.street==A.Street.make(),'restore of a snapshot without atlas fields fills defaults')

	# --- gates, travel and cargo ---
	s=out()
	s.cargo='crumb'
	s.p=A.HOUSE
	check(s.action()=='to_house','garden gate action to_house')
	s.interact()
	check(s.zone==2 and not s.inside and not s.deep and s.cargo=='crumb' and s.p==A.GATES[1][0][3],'to_house: zone 2, cargo kept, lands on the arrival the gate declares')
	check(s.atlas.visited.has(2) and s.atlas.log.size()==1,'atlas remembers visit and trip')
	s.injury=0.0
	s.p=Vector2(0,14)
	check(s.action()=='to_garden','house south exit action')
	s.interact()
	check(s.zone==0 and s.cargo=='crumb' and s.p==A.GATES[2][0][3],'house -> garden keeps cargo and lands on the declared arrival')
	var gate_ok:=true
	for zid in [1,2,4,5,6]:
		for g:Array in A.GATES[zid]:
			var t:=out()
			t.zone=0 if zid in [1,4] else zid
			t.deep=zid==4
			t.p=g[1]
			t.cargo='seed'
			var a:=t.action()
			t.interact()
			var dest:int=g[2]
			gate_ok=gate_ok and a==g[0] and t.cargo=='seed' and t.deep==(dest==4) and t.zone==(dest if dest in A.ROOMS else 0) and not t.inside and t.p==g[3]
	check(gate_ok,'every gate in every region leads to the right layer with cargo intact')
	s=out()
	s.deep=true
	s.p=A.PIPE
	check(s.action()=='to_house','cave pipe gate beats cave actions')
	s.interact()
	check(not s.deep and s.zone==2 and not s.inside and s.p==A.GATES[4][0][3],'cave -> house leaves deep layer and lands on the declared arrival')
	s=out()
	s.p=A.BELL
	check(s.action()=='a_bell','bell outside')
	s.interact()
	check(s.atlas.bell=='a_bell' and s.known.has('a_channel'),'bell rings once, fact granted')
	s=out()
	s.cargo='leaf'
	s.zone=6
	s.p=Vector2(0,14)
	check(s.action()=='st_discard','brood/leaf cannot leave the street')
	s.interact()
	check(s.cargo=='' and s.zone==6,'discard clears cargo in place')
	s=out()
	s.cargo='leaf'
	s.p=A.HOUSE
	check(s.action()=='st_discard','garden: st_discard only at a gate')
	s.interact()
	check(s.cargo=='' and s.zone==0,'garden discard does not crash or travel')

	# --- region isolation ---
	s=in_room(2,Vector2(1,0))
	s.nova='caught'
	s.hunt=3.0
	s.vibration=s.p
	var hp0:=s.hp
	var trail:=s.surface_trail.size()
	run(s,6.0,Vector2.RIGHT)
	check(s.hp==hp0 and s.surface_trail.size()==trail,'garden spider and trail never touch a room')
	s=in_room(2,Vector2(0,-14))
	run(s,1.0)
	check(not s.known.has('found') and not s.known.has('biscuit') and not s.known.has('rivals'),'garden facts are not granted by room coordinates')
	s=in_room(5,W.COOKIE)
	s.chomp()
	check(s.stun==0 and s.taken==0 and s.cargo=='','chomp in a room does not bite garden things')
	s=in_room(6,W.CAP)
	check(s.action()!='take' and s.action()!='cut' and s.action()!='unplug','garden actions invisible in a room')
	s=in_room(5,A.Yard.SAFE)
	s.nova='freed'
	s.scout=s.p+Vector2(1,0)
	check(B.prompt(s)=='','companion prompt hidden in a room even at the same coordinates')
	s.zone=0
	check(B.prompt(s)!='','companion prompt back in the garden')
	s=in_room(2,Vector2(0,10))
	s.nova='freed'
	s.rescuer=''
	s.bond.order='follow'
	s.scout=Vector2(0,9)
	B.tick(s,3.0)
	check(s.bond.order=='wait','follower waits when the ant is in another region')
	s=in_room(5,A.Yard.SAFE)
	check(s.nearest_worker()==-1,'no worker highlighting inside a room')

	# --- items by zone ---
	s=out()
	var at:=Vector2(-1,5)
	s.p=at
	check(s.action()=='pick_seed','zone 0 seed visible in the garden')
	s.zone=2
	check(s.item_index()==-1 and s.action()!='pick_seed','same coordinates in a room do not offer the garden seed')
	s=in_room(2,Vector2(3,3))
	s.cargo='crumb'
	check(s.action()=='drop','room: drop with cargo')
	s.interact()
	var it:Dictionary=s.items.back()
	# The item lands where she stands, so the test reads the spot from her rather than pinning the
	# number the helper happened to place her on. A drop that moves the item still fails.
	check(s.cargo=='' and it.zone==2 and it.at==s.p,'drop in room tags the item with its zone and leaves it where she stood')
	check(s.action()=='pick_crumb','room item can be picked up again')
	s.zone=5
	check(s.item_index()==-1,'room item invisible from another room')
	s.zone=2
	# One less than it was, not "eight": the count of the world's items is content, and the
	# guard is that a pickup takes exactly one.
	var items_before:=s.items.size()
	s.interact()
	check(s.cargo=='crumb' and s.items.size()==items_before-1,'pickup removes exactly one item')
	var legacy:=out()
	legacy.items.append({'kind':'seed','at':Vector2(9,9),'inside':false})
	legacy.p=Vector2(9,9)
	check(legacy.item_index()==legacy.items.size()-1,'item without zone key counts as zone 0')

	# --- gates never hide a dropped item ---
	s=out()
	s.cargo='sugar'
	s.p=A.SCRAP+Vector2(0.4,0)
	s.drop()
	var spot:Vector2=s.items.back().at
	check(spot.distance_to(A.SCRAP)>=2.4,'garden drop near a gate lands clear of it')
	s.p=spot
	check(s.action()=='pick_sugar','item dropped by a gate can be picked up')
	s=in_room(6,A.Street.LAKE)
	s.cargo='crumb'
	s.drop()
	check(s.items.back().at.distance_to(A.Street.LAKE)>=2.4 and s.items.back().zone==6,'room drop near a gate lands clear of it')

	# --- walking in a room ---
	s=in_room(2,Vector2(-12,6))
	run(s,3.0,Vector2.UP)
	var clear:=true
	for leg:Vector2 in A.House.LEGS: clear=clear and s.p.distance_to(leg)>=0.94
	check(clear and absf(s.p.x)<=23.0 and absf(s.p.y)<=16.0,'room walking uses the room collision and box')
	s=in_room(5,Vector2(0,15.5))
	run(s,3.0,Vector2.DOWN)
	check(s.p.y<=16.0,'room box clamps the ant')
	s=in_room(6,Vector2(-20,10))
	run(s,1.0,Vector2.LEFT)
	check(s.p.x>=-23.0,'street box')

	# --- saves ---
	var f:=temp_store()
	s=in_room(5,A.Yard.SAFE)
	s.cargo='fungus'
	s.atlas.visited[5]=true
	check(f.commit(s),'schema 3 commit')
	var loaded:=f.read_one(f.base+'1')
	check(loaded.schema==3 and loaded.data.zone==5 and loaded.data.cargo=='fungus','schema 3 round trip')
	var other:=W.new()
	other.restore(f.load_best())
	check(other.snapshot()==s.snapshot() and not f.migrated,'restored world identical')
	wipe(f)
	f=temp_store()
	for schema in [1,2]:
		var old:=out().snapshot()
		for k in ['zone','atlas','house','yard','street']: old.erase(k)
		for item:Dictionary in old.items: item.erase('zone')
		if schema==1:
			for k in ['lefty','deep','den','away','recap','surface_trail','pin']: old.erase(k)
			old.items=old.items.slice(0,4)
		var path:=write_old(f,schema,old)
		var r:=f.read_one(path)
		check(not r.is_empty() and r.schema==3 and r.from_schema==schema,'schema %d save migrates'%schema)
		if r.is_empty(): continue
		var w:=W.new()
		w.restore(r.data)
		var zero:=true
		for item:Dictionary in w.items: zero=zero and item.get('zone',-1)==0
		check(w.zone==0 and w.atlas==A.make() and w.street==A.Street.make() and zero,'schema %d: zone 0, fresh rooms, items zone 0'%schema)
		check(w.items.size()==(r.data['items'] as Array).size(),'schema %d: items preserved (%d)'%[schema,w.items.size()])
		var ok:=f.commit(w)
		check(ok and f.read_one(f.base+str(f.revision%2)).schema==3,'schema %d: rewritten as schema 3'%schema)
		wipe(f)
	# invalid combinations are refused, previous slot survives
	f=temp_store()
	s=out()
	f.commit(s)
	var bad:=out().snapshot()
	bad.zone=5
	bad.deep=true
	write_old(f,3,bad)
	check(f.read_one(f.base+'1').is_empty(),'zone with deep layer is refused')
	bad=out().snapshot()
	bad.zone=9
	write_old(f,3,bad)
	check(f.read_one(f.base+'1').is_empty(),'unknown zone refused')
	bad=out().snapshot()
	bad.yard.rides=true
	write_old(f,3,bad)
	check(f.read_one(f.base+'1').is_empty(),'riding the can outside the yard refused')
	bad=out().snapshot()
	bad.erase('house')
	write_old(f,3,bad)
	check(f.read_one(f.base+'1').is_empty(),'schema 3 missing a field refused')
	bad=out().snapshot()
	bad.street.erase('car')
	bad.house.erase('plug')
	write_old(f,3,bad)
	var healed:=f.read_one(f.base+'1')
	check(not healed.is_empty() and healed.data.street.has('car') and healed.data.house.plug=='in','missing room keys are filled, not fatal')
	wipe(f)
	# restoring a damaged state in memory
	s=W.new()
	var dmg:=s.snapshot()
	dmg.zone=6
	dmg.deep=true
	dmg.p=Vector2(500,-500)
	s.restore(dmg)
	check(s.zone==6 and not s.deep and not s.inside and absf(s.p.x)<=23.0 and absf(s.p.y)<=16.0,'restore repairs layer flags and position')

	# --- off-screen rooms and absence ---
	s=in_room(5,A.Yard.SAFE)
	s.atlas.visited[5]=true
	s.atlas.visited[6]=true
	var street_age:float=s.street.age
	var house_t:float=s.house.t
	run(s,5.0)
	check(s.street.age>street_age+4.9 and s.house.t==house_t,'visited room keeps running, unvisited room stays frozen')
	check(s.street.bird.ph=='perch','live=false keeps the bird on its perch')
	s=in_room(5,A.Yard.SAFE)
	s.atlas.visited[5]=true
	s.atlas.visited[2]=true
	s.cargo='crumb'
	s.yard.rides=true
	s.yard.cs='lift'
	s.yard.cn=0
	s.yard.ck=0.4
	s.p=A.Yard.can_pos(s.yard)+Vector2(0.3,0.5)
	s.hp=77.0
	s.resume_at(1000)
	s.resume_at(1000+2*3600)
	check(s.hp==77.0 and s.cargo=='crumb' and not s.yard.rides,'absence: no damage, cargo kept, dismounted')
	check(s.zone==5 and A.travel(s,s.p).distance_to(s.p)<0.001 and s.velocity==Vector2.ZERO,'absence: resumes in the same room, in free space')
	check(s.injury>=2.0,'absence: grace after resuming in a room')
	check(s.yard.t>100.0 and s.house.t>100.0,'absence: visited rooms advanced')
	var can_land:bool=true
	for n:Vector2 in A.Yard.NODES: can_land=can_land and s.p.distance_to(n)>2.6
	check(can_land and s.known.size()==0,'absence: not under a landing can, no facts granted')
	# partition invariance with rooms
	var one:=in_room(6,A.Street.SAFE)
	one.atlas.visited[6]=true
	one.atlas.visited[5]=true
	one.atlas.visited[2]=true
	var two:=in_room(6,A.Street.SAFE)
	two.atlas.visited=one.atlas.visited.duplicate(true)
	one.resume_at(500)
	two.resume_at(500)
	one.resume_at(500+7200)
	two.resume_at(500+3000)
	two.resume_at(500+5100)
	two.resume_at(500+7200)
	check(one.street==two.street and one.yard==two.yard and one.house==two.house and one.p==two.p,'one absence == any partition, rooms included')
	var short:=in_room(2,Vector2(2,3))
	var stood:=short.p
	short.resume_at(10)
	short.resume_at(40)
	check(short.p==stood,'short absence leaves the ant where she stood')
	# outdoors and nest layers still behave
	var nest:=W.new()
	nest.resume_at(100)
	nest.resume_at(100+86400)
	check(nest.inside and nest.zone==0 and nest.p==W.new().p,'absence in the nest unaffected')
	var field:=out()
	field.p=Vector2(3,3)
	field.resume_at(100)
	field.resume_at(100+86400)
	check(field.zone==0 and field.p==W.HOME,'absence in the garden still shelters at home')
	# room is the shelter point
	for z in [2,5,6]:
		var w:=in_room(z,Vector2(5,5) if z!=6 else Vector2(5,5))
		w.resume_at(100)
		w.resume_at(100+86400)
		check(w.p==w.room_safe() and w.cargo=='' and w.zone==z,'long absence in zone %d wakes at the safe spot'%z)

	# --- hazards, faint, cargo ---
	s=in_room(2,Vector2(0,10))
	s.cargo='sugar'
	s.hp=5.0
	var items0:=s.items.size()
	s.house.vph='sweep'
	s.house.vp=Vector2(0,8.5)
	s.house.vd=-1
	run(s,1.0)
	check(s.hp==100.0 and s.zone==2 and s.cargo=='' and s.items.size()==items0+1 and s.items.back().kind=='sugar' and s.items.back().zone==2,'house faint: safe spot, hp restored, cargo becomes an item in the house')
	s=in_room(6,Vector2(0,0))
	s.hp=0.0
	s.cargo='crumb'
	run(s,0.9)
	check(s.hp==100.0 and s.p==A.Street.SAFE and s.cargo=='' and s.items.back().zone==6,'safety net: zero hp in a room faints cleanly')
	s=in_room(5,A.Yard.SAFE)
	s.cargo='crumb'
	s.yard.rides=true
	s.p=A.Yard.can_pos(s.yard)
	s.hp=0.0
	run(s,0.9)
	check(not s.yard.rides and s.items.back().kind=='crumb' and A.travel(s,s.items.back().at).distance_to(s.items.back().at)<0.01,'yard faint while riding drops the cargo beside the can')
	# the garden spider still bites in the garden (run_all covers the full story)
	s=out()
	s.p=Vector2(2,-2.0)
	s.hunt=1.1
	s.vibration=s.p
	s.spider=s.p
	s.injury=0.0
	s.tick(0.016)
	check(s.hp<100.0,'garden hazards unchanged')

	# --- random full-integration soak ---
	var soak_ok:=true
	for z in [0,2,5,6]:
		var w:=out()
		w.zone=z
		w.p=w.room_safe() if z!=0 else Vector2(0,10)
		for step in 1800:
			w.tick(1.0/30.0,Vector2.from_angle(float(step%97)*0.7),step%50<8)
			if step%173==0: w.interact()
			if step%211==0: w.chomp()
			if not w.p.is_finite() or w.hp<=0.0 or w.hp>100.0:
				soak_ok=false
				break
	check(soak_ok,'soak: 60 s of random play in garden and every room stays finite and alive')

	# --- end to end: every region, a save in the middle, an absence in the cave ---
	var tour:=out()
	tour.cargo='fungus'
	tour.p=Vector2(0,10)
	tour.hp=88.0
	var hops:Array=[[A.HOUSE,2],[Vector2(-21,0),0],[A.PIPE,2],[Vector2(21,0),5],[Vector2(21,0),6],[Vector2(0,14),0]]
	var trace:Array=[]
	for hop:Array in hops:
		tour.p=hop[0]
		tour.injury=0.0
		for _i in 30: tour.tick(1.0/30.0)
		var key:=tour.action()
		tour.interact()
		trace.append(key)
		if key=='to_deep':
			var g:Store=temp_store()
			check(g.commit(tour),'save while crossing into the cave')
			var back:=W.new()
			back.restore(g.load_best())
			check(back.snapshot()==tour.snapshot() and back.deep and back.zone==0,'cave state restores identical')
			wipe(g)
	check(trace==['to_house','to_deep','to_house','to_yard','to_street','to_lake'],'tour passes every gate: '+str(trace))
	check(tour.cargo=='fungus' and tour.hp==88.0 and tour.zone==0 and not tour.deep and tour.p==A.GATES[6][0][3],'tour ends at the lake gate with cargo and health untouched')
	check(tour.atlas.visited.size()==6 and tour.known.has('a_all') and tour.atlas.awards.has('traveller') and tour.atlas.visited.has(3) and tour.atlas.visited.has(4) and tour.atlas.visited.has(5) and tour.atlas.visited.has(6) and tour.atlas.visited.has(2),'atlas remembers each region')
	var cave:=out()
	cave.zone=0
	cave.deep=true
	cave.p=Vector2(-16.7,-10)
	var cave_was:=cave.p
	for z in [2,5,6]: cave.atlas.visited[z]=true
	cave.resume_at(1000)
	cave.resume_at(1000+86400)
	check(cave.deep and cave.zone==0 and cave.p==cave_was and cave.den.grace>3.0,'absence in the cave with rooms visited keeps the ant in the cave')
	run(cave,3.0)
	check(cave.hp==100.0,'cave play after absence is safe during grace')

	# --- timing of a long absence with every room visited ---
	var heavy:=in_room(2,Vector2(0,10))
	for z in [2,5,6]: heavy.atlas.visited[z]=true
	heavy.resume_at(1000)
	var t0:=Time.get_ticks_msec()
	heavy.resume_at(1000+30*86400)
	var ms:=Time.get_ticks_msec()-t0
	print('INFO | 30-day absence, three rooms visited: ',ms,' ms')
	check(ms<20000 and heavy.zone==2,'30-day absence with all rooms completes (%d ms)'%ms)

	print('TOTAL ',passed,' passed, ',failed,' failed')
	quit(1 if failed else 0)
