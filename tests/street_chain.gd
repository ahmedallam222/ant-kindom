extends SceneTree
## The street chain on foot: lead the caravan until its chamber forms, link the two posts and the
## refuge, carry fungus to the post and feed it, then link the root. This is the road to the three
## endings, and it only runs if every step is actually reachable.
const W=preload('res://src/World.gd')
const St=preload('res://src/Street.gd')
var bad:=0
func ok(c:bool,m:String) -> void:
	print(('PASS | ' if c else 'FAIL | ')+m)
	if not c: bad+=1
func walk(s,to:Vector2,limit:int=4000) -> bool:
	for i in limit:
		if (to-s.p).length()<1.0: return true
		s.tick(1.0/60.0,(to-s.p).normalized())
	return false
var ui
func _initialize() -> void:
	var s=W.new()
	var Hud: GDScript = load('res://src/Hud.gd')
	ui = Hud.new()
	root.add_child(ui)
	ui.start(s)
	ui.mode='play'
	s.inside=false
	s.zone=6
	for k in ['od_done','od_queen_done','d_shaft','h_white','h_pass','h_trade']: s.known.append(k)
	s.atlas.ack=3
	s.p=St.LEAD
	ok(s.action()=='st_lead','the caravan can be led from its lead spot (action=%s)' % s.action())
	s.interact()
	ok(String(s.street.mode)=='chain','leading it starts the march (%s)' % str(s.street.mode))
	# While the caravan is still waiting the line stays on the posts, which are real work; it becomes
	# the escort line once the caravan actually marches.
	for i in 1900:
		s.p=Vector2(float(s.street.car.p.x),float(s.street.car.p.y))
		s.tick(1.0/60.0,Vector2.ZERO)
	ok(ui.guidance_key()=='st_escort','near the marching caravan the line says to escort it (%s)' % ui.guidance_key())
	ok(ui.objective_pos()==Vector2(float(s.street.car.p.x),float(s.street.car.p.y)),'and the arrow points at the caravan (%s)' % str(ui.objective_pos()))
	var t:=0
	while s.street.chamber=='' and t<400*60:
		s.p=Vector2(float(s.street.car.p.x),float(s.street.car.p.y))
		s.tick(1.0/60.0,Vector2.ZERO)
		t+=1
	ok(s.street.chamber!='','the march ends with a chamber (%s after %.0fs)' % [str(s.street.chamber),t/60.0])
	# Dead time is a bug: the whole gate from pressing lead to the chamber forming has to stay well
	# under two minutes, and the player has to be told the caravan is the thing they are doing.
	ok(t/60.0<90.0,'lead to chamber stays under 90 s (%.0fs)' % (t/60.0))
	walk(s,St.ST_W,2000)
	ok(s.action()=='st_link','the west post can be linked (action=%s)' % s.action())
	s.interact()
	ok(bool(s.street.link.w),'west is linked')
	walk(s,St.ST_E,3000)
	ok(s.action()=='st_link','the east post can be linked (action=%s)' % s.action())
	s.interact()
	ok(bool(s.street.link.e),'east is linked')
	ok(bool(s.street.net),'the two posts make the net')
	s.cargo='fungus'
	walk(s,St.post(s.street),3000)
	ok(s.action()=='st_feed','fungus carried to the post can be fed (action=%s)' % s.action())
	s.interact()
	ok(bool(s.street.fed),'the post is fed')
	walk(s,St.REF,3000)
	ok(s.action()=='st_link','the refuge can be linked (action=%s)' % s.action())
	s.interact()
	ok(bool(s.street.link.r),'the refuge is linked')
	for i in 120: s.tick(1.0/60.0,Vector2.ZERO)
	ok((s.street.ends as Array).has('refuge'),'feeding and linking make the refuge ending (%s)' % str(s.street.ends))
	# The shared ending comes from the net alone, once the two columns have crossed: the player does not
	# press anything for it, so the test waits it out and checks it arrives.
	var t2:=0
	while not (s.street.ends as Array).has('shared') and t2<180*60:
		s.tick(1.0/60.0,Vector2.ZERO)
		t2+=1
	ok((s.street.ends as Array).has('shared'),'the shared ending arrives on its own (%.0fs, pass %d/%d)' % [t2/60.0,int(s.street.pass_y),int(s.street.pass_r)])
	print('street_chain: %d failed' % bad)
	quit(1 if bad>0 else 0)
