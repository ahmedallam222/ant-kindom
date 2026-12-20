extends SceneTree
const W=preload('res://src/World.gd')
const S=preload('res://src/Sea.gd')
const Store=preload('res://src/Save.gd')
const Txt=preload('res://content/SeaWords.gd')
var s:=W.new()
var errors:=0
func check(ok:bool,label:String)->void:
	print(('PASS' if ok else 'FAIL')+' | '+label)
	if not ok: errors+=1

func steer(q:Vector2,depth:float=0.0)->bool:
	for frame in 1300:
		var dz:float=depth-s.atlas.sea.depth
		if s.at(q,.55) and absf(dz)<.23: return true
		if depth>0 and not s.atlas.sea.active: return false
		s.tick(.03333333,(q-s.p).limit_length(),false,clampf(dz*2,-1,1))
	return false

func reach(i:int)->bool:
	return steer(S.POINTS[i],S.level(i)) and S.near(s)==i

func dive(load_item:String='')->void:
	s=W.new()
	s.inside=false
	s.p=W.L.DOCK
	s.cargo=load_item
	S.start(s)
	s.interact()

func route()->void:
	s.overcast=0
	check(not S.can_swim(s),'dry burrow')
	check(steer(W.EXIT) and s.action()=='exit','reach nest door')
	s.interact()
	check(steer(Vector2(34,5)) and steer(W.L.DOCK) and S.can_swim(s),'walk across garden to dock')
	check(s.action()=='ride','leaf option still present')
	S.start(s)
	check(s.atlas.sea.swim and s.action()=='sea_dive','choose swimming instead')
	check(steer(W.L.CENTER) and not s.atlas.sea.swim and s.action()=='pearl_get','swim to island and walk inland')
	s.interact()
	check(s.cargo=='pearl' and steer(W.L.FAR) and S.can_swim(s),'collect island pearl and return to water')
	S.start(s)
	var shore:=s.p
	s.interact()
	check(s.atlas.sea.active and W.A.layer(s)=='sea' and W.A.area(s)==3,'dive from island')
	check(S.target(s)==1 and reach(1) and s.action()=='sea_inhale','follow sonar to first air column')
	s.interact()
	check(s.atlas.sea.air==S.MAX_AIR,'breathe at vent')
	check(reach(8) and s.action()=='sea_listen','swim to giant shell')
	s.interact()
	check(s.atlas.sea.shell and not s.atlas.sea.seen.has(5),'shell reveals passage without marking it visited')
	check(reach(3) and s.action()=='sea_inhale','traverse ridge')
	s.interact()
	check(reach(4) and s.action()=='sea_cut','descend to net')
	s.interact()
	check(s.atlas.sea.net=='cut' and s.cargo=='pearl','cut net without spending pearl')
	check(reach(5) and s.action()=='sea_cave','swim through current to arch')
	s.interact()
	check(s.deep and s.D.valid(s.p,s.den) and s.D.segment(s.p,S.MOUTH,s.den) and s.cargo=='pearl','dry cave arrival with pearl and clear path')
	check(s.action()!='sea_tunnel' and steer(S.MOUTH) and s.action()=='sea_tunnel','walk back to submerged entrance')
	s.interact()
	check(s.atlas.sea.active and not s.deep and S.valid(s.snapshot()) and s.action()!='sea_cave','return to trench without bounce')
	for j in 200:
		if not s.atlas.sea.active: break
		s.tick(.05,Vector2.ZERO,false,-1.0)
	check(s.atlas.sea.swim and s.p==shore and s.cargo=='pearl','surface anywhere with exact entry point and pearl')
	check(steer(Vector2(38.8,0)) and W.L.land(s.p,false) and not s.atlas.sea.swim and s.cargo=='pearl','return to mainland on foot')

func safety()->void:
	dive('crumb')
	var a:Dictionary=s.atlas.sea
	var sec:=s.seconds
	var before:=s.items.duplicate(true)
	s.chomp()
	check(s.item_index()==-1 and s.items==before and s.cargo=='crumb','no cross-layer pickup or bite')
	for i in 80: s.tick(.05,Vector2.LEFT,false,1)
	check(absf(s.seconds-sec-4.0)<.001,'one world clock during dives')
	check(s.p.x==0 and is_equal_approx(a.depth,S.floor_depth(s.p)-S.BOTTOM_GAP),'west edge and bottom clamp')
	s.p=S.POINTS[5]
	a.depth=2.0
	check(s.action()=='sea_sonar','no interactions through vertical separation')
	s.interact()
	check(s.sense,'sonar toggles')
	a.depth=S.level(5)
	a.air=15.0
	s.tick(.05)
	check(a.alarm and S.target(s) in S.AIR,'air warning redirects sonar')
	a.air=.01
	s.tick(.05)
	check(a.rescue and s.action()=='sea_leave','out of air starts rescue')
	var hp:=s.hp
	for i in 150:
		if a.swim: break
		s.tick(.05,Vector2.ZERO,false,1.0)
	check(a.swim and s.hp==hp and s.cargo=='crumb' and a.air==S.MAX_AIR,'rescue overrides dive input and preserves cargo')
	var place:=s.p
	s.resume_at(100)
	s.resume_at(500)
	check(a.swim and s.p==place and s.cargo=='crumb','offline swim remains at surface')
	s=W.new()
	s.inside=false
	s.p=W.L.DOCK
	s.interact()
	S.start(s)
	check(s.lake.riding and not s.atlas.sea.swim,'cannot leave ferry by stacking swimming')

func garden()->void:
	dive('seed')
	var a:Dictionary=s.atlas.sea
	check(reach(2) and s.action()=='sea_plant','alternate nursery route using seed')
	s.interact()
	check(a.garden=='seeded' and s.cargo=='' and a.net=='tied','one seed used without rescuing fish')
	s.tick(.1)
	check(is_equal_approx(a.age,.0018),'no double growth while diving')
	var know:=s.known.duplicate()
	var pos:=S.where(s)
	var air:float=a.air
	var trail:=a.trail.duplicate() as Dictionary
	s.resume_at(200)
	var other:=W.new()
	other.restore(s.snapshot())
	other.resume_at(280)
	other.resume_at(600)
	s.resume_at(600)
	check(a==other.atlas.sea,'split absence equivalent')
	check(a.air==air and S.where(s)==pos and s.known==know and a.trail==trail,'absence preserves depth and air with no discovery')
	check(a.garden=='ripe' and s.cargo=='' and s.action()=='sea_pick','offline coral ripens without payout')
	s.begin_play(600)
	s.interact()
	S.act(s,'sea_pick')
	check(s.cargo=='fungus' and a.garden=='bare' and s.action()!='sea_pick','one harvest only')
	check(reach(7) and s.action()=='sea_valve','reach wheel carrying fungus')
	var x:=s.p.x
	for j in 10: s.tick(.05)
	check(s.p.x>x,'eastward drift')
	s.interact()
	x=s.p.x
	for j in 18: s.tick(.05)
	check(a.breach and s.p.x<x,'reverse flow')
	check(reach(4) and s.action()=='sea_feed','offer harvested fungus')
	s.interact()
	check(a.net=='fed' and s.cargo=='' and s.action()!='sea_feed','feeding frees fry and spends fungus once')
	check(reach(2) and s.action()=='sea_plant','fry allow planting with empty jaws')
	s.interact()
	S.step(s,19,false)
	check(a.escaped==1 and a.garden=='ripe','fed fry and reversed current speed growth')
	s.interact()
	check(reach(5) and s.cargo=='fungus','carry second harvest to arch')
	s.interact()
	check(s.deep and steer(Vector2(15,10)) and steer(Vector2(-15,10)) and steer(s.D.SHAFT) and s.action()=='out_nest','walk cave bypass to nest shaft')
	s.interact()
	check(s.inside and not s.deep and s.cargo=='fungus','return sea harvest directly to colony')

func saves()->void:
	dive('seed')
	var store:=Store.new(606)
	store.base='user://reef_test_'+str(Time.get_ticks_usec())+'_'
	s.p=S.POINTS[6]
	s.atlas.sea.depth=S.level(6)
	s.tick(.05)
	check(store.commit(s),'write submerged save')
	var loaded:=W.new()
	loaded.restore(store.load_best())
	check(loaded.atlas.sea==s.atlas.sea and loaded.p==s.p and loaded.cargo=='seed','read submerged save at deep vent')
	for bad in [{'depth':NAN},{'depth':55.0},{'swim':true},{'air':99.0},{'shore':Vector2.ZERO},{'seen':{22:true}},{'net':'bogus'}]:
		var snap:=s.snapshot()
		snap.atlas.sea.merge(bad,true)
		check(not S.valid(snap),'reject malformed sea '+str(bad))
	s.atlas.sea.depth=99.0
	check(not store.commit(s) and store.load_best().cargo=='seed','invalid candidate does not replace usable revision')
	s=W.new()
	s.atlas.erase('sea')
	s.atlas.erase('hunter')
	s.atlas.wild.trust=1
	check(store.commit(s),'accept pre-sea schema 3')
	loaded.restore(store.load_best())
	check(loaded.atlas.sea==S.make() and loaded.atlas.wild.trust==1,'legacy state gets sea defaults without losing west')
	for suffix in ['0','1','0.tmp','1.tmp']:
		if FileAccess.file_exists(store.base+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(store.base+suffix))
	var translated:=true
	for row in Txt.TXT.values():
		if row.size()!=2 or row[0].is_empty() or row[1].is_empty(): translated=false
	check(translated,'both languages populated')

func reef_life()->void:
	dive('fungus')
	var a:Dictionary=s.atlas.sea
	s.p=S.POINTS[4]
	a.depth=S.level(4)
	s.interact()
	S.step(s,20,false)
	a.alarm=true
	a.air=9.0
	var initial:Vector3=a.scout
	S.step(s,1,true)
	check(not a.gift and a.air==9.0,'fed fish cannot sense across basin')
	s.p=S.POINTS[2]+Vector2(4,0)
	a.depth=S.level(2)
	S.step(s,1,false)
	check(not a.gift and a.air==9.0,'no offline bubble grant')
	S.step(s,.1,true)
	check(not a.gift and a.scout.distance_to(initial)>.1 and a.scout.distance_to(initial)<.7,'fry swims to diver instead of teleporting')
	for i in 12: S.step(s,.1,true)
	check(a.gift and a.air==33.0 and not a.alarm and s.known.has('sea_aid'),'bubble delivered by nearby fed fry')
	a.air=9.0
	a.alarm=true
	for i in 20: S.step(s,.1,true)
	check(a.air==9.0,'one gift per dive')
	a.seen[2]=true
	a.aim=2
	check(S.target(s) in S.AIR,'air emergency overrides selected destination')
	a.air=60.0
	check(S.target(s)==2,'manual aim returns when safe')
	s.p=S.POINTS[2]
	S.step(s,.1,true)
	check(a.aim==-1,'arrival clears manual aim')
	var rock:Vector4=S.formations()[0]
	s.p=Vector2(rock.x,rock.y)
	a.depth=1.9
	for i in 90: s.tick(.05,Vector2.ZERO,false,1)
	check(a.depth<=S.depth_limit(s.p)+.001 and a.depth<S.floor_depth(s.p)-2,'solid needle stops descent above sand')
	for i in 140:
		if not a.active: break
		s.tick(.05,Vector2.ZERO,false,-1)
	check(a.swim,'free ascent after meeting a spire')

func _initialize()->void:
	route()
	safety()
	garden()
	reef_life()
	saves()
	print('SEA FAILURES ',errors)
	quit(1 if errors else 0)
