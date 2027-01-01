extends Node3D
const LakeView=preload('res://src/LakeView.gd')
const L=preload('res://src/Lagoon.gd')
const W=preload('res://src/World.gd')
var lake:=LakeView.new()
var lamp:=Node3D.new()
var logs:=Node3D.new()
var routes:=Node3D.new()
var fleck:MeshInstance3D
var nest_light:=OmniLight3D.new()
var crown:=Node3D.new()
var rings:Array[MeshInstance3D]=[]
## Founders plus the nursery's capacity: every worker that can ever exist gets a ring.
const WORKER_RINGS:=10+4
var chips:=Node3D.new()
var large_leaf:MeshInstance3D
var wake:MeshInstance3D
var aura:MeshInstance3D
var fx:Node3D
var evening:=false
var simpler:=false
var land:Variant

func build(v:Variant) -> void:
	land=v
	for n in [lake,lamp,logs,routes,nest_light,crown,chips]: add_child(n)
	lake.build()
	var o:=Vector3(73,0,8)
	for i in 16:
		var a:=TAU*i/16
		var pos:=o+Vector3(2.5*cos(a),0,2.5*sin(a))
		v.orb(self,pos,Vector3(1.23,0.68,1.1),'644534')
		if i%4==0:
			v.rod(self,pos,pos+Vector3.UP*3,0.12,'725337')
			v.rod(self,pos+Vector3.UP*3,o+Vector3.UP*5,0.12,'967745')
			v.orb(self,pos+Vector3.UP*2.5,Vector3.ONE*0.33,'edc071',0.65)
		var petal:MeshInstance3D=v.orb(self,o+Vector3(cos(a)*1.3,4,sin(a)*1.3),Vector3(3.7,0.22,1.28),'287065' if i%2 else '40815b')
		petal.rotation=Vector3(0,-a,-0.5)
	v.cyl(self,o+Vector3.UP*0.08,0.77,0.16,'c68a49')
	v.rod(self,o,o+Vector3.UP*0.68,0.23,'b68f5d')
	v.orb(lamp,o+Vector3.UP*1.04,Vector3.ONE*0.87,'ffcf57',1.65)
	for j in 9:
		var a:=j*TAU/9
		v.orb(lamp,o+Vector3(cos(a)*2.47,0.32,sin(a)*2.47),Vector3.ONE*0.29,'ffcc5e',1.4)
	nest_light.position=o+Vector3.UP*1.65
	nest_light.light_color=Color('ffb852')
	nest_light.omni_range=8
	nest_light.light_energy=2.8
	for q:Vector2 in [L.POST,L.BANK]:
		var start:=Vector3(q.x,0.32,0)
		v.rod(logs,start+Vector3(0,0,-1.2),start+Vector3(0.2,0.38,1.25),0.28,'ad6437')
		for i in [-1,1]: v.orb(logs,start+Vector3(0.12,0.25,i*0.65),Vector3(0.63,0.65,0.11),'ecbe7a',0.32)
	for i in 3:
		var start:=Vector3(36.4,0.0,3.7+i*0.46)
		v.rod(self,start,start+Vector3(0.2,1.55,0),0.081,'48703c')
		large_leaf=v.orb(self,start+Vector3(0.68,1.7,0),Vector3(3.1,0.12,1.1),'518338')
		large_leaf.rotation.z=0.18
	fleck=v.orb(self,Vector3.ZERO,Vector3(0.45,0.4,0.51),'ffae4d',0.5)
	wake=v.orb(self,Vector3.ZERO,Vector3(0.61,0.24,0.41),'14506d')
	for x in [-1,1]:
		v.orb(wake,Vector3(0.28,x*0.03,0.35*x),Vector3.ONE*0.31,'8be7ff',0.82)
		v.rod(wake,Vector3.ZERO,Vector3(0.5,0,1.7*x),0.09,'29504a')
	# One ring per worker the colony can ever hold. Ten rings covered the founders only, so the
	# eleventh worker hatched into an out-of-bounds read every frame: no ring on screen and a script
	# error in the log for the rest of the run.
	for i in WORKER_RINGS:
		var ring:=TorusMesh.new()
		ring.inner_radius=0.58
		ring.outer_radius=0.63
		ring.rings=20
		ring.ring_segments=5
		rings.append(v.piece(self,ring,Vector3.ZERO,Vector3.ONE,'b3ffd5',0.45))
	var points:=[W.HOME,Vector2(11,16),Vector2(24,8),L.COVER,L.DOCK]
	for i in range(1,points.size()):
		var a:Vector2=points[i-1]
		var b:Vector2=points[i]
		for j in 11:
			var p:=a.lerp(b,float(j)/11)
			var shard:MeshInstance3D=v.orb(routes,Vector3(p.x,0.14,p.y),Vector3(0.32,0.14,0.14),'61ffde',0.88)
			shard.rotation.y=-a.direction_to(b).angle()
	for i in 15:
		var a:=TAU*i/15
		v.orb(crown,Vector3(cos(a)*1.3,0.08,sin(a)*1.3),Vector3.ONE*0.12,'8edcf5',0.8)
	for i in 4:
		var stone:=Vector3(11+i*7,0,16-i*3.5)
		v.orb(self,stone,Vector3(1.33,0.96,1.13),'424638')
		for j in 3:
			v.orb(self,stone+Vector3(j*0.27-0.27,0.52+0.1*j,0),Vector3(0.22,0.7+0.4*j,0.24),'73ecd3',0.55).rotation.z=0.19-0.25*j

func sync(s:W,t:float,dt:float=1.0/60.0) -> void:
	visible=not s.inside
	if not visible: return
	var l:=s.lake
	lake.visible=s.p.x>0.0
	if lake.visible:
		lake.sync(t,l.boat,l.frog,l.aim,l.phase,clampf(l.age/L.DUR.get(l.phase,1.0),0,1),l.bridge,l.fruit,s.rain(),dt)
		lake.respond(t,s.p,s.velocity.length(),water_env(s))
	else: lake.quiet()
	logs.visible=not l.bridge
	lamp.visible=l.offered
	nest_light.visible=l.offered
	routes.visible=s.sense
	routes.position.y=sin(t*3.1)*0.075
	wake.position=Vector3(l.boat.x+(-1.55 if l.target==L.DOCK else 1.55),0.19,l.boat.y+sin(t*7)*0.09)
	fleck.visible=l.distract>0
	fleck.position=Vector3(l.decoy.x,0.24,l.decoy.y)
	crown.visible=s.sense and not l.bridge and s.p.x>33
	crown.position=Vector3(57.8,0.27,0) if s.p.x<63 else Vector3(68.3,0.27,0)
	crown.rotation.y=t*1.3
	for i in s.workers.size():
		var w:Dictionary=s.workers[i]
		var ring:=rings[i]
		ring.visible=s.sense and s.at(w.at,6.5)
		if ring.visible:
			var q:Vector2=w.at
			ring.position=Vector3(q.x,W.height(q)+0.08,q.y)
			ring.scale=Vector3.ONE*(0.8+0.18*sin(5*t+i))

# Read-only environment for the water shader. Same day curve as Land.reflect; sky and sun are read from Land when present.
func water_env(s:W) -> Dictionary:
	var e:={'swimming':s.atlas.sea.swim,'riding':s.lake.riding,'boat':s.lake.boat,'rain':s.rain(),'low':s.low_fx,'lamp':s.lake.offered,'carried':s.cargo=='pearl'}
	e.light=clampf(0.62+0.55*cos(s.seconds*TAU/1440.0),0.12,1.0)
	if land!=null:
		var sun:DirectionalLight3D=land.sun
		if sun!=null and sun.is_inside_tree():
			e.sun_dir=sun.global_transform.basis.z
			e.sun_col=sun.light_color
		var sk:ProceduralSkyMaterial=land._skym
		if sk!=null:
			e.sky_t=sk.sky_top_color
			e.sky_h=sk.sky_horizon_color
	return e
