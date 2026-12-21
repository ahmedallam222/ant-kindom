extends SceneTree
# 08 resource diplomacy: ledgers, travelling caravans, escort, negotiation, ridge route, feud repair, rout and return,
# split absence, save defaults/validation and reload.
const W=preload('res://src/World.gd')
const Store=preload('res://src/Save.gd')
const C=preload('res://src/Council.gd')
var fails:=0
var checks:=0
func check(ok:bool,msg:String)->void:
	checks+=1
	print(('PASS' if ok else 'FAIL')+' | '+msg)
	if not ok: fails+=1
func make()->W:
	var s:=W.new()
	s.inside=false
	s.clock_base=1000
	s.accounted=1000
	s.skip_spider=true
	return s
func store()->Store:
	var f:=Store.new(808)
	f.base='user://council_'+str(Time.get_ticks_usec())+'_'
	return f
func write_raw(path:String,data:Dictionary)->void:
	var bytes:=var_to_bytes(data)
	var ctx:=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	var out:=FileAccess.open(path,FileAccess.WRITE)
	out.store_buffer(ctx.finish())
	out.store_buffer(bytes)
	out.close()
func walk_to(s:W,q:Vector2,limit:int=900)->void:
	for i in limit:
		if s.p.distance_to(q)<.5: return
		s.tick(.05,s.p.direction_to(q))
func run()->void:
	# --- defaults and the quick hook
	var s:=make()
	check(C.valid(s.atlas.council) and s.atlas.council.terms=='none','fresh world has valid council defaults')
	s.p=W.HOME+Vector2(0,-1.87)
	walk_to(s,C.POST)
	check(s.known.has('cv_hook') and s.seconds<12.0,'quest hook reached within seconds of leaving the nest')
	check(s.atlas.council.seen&1!=0,'signpost marked on the map only after visiting')
	s.p=C.pos(s.atlas.council,'black')
	s.cargo=''
	check(s.action()=='cv_escort','escort the resting caravan right outside the nest')
	# --- autonomous absence: caravans travel, ledgers move, nothing is handed to the player
	var a:=make()
	a.p=W.HOME
	a.inside=true
	var known0:=a.known.duplicate()
	var hub:Dictionary=a.atlas.council.duplicate(true)
	a.resume_at(1000+3000)
	var c:Dictionary=a.atlas.council
	check(c.ledger.red.trips>0 and c.ledger.black.trips>0,'both colonies ran caravans while away')
	check(c.sap>=0 and c.sap<=C.SAP_MAX and C.valid(c),'spring stock stays finite and valid')
	check(a.known==known0 and a.cargo=='' and c.standing==hub.standing and c.seen==0,'absence grants no facts, cargo, standing or map marks')
	check(c.ledger.red.dry+c.ledger.black.dry>0,'demand outruns the spring: some trips come back dry')
	# --- split absence with save between slices equals one absence
	var one:=make()
	var two:=make()
	two.restore(one.snapshot())
	one.resume_at(1000+2400)
	two.resume_at(1000+1100)
	var f:=store()
	check(f.commit(two),'save between absence slices')
	two.restore(f.load_best())
	two.resume_at(1000+2400)
	check(one.atlas.council==two.atlas.council and one.seconds==two.seconds,'split absence and reload match a single absence')
	# --- unescorted caravan loses a contested clash; escorted one wins
	var lone:=make()
	var lc:Dictionary=lone.atlas.council
	lc.red.leg='draw'
	lc.red.t=5.0
	lc.black.leg='out'
	lc.black.u=C.length(C.OPEN)-.02
	lone.p=Vector2(-20,20)
	lone.tick(.1)
	check(lc.ledger.black.lost==1 and lc.black.leg=='back' and lc.scars==1 and lc.standing==0,'unescorted caravan driven off, scar left, standing untouched')
	check(not lone.known.has('cv_clash'),'distant clash is not reported as a fact')
	var esc:=make()
	var ec:Dictionary=esc.atlas.council
	esc.p=C.pos(ec,'black')
	esc.interact()
	check(ec.black.leg=='out' and ec.black.escort,'escort starts the caravan')
	esc.p=Vector2(-6,-6)
	var u0:float=ec.black.u
	for i in 20: esc.tick(.1)
	check(ec.black.u==u0,'caravan waits when the escort strays')
	ec.red.leg='draw'
	ec.red.t=5.0
	ec.black.u=C.length(C.OPEN)-.02
	esc.p=C.SOUTH+Vector2(-1.5,2.0)
	esc.tick(.1)
	check(ec.ledger.red.lost==1 and ec.black.leg=='draw' and ec.standing==-1,'escorted caravan holds the mouth, reds lose standing toward you')
	check(esc.known.has('cv_clash'),'witnessed clash recorded')
	# --- negotiation with the travelling red envoy
	var talk:=make()
	var tc:Dictionary=talk.atlas.council
	tc.red.leg='out'
	tc.red.u=4.0
	talk.p=C.pos(tc,'red')
	check(not talk.action().begins_with('cv_'),'no bargaining empty-jawed without the red pact')
	talk.cargo='crumb'
	check(talk.action()=='cv_offer','offer food to the red caravan')
	talk.interact()
	check(tc.terms=='split' and talk.cargo=='' and tc.standing==1,'gift buys a turn-taking pact')
	var clashes:int=tc.clashes
	talk.p=W.HOME
	talk.inside=true
	talk.resume_at(1000+4000)
	check(tc.clashes==clashes and tc.ledger.black.trips>0 and tc.ledger.red.trips>0,'no clashes under the pact across a long absence')
	var pacted:=make()
	pacted.share=true
	pacted.atlas.council.red.leg='out'
	pacted.atlas.council.red.u=4.0
	pacted.p=C.pos(pacted.atlas.council,'red')
	check(pacted.action()=='cv_talk','red-nest pact (RedPact) opens talks without a gift')
	# --- alternate ridge route
	var ridge:=make()
	var rc:Dictionary=ridge.atlas.council
	ridge.p=C.POST
	check(ridge.action()!='cv_ridge','ridge not selectable before clearing')
	ridge.p=C.GAP
	var e0:float=ridge.energy
	ridge.interact()
	ridge.interact()
	check(rc.ridge==2 and ridge.energy<=e0-2*C.CLEAR_COST+.01 and ridge.known.has('cv_opened'),'two pushes clear the twig at an energy cost')
	ridge.p=C.POST
	check(ridge.action()=='cv_ridge','signpost offers the ridge')
	ridge.interact()
	check(rc.route=='ridge' and rc.black.route=='open','route applies to the next departure, not mid-trip')
	check(C.length(C.RIDGE)>C.length(C.OPEN)+4.0,'ridge is the longer road')
	rc.red.leg='guard'
	rc.red.t=200.0
	rc.terms='feud'
	rc.tension=90.0
	C.depart(rc,'black',false)
	rc.black.u=C.length(C.RIDGE)-.02
	ridge.p=Vector2(-20,20)
	ridge.tick(.1)
	check(rc.black.leg=='draw' and rc.clashes==0,'ridge caravan reaches the north lip without a clash, even in a feud')
	# --- feud repair and rout/return
	var feud:=make()
	var fc:Dictionary=feud.atlas.council
	fc.terms='feud'
	fc.tension=80.0
	feud.p=C.STONE
	feud.tick(.05)
	check(feud.known.has('cv_feud') and not feud.action().begins_with('cv_'),'feud seen, nothing to offer yet')
	feud.cargo='fungus'
	check(feud.action()=='cv_mend','food mends the feud at the council stone')
	feud.interact()
	check(fc.terms=='mended' and fc.tension==20.0 and feud.cargo=='','conflict repaired')
	var rout:=make()
	var oc:Dictionary=rout.atlas.council
	oc.terms='feud'
	oc.tension=90.0
	oc.ledger.red.store=1
	oc.red.leg='guard'
	oc.red.t=20.0
	C.depart(oc,'black',true)
	oc.black.u=C.length(C.OPEN)-.02
	rout.p=C.SOUTH+Vector2(-1.5,2.0)
	rout.tick(.1)
	check(oc.red.leg=='off' and oc.retreat>0.0 and oc.terms=='none' and oc.routs==1,'beaten rival with an empty larder withdraws')
	check(rout.known.has('cv_rout'),'withdrawal witnessed on the spot')
	var keep:=rout.snapshot()
	rout.p=W.HOME
	rout.inside=true
	rout.resume_at(1000+1000)
	check(oc.red.leg!='off' and oc.retreat==0.0 and oc.terms!='feud','defeated colony returns after a while, no endless war')
	check(not rout.known.has('cv_return') and oc.returned,'return is not reported remotely')
	rout.begin_play(1000+1000)
	rout.inside=false
	rout.p=C.pos(oc,'red')+Vector2(1,0)
	rout.tick(.05)
	check(rout.known.has('cv_return') and not oc.returned,'return discovered when the ant meets the caravan')
	# --- save defaults, validation, reload mid-escort
	var older:=W.new()
	older.restore(keep)
	var old:=older.snapshot()
	old.atlas.erase('council')
	var g:=store()
	write_raw(g.base+'1',{'schema':3,'revision':4,'data':old})
	var loaded:=g.load_best()
	check(not loaded.is_empty() and loaded.atlas.council==C.make(),'07G save without council loads with defaults')
	var bad:=keep.duplicate(true)
	bad.atlas.council.sap=99
	var h:=store()
	write_raw(h.base+'1',{'schema':3,'revision':2,'data':bad})
	check(h.load_best().is_empty(),'impossible spring stock rejected')
	bad=keep.duplicate(true)
	bad.atlas.council.route='ridge'
	write_raw(h.base+'1',{'schema':3,'revision':3,'data':bad})
	check(h.load_best().is_empty(),'ridge route without cleared twig rejected')
	var mid:=make()
	mid.p=C.pos(mid.atlas.council,'black')
	mid.interact()
	for i in 30: mid.tick(.1,mid.p.direction_to(C.pos(mid.atlas.council,'black')+Vector2(.6,.6)))
	var k:=store()
	check(k.commit(mid),'save mid-escort')
	var again:=W.new()
	again.restore(k.load_best())
	check(again.atlas.council==mid.atlas.council and C.valid(again.atlas.council),'reload keeps caravan position, escort and ledgers')
	again.resume_at(1000+500)
	check(not again.atlas.council.black.escort,'escort lapses when the player leaves; the caravan goes on alone')
	# --- scene: view reads without writing; every cue translated
	var scene:=load('res://Main.tscn').instantiate() as Node
	root.add_child(scene)
	scene.set_process(false)
	scene.set_physics_process(false)
	scene.s=esc
	scene.ui.s=esc
	scene.ui.mode='play'
	var before:Dictionary=esc.atlas.council.duplicate(true)
	scene.update_scene(.05)
	check(esc.atlas.council==before and scene.council_view.scars[0].visible and scene.council_view.ring.visible,'view shows scars and escort ring without changing state')
	esc.p=C.GAP
	scene.council_view.sync(esc,0.0)
	check(not scene.council_view.sign_label.visible,'ledger does not float across the ridge')
	esc.p=C.STONE
	scene.council_view.sync(esc,0.0)
	check(scene.council_view.sign_label.visible,'ledger readable at council')
	var clearance:=100.0
	for i in range(401): clearance=minf(clearance,C.point(C.OPEN,C.length(C.OPEN)*i/400.0).distance_to(C.STONE))
	check(clearance>1.45,'black caravan goes around the council stone')
	var translated:=true
	for key:String in preload('res://content/CouncilWords.gd').TXT:
		for lang:String in ['ar','en']:
			esc.lang=lang
			if scene.ui.text(key)==key: translated=false
	for key:String in ['cv_stone_none','cv_stone_split','cv_stone_mended','cv_stone_feud','cv_set_open','cv_set_ridge']:
		if scene.ui.text(key)==key: translated=false
	check(translated,'all council cues resolve in Arabic and English')
	scene.ambience.halt()
	scene.player.stop()
	scene.free()
	await process_frame
	print('Council checks: ',checks,' failures: ',fails)
	quit(1 if fails else 0)
func _initialize()->void:
	call_deferred('run')
