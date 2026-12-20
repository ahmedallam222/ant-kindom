extends SceneTree
const W=preload('res://src/World.gd')
const H=preload('res://src/House.gd')
const Words=preload('res://src/HouseWords.gd')
var good:=0
var bad:=0
var notices:Dictionary={}

func check(x:bool,name:String) -> void:
	if x: good+=1
	else: bad+=1
	print(('PASS' if x else 'FAIL')+' | '+name)

func fresh(p:Vector2=Vector2(0,14)) -> Variant:
	var s=W.new()
	s.zone=2
	s.inside=false
	s.house=H.make()
	s.p=p
	return s

func go(s:Variant,t:float,live:bool=true,stop:Callable=Callable()) -> void:
	for _i in roundi(t*60.0):
		H.step(s,1.0/60.0,live)
		if s.notice!='': notices[s.notice]=true
		if stop.is_valid() and stop.call(): return

func reach(start:Vector2,wedge:bool) -> Dictionary:
	var s=fresh(start)
	s.house.honey='free'
	s.house.wedge=wedge
	var seen:Dictionary={Vector2i(roundi(start.x*2),roundi(start.y*2)):true}
	var queue:Array[Vector2i]=[Vector2i(roundi(start.x*2),roundi(start.y*2))]
	var dirs:Array[Vector2i]=[Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
	while not queue.is_empty():
		var c:Vector2i=queue.pop_back()
		for d in dirs:
			var n:=c+d
			if n.x<-46 or n.x>46 or n.y<-32 or n.y>32 or seen.has(n): continue
			s.p=Vector2(c)*0.5
			var target:=Vector2(n)*0.5
			if H.move_to(s,target).distance_to(target)<0.01:
				seen[n]=true
				queue.append(n)
	return seen

func can(seen:Dictionary,q:Vector2) -> bool:
	for dx in [-1,0,1]:
		for dy in [-1,0,1]:
			if seen.has(Vector2i(roundi(q.x*2)+dx,roundi(q.y*2)+dy)): return true
	return false

func sweep_setup(s:Variant,vx:float) -> void:
	s.house.vph='sweep'
	s.house.vp=Vector2(vx,8.5)
	s.house.vd=-1

func _initialize() -> void:
	var s=fresh()
	var rt=bytes_to_var(var_to_bytes(s.house))
	check(rt==s.house and H.make()==H.make(),'make() deterministic and saves as plain Variant')
	for k:String in H.SPOTS:
		check(k.begins_with('h_') and Words.TXT.has(k) and H.SPOTS[k].x>=-23 and H.SPOTS[k].x<=23 and H.SPOTS[k].y>=-16 and H.SPOTS[k].y<=16,'spot and words '+k)
	check(H.SPOTS.has_all(['h_trade','h_white','h_pass']),'required story keys')
	for k:String in ['h_tug','h_crumb','h_pave','h_line','h_chip','h_cover','h_mark','h_wedge','h_flag']:
		check(Words.TXT[k][0].length()<=7 and Words.TXT[k][1].length()<=7,'label fits '+k)
	for k:String in Words.TXT: check(k.begins_with('h_'),'prefix '+k)
	check(Words.TXT.h_white[1].contains('junkyard') and Words.TXT.h_white[1].contains('east'),'h_white gives junkyard clue via east')
	var free_reach:=reach(H.EXITS[0],false)
	for e in H.EXITS:
		check(can(free_reach,e),'exit reachable '+str(e))
		var ring:=true
		for a in 12:
			var q:Vector2=e+Vector2.from_angle(a*TAU/12.0)*2.8
			var s2=fresh(q)
			ring=ring and H.move_to(s2,q+Vector2(0.01,0))==q+Vector2(0.01,0) and H.action(s2)==''
		check(ring,'clear 2.8 around exit '+str(e))
	for pair in [['KNOT',H.KNOT],['crumb0',H.CRUMBS[0]],['crumb1',H.CRUMBS[1]],['crumb2',H.CRUMBS[2]],['honey edge',H.HONEY+Vector2(2.5,0)],['slits',H.SLC],['paper',H.PAPER],['white',H.WHITE],['wedge',H.WEDGE],['flag',H.FLAG],['hive',H.HIVE],['prints',H.PRINTS[0]],['fan',H.FAN+Vector2(4,0)]]:
		check(can(free_reach,pair[1]),'reach '+pair[0])
	check(can(free_reach,H.HIVE) and not can(reach(H.EXITS[0],true),Vector2(500,500)),'hive reachable with no wedge via east strip (no softlock)')
	var blocked:=reach(Vector2(15.4,-14.9),false)
	check(not can(blocked,Vector2(17.4,-14.9)),'flap blocks lane before wedge')
	check(can(reach(Vector2(15.4,-14.9),true),Vector2(17.4,-14.9)),'wedge opens lane')

	s=fresh(Vector2(-3,8.5))
	sweep_setup(s,2.0)
	go(s,2.5)
	check(s.hp==70.0 and s.notice!='','vacuum in the open hurts 30')
	s=fresh(Vector2(-3,8.5))
	sweep_setup(s,2.0)
	s.roll=0.2
	go(s,1.5)
	check(s.hp==100.0,'roll dodges vacuum')
	s=fresh(H.FOLDS[1])
	sweep_setup(s,2.0)
	go(s,4.0)
	check(s.hp==100.0 and s.known.has('h_fold') and s.p.distance_to(H.FOLDS[1])<0.3,'fold shelters from vacuum and suction')
	s=fresh(Vector2(-3,8.5))
	s.hp=20.0
	s.cargo='crumb'
	var items_before:int=s.items.size()
	sweep_setup(s,2.0)
	go(s,2.5)
	check(s.hp==100.0 and s.p==H.SAFE and s.cargo=='' and s.items.size()==items_before+1,'faint drops cargo, safe return, hp 100')
	s=fresh(Vector2(-3,8.5))
	sweep_setup(s,2.0)
	var p0:Vector2=s.p
	go(s,3.0,false)
	check(s.hp==100.0 and s.p==p0 and s.known.is_empty() and s.house.vp.x<2.0,'away: world moves, no hurt or discovery')
	s=fresh()
	s.house.vt=9.0
	for i in 150:
		s.p=Vector2(0,14.0-i*0.075)
		H.step(s,1.0/60.0,true)
	check(s.hp==100.0 and s.house.vph=='rest' and s.known.has('h_carpet'),'cross carpet during calm window')
	s=fresh()
	s.house.vt=1.0
	go(s,40.0,false)
	check(s.house.passes>=2 and s.house.ci!=0 and s.house.strip>0.0,'vacuum cycles, shifts crumbs, leaves strip')

	s=fresh(H.KNOT)
	check(H.action(s)=='h_tug','tug offered at knot')
	H.act(s,'h_tug')
	check(s.house.tied and H.action(s)!='h_tug','thread tied')
	s.p=Vector2(-3,16)
	sweep_setup(s,18.6)
	go(s,12.0,true,func()->bool: return s.house.vph=='jam')
	check(s.house.vph=='jam' and s.house.spare and not s.house.tied and s.known.has('h_thread') and absf(s.house.vp.x-H.KNOT.x)<0.01,'thread jams vacuum')
	var jam_p:Vector2=s.p
	go(s,5.0)
	check(s.hp==100.0 and s.house.vph=='jam','jammed vacuum has no suction')
	go(s,6.0)
	check(s.house.vph!='jam' and s.house.passes>=1,'vacuum resumes after jam')
	s.p=H.HONEY+Vector2(2.2,0)
	check(H.action(s)=='h_line','line offered at honey with spare thread')
	H.act(s,'h_line')
	check(s.house.honey=='free' and s.house.by=='line' and s.known.has('h_freed') and not s.house.spare,'line route frees beetle')

	s=fresh(H.crumb_at(H.make()))
	check(H.action(s)=='h_crumb','crumb heap')
	H.act(s,'h_crumb')
	check(s.cargo=='crumb','carry crumb')
	s.p=H.HONEY+Vector2(2.4,0)
	check(H.action(s)=='h_pave','pave offered')
	H.act(s,'h_pave')
	check(s.house.honey=='stuck' and s.cargo=='' and s.house.floor==1,'first layer')
	s.cargo='crumb'
	H.act(s,'h_pave')
	check(s.house.honey=='free' and s.house.by=='player' and s.known.has('h_freed'),'second layer frees beetle')
	go(s,20.0,false)
	check(s.house.bph=='hide' and s.house.plug=='out' and s.house.bp==H.HIDE,'beetle walks home, shoves stopper')
	s.p=H.PLUG+Vector2(0,3)
	go(s,0.1)
	check(s.known.has('h_vent'),'side vent discovered')
	s=fresh(Vector2(4.0,-3.2))
	var slow:Vector2=H.move_to(s,Vector2(3.0,-3.2))
	check(absf(slow.x-3.6)<0.01,'honey is sticky')
	s=fresh()
	go(s,600.0,false)
	check(s.house.honey=='free' and s.house.by=='crowd' and not s.known.has('h_freed'),'crowd frees it later without credit')
	s=fresh(H.HONEY+Vector2(2.2,0))
	go(s,310.0,false)
	check(s.house.hard and H.action(s)=='h_chip','hardened honey offers chip')
	H.act(s,'h_chip')
	check(s.house.honey=='free' and s.known.has('h_freed'),'chip route')
	s=fresh(H.HONEY)
	s.house.honey='stuck'
	s.house.hard=true
	check(H.move_to(s,H.HONEY+Vector2(0.1,0)).distance_to(H.HONEY)>=1.24,'hard honey is solid')

	s=fresh(H.SLC)
	s.velocity=Vector2.ZERO
	go(s,8.7)
	check(not s.known.has('h_trade'),'needs patience')
	go(s,0.6)
	check(s.known.has('h_trade') and s.house.a7=='secret','watching reveals trade')
	check(H.action(s)=='h_mark','mark offered after secret')
	s.share=true
	var st:int=s.stocks
	H.act(s,'h_mark')
	check(s.house.a7=='trade' and s.stocks==st+2,'shared biscuit gives trade')
	s=fresh(H.SLC)
	s.velocity=Vector2(3,0)
	go(s,12.0)
	check(not s.known.has('h_trade'),'moving does not count as watching')
	s=fresh(H.PAPER)
	check(H.action(s)=='h_cover','paper offered')
	H.act(s,'h_cover')
	s.p=H.SLC
	s.velocity=Vector2.ZERO
	go(s,2.6)
	check(s.known.has('h_trade'),'paper over side vent speeds discovery')
	s=fresh(H.SLC)
	s.house.a7='secret'
	s.share=false
	H.act(s,'h_mark')
	check(s.house.a7=='dispute','no relationship gives dispute')
	var g:Vector2=H.guard(s.house,0)
	s.p=g
	go(s,0.05)
	check(s.hp==90.0 and s.injury>0.0,'guards nip in dispute')
	s=fresh(Vector2(-6,-6))
	s.house.a7='dispute'
	go(s,5.0)
	check(s.hp==100.0,'avoid guards by keeping distance')
	var seen_fan:Dictionary={}
	s=fresh()
	for i in 4000:
		H.step(s,0.01,false)
		seen_fan[s.house.fan]=true
	check(seen_fan.has('on') and seen_fan.has('stall'),'fan cycles by itself')
	s=fresh(H.FAN+Vector2(1.0,0))
	s.house.fan='on'
	s.house.ft=5.0
	go(s,0.1)
	check(s.hp==86.0 and s.p.distance_to(H.FAN)>2.6,'blades hurt and throw back')
	s=fresh(H.FAN+Vector2(1.0,0))
	s.house.fan='stall'
	s.house.ft=5.0
	go(s,0.2)
	check(s.hp==100.0,'stalled fan is safe to cross')
	s=fresh(H.FAN+Vector2(1.0,0))
	s.house.fan='on'
	s.house.ft=5.0
	s.roll=0.2
	go(s,0.1)
	check(s.hp==100.0,'roll through blades')
	s=fresh(Vector2(22.4,-8.0))
	s.house.fan='on'
	s.house.ft=8.0
	var before:float=s.p.distance_to(H.FAN)
	go(s,1.0)
	check(s.p.distance_to(H.FAN)<before,'fan inflow pulls toward blades')
	s=fresh(H.WHITE)
	go(s,0.1,false)
	check(not s.known.has('h_white'),'no discovery while away')
	go(s,0.1)
	check(s.known.has('h_white'),'discover white land')
	s.p=H.PRINTS[0]
	go(s,0.1)
	s.p=H.HIVE
	go(s,0.1)
	check(s.known.has('h_prints') and s.known.has('h_hive'),'prints lead to hive')
	s=fresh(Vector2(15.4,-14.9))
	s.cargo='crumb'
	check(H.action(s)=='h_wedge' and H.move_to(s,Vector2(17.4,-14.9)).x<16.6,'lane blocked, wedge offered')
	H.act(s,'h_wedge')
	check(s.known.has('h_pass') and H.move_to(s,Vector2(17.4,-14.9)).x>17.39 and s.cargo=='','wedge secures path')
	s=fresh(H.FLAG)
	check(H.action(s)=='h_flag','flag offered behind fan')
	H.act(s,'h_flag')
	check(s.known.has('h_pass') and s.house.flag and H.action(s)=='','flag secures path too')
	s=fresh()
	s.house.passes=3
	s.house.tied=true
	s.house.honey='free'
	s.house.fan='on'
	var restored=bytes_to_var(var_to_bytes(s.house.duplicate(true)))
	var s2=fresh()
	s2.house=restored
	go(s,25.0,false)
	go(s2,25.0,false)
	check(restored.size()==s2.house.size() and s.house==s2.house,'save roundtrip continues identically')
	var all_known:=true
	for k:String in notices: all_known=all_known and (Words.TXT.has(k) or k=='')
	check(all_known,'every runtime notice has words')
	print('house tests: ',good,' passed, ',bad,' failed')
	quit(1 if bad>0 else 0)
