extends SceneTree
# 07B: Nova after the storm. Early rescue, late arrival with feed or escort,
# save/restore mid-escort, absence without credit, and save validation.
const W=preload('res://src/World.gd')
const B=preload('res://src/Companion.gd')
const C=preload('res://src/NovaCare.gd')
const Store=preload('res://src/Save.gd')
const Hud=preload('res://src/Hud.gd')
var s:=W.new()
var errors:=0
var passed:=0
func check(ok:bool,label:String)->void:
	print(('PASS' if ok else 'FAIL')+' | '+label)
	if ok: passed+=1
	else: errors+=1

func walk(q:Vector2,limit:int=1500)->bool:
	for j in limit:
		if s.at(q,.3): return true
		s.tick(.04,(q-s.p).limit_length())
	return false

func chase()->bool:
	for j in 1500:
		if s.at(s.scout,1.0): return true
		s.tick(.04,(s.scout-s.p).limit_length())
	return false

func outside()->void:
	check(walk(W.EXIT) and s.action()=='exit','walk to nest exit')
	s.interact()
	check(not s.inside,'leave the nest on foot')

func early()->void:
	s=W.new()
	s.inside=false
	s.p=W.ANCHOR
	s.tick(.04)
	check(s.action()=='cut','early arrival can still cut the silk')
	s.interact()
	check(s.nova in ['prevented','freed'] and s.rescuer=='player' and C.action(s)=='' and not C.escorting(s),'early rescue keeps first rescuer and offers no escort')

func late()->W:
	s=W.new()
	for j in 1900: s.tick(.05)
	check(s.nova=='injured' and s.rescuer=='' and s.bond.trust==0 and s.known.is_empty(),'unattended 90 s: Nova escapes hurt, no credit, no knowledge')
	outside()
	check(walk(W.WEB+Vector2(-1,3)),'walk to the web site')
	check(s.known.has('nv_torn') and Hud.words().has('nv_torn'),'torn web and drag marks are learned on site only')
	check(chase() and s.known.has('alone'),'follow the tracks and find Nova')
	return s

func feed_still_works(base:W)->void:
	var t:=W.new()
	t.restore(base.snapshot())
	t.cargo='sugar'
	check(B.prompt(t)=='nurse_nova','late feed option preserved')
	B.request(t)
	check(t.bond.aid and t.bond.trust==1 and t.cargo=='' and t.rescuer=='' and C.action(t)=='','feeding heals once and closes the escort route')

func roundtrip(tag:String)->void:
	var store:=Store.new(708)
	store.base='user://nova_test_'+tag+str(Time.get_ticks_usec())+'_'
	var ok:=store.commit(s)
	check(ok,'commit valid save '+tag)
	if not ok: return
	var copy:=W.new()
	copy.restore(store.load_best())
	check(copy.bond==s.bond and copy.scout==s.scout and copy.p==s.p,'restore escort state '+tag)
	s=copy
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.base+'1'))

func escort_steps(n:int)->void:
	for j in n:
		var ahead:Vector2=s.scout+s.scout.direction_to(C.NURSE)*1.4
		s.tick(.04,(ahead-s.p).limit_length()*.6)

func escort()->void:
	check(s.action()=='nv_lead','empty jaws near Nova offer the nurse escort')
	check(B.prompt(s)=='talk_nova','companion button still asks for food')
	var memory0:int=s.bond.memory.size()
	s.interact()
	var c:Dictionary=s.bond.care
	check(c.stage=='leading' and s.bond.order=='escort' and not s.bond.aid and s.bond.trust==0,'accepting the escort grants nothing yet')
	var q0:=s.scout
	escort_steps(60)
	check(c.progress>0 and s.scout.distance_to(q0)>.5 and s.scout.distance_to(q0)<4,'Nova limps on foot at injured pace')
	roundtrip('mid')
	var saved:Dictionary=s.bond.duplicate(true)
	var notes:=s.known.duplicate()
	s.resume_at(1000)
	var twin:=W.new()
	twin.restore(s.snapshot())
	twin.resume_at(1300)
	twin.resume_at(1900)
	s.resume_at(1900)
	check(s.bond.care==saved.care and twin.bond.care==saved.care and s.bond.trust==0 and twin.bond.trust==0 and s.known==notes,'single and split absence give no progress or credit')
	s.begin_play(1900)
	var stop:=s.scout
	check(walk(s.scout+Vector2(9,0)),'walk away from Nova')
	s.tick(.04)
	check(s.bond.care.stage=='waiting' and s.scout==stop,'Nova waits when the player leaves')
	check(walk(stop+Vector2(1,0)),'walk back to Nova')
	s.tick(.04)
	check(s.bond.care.stage=='leading','Nova resumes when the player returns')
	escort_steps(2600)
	check(s.bond.care.stage=='home' and s.scout==C.NURSE,'escort reaches the nurse')
	check(s.bond.aid and s.bond.trust==1 and s.rescuer=='' and s.nova=='injured','trust once, rescuer and injury history unchanged')
	check(s.bond.memory.size()>memory0 and s.bond.memory.back()[0]=='nursed' and s.known.has('nv_nursed'),'Nova remembers the escort')
	check(s.action()!='nv_lead' and B.prompt(s) in ['call_nova','stop_nova',''],'no repeat reward after healing')
	B.request(s)
	check(s.bond.trust==1,'calling after the nurse does not add trust')
	roundtrip('home')
	check(C.valid(s.snapshot()),'healed state validates')

func validation()->void:
	var good:=s.snapshot()
	var bad:Dictionary=good.duplicate(true)
	bad.bond.aid=false
	check(not C.valid(bad),'reject healed stage without aid')
	bad=good.duplicate(true)
	bad.bond.care.progress=1.7
	check(not C.valid(bad),'reject out-of-range progress')
	bad=good.duplicate(true)
	bad.bond.care={'stage':'none','progress':0.0,'from':Vector2.ZERO}
	bad.bond.order='escort'
	check(not C.valid(bad),'reject escort order without escort stage')
	bad=good.duplicate(true)
	bad.bond.erase('care')
	bad.bond.order='wait'
	check(C.valid(bad),'legacy bond without care is accepted')
	var store:=Store.new(709)
	store.base='user://nova_legacy_'+str(Time.get_ticks_usec())+'_'
	var legacy:=W.new()
	legacy.restore(bad)
	check(store.commit(legacy),'legacy save commits')
	var back:=W.new()
	back.restore(store.load_best())
	check(not back.bond.has('care') and C.get_state(back).stage=='none','legacy restore defaults to no escort')
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.base+'1'))

func fed_midway(base:W)->void:
	var t:=W.new()
	t.restore(base.snapshot())
	s=t
	s.interact()
	escort_steps(20)
	s.cargo='crumb'
	B.request(s)
	check(C.valid(s.snapshot()),'immediate pause after feeding is saveable')
	s.tick(.04)
	check(s.bond.aid and s.bond.trust==1 and not C.escorting(s) and s.bond.order=='wait' and C.valid(s.snapshot()),'feeding mid-escort ends the escort without double trust')

func words()->void:
	var ok:=true
	for k in C.TXT:
		var pair:Array=C.TXT[k]
		ok=ok and pair.size()==2 and pair[0]!='' and pair[1]!='' and pair[0]!=pair[1]
	check(ok,'all 07B keys have Arabic and English')

func _initialize()->void:
	early()
	var base:=late()
	feed_still_works(base)
	var keep:=W.new()
	keep.restore(base.snapshot())
	escort()
	validation()
	fed_midway(keep)
	words()
	print('TOTAL ',passed,' passed, ',errors,' failed')
	quit(1 if errors else 0)
