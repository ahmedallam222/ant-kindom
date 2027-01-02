extends SceneTree
## The session goal: what the player is working toward across a whole sitting.
## The colony campaign has six chapters with real conditions, but a chapter used to show only its name, and
## finishing one happened in silence: the player had to open the journal to find out, and had no way to tell
## whether they were close to anything. A goal the player cannot see is not a goal.
const W=preload('res://src/World.gd')
const C=preload('res://src/Campaign.gd')
const Words=preload('res://content/P23Words.gd')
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
	return s

func _initialize() -> void:
	# ---- progress is a number, not a feeling --------------------------------------------------------
	var s:=fresh()
	s.stocks=3
	var pr:Array=C.progress(s,'ch_forage')
	check(int(pr[0])==3 and int(pr[1])==8,'A1 the first chapter shows what the stores hold out of what it needs')
	s.stocks=8
	pr=C.progress(s,'ch_forage')
	check(int(pr[0])==8,'A2 the count reaches the target it is measured against')
	s.stocks=40
	pr=C.progress(s,'ch_forage')
	check(int(pr[0])==8,'A3 the count never runs past its target')

	var lm:=fresh()
	lm.landmarks['honey_taken']=true
	lm.landmarks['watch_taken']=true
	pr=C.progress(lm,'ch_landmarks')
	check(int(pr[0])==2 and int(pr[1])==4,'B1 four landmark expeditions read two of four')
	var tt:=fresh()
	pr=C.progress(tt,'ch_territory')
	check(int(pr[1])==W.TerrMod.SECTORS.size(),'B2 the territory chapter counts against every sector')
	var bb:=fresh()
	bb.bosses['mantis']['defeated']=true
	pr=C.progress(bb,'ch_bosses')
	check(int(pr[0])==1 and int(pr[1])==2,'B3 the boss chapter counts the two bosses')

	# ---- finishing a chapter is said out loud, once -------------------------------------------------
	var f:=fresh()
	f.stocks=8
	f.changed=''
	f.notice=''
	C.step(f,1.0/60.0,true)
	check(bool(C.blob(f).done.get('ch_forage',false)),'C1 the first chapter completes on its own condition')
	check(str(f.changed)=='camp_done','C2 the line carries the chapter finishing')
	check(str(f.notice)=='camp_done','C3 the notice says it too')
	var said:=str(f.notice)
	f.notice=''
	C.step(f,1.0/60.0,true)
	check(str(f.notice)=='' and said=='camp_done','C4 it is said once, not every frame after')

	# ---- and the campaign moves on ------------------------------------------------------------------
	check(String(C.blob(f).chapter)=='ch_landmarks','D1 the next chapter is the one now being worked on')

	# ---- the claim is still the reward --------------------------------------------------------------
	check(C.claim_chapter(f,'ch_forage'),'E1 the finished chapter can be claimed')
	check(int(f.stocks)==11,'E2 claiming pays three rations')
	check(not C.claim_chapter(f,'ch_forage'),'E3 it cannot be claimed twice')

	# ---- the reward follows the work ---------------------------------------------------------------
	check(C.chapter_reward('ch_forage')==3,'G1 the founding chapter still pays three rations')
	check(C.chapter_reward('ch_bosses')==12 and C.chapter_reward('ch_territory')==10,'G2 the long chapters pay for themselves')
	var worth:=true
	for ch in C.CHAPTERS:
		var r:=C.chapter_reward(String(ch.id))
		if r<3: worth=false
	check(worth,'G3 no chapter pays less than the founding chapter')
	var pay:=fresh()
	pay.stocks=0
	pay.quests['campaign']=C.blob(pay)
	var pc:Dictionary=C.blob(pay)
	pc.done['ch_bosses']=true
	pay.quests['campaign']=pc
	C.claim_chapter(pay,'ch_bosses')
	check(int(pay.stocks)==12,'G4 claiming the boss chapter pays twelve rations')

	# ---- the line has words in both languages --------------------------------------------------------
	var pair:Array=Words.TXT.get('camp_done',[])
	check(pair.size()==2 and String(pair[0]).length()>0 and String(pair[1]).length()>0,'F1 the chapter line is in both languages')
	for k in ['ch_forage','ch_landmarks','ch_mutate','ch_territory','ch_bosses','ch_survive']:
		var t:Array=Words.TXT.get(k,[])
		check(t.size()==2 and String(t[1]).length()>0,'F2 %s is named in both languages' % k)
	print('TOTAL ',passed,' passed, ',failed,' failed')
	quit(1 if failed else 0)
