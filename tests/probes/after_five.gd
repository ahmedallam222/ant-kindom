extends SceneTree
## What is left after minute five, when the map's loose food is gone?
## Measures the timeline with no player input, what each renewable source yields, and whether the queen can
## still lay with what the colony holds.
const W=preload('res://src/World.gd')
const RoomMod=preload('res://src/ColonyRooms.gd')
const Eco=preload('res://src/Eco.gd')

func snap(s:W,minute:float) -> void:
	var e:Dictionary=s.atlas.eco
	var d:Dictionary=s.colony_rooms
	print('T%.0f stocks=%d remaining=%d items=%d garden_stock=%d cycles=%d farm_lv=%d farm_food=%d honey=%d born=%d stage=%s' % [minute, int(s.stocks), int(s.remaining), s.items.size(), int(e.stock), int(e.cycles), int(d.get('fungus',0)), int(d.get('food',0)), int(d.get('honeydew',0)), int(s.atlas.nursery.born), str(s.atlas.nursery.stage)])

func _initialize() -> void:
	var s:=W.new()
	s.trail=true
	s.skip_spider=true
	s.inside=true
	for i in 60*720:
		s.tick(1.0/60.0)
		if (i+1)%3600==0:
			var m:=float(i+1)/3600.0
			if m<=12.0: snap(s,m)
	print('--- the colony with a level 1 fungus room, food collected every minute ---')
	var f:=W.new()
	f.trail=true
	f.skip_spider=true
	f.inside=true
	f.colony_rooms['fungus']=1
	var total:=0
	for minute in 5:
		for i in 3600: f.tick(1.0/60.0)
		total+=RoomMod.collect_food(f)
	print('FARM five_minutes level1 collected=%d stocks=%d' % [total, int(f.stocks)])
	var f3:=W.new()
	f3.trail=true
	f3.skip_spider=true
	f3.inside=true
	f3.colony_rooms['fungus']=3
	var total3:=0
	for minute in 5:
		for i in 3600: f3.tick(1.0/60.0)
		total3+=RoomMod.collect_food(f3)
	print('FARM five_minutes level3 collected=%d stocks=%d' % [total3, int(f3.stocks)])
	print('--- the garden: how much food it gives before it is spent ---')
	var g:=W.new()
	g.trail=true
	g.skip_spider=true
	g.atlas.team.stage='done'
	g.atlas.eco.stage='open'
	g.atlas.eco.stock=0
	var gained:=0
	for i in 60*600:
		g.tick(1.0/60.0)
		if int(g.atlas.eco.stock)>0:
			gained+=int(g.atlas.eco.stock)
			g.atlas.eco.stock=0
			g.atlas.eco.taken=int(g.atlas.eco.taken)+1
	print('GARDEN ten_minutes rations=%d cycles=%d stock=%d' % [gained, int(g.atlas.eco.cycles), int(g.atlas.eco.stock)])
	print('--- can the queen still lay at minute six? ---')
	var q:=W.new()
	q.trail=true
	q.skip_spider=true
	q.inside=true
	for i in 60*360: q.tick(1.0/60.0)
	print('QUEEN minute6 stocks=%d can_lay=%s' % [int(q.stocks), str(int(q.stocks)>=2)])
	quit(0)
