extends SceneTree
# Hero footing: planted feet on the garden ramp, stride from real motion on bark, resets on transitions.
# Headless safe. No display, no SHOTS. Critter is driven the way Main.actor and RootView.sync drive it.
const W=preload('res://src/World.gd')
const Critter=preload('res://src/Critter.gd')
const C=preload('res://src/RootClimb.gd')
const RV=preload('res://src/RootView.gd')
var failed:=0
var passed:=0
func check(ok:bool,label:String)->void:
	if ok:
		passed+=1
		print('PASS | ',label)
	else:
		failed+=1
		print('FAIL | ',label)

func ground_step(a:Critter,q:Vector2,t:float,speed:float)->void:
	a.position=Vector3(q.x,W.height(q),q.y)
	a.pose(t,speed,false,0.0)

func _initialize()->void:
	call_deferred('go')

func go()->void:
	var holder:=Node3D.new()
	root.add_child(holder)
	var a:=Critter.new()
	holder.add_child(a)
	a.setup('player')
	a.terrain=Callable(W,'height')
	check(a.terrain.is_valid() and a._setae_nodes.size()==2,"terrain hook and two bristle nodes exist")
	var dt:=1.0/60.0
	var t:=0.0
	# Settle on flat ground, then stand still: nothing swings and nothing moves.
	var q:=Vector2(-9.0,11.5)
	for i in 30:
		t+=dt
		ground_step(a,q,t,0.0)
	var rep:Array[Dictionary]=a.foot_report()
	var before:Array[Vector3]=[]
	for r in rep: before.append(r.tip)
	for i in 60:
		t+=dt
		ground_step(a,q,t,0.0)
	var still_ok:=true
	rep=a.foot_report()
	for i in rep.size():
		if not rep[i].planted or rep[i].tip.distance_to(before[i])>.001: still_ok=false
	check(still_ok,'standing still keeps all six feet planted without drift')
	# Walk up the ramp (bridge between z=10 and z=-9 at x=-9).
	var steps:=0
	var prev_sw:Array[bool]=[]
	var prev_tip:Array[Vector3]=[]
	var prev_pl:Array[Vector3]=[]
	var max_skate:=0.0
	var max_gap:=0.0
	var max_reach:=0.0
	var min_planted:=6
	var max_pitch:=-1.0
	var max_rise:=0.0
	var base_h:=W.height(q)
	var speed:=1.8
	for i in 360:
		q.y-=speed*dt
		t+=dt
		ground_step(a,q,t,speed)
		rep=a.foot_report()
		var planted:=0
		for k in rep.size():
			var r:Dictionary=rep[k]
			if r.planted:
				planted+=1
				max_gap=maxf(max_gap,absf(r.gap))
				max_reach=maxf(max_reach,r.reach)
				if prev_sw.size()>0 and prev_sw[k] and r.plant.distance_to(prev_pl[k])<.0001: max_skate=maxf(max_skate,r.tip.distance_to(prev_tip[k]))
			if prev_sw.size()>0 and prev_sw[k] and not r.planted: steps+=1
		min_planted=mini(min_planted,planted)
		prev_sw.clear()
		prev_tip.clear()
		prev_pl.clear()
		for r in rep:
			prev_sw.append(r.planted)
			prev_tip.append(r.tip)
			prev_pl.append(r.plant)
		max_pitch=maxf(max_pitch,(a.tilt_basis()*Vector3(0,0,-1)).y)
		max_rise=maxf(max_rise,W.height(q)-base_h)
	print('ramp walk: steps ',steps,' skate ',snappedf(max_skate,.0001),' gap ',snappedf(max_gap,.0001),' reach err ',snappedf(max_reach,.0001),' min planted ',min_planted,' pitch ',snappedf(max_pitch,.001),' rise ',snappedf(max_rise,.01))
	check(max_rise>1.5,'the walk climbed the real garden ramp')
	check(steps>=30,'feet step repeatedly while walking: '+str(steps))
	check(min_planted>=3,'at least three feet stay planted at every frame')
	check(max_skate<.0015,'stance feet do not skate')
	check(max_gap<.003,'stance feet touch the sampled ramp surface, no floating or digging')
	check(max_reach<.004,'planted legs reach their contact without stretching')
	check(max_pitch>.12,'body pitches up with the ramp')
	# Stop on the slope: feet settle on the surface and the body keeps the slope.
	for i in 40:
		t+=dt
		ground_step(a,q,t,0.0)
	rep=a.foot_report()
	var settled:=true
	for r in rep:
		if not r.planted or absf(r.gap)>.003: settled=false
	check(settled,'stopped on the slope with every foot planted on the surface')
	# Teleport: feet reset to the new place, never stretched back to the old one.
	var far:=Vector2(10.0,-8.0)
	t+=dt
	ground_step(a,far,t,0.0)
	rep=a.foot_report()
	var reset_ok:=true
	for r in rep:
		if not r.planted or absf(r.gap)>.003 or r.reach>.004 or r.tip.distance_to(a.position)>.7: reset_ok=false
	check(reset_ok,'teleport resets all feet beside the body')
	# Hidden for a while (zone change) then shown: long time gap also resets.
	t+=2.0
	ground_step(a,far+Vector2(.1,0),t,0.0)
	rep=a.foot_report()
	check(rep.all(func(r):return r.planted and r.tip.distance_to(a.position)<.7),'long gap in poses resets feet')
	# Bark: speed comes from displacement because World velocity is zero there.
	var s:=W.new()
	s.seconds=32.0
	s.inside=false
	s.p=C.START+Vector2(0,-1.2)
	s.tick(.05)
	s.p=C.START
	s.interact()
	check(C.on(s),'gripped the root')
	var rv:=RV.new()
	a.bark_probe=Callable(rv,'probe')
	var dtb:=.04
	var tb:=t+1.0
	var bark_skate:=0.0
	var bark_gap:=0.0
	var bark_steps:=0
	var bark_speed:=0.0
	var vzero:=true
	var pp:Array[bool]=[]
	var pt:Array[Vector3]=[]
	var pl:Array[Vector3]=[]
	var phase0:float=a._phase
	var first_frame:=true
	for i in 140:
		s.tick(dtb,C.stick(s,Vector2(0,-1)))
		if s.velocity!=Vector2.ZERO: vzero=false
		tb+=dtb
		a.position=Vector3(s.p.x,W.height(s.p),s.p.y)
		a.pose(tb,s.velocity.length(),false,0.0)
		var x:=C.pose(s)
		a.branch=true
		a.global_transform=Transform3D(x.basis,x.origin)
		a.surface_curl=.5/maxf(.25,C.frame(s.atlas.climb.t).r)
		rv.probe_t=s.atlas.climb.t
		a.refit(dtb)
		if first_frame:
			first_frame=false
			continue
		rep=a.foot_report()
		for k in rep.size():
			var r:Dictionary=rep[k]
			if r.planted:
				bark_gap=maxf(bark_gap,absf(r.gap))
				if pp.size()>0 and pp[k] and r.plant.distance_to(pl[k])<.0001: bark_skate=maxf(bark_skate,r.tip.distance_to(pt[k]))
			elif pp.size()>0 and pp[k]: bark_steps+=1
		pp.clear()
		pt.clear()
		pl.clear()
		for r in rep:
			pp.append(r.planted)
			pt.append(r.tip)
			pl.append(r.plant)
		bark_speed=maxf(bark_speed,a._mspeed)
	print('bark walk: steps ',bark_steps,' skate ',snappedf(bark_skate,.0001),' gap ',snappedf(bark_gap,.0001),' speed ',snappedf(bark_speed,.01),' phase ',snappedf(a._phase,.01))
	check(vzero,'World velocity stays zero on the bark')
	check(bark_speed>1.0,'stride speed measured from displacement on bark: '+str(snappedf(bark_speed,.01)))
	check(bark_steps>=20,'feet step along the bark: '+str(bark_steps))
	check(bark_gap<.004,'bark feet stay on the curled surface')
	check(bark_skate<.006,'stance feet barely slide along the bark: '+str(snappedf(bark_skate,.001)))
	check(not is_equal_approx(a._phase,phase0),'gait phase advances with bark motion')
	# Stand on the bark: stride stops.
	var ph:float=a._phase
	for i in 40:
		tb+=dtb
		s.tick(dtb,Vector2.ZERO)
		a.pose(tb,0.0,false,0.0)
		var x2:=C.pose(s)
		a.global_transform=Transform3D(x2.basis,x2.origin)
		a.refit(dtb)
	check(absf(a._phase-ph)<.02 and a._mspeed<.2,'gait stops when the hero stops on bark')
	# Leaving the bark resets the feet.
	a.branch=false
	a.global_transform=Transform3D(Basis.IDENTITY,Vector3(C.START.x,W.height(C.START),C.START.y))
	tb+=dtb
	a.pose(tb,0.0,false,0.0)
	rep=a.foot_report()
	check(rep.all(func(r):return r.planted and absf(r.gap)<.003),'dismount resets feet to flat contact')
	# Other critters keep the old gait.
	var w:=Critter.new()
	holder.add_child(w)
	w.setup('worker')
	w.pose(1.0,1.0,false,0.0)
	w.pose(1.05,1.0,false,0.0)
	check(not w._footing,'ordinary ants keep the old gait path')
	rv.free()
	holder.free()
	print('footing: ',passed,' passed, ',failed,' failed')
	quit(1 if failed>0 else 0)
