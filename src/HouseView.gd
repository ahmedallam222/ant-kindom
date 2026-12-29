extends Node3D
const Motion=preload('res://src/Motion.gd')
# Z2 HOUSE view. Everything is owned by this node. v = Land (helpers orb/rod/cyl/piece only).
const H=preload('res://src/House.gd')
const Critter=preload('res://src/Critter.gd')
const FLOOR_SH:="""shader_type spatial;
varying vec3 wp;
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5);}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	vec2 g=wp.xz/2.4; vec2 c=floor(g); vec2 f=fract(g);
	float chk=mod(c.x+c.y,2.0);
	vec3 col=mix(vec3(0.88,0.82,0.67),vec3(0.58,0.68,0.70),chk)*(0.9+0.1*h(c));
	float gr=smoothstep(0.0,0.035,f.x)*smoothstep(0.0,0.035,f.y)*smoothstep(1.0,0.965,f.x)*smoothstep(1.0,0.965,f.y);
	col=mix(vec3(0.34,0.31,0.27),col,gr)*(0.93+0.07*h(floor(wp.xz*5.0)));
	ALBEDO=col; ROUGHNESS=mix(0.9,0.3,gr); SPECULAR=0.55;
}"""
const WALL_SH:="""shader_type spatial;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	float u=wp.x+wp.z; float st=smoothstep(0.35,0.5,abs(fract(u/1.8)-0.5));
	vec3 paper=mix(vec3(0.86,0.78,0.58),vec3(0.78,0.66,0.45),st);
	vec3 wood=vec3(0.46,0.30,0.18)*(0.8+0.2*sin(wp.y*40.0));
	float dado=smoothstep(3.0,3.06,wp.y);
	ALBEDO=mix(wood,paper,dado)*(0.55+0.45*smoothstep(0.0,5.0,wp.y)); ROUGHNESS=0.85;
}"""
const RUG_SH:="""shader_type spatial;
uniform float breath=0.0;
uniform bool rug=true;
uniform float strip_z=-100.0;
varying vec3 wp;
void vertex(){
	if(rug){
		float w=smoothstep(0.78,1.0,1.0-UV.y);
		VERTEX.y+=w*(0.12+0.4*breath)*(0.7+0.3*sin(VERTEX.x*0.9+TIME*1.7));
	}
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
	vec2 u=wp.xz;
	float d=min(min(wp.x+19.0,8.0-wp.x),min(wp.z-5.0,13.4-wp.z));
	vec3 base=vec3(0.46,0.10,0.13);
	vec2 q=abs(fract(u*0.22)-0.5);
	float dia=smoothstep(0.02,0.0,abs(q.x+q.y-0.32));
	vec3 col=base+vec3(0.18,0.1,0.04)*dia;
	col=mix(col,vec3(0.86,0.66,0.26),step(0.45,d)*step(d,0.85));
	col=mix(col,vec3(0.12,0.17,0.36),step(1.15,d)*step(d,1.6));
	float fib=0.5+0.5*sin(u.x*38.0)*sin(u.y*38.0);
	float comb=smoothstep(1.3,0.8,abs(wp.z-strip_z));
	col=mix(col,col*1.28+vec3(0.05),comb*(0.6+0.4*sin(u.x*70.0)));
	ALBEDO=col*(0.84+0.2*fib); ROUGHNESS=1.0; SPECULAR=0.1;
}"""
const HONEY_SH:="""shader_type spatial;
uniform float pulse=0.0;
uniform float hard=0.0;
void fragment(){
	float fr=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.2);
	vec3 a=mix(vec3(0.86,0.45,0.03),vec3(0.42,0.22,0.03),hard);
	ALBEDO=mix(a,vec3(1.0,0.82,0.28),fr*(1.0-hard));
	ROUGHNESS=mix(0.04,0.5,hard); SPECULAR=1.0;
	EMISSION=vec3(1.0,0.5,0.06)*(0.2+0.2*fr+0.25*pulse)*(1.0-hard*0.7);
}"""
const SHELL_SH:="""shader_type spatial;
void fragment(){
	float fr=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),1.6);
	ALBEDO=mix(vec3(0.04,0.36,0.26),vec3(0.62,0.18,0.72),fr);
	METALLIC=0.75; ROUGHNESS=0.16; EMISSION=vec3(0.02,0.1,0.07)*(1.0-fr);
}"""
const SUGAR_SH:="""shader_type spatial;
varying vec3 wp;
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5);}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	float n=h(floor(wp.xz*9.0)); float tw=step(0.982,n)*(0.5+0.5*sin(TIME*3.0+n*60.0));
	ALBEDO=vec3(0.96,0.98,1.0)*(0.86+0.14*h(floor(wp.xz*34.0))); ROUGHNESS=0.55;
	EMISSION=vec3(0.75,0.9,1.0)*tw*2.0+vec3(0.04,0.06,0.09);
}"""
const ROLLER_SH:="""shader_type spatial;
void fragment(){float s=step(0.5,fract(UV.x*9.0)); ALBEDO=mix(vec3(0.06),vec3(0.82,0.78,0.7),s); ROUGHNESS=0.95;}"""
const BEAM_SH:="""shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
uniform vec3 tint=vec3(1.0,0.82,0.5);
uniform float power=0.06;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	float e=pow(abs(dot(NORMAL,VIEW)),1.5);
	ALBEDO=tint; ALPHA=power*e*smoothstep(0.0,8.0,wp.y)*(0.8+0.2*sin(wp.x*3.0+TIME*0.4));
}"""
const WIND_SH:="""shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
uniform float power=0.0;
uniform float flip=1.0;
void fragment(){
	vec2 uv=UV; float row=floor(uv.y*14.0);
	float s=fract(flip*(1.0-uv.x)*1.3-TIME*(1.2+power)+row*0.37);
	float l=smoothstep(0.0,0.2,s)*smoothstep(0.55,0.25,s);
	float band=step(0.55,fract(sin(row*91.3)*437.5));
	ALBEDO=vec3(0.72,0.92,1.0); ALPHA=l*band*power*0.55*(1.0-uv.x*0.5);
}"""
const SUCK_SH:="""shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
uniform float power=0.0;
void fragment(){
	float s=fract(UV.y*3.0+TIME*2.4+UV.x*2.0);
	ALBEDO=vec3(0.7,0.95,1.0); ALPHA=power*0.35*smoothstep(0.0,0.3,s)*smoothstep(1.0,0.4,s)*(1.0-UV.y*0.5);
}"""
const MOTE_SH:="""shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never;
uniform vec3 sink=vec3(0.0,0.0,0.0);
uniform float power=0.0;
void vertex(){
	vec3 o=MODEL_MATRIX[3].xyz; float f=o.x*1.7+o.z*3.1;
	vec3 w=o+vec3(sin(TIME*0.31+f),sin(TIME*0.23+f*1.3)*0.7,cos(TIME*0.27+f))*0.7;
	vec3 d=sink-w; float k=power*smoothstep(11.0,0.0,length(d));
	w+=d*k*0.4;
	VERTEX=VERTEX+(w-o);
}
void fragment(){ALBEDO=vec3(1.0,0.9,0.65)*0.8; ALPHA=0.45;}"""

var v:Variant
var built:=false
var box_mesh:=BoxMesh.new()
var mats:Dictionary={}
var rug_mat:ShaderMaterial
var honey_mat:ShaderMaterial
var mote_mat:ShaderMaterial
var wind_mat:ShaderMaterial
var suck_mat:ShaderMaterial
var vac:Node3D
var roller:Node3D
var suck:MeshInstance3D
var beetle:Node3D
var bleg:Array[Node3D]=[]
var blades:Node3D
var fan_rate:=0.0
var wind:MeshInstance3D
var honey_blob:MeshInstance3D
var layers:Array[MeshInstance3D]=[]
var crumbs:Node3D
var knot:MeshInstance3D
var spare:MeshInstance3D
var cork:MeshInstance3D
var paper:MeshInstance3D
var flap:Node3D
var wedge_prop:MeshInstance3D
var flag_cloth:MeshInstance3D
var trail:Node3D
var shadow_pool:Array[MeshInstance3D]=[]
var walkers:Array[Critter]=[]
var guards:Array[Critter]=[]
var survivors:Array[Critter]=[]
var last_t:=0.0
var hero_dir:=Vector2.ZERO

func orb(p:Node,loc:Vector3,sz:Vector3,c:String,g:float=0.0) -> MeshInstance3D: return v.orb(p,loc,sz,c,g)
func cyl(p:Node,loc:Vector3,r:float,h:float,c:String,g:float=0.0) -> MeshInstance3D: return v.cyl(p,loc,r,h,c,g)
func rod(p:Node,a:Vector3,b:Vector3,r:float,c:String,g:float=0.0) -> MeshInstance3D: return v.rod(p,a,b,r,c,g)
func box(p:Node,loc:Vector3,sz:Vector3,c:String,g:float=0.0) -> MeshInstance3D: return v.piece(p,box_mesh,loc,sz,c,g)
func gloss(hex:String,rough:float,metal:float) -> StandardMaterial3D:
	var k:=hex+str(rough)+str(metal)
	if not mats.has(k):
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(hex)
		m.roughness=rough
		m.metallic=metal
		mats[k]=m
	return mats[k]
func sm(code:String) -> ShaderMaterial:
	var m:=ShaderMaterial.new()
	var sh:=Shader.new()
	sh.code=code
	m.shader=sh
	return m
func flat(size:Vector2,loc:Vector3,m:Material,sub:Vector2i=Vector2i(1,1)) -> MeshInstance3D:
	var mi:=MeshInstance3D.new()
	var pm:=PlaneMesh.new()
	pm.size=size
	pm.subdivide_width=sub.x
	pm.subdivide_depth=sub.y
	mi.mesh=pm
	mi.material_override=m
	mi.position=loc
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi
func wall(size:Vector2,loc:Vector3,yaw:float) -> void:
	var mi:=MeshInstance3D.new()
	var q:=QuadMesh.new()
	q.size=size
	mi.mesh=q
	mi.material_override=sm(WALL_SH)
	mi.position=loc
	mi.rotation.y=yaw
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
func lamp(loc:Vector3,c:String,e:float,r:float) -> void:
	var l:=OmniLight3D.new()
	l.position=loc
	l.light_color=Color(c)
	l.light_energy=e
	l.omni_range=r
	add_child(l)
func critter(kind:String) -> Critter:
	var c:Critter=Critter.new()
	add_child(c)
	c.setup(kind)
	c.visible=false
	return c

func build(land:Variant) -> void:
	for step in build_steps(land): step.call()

# The same build as small steps, so Frontier can prepare the room over several frames while
# the ant walks up to its gate instead of freezing on the frame she goes through.
func build_steps(land:Variant) -> Array[Callable]:
	if built: return []
	built=true
	v=land
	return [_build_shell,build_rug,build_table,build_spoon,build_beetle,build_wall,build_fridge,build_field,build_hive,build_vacuum,build_light,_build_walkers.bind(0,3),_build_walkers.bind(3,6),_build_cast]

func _build_shell() -> void:
	flat(Vector2(64,46),Vector3(0,-0.03,0),sm(FLOOR_SH))
	wall(Vector2(64,9),Vector3(0,4.5,-16.8),0.0)
	for side in [-1.0,1.0]:
		for zc in [-10.1,10.1]:
			wall(Vector2(13.4,9),Vector3(24.6*side,4.5,zc),PI*0.5*side)
		box(self,Vector3(24.45*side,0.7,0),Vector3(0.3,1.4,33.2),'8a5a34')
	box(self,Vector3(0,0.7,-16.55),Vector3(49.2,1.4,0.3),'8a5a34')

func _build_walkers(from:int,to:int) -> void:
	for i in range(from,to): walkers.append(critter('worker' if i<3 else 'red'))

func _build_cast() -> void:
	for i in 2:
		guards.append(critter('guard'))
		survivors.append(critter('worker' if i==0 else 'nurse'))
	for i in 6: shadow_pool.append(orb(self,Vector3(0,1.4,-16.35),Vector3(0.7,0.9,0.12),'160d08'))

func build_rug() -> void:
	rug_mat=sm(RUG_SH)
	flat(Vector2(27,8.4),Vector3(-5.5,0.003,9.2),rug_mat,Vector2i(48,10))
	var fold_mat:=sm(RUG_SH)
	fold_mat.set_shader_parameter('rug',false)
	for f in H.FOLDS:
		var mi:=cyl(self,Vector3(f.x,0.12,f.y),0.5,3.6,'8a2a30')
		mi.rotation_degrees=Vector3(0,0,90)
		mi.material_override=fold_mat
		orb(self,Vector3(f.x,0.12,f.y-0.55),Vector3(3.5,0.45,0.9),'6a1c22').material_override=fold_mat
	crumbs=Node3D.new()
	add_child(crumbs)
	for i in 11:
		var a:=i*2.4
		orb(crumbs,Vector3(cos(a)*0.55*(i%3+1)*0.5,0.14+0.06*(i%2),sin(a)*0.45*(i%3+1)*0.5),Vector3(0.5,0.34,0.42)*(0.7+0.12*(i%4)),'e8c98a' if i%2==0 else 'c99a5a')

func build_table() -> void:
	for l in H.LEGS:
		cyl(self,Vector3(l.x,2.6,l.y),0.55,5.2,'7a4a26')
		cyl(self,Vector3(l.x,0.15,l.y),0.85,0.3,'4e2f19')
		cyl(self,Vector3(l.x,1.0,l.y),0.68,0.28,'93602f')
		cyl(self,Vector3(l.x,5.1,l.y),0.62,0.3,'5b3820')
	for pair in [[0,1],[0,2],[1,3],[2,3]]:
		var p:Vector2=H.LEGS[pair[0]]
		var q:Vector2=H.LEGS[pair[1]]
		rod(self,Vector3(p.x,1.5,p.y),Vector3(q.x,1.5,q.y),0.2,'6a4023')
	box(self,Vector3(-11.9,4.0,3.1),Vector3(2.2,2.4,0.08),'d9d4c4')
	var pts:Array[Vector3]=[Vector3(-11.6,3.7,3.2),Vector3(-11.2,1.8,3.8),Vector3(H.KNOT.x,0.05,H.KNOT.y),Vector3(-11.0,0.05,6.3),Vector3(-11.0,0.05,8.4)]
	for i in 4: rod(self,pts[i],pts[i+1],0.045,'f4f1e6')
	knot=orb(self,Vector3(H.KNOT.x,0.16,H.KNOT.y),Vector3(0.4,0.3,0.4),'f4f1e6')
	spare=orb(self,Vector3(-9.6,0.15,7.3),Vector3(0.7,0.3,0.7),'f4f1e6')
	orb(self,Vector3(-18.0,0.35,-3.5),Vector3(1.4,0.7,1.4),'6fae4a')
	cyl(self,Vector3(-19.0,0.12,-8.0),1.0,0.24,'c8a43c')

func build_spoon() -> void:
	var c:=Vector3(2.4,0.0,-3.2)
	var metal:=gloss('c7ccd2',0.2,0.9)
	var bowl:=orb(self,c+Vector3(0,0.1,0),Vector3(5.6,0.34,4.7),'c7ccd2')
	bowl.material_override=metal
	var hd:=rod(self,c+Vector3(0.4,0.16,-1.8),Vector3(5.6,0.16,-10.8),0.3,'c7ccd2')
	hd.material_override=metal
	honey_mat=sm(HONEY_SH)
	honey_blob=orb(self,c+Vector3(0.0,0.32,0.0),Vector3(3.0,0.9,3.0),'d98a1a')
	honey_blob.material_override=honey_mat
	for i in 3: orb(honey_blob,Vector3(cos(i*2.2)*0.55,-0.2,sin(i*2.2)*0.55),Vector3(0.22,0.4,0.22),'e89a1f').material_override=honey_mat
	for i in 2:
		layers.append(orb(self,c+Vector3(1.0+i*0.2,0.38,0.5-i*1.2),Vector3(1.7,0.18,1.3),'dcb877'))
		layers[i].visible=false

func build_beetle() -> void:
	beetle=Node3D.new()
	add_child(beetle)
	var shell:=orb(beetle,Vector3(0,0.55,0.1),Vector3(1.9,1.0,2.7),'0a5a42')
	shell.material_override=sm(SHELL_SH)
	box(beetle,Vector3(0,1.04,0.1),Vector3(0.05,0.03,2.3),'05140f')
	orb(beetle,Vector3(0,0.62,-1.15),Vector3(1.3,0.62,0.9),'123b33')
	orb(beetle,Vector3(0,0.5,-1.75),Vector3(0.8,0.5,0.6),'0d2b25')
	orb(beetle,Vector3(0,0.56,-2.3),Vector3(0.95,0.1,0.75),'c9a24a').material_override=gloss('d4b04e',0.25,0.8)
	rod(beetle,Vector3(0,0.55,-2.0),Vector3(0,0.55,-2.25),0.07,'8d7430')
	for sx in [-1.0,1.0]:
		orb(beetle,Vector3(0.3*sx,0.65,-2.0),Vector3(0.2,0.2,0.2),'fff1b0',1.2)
		rod(beetle,Vector3(0.25*sx,0.7,-2.0),Vector3(0.7*sx,1.0,-2.8),0.035,'123b33')
		orb(beetle,Vector3(0.72*sx,1.02,-2.85),Vector3(0.18,0.18,0.3),'123b33')
		for i in 3:
			var pv:=Node3D.new()
			pv.position=Vector3(0.7*sx,0.45,-0.7+i*0.8)
			beetle.add_child(pv)
			rod(pv,Vector3.ZERO,Vector3(0.7*sx,0.25,0.25*(i-1)),0.06,'0d2b25')
			rod(pv,Vector3(0.7*sx,0.25,0.25*(i-1)),Vector3(1.05*sx,-0.42,0.35*(i-1)),0.045,'0d2b25')
			bleg.append(pv)

func build_wall() -> void:
	var slit:=gloss('ffb25a',0.4,0.0)
	slit.emission_enabled=true
	slit.emission=Color('ff9d3d')
	slit.emission_energy_multiplier=1.6
	for x in [-9.0,-6.0,-3.0]:
		box(self,Vector3(x,1.4,-16.5),Vector3(1.3,2.2,0.05),'ffb25a').material_override=slit
		box(self,Vector3(x,2.6,-16.45),Vector3(1.5,0.12,0.1),'3a2412')
	for d in [H.H_IN,H.H_OUT]:
		orb(self,Vector3(d.x,0.8,-16.4),Vector3(1.6,1.7,0.25),'0b0705')
		orb(self,Vector3(d.x,0.8,-16.3),Vector3(1.9,1.95,0.1),'7b5a3a')
	for c in [H.CRACK_E,H.CRACK_W]: orb(self,Vector3(c.x,0.0,-15.8),Vector3(1.0,0.06,0.9),'0b0705')
	box(self,Vector3(H.SIDE.x,1.6,-16.5),Vector3(2.2,1.6,0.1),'151210')
	for i in 5: box(self,Vector3(H.SIDE.x,1.0+i*0.28,-16.42),Vector3(2.2,0.08,0.1),'8d8f94')
	paper=box(self,Vector3(H.PAPER.x,0.95,-16.1),Vector3(1.7,1.9,0.12),'f3efe0')
	paper.rotation_degrees.x=-10
	box(self,Vector3(H.PLUG.x,0.6,-16.5),Vector3(1.6,1.1,0.1),'0b0705')
	cork=cyl(self,Vector3(H.PLUG.x,0.55,-16.0),0.5,1.0,'c79a5a')
	cork.rotation_degrees.x=90
	lamp(Vector3(-6,2.2,-14),'ffb060',0.8,7.0)

func build_fridge() -> void:
	var fr:=Vector3(10,0,-12.5)
	box(self,fr+Vector3(0,3.8,0),Vector3(6,7.6,7),'ffffff').material_override=gloss('e9eef0',0.22,0.15)
	box(self,fr+Vector3(0,5.2,3.52),Vector3(5.9,0.08,0.06),'2c3237')
	box(self,fr+Vector3(-2.4,6.3,3.65),Vector3(0.2,1.8,0.2),'b8bec4').material_override=gloss('c9cfd5',0.15,1.0)
	box(self,fr+Vector3(-2.4,3.3,3.65),Vector3(0.2,2.6,0.2),'b8bec4').material_override=gloss('c9cfd5',0.15,1.0)
	orb(self,fr+Vector3(1.6,6.8,3.55),Vector3(0.2,0.2,0.1),'6fd6ff',1.6)
	for i in 3: cyl(self,fr+Vector3(0.5+i*0.8,4.2+i*0.3,3.55),0.28,0.1,['e8504a','4aa8e8','f1c232'][i]).rotation_degrees.x=90
	for i in 12: box(self,fr+Vector3(3.02,0.6+i*0.55,0),Vector3(0.06,0.14,5.6),'1b1b1e')
	box(self,fr+Vector3(3.03,3.6,0),Vector3(0.04,6.6,5.9),'3b2a22')

func build_field() -> void:
	var sugar:=sm(SUGAR_SH)
	flat(Vector2(9.4,9.5),Vector3(18.1,0.02,-10.85),sugar)
	for i in 6:
		var a:=i*1.07
		orb(self,Vector3(15.2+(i%3)*3.0,0.0,-7.4-floorf(i/3.0)*7.0+sin(a)),Vector3(2.2+0.4*(i%2),0.8,1.8),'f5f8ff').material_override=sugar
	var rng:=RandomNumberGenerator.new()
	rng.seed=2802
	var xf:Array[Transform3D]=[]
	var cols:Array[Color]=[]
	for i in 110:
		var q:=Vector2(rng.randf_range(14.0,22.6),rng.randf_range(-15.3,-6.5))
		if q.distance_to(H.FAN)<3.4 or H.SLAB.grow(0.4).has_point(q): continue
		var sz:=rng.randf_range(0.1,0.42)
		xf.append(Transform3D(Basis.from_euler(Vector3(rng.randf()*1.5,rng.randf()*TAU,rng.randf()*1.5))*Basis.from_scale(Vector3(sz,sz*1.6,sz)),Vector3(q.x,sz*0.5,q.y)))
		cols.append(Color(0.82,0.93,1.0,0.9).lerp(Color.WHITE,rng.randf()))
	v.batch(self,box_mesh,xf,cols,Color('9fd8ff'),0.35)
	var base:=cyl(self,Vector3(H.FAN.x,0.28,H.FAN.y),3.0,0.56,'343842')
	cyl(self,Vector3(H.FAN.x,0.6,H.FAN.y),0.9,1.2,'20232a')
	blades=Node3D.new()
	blades.position=Vector3(H.FAN.x,1.15,H.FAN.y)
	add_child(blades)
	for i in 5:
		var arm:=Node3D.new()
		arm.rotation.y=i*TAU/5.0
		blades.add_child(arm)
		var b:=box(arm,Vector3(1.75,0,0),Vector3(1.7,0.07,0.78),'cfd6dd')
		b.rotation_degrees.x=22
		b.material_override=gloss('cfd6dd',0.3,0.8)
	var ring:=MeshInstance3D.new()
	var tm:=TorusMesh.new()
	tm.inner_radius=2.7
	tm.outer_radius=3.0
	ring.mesh=tm
	ring.material_override=gloss('4a4f5a',0.4,0.7)
	ring.position=Vector3(H.FAN.x,1.1,H.FAN.y)
	add_child(ring)
	for i in 8: rod(self,Vector3(H.FAN.x,1.2,H.FAN.y),Vector3(H.FAN.x+cos(i*PI/4)*2.9,1.15,H.FAN.y+sin(i*PI/4)*2.9),0.04,'6e7480')
	wind_mat=sm(WIND_SH)
	wind=MeshInstance3D.new()
	var qm:=QuadMesh.new()
	qm.size=Vector2(9,6)
	wind.mesh=qm
	wind.material_override=wind_mat
	wind.position=Vector3(H.FAN.x-6.8,1.1,H.FAN.y)
	wind.rotation_degrees.x=-90
	add_child(wind)
	box(self,Vector3(17.8,1.1,-13.85),Vector3(6.4,2.2,0.7),'f2b3bd')
	for i in 14: orb(self,Vector3(14.9+i*0.45,1.0+0.5*sin(i*2.1),-13.48),Vector3(0.16,0.16,0.06),'d68d9a')
	flap=Node3D.new()
	flap.position=Vector3(18.0,0.0,-14.95)
	add_child(flap)
	box(flap,Vector3(-0.6,0.5,0),Vector3(1.2,0.3,1.5),'f2b3bd')
	wedge_prop=orb(self,Vector3(H.WEDGE.x+0.6,0.3,H.WEDGE.y),Vector3(0.9,0.6,0.8),'e8c98a')
	rod(self,Vector3(H.FLAG.x,0,H.FLAG.y),Vector3(H.FLAG.x,2.3,H.FLAG.y),0.05,'bfc4c9')
	flag_cloth=box(self,Vector3(H.FLAG.x-0.4,2.0,H.FLAG.y),Vector3(0.8,0.5,0.05),'35e0c8',1.4)
	trail=Node3D.new()
	add_child(trail)
	var line:Array[Vector2]=[Vector2(20.2,-5.6),Vector2(20.5,-4.6),Vector2(20.9,-3.6),Vector2(21.0,-3.2)]
	for i in line.size(): orb(trail,Vector3(line[i].x+(i%2)*0.35,0.05,line[i].y),Vector3(0.3,0.06,0.55),'66ffe0',1.4)
	for i in H.PRINTS.size():
		var q:Vector2=H.PRINTS[i]
		orb(self,Vector3(q.x,0.05,q.y),Vector3(0.28,0.05,0.5),'6b5a4a')
		orb(self,Vector3(q.x+0.45,0.05,q.y-0.2),Vector3(0.28,0.05,0.5),'6b5a4a')
	lamp(Vector3(17,3.2,-9),'a8d8ff',0.9,10.0)

func build_hive() -> void:
	var c:=H.HIVE
	orb(self,Vector3(c.x,0.6,c.y),Vector3(2.6,2.0,2.4),'a8876a')
	orb(self,Vector3(c.x-0.9,0.45,c.y+0.9),Vector3(0.9,0.8,0.5),'1a1008')
	orb(self,Vector3(c.x-0.9,0.45,c.y+0.95),Vector3(1.15,1.0,0.3),'ffb25a',0.6)
	for i in 4: orb(self,Vector3(c.x+cos(i*1.7)*1.6,0.1,c.y+sin(i*1.7)*1.2),Vector3(0.35,0.2,0.3),'7d6a58')

func build_vacuum() -> void:
	vac=Node3D.new()
	add_child(vac)
	var body:=orb(vac,Vector3(0,1.15,0.4),Vector3(2.9,1.7,3.7),'c2403a')
	body.material_override=gloss('c2403a',0.18,0.25)
	orb(vac,Vector3(0,1.85,0.6),Vector3(1.9,0.9,2.2),'f2e8d0').material_override=gloss('eee4d0',0.25,0.1)
	orb(vac,Vector3(0,1.3,-1.25),Vector3(2.1,1.0,1.1),'2b2b30')
	roller=Node3D.new()
	roller.position=Vector3(0,0.42,-2.25)
	vac.add_child(roller)
	var rl:=cyl(roller,Vector3.ZERO,0.42,3.3,'222222')
	rl.rotation_degrees.z=90
	rl.material_override=sm(ROLLER_SH)
	box(vac,Vector3(0,0.25,-2.25),Vector3(3.5,0.5,0.9),'2b2b30').scale.y=0.5
	for sx in [-1.0,1.0]:
		var w:=cyl(vac,Vector3(1.55*sx,0.5,1.3),0.55,0.35,'1c1c20')
		w.rotation_degrees.z=90
		orb(vac,Vector3(0.9*sx,1.4,-2.1),Vector3(0.38,0.3,0.14),'fff6c8',2.0)
	rod(vac,Vector3(0,2.3,1.3),Vector3(0.0,3.5,2.6),0.22,'2b2b30')
	rod(vac,Vector3(0,3.5,2.6),Vector3(0,0.3,3.8),0.22,'2b2b30')
	suck_mat=sm(SUCK_SH)
	suck=MeshInstance3D.new()
	var cm:=CylinderMesh.new()
	cm.top_radius=0.3
	cm.bottom_radius=3.4
	cm.height=6.0
	cm.radial_segments=12
	suck.mesh=cm
	suck.material_override=suck_mat
	suck.position=Vector3(0,1.0,-5.2)
	suck.rotation_degrees.x=-90
	suck.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vac.add_child(suck)
	for dock in [H.DOCK_W,H.DOCK_E]:
		box(self,Vector3(dock.x,0.15,dock.y),Vector3(3.4,0.3,4.0),'3a3d46')
		orb(self,Vector3(dock.x,0.45,dock.y+1.7),Vector3(0.3,0.2,0.2),'5dff7a',1.8)

func build_light() -> void:
	mote_mat=sm(MOTE_SH)
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	var sp:=SphereMesh.new()
	sp.radius=0.05
	sp.height=0.1
	sp.radial_segments=4
	sp.rings=2
	mm.mesh=sp
	mm.instance_count=90
	var rng:=RandomNumberGenerator.new()
	rng.seed=77
	for i in 90: mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(rng.randf_range(-22,22),rng.randf_range(0.4,5.5),rng.randf_range(-15,15))))
	var mi:=MultiMeshInstance3D.new()
	mi.multimesh=mm
	mi.material_override=mote_mat
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin=60.0
	add_child(mi)
	var beam:=sm(BEAM_SH)
	for i in 3:
		var b:=MeshInstance3D.new()
		var bm:=BoxMesh.new()
		bm.size=Vector3(1.8,14,7)
		b.mesh=bm
		b.material_override=beam
		b.position=Vector3(-11+i*5.0,6.0,3.0)
		b.rotation_degrees=Vector3(0,0,24)
		b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(b)
	lamp(Vector3(2.4,2.4,-3.2),'ffb23a',1.1,7.0)

func face(n:Node3D,d:Vector2,seconds:float=0.15) -> void:
	if d.length_squared()>0.0001: n.rotation.y=Motion.approach_angle(n.rotation.y,atan2(-d.x,-d.y),_dt,seconds)

var _dt: float = 1.0 / 60.0
func sync(s:Variant,t:float,dt_in:float=1.0/60.0) -> void:
	_dt = dt_in
	visible=s.zone==2
	if not visible or not built: return
	var h:Dictionary=s.house
	var dt:float=clampf(t-last_t,0.0,0.1)
	last_t=t
	var ph:String=h.vph
	var vp:Vector2=h.vp
	rug_mat.set_shader_parameter('breath',0.5+0.5*sin(t*1.1)+(0.9 if ph=='warn' else 0.0))
	rug_mat.set_shader_parameter('strip_z',h.strip)
	vac.position=Vector3(vp.x,0,vp.y)
	face(vac,Vector2(h.vd,0.0),0.29)
	roller.rotation.x-=dt*(16.0 if ph=='sweep' else (6.0 if ph=='warn' else 0.0))
	vac.position.y=0.03*sin(t*30.0) if ph=='sweep' else 0.0
	var power:float=1.0 if ph=='sweep' else (0.4 if ph=='warn' else 0.0)
	suck_mat.set_shader_parameter('power',power)
	mote_mat.set_shader_parameter('sink',Vector3(vp.x,1.0,vp.y))
	mote_mat.set_shader_parameter('power',power*0.7)
	crumbs.position=Vector3(H.crumb_at(h).x,0,H.crumb_at(h).y)
	knot.visible=h.tied
	spare.visible=h.spare
	var jam:bool=ph=='jam'
	if jam: vac.rotation.z=sin(t*40.0)*0.015
	else: vac.rotation.z=0.0
	var loose:bool=h.honey=='free'
	honey_blob.scale=honey_blob.scale.lerp(Vector3(2.4,0.18,2.4) if loose else Vector3(3.0,0.9,3.0),minf(1.0,dt*2.0))
	honey_mat.set_shader_parameter('hard',1.0 if h.hard else 0.0)
	var pulse:float=maxf(0.0,sin(t*3.6)) if not loose else 0.0
	honey_mat.set_shader_parameter('pulse',pulse)
	for i in layers.size(): layers[i].visible=h.floor>i and not loose
	var bp:Vector2=h.bp
	var walking:bool=h.bph=='walk'
	beetle.position=Vector3(bp.x,0.1 if h.bph=='stuck' else 0.0,bp.y)
	if walking: face(beetle,bp.direction_to(H.HIDE),0.16)
	elif h.bph=='hide': face(beetle,Vector2(0,1),0.35)
	for i in bleg.size():
		var ph2:float=t*(9.0 if walking else 14.0)+(0.0 if (i%2==0)!=((i>>1)%2==0) else PI)
		var amp:float=0.45 if walking else (0.32 if h.bph=='stuck' else 0.0)
		bleg[i].rotation.y=sin(ph2)*amp
	beetle.scale=Vector3.ONE*1.0
	cork.position=cork.position.lerp(Vector3(H.PLUG.x-2.1,0.5,H.PLUG.y+0.9) if h.plug=='out' else Vector3(H.PLUG.x,0.55,-16.0),minf(1.0,dt*3.0))
	var cov:bool=h.cover>0.0
	paper.position=paper.position.lerp(Vector3(H.SIDE.x,1.4,-16.2) if cov else Vector3(H.PAPER.x,0.95,-16.1),minf(1.0,dt*3.0))
	paper.rotation_degrees.x=lerpf(paper.rotation_degrees.x,0.0 if cov else -10.0,minf(1.0,dt*3.0))
	var up:bool=h.wedge
	flap.rotation_degrees.z=lerpf(flap.rotation_degrees.z,50.0 if up else 0.0,minf(1.0,dt*2.0))
	wedge_prop.visible=up
	flag_cloth.visible=h.flag
	trail.visible=s.known.has('h_white')
	fan_rate=lerpf(fan_rate,12.0 if h.fan=='on' else 0.0,minf(1.0,dt*(1.6 if h.fan=='on' else 0.7)))
	blades.rotation.y+=dt*fan_rate
	var wpow:float=clampf(fan_rate/12.0,0.0,1.0)
	wind_mat.set_shader_parameter('power',wpow)
	wind.visible=wpow>0.05
	var used:Dictionary={}
	for w in H.convoy(h):
		var c:Critter=walkers[w.id]
		used[w.id]=true
		c.visible=true
		c.position=Vector3(w.at.x,0,w.at.y)
		face(c,w.dir,0.07)
		c.pose(t,0.9,true,0.0)
	for i in 6:
		if not used.has(i): walkers[i].visible=false
	var sh:Array=H.shadows(h)
	for i in shadow_pool.size():
		var o:MeshInstance3D=shadow_pool[i]
		o.visible=false
		if i<sh.size():
			for sx in [-9.0,-6.0,-3.0]:
				if absf(sh[i].x-sx)<0.62:
					o.visible=true
					o.position=Vector3(sh[i].x,1.25+0.45*sh[i].g,-16.38)
	for i in 2:
		var g:Critter=guards[i]
		g.visible=h.a7=='dispute'
		if g.visible:
			var q:Vector2=H.guard(h,i)
			var nxt:Vector2=H.guard({'t':float(h.t)+0.2},i)
			g.position=Vector3(q.x,0,q.y)
			face(g,nxt-q,0.07)
			g.pose(t,1.6,false,0.5)
		var sv:Critter=survivors[i]
		sv.visible=true
		var a:float=t*0.5+i*PI
		sv.position=Vector3(H.HIVE.x-1.7+cos(a)*0.5,0,H.HIVE.y+1.5+sin(a)*0.4)
		face(sv,Vector2(-sin(a),cos(a)),0.16)
		sv.pose(t,0.35,false,0.0)
