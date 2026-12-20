extends SceneTree
const W=preload('res://src/World.gd')
const B=preload('res://src/Companion.gd')
var passed:=0
var failed:=0
func check(cond:bool,title:String) -> void:
	print(('PASS' if cond else 'FAIL')+' | '+title)
	if cond: passed+=1
	else: failed+=1
func _initialize() -> void:
	var s:=W.new()
	s.inside=false
	s.nova='caught'
	s.scout=Vector2(0,-1)
	s.free_scout('')
	s.scout=Vector2(0,-14)
	s.bond.order='wait'
	s.p=Vector2(0,-13)
	B.request(s)
	check(s.notice=='refuses' and s.bond.order=='wait' and s.bond.trust==0,'T09 Nova refuses after escaping injured')
	s.cargo='sugar'
	B.request(s)
	check(s.cargo=='' and s.bond.trust==1 and s.bond.aid and s.rescuer=='','T09 consume food, record aid without stealing credit')
	B.request(s)
	check(s.bond.order=='follow' and s.bond.trust==1,'T09 joins after food without duplicating trust')
	for i in 90: s.tick(1.0/60,Vector2.RIGHT)
	check(s.scout.x>3.8 and s.scout.distance_to(s.p)<2.0,'Nova follows observed footprints')
	var restore:=W.new()
	restore.restore(s.snapshot())
	check(restore.bond==s.bond and restore.scout==s.scout,'Companion memory and footsteps survive restore')
	B.request(s)
	var q:=s.scout
	for i in 60: s.tick(1.0/60,Vector2.RIGHT)
	check(s.scout==q and s.bond.order=='wait','Wait request stops follower in place')
	s.p=W.HOME
	B.request(s)
	check(s.bond.order=='wait' and s.scout==q,'Long-distance calls cannot summon her')
	s=W.new()
	s.inside=false
	s.scout=Vector2(36,0)
	s.p=Vector2(37,0)
	s.nova='caught'
	s.free_scout('player')
	B.request(s)
	s.lake.frog=Vector2(41,0)
	B.tick(s,0.1)
	check(s.bond.at_risk and s.bond.order=='wait' and s.bond.warned,'Nova warns and stops near frog')
	check(s.bond.memory[0][0]=='saved' and s.rescuer=='player','Rescue remains a distinct memory')
	print('TOTAL ',passed,' passed, ',failed,' failed')
	quit(1 if failed else 0)
