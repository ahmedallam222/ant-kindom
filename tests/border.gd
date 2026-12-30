extends 'res://tests/provisions.gd'
# Two live journeys via the real movement and contextual input. No fixture positions on either path.
const E=preload('res://src/Envoy.gd')
func nest_crumb(s:W) -> Vector2:
	for it in s.items:
		if String(it.kind)=='crumb' and bool(it.inside) and int(it.get('zone',0))==0:
			return it.at
	return Vector2.ZERO

func from_nest(food:bool)->W:
	var s:=W.new()
	if food:
		check(walk(s,nest_crumb(s)) and s.action()=='pick_crumb','pick up a real crumb in the nest')
		s.interact()
	check(walk(s,W.EXIT),'reach nest exit')
	s.interact()
	check(walk(s,Vector2(15,14)) and walk(s,E.FOLD),'walk around the pool to the folded leaf')
	for i in 2400:
		if s.action().begins_with('ev_'): break
		s.tick(.05)
	return s
func advance(s:W,seconds:int)->void:
	for i in seconds*20: s.tick(.05)
func _initialize()->void:
	var s:=from_nest(false)
	check(s.action()=='ev_guide' and s.known.has('ev_fold'),'meet the independent messenger at her shelter')
	s.interact()
	advance(s,7)
	var e:Dictionary=s.atlas.council.envoy
	check(e.phase=='lead' and E.waiting(s,e),'messenger stops if the escort falls behind')
	var f:=Store.new(829)
	f.base='user://envoy_'+str(Time.get_ticks_usec())+'_'
	check(f.commit(s),'save paused escort')
	var copy:=W.new()
	copy.restore(f.load_best())
	check(copy.atlas.council.envoy==e,'same waiting point after reload')
	var known:=copy.known.duplicate()
	copy.resume_at(2000)
	copy.resume_at(2400)
	check(copy.known==known and copy.atlas.council.envoy.choice=='' and copy.atlas.council.envoy.phase!='lead','no remote treaty or escort credit')
	for i in 650:
		s.tick(.05,(E.location(e)-s.p).limit_length())
		if s.action()=='ev_ratify': break
	check(s.at(C.STONE,2.2) and s.action()=='ev_ratify','walk with her and reach the stone in person')
	check(e.choice=='','arrival needs the player to ratify')
	s.interact()
	check(e.choice=='accord' and s.atlas.council.terms in C.PEACE and f.commit(s),'ratify a witnessed truce and save immediately')
	var standing:int=s.atlas.council.standing
	s.restore(f.load_best())
	C.act(s,'ev_ratify')
	check(s.atlas.council.standing==standing and s.action()!='ev_ratify','no duplicated trust')
	var t:=from_nest(true)
	check(t.cargo=='crumb' and t.action()=='ev_fund','feeding is a different contextual action')
	t.interact()
	check(t.action()=='ev_accept' and t.cargo=='crumb','show the irreversible decision before consuming anything')
	check(f.commit(t),'save with confirmation visible')
	t.restore(f.load_best())
	check(t.action()=='ev_fund' and t.cargo=='crumb','restore cannot confirm the payment')
	t.interact()
	t.interact()
	var c:Dictionary=t.atlas.council
	e=c.envoy
	check(t.cargo=='' and e.choice=='cistern' and not e.full and f.commit(t),'one ration builds an empty rain catcher')
	check(t.action() not in ['ev_accept','ev_guide'],'funding permanently closes the other path')
	var redirected:=false
	var drawn:=false
	var paid:=false
	var trips:=0
	for i in 6000:
		if c.red.route=='leaf' and not redirected:
			redirected=true
			trips=c.ledger.red.trips
			check(e.full and c.red.leg=='out','rain alone stocks the alternate route')
			check(f.commit(t),'save mid detour')
			var loaded:=W.new()
			loaded.restore(f.load_best())
			check(loaded.atlas.council==c,'route, reserve and position survive reopening')
		if c.red.route=='leaf' and c.red.load==1 and not drawn:
			drawn=true
			check(not e.full and e.served==1 and t.at(E.FOLD,1.0),'a red carrier physically collects the only drop')
			check(not C.contested(c,'red'),'leaf visitors do not contest the aphid spring')
		if drawn and c.ledger.red.trips>trips:
			paid=true
			break
		t.tick(.05)
	check(redirected and drawn and paid and e.served==1 and c.red.route=='open','one delivery, then resume normal route')
	check(t.known.has('ev_drained'),'witness a depleted catcher on return')
	check(f.commit(t),'save completed rain route')
	var a:=W.new()
	var b:=W.new()
	a.restore(f.load_best())
	b.restore(f.load_best())
	known=a.known.duplicate()
	a.resume_at(4000)
	b.resume_at(4000)
	a.resume_at(14000)
	for now in [4050,4500,6800,10010,14000]: b.resume_at(now)
	check(a.atlas.council==b.atlas.council and a.known==known and a.atlas.council.envoy.served>1,'offline rain trips are partition invariant without new knowledge')
	var bad:=c.duplicate(true)
	bad.envoy.choice='accord'
	check(not C.valid(bad),'reject impossible water history')
	bad=c.duplicate(true)
	bad.red.route='leaf'
	bad.red.leg='draw'
	bad.envoy.full=false
	check(not C.valid(bad),'cannot reserve a dry cup')
	var q:=W.new()
	q.inside=false
	q.p=E.FOLD
	advance(q,18)
	check(q.action()=='ev_guide','second visitor can also start escort')
	q.interact()
	advance(q,42)
	check(q.atlas.council.envoy.phase!='lead' and q.atlas.council.envoy.choice=='','a deserted guide retreats without free credit')
	q.zone=2
	check(C.action(q)=='' and C.hint(q)=='','no border action in the house')
	var stress:=W.new()
	stress.inside=false
	var sc:Dictionary=stress.atlas.council
	var se:Dictionary=sc.envoy
	se.phase='back'
	se.choice='cistern'
	se.u=3.0
	stress.seconds=99.0
	E.catch_rain(stress,se,17.0)
	C.depart(sc,'red',false)
	check(se.full and sc.red.route=='open','the nest cannot use a route before the messenger returns')
	E.step(stress,sc,6.0,false)
	C.depart(sc,'red',false)
	check(se.phase=='done' and sc.red.route=='leaf','envoy reaches home and unlocks the next dispatch')
	sc.terms='split'
	sc.thirsty=true
	sc.ledger.red.store=C.STORE_MAX-1
	stress.p=C.pos(sc,'red')
	stress.cargo='sugar'
	check(C.action(stress)!='cv_relief','last storage slot reserved for water')
	sc.red.u=E.first()
	C.arrive(stress,sc,'red',false)
	var sap:int=sc.sap
	C.collect(sc,'red')
	E.catch_rain(stress,se,19.0)
	check(not se.full and sc.sap==sap and sc.red.load==1,'no second drop this rain, no debit at the spring')
	C.deliver(sc,'red')
	check(sc.ledger.red.store==C.STORE_MAX and C.valid(sc),'reserved drop reaches storage without overflow')
	var late:=W.new()
	late.inside=false
	late.p=E.FOLD
	advance(late,18)
	late.cargo='sugar'
	late.interact()
	advance(late,6)
	check(late.action()=='ev_fund' and late.cargo=='sugar','funding prompt expires without consuming sugar')
	late.interact()
	check(walk(late,E.FOLD+Vector2(0,3)) and late.atlas.council.envoy.arm==0.0,'walking away clears confirmation')
	print('Border failures: ',fails)
	quit(1 if fails else 0)
