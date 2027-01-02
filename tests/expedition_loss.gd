extends SceneTree
## An expedition mistake costs the colony a worker, and the line says so.
## The ant could not even faint out there before: hp_floor() was 1.0 unless it was carrying a haul, so the
## only risk on a trip was the loot. Now a trip in progress is risk of its own, the colony pays for a mistake
## with a pair of hands rather than the ant paying with its life, and the worker is counted as lost instead of
## quietly disappearing from the population.
const W=preload('res://src/World.gd')
const N=preload('res://src/Nursery.gd')
const RoomMod=preload('res://src/ColonyRooms.gd')
const Words=preload('res://content/Words.gd')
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
## Out on a trip: outdoors, far enough from the nest that the expedition counts as in progress.
func on_trip() -> W:
	var s:=fresh()
	s.inside=false
	s.deep=false
	s.zone=0
	s.p=Vector2(0,-40)
	for i in 10: s.tick(1.0/60.0)
	return s

func _initialize() -> void:
	# ---- the trip is a risk in itself now ------------------------------------------------------------
	var home:=fresh()
	check(home.hp_floor()==1.0,'A1 at the nest nothing can put the ant down')
	var s:=on_trip()
	check(bool(s.expedition.get('active',false)),'A2 ten frames out and the expedition is in progress')
	check(s.hp_floor()==0.0,'A3 an ant on a trip can go down even with empty hands')

	# ---- the mistake ---------------------------------------------------------------------------------
	var before:=s.workers.size()
	var newest:=int(s.workers[before-1].get('id',-1))
	s.hp=0.0
	s.tick(1.0/60.0)
	check(s.workers.size()==before-1,'B1 the colony is one worker smaller')
	check(int(s.atlas.nursery.lost)==1,'B2 the nursery counts the worker as lost')
	check(s.worker(newest).is_empty(),'B3 the newest worker is the one that went')
	check(str(s.changed)=='ch_lost_worker','B4 the guidance line carries the loss')
	check(str(s.notice)=='ex_down','B5 the faint itself is said too')
	check(s.faint_left>0.0 and not s.inside and s.workers.size()==before-1,'B6 the ant is still out there and the colony is the one that paid')

	# ---- the colony stays honest ---------------------------------------------------------------------
	var n:Dictionary=s.atlas.nursery
	check(N.valid(n,s.workers),'C1 the nursery still validates after a death')
	check(s.workers.size()+int(n.lost)==N.FOUNDERS+int(n.born),'C2 every raised worker is standing or counted lost')
	check(s.workers.size()>=1,'C3 the colony is not wiped')

	# ---- a room is not an expedition -----------------------------------------------------------------
	var room:=fresh()
	room.inside=true
	room.zone=1
	room.p=Vector2(0,0)
	var room_before:=room.workers.size()
	room.note_faint()
	check(room.workers.size()==room_before and int(room.atlas.nursery.lost)==0,'D1 a faint in a room costs nobody')

	# ---- output drops until a replacement hatches ----------------------------------------------------
	var ten:=fresh()
	ten.colony_rooms['fungus']=1
	ten.stocks=50
	var start:=float(ten.colony_rooms.get('haul_progress',0.0))
	for i in 60: RoomMod.step(ten,1.0/60.0,false)
	var full:=float(ten.colony_rooms.get('haul_progress',0.0))-start+float(ten.colony_rooms.get('tended',0))*8.0
	var nine:=fresh()
	nine.workers.remove_at(9)
	nine.atlas.nursery['lost']=1
	nine.colony_rooms['fungus']=1
	nine.stocks=50
	var start2:=float(nine.colony_rooms.get('haul_progress',0.0))
	for i in 60: RoomMod.step(nine,1.0/60.0,false)
	var short:=float(nine.colony_rooms.get('haul_progress',0.0))-start2+float(nine.colony_rooms.get('tended',0))*8.0
	check(short<full and short>0.0,'E1 nine workers haul less than ten')

	# ---- and the colony can raise the replacement ----------------------------------------------------
	var regrow:=fresh()
	regrow.workers.remove_at(9)
	regrow.atlas.nursery['lost']=1
	check(regrow.workers.size()<N.FOUNDERS+N.CAPACITY,'F1 the clutch is open after a loss')
	var rn:Dictionary=regrow.atlas.nursery
	rn.stage='cocoon'
	rn.left=0.02
	rn.fed=false
	for i in 5: regrow.tick(1.0/60.0)
	check(regrow.workers.size()==10,'F2 a replacement hatches back to ten')
	check(N.valid(rn,regrow.workers),'F3 the nursery validates with one lost and one raised')
	check(int(rn.lost)==1,'F4 the loss is still on the record after the replacement')

	# ---- the line exists in both languages -----------------------------------------------------------
	var pair:Array=Words.TXT.get('ch_lost_worker',[])
	check(pair.size()==2 and String(pair[0]).length()>0 and String(pair[1]).length()>0,'G1 the loss is said in both languages')

	print('TOTAL ',passed,' passed, ',failed,' failed')
	quit(1 if failed else 0)
