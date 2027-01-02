extends SceneTree
## Makes a real pre-worker-id save, written by the shipped Save writer, so the migration test has an
## honest old file to load instead of a hand-built dictionary. Run this on the build BEFORE the id
## change lands. Output: res://tests/fixtures/legacy_v3.save
const W=preload('res://src/World.gd')
const Save=preload('res://src/Save.gd')
const Team=preload('res://src/TeamCarry.gd')
const Eco=preload('res://src/Eco.gd')
const Nursery=preload('res://src/Nursery.gd')

func _initialize() -> void:
	var s:=W.new()
	s.trail=true
	s.skip_spider=true
	s.game_seed=424242
	s.ant_name='Dew'
	s.lang='en'
	# Two and a half minutes of real simulation: workers have brains, memory and missions by then.
	for i in roundi(150.0*60.0): s.tick(1.0/60.0)
	# One real hatch through the shipped nursery code, so the save holds a colony that has grown.
	var n:Dictionary=s.atlas.nursery
	n.stage='cocoon'
	n.left=0.02
	n.fed=false
	for i in 5: s.tick(1.0/60.0)
	# A team pair and a garden crew, taken through the modules' own entry points.
	var free:Array=[]
	for i in s.workers.size():
		var w:Dictionary=s.workers[i]
		if w.has('mem') and str(w.get('mission','')) in ['','scout'] and float(w.get('delay',0.0))<=0.0: free.append(i)
	var t:Dictionary=s.atlas.team
	var pair:Array=[]
	if free.size()>=3:
		pair=[int(free[0]),int(free[1])]
		Team.take(s,t,pair)
		var e:Dictionary=s.atlas.eco
		e.stage='open'
		Eco.engage(s,e,int(free[2]),'forage')
	var f:=Save.new(1)
	f.base='user://legacy_fixture_'
	var ok:bool=f.commit(s)
	print('COMMIT ',ok,' workers ',s.workers.size(),' born ',int(n.born),' team ',str(t.members),' crew ',str(s.atlas.eco.crew))
	var src:String=ProjectSettings.globalize_path(f.base+'1')
	var dst:String=ProjectSettings.globalize_path('res://tests/fixtures/legacy_v3.save')
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path('res://tests/fixtures'))
	var raw:=FileAccess.get_file_as_bytes(src)
	var out:=FileAccess.open(dst,FileAccess.WRITE)
	out.store_buffer(raw)
	out.close()
	print('WROTE ',dst,' bytes ',raw.size())
	# Prove the shipped reader still accepts what we just wrote.
	var back:=Save.new(2)
	back.base=f.base
	var obj:=back.load_best()
	print('READBACK schema ok ',not obj.is_empty(),' team ',str(obj.get('atlas',{}).get('team',{}).get('members',[])),' crew ',str(obj.get('atlas',{}).get('eco',{}).get('crew',[])))
	for k in ['0','1']: DirAccess.remove_absolute(ProjectSettings.globalize_path(f.base+k))
	quit(0 if ok and not obj.is_empty() else 1)
