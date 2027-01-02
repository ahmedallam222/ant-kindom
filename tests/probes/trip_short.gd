extends SceneTree
## Does a short colony slow the trip, or only the help at home?
## The squad cap already bites on helpers. This measures whether anything in the trip itself - the haul a
## forage node gives, what a bank pays, the cost of an outpost - reads how many ants are standing, or
## whether a colony of five walks out and comes back with exactly what a colony of ten does.
const W=preload('res://src/World.gd')
const ExpMod=preload('res://src/Expedition.gd')
const SquadMod=preload('res://src/Squad.gd')

func fresh(standing:int) -> W:
	var s:=W.new()
	s.trail=true
	s.skip_spider=true
	s.inside=false
	s.deep=false
	s.zone=0
	s.p=Vector2(0,18)
	while s.workers.size()>standing:
		s.workers.remove_at(s.workers.size()-1)
	s.atlas.nursery['lost']=10-standing
	s.stocks=20
	return s

## One trip as the player actually makes it: walk out to a node 40 m from the nest, take three helpings
## while the cooldown allows, walk back, bank.
func trip(standing:int) -> Dictionary:
	var s:=fresh(standing)
	s.p=Vector2(0,18-40.0)
	for i in 60*20: s.tick(1.0/60.0)
	var gained:=0
	for i in 3:
		var g:=ExpMod.grant_forage(s,'seed')
		for k:String in g: gained+=int(g[k])
		for j in 60*8: s.tick(1.0/60.0)
	var before:=int(s.stocks)
	s.p=Vector2(0,18)
	for i in 60*2: s.tick(1.0/60.0)
	var banked:=ExpMod.bank(s)
	return {'gained':gained,'banked':banked,'stocks':int(s.stocks),'before':before,
		'haul':ExpMod.haul_total(ExpMod.blob(s)),'mult':float(ExpMod.blob(s).last_mult)}

func _initialize() -> void:
	print('OUTPOST_COST=%d MAX_OUTPOSTS=%d' % [ExpMod.OUTPOST_COST, ExpMod.MAX_OUTPOSTS])
	for n in [10,7,5,3]:
		var s:=fresh(n)
		for w:Dictionary in s.workers: w['at']=s.p+Vector2(1.0,0.0)
		var cap:=SquadMod._assist_cap(s)
		var answered:=SquadMod._pick_assist(s,s.p,14.0).size()
		var t:=trip(n)
		print('TRIP standing=%d assist_cap=%d answered=%d gained=%d banked=%d mult=%.2f' % [n,cap,answered,int(t.gained),int(t.banked),float(t.mult)])
	# Night and distance are the only things the haul listens to: show the mult at the same spot for a
	# full colony, so a short one cannot be blamed for what it does not touch.
	var a:=fresh(10)
	a.p=Vector2(0,18-40.0)
	for i in 60: a.tick(1.0/60.0)
	var b:=fresh(3)
	b.p=Vector2(0,18-40.0)
	for i in 60: b.tick(1.0/60.0)
	print('MULT ten=%.3f three=%.3f' % [ExpMod.risk_mult(a), ExpMod.risk_mult(b)])
	# What the short colony does lose: help while out. A fight on the trip is where the squad answers.
	var c:=fresh(10)
	c.p=Vector2(0,18-40.0)
	var d:=fresh(5)
	d.p=Vector2(0,18-40.0)
	for w:Dictionary in c.workers: w['at']=c.p+Vector2(1.0,0.0)
	for w:Dictionary in d.workers: w['at']=d.p+Vector2(1.0,0.0)
	print('HELP ten=%d five=%d' % [SquadMod._pick_assist(c,c.p,14.0).size(), SquadMod._pick_assist(d,d.p,14.0).size()])
