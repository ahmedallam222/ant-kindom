extends SceneTree
const W=preload('res://src/World.gd')
const Store=preload('res://src/Save.gd')
const N=preload('res://src/Nursery.gd')
var errors:=0
func check(ok:bool,label:String)->void:
	print(('PASS' if ok else 'FAIL')+' | '+label)
	if not ok: errors+=1

func _initialize()->void:
	var s:=W.new()
	# The colony's starting crew, read from the world rather than re-typed: the guards below are
	# about a birth adding exactly one worker, not about the nest starting with ten.
	var crew:=s.workers.size()
	s.p=N.QUEEN
	s.stocks=1
	s.interact()
	check(s.stocks==1 and s.atlas.nursery.stage=='idle','no egg below two rations')
	s.stocks=12
	s.interact()
	s.interact()
	check(s.stocks==10 and s.atlas.nursery.stage=='egg','lay once, reserve exactly two food')
	for i in 1801: s.tick(1.0/60)
	check(s.atlas.nursery.stage=='larva' and s.workers.size()==crew,'egg hatches before recruitment')
	s.cargo='fungus'
	s.interact()
	check(s.cargo=='' and s.atlas.nursery.fed,'fungus consumed once')
	var store:=Store.new(514)
	store.base='user://hatch_'+str(Time.get_ticks_usec())+'_'
	check(store.commit(s),'save fed larva')
	var back:=W.new()
	back.restore(store.load_best())
	check(back.snapshot()==s.snapshot(),'exact larva disk restore')
	for i in 1800: back.tick(1.0/60)
	check(back.atlas.nursery.stage=='cocoon' and back.workers.size()==crew,'accelerated larva becomes a cocoon')
	for i in 1800: back.tick(1.0/60)
	check(back.workers.size()==crew+1 and back.workers[crew].mem.is_empty() and back.known.has('n_joined'),'new worker has her own memory')
	for i in 180: back.tick(1.0/60)
	check(back.workers[10].at!=W.HOME and back.workers[10].mission=='scout','new worker leaves on a real scouting trip')
	check(store.commit(back) and store.load_best().workers.size()==crew+1,'growing workforce survives disk save')
	var old:=back.snapshot()
	back.workers.pop_back()
	check(not store.commit(back) and store.load_best()==old,'reject missing recruit without harming previous save')
	back.restore(old)
	for i in 3:
		back.interact()
		N.step(back,121)
	back.interact()
	check(back.workers.size()==14 and back.stocks==4 and back.action()=='n_visit','capacity stops new spending at four recruits')
	var away:=W.new()
	away.p=N.QUEEN
	away.interact()
	away.resume_at(1000)
	var other:=W.new()
	other.restore(away.snapshot())
	away.resume_at(1800)
	other.resume_at(1331)
	other.resume_at(1800)
	check(away.snapshot()==other.snapshot() and away.workers.size()==crew+1 and not away.known.has('n_joined'),'one offline birth across resume partitions, no remote fact')
	away.resume_at(1800)
	away.begin_play(1800)
	away.tick(.016)
	check(away.workers.size()==crew+1 and away.known.has('n_joined'),'returning to the nest reports once')
	var legacy:=W.new().snapshot()
	legacy.atlas.erase('nursery')
	other.restore(legacy)
	check(other.atlas.nursery==N.make(),'pre-nursery schema 3 gains an idle clutch')
	for suffix:String in ['0','1','0.tmp','1.tmp']:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(store.base+suffix))
	print('Nursery failures: ',errors)
	quit(1 if errors else 0)
