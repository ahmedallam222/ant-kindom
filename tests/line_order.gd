extends SceneTree
## What the line says, and in what order.
## The line answers "what do I do now", so the honest answer is the thing in front of the player: the local and
## concrete first, the colony campaign's chapter second, the story chain last. And it must not say the same
## sentence twice in a row, or a player standing still reads it ten times and learns to ignore it.
const W=preload('res://src/World.gd')
const A=preload("res://src/Atlas.gd")
const Hud=preload('res://src/Hud.gd')
var failed:=0
var passed:=0
func check(value:bool,test:String) -> void:
	if value:
		passed+=1
		print('PASS | ',test)
	else:
		failed+=1
		print('FAIL | ',test)

func _initialize() -> void:
	var main = load("res://Main.tscn").instantiate()
	root.add_child(main)
	for i in 20: await process_frame
	main.command('slot0')
	for i in 12: await process_frame
	var s = main.s
	var ui = main.ui
	# Past the opening, standing on the surface with food still around: nothing local claims the line.
	s.inside=false
	s.deep=false
	s.zone=0
	s.trips=3
	for k in ['od_done','od_queen_done','d_shaft']: s.known.append(k)
	s.changed=''
	s.changed_until=0.0
	s.cargo=''
	s.remaining=12

	# ---- the campaign speaks before the story chain ---------------------------------------------------
	var camp:Dictionary=W.CampMod.blob(s)
	var cid:=String(camp.get('chapter',''))
	check(cid=='ch_forage' or cid=='ch_landmarks','A0 the colony is on a campaign chapter')
	check(ui.campaign_key()==cid,'A1 the chapter is the session line when nothing local claims it')
	var shown:String=ui.guidance_key()
	check(shown==cid or shown=='od_farm' or shown=='od_trip','A2 the line names the chapter, not the story')

	# ---- a local thing still wins ---------------------------------------------------------------------
	s.remaining=0
	s.colony_rooms['fungus']=0
	s.colony_rooms['aphid']=0
	check(ui.local_key()=='od_farm','B1 a local step exists when the larder is empty')
	ui.line_key=''
	ui.line_at=0.0
	var first:String=ui.guidance_key()
	check(first=='od_farm','B2 the local step takes the line ahead of the chapter')
	s.remaining=12

	# ---- the same sentence does not sit there forever -------------------------------------------------
	s.seconds=0.0
	ui.line_key=''
	ui.line_at=0.0
	var a1:String=ui.guidance_key()
	var a2:String=ui.guidance_key()
	check(a1==a2 and a1==cid,'C1 the chapter holds the line while it is fresh')
	s.seconds=Hud.LINE_HOLD+1.0
	var a3:String=ui.guidance_key()
	check(a3!=a1 and a3!='','C2 after the hold the next candidate speaks instead of repeating')
	s.seconds=Hud.LINE_HOLD*2.0+2.0
	var a4:String=ui.guidance_key()
	check(a4!=a3,'C3 and the line keeps moving rather than sticking on the second sentence')

	# ---- with the campaign finished the story chain gets its turn --------------------------------------
	var done_all:=W.CampMod.blob(s)
	for ch in W.CampMod.CHAPTERS: done_all.done[String(ch.id)]=true
	done_all['chapter']='ch_survive'
	s.quests['campaign']=done_all
	check(ui.campaign_key()=='','D1 a finished campaign says nothing')
	ui.line_key=''
	ui.line_at=0.0
	var story:String=ui.guidance_key()
	check(story==A.objective(s) or story=='','D2 the story chain is what is left')

	# ---- the opening still owns the line -------------------------------------------------------------
	var fresh:=W.new()
	main.s=fresh
	main.ui.s=fresh
	ui.line_key=''
	ui.line_at=0.0
	check(ui.guidance_key()=='od_gather','E1 the first frame of a new game is still the opening sentence')

	print('TOTAL ',passed,' passed, ',failed,' failed')
	quit(1 if failed else 0)
