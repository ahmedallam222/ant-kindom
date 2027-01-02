extends SceneTree
## Fewer ants standing means less help. A trip does not cost ants, so the squad is where a loss has to bite:
## cap = min(upgrade cap, floor(standing / 2)). One loss is affordable, a streak is a problem, and the line
## names the colony rather than the upgrade, because a player told the wrong reason looks in the wrong place.
const W=preload('res://src/World.gd')
const SquadMod=preload('res://src/Squad.gd')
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

func _initialize() -> void:
	var s:=fresh()
	crowd(s)
	check(SquadMod._upgrade_cap(s)==4,'A1 the base upgrades alone allow four helpers')
	check(SquadMod._assist_cap(s)==4,'A2 ten standing keep the four the upgrades allow')
	check(SquadMod._pick_assist(s,s.p,14.0).size()==4,'A3 four answer with ten standing')

	var nine:=fresh()
	cut(nine,1)
	crowd(nine)
	check(SquadMod._assist_cap(nine)==4,'B1 nine standing still keep four: one loss is affordable')
	check(SquadMod._pick_assist(nine,nine.p,14.0).size()==4,'B2 four still answer with nine standing')
	check(not SquadMod.short_of_ants(nine),'B3 one loss is not the colony being short')

	var seven:=fresh()
	cut(seven,3)
	crowd(seven)
	check(SquadMod._assist_cap(seven)==3,'C1 seven standing drop the squad to three')
	check(SquadMod._pick_assist(seven,seven.p,14.0).size()==3,'C2 three answer with seven standing')
	check(SquadMod.short_of_ants(seven),'C3 the colony is what is short now')

	var five:=fresh()
	cut(five,5)
	crowd(five)
	check(SquadMod._assist_cap(five)==2,'D1 five standing allow two helpers')

	var one:=fresh()
	cut(one,9)
	crowd(one)
	check(SquadMod._assist_cap(one)==0,'D2 a colony of one sends nobody')

	# ---- upgrades still cap the squad, and a bigger colony still cannot exceed them ------------------
	var up:=fresh()
	up.colony_rooms['brood']=3
	crowd(up)
	check(SquadMod._upgrade_cap(up)==7 and SquadMod._assist_cap(up)==5,'E1 upgrades raise the ceiling, half the colony still binds')
	up.workers.append({'id':up.new_worker_id(),'at':up.p,'load':false,'goal':0,'delay':0.0,'informed':false,'side':0,'via':false})
	for i in 8: up.workers.append({'id':up.new_worker_id(),'at':up.p,'load':false,'goal':0,'delay':0.0,'informed':false,'side':0,'via':false})
	crowd(up)
	check(SquadMod._assist_cap(up)==7,'E2 a large colony gets the full upgrade cap')

	# ---- a helper already out is not yanked when the cap drops ---------------------------------------
	var mid:=fresh()
	cut(mid,3)
	crowd(mid)
	var out:Array=SquadMod._pick_assist(mid,mid.p,14.0)
	check(out.size()==3,'F1 three helpers are out')
	cut(mid,3)
	crowd(mid)
	check(SquadMod._assist_cap(mid)==2,'F2 the cap fell to two while they are out')
	var after:Array=SquadMod._pick_assist(mid,mid.p,14.0,out)
	check(after.size()==3 and after.has(out[0]) and after.has(out[1]) and after.has(out[2]),'F3 the three already out stay out')

	# ---- the line names the colony, not the upgrade --------------------------------------------------
	var line:=fresh()
	cut(line,3)
	line.say('')
	SquadMod.order_attack(line)
	check(str(line.notice)=='sq_short_colony','G1 the order says the colony is short')
	var full:=fresh()
	full.say('')
	SquadMod.order_attack(full)
	check(str(full.notice)!='sq_short_colony','G2 a colony with enough ants is not told it is short')
	var pair:Array=Words.TXT.get('sq_short_colony',[])
	check(pair.size()==2 and String(pair[0]).length()>0 and String(pair[1]).length()>0,'G3 the line exists in both languages')

	# ---- the state stays valid and saves ------------------------------------------------------------------
	var d:Dictionary=SquadMod.order_attack(full)
	check(SquadMod.valid(d),'H1 the squad state validates with a helper list')
	check(d.get('helpers') is Array,'H2 the squad remembers who is out')
	print('TOTAL ',passed,' passed, ',failed,' failed')
	quit(1 if failed else 0)
