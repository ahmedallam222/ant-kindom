extends SceneTree
const W=preload('res://src/World.gd')
const Store=preload('res://src/Save.gd')
const F=preload('res://src/StormFall.gd')
var fails:=0
func check(ok:bool,msg:String)->void:
	print(('PASS' if ok else 'FAIL')+' | '+msg)
	if not ok: fails+=1
func make(seed_id:int)->W:
	var s:=W.new()
	s.game_seed=seed_id
	s.inside=false
	s.clock_base=1000
	s.accounted=1000
	s.p=F.SITES[F.site(seed_id,0)]
	return s
func run()->void:
	var a:=make(8814)
	var b:=make(8815)
	check(a.p!=b.p and F.when(8814,0)!=F.when(8815,0),'seed changes first fall location and time')
	var first:=F.when(8814,0)
	check(first>80 and first<120,'first drop falls in a natural rain window')
	a.seconds=first-5.0
	a.tick(.02)
	check(a.known.has('sf_creak') and a.action()!='sf_take','local warning before impact')
	check(F.attention(a)>.99,'camera reveals stem before drop')
	var copy:=a.snapshot()
	var split:=W.new()
	split.restore(copy)
	a.resume_at(1110)
	split.resume_at(1030)
	var f:=Store.new(778)
	f.base='user://storm_'+str(Time.get_ticks_usec())+'_'
	check(f.commit(split),'persist between absence slices')
	split.restore(f.load_best())
	split.resume_at(1110)
	check(a.atlas.storm==split.atlas.storm and a.game_seed==split.game_seed and a.seconds==split.seconds,'same storm across split absence and save')
	check(not a.known.has('sf_fruit') and a.cargo=='' and a.stocks==12,'absence gives no credit or inventory')
	a.begin_play(1110)
	a.tick(.02)
	check(a.known.has('sf_fruit') and a.action()=='sf_take','rediscover a fallen fruit after absence')
	check(F.attention(a)==0.0,'normal camera returns after impact')
	var planted:=W.new()
	planted.restore(a.snapshot())
	a.interact()
	check(a.cargo=='crumb' and a.atlas.storm.taken==1,'collect once')
	check(f.commit(a),'save picked fruit')
	a.restore(f.load_best())
	a.cargo=''
	a.tick(.1)
	check(a.action()!='sf_take' and a.atlas.storm.taken==1,'no duplicate pickup after reload')
	planted.cargo='seed'
	check(planted.action()=='sf_sow','plant instead of eating')
	planted.interact()
	check(planted.cargo=='' and planted.atlas.storm.roots.has(0) and planted.action()!='sf_take','permanent shoot consumes seed and fruit')
	planted.hp=40
	planted.seconds=first+120
	planted.tick(.02)
	check(planted.action()=='sf_drink','next rain fills leaf cup')
	planted.interact()
	check(planted.hp==60 and planted.action()!='sf_drink','one drink per rain')
	check(f.commit(planted),'save planted leaf cup')
	planted.restore(f.load_best())
	check(planted.action()!='sf_drink','reload does not refill cup')
	planted.seconds+=120
	planted.tick(.02)
	check(planted.action()=='sf_drink','another storm replenishes the same cup')
	var missed:=make(8814)
	missed.seconds=first+100
	missed.tick(.02)
	check(missed.known.has('sf_skin') and missed.action()!='sf_take','missed opportunity leaves a visible rind')
	missed.seconds=first+360
	missed.tick(.02)
	check(missed.action()!='sf_take','next drop rotates to another site')
	var foreign:=make(8814)
	foreign.seconds=first+5
	foreign.zone=2
	foreign.tick(.02)
	check(not foreign.known.has('sf_fruit') and foreign.action()!='sf_take','no discovery across layers')
	var old:=foreign.snapshot()
	old.atlas.erase('storm')
	foreign.restore(old)
	check(foreign.atlas.storm==F.make(),'07E receives default state')
	var bad:=F.make()
	bad.roots[4]=0
	check(not F.valid(bad),'reject unsupported site')
	var scene:=load('res://Main.tscn').instantiate() as Node
	root.add_child(scene)
	scene.set_process(false)
	scene.set_physics_process(false)
	scene.s=planted
	scene.ui.s=planted
	scene.ui.mode='play'
	var before:Dictionary=planted.atlas.storm.duplicate(true)
	scene.update_scene(.05)
	check(scene.fruit_view.plants[0].visible and planted.atlas.storm==before,'plant rendered without advancing event memory')
	var translated:=true
	for k:String in F.TXT:
		for lang:String in ['ar','en']:
			planted.lang=lang
			if scene.ui.text(k)==k: translated=false
	check(translated,'all cues resolve in both languages')
	scene.ambience.halt()
	scene.player.stop()
	scene.free()
	await process_frame
	print('Storm failures: ',fails)
	quit(1 if fails else 0)
func _initialize()->void:
	call_deferred('run')
