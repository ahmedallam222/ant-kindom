extends SceneTree
## The squad's number on the button. A short colony is not slowed down on the trip - measured, the trip
## gives and banks the same haul at ten, seven, five and three standing, because the player is one ant -
## so the cost lands here: helpers deal 3.2 damage a second each, and 2/4 is a fight that takes twice as
## long. A player who cannot see the number reads a slow fight as bad luck.
const W=preload('res://src/World.gd')
const SquadMod=preload('res://src/Squad.gd')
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
	s.inside=false
	s.deep=false
	s.zone=0
	s.p=Vector2(0,-40)
	return s
func cut(s:W,n:int) -> void:
	for i in n: s.workers.remove_at(s.workers.size()-1)
	s.atlas.nursery['lost']=int(s.atlas.nursery.get('lost',0))+n
## Everybody standing within reach, so only the cap decides how many answer.
func crowd(s:W) -> void:
	for w:Dictionary in s.workers: w['at']=s.p+Vector2(1.0,0.0)
func answer(s:W) -> void:
	crowd(s)
	SquadMod.step(s,1.0/60.0,true)

func _initialize() -> void:
	var ten:=fresh()
	answer(ten)
	check(SquadMod.count_text(ten)=='4/4','A1 ten standing read four of four')

	var seven:=fresh()
	cut(seven,3)
	answer(seven)
	check(SquadMod.count_text(seven)=='3/4','B1 seven standing read three of four')
	check(SquadMod.short_of_ants(seven),'B2 and the colony is what is short')

	var five:=fresh()
	cut(five,5)
	answer(five)
	check(SquadMod.count_text(five)=='2/4','C1 five standing read two of four')

	var one:=fresh()
	cut(one,9)
	answer(one)
	check(SquadMod.count_text(one)=='0/4','D1 a single ant reads nothing of four')

	# The number is what the upgrades allow, not what the ants allow: a colony that bought a brood room
	# sees the larger allowance even while it is short, so the shortfall is visible rather than hidden.
	var brood:=fresh()
	cut(brood,3)
	brood.colony_rooms['brood']=1
	answer(brood)
	check(SquadMod.count_text(brood)=='3/5','E1 a brood room shows five allowed with three answering')

	# A cap of zero is a colony of one. It used to read best_d[-1] every frame a worker stood in reach,
	# so the single-ant colony ran on an engine error while it still answered nobody.
	var solo:=fresh()
	cut(solo,9)
	var kept:=SquadMod._pick_assist(solo,solo.p,14.0,[int(solo.workers[0].get('id',0))])
	check(kept.size()==1,'F1 a single-ant colony answers nobody but keeps a helper already out')
	check(SquadMod._pick_assist(solo,solo.p,14.0).size()==0,'F2 and sends nobody new')

	print('RESULT passed=%d failed=%d' % [passed,failed])
	quit(1 if failed>0 else 0)
