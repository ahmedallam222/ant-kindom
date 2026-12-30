extends SceneTree
const W=preload('res://src/World.gd')
const D=preload('res://src/Depths.gd')
const Store=preload('res://src/Save.gd')
var good:=0
var bad:=0
func check(x:bool,name:String) -> void:
	if x: good+=1
	else: bad+=1
	print(('PASS' if x else 'FAIL')+' | '+name)
func go(s:W,t:float,dir:Vector2=Vector2.ZERO,sprint:bool=false)->void:
	for i in roundi(60*t): s.tick(1.0/60,dir,sprint)
func start() -> W:
	var s:=W.new()
	s.p=D.NEST
	s.interact()
	return s
func nest_crumb(s:W) -> Vector2:
	for it in s.items:
		if String(it.kind)=='crumb' and bool(it.inside) and int(it.get('zone',0))==0:
			return it.at
	return Vector2.ZERO

func _initialize() -> void:
	var s:=W.new()
	s.p=nest_crumb(s)
	s.interact()
	s.p=D.NEST
	s.interact()
	check(s.deep and not s.inside and s.cargo=='crumb','Nest to shaft preserves physical cargo')
	go(s,8.32,Vector2.RIGHT)
	check(s.p.x>9 and s.known.has('d_root'),'Walk south route without teleports')
	go(s,3.9,Vector2.RIGHT)
	go(s,3.55,Vector2.UP)
	check(s.action()=='out_east','Reach east gate on foot with load')
	s.interact()
	check(not s.deep and s.p.distance_to(D.LAKE)<3 and s.cargo=='crumb','Arrive on north lagoon shore with same load')
	s.p=D.LAKE
	s.interact()
	check(s.deep and s.p.x>19,'Second entrance via lagoon')
	s.p=D.WEST
	s.interact()
	check(not s.deep and s.at(s.CRYSTAL,3),'West leads to crystal arch')
	s.p=s.CRYSTAL
	if s.action()=='listen': s.interact()
	s.interact()
	check(s.deep and s.p.x< -19,'Crystal entrance works both ways')
	s.p=D.SHAFT
	s.interact()
	check(s.inside and not s.deep and s.cargo=='crumb','Complete multi-layer return')
	s.p=W.STORE
	s.interact()
	check(s.stocks==13,'Single deposit after multi-layer travel')
	s=start()
	s.p=Vector2(-13,0)
	go(s,2,Vector2.RIGHT)
	check(s.p.x<=-11.25,'Ridge blocks walking')
	s.p=Vector2(0,-6.9)
	s.den.sneak=true
	go(s,1,Vector2.UP)
	check(s.p.y>=-7.51,'Amber wall blocks chamber')
	s.sense=true
	s.interact()
	s.interact()
	check(s.den.digs==2 and not s.den.opened,'A13 echo reveals fault and bite cooldown prevents double action')
	go(s,.5)
	s.interact()
	check(s.den.opened and not s.den.nurse_help,'A13 independent excavation')
	go(s,3.3,Vector2.UP)
	s.interact()
	check(s.den.nursery and s.known.has('brood_secret'),'A13 physical chamber and evidence')
	s.known.append('mark')
	s.p=D.SHELL
	s.interact()
	go(s,.1)
	check(s.known.has('linked'),'A15 link witness or remains to prior surface discovery')
	s=start()
	s.den.grace=0
	s.p=Vector2(0,2)
	s.sense=true
	go(s,1)
	check(s.den.phase=='patrol','A14 light and scent alone do not attract blind hunter')
	s.den.sneak=true
	go(s,1,Vector2.UP)
	check(s.den.phase=='patrol','Creeping stays quiet')
	s.den.sneak=false
	go(s,.16,Vector2.RIGHT)
	check(s.den.phase=='listen','Normal footsteps trigger listening')
	var where:Vector2=s.den.aim
	s.p=Vector2(0,10)
	go(s,.73)
	check(s.den.aim==where and s.den.phase=='chase','Predator locks onto vibration rather than hidden player')
	s=start()
	s.p=Vector2(-3,1)
	s.cargo='seed'
	s.face=Vector2.RIGHT
	s.interact()
	check(s.den.aim.x>3 and s.cargo=='' and s.den.lock>0,'A14 rolling seed redirects the hunter')
	go(s,3.4)
	check(s.hp==100 and s.den.mistakes>0 and s.known.has('trick'),'A14 miss recorded with no remote damage')
	s=start()
	s.p=Vector2(1,1)
	s.den.grace=0
	s.den.hunter=Vector2(1,0)
	D.noise(s,s.p,10,'bite')
	go(s,1.1)
	check(s.den.phase=='warn' and s.hp==100,'Strike has visible windup before damage')
	go(s,1.25)
	check(s.hp==70,'One strike causes one injury')
	s.hp=25
	s.cargo='pearl'
	s.injury=0
	s.den.phase='strike'
	s.den.age=.16
	s.den.rings=false
	s.den.aim=s.p
	s.tick(.016)
	check(s.hp==100 and s.cargo=='' and s.items.back().deep,'Recovery leaves unique cargo on cave floor')
	s.p=s.items.back().at
	s.deep=false
	check(s.item_index()==-1,'Surface cannot pick up underground pearl')
	s.deep=true
	s.interact()
	check(s.cargo=='pearl','Recover unique cargo on original layer')
	s=start()
	go(s,25)
	check(not s.den.opened and s.den.nurse.x<=-4,'Mourning nurse cannot pass a broken root')
	s.p=D.KNOT
	s.interact()
	go(s,85)
	check(s.den.nurse_help and s.den.opened and s.den.nurse_goal=='rest','A15 nurse crosses repaired root and opens nursery independently')
	check(not s.den.nursery and not s.known.has('brood_secret'),'A15 distant help cannot reveal hidden facts')
	s.p=D.GATE+Vector2.DOWN
	s.tick(.016)
	check(s.known.has('opened_by_nurse') and not s.known.has('gate_clear'),'Correct helper gets credit when player revisits')
	s=start()
	s.p=D.FARM
	s.interact()
	check(s.cargo=='fungus' and s.den.harvest>0.9,'Harvest transfers one real crop')
	s.p=D.VENT
	s.interact()
	var b:=W.new()
	b.restore(s.snapshot())
	b.p=D.SEAL
	b.interact()
	s.overcast=0
	b.overcast=0
	go(s,15)
	go(b,15)
	check(s.den.vent=='open' and b.den.vent=='sealed' and s.den.harvest<b.den.harvest,'A16 open air grows faster when dry')
	s.overcast=1
	b.overcast=1
	s.den.harvest=.85
	b.den.harvest=.85
	go(s,15)
	go(b,15)
	check(s.den.harvest>b.den.harvest,'A16 sealed vent grows faster in rain')
	s.p=D.SHAFT
	s.interact()
	s.p=W.STORE
	s.hp=60
	s.interact()
	check(s.hp==85 and s.den.delivered==1 and s.cargo=='' and s.stocks==13,'Fungus changes home stock and restores health once')
	var disk:=Store.new(973)
	disk.base='user://under_test_'+str(Time.get_ticks_usec())+'_'
	s=start()
	s.p=Vector2(0,0)
	s.cargo='seed'
	s.face=Vector2.RIGHT
	s.interact()
	go(s,.33)
	s.pin['cave']=s.p
	check(disk.commit(s),'Commit mid-chase')
	b=W.new()
	b.restore(disk.load_best())
	go(s,2.1)
	go(b,2.1)
	check(b.snapshot()==s.snapshot(),'Restore exact chase outcome, journal and pin')
	DirAccess.remove_absolute(ProjectSettings.globalize_path(disk.base+'1'))
	for n in [37,300,28800,259200,2592000]:
		s=start()
		s.den.fixed=true
		s.trail=true
		s.share=true
		s.hp=55
		s.resume_at(1000)
		b=W.new()
		b.restore(s.snapshot())
		s.resume_at(1000+n)
		for cut in [1,12,33,100,313,3001,38881,299999,n]:
			if cut<=n:
				b.resume_at(1000+cut)
				var prev:=b.snapshot()
				b=W.new()
				b.restore(prev)
		check(s.snapshot()==b.snapshot(),'T13 partition and save equality for '+str(n)+' wall seconds')
		var snap:=s.snapshot()
		s.resume_at(1000+n)
		check(snap==s.snapshot() and s.hp==55 and s.deep and not s.den.nursery,'T12 repeat resume, health and discovery '+str(n))
	check(s.recap.seconds==19920 and s.den.clock>0 and s.intel.stats.visits>100,'30-day recap and continued worker simulation beyond first 180 s')
	var orig:=s.seconds
	s.begin_play(1000+2592000)
	s.resume_at(1000+2592005)
	check(s.seconds==orig+1,'Live play starts a new absence origin')
	s=start()
	s.den.vent='open'
	s.den.fixed=true
	go(s,45)
	check(s.den.trip=='idle' and s.den.loads==0 and s.stocks==12,'No supply route before a witnessed delivery')
	s.p=D.FARM
	s.interact()
	s.p=D.SHAFT
	s.interact()
	s.p=W.STORE
	s.interact()
	go(s,17)
	check(s.den.parcel and s.den.loads==0 and s.stocks==13,'First fungus shipment is in transit, not yet deposited')
	var frozen:=s.snapshot()
	b=W.new()
	b.restore(frozen)
	go(s,20)
	go(b,20)
	check(s.stocks==14 and s.den.loads==1 and not s.den.parcel and s.snapshot()==b.snapshot(),'One shipment after restoring mid-trip')
	b=W.new()
	b.restore(frozen)
	b.stocks=30
	go(b,27)
	check(b.den.trip=='hold' and b.den.parcel and b.stocks==30,'Full store holds physical cargo')
	b.stocks-=1
	go(b,.8)
	check(b.den.loads==1 and b.stocks==30 and not b.den.parcel,'Storage space releases one delivery')
	var c:=start()
	c.den.fixed=true
	c.den.delivered=1
	c.den.harvest=1.0
	go(c,39)
	check(c.stocks==12 and c.den.loads==0,'Empty farm creates no food')
	print('TOTAL ',good,' passed, ',bad,' failed')
	quit(1 if bad else 0)
