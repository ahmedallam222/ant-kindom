extends SceneTree
## What does a player actually have to do at minute six, once the surface larder is empty and a farm stands?
## Measured, not assumed: how much food the farm gives per minute, how fast the colony can grow on it, and
## whether the line names it.
const W=preload('res://src/World.gd')
const RoomMod=preload('res://src/ColonyRooms.gd')
const Hunger=preload('res://src/Hunger.gd')
const N=preload('res://src/Nursery.gd')

func farm(minutes:float, level:int) -> Dictionary:
	var s:=W.new()
	s.trail=true
	s.skip_spider=true
	s.inside=true
	s.colony_rooms['fungus']=level
	s.remaining=0
	var collected:=0
	var laid:=0
	for minute in int(minutes):
		for i in 3600:
			s.tick(1.0/60.0)
			# the player collects at the store and lays whenever the queen is ready
			if int(s.colony_rooms.get('food',0))+int(s.colony_rooms.get('honeydew',0))>0:
				collected+=RoomMod.collect_food(s)
			if int(s.stocks)>=2 and String(s.atlas.nursery.stage)=='idle' and s.workers.size()<N.FOUNDERS+N.CAPACITY:
				s.stocks-=2
				s.atlas.nursery.stage='egg'
				s.atlas.nursery.left=N.EGG_TIME
				laid+=1
	return {'food':collected,'laid':laid,'workers':s.workers.size(),'stocks':int(s.stocks),'lost':int(s.atlas.nursery.lost)}

func _initialize() -> void:
	for lv in [1,2,3]:
		var r:=farm(10.0,lv)
		print('FARM level=%d ten_minutes food=%d eggs=%d workers=%d stocks=%d' % [lv,int(r.food),int(r.laid),int(r.workers),int(r.stocks)])
	var base:=farm(10.0,0)
	print('FARM level=0 ten_minutes food=%d eggs=%d workers=%d' % [int(base.food),int(base.laid),int(base.workers)])
	print('RATION seconds=%d  egg=%d rations' % [int(Hunger.SECONDS_PER_RATION), 2])
	quit(0)
