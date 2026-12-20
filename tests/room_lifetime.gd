extends SceneTree
const W=preload('res://src/World.gd')
const Store=preload('res://src/Save.gd')
const A=preload('res://src/Atlas.gd')
var game:Node
var s:=W.new()
var failures:=0
func _initialize()->void:
	call_deferred('run')
func check(ok:bool,msg:String)->void:
	print(('PASS' if ok else 'FAIL')+' | '+msg)
	if not ok: failures+=1
func nodes(n:Node)->int:
	var count:=1
	for child:Node in n.get_children(): count+=nodes(child)
	return count
func report(label:String)->void:
	var f:Node=game.frontier
	var total:=0
	var ok:=true
	for k:int in f.rooms:
		total+=nodes(f.rooms[k])
		ok=ok and f.rooms[k].visible==(k==s.zone) and f.entrances.has(k) and f.skies.has(k)
	for entry:Array in f.map_points:
		ok=ok and is_instance_valid(entry[0]) and (entry[2] in [1,4] or f.rooms.has(entry[2]))
	check(ok and f.rooms.size()==f.skies.size() and f.rooms.size()+2==f.pads.size() and f.entrances.size()==f.pads.size(),'live indexes '+label)
	print('CACHE ',label,' rooms=',f.rooms.size(),' nodes=',total,' static_mib=',snappedf(OS.get_static_memory_usage()/1048576.0,.01),' badges=',f.map_points.size())
func gate(at:Vector2,zone:int)->void:
	s.p=at
	game.command('use')
	game.update_scene(.05)
	check(s.zone==zone and s.cargo=='crumb','gate to '+str(zone)+' keeps cargo')
func run()->void:
	game=load('res://Main.tscn').instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.s=s
	game.ui.s=s
	game.ui.mode='play'
	s.inside=false
	s.cargo='crumb'
	var f:Node=game.frontier
	game.update_scene(.05)
	report('garden')
	gate(A.HOUSE,2)
	s.p=Vector2(-9,0)
	s.drop()
	s.cargo='crumb'
	var old:=weakref(f.rooms[2]) as WeakRef
	var old_label:=weakref(f.map_points.back()[0]) as WeakRef
	report('house')
	gate(A.RIGHT,5)
	report('yard')
	gate(A.RIGHT,6)
	await process_frame
	report('street')
	check(f.rooms.size()<=2 and old.get_ref()==null and old_label.get_ref()==null,'old house and badges freed after two transitions')
	var store:=Store.new(773)
	store.base='user://rooms_'+str(Time.get_ticks_usec())+'_'
	check(store.commit(s),'disk save after eviction')
	var back:=W.new()
	back.restore(store.load_best())
	check(back.snapshot()==s.snapshot(),'view lifetime does not change saved facts or cargo')
	s=back
	game.s=s
	game.ui.s=s
	s.lang='en'
	gate(A.LEFT,5)
	gate(A.LEFT,2)
	await process_frame
	report('house_rebuilt')
	check(game.loose.back().visible and s.items.back().zone==2 and s.items.back().at==Vector2(-9,0),'dropped item reappears in restored house')
	var label_ok:=false
	for row:Array in f.map_points:
		if row[2]==2: label_ok=row[0].text==game.ui.text(row[1])
	check(label_ok and game.cam.environment==f.skies[2],'restored language and environment')
	s.low_fx=true
	game.quality()
	game.update_scene(.05)
	await process_frame
	check(f.rooms.size()==1 and f.rooms.has(2),'budget shrinks in-place without losing the visible room')
	gate(A.SOUTH,0)
	await process_frame
	report('return_low')
	check(f.rooms.is_empty() and game.cam.environment==null,'low budget returns all room views to engine')
	s.low_fx=false
	game.quality()
	for i in 2:
		gate(A.HOUSE,2)
		gate(A.RIGHT,5)
		gate(A.RIGHT,6)
		gate(A.SOUTH,0)
		await process_frame
		report('return_high_'+str(i))
		check(f.rooms.size()==1 and f.rooms.has(6),'only last exit warm on surface')
	game.ambience.halt()
	game.player.stop()
	game.free()
	await process_frame
	print('Room lifetime failures: ',failures)
	quit(1 if failures else 0)
