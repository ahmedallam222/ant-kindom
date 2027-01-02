extends SceneTree
## Is the pantry capped, and does a fourth worker's absence show up in what the colony stores?
## The first measurement found both nine and ten ending at 24 stocks, which I read as a pantry cap. This
## probe asks what actually limits the number: a cap on stocks, or the food the map holds in the first place.
const W=preload('res://src/World.gd')

func run(workers:int, supply:int, minutes:float) -> Dictionary:
	var s:=W.new()
	s.trail=true
	s.skip_spider=true
	if supply>0:
		s.remaining=supply
		for i in 40:
			s.items.append({'kind':'crumb','at':Vector2(2.0+0.4*float(i%10),-6.0-0.4*float(i/10)),'inside':false,'zone':0})
	if workers<10:
		for i in 10-workers: s.workers.remove_at(s.workers.size()-1)
		s.atlas.nursery['lost']=10-workers
	var top:=0
	var at:=0.0
	for i in roundi(minutes*60.0*60.0):
		s.tick(1.0/60.0)
		top=maxi(top,int(s.stocks))
		if i==roundi(minutes*30.0*60.0): at=float(s.stocks)
	return {'stocks':int(s.stocks),'top':top,'mid':int(at),'remaining':int(s.remaining),'items':s.items.size(),'eaten':int(s.rations_eaten),'stolen':int(s.stolen)}

func _initialize() -> void:
	var ten:=run(10,0,5.0)
	var nine:=run(9,0,5.0)
	print('P1 five_min_map_food ten stocks=%d top=%d mid=%d remaining=%d items=%d eaten=%d' % [ten.stocks,ten.top,ten.mid,ten.remaining,ten.items,ten.eaten])
	print('P1 five_min_map_food nine stocks=%d top=%d mid=%d remaining=%d items=%d eaten=%d' % [nine.stocks,nine.top,nine.mid,nine.remaining,nine.items,nine.eaten])
	var ten_more:=run(10,200,5.0)
	var nine_more:=run(9,200,5.0)
	print('P2 supply_200 ten stocks=%d top=%d remaining=%d eaten=%d' % [ten_more.stocks,ten_more.top,ten_more.remaining,ten_more.eaten])
	print('P2 supply_200 nine stocks=%d top=%d remaining=%d eaten=%d' % [nine_more.stocks,nine_more.top,nine_more.remaining,nine_more.eaten])
	var d:=float(ten_more.stocks-nine_more.stocks)
	print('P2 difference=%d percent_of_ten=%.1f' % [int(d), 100.0*d/maxf(1.0,float(ten_more.stocks))])
	quit(0)
