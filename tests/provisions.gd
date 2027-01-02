extends SceneTree
const W=preload('res://src/World.gd')
const C=preload('res://src/Council.gd')
const Store=preload('res://src/Save.gd')
var fails:=0
func check(ok:bool,title:String)->void:
	if not ok: fails+=1
	print(('PASS' if ok else 'FAIL')+' | '+title)
func walk(s:W,q:Vector2)->bool:
	for i in 800:
		if s.at(q,.3):
			for j in 3: s.tick(.05)
			return true
		s.tick(.05,(q-s.p).limit_length())
	return false
## These suites measure a mechanic, not the pantry. The hunger clock is parked so a ration eaten
## mid-test cannot be mistaken for the mechanic moving stock; hunger has its own suite.
func parked() -> W:
	var s := W.new()
	s.no_eat = true
	s.no_thief = true
	return s

func _initialize()->void:
	var s:=parked()
	var crew:=s.workers.size()
	s.overcast=0
	s.stocks=1
	check(walk(s,W.EXIT),'walk from nest floor to the exit')
	s.interact()
	check(not s.inside and walk(s,C.BLACK_HOME) and s.action()=='cv_escort','reach the first actual convoy before departure')
	s.interact()
	var c:Dictionary=s.atlas.council
	var stayed:=true
	for i in 1600:
		var target:=C.pos(c,'black')
		if s.p.distance_to(target)>2.8: stayed=false
		s.tick(.05,(target-s.p).limit_length())
		if c.black.leg=='rest': break
	check(stayed and c.black.leg=='rest' and c.ledger.black.trips==1 and c.ledger.black.store==2,'follow to spring and back: one real delivery')
	check(s.stocks==1,'a caravan drop is not a second free ration')
	check(walk(s,W.HOME) and s.action()=='enter','walk from convoy to tunnel mouth')
	s.interact()
	check(s.inside and walk(s,W.STORE) and s.action()=='cv_supply','reach reserve in nest with empty jaws')
	s.interact()
	check(s.stocks==2 and c.ledger.black.store==1 and c.supplied==1,'one honeydew moved to pantry, one stays for convoy')
	var f:=Store.new(811)
	f.base='user://test_provisions_'+str(Time.get_ticks_usec())+'_'
	check(f.commit(s),'commit supply transaction')
	s.restore(f.load_best())
	c=s.atlas.council
	check(s.action()!='cv_supply' and c.supplied==1 and s.stocks==2,'reload cannot duplicate the transfer')
	check(walk(s,W.A.Nursery.QUEEN) and s.action()=='n_lay','reach queen on foot')
	s.interact()
	check(s.atlas.nursery.stage=='egg' and s.stocks==0,'the caravan ration pays for an egg')
	# Feeding is this test's own subject, not hunger: an empty pantry now takes the brood (see
	# tests/famine_brood.gd), and leaving it empty here made a nursery question fail for a famine
	# reason.
	s.stocks = 6
	for i in 2420: s.tick(.05)
	check(s.workers.size()==crew+1 and s.atlas.nursery.born==1,'the new worker joins after the entire nursery cycle')
	var a:=parked()
	a.inside=false
	a.p=C.RED_HOME
	a.cargo='fungus'
	a.interact()
	var d:Dictionary=a.atlas.council
	check(d.terms=='split' and d.ledger.red.store==4 and a.cargo=='','gift reaches the other colony and opens talks')
	a.cargo='crumb'
	check(a.action()!='cv_relief','no repeated gift on the same visit')
	d.ledger.red.trips=1
	d.ledger.red.store=1
	check(a.action()=='cv_relief','red convoy accepts relief on a later trip when short')
	a.interact()
	check(C.stance(d)=='ally' and d.ledger.red.store==2 and a.cargo=='','relief earns alliance and physically feeds the red colony')
	a.p=C.NORTH
	a.interact()
	check(a.action()=='cv_seize_confirm' and a.cargo=='' and d.terms=='split','raiding is a deliberate two-step decision')
	a.p=C.BLACK_HOME
	a.tick(.05)
	a.p=C.NORTH
	check(a.action()=='cv_seize','leaving cancels confirmation')
	a.interact()
	a.interact()
	check(d.terms=='feud' and d.sap==4 and a.cargo=='crumb' and C.stance(d)=='rival','one stolen unit turns allies to rivals')
	check(f.commit(a),'save breach before restitution')
	a.restore(f.load_best())
	d=a.atlas.council
	a.p=C.STONE
	a.interact()
	check(d.terms=='mended' and a.cargo=='' and d.ledger.red.store==3,'restitution costs the stolen cargo after reload')
	var old_mark:String=d.observed
	a.p=W.HOME
	d.terms='feud'
	d.tension=85.0
	a.tick(.05)
	check(d.observed==old_mark and d.observed=='mended','journal cannot learn distant feud')
	a.p=C.STONE
	a.tick(.05)
	check(d.observed=='feud','local observation updates stone memory')
	for field in ['supplied','gift_trip','observed','arm']:
		var bad:=d.duplicate(true)
		bad[field]=-70
		check(not C.valid(bad),'reject damaged '+field)
	print('Supply failures: ',fails)
	quit(1 if fails else 0)
