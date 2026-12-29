extends Node3D
const Motion=preload('res://src/Motion.gd')
# LakeView v0.3: lagoon graphics. API: build(); sync(t,boat,frog,aim,phase,stage,bridge,fruit,rain); respond(t,hero,speed,e); quiet()
const WaterWake=preload('res://src/WaterWake.gd')
const ZONES:Array[Vector3]=[Vector3(39.8,0,6.7),Vector3(69,0,3.4),Vector3(54,-15,3.6),Vector3(42,12,3.4),Vector3(54,0,2.8)] # x,z,radius
const STATIC_SH:="""shader_type spatial;
render_mode cull_disabled;
varying float gl;varying vec3 loc;
void vertex(){vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;loc=w;float k=UV.x*.3;VERTEX.x+=sin(TIME*1.3+w.x*.7+w.z*.4)*k;VERTEX.z+=cos(TIME*1.1+w.z*.6-w.x*.3)*k*.8;gl=UV.y;}
void fragment(){float dist=length(VERTEX);
if(loc.y>.36 && dist<3.6 && distance(SCREEN_UV,vec2(.5,.53))<.45*(1.-smoothstep(2.3,3.6,dist)))discard;
vec3 c=pow(COLOR.rgb,vec3(2.1))*vec3(.84,.87,.92);
float grain=fract(sin(dot(floor(loc.xz*48.),vec2(15.1,11.7)))*439.1);
float patch=.84+.09*sin(loc.x*3.+cos(loc.z*2.))+.08*cos(loc.z*8.+loc.x*5.1);
if(loc.y<.26){c*=patch+grain*.2;}
ALBEDO=c;ROUGHNESS=.67;float f=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);EMISSION=c*(.05+gl*.36)+c*f*.13;}"""
const SPARK_SH:="""shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled;
uniform float mode=0.;varying vec4 col;
void vertex(){float s=COLOR.a*40.;vec3 c=VERTEX;
if(mode<.5)c+=vec3(sin(TIME*.4+s)*1.2,sin(TIME*.7+s*1.7)*.5,cos(TIME*.5+s*1.3)*1.2);else c.y=mod(c.y-TIME*14.-s*3.,9.);
vec4 vp=MODELVIEW_MATRIX*vec4(c,1.);vp.xy+=mode<.5?UV*.16:UV*vec2(.02,.5);POSITION=PROJECTION_MATRIX*vp;
col=vec4(COLOR.rgb,mode<.5?pow(.5+.5*sin(TIME*(1.5+fract(s)*2.)+s),3.):.3);}
void fragment(){float m=mode<.5?(1.-smoothstep(0.,1.,length(UV))):(1.-abs(UV.x))*(1.-abs(UV.y)*.4);ALBEDO=col.rgb*col.a*m*1.4;ALPHA=clamp(m*col.a,0.,1.);}"""

class B:
	var P:=PackedVector3Array()
	var Nn:=PackedVector3Array()
	var C:=PackedColorArray()
	var U:=PackedVector2Array()
	var I:=PackedInt32Array()
	func v(p:Vector3,n:Vector3,c:Color,u:Vector2) -> int:
		P.append(p);Nn.append(n);C.append(c);U.append(u);return P.size()-1
	func q(a:int,b:int,c:int,d:int) -> void: I.append_array([a,b,c,a,c,d])
	func blob(o:Vector3,r:Vector3,c0:Color,c1:Color,u:Vector2=Vector2.ZERO,s:int=8) -> void:
		s+=s%2
		var b:=P.size()
		for i in range(s/2+1):
			var th:=PI*i/(s/2.0)
			for j in range(s+1):
				var ph:=TAU*j/s
				var d:=Vector3(sin(th)*cos(ph),cos(th),sin(th)*sin(ph))
				v(o+d*r,(d/r).normalized(),c0.lerp(c1,d.y*.5+.5),u)
		for i in range(s/2):
			for j in range(s):
				var a:=b+i*(s+1)+j
				q(a,a+1,a+s+2,a+s+1)
	func tube(a:Vector3,b:Vector3,r0:float,r1:float,c0:Color,c1:Color,u0:Vector2=Vector2.ZERO,u1:Vector2=Vector2.ZERO,ex:float=1.0,ey:float=1.0,s:int=6) -> void:
		var d:=(b-a).normalized()
		var sd:=Vector3.UP.cross(d)
		if sd.length()<.01: sd=Vector3.RIGHT
		sd=sd.normalized()
		var up:=d.cross(sd)
		var base:=P.size()
		for k in 2:
			for j in range(s+1):
				var ph:=TAU*j/s
				var n:=(sd*cos(ph)/ex+up*sin(ph)/ey).normalized()
				var dir:=sd*cos(ph)*ex+up*sin(ph)*ey
				if k==0: v(a+dir*r0,n,c0,u0)
				else: v(b+dir*r1,n,c1,u1)
		for j in s: q(base+j,base+j+1,base+s+2+j,base+s+1+j)
	func strip(o:Vector3,yaw:float,pit:float,bend:float,ln:float,wd:float,c0:Color,c1:Color,u0:Vector2,u1:Vector2,sg:int=3,mode:int=0,cup:float=0.0) -> void:
		var side:=Vector3(cos(yaw),0,-sin(yaw))
		var p:=o
		var b0:=P.size()
		for i in range(sg+1):
			var s:=float(i)/sg
			var pp:=pit+bend*s
			var dir:=Vector3(sin(yaw)*cos(pp),sin(pp),cos(yaw)*cos(pp))
			var w:=wd*(1.0-s*.95) if mode==0 else wd*sin(PI*clampf(s*.92+.04,0,1))
			if i>0: p+=dir*ln/sg
			var n:=side.cross(dir).normalized()
			var cl:=c0.lerp(c1,s)
			var uu:=u0.lerp(u1,s)
			v(p-side*w+Vector3(0,cup*w,0),n,cl,uu)
			v(p+side*w+Vector3(0,cup*w,0),n,cl,uu)
		for i in sg:
			var a:=b0+i*2
			q(a,a+1,a+3,a+2)
	func fan(o:Vector3,r:float,c0:Color,c1:Color,u:Vector2=Vector2.ZERO,notch:float=0.0,nw:float=0.0,n:int=14,lift:float=0.0) -> void:
		var b:=v(o,Vector3.UP,c0,u)
		for j in range(n+1):
			var a:=TAU*j/n
			v(o+Vector3(cos(a)*r,lift,sin(a)*r),Vector3.UP,c1,u)
		for j in n:
			if nw>0 and absf(angle_difference(TAU*(j+.5)/n,notch))<nw: continue
			I.append_array([b,b+j+1,b+j+2])
	func ring(o:Vector3,r0:float,r1:float,y0:float,y1:float,c0:Color,c1:Color,n:int=48) -> void:
		var b:=P.size()
		for k in 2:
			for j in range(n+1):
				var a:=TAU*j/n
				var rr:=r0 if k==0 else r1
				v(Vector3(o.x+cos(a)*rr,y0 if k==0 else y1,o.z+sin(a)*rr),Vector3.UP,c0 if k==0 else c1,Vector2.ZERO)
		for j in n: q(b+j,b+j+1,b+n+2+j,b+n+1+j)
	func mesh() -> ArrayMesh:
		var m:=ArrayMesh.new()
		var a:=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=P;a[Mesh.ARRAY_NORMAL]=Nn;a[Mesh.ARRAY_COLOR]=C;a[Mesh.ARRAY_TEX_UV]=U;a[Mesh.ARRAY_INDEX]=I
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		return m

var rng:=RandomNumberGenerator.new()
var smat:ShaderMaterial
var wmat:ShaderMaterial
var branch:MeshInstance3D
var ferry:MeshInstance3D
var water:MeshInstance3D
var foliage:MeshInstance3D
var fr:Node3D
var body:Node3D
var lids:Array[MeshInstance3D]=[]
var throat:MeshInstance3D
var tongue:MeshInstance3D
var tip:MeshInstance3D
var ring_m:MeshInstance3D
var disc_m:MeshInstance3D
var ring_mat:StandardMaterial3D
var pearl:Node3D
var halo:MeshInstance3D
var rainm:MeshInstance3D
var wk:=WaterWake.new()
var rain_k:=0.0
var rain_t:=-1.0
var struck:=false

func R(a:float,b:float) -> float: return rng.randf_range(a,b)
func CL(a:String,b:String) -> Color: return Color(a).lerp(Color(b),rng.randf())
func ok(x:float,z:float) -> bool:
	for q in ZONES:
		if Vector2(x-q.x,z-q.y).length()<q.z: return false
	if Vector2(x,z).distance_to(Vector2(41,-5))<4.3: return false
	if x>51.8 and x<56.2 and z<-2.0 and z>-16.5: return false
	if absf(z)<2.7 and x>55.0 and x<70.5: return false
	return true
func mi(par:Node,m:Mesh,mat:Material,p:Vector3=Vector3.ZERO,shadow:bool=false) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=m;n.material_override=mat;n.position=p
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	par.add_child(n)
	return n
func sm(sh:String,pr:Dictionary={}) -> ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code=sh
	for k in pr: m.set_shader_parameter(k,pr[k])
	return m
func std(c:Color,glow:float=0.0) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=c;m.roughness=.4
	if glow>0:
		m.emission_enabled=true;m.emission=c;m.emission_energy_multiplier=glow*0.24
	return m
func tuft(s:B,x:float,z:float,h:float,n:int,y:float=0.0) -> void:
	for i in n:
		var c0:=CL('24581f','3d8a2f');var c1:=CL('7fc43f','b6dc5a')
		s.strip(Vector3(x+R(-.4,.4),y,z+R(-.4,.4)),R(0,TAU),R(1.0,1.45),R(-.9,-.3),h*R(.7,1.25),R(.07,.13),c0,c1,Vector2.ZERO,Vector2(1,.05),3,0)
func cattail(s:B,x:float,z:float,h:float) -> void:
	var a:=Vector3(x,0,z);var yaw:=R(0,TAU);var lean:=Vector3(sin(yaw),0,cos(yaw))*R(.1,.6)
	var mid:=a+Vector3(0,h*.5,0)+lean*.4;var top:=a+Vector3(0,h,0)+lean
	var g:=CL('3d7a2a','5aa03a')
	s.tube(a,mid,.07,.05,g.darkened(.2),g,Vector2.ZERO,Vector2(.5,0),1,1,5)
	s.tube(mid,top,.05,.04,g,g.lightened(.1),Vector2(.5,0),Vector2.ONE,1,1,5)
	s.tube(top-Vector3(0,1.1,0)-lean*.1,top-Vector3(0,.1,0),.17,.15,Color('4a2a18'),Color('7a4a28'),Vector2(1,0),Vector2(1,.05),1,1,6)
	s.tube(top-Vector3(0,.1,0),top+Vector3(0,.5,0),.03,.01,Color('b8a060'),Color('e0d090'),Vector2.ONE,Vector2.ONE,1,1,4)
	for i in 3: s.strip(a,yaw+i*2.1,1.3,R(-.9,-.5),h*R(.6,.95),.1,Color('2c6a24'),Color('7fc43f'),Vector2.ZERO,Vector2(1,0),3,0)
func lily(s:B,x:float,z:float,r:float,flower:bool) -> void:
	var y:=.078
	s.fan(Vector3(x,y,z),r,CL('2c7a3f','3f9a4e'),CL('58b060','7acb6a'),Vector2.ZERO,R(0,TAU),.22,14,.07)
	for i in 5: s.tube(Vector3(x,y+.01,z),Vector3(x+cos(i*1.26)*r*.92,y+.07,z+sin(i*1.26)*r*.92),.02,.012,Color('9be07a'),Color('9be07a'),Vector2.ZERO,Vector2.ZERO,1,1,3)
	if flower:
		var pc:=CL('ffe6f0','ffb0d0')
		for i in 10: s.strip(Vector3(x,y+.04,z),i*TAU/10.0,R(.5,.9),.9,.8,.2,Color('fff4f8'),pc,Vector2(.03,.3),Vector2(.03,.5),3,1,.1)
		s.blob(Vector3(x,y+.18,z),Vector3(.16,.12,.16),Color('ffb020'),Color('ffe060'),Vector2(0,1.2),6)
func rock(s:B,x:float,z:float,r:float) -> void:
	var c:=CL('6a6458','948a76')
	s.blob(Vector3(x,r*.25,z),Vector3(r,r*.7,r*R(.7,1.1)),c.darkened(.2),c,Vector2.ZERO,7)
	s.blob(Vector3(x,r*.62,z),Vector3(r*.7,r*.22,r*.6),Color('3f7a2f'),CL('6aa840','8ac850'),Vector2.ZERO,6)
func daisy(s:B,x:float,z:float,h:float,pal:Array) -> void:
	var c:Color=Color(pal[rng.randi()%pal.size()])
	var top:=Vector3(x+R(-.3,.3),h,z+R(-.3,.3))
	s.tube(Vector3(x,0,z),top,.05,.04,Color('2f6a24'),Color('4a9a34'),Vector2.ZERO,Vector2(.8,0),1,1,4)
	for i in 7: s.strip(top,i*TAU/7.0,R(.1,.4),.6,.55,.14,c.lightened(.35),c,Vector2(.5,.2),Vector2(.5,.35),2,1,.08)
	s.blob(top+Vector3(0,.08,0),Vector3(.14,.1,.14),Color('c07a10'),Color('ffd030'),Vector2(.5,.4),6)

func mkstatic() -> void:
	var s:=B.new()
	s.fan(Vector3(54,.02,0),14.3,Color('1d5f66'),Color('2f4a30'),Vector2.ZERO,0,0,48)
	s.ring(Vector3(54,0,0),13.8,16.8,.036,.03,Color('2e2015'),Color('6b5834'))
	s.ring(Vector3(54,0,0),4.5,5.9,.19,.035,Color('6fae42'),Color('c8b27a'),40)
	s.fan(Vector3(54,.19,0),4.5,Color('5a9a3a'),Color('86bd4e'),Vector2.ZERO,0,0,40)
	for i in 40:
		var a:=R(0,TAU);var rr:=R(.8,4.3);var x:=54+cos(a)*rr;var z:=sin(a)*rr
		s.blob(Vector3(x,.19,z),Vector3(R(.4,1),.06,R(.4,1)),CL('3f7a2f','5a9a3a'),CL('8cc050','b8dc60'),Vector2.ZERO,5)
		if rr>2.8 and ok(x,z): tuft(s,x,z,R(.5,.9),2,.19)
		if i%4==0 and rr>2.2 and ok(x,z): daisy(s,x,z,R(.7,1.2),['ffe14a','ffffff','ff9ac8']);s.blob(Vector3(x,.2,z+.3),Vector3(.12,.08,.1),Color('8a8478'),Color('c0b8a0'),Vector2.ZERO,5)
	for i in 16:
		var a:=TAU*i/16.0;if absf(angle_difference(a,-PI/2))<.35: continue
		s.blob(Vector3(54+cos(a)*4.8,.1,sin(a)*4.8),Vector3(R(.25,.5),.18,R(.25,.5)),Color('6a6458'),Color('a49a84'),Vector2.ZERO,6)
	for i in 8: s.blob(Vector3(54+cos(i*.785)*1.1,.2,sin(i*.785)*1.1),Vector3(.12,.05,.12),Color('fff0c0'),Color('ffffff'),Vector2(0,1.5),5)
	var lp:=[Vector3(54,-.12,-15.2),Vector3(54.1,-.12,-12),Vector3(53.9,-.12,-9),Vector3(54.1,-.12,-6),Vector3(54,-.12,-3.4)]
	for i in 4:
		var rw:=.98-.05*(i%2);var c:=CL('7a5638','94683e')
		s.tube(lp[i],lp[i+1],rw,rw,c.darkened(.15),c,Vector2.ZERO,Vector2.ZERO,1.0,.35,8)
	s.blob(Vector3(54,.0,-15.3),Vector3(1.4,.3,1.0),Color('5a3c24'),Color('8a6038'),Vector2.ZERO,8)
	for i in 10:
		var z:=R(-14.5,-4);var sd:=1.0 if i%2==0 else -1.0
		s.tube(Vector3(54+sd*.8,.05,z),Vector3(54+sd*R(1.5,2.4),-.35,z+R(-.8,.8)),.14,.05,Color('6a4a2c'),Color('4a3220'),Vector2.ZERO,Vector2.ZERO,1,1,5)
		s.blob(Vector3(54+R(-.7,.7),.21,z),Vector3(R(.25,.5),.035,R(.25,.5)),Color('3f7a2f'),Color('8cc050'),Vector2.ZERO,5)
	for i in 44:
		var a:=R(0,TAU);var rr:=R(13.5,15.6);var x:=54+cos(a)*rr;var z:=sin(a)*rr
		if not ok(x,z): continue
		if i%3==0: cattail(s,x,z,R(3.5,6.0))
		else: tuft(s,x,z,R(2.0,3.8),5)
	for i in 70:
		var x:=R(34,78);var z:=R(-30,30)
		var rr:=Vector2(x-54,z).length()
		if rr<14.6 or not ok(x,z): continue
		var e:=1.0 if (x>71 or absf(z)>22) else 0.0
		var h:=lerpf(1.2,3.0,clampf((rr-15)/25.0,0,1))+e*R(1.5,3.5)
		tuft(s,x,z,h,5)
		if i%3==0:
			for k in 3: s.strip(Vector3(x,0,z),R(0,TAU),R(.8,1.1),-.9,R(2.5,4),.35,Color('1f5a22'),Color('5fb040'),Vector2.ZERO,Vector2(1,0),4,1,.15)
	for i in 70:
		var x:=R(35,77);var z:=R(-29,29)
		if Vector2(x-54,z).length()>15.5 and ok(x,z): daisy(s,x,z,R(1.2,3.0),['ffe14a','ffffff','ff7ab0','b08aff','ff9a40','8ac8ff'])
	for i in 36:
		var a:=R(0,TAU);var rr:=R(14.8,36);var x:=54+cos(a)*rr;var z:=sin(a)*rr
		if x>34 and x<78 and absf(z)<30 and ok(x,z): rock(s,x,z,R(.3,.8) if rr<20 else R(1.0,3.0))
	for i in 34:
		var a:=R(0,TAU);var rr:=R(6.3,12.8);var x:=54+cos(a)*rr;var z:=sin(a)*rr
		if (absf(z)<2.3 and x<50) or (x>51.5 and x<56.5 and z<0) or (absf(z)<2.8 and x>55): continue
		lily(s,x,z,R(.7,1.5),i%3==0)
	var cb:=Vector3(57.6,3.5,-3.8)
	var st:=[Vector3(56.7,.19,-3.3),Vector3(56.5,1.2,-3.5),Vector3(57.0,2.4,-3.8),cb-Vector3(0,.2,0)]
	for i in 3: s.tube(st[i],st[i+1],.16-i*.02,.14-i*.02,Color('2f7a34'),Color('5aa040'),Vector2(i*.1,0),Vector2(i*.1+.1,0),1,1,6)
	var bl:=[[.12,.5,1.35,.95,3.0,10,.9],[.5,.8,1.0,.85,2.4,8,.8],[.95,.7,.75,.7,1.9,7,.7],[1.2,.4,.45,.6,1.2,6,.5]]
	for k in 4:
		var d:Array=bl[k]
		for i in int(d[5]): s.strip(cb,i*TAU/float(d[5])+k*.4,d[0],d[1]*(-1.0 if k==0 else 1.0)*.0+(.9 if k<3 else .6),d[4],d[3]*.55,Color('fff2f6'),CL('f0307a','ff5aa0'),Vector2(.03,.25),Vector2(.05,.9),4,1,.25)
	s.blob(cb+Vector3(0,.35,0),Vector3(.55,.2,.55),Color('b8a020'),Color('ffe44a'),Vector2(0,1.6),7)
	for i in 28:
		var a:=i*2.4;var rr:=R(.2,.65)
		s.tube(cb+Vector3(cos(a)*rr*.5,.3,sin(a)*rr*.5),cb+Vector3(cos(a)*rr,.95,sin(a)*rr),.025,.02,Color('ffd040'),Color('fff080'),Vector2(0,1),Vector2(0,2),1,1,3)
	for i in 2:
		var bp:=Vector3(55.6+i*2.2,.19,-1.6-i*.4)
		s.tube(bp,bp+Vector3(.3,1.6+i*.5,0),.07,.05,Color('3a8a38'),Color('5aa040'),Vector2.ZERO,Vector2(.3,0),1,1,5)
		for k in 6: s.strip(bp+Vector3(.3,1.6+i*.5,0),k*1.05,1.1,.5,.55,.17,Color('ffe0ea'),Color('ff4a90'),Vector2(.05,.2),Vector2(.05,.5),3,1,.2)
	for i in 260:
		var x:=R(33,92)
		var z:=R(-43,43)
		if x<79 and absf(z)<30: continue
		var h:=R(5.5,17.0)
		s.blob(Vector3(x,0,z),Vector3(R(2.5,5.0),h*.36,R(2.5,6.0)),Color('163339'),CL('356341','508139'),Vector2.ZERO,6)
		for k in 7:
			s.strip(Vector3(x,0,z),R(0,TAU),R(1.2,1.68),R(-.6,-.2),h*R(.75,1.4),R(.49,1.2),Color('143d39'),CL('579858','acbb51'),Vector2.ZERO,Vector2(1,.03),5,0)
		if i%3==0: cattail(s,x,z,h)
	for i in 230:
		var a:=R(0,TAU);var rr:=R(14.1,16.72);var x:=54+cos(a)*rr;var z:=sin(a)*rr
		var sc:=R(.06,.34)
		s.blob(Vector3(x,.037,z),Vector3(sc,sc*.43,sc*.72),Color('44342d'),CL('766242','ac8f64'),Vector2.ZERO,4)
		if i%8==0 and ok(x,z): tuft(s,x,z,R(.25,.9),4)
	smat=sm(STATIC_SH)
	foliage=mi(self,s.mesh(),smat)
	var b:=B.new()
	var bc:=CL('6a4a2c','86603a')
	for i in 6:
		var x0:=57.0+i*2.0;var tr:=.95-i*.02
		b.tube(Vector3(x0,-.21,.05*sin(i)),Vector3(x0+2.05,-.21,.05*sin(i+1)),tr,tr-.02,bc.darkened(.1*(i%2)),bc,Vector2.ZERO,Vector2.ZERO,1.05,.45,8)
		b.blob(Vector3(x0+1,.2,R(-.5,.5)),Vector3(R(.4,.9),.03,R(.15,.3)),Color('3f7a2f'),Color('8cc050'),Vector2.ZERO,5)
	for i in 8:
		var x:=R(57.5,68.5);var sd:=1.0 if i%2==0 else -1.0
		var p:=Vector3(x,-.1,sd*.95);var q2:=p+Vector3(R(.2,.8),R(.3,.9),sd*R(.8,1.4))
		b.tube(p,q2,.09,.04,Color('5a3c24'),Color('7a5230'),Vector2.ZERO,Vector2(.1,0),1,1,4)
		for k in 3: b.strip(q2,R(0,TAU),R(.2,.6),-.3,R(.8,1.3),.28,Color('2f7a2a'),Color('8ccc4a'),Vector2.ZERO,Vector2(.4,.05),3,1,.1)
	branch=mi(self,b.mesh(),smat)

func mkferry() -> void:
	var f:=B.new()
	f.fan(Vector3(0,0,0),1.6,Color('2c7a36'),Color('62b84a'),Vector2.ZERO,0,0,20,.14)
	for i in 9:
		var a:=TAU*i/9.0
		f.tube(Vector3(0,.012,0),Vector3(cos(a)*1.55,.14,sin(a)*1.55),.045,.02,Color('b8e07a'),Color('9ccc60'),Vector2.ZERO,Vector2(0,.1),1,1,3)
	f.blob(Vector3(0,.04,0),Vector3(.3,.06,.3),Color('d8f090'),Color('f0ffb0'),Vector2(0,.5),6)
	for j in 9:
		var theta:=TAU*j/9.0
		for k in 3:
			var r:=0.35+k*0.34
			var start:=Vector3(r*cos(theta),.025+r*.088,r*sin(theta))
			var end:=Vector3((r+.34)*cos(theta+.24),.026+(r+.34)*.088,(r+.34)*sin(theta+.24))
			f.tube(start,end,.018,.005,Color('83bf54'),Color('80b547'),Vector2.ZERO,Vector2.ZERO,1,1,4)
		if j%2==0:
			f.blob(Vector3(cos(theta)*1.27,.165,sin(theta)*1.27),Vector3(.073,.062,.073),Color('328f78'),Color('ddfff9'),Vector2(0,.6),8)
	ferry=mi(self,f.mesh(),smat)

func mkfrog() -> void:
	var f:=B.new()
	var G:=Color('134739');var G2:=Color('267a49');var Y:=Color('9fb368')
	f.blob(Vector3(0,1.05,-.2),Vector3(1.25,.95,1.6),Y,G,Vector2.ZERO,12)
	f.blob(Vector3(0,1.35,1.3),Vector3(1.05,.65,.95),Y.darkened(.1),G2,Vector2.ZERO,20)
	for sx in [-1.0,1.0]:
		f.blob(Vector3(sx*.6,1.95,1.5),Vector3(.4,.4,.4),Color('e8a820'),Color('ffe27a'),Vector2.ZERO,8)
		f.blob(Vector3(sx*.6,1.97,1.86),Vector3(.245,.274,.13),Color('000000'),Color('1a1a22'),Vector2.ZERO,6)
		f.blob(Vector3(sx*.6+.07,2.08,1.94),Vector3(.06,.06,.04),Color.WHITE,Color.WHITE,Vector2(0,.5),4)
		f.blob(Vector3(sx*.22,1.72,2.18),Vector3(.06,.04,.05),Color('1a3a1a'),Color('1a3a1a'),Vector2.ZERO,4)
		f.blob(Vector3(sx*.85,1.15,1.65),Vector3(.24,.12,.2),Color('ff8a98'),Color('ffb0b8'),Vector2.ZERO,5)
		f.tube(Vector3(sx*.9,1.0,.7),Vector3(sx*1.0,.2,1.1),.24,.18,G,G2,Vector2.ZERO,Vector2.ZERO,1,1,7)
		var hip:=Vector3(sx*1.2,.95,-1.0);var kn:=Vector3(sx*1.95,.6,.1);var an:=Vector3(sx*1.75,.22,-1.8)
		f.blob(hip.lerp(kn,.45),Vector3(.62,.62,.85),G,G2,Vector2.ZERO,8)
		f.tube(hip,kn,.5,.32,G,G2,Vector2.ZERO,Vector2.ZERO,1,1,7)
		f.tube(kn,an,.32,.2,G,G2,Vector2.ZERO,Vector2.ZERO,1,1,7)
		for ft in [[Vector3(sx*1.75,.12,-1.75),1.2],[Vector3(sx*1.0,.1,1.1),.55]]:
			for k in [-1,0,1]:
				var e:Vector3=ft[0]+Vector3(k*.3,0,ft[1]*(1.0 if ft[0].z>0 else .9)-(0 if ft[0].z>0 else .2))
				f.tube(ft[0],e,.11,.09,G2,G2.lightened(.15),Vector2.ZERO,Vector2.ZERO,1,.8,5)
				f.blob(e,Vector3(.12,.09,.12),G2.lightened(.15),Color('f0f080'),Vector2.ZERO,5)
	for i in 14:
		var x:=R(-.9,.9);var z:=R(-1.6,.9)
		var y:=1.05+.95*sqrt(maxf(0.0,1.0-pow(x/1.25,2)-pow((z+.2)/1.6,2)))-.05
		f.blob(Vector3(x,y,z),Vector3(R(.12,.26),.06,R(.12,.26)),Color('1f5a22') if i%3 else Color('d8e050'),Color('2f7a2a') if i%3 else Color('f8f080'),Vector2.ZERO,5)
	for k in 4: f.tube(Vector3(-.9+k*.45,1.18,2.22-pow(absf(k-2),2)*.115),Vector3(-.9+(k+1)*.45,1.18,2.22-pow(absf(k-1),2)*.115),.04,.04,Color('3a1f1a'),Color('3a1f1a'),Vector2.ZERO,Vector2.ZERO,1,1,3)
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color('c5c6b2');m.vertex_color_use_as_albedo=true;m.vertex_color_is_srgb=true;m.roughness=.61;m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.rim_enabled=true;m.rim=.12;m.emission_enabled=false;m.emission=Color('2f7a2a');m.emission_energy_multiplier=.12
	fr=Node3D.new();add_child(fr)
	body=Node3D.new();fr.add_child(body)
	mi(body,f.mesh(),m,Vector3.ZERO,true)
	var sph:=SphereMesh.new();sph.radius=.41;sph.height=.82;sph.radial_segments=10;sph.rings=5
	for sx in [-.6,.6]: lids.append(mi(body,sph,std(Color('55b840')),Vector3(sx,1.95,1.5)))
	throat=mi(body,sph,std(Color('f4efa0')),Vector3(0,.95,1.5))
	throat.scale=Vector3(1.3,1.0,1.4)
	var cy:=CylinderMesh.new();cy.top_radius=.12;cy.bottom_radius=.17;cy.height=1.0;cy.radial_segments=8;cy.rings=1
	var tm:=std(Color('ff5a78'),.5)
	tongue=mi(self,cy,tm);tip=mi(self,sph,tm);tip.scale=Vector3.ONE*.8
	ring_mat=StandardMaterial3D.new();ring_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;ring_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;ring_mat.albedo_color=Color(1,.3,.1,.8)
	var tr:=TorusMesh.new();tr.inner_radius=.9;tr.outer_radius=1.0;tr.rings=32;tr.ring_segments=6
	ring_m=mi(self,tr,ring_mat)
	var dm:=StandardMaterial3D.new();dm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;dm.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;dm.albedo_color=Color(1,.2,.1,.2)
	var dc:=CylinderMesh.new();dc.top_radius=.95;dc.bottom_radius=.95;dc.height=.01;dc.radial_segments=24;dc.rings=1
	disc_m=mi(self,dc,dm)
	disc_m.set_meta('m',dm)

func mkfx() -> void:
	pearl=Node3D.new();add_child(pearl);pearl.position=Vector3(54,.9,0)
	var sp:=SphereMesh.new();sp.radius=.42;sp.height=.84;sp.radial_segments=16;sp.rings=8
	var pm:=std(Color('ffd24a'),2.2);pm.metallic=.3;pm.roughness=.15
	mi(pearl,sp,pm)
	var gt:=GradientTexture2D.new();var gr:=Gradient.new()
	gr.colors=PackedColorArray([Color(1,.85,.3,.62),Color(1,.6,.1,0)]);gr.offsets=PackedFloat32Array([0.0,1.0])
	gt.gradient=gr;gt.fill=GradientTexture2D.FILL_RADIAL;gt.fill_from=Vector2(.5,.5);gt.fill_to=Vector2(.5,0.0);gt.width=64;gt.height=64
	var hm:=StandardMaterial3D.new();hm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;hm.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	hm.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;hm.blend_mode=BaseMaterial3D.BLEND_MODE_ADD;hm.albedo_texture=gt;hm.no_depth_test=false
	var qm:=QuadMesh.new();qm.size=Vector2(3.2,3.2)
	halo=mi(pearl,qm,hm)
	var ff:=B.new()
	for i in 90:
		var c:=Vector3(R(35,77),R(.5,4.2),R(-28,28))
		var col:=Color(.7,1,.25,R(0,1)) if i%3 else Color(1,.8,.35,R(0,1))
		for k in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]: ff.v(c,Vector3.UP,col,k)
		ff.q(i*4,i*4+1,i*4+2,i*4+3)
	var fm:=mi(self,ff.mesh(),sm(SPARK_SH,{'mode':0.0}))
	fm.extra_cull_margin=30
	var rb:=B.new()
	for i in 700:
		var c:=Vector3(R(40,76),R(0,9),R(-26,26))
		for k in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]: rb.v(c,Vector3.UP,Color(.75,.9,1,R(0,1)),k)
		rb.q(i*4,i*4+1,i*4+2,i*4+3)
	rainm=mi(self,rb.mesh(),sm(SPARK_SH,{'mode':1.0}))
	rainm.extra_cull_margin=30

func build() -> void:
	rng.seed=424242
	mkstatic();mkferry();mkfrog();mkfx()
	var pl:=PlaneMesh.new();pl.size=Vector2(29,29);pl.subdivide_width=12;pl.subdivide_depth=12
	wmat=sm(WaterWake.SHADER)
	water=mi(self,pl,wmat,Vector3(54,.065,0))
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func sync(t:float,boat:Vector2,frog:Vector2,aim:Vector2,phase:String,stage:float,bridge:bool,fruit:bool,rain:bool,dt_in:float=1.0/60.0) -> void:
	branch.visible=bridge;pearl.visible=fruit;rainm.visible=rain
	ferry.position=Vector3(boat.x,.19+sin(t*1.6)*.012,boat.y)
	ferry.rotation=Vector3(sin(t*1.1)*.025,sin(t*.3)*.3,cos(t*1.3)*.025)
	pearl.position.y=.9+sin(t*2.0)*.12;pearl.rotation.y=t
	halo.scale=Vector3.ONE*(1.0+.15*sin(t*3.0))
	var d:=aim-frog
	fr.position=Vector3(frog.x,0,frog.y)
	if d.length()>.01: fr.rotation.y=Motion.approach_angle(fr.rotation.y,atan2(d.x,d.y),dt_in,0.15)
	var b:=sin(t*2.2)*.5+.5
	var sq:=Vector3(1,1+.03*b,1);var lean:=0.0;var lunge:=0.0;var closed:=maxf(0.0,1.0-absf(fmod(t,3.7)-3.6)*10.0)
	var amp:=0.0;var th:=.8+.25*b
	match phase:
		"warn":
			sq=Vector3(1.05+.025*sin(t*40.0),.82,1.08);lean=-.12*stage;closed=maxf(closed,.3);th=1.0+.3*sin(t*14.0)
		"strike":
			lunge=.7*sin(clampf(stage,0,1)*PI);lean=.28*sin(clampf(stage,0,1)*PI);sq=Vector3(.95,1.05,1.12);closed=0.0;amp=sin(clampf(stage,0,1)*PI);th=1.2
		"rest":
			sq=Vector3(1.08,.8+.03*b,1.05);closed=maxf(closed,.7);th=1.1+.4*b
	body.scale=sq;body.rotation.x=lean;body.position=Vector3(0,0,lunge)
	for l in lids:
		l.visible=closed>.05;l.scale=Vector3(1.03,closed*1.03,1.03)
	throat.scale=Vector3(1.3,1.0,1.4)*th
	wmat.set_shader_parameter('boat',boat);wmat.set_shader_parameter('aim',aim);wmat.set_shader_parameter('aim_a',amp)
	var warn:=phase=="warn";var strike:=phase=="strike"
	if strike and stage>.45 and not struck:
		struck=true
		wk.splash(aim,t)
	elif not strike: struck=false
	ring_m.visible=warn or strike;disc_m.visible=ring_m.visible
	var rp:=Vector3(aim.x,.27,aim.y)
	ring_m.position=rp;disc_m.position=rp
	if warn:
		var k:=1.4*lerpf(2.0,1.0,stage)
		ring_m.scale=Vector3(k,.4,k);disc_m.scale=Vector3(1.4,1,1.4)
		ring_mat.albedo_color=Color(1,.3,.1,.4+.6*stage)
		(disc_m.get_meta('m') as StandardMaterial3D).albedo_color=Color(1,.2,.1,.12+.25*stage)
	elif strike:
		var k:=1.4*(1.0+stage*.5)
		ring_m.scale=Vector3(k,.4,k);disc_m.scale=Vector3(k,1,k)
		ring_mat.albedo_color=Color(1,.6,.2,1.0-stage)
		(disc_m.get_meta('m') as StandardMaterial3D).albedo_color=Color(1,.4,.1,.3*(1.0-stage))
	var show:=strike and stage>.02 and stage<.98
	tongue.visible=show;tip.visible=show
	if show:
		var ext:=stage/.4 if stage<.4 else 1.0-(stage-.4)/.6
		ext=smoothstep(0.0,1.0,clampf(ext,0,1))
		var a:=fr.transform*(body.transform*Vector3(0,1.15,2.15))
		var e:=Vector3(aim.x,.5,aim.y)
		var p:=a.lerp(e,ext)
		var l:=a.distance_to(p)
		tongue.position=(a+p)*.5;tongue.quaternion=Quaternion(Vector3.UP,a.direction_to(p) if l>.01 else Vector3.FORWARD)
		tongue.scale=Vector3(1,maxf(l,.01),1);tip.position=p

# Water response. e: riding,boat,rain,light(0..1),sun_dir,sun_col,sky_t,sky_h,low,pearl(Vector3 or null),lamp,carried,night_k set here.
# Call after sync() every frame the lake is shown. Gaps, teleports and hidden frames clear the ring history by themselves.
func respond(t:float,hero:Vector2,speed:float,e:Dictionary) -> void:
	var low:bool=e.get('low',false)
	var boat:Vector2=e.get('boat',hero)
	var cut:=wk.update(t,hero,speed,e.get('riding',false),boat,low,e.get('swimming',false))
	var dt:=t-rain_t
	var want:=1.0 if e.get('rain',false) else 0.0
	if rain_t<0.0 or dt<0.0 or dt>.35 or cut: rain_k=want
	else: rain_k=move_toward(rain_k,want,dt*.45)
	rain_t=t
	var light:float=e.get('light',1.0)
	var night:=1.0-smoothstep(.22,.55,light)
	var day:=smoothstep(.2,.9,light)*(1.0-.5*rain_k)
	var sd:Vector3=e.get('sun_dir',Vector3.UP)
	var sc:Color=e.get('sun_col',Color.BLACK)
	var st:Color=e.get('sky_t',Color('2f86b2'))
	var sh:Color=e.get('sky_h',Color('bbdee2'))
	var k:=.3+.7*day
	wmat.set_shader_parameter('rainv',rain_k)
	wmat.set_shader_parameter('sun_dir',sd)
	wmat.set_shader_parameter('sun_col',Vector3(sc.r,sc.g,sc.b)*day*1.2)
	wmat.set_shader_parameter('sky_t',Vector3(st.r,st.g,st.b)*k)
	wmat.set_shader_parameter('sky_h',Vector3(sh.r,sh.g,sh.b)*k)
	wmat.set_shader_parameter('dayk',day)
	wmat.set_shader_parameter('night',night)
	wmat.set_shader_parameter('qual',0.0 if low else 1.0)
	var lp:=PackedColorArray([Color(0,0,0,0),Color(0,0,0,0),Color(0,0,0,0)])
	var lc:=PackedColorArray([Color(0,0,0,1),Color(0,0,0,1),Color(0,0,0,1)])
	var pl:=.12+.88*night
	if pearl.visible:
		lp[0]=Color(54,pearl.position.y,0,3.0)
		lc[0]=Color(1.0*pl,.78*pl,.3*pl,1)
	if e.get('lamp',false):
		lp[1]=Color(73,1.04,8,4.0)
		lc[1]=Color(1.0*pl*1.4,.8*pl*1.4,.35*pl*1.4,1)
	if e.get('carried',false) and not low:
		lp[2]=Color(hero.x,.5,hero.y,1.2)
		lc[2]=Color(1.0*pl*.8,.82*pl*.8,.4*pl*.8,1)
	wmat.set_shader_parameter('lp',lp)
	wmat.set_shader_parameter('lc',lc)
	wk.apply(wmat,t)

func quiet() -> void:
	wk.reset()
	rain_t=-1.0
	struck=false
