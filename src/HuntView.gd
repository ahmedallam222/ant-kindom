extends Node3D
const Motion=preload('res://src/Motion.gd')
# Original stylized orchid mantis: pale pink petals and teal accents, articulated legs and raptorial claws.
const H=preload('res://src/WildHunter.gd')
var land:Variant
var mantis:=Node3D.new()
var body:=Node3D.new()
var abdomen:=Node3D.new()
var head:=Node3D.new()
var arms:Array[Node3D]=[]
var elbows:Array[Node3D]=[]
var hips:Array[Node3D]=[]
var knees:Array[Node3D]=[]
var wings:Array[Node3D]=[]
var eyes:Array[MeshInstance3D]=[]
var tents:Array[Node3D]=[]
var ring:MeshInstance3D
var fill:MeshInstance3D
var line:MeshInstance3D
var mark:MeshInstance3D
var cover:=Node3D.new()
var _pose:=Vector2(0,0)
var _last:=Vector2.ZERO
var _gait:=0.0
var _eye_hot:=false
var _built:=false

func pivot(parent:Node3D,at:Vector3)->Node3D:
	var n:=Node3D.new()
	parent.add_child(n)
	n.position=at
	return n

func limb(parent:Node3D,at:Vector3,a:Vector3,b:Vector3,ra:float,rb:float,c1:String,c2:String)->Array[Node3D]:
	var hip:=pivot(parent,at)
	land.rod(hip,Vector3.ZERO,a,ra,c1)
	var knee:=pivot(hip,a)
	land.rod(knee,Vector3.ZERO,b,rb,c2)
	land.orb(hip,a,Vector3.ONE*ra*2.3,'19c4b4',.25)
	return [hip,knee]

func build(v:Variant)->void:
	land=v
	add_child(cover)
	add_child(mantis)
	mantis.add_child(body)
	var pink:='f7c4da'
	var pale:='ffe6f0'
	var teal:='19c4b4'
	var deep:='0f7f7a'
	land.orb(body,Vector3(0,1.5,.3),Vector3(.62,.62,1.5),pink)
	land.orb(body,Vector3(0,1.86,1.2),Vector3(.38,.4,1.1),pale)
	land.orb(body,Vector3(0,1.4,.95),Vector3(.34,.2,.5),teal,.15)
	body.add_child(abdomen)
	abdomen.position=Vector3(0,1.5,-.35)
	abdomen.rotation.x=-.18
	land.orb(abdomen,Vector3(0,0,-1.25),Vector3(.86,.74,2.6),pale)
	for i in 5:
		land.orb(abdomen,Vector3(0,.3-i*.015,-.35-i*.44),Vector3(.7-i*.04,.2,.18),teal if i%2==0 else deep,.1)
	land.orb(abdomen,Vector3(0,-.04,-2.55),Vector3(.3,.26,.5),pink)
	for side:int in [-1,1]:
		var wing:=pivot(abdomen,Vector3(.28*side,.34,-.1))
		wings.append(wing)
		land.orb(wing,Vector3(.42*side,.12,-1.35),Vector3(.95,.06,2.5),'ff9fc6')
		land.orb(wing,Vector3(.46*side,.16,-1.35),Vector3(.12,.05,2.2),teal,.1)
		land.orb(wing,Vector3(.42*side,.17,-.55),Vector3(.52,.04,.8),'ffc7df')
	body.add_child(head)
	head.position=Vector3(0,2.12,1.86)
	land.orb(head,Vector3.ZERO,Vector3(.68,.5,.52),pale)
	land.orb(head,Vector3(0,-.18,.28),Vector3(.36,.22,.3),pink)
	for side:int in [-1,1]:
		var eye:MeshInstance3D=land.orb(head,Vector3(.34*side,.1,.12),Vector3.ONE*.31,teal,.55)
		eyes.append(eye)
		land.orb(head,Vector3(.4*side,.12,.25),Vector3.ONE*.1,'06312f')
		land.rod(head,Vector3(.14*side,.22,.22),Vector3(.42*side,.9,.9),.016,deep)
		land.orb(head,Vector3(.42*side,.9,.9),Vector3.ONE*.07,'e6fff9',.6)
	for side:int in [-1,1]:
		var shoulder:=pivot(body,Vector3(.3*side,1.95,1.06))
		arms.append(shoulder)
		land.rod(shoulder,Vector3.ZERO,Vector3(0,.55,1.15),.14,pink)
		for j in 3:
			var q:=Vector3(.1*side,.18+.15*j,.34+.28*j)
			land.orb(shoulder,q,Vector3(.09,.2,.1),teal,.25)
		var elbow:=pivot(shoulder,Vector3(0,.55,1.15))
		elbows.append(elbow)
		land.orb(elbow,Vector3.ZERO,Vector3.ONE*.3,teal,.3)
		land.rod(elbow,Vector3.ZERO,Vector3(0,-.2,-1.05),.085,pale)
		land.orb(elbow,Vector3(0,-.2,-1.05),Vector3(.12,.13,.4),'fff7fb')
		for j in 3:
			land.orb(elbow,Vector3(.06*side,-.05-.04*j,-.35-.25*j),Vector3(.06,.14,.06),deep)
		land.rod(elbow,Vector3(0,-.2,-1.05),Vector3(0,-.52,-.88),.045,'fff7fb')
		land.rod(elbow,Vector3(0,-.52,-.88),Vector3(0,-.55,-.72),.03,teal,.4)
	var legs:=[[.55,.95,.25,.9,-1.62,.3],[-.35,.9,.3,-.55,.8,-1.65]]
	for k in 2:
		for side:int in [-1,1]:
			var z:float=[.55,-.35][k]
			var parts:Array[Node3D]
			if k==0: parts=limb(body,Vector3(.34*side,1.4,z),Vector3(.95*side,.25,.25),Vector3(.9*side,-1.62,.3),.07,.05,pink,deep)
			else: parts=limb(body,Vector3(.3*side,1.35,z),Vector3(.9*side,.3,-.55),Vector3(.8*side,-1.65,-.7),.07,.05,pink,deep)
			hips.append(parts[0])
			knees.append(parts[1])
			land.orb(parts[0],Vector3(.48*side,.14,.1*(1.0-2.0*k)),Vector3(.7,.07,.44),'ffc7df')
	land.mat('ff5a6e',1.0)
	_build_cover()
	_build_telegraph()
	_built=true

func _build_cover()->void:
	for j in H.HIDES.size():
		var tent:=Node3D.new()
		cover.add_child(tent)
		tents.append(tent)
		tent.position=land.xyz(H.HIDES[j])
		land.cyl(tent,Vector3(0,.02,0),1.7,.04,'1ea89b',.2)
		for i in 7:
			if i==0: continue
			var a:=TAU*i/7.0
			var blade:=pivot(tent,Vector3(cos(a)*.95,0,sin(a)*.95))
			blade.rotation.y=-a
			var lean:=pivot(blade,Vector3.ZERO)
			lean.rotation.z=.62
			land.orb(lean,Vector3(0,.85,0),Vector3(.16,1.8,.7),'2fd5cb' if i%2 else '1aa89f',.14)
		land.orb(tent,Vector3(0,1.5,0),Vector3(.34,.4,.34),'8ffff2',.6)
	for i in H.SAFE.size()-1:
		var a:Vector2=H.SAFE[i]
		var b:Vector2=H.SAFE[i+1]
		var n:=maxi(2,int(a.distance_to(b)/3.0))
		for k in n:
			land.orb(cover,land.xyz(a.lerp(b,float(k)/n),.04),Vector3(.44,.06,.44),'a6fff5',.3)
	for i in 18:
		var a:=TAU*i/18.0
		var q:Vector2=H.HOME+Vector2(cos(a),sin(a))*H.RADIUS
		land.rod(cover,land.xyz(q),land.xyz(q,.9),.03,'0f7f7a')
		land.orb(cover,land.xyz(q,.95),Vector3(.26,.34,.26),'ffb3d1',.25)

func _build_telegraph()->void:
	var m:=TorusMesh.new()
	m.inner_radius=.88
	m.outer_radius=1.0
	m.rings=24
	m.ring_segments=6
	ring=MeshInstance3D.new()
	ring.mesh=m
	ring.material_override=land.mat('ff5a6e',1.2)
	add_child(ring)
	fill=land.cyl(self,Vector3.ZERO,1.0,.03,'ff5a6e66',.6)
	line=land.rod(self,Vector3.ZERO,Vector3(0,.1,1),.05,'ff8a9b',.7)
	mark=land.orb(self,Vector3.ZERO,Vector3(.3,.3,.3),'ffe08a',.9)
	ring.visible=false
	fill.visible=false
	line.visible=false
	mark.visible=false

func sync(s:Variant,t:float,dt_in:float=1.0/60.0)->void:
	if not _built: return
	var west:bool=not s.inside and not s.deep and s.zone==0 and s.p.x<-45.0
	visible=west
	if not west: return
	var h:Dictionary=s.atlas.hunter
	var pos:Vector2=h.pos
	var dt:=1.0/60.0
	mantis.position=land.xyz(pos)
	mantis.rotation.y=Motion.approach_angle(mantis.rotation.y,atan2(h.face.x,h.face.y),dt_in,0.15)
	var moved:float=pos.distance_to(_last)
	_last=pos
	_gait+=minf(moved,1.0)*5.0
	var ph:String=h.phase
	var tgt_s:=0.0
	var tgt_e:=0.0
	var rate:=8.0
	var rise:=0.0
	match ph:
		'alert':
			tgt_s=-.35
			tgt_e=.5
			rise=.1
		'stalk':
			tgt_s=-.2
			tgt_e=.3
			rise=.05
		'windup':
			var k:float=clampf(h.t/maxf(h.dur,.1),0.0,1.0)
			tgt_s=-1.1*k
			tgt_e=1.8*k
			rise=.35*k
			rate=14.0
		'strike':
			tgt_s=.3
			tgt_e=3.1
			rate=34.0
			rise=-.1
		'recover':
			tgt_s=.1
			tgt_e=2.0
		'bait','fooled':
			tgt_s=.15
			tgt_e=.2
			rise=.02
	_pose.x=lerpf(_pose.x,tgt_s,1.0-exp(-rate*dt))
	_pose.y=lerpf(_pose.y,tgt_e,1.0-exp(-rate*dt))
	for i in arms.size():
		arms[i].rotation.x=_pose.x
		elbows[i].rotation.x=_pose.y
	var sway:=sin(t*2.1)*.04
	body.rotation.x=-rise+sway
	abdomen.rotation.x=-.18-rise*1.2+(sin(t*14.0)*.08 if ph=='windup' else 0.0)
	body.position.y=.04*sin(t*1.7)+(.06*sin(t*40.0) if ph=='fooled' else 0.0)
	var flare:=.9 if ph=='windup' else (.35 if ph=='alert' else 0.05)
	for i in wings.size():
		wings[i].rotation.z=flare*(1 if i==1 else -1)
	for i in hips.size():
		var f:float=sin(_gait+i*PI*(1.0 if i%2==0 else 0.0)+(i/2)*1.3)
		var on:float=minf(moved*60.0,1.0)
		hips[i].rotation.y=f*.32*on*(1 if i%2 else -1)
		knees[i].rotation.z=maxf(0.0,f)*.45*on*(1 if i%2 else -1)
	var hot:=ph in ['windup','strike']
	if hot!=_eye_hot:
		_eye_hot=hot
		for e in eyes: e.material_override=land.mat('ff6a7d' if hot else '19c4b4',.9 if hot else .55)
	head.rotation.y=sin(t*.9)*.18 if ph=='rest' else 0.0
	var show:=ph in ['windup','strike']
	ring.visible=show
	fill.visible=show
	line.visible=show
	if show:
		var goal:Vector2=h.goal
		var k:float=1.0 if ph=='strike' else clampf(h.t/maxf(h.dur,.1),0.0,1.0)
		var at:Vector3=land.xyz(goal,.08)
		ring.position=at
		ring.scale=Vector3(H.TELE,1.0,H.TELE)
		fill.position=at
		fill.scale=Vector3(H.TELE*2.0*k,.5,H.TELE*2.0*k)
		var from:Vector3=land.xyz(pos,1.6)
		line.position=(from+at)*.5
		line.quaternion=Quaternion(Vector3.UP,from.direction_to(at))
		line.scale=Vector3(.1,from.distance_to(at)/2.0,.1)
	mark.visible=ph in ['alert','stalk','bait']
	mark.position=land.xyz(pos,3.6+.15*sin(t*6.0))
