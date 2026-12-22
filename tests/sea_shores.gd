extends SceneTree
const World=preload('res://src/World.gd')
const Sea=preload('res://src/Sea.gd')

var checks:=0

func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		push_error('FAIL: '+msg)
		quit(1)

func _init()->void:
	call_deferred('_run')

func _run()->void:
	# 1. ALT_SHORES and nearest_shore
	check(Sea.ALT_SHORES.size()==4,'ALT_SHORES has 4 banks')
	check(Sea.nearest_shore(Vector2(43,1))==Sea.ALT_SHORES[0],'nearest west shore')
	check(Sea.nearest_shore(Vector2(54,11))==Sea.ALT_SHORES[1],'nearest south shore')
	check(Sea.nearest_shore(Vector2(65,-1))==Sea.ALT_SHORES[2],'nearest east shore')
	check(Sea.nearest_shore(Vector2(54,-11))==Sea.ALT_SHORES[3],'nearest north shore')
	for sh:Vector2 in Sea.ALT_SHORES:
		check(Sea.water(sh),'ALT_SHORE is inside lagoon water: '+str(sh))

	# 2. Rain-linked underwater current (1.35x when raining and not breached)
	var s_dry:=World.new()
	s_dry.zone=0; s_dry.inside=false; s_dry.deep=false
	s_dry.seconds=10.0 # dry
	s_dry.atlas.sea.active=true
	s_dry.atlas.sea.depth=8.0
	s_dry.atlas.sea.breach=false
	s_dry.p=Vector2(50,0)
	s_dry.velocity=Vector2.ZERO
	for i in 3: Sea.move(s_dry,0.1,Vector2.ZERO,false,0.0)

	var s_wet:=World.new()
	s_wet.zone=0; s_wet.inside=false; s_wet.deep=false
	s_wet.seconds=110.0 # rain window
	while not s_wet.rain() and s_wet.seconds<300.0: s_wet.seconds+=5.0
	check(s_wet.rain(),'found rain timestamp')
	s_wet.atlas.sea.active=true
	s_wet.atlas.sea.depth=8.0
	s_wet.atlas.sea.breach=false
	s_wet.p=Vector2(50,0)
	s_wet.velocity=Vector2.ZERO
	for i in 3: Sea.move(s_wet,0.1,Vector2.ZERO,false,0.0)
	check(s_wet.velocity.x>s_dry.velocity.x*1.3,'rain boosts underwater current ~1.35x')

	# 3. Breached valve ignores rain multiplier
	var s_br:=World.new()
	s_br.zone=0; s_br.inside=false; s_br.deep=false
	s_br.seconds=s_wet.seconds
	s_br.atlas.sea.active=true
	s_br.atlas.sea.depth=8.0
	s_br.atlas.sea.breach=true
	s_br.p=Vector2(50,0)
	s_br.velocity=Vector2.ZERO
	Sea.move(s_br,0.1,Vector2.ZERO,false,0.0)
	var s_br_dry:=World.new()
	s_br_dry.zone=0; s_br_dry.inside=false; s_br_dry.deep=false
	s_br_dry.seconds=10.0
	s_br_dry.atlas.sea.active=true
	s_br_dry.atlas.sea.depth=8.0
	s_br_dry.atlas.sea.breach=true
	s_br_dry.p=Vector2(50,0)
	s_br_dry.velocity=Vector2.ZERO
	Sea.move(s_br_dry,0.1,Vector2.ZERO,false,0.0)
	check(is_equal_approx(s_br.velocity.x,s_br_dry.velocity.x),'breached valve ignores rain multiplier')

	# 4. Shelter nook air drain relief (30% less when idle beside a rock spire)
	var nook:=Vector2.ZERO
	for rock:Vector4 in Sea.formations():
		var q:=Vector2(rock.x,rock.y)
		if Sea.depth_limit(q)<Sea.floor_depth(q)-2.0:
			nook=q
			break
	check(nook!=Vector2.ZERO,'found shelter nook spire')
	var sn:=World.new()
	sn.zone=0; sn.inside=false; sn.deep=false
	sn.atlas.sea.active=true
	sn.atlas.sea.depth=4.0
	sn.atlas.sea.air=50.0
	sn.p=nook
	Sea.move(sn,1.0,Vector2.ZERO,false,0.0)
	var nook_drain:float=50.0-sn.atlas.sea.air

	var sm:=World.new()
	sm.zone=0; sm.inside=false; sm.deep=false
	sm.atlas.sea.active=true
	sm.atlas.sea.depth=4.0
	sm.atlas.sea.air=50.0
	sm.p=nook
	Sea.move(sm,1.0,Vector2(1,0),false,0.0)
	var move_drain:float=50.0-sm.atlas.sea.air
	check(nook_drain<move_drain*0.75,'shelter nook reduces air drain by ~30% when idle')

	# 5. enter(s, false) still preserves exact shore
	var se:=World.new()
	se.zone=0; se.inside=false; se.deep=false
	se.atlas.sea.swim=true
	se.p=Vector2(44.5,1.5)
	Sea.enter(se,false)
	check(se.atlas.sea.shore==Vector2(44.5,1.5),'enter(false) saves exact shore')

	print('sea_shores OK (%d checks)' % checks)
	quit(0)
