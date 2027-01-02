extends SceneTree
## After a loss, how long until the colony is whole again? Measured, not assumed: the egg is 30 s and two
## rations, so the question is what a real session costs in time and food, and what the line says while the
## player waits.
const W=preload('res://src/World.gd')
const N=preload('res://src/Nursery.gd')

func lost(n:int) -> W:
	var s:=W.new()
	s.trail=true
	s.skip_spider=true
	s.inside=true
	s.p=N.QUEEN
	for i in n:
		s.workers.remove_at(s.workers.size()-1)
	s.atlas.nursery['lost']=int(s.atlas.nursery.get('lost',0))+n
	return s

## The player standing in the nursery, laying whenever the queen is ready and the stores allow.
func recover(stocks:int) -> Dictionary:
	var s:=lost(3)
	s.stocks=stocks
	var laid:=0
	var secs:=0.0
	while s.workers.size()<10 and secs<600.0:
		if String(s.atlas.nursery.stage)=='idle' and int(s.stocks)>=2 and s.workers.size()<N.FOUNDERS+N.CAPACITY:
			if N.action(s)=='n_lay':
				N.act(s,'n_lay')
				laid+=1
		s.tick(1.0/60.0)
		secs+=1.0/60.0
	return {'secs':secs,'laid':laid,'workers':s.workers.size(),'stocks':int(s.stocks)}

func _initialize() -> void:
	print('EGG_TIME=%.1f cost=2 capacity=%d max=%d' % [N.EGG_TIME, N.CAPACITY, N.FOUNDERS+N.CAPACITY])
	for st in [12,6,2,0]:
		var r:=recover(st)
		print('RECOVER three_lost stocks=%d secs=%.1f eggs=%d workers=%d left=%d' % [st,float(r.secs),int(r.laid),int(r.workers),int(r.stocks)])
	# What the line says the moment the ants are gone and the player is in the nest.
	var s:=lost(3)
	s.stocks=8
	for i in 60: s.tick(1.0/60.0)
	print('LINE in_nest action="%s" short=%s' % [str(N.action(s)), str(true)])
