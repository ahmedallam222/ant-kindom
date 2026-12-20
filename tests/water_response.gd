extends SceneTree
# Headless logic checks for the lagoon water response (src/WaterWake.gd and LakeView.respond). No rendering.
const WaterWake=preload('res://src/WaterWake.gd')
const LakeView=preload('res://src/LakeView.gd')
var passed:=0
var failed:=0
func expect(condition:bool,name:String) -> void:
	if condition: passed+=1
	else: failed+=1
	print(('PASS' if condition else 'FAIL')+' | '+name)
# Walk from a to b at speed; returns the time after the walk. The hero never rides.
func walk(w:WaterWake,t0:float,a:Vector2,b:Vector2,speed:float,low:bool=false) -> float:
	var n:=int(a.distance_to(b)/speed*60.0)
	var t:=t0
	for i in n+1:
		t=t0+i/60.0
		w.update(t,a.lerp(b,float(i)/maxf(n,1)),speed,false,Vector2(40,0),low)
	return t
func ages(w:WaterWake,t:float) -> Array[float]:
	var m:=ShaderMaterial.new()
	w.apply(m,t)
	var out:Array[float]=[]
	var arr:PackedColorArray=m.get_shader_parameter('rp')
	for c in arr:
		if c.a>0.0: out.append(c.b)
	return out
func _initialize() -> void:
	var w:=WaterWake.new()
	var t:=walk(w,1.0,Vector2(54,-4),Vector2(54,-12),2.6)
	expect(w.emitted>=4 and w.alive()>=1 and w.alive()<=WaterWake.N,'Log steps emit bounded rings')
	var seen:=false
	var left:=false
	var right:=false
	for i in WaterWake.N:
		if w.amp[i]>0.0:
			seen=true
			if w.px[i]<54.0: left=true
			if w.px[i]>54.0: right=true
	expect(seen and left and right,'Steps alternate over both log edges')
	var dry:=WaterWake.new()
	walk(dry,1.0,Vector2(45,10),Vector2(45,2),2.6)
	expect(dry.emitted==0,'Dry ground and shore emit nothing')
	var far:=WaterWake.new()
	walk(far,1.0,Vector2(-30,4),Vector2(-20,4),2.6)
	expect(far.emitted==0 and far.alive()==0,'Hero far from the lagoon causes no rings')
	var slow:=WaterWake.new()
	walk(slow,1.0,Vector2(54,-4),Vector2(54,-4.1),0.1)
	expect(slow.emitted==0,'Standing on the log stays quiet')
	var r:=WaterWake.new()
	r.emit(Vector2(54,-8),10.0,.03,1.3,.12,1.6,10.0)
	var a0:=ages(r,10.0)
	var a1:=ages(r,10.5)
	expect(a0.size()==1 and a1.size()==1 and is_equal_approx(a1[0]-a0[0],.5),'Ring age advances with scene time')
	r.update(9.9,Vector2(54,-4),0.0,false,Vector2(40,0))
	r.emit(Vector2(54,-8),10.0,.03,1.3,.12,1.6,10.0)
	for i in 30: r.update(10.0+i*.1,Vector2(54,-4),0.0,false,Vector2(40,0))
	expect(r.emitted==1 and r.alive()==0,'Rings expire after their life')
	var tp:=WaterWake.new()
	t=walk(tp,1.0,Vector2(54,-4),Vector2(54,-12),2.6)
	var live:=tp.alive()
	var cut:=tp.update(t+.016,Vector2(40,2),0.0,false,Vector2(40,0))
	expect(live>0 and cut and tp.alive()==0 and ages(tp,t+.016).is_empty(),'Teleport clears every ring and uniform')
	t=walk(tp,t+.1,Vector2(54,-4),Vector2(54,-12),2.6)
	expect(tp.alive()>0,'Rings resume after teleport')
	var before:=tp.alive()
	tp.update(t+2.0,Vector2(54,-12),2.6,false,Vector2(40,0))
	expect(before>0 and tp.alive()==0,'Time gap (layer change or hidden lake) clears history')
	tp.update(t+2.1,Vector2(54,-12),2.6,false,Vector2(40,0))
	tp.update(t+2.2,Vector2(54,-11.7),2.6,false,Vector2(40,0))
	tp.emit(Vector2(54,-11.7),t+2.2,.03,1.3,.12,1.6,10.0)
	expect(tp.alive()==1,'A ring can be emitted after a reset')
	tp.update(t-5.0,Vector2(54,-11.7),2.6,false,Vector2(40,0))
	expect(tp.alive()==0,'Time going backwards clears history')
	var fw:=WaterWake.new()
	var b:=Vector2(44,0)
	for i in 61:
		b=Vector2(44.0+i/30.0,0)
		fw.update(5.0+i/60.0,b,2.0,true,b)
	expect(fw.emitted>=3 and fw.emitted%3==0,'Moving ferry leaves a three-ring V wake')
	var up:=false
	var down:=false
	for i in WaterWake.N:
		if fw.amp[i]>0.0:
			if fw.pz[i]>.5: up=true
			if fw.pz[i]<-.5: down=true
	expect(up and down,'Ferry wake spreads to both sides')
	var lo:=WaterWake.new()
	walk(lo,1.0,Vector2(54,-4),Vector2(54,-14),2.6,true)
	expect(lo.alive()<=8,'Low FX keeps at most 8 rings')
	var swimmer:=WaterWake.new()
	for j in 61: swimmer.update(2.0+j/60.0,Vector2(45.0,j*.06),3.6,false,Vector2(40,0),false,true)
	expect(swimmer.alive()>0 and swimmer.emitted>=7,'Surface swimming leaves its own moving wake')
	for j in 15: swimmer.emit(Vector2(45,3),3.0,.1,1.0,.1,2.0,10.0)
	swimmer.update(3.05,Vector2(45,3.6),0.0,false,Vector2(40,0),true,true)
	expect(swimmer.alive()==8,'Quality switch immediately trims older ring slots')
	var lv:=LakeView.new()
	lv.build()
	var hero:=Vector2(54,-6)
	lv.sync(2.0,Vector2(44,0),Vector2(41,-5),Vector2(60,8),'idle',0.0,false,true,true)
	lv.respond(2.0,hero,0.0,{'rain':true,'light':1.0,'riding':false,'boat':Vector2(44,0)})
	expect(is_equal_approx(lv.rain_k,1.0),'Rain starts at once on first frame')
	lv.respond(2.1,hero,0.0,{'rain':false,'light':1.0,'riding':false,'boat':Vector2(44,0)})
	expect(lv.rain_k<1.0 and lv.rain_k>0.0,'Rain fades out instead of snapping')
	var rp:PackedColorArray=lv.wmat.get_shader_parameter('rp')
	expect(rp.size()==WaterWake.N,'Ring uniforms fill the fixed array')
	lv.respond(2.2,hero,0.0,{'rain':false,'light':.12,'riding':false,'boat':Vector2(44,0),'lamp':true})
	var lp:PackedColorArray=lv.wmat.get_shader_parameter('lp')
	var lc:PackedColorArray=lv.wmat.get_shader_parameter('lc')
	expect(lp.size()==3 and lc[0].r>0.5 and lc[1].r>0.8,'Night lights add pearl and lamp glints')
	lv.respond(2.3,hero,0.0,{'rain':false,'light':1.0,'riding':false,'boat':Vector2(44,0),'lamp':true})
	lc=lv.wmat.get_shader_parameter('lc')
	expect(lc[0].r<0.2,'Daylight keeps the point-light glints faint')
	var n0:=lv.wk.emitted
	lv.sync(3.0,Vector2(44,0),Vector2(41,-5),Vector2(60,8),'strike',0.6,false,true,false)
	lv.sync(3.1,Vector2(44,0),Vector2(41,-5),Vector2(60,8),'strike',0.7,false,true,false)
	expect(lv.wk.emitted==n0+1,'A frog strike splashes once')
	lv.sync(3.2,Vector2(44,0),Vector2(41,-5),Vector2(36,0),'rest',0.1,false,true,false)
	lv.sync(3.3,Vector2(44,0),Vector2(41,-5),Vector2(36,0),'strike',0.6,false,true,false)
	expect(lv.wk.emitted==n0+1,'A strike aimed at land leaves no ring')
	lv.quiet()
	expect(lv.wk.alive()==0,'quiet() clears the lake')
	lv.free()
	print('TOTAL ',passed,' passed, ',failed,' failed')
	quit(1 if failed else 0)
