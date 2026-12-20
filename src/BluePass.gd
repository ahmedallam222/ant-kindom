extends Node3D
const S=preload('res://src/Sea.gd')
const Reef=preload('res://src/ReefView.gd')
var reef:Reef
var land:Variant
var beacons:Array[Node3D]=[]
var spawn:Array[Node3D]=[]
var trail:Array[MeshInstance3D]=[]
var trap:Node3D
var crop:Node3D
var rudder:Node3D
var lamp:OmniLight3D
var dots:Array[MeshInstance3D]=[]
var cave_gate:Node3D
var load_ms:=0
var cold_for:=0.0

# The dry-side arch belongs to DeepView. All other child nodes are disposable.
func discard_hidden()->void:
	if visible or reef==null: return
	for child:Node in get_children():
		remove_child(child)
		child.queue_free()
	for list:Array in [beacons,spawn,trail,dots]: list.clear()
	reef=null
	trap=null
	crop=null
	rudder=null
	lamp=null
	cold_for=0.0

func budget(s:Variant,dt:float)->void:
	if visible or reef==null or s.atlas.sea.swim or (s.deep and s.at(S.MOUTH,8.0)) or (s.zone==0 and not s.deep and not s.inside and s.p.x>32.0):
		cold_for=0.0
		return
	cold_for+=minf(.25,dt)
	if cold_for>=(3.0 if s.low_fx else 12.0): discard_hidden()

func node(n:Node,p:Vector3)->Node3D:
	var child:=Node3D.new()
	n.add_child(child)
	child.position=p
	return child

func ring(n:Node,p:Vector3,r:float,c:String,vertical:bool=false)->MeshInstance3D:
	var tor:=TorusMesh.new()
	tor.rings=30
	tor.ring_segments=6
	tor.outer_radius=r
	tor.inner_radius=r*.944
	var m:MeshInstance3D=land.piece(n,tor,p,Vector3.ONE,c,.67)
	if vertical: m.rotation.z=PI/2
	return m

func arch(n:Node3D)->void:
	for i in 16:
		var a:=TAU*i/16
		var b:Vector3=Vector3(0,cos(a),sin(a))
		land.orb(n,b*1.87,Vector3(1.35,1.09,1.08),'244760' if i%2 else '1b374f')
		land.orb(n,b*1.36,Vector3(.92,.18,.18),'52ffed',.84)
	ring(n,Vector3.ZERO,1.3,'61e7ea',true)
	land.orb(n,Vector3.ZERO,Vector3(.25,2.52,2.52),'103451',.28)
	for i in 9:
		var b:=Vector3(0,cos(i*2.4),sin(i*2.4))
		land.orb(n,b*(.14+.11*i),Vector3(.36,.11,.11),'7eefff',1.1)

func build(v:Variant,deep:Node3D)->void:
	land=v
	visible=false
	cave_gate=node(deep,Vector3(S.MOUTH.x,1.72,S.MOUTH.y))
	cave_gate.rotation.y=PI*.5
	arch(cave_gate)

func populate()->void:
	var start:=Time.get_ticks_msec()
	trap=Node3D.new()
	crop=Node3D.new()
	rudder=Node3D.new()
	lamp=OmniLight3D.new()
	reef=Reef.new()
	add_child(reef)
	reef.build(land)
	add_child(lamp)
	lamp.omni_range=6.4
	lamp.light_color=Color('b0ffff')
	lamp.light_energy=1.18
	for i in S.POINTS.size():
		var q:=S.point(i)
		var site:=node(self,q)
		beacons.append(site)
		match i:
			0:
				for j in 3: ring(site,Vector3.UP*(.74*j),1.63-j*.24,'98ffff')
			1,3,6:
				for j in 6:
					var a:=TAU*j/6
					var p:=Vector3(cos(a)*.9,-2.1,sin(a)*.9)
					land.orb(site,p,Vector3(.66,2.32,.69),'2c7983')
					ring(site,p+Vector3.UP*1.01,.24,'79fff3')
				for j in 14: dots.append(land.orb(site,Vector3.ZERO,Vector3.ONE*.14,'a1ffff',1.15))
			2:
				site.add_child(crop)
				for j in 12:
					var a:=j*TAU/12
					var p:=Vector3(cos(a)*1.2,-1.12,sin(a)*1.2)
					land.orb(site,p,Vector3(.64,.95,.62),'b2556c')
					var coral:Node3D=land.orb(crop,p+Vector3.UP*.84,Vector3(.24,1.65,.31),'ff956a',.25)
					coral.rotation=Vector3(.36,PI*.5-a,0)
					land.orb(crop,p+Vector3.UP*1.64,Vector3(.42,.31,.42),'ffe68d',.75)
			4:
				site.add_child(trap)
				for j in 9:
					var u:float=(j-4)*.38
					land.rod(trap,Vector3(-1.1,u,-1.6),Vector3(-1.1,u,1.6),.028,'dfbfa1')
					land.rod(trap,Vector3(-1.1,-1.6,u),Vector3(-1.1,1.6,u),.028,'dfbfa1')
				for j in 6:
					var fry:=node(self,q)
					spawn.append(fry)
					land.orb(fry,Vector3.ZERO,Vector3(.79,.35,.29),'ff945f',.46)
					land.orb(fry,Vector3(.41,0,0),Vector3(.23,.48,.12),'ffb561',.18)
					for side:int in [-1,1]: land.orb(fry,Vector3(-.22,.06,.127*side),Vector3.ONE*.095,'122132')
			5: arch(site)
			7:
				site.add_child(rudder)
				ring(rudder,Vector3.ZERO,1.35,'f19c44',true)
				for j in 5:
					var a:=j*TAU/5
					land.rod(rudder,Vector3.ZERO,Vector3(0,cos(a),sin(a))*1.3,.065,'ffbd49',.32)
	for j in 26: trail.append(land.orb(self,Vector3.ZERO,Vector3.ONE*.14,'9dfced',1.3))
	load_ms=Time.get_ticks_msec()-start

func sync(s:Variant,t:float,cam:Camera3D)->void:
	if not reef: populate()
	reef.sync(s,t,cam)
	var a:Dictionary=s.atlas.sea
	var pos:=S.where(s)
	lamp.visible=not s.low_fx
	lamp.position=pos+Vector3.UP*.92
	for i in beacons.size(): beacons[i].visible=pos.distance_to(S.point(i))<(30 if s.low_fx else 48)
	for i in dots.size():
		var b:=dots[i]
		b.position=Vector3(.68*sin(i*3.6+t),fposmod(t*1.4+i*1.71,10.0)-1.1,.77*cos(i*.6+t*.76))
		b.visible=b.global_position.y<-.2 and (not s.low_fx or i%2==0)
	trap.visible=a.net=='tied'
	var escort:=S.shoal(a)
	for j in spawn.size():
		var f:=spawn[j]
		if j==0 and a.net=='fed':
			f.visible=pos.distance_to(a.scout)<35
			var heading:Vector3=a.scout-f.position
			if heading.length_squared()>.00001: f.rotation.y=atan2(heading.z,-heading.x)
			f.position=a.scout
			continue
		f.visible=pos.distance_to(escort)<35
		if f.visible:
			var rad:float=.72+a.escaped*1.82
			var ang:=t*.82+j*TAU/6
			f.position=escort+Vector3(cos(ang)*rad,sin(2*ang)*.58,sin(ang)*rad)
			f.rotation.y=PI*.5-ang
	crop.position.y=-1.2*(1.0-a.age)
	crop.visible=a.garden!='bare'
	rudder.rotation.x=t*(.56 if a.breach else -1.16)
	var goal:=S.point(S.target(s))
	var dist:=pos.distance_to(goal)
	for j in trail.size():
		var d:=1.4+.86*j+fmod(1.6*t,.86)
		trail[j].visible=(s.sense or a.alarm) and d<dist
		if trail[j].visible: trail[j].position=pos+pos.direction_to(goal)*d+Vector3.UP*(.2+.06*sin(t*4+j))
