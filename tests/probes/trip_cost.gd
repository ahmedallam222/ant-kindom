extends SceneTree
## Does losing a worker cost the player a trip? Three questions, measured.
## 1. how many ants a trip takes, and whether that number is fixed or drawn from standing workers
## 2. what a colony of ten can do in five minutes against one of nine
## 3. whether a trip is ever refused for want of ants, and what the line says
const W=preload('res://src/World.gd')
const SquadMod=preload('res://src/Squad.gd')
const ExpMod=preload('res://src/Expedition.gd')

func _initialize() -> void:
	# ---- 1. what a trip costs ------------------------------------------------------------------------
	print('Q1 outpost_cost_stocks=%d max_outposts=%d workers_required=0' % [ExpMod.OUTPOST_COST, ExpMod.MAX_OUTPOSTS])
	var s:=W.new()
	s.trail=true
	s.skip_spider=true
	s.inside=false
	s.deep=false
	s.zone=0
	s.p=Vector2(0,-40)
	for i in 10: s.tick(1.0/60.0)
	var cap10:=SquadMod._assist_cap(s)
	# Everybody within reach of the order, so only the cap decides how many answer.
	for w:Dictionary in s.workers: w['at']=s.p+Vector2(1.0,0.0)
	var picked10:Array=SquadMod._pick_assist(s,s.p,14.0)
	print('Q1 ten_workers cap=%d answered=%d' % [cap10, picked10.size()])
	s.workers.remove_at(9)
	s.atlas.nursery['lost']=1
	for w:Dictionary in s.workers: w['at']=s.p+Vector2(1.0,0.0)
	var picked9:Array=SquadMod._pick_assist(s,s.p,14.0)
	print('Q1 nine_workers cap=%d answered=%d' % [SquadMod._assist_cap(s), picked9.size()])

	# ---- 2. five minutes of colony work, ten against nine --------------------------------------------
	var a:=W.new()
	a.trail=true
	a.skip_spider=true
	for i in 60*300: a.tick(1.0/60.0)
	var b:=W.new()
	b.trail=true
	b.skip_spider=true
	b.workers.remove_at(9)
	b.atlas.nursery['lost']=1
	for i in 60*300: b.tick(1.0/60.0)
	print('Q2 five_min ten stocks=%d outposts=%d | nine stocks=%d outposts=%d' % [int(a.stocks), int(a.stocks)/ExpMod.OUTPOST_COST, int(b.stocks), int(b.stocks)/ExpMod.OUTPOST_COST])

	# ---- 3. is a trip ever refused for want of ants? -------------------------------------------------
	var r:=W.new()
	r.trail=true
	r.skip_spider=true
	r.inside=false
	r.deep=false
	r.zone=0
	r.p=Vector2(0,-40)
	r.stocks=9
	var allowed10:=ExpMod.can_deploy(r)
	while r.workers.size()>1: r.workers.remove_at(r.workers.size()-1)
	r.atlas.nursery['lost']=9
	var allowed1:=ExpMod.can_deploy(r)
	print('Q3 ten_workers_trip=%s one_worker_trip=%s stocks=%d' % [str(allowed10), str(allowed1), int(r.stocks)])
	r.say('ex_no_stock')
	print('Q3 line_on_refusal="%s"' % str(r.notice))
	quit(0)
