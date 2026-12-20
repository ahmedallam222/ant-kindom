extends SceneTree
const W=preload('res://src/World.gd')
const L=preload('res://src/Lagoon.gd')
const Store=preload('res://src/Save.gd')
var passed:=0
var failed:=0
func expect(condition:bool,name:String) -> void:
	if condition: passed+=1
	else: failed+=1
	print(('PASS' if condition else 'FAIL')+' | '+name)
func at(q:Vector2) -> W:
	var s:=W.new()
	s.inside=false
	s.p=q
	return s
func run(s:W,t:float,d:Vector2=Vector2.ZERO) -> void:
	for i in roundi(t*60): s.tick(1.0/60,d)
func _initialize() -> void:
	var s:=at(W.HOME)
	run(s,10,Vector2.RIGHT)
	expect(s.p.x>39 and s.known.has('lake'),'Walk continuously beyond the old garden boundary')
	run(s,4.47,Vector2.UP)
	expect(s.action()=='ride','Reach ferry entirely on foot')
	s=at(L.DOCK)
	run(s,1.1,Vector2.RIGHT)
	expect(s.p.x<=40.01,'Water stops ordinary walking')
	s=at(L.DOCK)
	s.interact()
	run(s,2.0,Vector2.RIGHT)
	expect(s.lake.riding and s.p==s.lake.boat and s.p.x>44,'A09 physically ride moving leaf')
	var f:=Store.new(983)
	f.base='user://lake_test_'+str(Time.get_ticks_usec())+'_'
	expect(f.commit(s),'Save mid-crossing')
	var other:=W.new()
	other.restore(f.load_best())
	run(s,2.2)
	run(other,2.2)
	expect(other.p==L.FAR and s.snapshot()==other.snapshot(),'Same arrival and state after disk restore')
	expect(s.lake.pilots==1 and not s.lake.riding,'Ferry arrives once')
	DirAccess.remove_absolute(ProjectSettings.globalize_path(f.base+'1'))
	s.interact()
	run(s,4.3)
	expect(s.p==L.DOCK and s.lake.pilots==2,'Round trip')
	s=at(L.DOCK)
	s.cargo='seed'
	s.interact()
	run(s,4.2)
	expect(s.lake.riding and s.cargo=='seed','Weight delays ferry, cargo preserved')
	run(s,3.4)
	expect(s.p==L.FAR and s.cargo=='seed','Loaded arrival')
	s=at(L.ROOT)
	run(s,3.8,Vector2.DOWN)
	expect(s.p.distance_to(L.CENTER)<0.5 and not s.known.has('ferried'),'A09 second route via narrow root')
	s.interact()
	expect(s.cargo=='pearl' and not s.lake.fruit,'Unique pearl claimed')
	s.interact()
	expect(s.cargo=='' and s.action()=='pick_pearl','Dropped pearl can be retrieved')
	s.interact()
	run(s,1.2,Vector2.RIGHT)
	expect(s.action()=='bridge_make','A11 reach east log with cargo')
	s.interact()
	run(s,3.6,Vector2.RIGHT)
	expect(s.p.x>68.2 and s.lake.bridge and s.cargo=='pearl','A11 open a permanent return route over water')
	s.p=L.REFUGE
	s.interact()
	expect(s.lake.offered and s.cargo=='' and not s.lake.fruit,'Pearl lights shelter exactly once')
	run(s,12)
	expect(s.lake.arrived and s.lake.rescued and s.known.has('safe'),'A11 convoy reaches beacon and credits builder')
	var a:=at(W.COOKIE)
	a.interact()
	a.overcast=1
	run(a,32)
	expect(a.lake.built_by=='red' and a.lake.helper_step==3 and not a.lake.arrived,'Helper physically arrives before convoy reaches refuge')
	run(a,24)
	expect(a.lake.built_by=='red' and a.lake.arrived and not a.lake.rescued,'A03 + rain: foreign helper reaches the log, takes credit')
	expect(not a.known.has('red_help'),'No unseen news in journal')
	var u:=at(W.HOME)
	u.overcast=1
	run(u,56)
	expect(not u.lake.bridge and not u.lake.arrived,'Control without shared food: no outside aid')
	var b:=at(L.COVER)
	b.velocity=Vector2.RIGHT*3
	L.frog_step(b,0.1,false)
	expect(b.lake.phase=='idle','Cover shields the moving player')
	b.p=L.DOCK
	L.frog_step(b,0.1,false)
	expect(b.lake.phase=='warn' and b.lake.aim==L.DOCK,'A10 frog announces a fixed aim')
	run(b,1.6)
	expect(b.hp==72 and b.lake.phase=='rest','A10 stationary target hit once')
	b=at(L.DOCK)
	for i in 2:
		b.p=L.DOCK
		b.velocity=Vector2.RIGHT*2
		L.frog_step(b,0.1,false)
		b.p=L.COVER
		b.velocity=Vector2.ZERO
		run(b,5.3)
	run(b,3.0)
	expect(b.hp==100 and b.lake.perch==1 and b.lake.frog==L.PERCH[1],'A10 two misses relocate the ambush')
	b=at(Vector2(36,-1))
	b.cargo='seed'
	b.interact()
	expect(b.cargo=='' and b.lake.aim!=b.p and b.lake.phase=='warn','A10 lure seed attracts the strike elsewhere')
	run(b,1.8)
	expect(b.hp==100 and b.lake.miss==1,'Lure spent once without damage')
	var c:=at(L.DOCK)
	c.interact()
	c.resume_at(30)
	c.resume_at(3000)
	expect(not c.lake.riding and c.p==L.COVER and not c.known.has('island'),'Safe long absence: no island discovery granted')
	print('TOTAL ',passed,' passed, ',failed,' failed')
	quit(1 if failed else 0)
