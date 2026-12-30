extends SceneTree
## The depth chain end to end, on foot: descend, ask the nurse, open the gate, read the record, mend
## the knot, open the vent, gather at the farm, carry the load back up. Every step has to be reachable
## and every step has to move the goal line, because the line is the only thing telling the player
## what the chain is.
const W=preload('res://src/World.gd')
const D=preload('res://src/Depths.gd')
var bad:=0
var ui
func ok(c:bool,m:String) -> void:
	print(('PASS | ' if c else 'FAIL | ')+m)
	if not c: bad+=1
func line() -> String: return ui.guidance_key()
func walk(s,to:Vector2,limit:int=2400) -> bool:
	for i in limit:
		var d:Vector2=to-s.p
		if d.length()<0.35: return true
		s.tick(1.0/60.0,d.normalized())
	return false
func act(s,at:Vector2,limit:int=2400) -> String:
	walk(s,at,limit)
	var a:String=s.action()
	if a!='': s.interact()
	return a
func _initialize() -> void:
	var s=W.new()
	var Hud: GDScript = load('res://src/Hud.gd')
	ui = Hud.new()
	root.add_child(ui)
	ui.start(s)
	ui.mode='play'
	s.p=W.NEST_SPAWN
	for k in ['od_done','od_queen_done']: s.known.append(k)
	ok(line()=='od_descend','the nest asks for the way down before anything else (%s)' % line())
	s.p=D.NEST
	s.interact()
	ok(s.deep,'1 the nest floor leads below (%s)' % str(s.p))
	ok(line()=='dp_nurse','1 the line names the nurse below (%s)' % line())
	# The nurse walks her route, so walking at where she was can land on her home shell instead. The
	# shell verb goes away once it is read, which is what makes her askable at her own spot.
	var a:=act(s,s.den.nurse)
	if a=='read_shell':
		print('   her home spot answers read_shell first; reading it and asking again')
		a=act(s,s.den.nurse)
	ok(s.den.nurse_spoke,'2 the nurse can be asked (action=%s spoke=%s)' % [a,str(s.den.nurse_spoke)])
	ok(line()=='dp_gate','2 the line moves to the gate (%s)' % line())
	var tries:=0
	while not s.den.opened and tries<12:
		tries+=1
		act(s,D.GATE,3000)
		for i in 120: s.tick(1.0/60.0,Vector2.ZERO)
	ok(s.den.opened,'3 the amber gate opens after %d tries' % tries)
	ok(line()=='dp_archive','3 the line moves to the record (%s)' % line())
	a=act(s,D.ARCHIVE)
	ok(s.den.nursery,'4 the archive can be inspected (action=%s nursery=%s)' % [a,str(s.den.nursery)])
	ok(line()=='dp_mend','4 the line moves to the knot (%s)' % line())
	a=act(s,D.KNOT)
	ok(s.den.fixed,'5 the knot can be mended (action=%s fixed=%s)' % [a,str(s.den.fixed)])
	ok(line()=='dp_vent','5 the line moves to the vent (%s)' % line())
	a=act(s,D.VENT)
	ok(String(s.den.vent)=='open','6 the vent opens (action=%s vent=%s)' % [a,str(s.den.vent)])
	ok(line()=='dp_farm','6 the line moves to the farm (%s)' % line())
	a=act(s,D.FARM)
	ok(s.cargo!='','7 the farm gives a load (action=%s cargo=%s)' % [a,str(s.cargo)])
	ok(line()=='dp_out','7 with a load the line points at the way up (%s)' % line())
	a=act(s,D.SHAFT)
	ok(not s.deep,'8 the shaft carries the load back up (action=%s deep=%s)' % [a,str(s.deep)])
	ok(line()!='od_descend' and line()!='dp_out','8 above ground the depth line is done (%s)' % line())
	print('depths_chain: %d failed' % bad)
	quit(1 if bad>0 else 0)
