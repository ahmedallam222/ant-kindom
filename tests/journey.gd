extends SceneTree
const W=preload('res://src/World.gd')
const A=preload('res://src/Atlas.gd')
const Store=preload('res://src/Save.gd')
var failures:=0
var s:=W.new()

func check(ok:bool,label:String)->void:
	print(('PASS' if ok else 'FAIL')+' | '+label)
	if not ok: failures+=1

func walk(q:Vector2)->bool:
	for frame in 1200:
		if s.at(q,.23): return true
		s.tick(1.0/60,s.p.direction_to(q))
	return false

func use(q:Vector2,key:String)->bool:
	var ok:=walk(q) and s.action()==key
	check(ok,'on foot: %s at %s, got %s'%[key,s.p,s.action()])
	if ok: s.interact()
	return ok

func nest_crumb() -> Vector2:
	for it in s.items:
		if String(it.kind)=='crumb' and bool(it.inside) and int(it.get('zone',0))==0:
			return it.at
	return Vector2.ZERO

func trip()->void:
	# No teleport, cheats, direct zone assignment or forced inventory.
	if not use(nest_crumb(),'pick_crumb'): return
	if not use(W.EXIT,'exit'): return
	if not use(A.HOUSE,'to_house'): return
	if not use(A.RIGHT,'to_yard'): return
	if not use(A.RIGHT,'to_street'): return
	check(s.zone==6 and s.cargo=='crumb','arrive at street with the original crumb')
	var store:=Store.new(490)
	store.base='user://journey_'+str(Time.get_ticks_usec())+'_'
	s.resume_at(12345)
	if not store.commit(s):
		check(false,'street commit')
		return
	var next:=W.new()
	next.restore(store.load_best())
	s=next
	s.resume_at(12345+900)
	check(s.zone==6 and s.cargo=='crumb' and s.p==A.Street.SAFE,'resume safely in same zone after 15 min')
	s.begin_play(13245)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.base+'1'))
	if not use(A.LEFT,'to_yard'): return
	if not use(A.SOUTH,'to_garden'): return
	if not use(W.HOME,'enter'): return
	var before:=s.stocks
	if not use(W.STORE,'deliver'): return
	check(s.stocks==before+1 and s.cargo=='','original crumb reaches home store once')

func water()->void:
	for choice:String in ['a_bell','a_valve']:
		s=W.new()
		s.inside=false
		s.overcast=1
		s.deep=choice=='a_valve'
		s.den.seen=true
		s.p=A.VALVE if s.deep else A.BELL
		check(s.depth()>.2 and s.action()==choice,'flood before '+choice)
		s.interact()
		check(s.audio_event=='chime' and s.depth()<=.2,'audible, traversable outlet: '+choice)
		var w:=W.new()
		w.restore(s.snapshot())
		w.deep=not s.deep
		w.p=A.BELL if s.deep else A.VALVE
		check(w.atlas.bell==choice and w.action() not in ['a_valve','a_bell'],'exclusive outlet persists: '+choice)
		var h:float=w.den.harvest
		w.resume_at(400)
		w.resume_at(500)
		check(w.alarm==0 and w.water_saved=='' and w.depth()<=.2,'no false nurse evacuation after '+choice)
		check((w.den.harvest<h)==s.deep and not w.known.has('a_watered'),'only the valve irrigates while absent; no remote discovery')
		w.overcast=0
		check(w.depth()==.03,'dry weather returns after '+choice)

func _initialize()->void:
	trip()
	water()
	print('Journey failures: ',failures)
	quit(1 if failures else 0)
