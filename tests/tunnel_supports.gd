extends SceneTree
# 07D: a player-dug branch beside the fungus farm. Support, drain or roll back; floods never trap the ant.
const W=preload('res://src/World.gd')
const D=preload('res://src/Depths.gd')
const T=preload('res://src/Tunnel.gd')
const Store=preload('res://src/Save.gd')
const Hud=preload('res://src/Hud.gd')
var good:=0
var bad:=0
func check(x:bool,name:String) -> void:
	if x: good+=1
	else: bad+=1
	print(('PASS' if x else 'FAIL')+' | '+name)
func go(s:W,t:float,dir:Vector2=Vector2.ZERO,sprint:bool=false) -> void:
	for i in roundi(60*t): s.tick(1.0/60,dir,sprint)
func cave() -> W:
	var s:=W.new()
	s.p=D.NEST
	s.interact()
	s.den.grace=0
	s.overcast=0
	return s
func walk_to(s:W,q:Vector2,limit:float=12.0) -> bool:
	var n:=0
	while s.p.distance_to(q)>0.25 and n<roundi(limit*60):
		s.tick(1.0/60,s.p.direction_to(q),false)
		n+=1
	return s.p.distance_to(q)<=0.25
func press(s:W,times:int=1) -> void:
	for i in times:
		s.interact()
		go(s,.5)
func dig(s:W) -> void:
	s.p=T.FACE
	press(s,3)
func brace(s:W) -> void:
	for i in 2:
		s.p=T.FACE
		s.cargo='seed'
		s.interact()
func in_tunnel(s:W) -> bool:
	return s.deep and T.inside(s.p)

func _initialize() -> void:
	var s:=cave()
	check(s.den.tunnel.stage=='none' and s.den.tunnel.beams==0,'Fresh cave has an untouched branch wall')
	s.p=T.FACE
	check(not walk_to(s,T.END,3.0) and s.p.x<=25.45,'Solid soil blocks the branch before digging')
	s.p=Vector2(21.5,11.5)
	go(s,.1)
	check(s.known.has('tn_soil'),'Loose soil beside the farm is noticed live')
	s.p=T.FACE
	var e0:=s.energy
	check(s.action()=='tn_dig','Dig is offered at the face near the farm')
	s.interact()
	s.interact()
	check(s.den.tunnel.digs==1,'Bite cooldown stops a double dig')
	go(s,.5)
	press(s,2)
	check(s.den.tunnel.stage=='raw' and s.known.has('tn_open') and s.energy<e0,'Three bites open a raw branch and cost stamina')
	# Real walk from the farm through the new branch with a crop, up into the garden and home.
	s.p=D.FARM
	s.den.harvest=0.5
	s.interact()
	check(s.cargo=='fungus','Crop taken at the farm')
	check(walk_to(s,Vector2(21,11.6)) and walk_to(s,T.FACE) and walk_to(s,T.END),'Walk from farm through the dug branch on foot')
	check(s.action()=='tn_up','Branch end leads up')
	s.interact()
	check(not s.deep and not s.inside and s.zone==0 and s.cargo=='fungus' and s.p.distance_to(T.SURF)<2.5,'Arrive in the garden beside the nest with the same crop')
	check(s.known.has('tn_shortcut') and s.den.tunnel.uses==1,'Shortcut use counted once')
	check(walk_to(s,W.HOME+Vector2(0,-1.2)) and s.action()=='enter','Nest door is a short walk from the new mouth')
	s.interact()
	s.p=W.STORE
	s.interact()
	check(s.stocks==13 and s.den.delivered==1,'Crop delivered once through the shortcut')
	check(T.length(T.ROUTE)<0.6*T.length(D.GUIDE.slice(0,6)),'Branch road is far shorter than the root road')
	s.inside=false
	s.p=T.SURF
	check(s.action()=='tn_down','Garden mouth leads back down while dry')
	s.interact()
	check(in_tunnel(s) and D.valid(s.p,s.den),'Down into the branch at a legal spot')

	# Raw branch collapses in rain, the ant and her cargo end on the cave side.
	s=cave()
	dig(s)
	s.p=T.MID
	s.cargo='pearl'
	s.items.append({'kind':'crumb','at':T.MID+Vector2(.5,0),'inside':false,'deep':true,'zone':0})
	s.overcast=1
	go(s,2.0)
	check(s.den.tunnel.stage=='none' and s.den.tunnel.collapsed==1,'Unsupported branch collapses when the garden floods')
	check(not T.inside(s.p) and D.valid(s.p,s.den) and s.cargo=='pearl','Collapse pushes the ant out with her cargo')
	var safe_items:=true
	for it:Dictionary in s.items:
		if it.get('deep',false) and T.inside(it.at): safe_items=false
	check(safe_items and s.items.back().kind=='crumb' and D.valid(s.items.back().at,s.den),'Cargo left in the branch is moved out, never lost')
	check(s.known.has('tn_collapse'),'Witnessed collapse cue')

	# Support: two real seeds become beams. It floods but holds, and never traps.
	s=cave()
	dig(s)
	s.p=T.FACE
	s.cargo='seed'
	check(s.action()=='tn_brace','Carrying a seed offers a beam')
	brace(s)
	check(s.den.tunnel.stage=='braced' and s.den.tunnel.spent==2 and s.cargo=='','Two seeds brace the branch')
	s.p=T.FACE
	s.cargo='seed'
	check(s.action()!='tn_brace','No third beam is charged')
	s.cargo=''
	s.p=T.MID
	s.cargo='fungus'
	s.overcast=1
	go(s,1.0)
	check(s.den.tunnel.stage=='braced' and s.den.tunnel.wet,'Braced branch floods but survives rain')
	check(not T.inside(s.p) and D.valid(s.p,s.den) and s.cargo=='fungus','Flood eases the ant out with cargo')
	check(not walk_to(s,T.END,2.0),'Flooded branch cannot be entered')
	var top:=W.new()
	top.restore(s.snapshot())
	top.deep=false
	top.p=T.SURF
	check(top.action()!='tn_down','Garden mouth stays shut while flooded')
	go(top,.2)
	check(top.notice=='tn_wet','Bilingual flood cue at the garden mouth')
	s.overcast=0
	go(s,.2)
	check(not s.den.tunnel.wet and walk_to(s,T.END),'Branch reopens when the rain stops')

	# Drain: labour only, keeps the branch dry and waters the farm.
	s=cave()
	dig(s)
	s.p=T.SUMP
	check(s.action()=='tn_drain','Sump offered beside the branch')
	press(s,2)
	check(s.den.tunnel.drain and s.den.tunnel.spent==0,'Drain costs labour, not material')
	var dry:=cave()
	dig(dry)
	brace(dry)
	s.overcast=1
	dry.overcast=1
	s.den.harvest=0.8
	dry.den.harvest=0.8
	s.p=T.MID
	go(s,10)
	go(dry,10)
	check(s.den.tunnel.stage=='raw' and not s.den.tunnel.wet and T.inside(s.p),'Drained branch stays open in rain')
	check(s.den.harvest<dry.den.harvest,'Drained water speeds the farm in rain')

	# Roll back: confirm, refund the beams once as real seeds.
	s=cave()
	dig(s)
	brace(s)
	s.p=T.FACE
	check(s.action()=='tn_fill','Empty-handed at the face offers roll back')
	var n0:=s.items.size()
	s.interact()
	check(s.den.tunnel.stage=='braced' and s.notice=='tn_fill_ask','First press only asks to confirm')
	s.interact()
	check(s.den.tunnel.stage=='none' and s.den.tunnel.beams==0 and s.den.tunnel.refunds==2,'Second press fills it in')
	check(s.items.size()==n0+2 and s.items[-1].kind=='seed' and s.items[-1].deep,'Two beams return as two seeds')
	var ok:=true
	for i in 2: ok=ok and D.valid(s.items[-1-i].at,s.den) and not T.inside(s.items[-1-i].at)
	check(ok,'Refunded seeds lie on reachable floor')
	go(s,4)
	s.p=T.FACE
	check(s.action()=='tn_dig' and s.den.tunnel.refunds==2 and s.items.size()==n0+2,'No second refund')
	check(s.den.tunnel.spent==s.den.tunnel.refunds+s.den.tunnel.beams,'Material ledger balances')
	s=cave()
	dig(s)
	brace(s)
	s.p=T.FACE
	s.interact()
	go(s,4)
	s.interact()
	check(s.den.tunnel.stage=='braced' and s.notice=='tn_fill_ask','Stale confirmation expires and asks again')

	# Workers use a braced branch even with the root still broken.
	s=cave()
	dig(s)
	brace(s)
	s.p=D.SHAFT
	s.den.delivered=1
	s.den.harvest=0.5
	check(not s.den.fixed,'Root still broken')
	var st:=s.stocks
	var saw_surface:=false
	for i in 60*16:
		s.tick(1.0/60)
		if s.den.runner.x>T.END.x: saw_surface=true
	check(s.den.tunnel.haul and saw_surface,'Supplier takes the branch and walks the garden leg')
	check(s.stocks==st+1 and s.den.loads==1,'One parcel through the branch')
	var b:=cave()
	b.den.fixed=true
	b.den.delivered=1
	b.den.harvest=0.5
	b.p=D.SHAFT
	go(b,16)
	check(b.stocks==st,'Root road has not arrived yet in the same time')
	# Flood mid-haul: wait, keep the parcel.
	s=cave()
	dig(s)
	brace(s)
	s.p=D.SHAFT
	s.den.delivered=1
	s.den.harvest=0.5
	while not s.den.parcel: s.tick(1.0/60)
	s.overcast=1
	var held:=s.stocks
	go(s,20)
	check(s.den.parcel and s.stocks==held,'Flood holds the hauler and her parcel')
	s.overcast=0
	go(s,12)
	check(not s.den.parcel and s.stocks==held+1,'Parcel lands once after the water drains')
	# Fill mid-haul: the hauler steps back to the farm, parcel intact.
	s=cave()
	dig(s)
	brace(s)
	s.den.delivered=1
	s.den.harvest=0.5
	s.den.fixed=true
	while not (s.den.parcel and T.inside(s.den.runner)): s.tick(1.0/60)
	s.p=T.FACE
	s.interact()
	s.interact()
	check(not s.den.tunnel.haul and s.den.parcel and not T.inside(s.den.runner) and D.valid(s.den.runner,s.den),'Filling mid-haul reroutes the hauler with her parcel')
	held=s.stocks
	go(s,40)
	check(s.stocks==held+1,'Rerouted parcel still arrives once')

	# Save, resume and validation.
	var disk:=Store.new(974)
	disk.base='user://tunnel_test_'+str(Time.get_ticks_usec())+'_'
	s=cave()
	dig(s)
	brace(s)
	s.p=T.MID
	s.cargo='fungus'
	s.overcast=1
	s.den.tunnel.wet=false
	check(disk.commit(s),'Commit while standing in the branch before rain')
	b=W.new()
	b.restore(disk.load_best())
	b.tick(1.0/60)
	check(not T.inside(b.p) and b.deep and b.cargo=='fungus' and D.valid(b.p,b.den),'Resume during rain never traps the ant (first frame)')
	var raw:=s.snapshot()
	raw.den.erase('tunnel')
	b=W.new()
	b.restore(raw)
	check(b.den.tunnel.stage=='none' and b.den.tunnel.beams==0,'Older save gets a default branch')
	var bad_save:=cave()
	bad_save.den.tunnel.beams=5
	var disk2:=Store.new(975)
	disk2.base='user://tunnel_bad_'+str(Time.get_ticks_usec())+'_'
	check(not disk2.commit(bad_save),'Impossible beam count is rejected')
	bad_save=cave()
	bad_save.den.tunnel.stage='tower'
	check(not disk2.commit(bad_save),'Unknown branch stage is rejected')
	var old:=cave()
	old.den.erase('tunnel')
	check(disk2.commit(old) and not disk2.read_one(disk2.base+'1').is_empty(),'Save without branch state still loads')
	bad_save=cave()
	dig(bad_save)
	brace(bad_save)
	bad_save.den.tunnel.refunds=3
	check(not disk2.commit(bad_save),'Unbalanced material ledger is rejected')
	for p in [disk.base+'1',disk2.base+'1',disk2.base+'0.tmp',disk2.base+'1.tmp']:
		if FileAccess.file_exists(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	# Absence: partitioned resume equals one resume, ant eased out, no facts granted.
	for n in [300,28800]:
		s=cave()
		dig(s)
		brace(s)
		s.den.delivered=1
		s.den.harvest=0.4
		s.p=T.MID
		s.overcast=-1
		s.resume_at(1000)
		b=W.new()
		b.restore(s.snapshot())
		var k0:=(s.known as Array).duplicate()
		s.resume_at(1000+n)
		for cut in [7,99,301,n]:
			if cut<=n:
				b.resume_at(1000+cut)
				var prev:=b.snapshot()
				b=W.new()
				b.restore(prev)
		check(s.snapshot()==b.snapshot(),'Partitioned absence equality with branch '+str(n))
		check(s.known==k0 and s.den.tunnel.stage=='braced','Absence grants no facts and keeps beams '+str(n))
		check(s.den.loads>0,'Haulers keep using the branch while away '+str(n))
	s=cave()
	dig(s)
	s.p=T.MID
	s.overcast=1
	s.resume_at(1000)
	s.resume_at(1300)
	check(not T.inside(s.p) and s.deep and D.valid(s.p,s.den) and s.den.tunnel.collapsed==1 and not s.known.has('tn_collapse'),'Collapse while away frees the ant without a fact')
	# Bilingual cues.
	var words:=Hud.words()
	var all:=true
	for k:String in T.TXT:
		var pair:Array=T.TXT[k]
		all=all and pair.size()==2 and pair[0]!='' and pair[1]!='' and words.has(k) and pair[0].unicode_at(0)>=0x0600
	check(all,'Every branch cue is Arabic and English in the HUD table')
	print('TOTAL ',good,' passed, ',bad,' failed')
	quit(1 if bad else 0)
