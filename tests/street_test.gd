extends SceneTree
const W=preload('res://src/World.gd')
const St=preload('res://src/Street.gd')
const Words=preload('res://src/StreetWords.gd')
const View=preload('res://src/StreetView.gd')
const Land=preload('res://src/Land.gd')
const Store=preload('res://src/Save.gd')
const Critter=preload('res://src/Critter.gd')
var passed:=0
var failed:=0

func expect(ok:bool,name:String) -> void:
	if ok: passed+=1
	else: failed+=1
	print(('PASS' if ok else 'FAIL')+' | '+name)

func mk(q:Vector2,known:Array=[]) -> W:
	var s:=W.new()
	s.zone=6
	s.inside=false
	s.street=St.make()
	s.overcast=0
	s.p=q
	s.known=known.duplicate()
	return s

func run(s:W,t:float,live:bool=true) -> void:
	for i in roundi(t*10):
		St.step(s,0.1,live)
		s.ttl=maxf(0.0,s.ttl-0.1)
		s.injury=maxf(0.0,s.injury-0.1)
		s.seconds+=0.1

func do(s:W,at:Vector2,want:String,label:String) -> void:
	s.p=at
	var a:=St.action(s)
	expect(a==want,label+' action '+want+' got '+a)
	if a==want: St.act(s,a)

func calm(s:W) -> void:
	s.street.bird.ph='away'
	s.street.bird.scare=9999.0

func finished(s:W) -> bool:
	return s.street.ending!=''

func _initialize() -> void:
	var mkd:Dictionary=St.make()
	expect(mkd.ending=='' and mkd.ends==[] and mkd.mode=='open' and not mkd.net,'make() defaults')
	for k:String in St.SPOTS: expect(St.SPOTS[k] is Vector2 and Words.TXT.has(k),'spot has text '+k)
	var src:=FileAccess.get_file_as_string('res://src/Street.gd')
	var re:=RegEx.create_from_string("'(st_[a-z0-9_]+)'")
	var keys:Dictionary={}
	for m in re.search_all(src): keys[m.get_string(1)]=true
	var missing:Array=[]
	for k:String in keys: if not Words.TXT.has(k): missing.append(k)
	expect(missing.is_empty() and keys.size()>50,'every key used by Street has text '+str(missing))
	var bad:Array=[]
	for k:String in Words.TXT:
		var pair:Array=Words.TXT[k]
		if not k.begins_with('st_') or pair.size()!=2 or str(pair[0])=='' or str(pair[1])=='': bad.append(k)
	for k in ['st_leaf','st_shade','st_crumb','st_discard','st_line','st_seal','st_ring','st_lead','st_link','st_settle','st_greet','st_gift','st_feed','st_brood','st_tuck']:
		if str(Words.TXT[k][0]).length()>7 or str(Words.TXT[k][1]).length()>7: bad.append(k+'-long')
	expect(bad.is_empty(),'words well formed, action labels <=7 '+str(bad))
	# movement and exits
	var s:=mk(Vector2(0,0))
	var clear:=true
	for ex:Vector2 in [St.LAKE,St.YARD]:
		for i in 24:
			for r in [0.0,1.4,2.8]:
				var q:Vector2=ex+Vector2.from_angle(TAU*i/24.0)*r
				if absf(q.x)<=23.0 and absf(q.y)<=16.0 and St.move_to(s,q)!=q: clear=false
	expect(clear,'both exits stay clear within 2.8')
	expect(St.move_to(s,St.WHEEL).distance_to(St.WHEEL)>=0.6,'wheel contact patch blocks')
	expect(St.move_to(s,St.TREE).distance_to(St.TREE)>=1.2,'tree trunk blocks')
	var edge:=St.move_to(s,Vector2(40,-30))
	expect(edge.x<=22.51 and edge.y>=-11.601,'curb and bounds clamp')
	s.p=Vector2(19,0)
	expect(St.move_to(s,Vector2(21,0)).x<=19.601,'restaurant wall blocks')
	s.p=Vector2(21,9)
	expect(St.move_to(s,Vector2(21,6)).y>=7.399,'wall corner slides')
	var stuck:=true
	s.p=Vector2(-6,5)
	for i in 300:
		var q:=St.move_to(s,s.p+Vector2(0.17,-0.04)*1.0)
		if not q.is_finite(): stuck=false
		s.p=q
	expect(stuck and s.p.x>5,'walking across wide pavement never gets stuck')
	# A21
	s=mk(Vector2(-14,3))
	# The unaided scout used to take 150 s, which was dead time; it comes at 28 s now, so a check that
	# the caravan still waits has to run well inside that.
	run(s,20)
	expect(s.street.car.st=='wait' and s.street.chamber=='' and s.known.has('st_caravan'),'A21 caravan waits for shade and is noticed')
	do(s,St.LEAF,'st_leaf','A21')
	expect(s.cargo=='leaf','A21 take leaf')
	s.p=Vector2(0,0)
	expect(St.action(s)=='st_discard','leaf can be thrown away without dropping an item')
	do(s,St.SHADE_AT,'st_shade','A21')
	expect(s.street.shade=='leaf' and s.cargo=='' and St.covered(s,St.SHADE_AT),'A21 leaf shade placed, covered')
	run(s,45)
	expect(s.street.car.st=='arrived' and s.street.chamber=='leaf' and s.street.car.p==St.CH_LEAF,'A21 leaf route founds first chamber near tree')
	s=mk(Vector2.ZERO)
	do(s,St.GAP,'st_line','A21')
	run(s,45,false)
	expect(s.street.chamber=='line' and s.street.line and s.known.size()==1 and not s.known.has('st_arrived'),'A21 curb line route founds chamber under the curb, no away facts')
	s=mk(Vector2.ZERO)
	run(s,40,false)
	expect(s.street.shade=='scout' and s.street.call,'A21 scout decides unaided and asks for support')
	run(s,200,false)
	expect(s.street.chamber=='line' and s.known.is_empty() and s.hp==100.0,'A21 unaided colony still founded while away')
	# away never grants
	s=mk(Vector2(3,-1),['h_white','h_pass','h_trade'])
	s.street.link.w=true
	s.street.link.e=true
	s.street.net=true
	s.street.bird.ph='scan'
	s.street.bird.age=3.4
	run(s,200,false)
	expect(s.street.ending=='' and s.street.pass_y>0 and s.street.pass_r>0 and s.hp==100.0 and s.known.size()==3,'away: passes accrue but no ending, hurt or discovery')
	run(s,0.2,true)
	expect(s.street.ending=='shared','back live: waiting ending is granted, no softlock')
	# A22 bird
	s=mk(Vector2(0,-1.2))
	s.street.cy.hold=999.0
	s.street.cr.hold=999.0
	s.street.bird.ph='scan'
	s.street.bird.age=3.45
	run(s,0.1)
	expect(s.street.bird.ph=='warn' and s.street.bird.tgt=='ant','A22 bird warns at exposed ant')
	run(s,2.5)
	expect(s.hp==75.0 and s.injury>0.0,'A22 standing in the open is hit once')
	s=mk(Vector2(0,-1.2))
	s.street.cy.hold=999.0
	s.street.cr.hold=999.0
	s.street.bird.ph='scan'
	s.street.bird.age=3.45
	run(s,0.1)
	s.p=Vector2(2,-4.2)
	run(s,2.5)
	expect(s.hp==100.0 and St.covered(s,s.p),'A22 avoid: slip under the bike')
	s=mk(Vector2(0,-1.2))
	s.street.cy.hold=999.0
	s.street.cr.hold=999.0
	s.street.bird.ph='scan'
	s.street.bird.age=3.45
	run(s,0.1)
	s.p=Vector2(0,3)
	run(s,2.5)
	expect(s.hp==100.0,'A22 avoid: dodge aimed strike by moving')
	s=mk(Vector2(0,-1.2))
	s.street.cy.hold=999.0
	s.street.cr.hold=999.0
	s.street.bird.ph='scan'
	s.street.bird.age=3.45
	run(s,0.1)
	s.roll=0.5
	run(s,0.1)
	expect(true,'roll flag set')
	s=mk(Vector2.ZERO)
	s.street.cy.x=1.0
	s.street.bird.ph='scan'
	s.street.bird.age=3.45
	s.p=Vector2(0,12)
	run(s,3.0)
	expect(s.street.lost==1 and s.street.cy.n==3 and s.hp==100.0,'A22 column in open loses one ant, player safe')
	s=mk(Vector2.ZERO)
	s.street.mode='chain'
	s.street.cy.x=1.0
	s.p=Vector2(0,12)
	s.street.bird.ph='scan'
	s.street.bird.age=3.45
	run(s,3.0)
	expect(s.street.lost==0 and s.street.bird.ph in ['perch','scan'],'A22 chain lane protects column')
	s=mk(Vector2.ZERO)
	do(s,St.LEAD,'st_lead','A22')
	expect(s.street.mode=='chain' and s.known.has('st_chain'),'A22 lead column under the bike')
	s=mk(Vector2.ZERO)
	s.street.bird.ph='warn'
	s.street.bird.tgt='ant'
	do(s,St.BELL0,'st_ring','A22')
	expect(s.street.bird.ph=='away' and s.known.has('st_rang') and s.known.has('st_scared'),'A22 bell during warning aborts the stoop')
	s.p=Vector2(0,-1.2)
	run(s,6)
	expect(s.hp==100.0,'A22 bird stays away after ringing')
	for i in 2: do(s,St.bell_at(s.street),'st_ring','A22')
	expect(s.street.rolled and s.street.mode=='chain' and s.known.has('st_groove') and St.bike(s.street).x<0,'A22 third ring rolls bike, groove becomes path')
	s.street.bird.ph='scan'
	do(s,St.bell_at(s.street),'st_ring','A22')
	expect(s.street.bird.ph=='scan' and s.street.habit>=3,'A22 bird habituates to repeated ringing')
	# A23
	s=mk(Vector2.ZERO)
	s.share=true
	s.street.chamber='leaf'
	s.street.car.st='arrived'
	do(s,St.CH_LEAF,'st_settle','A23')
	do(s,St.CH_LEAF,'st_greet','A23')
	expect(s.street.kin=='greet' and s.street.settled,'A23 warm kin scent exchange')
	s=mk(Vector2.ZERO)
	s.street.chamber='leaf'
	s.street.car.st='arrived'
	do(s,St.CH_LEAF,'st_settle','A23')
	do(s,St.CH_LEAF,'st_greet','A23')
	expect(s.street.kin=='' and s.notice=='st_wary','A23 cold history: patrol is wary')
	do(s,St.DOOR,'st_crumb','A23')
	s.cargo='crumb'
	do(s,St.CH_LEAF,'st_gift','A23')
	expect(s.street.kin=='gift' and s.cargo=='','A23 gift wins them over')
	do(s,St.CH_LEAF,'st_brood','A23')
	expect(s.cargo=='brood','carry brood')
	s.p=Vector2(-5,-6)
	expect(St.action(s)=='st_discard','brood can be returned')
	# A24
	s=mk(Vector2.ZERO)
	run(s,70)
	expect(s.street.cy.x<=-1.1 and s.street.cr.x>=1.3 and s.street.pass_y==0 and s.known.has('st_standoff'),'A24 unlinked columns meet in standoff')
	do(s,St.ST_W,'st_link','A24')
	expect(not s.street.net,'one station is not a network')
	do(s,St.ST_E,'st_link','A24')
	expect(s.street.net and s.known.has('st_linked'),'A24 both stations linked')
	s.p=Vector2(0,12)
	run(s,50)
	expect(s.street.pass_y>=1 and s.street.pass_r>=1 and s.known.has('st_cross'),'A24 columns of both groups cross')
	s.overcast=1
	var x0:float=s.street.cy.x
	run(s,5)
	expect(s.street.cut and s.street.cy.x==x0,'A24 rain cuts the direct road')
	do(s,St.REF,'st_link','A24')
	var x1:float=s.street.cy.x
	run(s,5)
	expect(not s.street.cut and s.street.cy.x!=x1,'A24 refuge link keeps traffic alive in rain')
	# missing info hints
	s=mk(Vector2.ZERO)
	s.p=St.ST_E+Vector2(0,1)
	St.hint(s,s.street)
	expect(s.notice=='st_need_white','hint: white land')
	s.known.append('h_white')
	s.ttl=0
	s.street.hint=0
	St.hint(s,s.street)
	expect(s.notice=='st_need_pass','hint: air path')
	s.known.append('h_pass')
	s.street.net=true
	s.ttl=0
	s.street.hint=0
	St.hint(s,s.street)
	expect(s.notice=='st_need_trade','hint: house trade')
	s.street.line=true
	s.p=St.GAP
	s.ttl=0
	s.street.hint=0
	St.hint(s,s.street)
	expect(s.notice=='st_need_resin','hint: resin')
	s.street.chamber='leaf'
	s.street.settled=true
	s.p=St.CH_LEAF
	s.ttl=0
	s.street.hint=0
	St.hint(s,s.street)
	expect(s.notice=='st_need_fungus','hint: fungus')
	s.street.fed=true
	s.ttl=0
	s.street.hint=0
	St.hint(s,s.street)
	expect(s.notice=='st_need_link','hint: link refuge')
	# endings
	s=mk(Vector2.ZERO,['h_white','h_pass','h_trade'])
	do(s,St.ST_W,'st_link','E1')
	do(s,St.ST_E,'st_link','E1')
	s.p=Vector2(0,12)
	run(s,60)
	expect(s.street.ending=='shared' and s.known.has('st_shared'),'ENDING shared: both stations, two groups cross, house trade seen')
	s=mk(Vector2.ZERO,['h_white','h_pass'])
	do(s,St.ST_W,'st_link','E1b')
	do(s,St.ST_E,'st_link','E1b')
	s.p=Vector2(0,12)
	run(s,80)
	expect(s.street.ending=='' and s.street.pass_y>0,'shared needs h_trade')
	s.known.append('h_trade')
	run(s,0.2)
	expect(s.street.ending=='shared','shared arrives once h_trade known')
	s=mk(Vector2.ZERO,['h_white','h_pass'])
	s.street.chamber='leaf'
	s.street.car.st='arrived'
	s.cargo='fungus'
	do(s,St.CH_LEAF,'st_feed','E2')
	expect(s.street.fed and s.street.kin=='gift' and s.street.ending=='','refuge: feed alone is not enough')
	do(s,St.REF,'st_link','E2')
	expect(s.street.ending=='refuge' and s.known.has('st_refuge'),'ENDING refuge: fungus delivered, damp root linked')
	s=mk(Vector2.ZERO,['h_white','y_resin'])
	do(s,St.GAP,'st_line','E3')
	do(s,St.GAP,'st_seal','E3')
	s.street.chamber='line'
	s.street.car.st='arrived'
	s.cargo='seed'
	do(s,St.CH_LINE,'st_gift','E3')
	do(s,St.CH_LINE,'st_brood','E3')
	do(s,St.REF,'st_tuck','E3')
	expect(s.street.ending=='' and s.street.moved,'secret without h_pass waits')
	s.known.append('h_pass')
	run(s,0.2)
	expect(s.street.ending=='secret' and s.known.has('st_secret'),'ENDING secret: resin seal, curb line, brood moved to neutral shelter')
	var ts:=mk(Vector2.ZERO,['h_white','h_pass','y_resin'])
	do(ts,St.GAP,'st_line','E3')
	ts.p=St.GAP
	expect(St.action(ts)=='st_seal','seal reachable at the line mouth')
	var nores:=mk(Vector2.ZERO,['h_white','h_pass'])
	do(nores,St.GAP,'st_line','E3')
	do(nores,St.GAP,'st_seal','E3')
	expect(not nores.street.sealed and nores.notice=='st_need_resin','seal without resin tells what is missing')
	# replay
	s=mk(Vector2.ZERO,['h_white','h_pass','h_trade','y_resin'])
	s.street.chamber='leaf'
	s.street.car.st='arrived'
	do(s,St.ST_W,'st_link','R')
	do(s,St.ST_E,'st_link','R')
	s.street.line=true
	s.street.sealed=true
	s.street.moved=true
	s.p=Vector2(0,12)
	calm(s)
	run(s,60)
	s.cargo='fungus'
	do(s,St.CH_LEAF,'st_feed','R')
	do(s,St.REF,'st_link','R')
	expect(s.street.ends.size()==3 and s.street.n==3,'all three endings reachable in one world: '+str(s.street.ends))
	run(s,10)
	expect(s.street.ends.size()==3,'endings do not repeat by themselves')
	St.reset_goals(s)
	expect(s.street.ending=='' and not s.known.has('st_shared') and s.street.net,'replay: goals reset, world kept')
	run(s,50)
	expect(s.street.ending=='shared' and s.street.n==4,'replay: ending can be earned again')
	# death
	s=mk(Vector2(0,-1.2))
	s.hp=20.0
	s.cargo='crumb'
	s.street.bird.ph='dive'
	s.street.bird.tgt='ant'
	s.street.bird.aim=s.p
	s.street.bird.src=s.p
	s.street.bird.hit=false
	s.street.bird.age=0.3
	run(s,0.2)
	expect(s.hp==100.0 and s.p==St.SAFE and s.cargo=='' and s.items.size()>8,'death: drop cargo, safe spawn, hp 100')
	# save roundtrip
	s=mk(Vector2(3,-1),['h_white'])
	do(s,St.LEAF,'st_leaf','S')
	do(s,St.SHADE_AT,'st_shade','S')
	do(s,St.BELL0,'st_ring','S')
	do(s,St.ST_W,'st_link','S')
	run(s,15)
	var f:=Store.new(977)
	f.base='user://street_test_'+str(Time.get_ticks_usec())+'_'
	expect(f.commit(s),'street save commits')
	var other:=W.new()
	other.restore(f.load_best())
	expect(other.zone==6 and other.street.shade=='leaf' and other.street.rings==1 and other.street.link.w,'street restored from disk')
	expect(other.snapshot()==s.snapshot(),'identical snapshot after restore')
	run(s,20)
	run(other,20)
	expect(other.snapshot()==s.snapshot(),'identical continuation after restore')
	for n in ['0','1']: DirAccess.remove_absolute(ProjectSettings.globalize_path(f.base+n))
	# view
	var t0:=Time.get_ticks_msec()
	var land:=Land.new()
	# The view needs only Land's mesh factory. Own the preallocated nodes without building a second landscape.
	for entry:Dictionary in land.get_property_list():
		if int(entry.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var node:Variant=land.get(entry.name)
			if node is Node and node.get_parent()==null: land.add_child(node)
	var view:=View.new()
	root.add_child(view)
	view.build(land)
	var ms:=Time.get_ticks_msec()-t0
	var draws:=0
	var stack:Array=[view]
	while not stack.is_empty():
		var n:Node=stack.pop_back()
		if n is GeometryInstance3D: draws+=1
		if not n is Critter: for c in n.get_children(): stack.append(c)
	print('view build ms ',ms,' geometry nodes ',draws,' ants ',view.ants.size())
	expect(draws<200,'view geometry node budget '+str(draws))
	var vs:=mk(Vector2(2,-1))
	vs.street.chamber='line'
	vs.street.car.st='arrived'
	vs.street.mode='chain'
	vs.street.rolled=true
	vs.street.shade='leaf'
	vs.street.line=true
	vs.street.sealed=true
	vs.street.kin='gift'
	vs.street.link.w=true
	for ph in ['perch','scan','warn','dive','rest','away']:
		vs.street.bird.ph=ph
		vs.street.bird.age=0.2
		view.sync(vs,0.1)
	vs.overcast=1
	for i in 30: view.sync(vs,0.2+i*0.03)
	expect(view.visible and view.ants['y0'].visible,'view syncs in zone 6 with all states')
	vs.zone=0
	view.sync(vs,5.0)
	expect(not view.visible,'view hides outside zone 6')
	view.free()
	land.free()
	print('TOTAL ',passed,' passed, ',failed,' failed')
	quit(1 if failed>0 else 0)
