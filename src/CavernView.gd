extends Node3D
# CavernView: jewel cave graphics. API: build() once; sync(d,p,t,sense,lite) each frame.
# d keys: opened(bool) fixed(bool) harvest(float 0..1, 1=fully harvested) vent(String none/open/sealed; applies to both vents)
const STATIC_SH:="""shader_type spatial;
render_mode cull_disabled;
uniform vec3 pl=vec3(0.);uniform float sense=0.;
varying vec3 loc;varying float id;varying float gl;
float h(vec2 p){return fract(sin(dot(p,vec2(12.9,78.2)))*43758.5);}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1.,0.)),f.x),mix(h(i+vec2(0.,1.)),h(i+vec2(1.)),f.x),f.y);}
void vertex(){loc=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;id=UV.x;gl=UV.y;
if(id>3.5&&id<4.5){VERTEX.x+=sin(TIME*1.3+loc.x*.9+loc.z*.6)*gl*.14;VERTEX.z+=cos(TIME*1.1+loc.z*.7)*gl*.09;}}
void fragment(){
vec3 pv=(VIEW_MATRIX*vec4(pl,1.)).xyz;
if(loc.y>.22&&VERTEX.z>pv.z+.3){float r=length(VERTEX.xy-pv.xy);if(r<1.25||(r<1.95&&h(FRAGCOORD.xy)>(r-1.25)/.7))discard;}
if(!FRONT_FACING)NORMAL=-NORMAL;
vec3 c=pow(COLOR.rgb,vec3(1.86));
float f=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
float ro=.7,sp=.3,em=gl;vec3 ex=vec3(0.);
if(id<.5){float n=vn(loc.xz*1.7+loc.y*1.1)*.55+vn(loc.xz*6.+loc.y*4.)*.45;c*=.6+.9*n;
float vv=smoothstep(.05,0.,abs(vn(loc.xz*1.2+vec2(loc.y*1.6,0.))-.5));ex+=vec3(.1,.6,.7)*vv*.16*(.4+loc.y*.2)*(1.+sense*.6);ro=.55;}
else if(id<1.5){float n=vn(loc.xz*2.5),n2=vn(loc.xz*13.);c*=.7+.6*n*(.7+.6*n2);
float pud=smoothstep(.58,.76,vn(loc.xz*.55+7.));ro=mix(.5,.06,pud);sp=mix(.19,.52,pud);
c=mix(c,vec3(.02,.07,.12)+c*.25,pud*.7);
vec2 g=loc.xz*24.;float k=h(floor(g));ex+=vec3(.6,1.,1.)*step(.988,k)*(.5+.5*sin(TIME*2.5+k*40.))*.7;
float web=smoothstep(.06,0.,abs(vn(loc.xz*3.1)-.5));ex+=vec3(.05,.35,.4)*web*.15*(1.+sense*.5);
ex+=vec3(.15,.4,.7)*pud*(f*.8+.1);}
else if(id<2.5){ro=.1;sp=1.;ex+=c*f*1.1+c*pow(max(dot(NORMAL,normalize(vec3(.3,.7,.6))),0.),12.)*.7;em*=1.+sense*.8;}
else if(id<3.5){em*=(.55+.45*sin(TIME*2.-(loc.x+loc.z)*.55))*(1.+sense*1.4);}
else if(id>5.5){vec2 q=loc.zy-vec2(0.,1.6);float r=length(q),a=atan(q.y,q.x);
float sw=.5+.5*sin(a*3.+r*5.-TIME*2.2+sin(r*8.-TIME));vec3 k=loc.x<0.?vec3(.1,1.,.9):vec3(1.,.66,.2);
c=k*.2;ex=k*(sw*.9+.35)*(1.-smoothstep(1.6,2.8,r)*.5)*(1.+sense*.6);em=0.;ro=.2;}
ALBEDO=c;ROUGHNESS=ro;SPECULAR=sp;
EMISSION=c*(.10+em*(.88+sense*.58))+ex+c*f*.25+vec3(.2,.5,.6)*f*.09;}"""
const HALO_SH:="""shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled;
uniform float mode=0.;uniform float boost=1.;
varying vec4 col;
void vertex(){vec3 c=VERTEX;float s=NORMAL.y;float sz=NORMAL.x;float a=1.;
if(mode>.5&&mode<1.5){c.y=mod(c.y+TIME*NORMAL.z*.22+s*3.,4.5)+.15;c.x+=sin(TIME*.5+s*5.)*.6;c.z+=cos(TIME*.43+s*3.)*.6;
a=smoothstep(.1,.7,c.y)*(1.-smoothstep(3.,4.6,c.y))*(.5+.5*sin(TIME*(1.+fract(s))*2.+s*9.));}
else if(mode>1.5){float hh=mod(TIME*NORMAL.z*.5+s*9.,2.6);c.y+=hh;c.x+=sin(hh*3.+s)*.18;sz*=(.6+hh*.5);a=(1.-hh/2.6)*smoothstep(0.,.3,hh);}
else a=.78+.22*sin(TIME*1.2+s*6.);
vec4 vp=MODELVIEW_MATRIX*vec4(c,1.);a*=smoothstep(1.2,3.5,-vp.z);vp.xy+=UV*sz;
POSITION=PROJECTION_MATRIX*vp;col=vec4(COLOR.rgb*boost,a);}
void fragment(){float m=1.-smoothstep(0.,1.,length(UV));m*=m;ALBEDO=col.rgb*col.a*m;ALPHA=clamp(m*col.a,0.,1.);}"""
const POI:Array[Vector3]=[Vector3(-22,0,4.0),Vector3(22,0,4.0),Vector3(0,10,3.4),Vector3(17,9,4.8),Vector3(17,-10,2.6),Vector3(21,-6,2.6),Vector3(0,-12,3.5)]

class B:
	var P:=PackedVector3Array()
	var Nn:=PackedVector3Array()
	var C:=PackedColorArray()
	var U:=PackedVector2Array()
	var I:=PackedInt32Array()
	func v(p:Vector3,n:Vector3,c:Color,u:Vector2) -> int:
		P.append(p);Nn.append(n);C.append(c);U.append(u);return P.size()-1
	func q(a:int,b:int,c:int,d:int) -> void: I.append_array([a,b,c,a,c,d])
	func blob(o:Vector3,r:Vector3,c0:Color,c1:Color,u:Vector2,s:int=8) -> void:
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
	func dome(o:Vector3,r:Vector3,c0:Color,c1:Color,u:Vector2,s:int=10,tilt:float=0.0) -> void:
		var rows:=maxi(s/3,2)
		var b:=P.size()
		var rt:=Basis(Vector3(0,0,1),tilt)
		for i in range(rows+1):
			var th:=PI*.5*i/rows
			for j in range(s+1):
				var ph:=TAU*j/s
				var d:=Vector3(sin(th)*cos(ph),cos(th),sin(th)*sin(ph))
				v(o+rt*(d*r),(rt*(d/r)).normalized(),c0.lerp(c1,float(i)/rows),u)
		for i in range(rows):
			for j in range(s):
				var a:=b+i*(s+1)+j
				q(a,a+1,a+s+2,a+s+1)
	func tube(a:Vector3,b:Vector3,r0:float,r1:float,c0:Color,c1:Color,u0:Vector2,u1:Vector2,s:int=6) -> void:
		var d:=(b-a).normalized()
		var sd:=Vector3.UP.cross(d)
		if sd.length()<.01: sd=Vector3.RIGHT
		sd=sd.normalized()
		var up:=d.cross(sd)
		var base:=P.size()
		for k in 2:
			for j in range(s+1):
				var ph:=TAU*j/s
				var dir:=sd*cos(ph)+up*sin(ph)
				if k==0: v(a+dir*r0,dir,c0,u0)
				else: v(b+dir*r1,dir,c1,u1)
		for j in s: q(base+j,base+j+1,base+s+2+j,base+s+1+j)
	func strip(o:Vector3,yaw:float,pit:float,bend:float,ln:float,wd:float,c0:Color,c1:Color,u0:Vector2,u1:Vector2,sg:int=2) -> void:
		var side:=Vector3(cos(yaw),0,-sin(yaw))
		var p:=o
		var b0:=P.size()
		for i in range(sg+1):
			var s:=float(i)/sg
			var pp:=pit+bend*s
			var dir:=Vector3(sin(yaw)*cos(pp),sin(pp),cos(yaw)*cos(pp))
			var w:=wd*(1.0-s*.92)
			if i>0: p+=dir*ln/sg
			var n:=side.cross(dir).normalized()
			var cl:=c0.lerp(c1,s)
			var uu:=u0.lerp(u1,s)
			v(p-side*w,n,cl,uu)
			v(p+side*w,n,cl,uu)
		for i in sg:
			var a:=b0+i*2
			q(a,a+1,a+3,a+2)
	func fan(o:Vector3,r:float,c0:Color,c1:Color,u:Vector2,n:int=12) -> void:
		var b:=v(o,Vector3.UP,c0,u)
		for j in range(n+1):
			var a:=TAU*j/n
			v(o+Vector3(cos(a)*r,0,sin(a)*r),Vector3.UP,c1,u)
		for j in n: I.append_array([b,b+j+2,b+j+1])
	func gills(o:Vector3,r:float,c0:Color,c1:Color,u:Vector2,n:int=20) -> void:
		for k in n:
			var a0:=TAU*k/n
			var a1:=TAU*(k+1)/n
			var sh:=.84 if k%2==0 else 1.0
			var d0:=Vector3(cos(a0),0,sin(a0))
			var d1:=Vector3(cos(a1),0,sin(a1))
			var up:=Vector3(0,r*.25,0)
			var i0:=v(o+d0*r*.1+up,Vector3.DOWN,c0*sh,u)
			var i1:=v(o+d1*r*.1+up,Vector3.DOWN,c0*sh,u)
			var i2:=v(o+d1*r,Vector3.DOWN,c1*sh,u)
			var i3:=v(o+d0*r,Vector3.DOWN,c1*sh,u)
			q(i0,i1,i2,i3)
	func box(c:Vector3,s:Vector3,col:Color,u:Vector2,rot:float=0.0) -> void:
		var hx:=Vector3(cos(rot),0,-sin(rot))*s.x
		var hz:=Vector3(sin(rot),0,cos(rot))*s.z
		var hy:=Vector3.UP*s.y
		for f in [[hx,hy,hz],[-hx,hz,hy],[hy,hz,hx],[-hy,hx,hz],[hz,hx,hy],[-hz,hy,hx]]:
			var n:Vector3=f[0]
			var a:Vector3=f[1]
			var b:Vector3=f[2]
			var nn:=n.normalized()
			var o:=c+n
			var cc:=col*(.8+.25*nn.y)
			var i0:=v(o-a-b,nn,cc,u)
			var i1:=v(o+a-b,nn,cc,u)
			var i2:=v(o+a+b,nn,cc,u)
			var i3:=v(o-a+b,nn,cc,u)
			q(i0,i1,i2,i3)
	func ribbon(pts:Array,w:float,c0:Color,c1:Color,u:Vector2,dash:int=0) -> void:
		for i in range(pts.size()-1):
			if dash>0 and (i/dash)%2==1: continue
			var a:Vector3=pts[i]
			var b:Vector3=pts[i+1]
			var d:=(b-a).normalized()
			var sd:=Vector3(-d.z,0,d.x)*w
			var cc:=c0.lerp(c1,float(i)/maxf(pts.size()-2,1))
			var k0:=v(a-sd,Vector3.UP,cc,u)
			var k1:=v(a+sd,Vector3.UP,cc,u)
			var k2:=v(b+sd,Vector3.UP,cc,u)
			var k3:=v(b-sd,Vector3.UP,cc,u)
			q(k0,k1,k2,k3)
	func hq(p:Vector3,size:float,c:Color,ph:float=0.0,spd:float=1.0) -> void:
		var n:=Vector3(size,ph,spd)
		var a:=v(p,n,c,Vector2(-1,-1))
		v(p,n,c,Vector2(1,-1))
		v(p,n,c,Vector2(1,1))
		v(p,n,c,Vector2(-1,1))
		q(a,a+1,a+2,a+3)
	func mesh() -> ArrayMesh:
		var m:=ArrayMesh.new()
		var a:=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=P;a[Mesh.ARRAY_NORMAL]=Nn;a[Mesh.ARRAY_COLOR]=C;a[Mesh.ARRAY_TEX_UV]=U;a[Mesh.ARRAY_INDEX]=I
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		return m

var rng:=RandomNumberGenerator.new()
var smat:ShaderMaterial
var hmat:ShaderMaterial
var dmat:ShaderMaterial
var wmat:ShaderMaterial
var farm:Array[Node3D]=[]
var farm_th:Array[float]=[0.05,0.2,0.35,0.5,0.65,0.8,0.9]
var heap:Node3D
var gate:Node3D
var rubble:Node3D
var root_b:Node3D
var root_f:Node3D
var vseal:Array[Node3D]=[]
var vfx:Array[Node3D]=[]
var motes:MeshInstance3D
var lamp_c:OmniLight3D
var rim_light:OmniLight3D
var gate_k:=0.0
var sense_k:=0.0
var last_t:=0.0
var built:=false

func nse(x:float,z:float) -> float:
	return clampf(.5+.3*sin(x*.45+sin(z*.31)*1.7)+.2*sin(z*.62-x*.27+1.3),0.0,1.0)
func U(id:float,gl:float=0.0) -> Vector2: return Vector2(id,gl)
func free_at(x:float,z:float,m:float=0.0) -> bool:
	if z<-7.0 and absf(x)<7.0: return false
	if absf(x)>7.5-m and absf(x)<11.5+m and absf(z)<7.5+m: return false
	for p in POI:
		if Vector2(x,z).distance_to(Vector2(p.x,p.y))<p.z+m: return false
	return true
func rpos(m:float=0.0) -> Vector2:
	for k in 30:
		var x:=rng.randf_range(-25.4,25.4)
		var z:=rng.randf_range(-15.4,15.4)
		if free_at(x,z,m): return Vector2(x,z)
	return Vector2(0,5)
func gcol(x:float,z:float) -> Color:
	var n:=nse(x*.5,z*.5)
	var c:=Color(.07,.22,.30).lerp(Color(.22,.16,.44),smoothstep(.35,.8,nse(x*.23+4,z*.27)))
	c=c.lerp(Color(.10,.48,.44),clampf(-x/26.0-.3,0,1)*.7)
	c=c.lerp(Color(.78,.46,.12),clampf(x/22.0-.35,0,1)*.7)
	var moss:=smoothstep(8.2,9.6,z)*(1.0-smoothstep(12.4,13.8,z))
	c=c.lerp(Color(.10,.62,.30),moss*.9)
	if z<-8.0 and absf(x)<6.0: c=c.lerp(Color(.38,.42,.70),.55)
	return c*(.85+.3*n)
func spl(ps:Array,steps:int) -> Array:
	var out:=[]
	var n:=ps.size()
	for i in range(n-1):
		var p0:Vector3=ps[maxi(i-1,0)]
		var p1:Vector3=ps[i]
		var p2:Vector3=ps[i+1]
		var p3:Vector3=ps[mini(i+2,n-1)]
		for k in steps: out.append(p1.cubic_interpolate(p2,p0,p3,float(k)/steps))
	out.append(ps[n-1])
	return out
func circ(c:Vector3,r:float,n:int) -> Array:
	var o:=[]
	for k in range(n+1): o.append(c+Vector3(cos(TAU*k/n)*r,0,sin(TAU*k/n)*r))
	return o
func mi(b:B,mat:Material,parent:Node3D=null) -> MeshInstance3D:
	var m:=MeshInstance3D.new()
	m.mesh=b.mesh()
	m.material_override=mat
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else self).add_child(m)
	return m
func nodeat(p:Vector3) -> Node3D:
	var n:=Node3D.new()
	n.position=p
	add_child(n)
	return n

func wall(g:B,a:Vector2,b:Vector2,h:float,th:float,seed:float,cb:Color,ct:Color) -> void:
	var L:=a.distance_to(b)
	var dir:=(b-a)/L
	var nrm:=Vector2(-dir.y,dir.x)
	var ns:=int(L/1.1)+1
	var nr:=6
	for sd in 2:
		var side:=float(sd*2-1)
		var base:=g.P.size()
		for i in range(ns+1):
			var p:=a+dir*L*float(i)/ns
			var hh:=h*(.72+.5*nse(p.x*.7+seed,p.y*.7))
			for j in range(nr+1):
				var vv:=float(j)/nr
				var off:=th*(1.0-vv*.85)*(.75+.5*nse(p.x*1.3+vv*2.0+seed,p.y*1.3+vv*3.0))*side
				var pos:=Vector3(p.x+nrm.x*off,vv*hh,p.y+nrm.y*off)
				var nn:=Vector3(nrm.x*side,.35,nrm.y*side).normalized()
				g.v(pos,nn,cb.lerp(ct,vv*vv),U(0,.22*pow(vv,4.0)))
		for i in ns:
			for j in nr:
				var k:=base+i*(nr+1)+j
				g.q(k,k+1,k+nr+2,k+nr+1)

func rh(x:float,z:float,x0:float,x1:float,z0:float,z1:float,H:float) -> float:
	var e:=minf(minf(x-x0,x1-x),minf(z-z0,z1-z))
	var k:=clampf((e+.2)/1.0,0.0,1.0)
	k=k*k*(3.0-2.0*k)
	return H*k*(.75+.5*nse(x*.8,z*.8))
func ridge(g:B,x0:float,x1:float,z0:float,z1:float,H:float) -> void:
	var nx:=10
	var nzz:=36
	var b:=g.P.size()
	for j in range(nzz+1):
		for i in range(nx+1):
			var x:=x0-.2+(x1-x0+.4)*i/nx
			var z:=z0-.2+(z1-z0+.4)*j/nzz
			var y:=rh(x,z,x0,x1,z0,z1,H)
			var n:=Vector3(rh(x-.1,z,x0,x1,z0,z1,H)-rh(x+.1,z,x0,x1,z0,z1,H),.2,rh(x,z-.1,x0,x1,z0,z1,H)-rh(x,z+.1,x0,x1,z0,z1,H)).normalized()
			var t:=y/H
			g.v(Vector3(x,y,z),n,Color(.07,.1,.24).lerp(Color(.24,.42,.55),t*t),U(0,.2*pow(t,3.0)))
	for j in nzz:
		for i in nx:
			var a:=b+j*(nx+1)+i
			g.q(a,a+nx+1,a+nx+2,a+1)

func crystals(g:B,p:Vector3,n:int,hm:float,c0:Color,c1:Color) -> void:
	for k in n:
		var off:=Vector3(rng.randf_range(-.5,.5),0,rng.randf_range(-.5,.5))*hm*.5
		var ln:=hm*rng.randf_range(.45,1.0)
		var lean:=Vector3(rng.randf_range(-.35,.35),1,rng.randf_range(-.35,.35)).normalized()
		var a:=p+off
		var m:=a+lean*ln*.8
		var t:=a+lean*ln
		var r:=hm*rng.randf_range(.05,.1)
		g.tube(a,m,r,r*.85,c0,c1,U(2,.35),U(2,.7),5)
		g.tube(m,t,r*.85,0.0,c1,c1.lightened(.4),U(2,.7),U(2,1.0),5)
func runes(g:B,pts:Array,c0:Color,c1:Color) -> void:
	var travelled:=0.0
	for i in range(1,pts.size()):
		var a:Vector3=pts[i-1]
		var b:Vector3=pts[i]
		travelled+=a.distance_to(b)
		while travelled>=0.55:
			travelled-=0.55
			var p:=b.lerp(a,clampf(travelled/maxf(a.distance_to(b),0.001),0.0,1.0))
			var tint:=c0.lerp(c1,float(i)/pts.size())
			var wobble:=sin(p.x*12.9+p.z*78.2)
			g.fan(p+Vector3(wobble*.07,0.015,cos(p.x*39.3+p.z*11.1)*.07),.075+wobble*.025,tint,tint*.35,U(5,.8),5)
func shroom(g:B,p:Vector3,h:float,r:float,c0:Color,c1:Color,gl:Color,spots:int) -> void:
	var bend:=rng.randf_range(-.3,.3)*h*.3
	var top:=p+Vector3(bend,h,bend*.5)
	g.tube(p,top,r*.14,r*.1,Color(.5,.72,.78),Color(.72,.9,.95),U(0,.12),U(0,.2),6)
	g.dome(top,Vector3(r,r*.55,r),c0,c1.lerp(gl,.45),U(0,.28),14)
	g.dome(top-Vector3(0,r*.08,0),Vector3(r*.45,r*.20,r*.45),gl*.55,gl*.28,U(0,.3),12)
	g.gills(top,r*.97,gl*.6,gl,U(5,.95))
	for k in spots:
		var th:=rng.randf_range(.25,1.05)
		var ph:=rng.randf()*TAU
		var d:=Vector3(sin(th)*cos(ph),cos(th),sin(th)*sin(ph))
		g.blob(top+d*Vector3(r,r*.55,r)*.98,Vector3.ONE*r*.09,Color(.95,.95,.8),Color(1,1,.9),U(0,.35),6)
const TITLE_CAM_XZ: Vector2 = Vector2(-15.33, 3.01)

func hang(g:B,p:Vector3,ln:float) -> void:
	if Vector2(p.x, p.z).distance_to(TITLE_CAM_XZ) < 1.5: return
	var a:=p
	var sx:=rng.randf_range(-.25,.25)
	for k in 3:
		var b:=a+Vector3(sx,-ln/3.0,rng.randf_range(-.15,.15))
		var f:=k/3.0
		g.tube(a,b,.06*(1.0-f*.6),.06*(1.0-(f+.33)*.6),Color(.22,.12,.3).lerp(Color(.3,.8,.65),f*f),Color(.22,.12,.3).lerp(Color(.3,.8,.65),(f+.33)*(f+.33)),U(4,f*f*.9),U(4,(f+.33)*(f+.33)*.9),5)
		a=b
func tuft(g:B,p:Vector3,n:int,hh:float,c0:Color,c1:Color) -> void:
	for k in n:
		g.strip(p+Vector3(rng.randf_range(-.12,.12),0,rng.randf_range(-.12,.12)),rng.randf()*TAU,rng.randf_range(1.0,1.4),rng.randf_range(-.8,-.3),hh*rng.randf_range(.6,1.0),.045,c0,c1,U(4,.1),U(4,.9))
func rootline(g:B,pts:Array,r0:float,r1:float) -> void:
	var n:=pts.size()
	for i in range(n-1):
		var a:Vector3=pts[i]
		var b:Vector3=pts[i+1]
		g.tube(a,b,lerpf(r0,r1,float(i)/(n-1)),lerpf(r0,r1,float(i+1)/(n-1)),Color(.3,.17,.36),Color(.36,.22,.4),U(0,.06),U(0,.12),6)

func _arch(g:B,h:B,x:float,s:float,ca:Color) -> void:
	var pts:=[]
	for k in range(15):
		var a:=PI*k/14.0
		pts.append(Vector3(x,sin(a)*3.4,cos(a)*2.2))
	for k in range(14):
		var a:Vector3=pts[k]
		var b:Vector3=pts[k+1]
		g.tube(a,b,.3,.3,ca*.6,ca,U(2,.5),U(2,.8),16)
		g.blob(a,Vector3(.432,.432,.432),ca*.5,ca*.9,U(2,.4),12)
	var c:=g.v(Vector3(x+s*.02,1.7,0),Vector3(s,0,0),ca,U(6,1))
	var f:=g.P.size()
	for k in range(15):
		var a:Vector3=pts[k]
		a.y=maxf(a.y*.94,.02)
		a.z*=.9
		a.x+=s*.02
		g.v(a,Vector3(s,0,0),ca,U(6,1))
	for k in range(14): g.I.append_array([c,f+k,f+k+1])
	g.I.append_array([c,f+14,f])
	g.fan(Vector3(x-s*2.2,.02,0),4.0,ca*.5,ca*.05,U(5,.55),14)
	crystals(g,Vector3(x-s*.5,0,3.1),5,1.2,ca*.6,ca)
	crystals(g,Vector3(x-s*.5,0,-3.1),5,1.2,ca*.6,ca)
	h.hq(Vector3(x-s*.6,1.7,0),6.5,ca*.55,0,1)
	h.hq(Vector3(x-s*1.8,.5,0),4.0,ca*.4,2,1)

func _farm(g:B,h:B) -> void:
	var c:=Vector3(17,0,9)
	for k in 16:
		var a:=TAU*k/16.0
		g.blob(c+Vector3(cos(a)*3.4,.04,sin(a)*3.4),Vector3(.38,.13,.38)*rng.randf_range(.8,1.2),Color(.18,.2,.4),Color(.42,.5,.6),U(0,.05),6)
	g.fan(c+Vector3(0,.03,0),3.2,Color(.2,.1,.3),Color(.12,.07,.2),U(0,.04),20)
	g.ribbon(circ(c+Vector3(0,.04,0),1.9,28),.05,Color(.3,1,.7),Color(.9,.8,.3),U(5,.7))
	g.ribbon(circ(c+Vector3(0,.04,0),2.8,36),.05,Color(.9,.8,.3),Color(.3,1,.7),U(5,.6))
	h.hq(c+Vector3(0,1.2,0),5.0,Color(.5,.9,.6)*.45,1,1)
	for k in 7:
		var pos:=c if k==6 else c+Vector3(cos(TAU*k/6.0),0,sin(TAU*k/6.0))*2.2
		if k==6: pos=c+Vector3(.2,0,.1)
		var n:=nodeat(pos)
		var cb:=B.new()
		for m in 3:
			var cc:=Color(.95,.6,.2) if (k+m)%3==0 else (Color(.2,.85,.8) if (k+m)%3==1 else Color(.62,.4,.95))
			var gg:=Color(.3,1,.9) if (k+m)%3==1 else Color(1,.7,.25)
			var o:=Vector3(rng.randf_range(-.5,.5),0,rng.randf_range(-.5,.5))
			shroom(cb,o,rng.randf_range(.45,1.0),rng.randf_range(.3,.55),cc,cc*.6,gg,2)
		cb.blob(Vector3(0,.04,0),Vector3(.8,.14,.8),Color(.2,.08,.3),Color(.32,.2,.4),U(0,.05),8)
		mi(cb,smat,n)
		farm.append(n)
		g.blob(pos+Vector3(0,.12,0),Vector3(.1,.1,.1),Color(.8,.9,.9),Color(.9,1,1),U(0,.3),5)
	heap=nodeat(Vector3(19.9,0,9.3))
	var hb:=B.new()
	hb.dome(Vector3(0,.0,0),Vector3(.62,.55,.62),Color(.45,.3,.5),Color(.3,.2,.4),U(0,.05),10,PI)
	hb.fan(Vector3(0,.5,0),.55,Color(.3,.2,.4),Color(.5,.35,.55),U(0,.06),10)
	for k in 6:
		var a:=TAU*k/6.0
		hb.dome(Vector3(cos(a)*.25,.5,sin(a)*.25),Vector3(.2,.12,.2),Color(.3,.95,.9),Color(1,.7,.3),U(0,.5),8)
	mi(hb,smat,heap)

func _vent(g:B,h:B,p:Vector3,kind:int) -> void:
	var ca:=Color(.1,.9,.8) if kind==0 else Color(1,.75,.2)
	for k in 9:
		var a:=TAU*k/9.0
		var o:=p+Vector3(cos(a)*1.1,.3,sin(a)*1.1)
		g.blob(o,Vector3(.4,.5+.15*(k%3),.4),Color(.1,.12,.28),Color(.3,.4,.55),U(0,.12),6)
		if kind==0: g.strip(o+Vector3(0,.4,0),a+PI*.5,1.2,.5,.9,.14,ca*.5,ca,U(2,.4),U(2,1.0))
	g.fan(p+Vector3(0,.35,0),.85,ca,ca*.15,U(5,.9),14)
	for k in 5: g.box(p+Vector3((k-2)*.3,.42,0),Vector3(.05,.04,.8),Color(.12,.1,.2),U(0,.02))
	if kind==1:
		g.tube(p+Vector3(1.3,0,0),p+Vector3(1.3,1.4,.1),.22,.14,Color(.5,.35,.15),ca,U(2,.2),U(2,.9),5)
		g.box(p+Vector3(0,.2,1.3),Vector3(.25,.2,.25),ca*.7,U(2,.5),.4)
	h.hq(p+Vector3(0,.6,0),2.0,ca*.4,3,1)
	var sn:=nodeat(Vector3.ZERO)
	var sb:=B.new()
	sb.box(p+Vector3(0,.5,0),Vector3(1.05,.1,1.05),Color(.35,.32,.48),U(0,.05),.3)
	sb.box(p+Vector3(0,.62,0),Vector3(.7,.02,.07),Color(1,.8,.4),U(5,.9),.3)
	sb.box(p+Vector3(0,.62,0),Vector3(.07,.02,.7),Color(1,.8,.4),U(5,.9),.3)
	mi(sb,smat,sn)
	vseal.append(sn)
	var fx:=nodeat(Vector3.ZERO)
	var wb:=B.new()
	for k in 7: wb.hq(p+Vector3(rng.randf_range(-.4,.4),.5,rng.randf_range(-.4,.4)),.55,ca*.7,rng.randf()*6.0,rng.randf_range(.8,1.4))
	mi(wb,wmat,fx)
	var hb:=B.new()
	hb.hq(p+Vector3(0,1.2,0),4.0,ca*.5,1,1)
	mi(hb,hmat,fx)
	vfx.append(fx)

func _gate(g:B) -> void:
	gate=nodeat(Vector3.ZERO)
	var gb:=B.new()
	for r in 6:
		for c in 5:
			var o:=(r%2)*.4
			var x:=-1.8+c*.8+o+rng.randf_range(-.04,.04)
			var cl:=Color(.9,.5,.12).lerp(Color(1,.72,.25),rng.randf())*(.8+.1*r)
			gb.box(Vector3(x,.24+r*.48,-8),Vector3(.37,.22,.22),cl,U(0,.28+.1*rng.randf()),rng.randf_range(-.04,.04))
	mi(gb,smat,gate)
	rubble=nodeat(Vector3.ZERO)
	var rb:=B.new()
	for k in 16:
		rb.box(Vector3(rng.randf_range(-2,2),.12,rng.randf_range(-8.9,-7.1)),Vector3.ONE*rng.randf_range(.08,.25),Color(.9,.55,.15),U(0,.2),rng.randf()*3.0)
	mi(rb,smat,rubble)
	for k in 8:
		g.box(Vector3(rng.randf_range(-2.2,2.2),.08,rng.randf_range(-8.6,-7.4)),Vector3.ONE*rng.randf_range(.05,.13),Color(.8,.5,.14),U(0,.2),rng.randf()*3.0)

func _chamber(g:B,h:B) -> void:
	var cb:=Color(.1,.12,.3)
	var ct:=Color(.4,.38,.7)
	wall(g,Vector2(-6,-16.6),Vector2(-6,-7.7),4.4,.3,1.7,cb,ct)
	wall(g,Vector2(6,-16.6),Vector2(6,-7.7),4.4,.3,3.1,cb,ct)
	wall(g,Vector2(-6.3,-8),Vector2(-2.2,-8),4.4,.3,5.2,cb,ct)
	wall(g,Vector2(2.2,-8),Vector2(6.3,-8),4.4,.3,6.6,cb,ct)
	for s in [-1.0,1.0]:
		g.blob(Vector3(s*2.3,1.9,-8),Vector3(.5,2.0,.5),Color(.2,.2,.45),Color(.5,.45,.7),U(0,.15),8)
		crystals(g,Vector3(s*2.6,.1,-8.5),4,1.0,Color(.9,.5,.1),Color(1,.8,.3))
	var arc:=[]
	for k in range(13): arc.append(Vector3(cos(PI*k/12.0)*2.3,2.6+sin(PI*k/12.0)*.9,-8.0))
	for k in range(12): g.tube(arc[k],arc[k+1],.1,.1,Color(1,.6,.15),Color(1,.8,.3),U(5,.6),U(5,.6),4)
	for p in [Vector3(-3.6,-14.3,1.0),Vector3(3.9,-13.8,.8),Vector3(-4.2,-10.5,1.2),Vector3(4.2,-10.9,.7),Vector3(-1.5,-15.2,.8),Vector3(2.7,-15.0,1.0)]:
		g.dome(Vector3(p.x,.28*p.z,p.y),Vector3(.5,.42,.38)*p.z,Color(.82,.8,.92),Color(.55,.5,.72),U(0,.1),9,rng.randf_range(1.0,1.8))
		g.dome(Vector3(p.x,.2*p.z,p.y),Vector3(.4,.3,.3)*p.z,Color(.7,.7,.85),Color(.5,.5,.7),U(0,.05),8,rng.randf_range(2.0,3.0))
	for p in [Vector2(-3.4,-12.2),Vector2(3.4,-12.0),Vector2(-3.2,-9.6),Vector2(3.1,-9.9)]:
		for k in 9:
			var a:=TAU*k/9.0
			g.blob(Vector3(p.x+cos(a)*.75,.1,p.y+sin(a)*.75),Vector3(.2,.15,.2),Color(.2,.3,.4),Color(.3,.6,.55),U(0,.12),5)
		g.fan(Vector3(p.x,.03,p.y),.65,Color(.3,.35,.6),Color(.2,.22,.4),U(0,.08),10)
		for k in 4: g.strip(Vector3(p.x,.04,p.y),rng.randf()*TAU,.2,.2,.6,.03,Color(.5,.6,.9),Color(.8,.9,1),U(0,.2),U(0,.5))
	var st:=Vector3(0,0,-12)
	g.blob(st+Vector3(0,.18,0),Vector3(1.4,.3,1.4),Color(.46,.49,.65),Color(.9,.91,.95),U(2,.27),8)
	crystals(g,st+Vector3(0,.2,0),14,1.5,Color(.46,.62,.82),Color(.84,.92,.99))
	for k in 20:
		var a:=rng.randf()*TAU
		var r:=rng.randf_range(.3,1.5)
		g.box(st+Vector3(cos(a)*r,.3,sin(a)*r),Vector3.ONE*rng.randf_range(.06,.12),Color(1,1,1),U(2,.8),rng.randf()*3.0)
	h.hq(st+Vector3(0,.8,0),3.6,Color(.65,.8,1)*.7,0,1)
	h.hq(st+Vector3(0,.3,0),1.6,Color(1,1,1)*.5,2,1)
	var l:=[]
	var r:=[]
	for k in range(13):
		var s:=k/12.0
		var w:=.9+2.0*sin(PI*s)
		l.append(Vector3(-w,.02,-9.2-5.6*s))
		r.append(Vector3(w,.02,-9.2-5.6*s))
	g.ribbon(l,.07,Color(1,.8,.4),Color(.5,.9,1),U(3,.9))
	g.ribbon(r,.07,Color(.5,.9,1),Color(1,.8,.4),U(3,.9))
	g.ribbon(circ(Vector3(0,.02,-12),3.1,36),.05,Color(.7,.5,1),Color(.9,.8,.5),U(3,.8),1)
	g.ribbon(circ(Vector3(-.9,.02,-9.7),.35,10),.04,Color(1,.8,.4),Color(1,.8,.4),U(3,.9))
	g.ribbon(circ(Vector3(.9,.02,-9.7),.35,10),.04,Color(.5,.9,1),Color(.5,.9,1),U(3,.9))
	for k in 14: g.blob(Vector3(rng.randf_range(-5.4,5.4),.05,rng.randf_range(-15.4,-8.8)),Vector3(.14,.09,.14),Color(.5,.5,.8),Color(.7,.7,.95),U(0,.05),5)
	crystals(g,Vector3(-5.3,0,-15.2),6,1.6,Color(.5,.4,.9),Color(.8,.6,1))
	crystals(g,Vector3(5.3,0,-15.2),6,1.6,Color(.5,.4,.9),Color(.8,.6,1))

func _fissure(g:B) -> void:
	var fp:=[]
	for k in range(7):
		var s:=k/6.0
		fp.append(Vector3(sin(s*5.0)*.12,.02,8.1+3.8*s))
	g.ribbon(fp,.38,Color(.15,.25,.3),Color(.15,.25,.3),U(0,.05))
	g.ribbon(fp,.22,Color(.02,.03,.06),Color(.02,.03,.06),U(5,.0))
	for k in 6: fp[k].y=.025
	runes(g,fp,Color(.2,1,.6),Color(1,.8,.3))
	for k in 12:
		var z:=8.2+k*.32
		for sx in [-1.0,1.0]: g.blob(Vector3(sx*rng.randf_range(.4,.55),.05,z),Vector3(.12,.1,.12),Color(.25,.3,.5),Color(.4,.5,.65),U(0,.1),5)
	root_b=nodeat(Vector3.ZERO)
	var bb:=B.new()
	rootline(bb,spl([Vector3(-2.6,.1,9.5),Vector3(-1.8,.32,9.8),Vector3(-1.0,.38,10.1),Vector3(-.28,.22,10.0)],3),.17,.1)
	rootline(bb,spl([Vector3(2.6,.1,10.6),Vector3(1.8,.3,10.4),Vector3(1.0,.34,10.2),Vector3(.3,.12,10.15)],3),.17,.1)
	for k in 5:
		bb.strip(Vector3(-.28,.22,10.0),PI*.5+rng.randf_range(-.5,.5),.2,.8,.35,.04,Color(.5,.3,.5),Color(1,.9,.6),U(0,.3),U(0,.8))
		bb.strip(Vector3(.3,.12,10.15),-PI*.5+rng.randf_range(-.5,.5),.3,.7,.3,.04,Color(.5,.3,.5),Color(1,.9,.6),U(0,.3),U(0,.8))
	mi(bb,smat,root_b)
	root_f=nodeat(Vector3.ZERO)
	var fb:=B.new()
	rootline(fb,spl([Vector3(-2.6,.1,9.5),Vector3(-1.4,.3,9.9),Vector3(0,.44,10.1),Vector3(1.4,.3,10.3),Vector3(2.6,.1,10.6)],4),.17,.17)
	fb.blob(Vector3(0,.44,10.1),Vector3(.3,.22,.3),Color(.3,1,.6),Color(1,.9,.4),U(5,.85),7)
	fb.ribbon(spl([Vector3(-2.2,.2,9.7),Vector3(0,.58,10.1),Vector3(2.2,.2,10.5)],4),.04,Color(.3,1,.6),Color(1,.8,.3),U(5,.8))
	mi(fb,smat,root_f)

func build() -> void:
	if built: return
	built=true
	rng.seed=4417
	smat=ShaderMaterial.new()
	smat.shader=Shader.new()
	smat.shader.code=STATIC_SH
	var hs:=Shader.new()
	hs.code=HALO_SH
	hmat=ShaderMaterial.new()
	hmat.shader=hs
	dmat=ShaderMaterial.new()
	dmat.shader=hs
	dmat.set_shader_parameter("mode",1.0)
	wmat=ShaderMaterial.new()
	wmat.shader=hs
	wmat.set_shader_parameter("mode",2.0)
	var g:=B.new()
	var h:=B.new()
	var nx:=60
	var nzz:=40
	for j in range(nzz+1):
		for i in range(nx+1):
			var x:=-30.0+i
			var z:=-20.0+j
			var dout:=maxf(maxf(absf(x)-26.0,absf(z)-16.0),0.0)
			if x>25.0 and z>10.5 and z<14.5: dout=0.0 # 07D branch floor
			g.v(Vector3(x,dout*.25*nse(x,z),z),Vector3.UP,gcol(x,z),U(1,0))
	for j in nzz:
		for i in nx:
			var a:=j*(nx+1)+i
			g.q(a,a+nx+1,a+nx+2,a+1)
	var cb:=Color(.06,.09,.22)
	var ct:=Color(.2,.38,.5)
	wall(g,Vector2(-31,-17.3),Vector2(31,-17.3),5.8,1.0,.3,cb,ct)
	wall(g,Vector2(-31,17.3),Vector2(31,17.3),5.8,1.0,2.9,cb,ct)
	wall(g,Vector2(-27.3,-17),Vector2(-27.3,17),5.8,1.0,4.1,cb,ct)
	# 07D: gap at z 11..14 for the dug branch; TunnelView fills it with soil until dug.
	wall(g,Vector2(27.3,-17),Vector2(27.3,11.0),5.8,1.0,7.7,cb,Color(.45,.36,.34))
	wall(g,Vector2(27.3,14.0),Vector2(27.3,17),5.8,1.0,7.9,cb,Color(.45,.36,.34))
	ridge(g,-11,-8,-7,7,3.2)
	ridge(g,8,11,-7,7,3.2)
	for s in [-1.0,1.0]:
		crystals(g,Vector3(s*9.5,3.0,-3),6,1.5,Color(.2,.6,.9),Color(.6,1,1))
		crystals(g,Vector3(s*9.5,3.0,3.5),5,1.3,Color(.5,.3,.9),Color(.9,.6,1))
	_arch(g,h,-24.2,1.0,Color(.1,.95,.85))
	_arch(g,h,24.2,-1.0,Color(1,.68,.22))
	_chamber(g,h)
	_gate(g)
	_fissure(g)
	_farm(g,h)
	_vent(g,h,Vector3(17,0,-10),0)
	_vent(g,h,Vector3(21,0,-6),1)
	var w:=spl([Vector3(-22,.02,0),Vector3(-17,.02,3),Vector3(-12.5,.02,8.3),Vector3(-7,.02,5),Vector3(-3,.02,1.5),Vector3(0,.02,0)],6)
	runes(g,w,Color(.1,1,.9),Color(.5,.9,1))
	var e:=spl([Vector3(22,.02,0),Vector3(17,.02,-3),Vector3(12.5,.02,-8.3),Vector3(7,.02,-5),Vector3(3,.02,-1.5),Vector3(0,.02,0)],6)
	runes(g,e,Color(1,.7,.2),Color(1,.9,.5))
	runes(g,spl([Vector3(0,.02,0),Vector3(0,.02,-4),Vector3(0,.02,-7.2)],6),Color(1,.8,.4),Color(.6,.9,1))
	var mt:=[]
	for k in range(27): mt.append(Vector3(-26+k*2.0,.025,11.0+sin(k*.7)*.9))
	runes(g,spl(mt,3),Color(.2,1,.5),Color(.6,1,.7))
	var gi:=[[Vector3(-14,0,-14),Color(.2,.6,.9)],[Vector3(14,0,14),Color(.4,.9,.7)],[Vector3(-14,0,14),Color(.7,.4,1)],[Vector3(-4,0,-14.5),Color(.3,.9,1)],[Vector3(24,0,-13),Color(1,.7,.3)],[Vector3(-24,0,-13),Color(.3,.9,.8)],[Vector3(25,0,13),Color(1,.6,.3)],[Vector3(-25,0,13),Color(.4,1,.8)]]
	for it in gi:
		var gp:Vector3=it[0]
		var gc:Color=it[1]
		crystals(g,gp,8,1.7,gc*.6,gc)
		h.hq(gp+Vector3(0,.9,0),3.0,gc*.4,rng.randf()*6.0,1)
	var gm:=[Vector3(-24.2,-13.5,1.6),Vector3(-18,-15,1.2),Vector3(-23,14.5,1.7),Vector3(-6,15.5,1.4),Vector3(6,15.2,1.5),Vector3(24,14.5,1.6),Vector3(24.5,-14,1.3),Vector3(-14,-15,1.4),Vector3(12,-15,1.2),Vector3(-12,14.8,1.3),Vector3(14,-15.5,1.0),Vector3(25,5.5,1.2),Vector3(-25,6,1.3),Vector3(-25,-6.5,1.5)]
	for k in gm.size():
		var s:Vector3=gm[k]
		var cc:=Color(.1,.75,.8) if k%3==0 else (Color(.4,.3,.85) if k%3==1 else Color(.15,.65,.55))
		shroom(g,Vector3(s.x,0,s.y),s.z*2.6,s.z,cc,cc*.45+Color(.1,.05,.2),Color(.3,1,.95),8)
		h.hq(Vector3(s.x,s.z*2.6,s.y),s.z*2.8,Color(.15,.8,.8)*.35,rng.randf()*6.0,1)
	for k in 55:
		var p:=rpos(.5)
		var cc:=Color(.95,.6,.25) if k%4==0 else (Color(.15,.8,.85) if k%4<3 else Color(.6,.4,.95))
		var s:=rng.randf_range(.2,.4)
		for m in rng.randi_range(1,3):
			shroom(g,Vector3(p.x+rng.randf_range(-.3,.3),0,p.y+rng.randf_range(-.3,.3)),s*rng.randf_range(1.5,3.0),s*rng.randf_range(.7,1.2),cc,cc*.5,Color(.4,1,.9),0)
		if k%3==0: h.hq(Vector3(p.x,.6,p.y),1.5,cc*.25,rng.randf()*6.0,1)
	for k in 26:
		var p:=rpos(.5)
		var pal:Array[Color]=[Color(.2,.7,.95),Color(.55,.4,1),Color(.2,.95,.7),Color(1,.7,.3)]
		var cc:Color=pal[k%4]
		crystals(g,Vector3(p.x,0,p.y),rng.randi_range(3,6),rng.randf_range(.7,1.4),cc*.5,cc)
		if k%3==0: h.hq(Vector3(p.x,.5,p.y),1.6,cc*.35,rng.randf()*6.0,1)
	for k in 150:
		var p:=rpos(.0)
		if k<26: g.fan(Vector3(p.x,.02,p.y),.5,Color(.12,.6,.32),Color(.06,.35,.3),U(5,.1),7)
		if p.y>9.0 and p.y<13.0 or k%5==0:
			tuft(g,Vector3(p.x,0,p.y),3,rng.randf_range(.3,.7),Color(.06,.4,.25),Color(.4,1,.6))
	for k in 170:
		var x:=rng.randf_range(-25.5,25.5)
		var z:=rng.randf_range(9.2,12.8)
		if absf(x)<.5 and z>8.0 and z<12.0: continue
		tuft(g,Vector3(x,0,z),3,rng.randf_range(.25,.6),Color(.05,.4,.22),Color(.45,1,.65))
	for k in 14: h.hq(Vector3(rng.randf_range(-24,24),.25,rng.randf_range(9.5,12.5)),1.3,Color(.2,.9,.5)*.3,rng.randf()*6.0,1)
	for k in 110:
		var p:=rpos(.0)
		var cc:=Color(.15,.2,.4).lerp(Color(.3,.6,.6),rng.randf())
		g.blob(Vector3(p.x,.03,p.y),Vector3(.15,.09,.15)*rng.randf_range(.5,1.6),cc*.8,cc,U(0,.05),5)
	for k in 70:
		var x:=rng.randf_range(-27,27)
		if rng.randf()<.5:
			var z:=-16.0 if rng.randf()<.5 else 16.0
			hang(g,Vector3(x,4.2,z*1.01),rng.randf_range(1.8,4.0))
		else:
			var sx:=-26.0 if x<0 else 26.0
			hang(g,Vector3(sx*1.0,4.0,rng.randf_range(-15,15)),rng.randf_range(1.8,4.0))
	for k in 8: hang(g,Vector3(-9.5,3.1,rng.randf_range(-6,6)),rng.randf_range(1.2,2.4))
	for k in 8: hang(g,Vector3(9.5,3.1,rng.randf_range(-6,6)),rng.randf_range(1.2,2.4))
	# A high vault, hanging root canopy, cold mineral shelves and spore clusters.
	for i in 19:
		var x:float=-29.0+i*3.18
		var pts:Array=[]
		for j in 10:
			var z:float=-18.0+4.0*j
			pts.append(Vector3(x+1.5*sin(i+j*.64),5.85+sin(j*PI/9.0)*3.5+sin(i*7+j)*.35,z))
		g.blob(Vector3(x,9.8,0),Vector3(5.6,2.7,30),Color(.05,.07,.16),Color(.14,.18,.34),U(0,.03),8)
		rootline(g,pts,.65,.34)
		for j in 6:
			var p:Vector3=pts[rng.randi_range(1,8)]
			var hh:=rng.randf_range(1.2,4.5)
			hang(g,p,hh)
			var tip:=p-Vector3(0,hh,0)
			h.hq(tip,.9,Color(.14,.83,.85)*.5,rng.randf()*5,1)
	for side in [-1,1]:
		for i in 32:
			var px:=rng.randf_range(-25.6,25.6)
			var loc:=Vector3(px,rng.randf_range(.1,4.7),side*16.73)
			var rad:=rng.randf_range(.38,1.9)
			g.blob(loc,Vector3(rad,rad*.92,rad*.65),Color(.08,.08,.2),Color(.21,.31,.52),U(0,.05),7)
			if i%2==0:
				var c:=Color(.34,.81,.77) if i%4==0 else Color(.62,.3,.88)
				var sp:=loc-Vector3(0,0,side*(rad*.5+.12))
				g.dome(sp,Vector3(rad*.72,.34,rad*.76),c,c*.48,U(0,.52),9)
				g.gills(sp,rad*.68,c*.76,c,U(5,.92))
	for i in 64:
		var angle: float = TAU * i / 64.0
		var pos: Vector3 = Vector3(cos(angle) * rng.randf_range(3, 9), rng.randf_range(1.8, 5.5), sin(angle) * rng.randf_range(4.5, 11.0))
		h.hq(pos, 0.07, Color(0.34, 0.86, 0.96) * 0.55, rng.randf() * TAU, 1)
	mi(g,smat)
	mi(h,hmat)
	var m1: B = B.new()
	for k in 34: m1.hq(Vector3(rng.randf_range(-26,26),rng.randf_range(0,3.5),rng.randf_range(-16,16)),0.055,Color(1,.62,.22)*.85,rng.randf()*6.0,rng.randf_range(.5,1.5))
	mi(m1,dmat)
	var m2: B = B.new()
	for k in 34: m2.hq(Vector3(rng.randf_range(-26,26),rng.randf_range(0,3.5),rng.randf_range(-16,16)),0.05,Color(.42,.92,1)*.7,rng.randf()*6.0,rng.randf_range(.5,1.5))
	motes=mi(m2,dmat)
	var ls:Array = [
		[Vector3(-23.0,3.2,-3.4),Color(1,.60,.28),1.3,18.0],
		[Vector3(22.8,2.0,0),Color(1,.65,.25),1.8,8.0],
		[Vector3(-4,7.2,-6.5),Color(0.72,0.80,0.92),1.1,16.0]
	]
	for it in ls:
		var l:=OmniLight3D.new()
		l.position=it[0]
		l.light_color=it[1]
		l.light_energy=it[2]
		l.omni_range=it[3]
		l.shadow_enabled=false
		add_child(l)
		if it[0].z<-5: lamp_c=l
	rim_light = OmniLight3D.new()
	rim_light.light_color = Color(0.66, 0.82, 1.0)
	rim_light.light_energy = 1.7
	rim_light.omni_range = 6.0
	rim_light.shadow_enabled = false
	add_child(rim_light)
	rim_light.position = Vector3(0, 3, 0)
	sync({},Vector2.ZERO,0.0,false,false)

func sync(d:Dictionary,p:Vector2,t:float,sense:bool,lite:bool) -> void:
	if not built: return
	var dt:=clampf(t-last_t,0.0,.1)
	last_t=t
	var cam:Camera3D=get_viewport().get_camera_3d()
	if cam!=null and rim_light!=null:
		var fwd:Vector3=-cam.global_transform.basis.z
		fwd.y=0.0
		if fwd.length()>0.001:
			fwd=fwd.normalized()
			var side:Vector3=fwd.cross(Vector3.UP).normalized()
			rim_light.position=Vector3(p.x,0.0,p.y)-fwd*1.7-side*1.3+Vector3(0,2.3,0)
		rim_light.visible=true
	sense_k=move_toward(sense_k,1.0 if sense else 0.0,dt*3.0)
	smat.set_shader_parameter("pl",Vector3(p.x,.5,p.y))
	smat.set_shader_parameter("sense",sense_k)
	for m in [hmat,dmat,wmat]: m.set_shader_parameter("boost",1.0+sense_k*.7)
	gate_k=move_toward(gate_k,1.0 if d.get("opened",false) else 0.0,dt*.8)
	gate.visible=gate_k<.99
	gate.position=Vector3(sin(t*45.0)*.03*gate_k*(1.0-gate_k)*4.0,-gate_k*2.8,0)
	rubble.visible=gate_k>.02
	rubble.scale=Vector3(1,gate_k,1)
	var fx:bool=d.get("fixed",false)
	root_b.visible=not fx
	root_f.visible=fx
	var hv:float=d.get("harvest",0.0)
	for i in farm.size():
		var s:=lerpf(1.0,.18,smoothstep(farm_th[i],farm_th[i]+.35,hv))
		farm[i].scale=Vector3(s,s,s)
	var hs:=smoothstep(.45,.8,hv)
	heap.visible=hs>.01
	heap.scale=Vector3(hs,hs,hs)
	var vs:String=str(d.get("vent","none"))
	for i in 2:
		vseal[i].visible=vs=="sealed"
		vfx[i].visible=vs=="open" and not lite
	motes.visible=not lite
	lamp_c.visible=not lite
