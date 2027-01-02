extends SceneTree
## A worker is its own number, not its place in the list.
## The colony is a plain array and four systems used to hold a worker by its position in it: the carrying
## pair, the garden crew, the squad's assist picks, and the brain that decides who is owned by whom. The
## moment a worker can die, an erased entry slides every later worker up one, and each of those references
## silently comes to mean a different ant: no crash, no error, just a worker doing someone else's job weeks
## later. So this test kills a worker and proves the workers after it kept their own brains, missions and
## jobs, and that an old save written before ids existed still points at the same workers after loading.
const W=preload('res://src/World.gd')
const B=preload('res://src/Brains.gd')
const Team=preload('res://src/TeamCarry.gd')
const Eco=preload('res://src/Eco.gd')
const Save=preload('res://src/Save.gd')
const FIXTURE:='res://tests/fixtures/legacy_v3.save'
var failed:=0
var passed:=0
func check(value:bool,test:String) -> void:
	if value:
		passed+=1
		print('PASS | ',test)
	else:
		failed+=1
		print('FAIL | ',test)
func fresh() -> W:
	var s:=W.new()
	s.trail=true
	s.skip_spider=true
	return s
## The fixture is a real save written by the build before worker ids, kept so the migration is tested on a
## file the game itself wrote rather than on a dictionary this test made up.
func legacy() -> Dictionary:
	if not FileAccess.file_exists(FIXTURE): return {}
	var raw:=FileAccess.get_file_as_bytes(FIXTURE)
	var base:='user://worker_id_fixture_'
	var out:=FileAccess.open(base+'1',FileAccess.WRITE)
	if out==null: return {}
	out.store_buffer(raw)
	out.close()
	var f:=Save.new(9)
	f.base=base
	var obj:=f.load_best()
	for k in ['0','1']: DirAccess.remove_absolute(ProjectSettings.globalize_path(base+k))
	return obj

func _initialize() -> void:
	# ---- the founders carry their own numbers ---------------------------------------------------------
	var s:=fresh()
	check(s.workers.size()==10 and s.wid==10,'A1 ten founders, counter at ten')
	var ok_ids:=true
	for i in s.workers.size():
		if int(s.workers[i].get('id',-1))!=i: ok_ids=false
	check(ok_ids,'A2 every founder has its own id, not a borrowed one')
	check(int(s.worker(3).get('id',-1))==3 and s.worker_index(3)==3,'A3 a worker is found by its id')
	check(s.worker(99).is_empty() and s.worker_index(99)==-1,'A4 a number nobody holds resolves to nobody')

	# ---- three workers with three different jobs ------------------------------------------------------
	for i in 3: s.tick(1.0/60.0)
	var three:Dictionary=s.worker(3)
	var four:Dictionary=s.worker(4)
	var five:Dictionary=s.worker(5)
	three['mission']='haul'
	three['mem']={'web':{'v':1.0,'t':0.0,'at':Vector2.ZERO,'src':3}}
	three['intent']='to_sugar'
	four['mission']='eco'
	four['mem']={'garden':{'v':1.0,'t':0.0,'at':Vector2.ZERO,'src':4}}
	four['intent']='eco_forage'
	five['mission']='team'
	five['mem']={}
	five['intent']='scout'
	s.atlas.team.members=[5]
	s.atlas.team.stage='idle'
	s.atlas.team.lag=[0.0]
	s.atlas.team.ph=[0]
	s.atlas.team.wait=[0.0]
	s.atlas.eco.stage='open'
	s.atlas.eco.crew=[{'id':4,'role':'forage','ph':0,'k':0,'via':false,'wait':0.0,'got':false}]
	check(B.owned(s,4) and B.owned(s,5) and not B.owned(s,3),'B1 each job is held by its own worker')

	# ---- the worker in the middle dies ---------------------------------------------------------------
	var four_at:=s.worker_index(4)
	s.workers.remove_at(s.worker_index(3))
	check(s.worker(3).is_empty() and s.workers.size()==9,'C1 the dead worker is gone by its own number')
	check(int(s.worker(4).get('id',-1))==4 and s.worker_index(4)==four_at-1,'C2 the worker after it moved up and is still itself')
	check(str(s.worker(4).get('mission',''))=='eco' and str(s.worker(4).get('intent',''))=='eco_forage','C3 worker 4 still runs its own garden job')
	check(s.worker(4).get('mem',{}).has('garden') and not s.worker(4).get('mem',{}).has('web'),'C4 worker 4 kept its own memory')
	check(str(s.worker(5).get('mission',''))=='team' and str(s.worker(5).get('intent',''))=='scout','C5 worker 5 still carries for the team')
	check(s.worker(5).get('mem',{}).is_empty(),'C6 worker 5 did not inherit the dead worker\'s memory')
	check(B.owned(s,4) and B.owned(s,5) and not B.owned(s,3) and not B.owned(s,6),'C7 the crew and the team still name their own workers')
	check(Team.valid(s.atlas.team,s.workers) and Eco.valid(s.atlas.eco,s.workers,s.atlas.team),'C8 both the carry and the crew survive the death intact')
	check(Team.sane(s,s.atlas.team) and Eco.sane(s,s.atlas.eco),'C9 neither module mistakes the death for a broken state')
	# The brain that decides who is owned must not hand the dead worker's job to the ant that moved up.
	s.tick(1.0/60.0)
	check(str(s.worker(4).get('mission',''))=='eco' and str(s.worker(5).get('mission',''))=='team','D1 a frame later the jobs are still theirs')
	check(str(s.worker(6).get('mission',''))!='eco' and str(s.worker(6).get('mission',''))!='team','D2 nobody was drafted into the dead worker\'s place')

	# ---- a number is never handed out twice ----------------------------------------------------------
	var before:=s.workers.size()
	var born:=s.new_worker_id()
	check(born>=10 and s.wid==born+1,'E1 a new worker takes a number nobody has ever held')
	check(s.worker(born).is_empty() and s.worker_index(born)==-1,'E2 the new number belongs to nobody until it is used')
	check(s.workers.size()==before,'E3 asking for a number does not make a worker')

	# ---- an old save, written before ids existed -----------------------------------------------------
	var obj:=legacy()
	check(not obj.is_empty(),'F1 the old save file still reads')
	var old:=W.new()
	old.skip_spider=true
	old.restore(obj)
	check(old.workers.size()==11,'F2 the old save brings its eleven workers back')
	var old_ids:=true
	for i in old.workers.size():
		if int(old.workers[i].get('id',-1))!=i: old_ids=false
	check(old_ids,'F3 every old worker got its position as its id')
	check(old.wid==11,'F4 the counter starts one past the highest id, not at the worker count')
	check(int(old.worker(0).get('id',-1))==0 and int(old.worker(10).get('id',-1))==10,'F5 ids resolve after the migration')
	var team_ok:bool=old.atlas.team.members.size()==2
	for m in old.atlas.team.members:
		var w:Dictionary=old.worker(int(m))
		if w.is_empty() or str(w.get('mission',''))!='team': team_ok=false
	check(team_ok,'F6 the carrying pair still points at the same two workers')
	var crew_ok:bool=old.atlas.eco.crew.size()==1
	if crew_ok:
		var c:Dictionary=old.atlas.eco.crew[0]
		var cw:Dictionary=old.worker(int(c.id))
		crew_ok=not cw.is_empty() and str(cw.get('mission',''))=='eco'
	check(crew_ok,'F7 the garden crew still points at the same worker')
	var next_id:=old.new_worker_id()
	var taken:=false
	for w:Dictionary in old.workers:
		if int(w.get('id',-1))==next_id: taken=true
	check(next_id>=11 and not taken,'F8 a save and load never rewinds the counter into a live number')
	# ---- and it survives a round trip ---------------------------------------------------------------
	var f:=Save.new(11)
	f.base='user://worker_id_round_'
	check(f.commit(old),'G1 the migrated world saves')
	var back:=W.new()
	back.skip_spider=true
	back.restore(f.load_best())
	check(back.wid>=next_id and back.workers.size()==old.workers.size(),'G2 the counter does not go backwards through a save')
	var same:=true
	for i in back.workers.size():
		if int(back.workers[i].get('id',-1))!=int(old.workers[i].get('id',-1)): same=false
	check(same,'G3 ids come back exactly as they went in')
	check(back.atlas.team.members==old.atlas.team.members,'G4 the carry still names the same workers after a round trip')
	for k in ['0','1']: DirAccess.remove_absolute(ProjectSettings.globalize_path(f.base+k))
	print('TOTAL ',passed,' passed, ',failed,' failed')
	quit(1 if failed else 0)
