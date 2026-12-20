extends Node3D
# 07D branch graphics. Cave part lives under DeepView (hidden on the surface); the garden mouth and the
# surface hauler live under Land.field. build(v,cave) once after cave.build(); sync(s,t) every frame.
const T=preload('res://src/Tunnel.gd')
const Cavern=preload('res://src/CavernView.gd')
const Ant=preload('res://src/Critter.gd')
var plug:=Node3D.new()
var crack:MeshInstance3D
var beams:Array[Node3D]=[]
var channel:=Node3D.new()
var pit:MeshInstance3D
var water:MeshInstance3D
var exit_ring:MeshInstance3D
var exit_light:=OmniLight3D.new()
var surf:=Node3D.new()
var mouth:=Node3D.new()
var puddle:MeshInstance3D
var hauler:=Ant.new()
var parcel:MeshInstance3D
var lumps:Array[MeshInstance3D]=[]

func pt(q:Vector2,h:float=0.0) -> Vector3: return Vector3(q.x,h,q.y)

func build(v:Variant,cave:Variant) -> void:
	for n in [plug,channel,exit_light]: add_child(n)
	# Rock shell of the branch, made with the cave's own wall builder and shader.
	var g:=Cavern.B.new()
	var cb:=Color(.12,.09,.13)
	var ct:=Color(.45,.33,.25)
	cave.wall(g,Vector2(26.0,11.25),Vector2(30.3,11.25),2.5,.45,11.3,cb,ct)
	cave.wall(g,Vector2(26.0,13.75),Vector2(30.3,13.75),2.5,.45,12.9,cb,ct)
	cave.wall(g,Vector2(30.1,10.9),Vector2(30.1,14.1),2.9,.5,13.7,cb,ct)
	cave.mi(g,cave.smat,self)
	# Soil plug in the gap of the east wall: the dig face, shrinking with each bite.
	for i in 9:
		var q:=Vector2(25.7+(i%3)*0.75,11.6+(i/3)*0.75)
		lumps.append(v.orb(plug,pt(q,0.55+0.35*sin(i*1.7)),Vector3(1.0,1.2+0.3*cos(i),0.95),'6b4a2f',0.05))
	crack=v.rod(plug,pt(T.FACE+Vector2(1.0,-0.6),0.2),pt(T.FACE+Vector2(1.0,0.7),1.6),0.04,'ffc879',0.9)
	# Two seed beams, each an arch of posts and a lintel.
	for i in 2:
		var b:=Node3D.new()
		add_child(b)
		var x:=26.3+i*2.1
		v.rod(b,Vector3(x,0,11.75),Vector3(x,1.85,11.75),0.09,'a8793f')
		v.rod(b,Vector3(x,0,13.25),Vector3(x,1.85,13.25),0.09,'a8793f')
		v.rod(b,Vector3(x,1.85,11.6),Vector3(x,1.85,13.4),0.1,'c28f4d')
		v.orb(b,Vector3(x,1.95,12.5),Vector3(.36,.22,.5),'f0b96b',0.25)
		beams.append(b)
	# Drain channel from the branch mouth down past the sump towards the farm.
	for seg:Array in [[T.FACE+Vector2(2.0,0.85),T.SUMP],[T.SUMP,Vector2(19.5,11.4)],[Vector2(19.5,11.4),T.FARM+Vector2(1.2,1.0)]]:
		v.rod(channel,pt(seg[0],0.05),pt(seg[1],0.05),0.11,'4fb8e6',0.55)
	pit=v.cyl(self,pt(T.SUMP,0.02),0.55,0.06,'15324a',0.3)
	water=v.piece(self,BoxMesh.new(),pt(T.BODY.get_center(),0.13),Vector3(T.BODY.size.x,0.1,T.BODY.size.y),'3b86d6',0.35)
	var torus:=TorusMesh.new()
	torus.inner_radius=0.8
	torus.outer_radius=0.9
	exit_ring=v.piece(self,torus,pt(T.END,0.08),Vector3.ONE,'b8f37a',0.9)
	exit_light.position=pt(T.END,1.3)
	exit_light.light_color=Color('d9ffb0')
	exit_light.omni_range=4.2
	exit_light.light_energy=1.1
	# Garden mouth beside the nest door.
	v.field.add_child(surf)
	surf.add_child(mouth)
	v.cyl(mouth,v.xyz(T.SURF,0.01),0.7,0.05,'1d130c')
	for i in 7:
		var a:=i*TAU/7
		v.orb(mouth,v.xyz(T.SURF+Vector2(cos(a),sin(a))*0.95,0.12),Vector3(.42,.26,.4),'7a5636',0.02)
	puddle=v.cyl(mouth,v.xyz(T.SURF,0.07),0.66,0.03,'4b9be0',0.4)
	surf.add_child(hauler)
	hauler.setup('worker')
	parcel=v.orb(hauler,Vector3(0,.35,-.58),Vector3(.53,.32,.47),'56ffcf',.65)
	hauler.visible=false
	plug.visible=true

func sync(s:Variant,t:float,v:Variant=null) -> void:
	var d:Dictionary=s.den
	var k:=T.of(d)
	var dug:bool=k.stage!='none'
	mouth.visible=dug
	puddle.visible=dug and k.wet
	var walk:bool=k.haul and d.delivered>0 and d.runner.x>T.END.x+0.01
	hauler.visible=walk and not s.deep and not s.inside and s.zone==0
	if hauler.visible:
		var q:=T.surface_runner(d)
		var here:Vector3=v.xyz(q) if v else Vector3(q.x,0,q.y)
		var diff:=here-hauler.position
		if diff.length()>0.001: hauler.rotation.y=atan2(-diff.x,-diff.z)
		hauler.position=here
		hauler.pose(t,0.0 if diff.length()<.001 else 2.0,false,0.0)
		parcel.visible=d.parcel
	if not s.deep: return
	plug.visible=not dug
	if not dug:
		var left:=1.0-0.28*float(k.digs)
		for i in lumps.size(): lumps[i].scale=Vector3.ONE*left*(1.0 if i%3!=0 else 1.0-0.2*float(k.digs))
		crack.visible=s.at(T.FACE,6) and not s.low_fx
	for i in beams.size(): beams[i].visible=dug and k.beams>i
	channel.visible=dug and k.drain
	pit.visible=dug and k.sump>0
	water.visible=dug and k.wet
	water.position.y=0.1+0.04*sin(t*2.0)
	exit_ring.visible=T.open(d)
	exit_light.visible=T.open(d) and not s.low_fx
