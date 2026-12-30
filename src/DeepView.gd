extends Node3D
const Cavern=preload('res://src/CavernView.gd')
const Hunter=preload('res://src/Hunter.gd')
const D=preload('res://src/Depths.gd')
const Ant=preload('res://src/Critter.gd')
var cave:=Cavern.new()
var beast:=Hunter.new()
var nurse:=Ant.new()
var supplier:=Ant.new()
var parcel:MeshInstance3D
var lamp:=OmniLight3D.new()
var glow:=OmniLight3D.new()
var danger:MeshInstance3D
var ripple:MeshInstance3D
var seed_mesh:MeshInstance3D
var road:=Node3D.new()
var under_env:=Environment.new()
var lamps:Array[MeshInstance3D]=[]
var track:=Node3D.new()
var garden_route:=Node3D.new()
var ring_surface:=Node3D.new()
var signal_light:MeshInstance3D
var lamp_pos:=Vector3.ZERO
var noise_flora:Array[MeshInstance3D]=[]
var gate_light:=OmniLight3D.new()
var gate_orb:MeshInstance3D
var garden_gate:=Node3D.new()
var mushroom:MeshInstance3D
var west_ring:MeshInstance3D
var branch:=preload('res://src/TunnelView.gd').new()
var land:Variant

func pt(q:Vector2,h:float=0.08) -> Vector3: return Vector3(q.x,h,q.y)
static var _ring_shader:Shader
func make_ring(v:Variant,parent:Node,point:Vector2,tint:String,r:float) -> MeshInstance3D:
	if _ring_shader==null:
		_ring_shader=Shader.new()
		_ring_shader.code="""shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled;
uniform vec4 tint:source_color;
void fragment(){
 vec2 p=(UV-vec2(0.5))*2.0;
 float off=abs(length(p)-0.72);
 float runes=smoothstep(-0.2,0.6,sin(atan(p.y,p.x)*14.0+TIME*0.8));
 ALBEDO=tint.rgb;
 ALPHA=(1.0-smoothstep(0.0,0.26,off))*0.35+(1.0-smoothstep(0.0,0.05,off))*0.5*runes;
}
"""
	var mesh:=PlaneMesh.new()
	mesh.size=Vector2.ONE*r*2.0/0.72
	var node:MeshInstance3D=v.piece(parent,mesh,pt(point),Vector3.ONE,tint,0.97)
	var mat:=ShaderMaterial.new()
	mat.shader=_ring_shader
	mat.set_shader_parameter('tint',Color(tint))
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
var _pool_shader: Shader
func make_pool(v:Variant,parent:Node,pos:Vector3,tint:String,r:float) -> MeshInstance3D:
	if _pool_shader==null:
		_pool_shader=Shader.new()
		_pool_shader.code="""shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled;
uniform vec4 tint:source_color;
void fragment(){
 vec2 p=(UV-vec2(0.5))*2.0;
 float d=length(p);
 ALBEDO=tint.rgb;
 ALPHA=(1.0-smoothstep(0.0,1.0,d))*0.3;
}
"""
	var mesh:=PlaneMesh.new()
	mesh.size=Vector2.ONE*r*2.0
	var node:MeshInstance3D=v.piece(parent,mesh,pos,Vector3.ONE,tint,0.0)
	var mat:=ShaderMaterial.new()
	mat.shader=_pool_shader
	mat.set_shader_parameter('tint',Color(tint))
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
func entrance(v:Variant,parent:Node,point:Vector2,tint:String) -> void:
	var where:=pt(point,0.02)
	v.cyl(parent,where,1.04,0.08,'081522')
	make_ring(v,parent,point,tint,1.05)
	make_ring(v,parent,point,tint,0.7)
	# The caps were glowing squashed spheres on 0.09 rods, so the eight of them read as flat teal
	# mushrooms floating over the floor. A lamp is recognised by the light it throws, not by its body,
	# so each one now lays a pool of its own light on the ground; the body above it is a thin post with
	# a small shade that is only just wider than the lit seam, because a shade much wider than the
	# body is exactly the silhouette of a mushroom.
	for i in 8:
		var a:=i*PI/7.0
		var pos:=where+Vector3(1.45*cos(a),0,-sin(a)*1.13)
		var h:=0.15+sin(a)*0.6
		make_pool(v,parent,pos+Vector3.UP*0.014,tint,0.6)
		v.cyl(parent,pos+Vector3.UP*0.05,0.15,0.1,'4a3a2c')
		v.rod(parent,pos+Vector3.UP*0.08,pos+Vector3.UP*h,0.07,'6a5c47')
		v.cyl(parent,pos+Vector3.UP*(h+0.1),0.12,0.2,'4a3a2c')
		var seam:MeshInstance3D=v.cyl(parent,pos+Vector3.UP*(h+0.21),0.14,0.04,tint,0.5)
		lamps.append(seam)
		var cap:MeshInstance3D=v.orb(parent,pos+Vector3.UP*(h+0.26),Vector3(0.19,0.08,0.19),'5a4634')
		cap.rotation.z=cos(a)*0.12
func build(v:Variant) -> void:
	for obj in [cave,beast,nurse,supplier,lamp,glow,road,track,gate_light]: add_child(obj)
	cave.build()
	add_child(branch)
	branch.build(v,cave)
	land=v
	beast.build()
	nurse.setup('nurse')
	supplier.setup('worker')
	parcel=v.orb(supplier,Vector3(0,.35,-.58),Vector3(.53,.32,.47),'56ffcf',.65)
	v.orb(supplier,Vector3(0,.33,.16),Vector3(.23,.09,.23),'a4ffd7',.45)
	v.field.add_child(garden_route)
	v.field.add_child(ring_surface)
	v.field.add_child(garden_gate)
	entrance(v,v.nest,D.NEST,'49ebd0')
	make_ring(v,self,D.SHAFT,'61ffd6',1.15)
	make_ring(v,self,D.SHAFT,'61ffd6',0.73)
	for j in 8:
		var theta:=j*PI/4
		v.orb(self,pt(D.SHAFT,.15)+Vector3(cos(theta),0,sin(theta))*1.31,Vector3(.34,.29,.34),'52d5ad',0.5)
	entrance(v,v.field,D.LAKE,'fac061')
	west_ring=make_ring(v,v.field,Vector2(-24,-12),'73ffdb',1.16)
	make_ring(v,self,D.EAST,'e8cd82',0.45)
	make_ring(v,self,D.WEST,'55eddc',1.16)
	for i in 49:
		var q:=Vector2(0,18).lerp(Vector2(-24,-12),float(i)/48)
		q.x-=6.0*sin(i*PI/48.0)
		v.orb(garden_route,v.xyz(q,0.19),Vector3(0.18,0.14,0.19),'c799ff',0.7)
	for i in range(1,D.GUIDE.size()):
		for j in 10:
			var point:Vector2=D.GUIDE[i-1].lerp(D.GUIDE[i],j/10.0)
			v.orb(road,pt(point,0.10),Vector3(0.14,0.14,0.19),'85ffbb',0.84)
	for i in 19:
		var point:=Vector2(sin(i*2.1)*0.39,9-i*0.83)
		v.orb(track,pt(point),Vector3(0.15,0.11,0.36),'f2c592',0.18).rotation.y=sin(i*2.2)*0.6
	for i in 14:
		var x:float=-5+i%2*10
		var pos:=Vector3(x+cos(i)*0.72,0,(i/2)*1.85-5.3)
		v.rod(self,pos,pos+Vector3.UP*0.24,0.05,'218382')
		noise_flora.append(v.orb(self,pos+Vector3.UP*0.29,Vector3(0.46,0.21,0.48),'6cfaed',0.68))
	for i in 8:
		var a:=PI*i/7
		v.orb(self,pt(D.SHELL,0.19)+Vector3(cos(a)*0.5,0,sin(a)*0.62),Vector3(.26,.37,.34),'ffe0b1',0.3)
	seed_mesh=v.orb(self,Vector3.ZERO,Vector3(.36,.31,.55),'f9a53d',0.56)
	danger=make_ring(v,self,Vector2.ZERO,'ff423c',1.48)
	ripple=make_ring(v,self,Vector2.ZERO,'cfe6ee',0.45)
	under_env.background_mode=Environment.BG_COLOR
	under_env.background_color=Color('091229')
	under_env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	under_env.ambient_light_color=Color('a5c3ee')
	under_env.ambient_light_energy=0.64
	under_env.fog_enabled=true
	under_env.fog_light_color=Color('263362')
	under_env.fog_density=0.012
	v.grade(under_env,false)
	under_env.fog_light_energy=0.48
	lamp.light_color=Color('ffdd93')
	lamp.omni_range=6.25
	lamp.light_energy=1.28
	glow.light_color=Color('fc3b66')
	glow.omni_range=4.6
	gate_light.position=pt(D.GATE,1.4)+Vector3(0,0,1)
	gate_light.light_color=Color('fdb456')
	gate_light.omni_range=5
	gate_light.light_energy=1.35
	# The amber gate carried a 5 m light, so from the nurse 20 m away it was a dark patch at the edge
	# of the frame: the goal line named it and nothing in the world showed it. A glowing amber orb in
	# the gate's own colour is the language the depths already taught with the green moss - same cue,
	# different colour - and it keeps the gate from being confused with the green glow.
	gate_orb=v.orb(self,pt(D.GATE,1.25),Vector3.ONE*0.85,'fdb456',1.45)
	for i in 9:
		var a:=i*TAU/9
		v.orb(garden_gate,Vector3(-24+cos(a)*2.7,1.61+sin(i*2.4),-12+sin(a)*2.4),Vector3.ONE*0.27,'b5fe70',0.87)
	for i in 6:
		v.orb(ring_surface,pt(D.LAKE,0.2)+Vector3(-2+i*.73,0,1.45),Vector3.ONE*.24,'ffcb77',0.45)
	visible=false

func sync(s:Variant,t:float,cam:Camera3D) -> void:
	var d:Dictionary=s.den
	visible=s.deep
	garden_route.visible=s.sense
	garden_gate.visible=d.vent=='open'
	ring_surface.visible=d.vent=='sealed'
	cam.environment=under_env if s.deep else null
	branch.sync(s,t,land)
	if not s.deep: return
	cave.sync(d,s.p,t,s.sense,s.low_fx)
	lamp.position=pt(s.p,1.65)+Vector3(0,0,0.45)
	lamp.light_energy=2.0 if s.sense else 1.5
	gate_light.visible=not s.low_fx and not d.opened
	if gate_orb!=null: gate_orb.visible=not d.opened
	var phase:String=d.phase
	var progress:=clampf(float(d.age)/float(D.DUR[phase]),0,1)
	beast.position=pt(d.hunter,0)
	beast.rotation.y=lerp_angle(beast.rotation.y,atan2(-d.heading.x,-d.heading.y),0.42)
	beast.pose(t,d.moved,phase,progress)
	glow.position=beast.position+Vector3.UP*1.4
	glow.light_energy=1.8 if phase in ['warn','strike'] else 0.4
	glow.visible=not s.low_fx
	supplier.visible=(d.fixed or d.tunnel.haul) and d.delivered>0 and d.runner.x<=branch.T.END.x+0.01
	if supplier.visible:
		var here:=pt(d.runner,0)
		var diff:=here-supplier.position
		if diff.length()>0.001: supplier.rotation.y=atan2(-diff.x,-diff.z)
		supplier.position=here
		supplier.pose(t,0.0 if diff.length()<.001 else 2.1,false,0.0)
		parcel.visible=d.parcel
	var next:=pt(d.nurse,0)
	var delta:=next-nurse.position
	if delta.length()>0.001: nurse.rotation.y=lerp_angle(nurse.rotation.y,atan2(-delta.x,-delta.z),0.52)
	nurse.position=next
	nurse.pose(t,1.6 if delta.length()>0.001 else 0.0,d.nurse_goal!='rest',1.0 if d.nurse_goal=='dig' else 0.0)
	danger.visible=phase in ['warn','strike']
	danger.position=pt(d.aim,.14)
	danger.scale=Vector3.ONE*(1.6-0.6*progress if phase=='warn' else 1.0)
	ripple.visible=d.wave>0.0
	ripple.position=pt(d.origin,.105)
	ripple.scale=Vector3.ONE*(.21+(1.0-d.wave)*3.4)
	seed_mesh.visible=d.seed_timer>0
	seed_mesh.position=pt(d.seed_at,0.19+0.08*absf(sin(t*18)))
	road.visible=s.sense
	track.visible=d.fixed or s.known.has('shell_trail')
	for i in noise_flora.size():
		var orb:=noise_flora[i]
		var amp:=0.0
		if d.light_time>0: amp=clampf(1.0-absf(orb.position.distance_to(pt(d.origin))-(1.45-d.light_time)*10)*0.46,0,1)
		orb.scale=Vector3(.46,.21,.48)*(1.0+1.15*amp)
