extends Node3D
const W=preload('res://src/Wilds.gd')
var land:Variant
var berry:=Node3D.new()
var beetle:=Node3D.new()
var silk:=Node3D.new()
var bloom:=Node3D.new()
var legs:Array[Node3D]=[]
var sites:Array[Node3D]=[]
var gates:Array[Node3D]=[]
var gems:Array[MeshInstance3D]=[]
var lights:Array[Node3D]=[]
var trail:Array[MeshInstance3D]=[]
var point:=OmniLight3D.new()
var previous:=W.POINTS[7]

func orb(n:Node,p:Vector3,sz:Vector3,c:String,e:float=0.0)->MeshInstance3D:
	return land.orb(n,p,sz,c,e)

func branch(parent:Node3D)->Node3D:
	var n:=Node3D.new()
	parent.add_child(n)
	return n

func build(v:Variant)->void:
	land=v
	add_child(point)
	point.omni_range=5.8
	point.light_energy=1.08
	point.light_color=Color('5bfff4')
	add_child(berry)
	var skins:Array[StandardMaterial3D]=[]
	for shade:String in ['7a0a26','94102f','a8163a','660720']:
		var skin:=StandardMaterial3D.new()
		skin.albedo_color=Color(shade)
		skin.roughness=0.22
		skin.metallic_specular=0.7
		skins.append(skin)
	orb(berry,Vector3.ZERO,Vector3(1.55,1.3,1.53),'4a0618')
	for j in 62:
		var y:=1.0-(j+.5)/31.0
		var r:=sqrt(1.0-y*y)
		var offset:=Vector3(cos(2.39996*j)*r,y*.84,sin(2.39996*j)*r)
		orb(berry,offset*.8,Vector3.ONE*(.36+.03*(j%3)),'94102f').material_override=skins[j%4]
	for j in 7:
		var turn:=TAU*j/7
		var leaf:=orb(berry,Vector3(sin(turn)*.36,.77,cos(turn)*.36),Vector3(.2,.05,.82),'3f7d2a' if j%2 else '5c9a32')
		leaf.rotation=Vector3(.3,turn,0)
	land.rod(berry,Vector3(0,.72,0),Vector3(.25,1.16,.21),.066,'487735')
	add_child(beetle)
	beetle.rotation.y=PI
	orb(beetle,Vector3(0,.43,0),Vector3(1.06,.7,1.54),'092137')
	orb(beetle,Vector3(0,.42,-.67),Vector3(.82,.62,.8),'164664')
	for side:int in [-1,1]:
		var wing:=orb(beetle,Vector3(.24*side,.6,.11),Vector3(.56,.56,1.38),'1ea99f',.16)
		wing.rotation.z=-side*.31
		for i in 3:
			orb(beetle,Vector3(.24*side,.88-.07*absf(i-1),.38*i-.28),Vector3(.14,.055,.17),'f1bd4d',.6)
			var leg:=branch(beetle)
			legs.append(leg)
			leg.position=Vector3(.3*side,.38,.35*i-.37)
			var knee:=Vector3(.39*side,.06,.17*(i-1))
			land.rod(leg,Vector3.ZERO,knee,.043,'101329')
			land.rod(leg,knee,knee+Vector3(.14*side,-.43,.11),.033,'272044')
		orb(beetle,Vector3(.29*side,.5,-.94),Vector3.ONE*.18,'f9dd74',.85)
		land.rod(beetle,Vector3(.19*side,.6,-.9),Vector3(.44*side,1,-1.48),.02,'254658')
		orb(beetle,Vector3(.44*side,1,-1.48),Vector3.ONE*.12,'90fff7',.65)
	for i in W.POINTS.size():
		var site:=branch(self)
		sites.append(site)
		site.position=land.xyz(W.POINTS[i])
		if i==0: continue
		var color:String=['','50eee8','ff9b47','e5adff','8cffff','ffbb42','c17aff','71ffe3','63dfff'][i]
		for j in 14:
			var d:=Vector3(cos(TAU*j/14),0,sin(TAU*j/14))
			var p:Vector3=land.xyz(W.POINTS[i]+Vector2(d.x,d.z)*2.08,.08)-site.position
			orb(site,p,Vector3(.21,.12,.21),color,.48)
		if i in [3,6]:
			var gate:=branch(site)
			gates.append(gate)
			for j in 20:
				var a:=PI*j/19
				var p:=Vector3(cos(a)*2.55,sin(a)*3.9,-.74)
				var stone:=orb(site,p,Vector3(1.29,1.09,1.4),'623f70' if j%2 else '40305e')
				stone.rotation.z=a
				orb(site,p+Vector3(0,0,.68),Vector3(.13,.24,.12),color,.96)
			var portal:=orb(gate,Vector3(0,1.15,-.72),Vector3(4.29,5.24,.19),'783dc1',.62)
			var shader:=Shader.new()
			shader.code="""shader_type spatial;
render_mode unshaded;
varying vec2 coord;
void vertex(){coord=VERTEX.xy*2.;}
void fragment(){
 float r=length(coord); float a=atan(coord.y,coord.x)+3.8*r-TIME*.57;
 float w=.5+.5*cos(a*5.+sin(15.*r-1.8*TIME)*.43);
 float center=1.-smoothstep(.07,.98,r);
 vec3 c=mix(vec3(.061,.025,.16),vec3(.45,.13,.69),w*center+.19);
 c+=vec3(.27,.60,.79)*pow(w,8.)*center+vec3(.89,.59,.92)*pow(center,6.);
 c+=vec3(.64,.23,.69)*smoothstep(.80,.98,r);
 ALBEDO=c;
}"""
			var material:=ShaderMaterial.new()
			material.shader=shader
			portal.material_override=material
			for j in 20:
				var a:=TAU*j/20
				orb(gate,Vector3(cos(a)*1.46,1.52+sin(a)*1.48,-.5),Vector3.ONE*.16,'cfe4e6',0.40)
		elif i in [4,5]:
			for j in 7:
				var a:=TAU*j/7
				var crystal:=orb(site,Vector3(cos(a)*1.48,.76,sin(a)*1.48),Vector3(.42,2.12,.48),color,.27)
				crystal.rotation=Vector3(.35,a+.5*PI,0)
			gems.append(orb(site,Vector3(0,2.24,0),Vector3(1,1.61,1),color,.72))
		elif i==1:
			for j in 4:
				var p:=Vector3(cos(j*1.7),0,sin(j*1.7))
				var h:=1.4+j*.86
				land.rod(site,p,p+Vector3.UP*h,.19,'d0dccc')
				orb(site,p+Vector3.UP*h,Vector3(2.36,.43,2.36),'6bfffa',.76)
				orb(site,p+Vector3.UP*(h+.23),Vector3(2.52,.93,2.52),'1a68b0',.22)
		elif i==2:
			site.add_child(bloom)
			land.rod(bloom,Vector3.ZERO,Vector3.UP*1.52,.08,'617b34')
			for j in 9:
				var a:=TAU*j/9
				var inner:=orb(bloom,Vector3(sin(a+.35)*.57,1.81,cos(a+.35)*.57),Vector3(.63,.17,1.07),'ff9c55',.09)
				inner.rotation=Vector3(-.53,a+.35,0)
				orb(bloom,Vector3(sin(a)*.36,2.06,cos(a)*.36),Vector3.ONE*.115,'ffe872',.55)
				var petal:=orb(bloom,Vector3(sin(a),1.75,cos(a)),Vector3(.78,.21,1.84),'ff6479' if j%2 else 'ffac54',.14)
				petal.rotation=Vector3(-.22+.15*sin(j*7.0),a,0)
			orb(bloom,Vector3(0,1.7,0),Vector3(1.2,.74,1.2),'ffcf53',.63)
		elif i==7:
			site.add_child(silk)
			for j in 6:
				var a:=TAU*j/6
				land.rod(silk,Vector3(cos(a)*1.9,.05,sin(a)*1.9),Vector3(0,1,0),.026,'ddefff',.45)
		elif i==8:
			orb(site,Vector3(0,.23,0),Vector3(3.9,.66,3.9),'218eaa',.25)
			for j in 8:
				var a:=TAU*j/8
				orb(site,Vector3(cos(a)*1.64,.32,sin(a)*1.64),Vector3(.55,.76,.54),'76eedd',.33)
	for i in 26: trail.append(orb(self,Vector3.ZERO,Vector3(.16,.15,.2),'efd48c',0.40))
	for i in 9:
		var fly:=branch(self)
		lights.append(fly)
		orb(fly,Vector3.ZERO,Vector3(.12,.14,.26),'172d3c')
		orb(fly,Vector3(0,0,.12),Vector3.ONE*.15,'9ed15c',0.45)
		for side:int in [-1,1]: orb(fly,Vector3(.12*side,.06,0),Vector3(.25,.03,.14),'b9dad1',.21)

func sync(s:Variant,t:float)->void:
	var w:Dictionary=s.atlas.wild
	var team:Dictionary=s.atlas.team
	berry.visible=team.stage not in ['cut','done'] and s.at(team.pos,48)
	if berry.visible:
		var lift:=.96+.05*sin(t*6) if team.stage=='hauling' else .82
		berry.position=land.xyz(team.pos,lift)
	for i in sites.size(): sites[i].visible=s.at(W.POINTS[i],55 if s.low_fx else 81)
	beetle.visible=s.at(w.beetle,42)
	if beetle.visible:
		var motion:Vector2=w.beetle-previous
		if motion.length_squared()>.000001: beetle.rotation.y=atan2(-motion.x,-motion.y)
		beetle.position=land.xyz(w.beetle,.025+.025*sin(t*5))
		for i in legs.size(): legs[i].rotation.x=sin(t*15+PI*i)*(.47 if motion.length_squared()>.000001 else .06)
	previous=w.beetle
	silk.visible=w.trust==0
	bloom.scale=Vector3.ONE*(1.0 if w.garden=='flower' else .15+w.growth*.59 if w.garden=='root' else .075)
	for gate:Node3D in gates: gate.visible=w.open
	for i in 2:
		gems[i].position.y=2.25+.19*sin(t*2.0)+(.84 if w.seals & (1 << i) else 0.0)
		gems[i].rotation.z=t*.84
	var dest:=Vector2(-47,13)
	var guiding:bool=w.ping>0 and w.path>=0 and s.p.x<W.EDGE
	if guiding: dest=W.POINTS[w.path]
	elif s.p.x<W.EDGE:
		if w.trust>0 and w.route<4 and not w.open: dest=w.beetle
		else:
			var best:=INF
			for j in range(1,W.POINTS.size()):
				var distance:float=s.p.distance_to(W.POINTS[j])
				if not w.seen.has(j) and distance<best:
					dest=W.POINTS[j]
					best=distance
			if best==INF: dest=Vector2(0,18)
	elif team.found and team.stage not in ['done','cut']: dest=team.pos
	var draw:bool=guiding or (s.sense and s.p.x<4 and s.p.y>8) or (s.sense and s.p.x<W.EDGE)
	var dist:float=s.p.distance_to(dest)
	for i in trail.size():
		var d:=.8+i*.85+fmod(t*1.6,.85)
		trail[i].visible=draw and d<dist
		if trail[i].visible: trail[i].position=land.xyz(s.p+s.p.direction_to(dest)*d,.25+.085*sin(i*.71+t*4))
	var night:bool=cos(s.seconds*TAU/1440)<-.16
	point.visible=not s.low_fx and s.p.x<W.EDGE and (night or w.pulse>0)
	if point.visible: point.position=land.xyz(s.p,2.25)
	for i in lights.size():
		var fly:Node3D=lights[i]
		fly.visible=not s.low_fx and s.p.x<W.EDGE and (night or w.garden=='flower' or s.rain())
		if fly.visible:
			var center:Vector2=W.POINTS[2] if w.garden=='flower' else w.beetle
			var p:=center+Vector2.from_angle(i*2.4+t*.52)*(1.2+.32*i)
			fly.position=land.xyz(p,1.1+.46*sin(i+t*2.7))
			fly.rotation.y=-t*.52-i*2.4
