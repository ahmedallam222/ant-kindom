extends SceneTree
const W=preload('res://src/World.gd')
const Store=preload('res://src/Save.gd')
var s:=parked()
var errors:=0
func check(ok:bool,label:String)->void:
	print(('PASS' if ok else 'FAIL')+' | '+label)
	if not ok: errors+=1

func walk(q:Vector2,fast:bool=false)->bool:
	for j in 1200:
		if s.at(q,.25): return true
		s.tick(.04,(q-s.p).limit_length(),fast)
	return false

func late()->void:
	s=parked()
	for j in 3600: s.tick(.05)
	check(s.taken==6 and not s.share and s.known.is_empty(),'unattended caravan takes the last crumb without teaching the player')
	check(walk(W.EXIT) and s.action()=='exit','walk to nest exit')
	s.interact()
	check(walk(Vector2(17,15)) and walk(W.COOKIE),'walk from garden entrance to empty biscuit site')
	check(s.known.has('rp_tracks') and not s.known.has('biscuit'),'no false approaching notice after depletion')
	check(s.action()=='rp_lead','arriving late offers a second route')

func roundtrip()->void:
	var store:=Store.new(707)
	store.base='user://red_test_'+str(Time.get_ticks_usec())+'_'
	var ok:=store.commit(s)
	check(ok,'commit slot with valid A03 progress')
	if not ok: return
	var copy:=parked()
	copy.restore(store.load_best())
	check(copy.p==s.p and copy.share==s.share and copy.atlas.pact==s.atlas.pact and s.cargo==copy.cargo,'restore complete pact and cargo')
	s=copy
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.base+'1'))

func escort()->void:
	s.interact()
	check(s.atlas.pact.stage=='guiding' and not s.share,'acceptance alone is not an alliance')
	var bearing:=W.COOKIE.direction_to(W.RED)
	for i in 18: s.tick(.05,bearing*.75)
	check(s.atlas.pact.progress>0 and s.atlas.pact.progress<.3,'visible scout travels on foot')
	roundtrip()
	var saved:Dictionary=s.atlas.pact.duplicate()
	var notes:=s.known.duplicate()
	s.resume_at(1000)
	var twin:=parked()
	twin.restore(s.snapshot())
	twin.resume_at(1200)
	twin.resume_at(1800)
	s.resume_at(1800)
	check(s.atlas.pact==saved and twin.atlas.pact==saved and not s.share and s.known==notes,'single and split absence do not earn trust or reports')
	s.begin_play(1800)
	s.tick(.05)
	check(s.atlas.pact.stage=='waiting','far from player after sheltering, holds position')
	var q:=W.A.Pact.pos(s.atlas.pact)
	check(walk(Vector2(17,15)) and walk(q) and s.atlas.pact.stage=='guiding','walk back from shelter and recover scout')
	var old:=s.snapshot()
	var progress:Array=[]
	for rain in [0,1]:
		s.restore(old)
		s.overcast=rain
		for j in 24: s.tick(.05,bearing*.77)
		progress.append(s.atlas.pact.progress)
	check(progress[0]>progress[1],'rain slows guide pace')
	check(walk(W.RED,true) and s.atlas.pact.stage=='waiting' and not s.share,'sprinting alone cannot sign escort pact')
	var still:float=s.atlas.pact.progress
	for j in 60: s.tick(.05)
	check(still==s.atlas.pact.progress,'no progress by waiting at destination')
	check(walk(W.A.Pact.pos(s.atlas.pact)),'retrieve scout after sprint')
	for j in 400:
		if s.atlas.pact.stage=='home': break
		s.tick(.05,(W.RED-s.p).limit_length(.39))
	check(s.atlas.pact.stage=='home' and not s.share and s.action()=='rp_seal','escort in rain requires explicit final handshake')
	s.interact()
	check(s.share and s.atlas.pact.via=='escort' and s.taken==6 and s.stocks==12,'alliance without respawn or free stock')
	roundtrip()
	W.A.Pact.act(s,'rp_seal')
	check(s.action()!='rp_seal' and s.stocks==12,'cannot sign twice')
	for j in 1800: s.tick(.05)
	check(s.lake.bridge and s.lake.built_by=='red','red ants build the lagoon bridge during rain')

func offer()->void:
	for kind in ['crumb','sugar','fungus']:
		s=parked()
		s.inside=false
		s.taken=6
		s.p=W.RED
		s.cargo=kind
		s.house.a7='dispute'
		check(s.action()=='rp_offer','eligible food '+kind)
		s.interact()
		check(s.share and s.cargo=='' and s.atlas.pact.offering==kind and s.atlas.pact.truce,'one offering and truce '+kind)
		check(s.stocks==12 and s.house.a7=='secret','no trade payout at red nest')
		s.cargo='seed'
		W.A.Pact.act(s,'rp_offer')
		check(s.cargo=='seed','repeat cannot spend new cargo')
		s.cargo=''
		s.zone=2
		s.p=W.A.House.SLC
		check(s.action()=='h_mark','second chance to mark the wall')
		s.interact()
		check(s.stocks==14 and s.house.a7=='trade','trade settled in person')
	roundtrip()
	s.interact()
	check(s.stocks==14 and s.action()!='h_mark','no repeat trade after loading')

func checks()->void:
	s=parked()
	s.inside=false
	s.p=W.COOKIE
	check(s.action()=='split','early sharing remains available')
	s.interact()
	s.taken=6
	check(not W.A.Pact.pending(s),'early ally gets no duplicate pact')
	s=parked()
	s.inside=false
	s.taken=5
	s.p=W.COOKIE
	s.caravan=Vector2(21,-9)
	s.chomp()
	for i in 280: s.tick(.05)
	check(s.caravan==W.RED and s.taken==6,'player taking last piece sends empty caravan home')
	s.p=W.RED
	s.cargo='pearl'
	check(s.action()=='drop','quest pearl protected')
	s.cargo='seed'
	check(s.action()=='drop','seed protected')
	s.cargo='fungus'
	for layer in ['deep','inside','house','sea','swim']:
		var other:=parked()
		other.restore(s.snapshot())
		match layer:
			'deep': other.deep=true
			'inside': other.inside=true
			'house': other.zone=2
			'sea': other.atlas.sea.active=true
			'swim': other.atlas.sea.swim=true
		W.A.Pact.act(other,'rp_offer')
		check(not other.share and other.cargo=='fungus','no cross-layer pact '+layer)
	for malformed in [{'progress':NAN},{'stage':'signed'},{'progress':1.2},{'via':'food'},{'stage':'home'},{'stage':'forged'}]:
		var data:=s.snapshot()
		data.atlas.pact.merge(malformed,true)
		check(not W.A.Pact.valid(data),'reject inconsistent pact '+str(malformed))
	var old:=s.snapshot()
	old.atlas.erase('pact')
	s.restore(old)
	check(s.action()=='rp_offer' and s.atlas.pact==W.A.Pact.make(),'legacy late arrival can negotiate')
	var bilingual:=true
	for key in W.A.Pact.TXT:
		var pair:Array=W.A.Pact.TXT[key]
		if pair.size()!=2 or pair[0].is_empty() or pair[1].is_empty(): bilingual=false
	check(bilingual,'Arabic and English text for every new key')

## These suites measure a mechanic, not the pantry. The hunger clock is parked so a ration eaten
## mid-test cannot be mistaken for the mechanic moving stock; hunger has its own suite.
func parked() -> W:
	var s := W.new()
	s.no_eat = true
	s.no_thief = true
	return s

func _initialize()->void:
	late()
	escort()
	offer()
	checks()
	print('RED PACT FAILURES ',errors)
	quit(1 if errors else 0)
