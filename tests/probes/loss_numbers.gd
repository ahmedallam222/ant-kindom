extends SceneTree
## The four numbers the layer-2 decision rests on, measured rather than described.
## 1. how long an ant survives out on a trip before the colony loses a worker
## 2. what the haul loop actually produces with ten workers and with nine
## 3. how long the colony takes to raise a replacement back to ten
## 4. whether the opening the game drives itself ever produces a loss
const W=preload('res://src/World.gd')
const RoomMod=preload('res://src/ColonyRooms.gd')
const N=preload('res://src/Nursery.gd')

func _initialize() -> void:
	# ---- 1. out on a trip, in the spider's reach ------------------------------------------------------
	var s:=W.new()
	s.trail=true
	s.inside=false
	s.deep=false
	s.zone=0
	s.p=Vector2(0,-40)
	s.hp=60.0
	for i in 10: s.tick(1.0/60.0)
	var out:=s.expedition.duplicate(true)
	var t0:=float(s.seconds)
	var lost_at:=-1.0
	var guard:=0
	while lost_at<0.0 and guard<60*180:
		s.tick(1.0/60.0)
		guard+=1
		if s.workers.size()<10: lost_at=float(s.seconds)-t0
	print('N1 trip_seconds_to_loss=%.1f workers=%d lost=%d' % [lost_at, s.workers.size(), int(s.atlas.nursery.lost)])
	print('N1 line="%s" notice="%s"' % [str(s.changed), str(s.notice)])

	# ---- 2. ten workers against nine, five minutes of hauling ----------------------------------------
	var ten:=W.new()
	ten.colony_rooms['fungus']=1
	ten.stocks=200
	for i in 60*300: RoomMod.step(ten,1.0/60.0,false)
	print('N2 ten tended=%d progress=%.2f' % [int(ten.colony_rooms.get('tended',0)), float(ten.colony_rooms.get('haul_progress',0.0))])
	var nine:=W.new()
	nine.workers.remove_at(9)
	nine.atlas.nursery['lost']=1
	nine.colony_rooms['fungus']=1
	nine.stocks=200
	for i in 60*300: RoomMod.step(nine,1.0/60.0,false)
	print('N2 nine tended=%d progress=%.2f' % [int(nine.colony_rooms.get('tended',0)), float(nine.colony_rooms.get('haul_progress',0.0))])
	var a:=float(ten.colony_rooms.get('tended',0))
	var b:=float(nine.colony_rooms.get('tended',0))
	print('N2 drop_percent=%.1f' % (100.0*(a-b)/maxf(1.0,a)))

	# ---- 3. a replacement, from a lay to a standing worker -------------------------------------------
	var r:=W.new()
	r.trail=true
	r.skip_spider=true
	r.workers.remove_at(9)
	r.atlas.nursery['lost']=1
	var n:Dictionary=r.atlas.nursery
	var t1:=float(r.seconds)
	n.stage='egg'
	n.left=N.EGG_TIME
	n.fed=false
	var hatched:=-1.0
	var g2:=0
	while hatched<0.0 and g2<60*400:
		r.tick(1.0/60.0)
		g2+=1
		if r.workers.size()==10: hatched=float(r.seconds)-t1
	print('N3 hatch_seconds=%.1f workers=%d lost=%d born=%d valid=%s' % [hatched, r.workers.size(), int(n.lost), int(n.born), str(N.valid(n,r.workers))])

	# ---- 4. the opening the game drives itself --------------------------------------------------------
	var o:=W.new()
	o.trail=true
	o.skip_spider=true
	o.ant_name='Dew'
	var losses:=0
	for i in 60*600:
		o.tick(1.0/60.0)
		if int(o.atlas.nursery.lost)>losses: losses=int(o.atlas.nursery.lost)
	print('N4 opening_600s workers=%d lost=%d hatched=%d' % [o.workers.size(), losses, int(o.atlas.nursery.born)])
	quit(0)
