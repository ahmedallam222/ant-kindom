extends 'res://tests/provisions.gd'
# No teleports, forced diplomacy, weather, cash, or convoy states on the main journey.
func meet(s:W,reason:String)->bool:
	var c:Dictionary=s.atlas.council
	for i in 12000:
		if s.action()==reason: return true
		var step:Vector2=C.pos(c,'red')-s.p
		s.tick(.05,step.limit_length() if step.length()>1.0 else Vector2.ZERO)
	print('MISSED ',reason,' at ',s.p,' action ',s.action(),' cargo ',s.cargo,' state ',c)
	return false

func _initialize()->void:
	var s:=W.new()
	check(walk(s,W.EXIT),'leave the nursery')
	s.interact()
	check(walk(s,Vector2(15,14)) and walk(s,W.COOKIE) and s.action()=='split','skirt the pool to reach the biscuit')
	s.interact()
	var count:=s.taken
	s.interact()
	check(s.taken==count+1 and s.share and s.cargo=='crumb','share the biscuit, then carry a real piece')
	check(meet(s,'cv_offer'),'catch up to the moving envoy with the first gift')
	s.interact()
	check(walk(s,W.COOKIE) and s.action()=='take_cookie','return for another piece')
	count=s.taken
	s.interact()
	check(s.taken==count+1 and s.cargo=='crumb','second pickup spends exactly one piece before the red biscuit carriers continue')
	check(meet(s,'cv_relief'),'a shortage develops under the truce without editing the ledgers')
	var c:Dictionary=s.atlas.council
	var pre:int=c.ledger.red.store
	print("before: ",pre," taken=",s.taken," standing=",c.standing," cargo=",s.cargo)
	s.interact()
	print("after: ",c.ledger.red.store," taken=",s.taken," standing=",c.standing," cargo=",s.cargo)
	check(C.stance(c)=='ally' and c.ledger.red.store==pre+1 and s.cargo=='','two biscuit pieces earn a genuine alliance')
	print('ALLIANCE seconds=',s.seconds,' trips=',c.ledger.red.trips,' dry=',c.ledger.red.dry,' stock=',c.ledger.red.store)
	check(walk(s,C.NORTH),'walk to the hidden north bank')
	for i in 1400:
		if s.action()=='cv_seize': break
		s.tick(.05)
	check(s.action()=='cv_seize','a renewed drop opens the breach choice')
	s.interact()
	var f:=Store.new(819)
	f.base='user://truce_'+str(Time.get_ticks_usec())+'_'
	check(f.commit(s),'pause immediately after first tap')
	s.restore(f.load_best())
	c=s.atlas.council
	check(c.arm==0.0 and s.cargo=='' and C.stance(c)=='ally','a save never carries over raid confirmation')
	s.interact()
	for i in 62: s.tick(.05)
	check(c.arm==0.0 and s.cargo=='' and C.stance(c)=='ally','raid times out harmlessly')
	for i in 1400:
		if s.action()=='cv_seize': break
		s.tick(.05)
	var sap:int=c.sap
	s.interact()
	s.interact()
	check(c.sap==sap-1 and c.terms=='feud' and s.cargo=='crumb','breach takes exactly one drop')
	check(walk(s,C.STONE) and s.action()=='cv_mend','walk from the north lip to the stone')
	s.interact()
	check(c.terms=='mended' and C.stance(c)!='ally' and s.cargo=='' and f.commit(s),'restitution restores peace, not loyalty')
	var pantry:=W.new()
	pantry.p=W.STORE
	pantry.cargo='sugar'
	pantry.atlas.council.ledger.black.store=2
	pantry.atlas.council.ledger.black.trips=1
	check(pantry.action()=='deliver','carried food still takes priority over withdrawing dew')
	pantry.interact()
	var before:=pantry.stocks
	C.act(pantry,'cv_supply')
	C.act(pantry,'cv_supply')
	check(pantry.stocks==before+1 and pantry.atlas.council.ledger.black.store==1,'stale double action cannot spend the reserve')
	var bad:=c.duplicate(true)
	bad.gift_trip=C.rounds(c)+1
	check(not C.valid(bad),'refuse credit for future relief')
	bad=c.duplicate(true)
	bad.supplied=c.ledger.black.trips+1
	check(not C.valid(bad),'refuse more transfers than actual deliveries')
	print('Diplomatic journey failures: ',fails)
	quit(1 if fails else 0)
