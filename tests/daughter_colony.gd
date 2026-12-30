extends SceneTree
## Founding the daughter colony is the biggest reward in the catalogue and it used to be one free tap
## in the journal from the first minute. It now needs brood the colony actually raised and stores it
## actually has, and this walks a new game to the moment the button can appear to prove the cost is
## payable there.
const W=preload('res://src/World.gd')
const D=preload('res://src/Depths.gd')
const Q=preload('res://src/Quests.gd')
var bad:=0
func ok(c:bool,m:String) -> void:
	print(('PASS | ' if c else 'FAIL | ')+m)
	if not c: bad+=1
func crumb(s) -> Vector2:
	var best:=Vector2.INF
	var bd:=1e12
	for it in s.items:
		if bool(it.get('inside',false)) != s.inside: continue
		var at:Vector2=it.get('at',Vector2.ZERO)
		var d:=at.distance_squared_to(s.p)
		if d<bd: bd=d; best=at
	return best
func _initialize() -> void:
	var s=W.new()
	s.p=W.NEST_SPAWN
	# 1. A new game cannot found anything, and the button is not offered.
	ok(not W.LifeMod.can_found_daughter(s),'a new game cannot found the daughter colony')
	var st0:=int(s.stocks)
	ok(not W.LifeMod.found_daughter_colony(s),'tapping it does nothing')
	ok(int(s.stocks)==st0 and not bool(s.life.get('daughter_colony',false)),'and costs nothing because nothing happened')
	# 2. Play the opening and go below once.
	s.p=crumb(s); s.interact()
	s.p=W.STORE; s.interact()
	s.p=W.A.Nursery.QUEEN
	for i in 200: s.tick(1.0/60.0,Vector2.ZERO)
	s.interact()
	for i in 200: s.tick(1.0/60.0,Vector2.ZERO)
	ok(s.known.has('od_queen_done'),'the queen takes the first egg (%s)' % str(s.known.has('od_queen_done')))
	ok(not W.LifeMod.can_found_daughter(s),'still not offered: nothing raised and never below')
	# 3. Raise two workers from the queen, above ground, before going below.
	var guard:=0
	while int(s.atlas.nursery.get('born',0))<2 and guard<40000:
		s.p=W.A.Nursery.QUEEN
		s.interact()
		s.tick(1.0/60.0,Vector2.ZERO)
		guard+=1
	ok(int(s.atlas.nursery.get('born',0))>=2,'two workers can be raised (%d born, %.0fs)' % [int(s.atlas.nursery.get('born',0)),guard/60.0])
	s.p=D.NEST; s.interact()
	ok(s.known.has('d_shaft'),'the player has been below once')
	# 4. At the moment it can appear, the price has to be payable.
	var st1:=int(s.stocks)
	ok(W.LifeMod.can_found_daughter(s),'the daughter colony can be founded now (stocks %d)' % st1)
	ok(st1>=W.LifeMod.DAUGHTER_STOCKS,'and the price is payable at that moment (%d >= %d)' % [st1,W.LifeMod.DAUGHTER_STOCKS])
	# 5. Paying it does what it says.
	var gen1:=int(s.life.get('generation',1))
	ok(W.LifeMod.found_daughter_colony(s),'founding it succeeds')
	ok(int(s.stocks)==st1-W.LifeMod.DAUGHTER_STOCKS,'it costs %d stocks (%d -> %d)' % [W.LifeMod.DAUGHTER_STOCKS,st1,int(s.stocks)])
	ok(bool(s.life.get('daughter_colony',false)),'the daughter colony exists')
	ok(int(s.life.get('generation',1))==gen1+1,'the generation went up (%d -> %d)' % [gen1,int(s.life.get('generation',1))])
	# Quest checks only run while the player is live (not below, not indoors), so come back up first.
	s.p=D.SHAFT; s.interact()
	s.p=W.EXIT; s.interact()
	for i in 120: s.tick(1.0/60.0,Vector2.ZERO)
	ok(bool(s.quests.get('done',{}).get('q_daughter_kingdom',false)),'the quest completes')
	var before:=int(s.stocks)
	ok(Q.claim(s,'q_daughter_kingdom'),'and the reward can be claimed')
	ok(int(s.stocks)==before+5,'the reward is 5 stocks (%d -> %d)' % [before,int(s.stocks)])
	ok(not W.LifeMod.can_found_daughter(s),'it cannot be founded twice')
	print('daughter_colony: %d failed' % bad)
	quit(1 if bad>0 else 0)
