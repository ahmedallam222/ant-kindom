extends SceneTree
## What the depth chain is for. Carrying one load home is what starts the supply route: before that
## delivery the nest gets nothing from below, after it a worker runs the root on its own and the
## stores climb without the player. Without this the eight-step chain paid exactly one ration.
const W=preload('res://src/World.gd')
const D=preload('res://src/Depths.gd')
var bad:=0
func ok(c:bool,m:String) -> void:
	print(('PASS | ' if c else 'FAIL | ')+m)
	if not c: bad+=1
func walk(s,to:Vector2,limit:int=3000) -> void:
	for i in limit:
		if (to-s.p).length()<0.35: return
		s.tick(1.0/60.0,(to-s.p).normalized())
func _initialize() -> void:
	var s=W.new()
	s.p=W.NEST_SPAWN
	for k in ['od_done','od_queen_done']: s.known.append(k)
	s.p=D.NEST
	s.interact()
	ok(s.deep,'the walk starts below')
	s.den.fixed=true; s.den.opened=true; s.den.nursery=true; s.den.nurse_spoke=true; s.den.vent='open'
	var st0:=int(s.stocks)
	for i in 600: s.tick(1.0/60.0,Vector2.ZERO)
	ok(int(s.den.delivered)==0 and String(s.den.trip)=='idle','a mended knot alone starts no supply run (delivered=%d trip=%s)' % [int(s.den.delivered),str(s.den.trip)])
	s.p=D.FARM
	ok(s.action()=='gather','the farm offers a load (action=%s)' % s.action())
	s.interact()
	ok(s.cargo!='','the farm gives a load (%s)' % s.cargo)
	s.p=D.SHAFT
	s.interact()
	ok(s.inside and not s.deep,'the load comes back up into the nest')
	walk(s,W.STORE)
	ok(s.action()=='deliver','the pantry takes it (action=%s)' % s.action())
	s.interact()
	ok(int(s.stocks)==st0+1,'one load is worth one ration (%d -> %d)' % [st0,int(s.stocks)])
	ok(int(s.den.delivered)==1,'the delivery is recorded as proof (%d)' % int(s.den.delivered))
	for i in 600: s.tick(1.0/60.0,Vector2.ZERO)
	ok(String(s.den.trip)!='idle','after the proof a supplier runs the root (trip=%s)' % str(s.den.trip))
	var st1:=int(s.stocks)
	for i in 4800: s.tick(1.0/60.0,Vector2.ZERO)
	ok(int(s.stocks)>st1,'the route keeps paying without the player (%d -> %d in 80 s)' % [st1,int(s.stocks)])
	print('depth_supply: %d failed' % bad)
	quit(1 if bad>0 else 0)
