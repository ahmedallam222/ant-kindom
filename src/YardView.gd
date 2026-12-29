extends Node3D
const Motion=preload('res://src/Motion.gd')
# Z5 scrap yard visuals. build(land) once, sync(s,t) every frame. Everything here is a child of this node.
const Y=preload('res://src/Yard.gd')
const Critter=preload('res://src/Critter.gd')
const FADE:="""float cd=length(CAMERA_POSITION_WORLD-wp);float fd=smoothstep(1.1,4.0,cd);float dt_=fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));if(fd<dt_)discard;"""
const METAL_SH:="""shader_type spatial;render_mode cull_disabled;
uniform float dark=0.;varying vec3 wp;varying vec3 wn;
float hs(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);}
void fragment(){FADE
vec3 V=normalize(CAMERA_POSITION_WORLD-wp);vec3 N=normalize(wn);if(!FRONT_FACING)N=-N;
float rid=sin(wp.x*18.+wp.z*7.)*.12*(1.-COLOR.a);N=normalize(N+vec3(rid,0.,rid*.5));
vec3 R=reflect(-V,N);float h=R.y*.5+.5;vec3 warm=vec3(1.,.58,.27);vec3 teal=vec3(.06,.44,.5);
vec3 env=mix(teal*.6,warm*.95,smoothstep(.34,.9,h))+vec3(1.,.62,.3)*pow(max(dot(R,normalize(vec3(-.45,.6,-.65))),0.),22.)*2.4;
float rs=hs(floor(wp.xz*3.+wp.y*2.))*.4+.6*hs(floor(wp.xz*.9+wp.y*.7));
vec3 b=COLOR.rgb*mix(.9,1.08,rs);float f=pow(1.-clamp(dot(N,V),0.,1.),3.);
ALBEDO=b*.6;ROUGHNESS=.4;SPECULAR=.35;
EMISSION=(env*b*(.1+.55*COLOR.a)+teal*f*.28+warm*f*.1*COLOR.a)*(1.-dark*.72);}"""
const GLASS_SH:="""shader_type spatial;render_mode blend_mix,cull_disabled,depth_draw_never;
uniform float dark=0.;varying vec3 wp;varying vec3 wn;
float hs(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);}
void fragment(){vec3 V=normalize(CAMERA_POSITION_WORLD-wp);vec3 N=normalize(wn);if(!FRONT_FACING)N=-N;
float cd=length(CAMERA_POSITION_WORLD-wp);float fd=smoothstep(.8,3.4,cd);
float fr=pow(1.-clamp(dot(N,V),0.,1.),2.2);vec2 c=wp.xz*2.6+wp.y*1.9;vec2 id=floor(c);vec2 f=fract(c);float h=hs(id);vec2 e=min(f,1.-f);
float crack=smoothstep(.04,0.,min(e.x,e.y)+(h-.5)*.03)*step(.5,h);
vec3 rb=.5+.5*cos(6.28318*(fr*1.3+h*.4+vec3(0.,.33,.67)));
ALBEDO=COLOR.rgb*.3;ALPHA=clamp(.06+fr*.30+crack*.22,0.,.46)*fd;ROUGHNESS=.10;SPECULAR=.60;
EMISSION=(rb*fr*.20+vec3(1.)*crack*.12+COLOR.rgb*.05)*(1.-dark*.6);}"""
const GLOW_SH:="""shader_type spatial;render_mode unshaded,cull_disabled;
uniform float pulse=1.;varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){ALBEDO=COLOR.rgb*(1.15+.35*sin(TIME*2.7+wp.x*5.+wp.z*3.)*COLOR.a)*pulse;}"""
const GROUND_SH:="""shader_type spatial;uniform float flood=0.;uniform float dark=0.;varying vec3 wp;
float hs(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
float nz(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hs(i),hs(i+vec2(1,0)),f.x),mix(hs(i+vec2(0,1)),hs(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){return nz(p)*.5+nz(p*2.1)*.27+nz(p*4.3)*.14+nz(p*8.7)*.09;}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){vec2 q=wp.xz;float n=fbm(q*.8);float n2=fbm(q*5.+3.);
vec3 c=mix(vec3(.11,.09,.085),vec3(.25,.19,.15),n);c=mix(c,vec3(.04,.12,.14),smoothstep(.55,.25,n)*.65);
c+=step(.975,hs(floor(q*30.)))*.1*vec3(.9,.8,.7);c*=.82+.3*n2;
float oil=smoothstep(.6,.72,fbm(q*.33+9.));vec3 rb=.5+.5*cos(6.28318*(fbm(q*2.)*1.6+vec3(0.,.33,.67)));c=mix(c,c*.5+rb*.07,oil*.6);
float lane=exp(-pow(q.x/1.5,2.))*step(0.,q.y)+exp(-pow(q.y/1.4,2.))*step(0.,abs(q.x));c=mix(c,c*.62+vec3(.05,.03,.0),clamp(lane,0.,1.)*.55*(1.-n2*.4));
float pud=smoothstep(6.6,3.2,distance(q,vec2(6.,6.)))*flood;c*=1.-pud*.5;
c*=mix(vec3(1.,.94,.88),vec3(.5,.62,.9),dark*.8)*(1.-dark*.45);
c=mix(c,vec3(.17,.13,.11),smoothstep(24.,40.,length(q)));ALBEDO=c;ROUGHNESS=mix(.95,.22,pud);SPECULAR=.3;EMISSION=c*.02;}"""
const WATER_SH:="""shader_type spatial;render_mode blend_mix,depth_draw_never,cull_disabled;uniform float flood=0.;varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){vec2 q=wp.xz-vec2(6.,6.);float r=length(q);float edge=6.4+sin(atan(q.y,q.x)*5.+TIME*.4)*.35;if(r>edge)discard;
float rip=0.;vec2 g=wp.xz*1.5;vec2 id=floor(g);vec2 f=fract(g)-.5;float h=fract(sin(dot(id,vec2(12.9,78.2)))*4375.5);float ph=fract(TIME*.8+h);
rip=smoothstep(.05,0.,abs(length(f)-ph*.5))*(1.-ph);
vec3 col=mix(vec3(.12,.32,.3),vec3(.03,.2,.28),smoothstep(5.,0.,r));
ALBEDO=col;ROUGHNESS=.08;SPECULAR=.7;ALPHA=clamp(flood*1.5,0.,1.)*.78*(1.-smoothstep(edge-1.,edge,r)*.9);
EMISSION=col*.12+vec3(.8,.9,1.)*rip*.5+vec3(1.,.6,.3)*pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.)*.35;}"""
const SPOT_SH:="""shader_type spatial;render_mode unshaded,blend_add,depth_draw_never,cull_disabled;
uniform float hot=1.;uniform float ring=0.;uniform vec3 col=vec3(1.,.62,.2);
void fragment(){vec2 p=UV*2.-1.;float r=length(p);float core=smoothstep(1.,0.,r);float wob=.5+.5*sin(TIME*3.+atan(p.y,p.x)*5.);
float edge=smoothstep(.07,0.,abs(r-.8+.04*wob));float body=pow(core,1.7)*hot;float rg=smoothstep(.05,0.,abs(r-.9))*ring;
vec3 rain=.5+.5*cos(6.28318*(r*1.1-TIME*.15+vec3(0.,.33,.67)));
vec3 c=col*body*1.7+rain*edge*.7*hot+vec3(.7,.9,1.)*rg+vec3(.25,.75,.85)*edge*(1.-hot)*.5*(1.-ring);
ALBEDO=c;ALPHA=clamp(max(max(c.r,c.g),c.b),0.,1.);}"""
const SHAFT_SH:="""shader_type spatial;render_mode unshaded,blend_add,depth_draw_never,cull_disabled;uniform vec3 col=vec3(1.,.7,.4);uniform float amt=.2;
void fragment(){float x=1.-abs(UV.x*2.-1.);float y=smoothstep(0.,.3,UV.y)*(1.-UV.y);float n=.6+.4*sin(UV.x*22.+TIME*.6)*sin(UV.y*5.-TIME*.3);
float a=x*x*y*n*amt;ALBEDO=col*a;ALPHA=clamp(a*3.,0.,1.);}"""
const TRAIL_SH:="""shader_type spatial;render_mode unshaded,blend_add,depth_draw_never,cull_disabled;
void fragment(){float u=UV.x*16.-TIME*1.1;float f=fract(u);float chev=smoothstep(.14,0.,abs((UV.y-.5)*.9-(.5-f)*.6)-.04)*step(f,.5);
float dotv=smoothstep(.25,0.,length(vec2(f-.25,(UV.y-.5)*1.4)));float a=max(chev,dotv)*(.55+.45*sin(TIME*3.-UV.x*10.));
ALBEDO=vec3(1.,.66,.18)*a*1.4;ALPHA=clamp(a,0.,1.);}"""
const DOME_SH:="""shader_type spatial;render_mode unshaded,cull_front,depth_draw_never,fog_disabled;
uniform vec3 sun=vec3(.4,.5,.7);uniform float dark=0.;varying vec3 dir;
float hs(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
float nz(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hs(i),hs(i+vec2(1,0)),f.x),mix(hs(i+vec2(0,1)),hs(i+vec2(1,1)),f.x),f.y);}
void vertex(){dir=normalize(VERTEX);}
void fragment(){vec3 d=normalize(dir);float h=d.y;
vec3 hor=vec3(.62,.36,.22);vec3 mid=vec3(.05,.32,.4);vec3 top=vec3(.012,.09,.17);
vec3 c=mix(hor,mid,smoothstep(-.02,.14,h));c=mix(c,top,smoothstep(.2,.9,h));
c=mix(vec3(.17,.13,.11),c,smoothstep(-.12,.0,h));
float sd=max(dot(d,normalize(sun)),0.);c+=vec3(1.,.72,.4)*(pow(sd,40.)*.55+pow(sd,600.)*3.);
vec2 cp=d.xz/(d.y+.35)*1.6+vec2(TIME*.01,0.);float cl=smoothstep(.5,.8,nz(cp*2.)*.6+nz(cp*5.)*.4)*smoothstep(0.,.25,h);c=mix(c,vec3(.95,.6,.4)*(.7+.5*sd),cl*.45);
vec3 ng=mix(vec3(.02,.04,.09),vec3(.1,.07,.1),smoothstep(0.,.3,1.-h));ng+=step(.995,hs(floor(d.xz/(d.y+1.1)*90.)))*smoothstep(.1,.5,h);
c=mix(c,ng,dark);ALBEDO=c;}"""

class MB:
	var P:=PackedVector3Array()
	var N:=PackedVector3Array()
	var C:=PackedColorArray()
	var U:=PackedVector2Array()
	var I:=PackedInt32Array()
	var rs:=RandomNumberGenerator.new()
	var shine:=0.5
	func _init(sd:int=1) -> void: rs.seed=sd
	func dim(c:Color,k:float) -> Color: return Color(c.r*k,c.g*k,c.b*k,c.a)
	func vary(c:Color,k:float=0.12) -> Color:
		var f:=1.0+(rs.randf()-0.5)*2.0*k
		return Color(c.r*f,c.g*f,c.b*f,c.a)
	func trin(a:Vector3,b:Vector3,c:Vector3,na:Vector3,nb:Vector3,nc:Vector3,col:Color) -> void:
		if (b-a).cross(c-a).dot(na+nb+nc)<0.0:
			var t:=b
			b=c
			c=t
			var tn:=nb
			nb=nc
			nc=tn
		var base:=P.size()
		P.append_array([a,c,b])
		N.append_array([na,nc,nb])
		for i in 3: C.append(Color(col.r,col.g,col.b,shine))
		U.append_array([Vector2(a.x,a.z),Vector2(c.x,c.z),Vector2(b.x,b.z)])
		I.append_array([base,base+1,base+2])
	func tri(a:Vector3,b:Vector3,c:Vector3,col:Color,hint:Vector3) -> void:
		var n:=(b-a).cross(c-a).normalized()
		if n.dot(hint)<0.0: n=-n
		trin(a,b,c,n,n,n,col)
	func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,hint:Vector3) -> void:
		tri(a,b,c,col,hint)
		tri(a,c,d,col,hint)
	func box(c:Vector3,h:Vector3,bs:Basis,col:Color) -> void:
		var k:Array[Vector3]=[]
		for i in 8: k.append(c+bs*Vector3(h.x*(1.0 if i&1 else -1.0),h.y*(1.0 if i&2 else -1.0),h.z*(1.0 if i&4 else -1.0)))
		for f:Array in [[0,1,3,2],[4,5,7,6],[0,1,5,4],[2,3,7,6],[0,2,6,4],[1,3,7,5]]:
			var mid:=(k[f[0]]+k[f[2]])*0.5
			quad(k[f[0]],k[f[1]],k[f[2]],k[f[3]],vary(col,0.05),mid-c)
	func cyl(c:Vector3,bs:Basis,r:float,h:float,seg:int,col:Color,r2:float=-1.0,caps:bool=true) -> void:
		var rt:=r if r2<0.0 else r2
		for i in seg:
			var a0:=TAU*i/seg
			var a1:=TAU*(i+1)/seg
			var d0:=bs*Vector3(cos(a0),0,sin(a0))
			var d1:=bs*Vector3(cos(a1),0,sin(a1))
			var up:=bs*Vector3(0,h*0.5,0)
			var b0:=c-up+d0*r
			var b1:=c-up+d1*r
			var t0:=c+up+d0*rt
			var t1:=c+up+d1*rt
			trin(b0,b1,t1,d0,d1,d1,col)
			trin(b0,t1,t0,d0,d1,d0,col)
			if caps:
				trin(c+up,t0,t1,bs.y,bs.y,bs.y,col)
				trin(c-up,b0,b1,-bs.y,-bs.y,-bs.y,dim(col,0.8))
	func gear(c:Vector3,bs:Basis,r:float,depth:float,teeth:int,col:Color) -> void:
		var step:=TAU/teeth
		var prof:Array[Vector2]=[]
		for k in teeth:
			var a:=k*step
			prof.append(Vector2.from_angle(a)*r*0.8)
			prof.append(Vector2.from_angle(a+0.16*step)*r)
			prof.append(Vector2.from_angle(a+0.5*step)*r)
			prof.append(Vector2.from_angle(a+0.68*step)*r*0.8)
		var ri:=r*0.55
		var n:=prof.size()
		var z:=depth*0.5
		for i in n:
			var j:=(i+1)%n
			var a:=prof[i]
			var b:=prof[j]
			var ai:=a.normalized()*ri
			var bi:=b.normalized()*ri
			for s in [-1.0,1.0]:
				var zz:float=s*z
				quad(c+bs*Vector3(a.x,a.y,zz),c+bs*Vector3(b.x,b.y,zz),c+bs*Vector3(bi.x,bi.y,zz),c+bs*Vector3(ai.x,ai.y,zz),vary(col,0.06),bs*Vector3(0,0,s))
			quad(c+bs*Vector3(a.x,a.y,-z),c+bs*Vector3(b.x,b.y,-z),c+bs*Vector3(b.x,b.y,z),c+bs*Vector3(a.x,a.y,z),dim(col,0.85),bs*Vector3(a.x+b.x,a.y+b.y,0))
			quad(c+bs*Vector3(ai.x,ai.y,-z),c+bs*Vector3(bi.x,bi.y,-z),c+bs*Vector3(bi.x,bi.y,z),c+bs*Vector3(ai.x,ai.y,z),dim(col,0.6),bs*Vector3(-ai.x-bi.x,-ai.y-bi.y,0))
		for k in 5:
			box(c,Vector3(ri*0.92,depth*0.2,depth*0.28),bs*Basis(Vector3(0,0,1),k*PI/5.0+0.3),dim(vary(col,0.04),0.9))
		cyl(c,bs*Basis(Vector3(1,0,0),PI/2.0),ri*0.45,depth*1.5,12,dim(col,1.15))
	func tube(c:Vector3,r:float,length:float,segs:int,rings:int,base:Color,bands:Array,dent:float) -> void:
		var g:Array=[]
		for i in rings+1:
			var z:=-length*0.5+length*i/rings
			var row:Array[Vector3]=[]
			for k in segs:
				var a:=TAU*k/segs
				var dn:=dent*(sin(a*3.0+z*1.7)*0.5+sin(a*7.0-z*3.1)*0.3+sin(a*2.0+z*0.8))*0.33
				row.append(c+Vector3(cos(a)*(r+dn),sin(a)*(r+dn),z))
			g.append(row)
		for i in rings:
			var z:=-length*0.5+length*(i+0.5)/rings
			var col:=base
			for b:Array in bands:
				if z>=b[0] and z<=b[1]: col=b[2]
			for k in segs:
				var k2:=(k+1)%segs
				var a:Vector3=g[i][k]
				var b:Vector3=g[i][k2]
				var cc:Vector3=g[i+1][k2]
				var d:Vector3=g[i+1][k]
				var na:=Vector3(a.x-c.x,a.y-c.y,0).normalized()
				var nb:=Vector3(b.x-c.x,b.y-c.y,0).normalized()
				var cc2:=vary(col,0.012)
				trin(a,b,cc,na,nb,nb,cc2)
				trin(a,cc,d,na,nb,na,cc2)
	func mesh() -> ArrayMesh:
		var a:Array=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=P
		a[Mesh.ARRAY_NORMAL]=N
		a[Mesh.ARRAY_COLOR]=C
		a[Mesh.ARRAY_TEX_UV]=U
		a[Mesh.ARRAY_INDEX]=I
		var m:=ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		return m

var v:Variant
var m:Dictionary={}
var n:Dictionary={}
var gears:Array=[]
var last_t:=0.0
var ga:=0.0
var roach_pos:Array[Vector2]=[]
var trader_prev:=Vector2.ZERO
var cover_x:=0.0
var water_mats:Array[ShaderMaterial]=[]
var shared:Array[ShaderMaterial]=[]

func sm(code:String,key:String='') -> ShaderMaterial:
	var r:=ShaderMaterial.new()
	r.shader=Shader.new()
	r.shader.code=code.replace('FADE',FADE)
	if key!='': m[key]=r
	return r

func inst(parent:Node,mesh:Mesh,mat:Material,pos:Vector3=Vector3.ZERO) -> MeshInstance3D:
	var mi:=MeshInstance3D.new()
	mi.mesh=mesh
	mi.material_override=mat
	mi.position=pos
	parent.add_child(mi)
	return mi

func node(parent:Node,key:String,pos:Vector3=Vector3.ZERO) -> Node3D:
	var nd:=Node3D.new()
	nd.position=pos
	parent.add_child(nd)
	n[key]=nd
	return nd

func flat(parent:Node,size:float,mat:Material,pos:Vector3,key:String='') -> MeshInstance3D:
	var q:=PlaneMesh.new()
	q.size=Vector2(size,size)
	var mi:=inst(parent,q,mat,pos)
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if key!='': n[key]=mi
	return mi

func at3(q:Vector2,h:float=0.0) -> Vector3:
	return Vector3(q.x,h,q.y)

func build(land:Variant) -> void:
	for step in build_steps(land): step.call()

# The same build as small steps, so Frontier can prepare the yard over several frames while
# the ant walks up to its gate instead of freezing on the frame she goes through.
func build_steps(land:Variant) -> Array[Callable]:
	if _steps_taken: return []
	_steps_taken=true
	v=land
	return [_make_materials,make_sky,make_ground,make_rim_and_scrap,_make_scrap,make_can,make_glass,make_clock,_make_watch,_make_roaches,make_market,make_misc]

var _steps_taken:=false
func _make_materials() -> void:
	sm(METAL_SH,'metal')
	sm(GLASS_SH,'glass')
	sm(GLOW_SH,'glow')
	sm(GROUND_SH,'ground')
	sm(WATER_SH,'water')
	sm(DOME_SH,'dome')
	sm(TRAIL_SH,'trail')
	for k in ['metal','glass','ground','dome']: shared.append(m[k])

func make_sky() -> void:
	var sp:=SphereMesh.new()
	sp.radius=58.0
	sp.height=116.0
	sp.radial_segments=32
	sp.rings=16
	var d:=inst(self,sp,m.dome)
	d.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.extra_cull_margin=200.0
	var fwd:=Basis.from_euler(Vector3(deg_to_rad(-39.0),deg_to_rad(-41.0),0.0))*Vector3(0,0,-1)
	m.dome.set_shader_parameter('sun',-fwd)

func make_ground() -> void:
	var q:=PlaneMesh.new()
	q.size=Vector2(130,110)
	var g:=inst(self,q,m.ground,Vector3(0,0.01,0))
	g.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var w:=PlaneMesh.new()
	w.size=Vector2(14,14)
	var wm:=inst(self,w,m.water,Vector3(Y.PUD.x,0.05,Y.PUD.y))
	wm.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.water=wm

func make_rim_and_scrap() -> void:
	var b:=MB.new(11)
	_rim=b
	var wood:=Color('6b4a2e')
	var tin:=Color('7c8a86')
	var rust:=Color('9a4a22')
	var pal:Array[Color]=[wood,tin,rust,Color('3f6b6a'),Color('b9873a')]
	for side in 4:
		var count:=26 if side<2 else 38
		for i in count:
			var f:=(float(i)+b.rs.randf())/count
			var pos:=Vector3.ZERO
			if side==0: pos=Vector3(-24.6-b.rs.randf()*1.2,0,lerpf(-18.0,18.0,f))
			elif side==1: pos=Vector3(24.6+b.rs.randf()*1.2,0,lerpf(-18.0,18.0,f))
			elif side==2: pos=Vector3(lerpf(-24.0,24.0,f),0,-17.0-b.rs.randf()*1.4)
			else: pos=Vector3(lerpf(-24.0,24.0,f),0,17.0+b.rs.randf()*1.4)
			if (side<2 and absf(pos.z)<3.6) or (side==3 and absf(pos.x)<3.6): continue
			var hgt:=0.5+b.rs.randf()*0.9
			var bs:=Basis.from_euler(Vector3((b.rs.randf()-0.5)*0.3,b.rs.randf()*PI,(b.rs.randf()-0.5)*0.4))
			b.box(pos+Vector3(0,hgt*0.45,0),Vector3(0.12+b.rs.randf()*0.4,hgt*0.5,0.05+b.rs.randf()*0.08),bs,b.vary(pal[b.rs.randi()%pal.size()],0.15))
var _rim:MB
# Scattered scrap on the same builder (second step). The eight tyre stacks that used to follow
# were added to the builder after its mesh was taken, so they were never drawn: dropped.
func _make_scrap() -> void:
	var b:MB=_rim
	_rim=null
	var fresh:=Y.make() # resolve only reads it; one copy instead of 150 fresh yard states
	for i in 150:
		var q:=Vector2(b.rs.randf_range(-22.5,22.5),b.rs.randf_range(-15.5,15.5))
		if Y.resolve(fresh,q).distance_to(q)>0.01 or q.distance_to(Y.EXIT_G)<2.6 or absf(q.x)>19.8 and absf(q.y)<2.6: continue
		var kind:=b.rs.randi()%4
		if kind==0: b.cyl(Vector3(q.x,0.08,q.y),Basis.from_euler(Vector3(b.rs.randf()*0.4,0,b.rs.randf()*0.4)),0.17,0.14,6,Color('8e8a7c'),-1.0)
		elif kind==1: b.cyl(Vector3(q.x,0.04,q.y),Basis.IDENTITY,0.3,0.05,14,b.vary(Color('b8742f'),0.2))
		elif kind==2: b.box(Vector3(q.x,0.1,q.y),Vector3(0.22,0.1,0.14),Basis.from_euler(Vector3(0,b.rs.randf()*PI,0)),b.vary(Color('5f6a68'),0.2))
		else: b.cyl(Vector3(q.x,0.17,q.y),Basis.from_euler(Vector3(0,0,PI/2.0)).rotated(Vector3.UP,b.rs.randf()*PI),0.12,0.7,8,Color('4b7a7a'))
	var me:=inst(self,b.mesh(),m.metal)
	me.name='ScrapRim'

func make_can() -> void:
	var root:=node(self,'can')
	var piv:=node(root,'can_piv',Vector3(0,1.7,0))
	var b:=MB.new(4)
	b.shine=0.85
	b.tube(Vector3.ZERO,1.7,4.2,40,14,Color('b9c2bd'),[[-2.2,-1.9,Color('e8d9b7')],[-1.5,1.4,Color('c0452a')],[-0.35,0.45,Color('f0e2c0')],[1.4,2.0,Color('9aa6a2')]],0.07)
	b.tube(Vector3.ZERO,1.62,4.12,40,6,Color('7a5638'),[],0.02)
	b.cyl(Vector3(0,0,-2.1),Basis(Vector3(1,0,0),PI/2.0),1.68,0.1,36,Color('aeb8b4'))
	b.cyl(Vector3(0,0,2.1),Basis(Vector3(1,0,0),PI/2.0),1.78,0.14,40,Color('e9eeea'),1.78,false)
	for k in 3:
		b.cyl(Vector3(0,0,-0.9+k*0.9),Basis(Vector3(1,0,0),PI/2.0),1.74,0.05,40,Color('f2ead0'),1.74,false)
	b.box(Vector3(0,1.78,0.05),Vector3(0.5,0.015,0.7),Basis.IDENTITY,Color('1d6b6b'))
	for i in 7:
		b.box(Vector3(-0.4+i*0.14,1.79,-1.15),Vector3(0.035,0.015,0.2+b.rs.randf()*0.15),Basis.IDENTITY,Color('3a1b10'))
	b.box(Vector3(0,-1.35,0.0),Vector3(0.95,0.1,1.75),Basis.IDENTITY,Color('5c4a3a'))
	for i in 11:
		var hx:=b.rs.randf_range(-1.2,1.2)
		var hz:=b.rs.randf_range(-1.7,1.5)
		var hh:=b.rs.randf_range(0.25,0.9)
		b.box(Vector3(hx,-1.23+hh,hz),Vector3(0.17,hh,0.17),Basis.from_euler(Vector3(0,b.rs.randf()*0.4,0)),b.vary(Color('d29a62'),0.15))
	b.box(Vector3(0,-0.35,-1.95),Vector3(1.4,0.55,0.1),Basis.IDENTITY,Color('6d5240'))
	var shell:=inst(piv,b.mesh(),m.metal)
	var g:=MB.new(5)
	for i in 5:
		var a:=-0.95+i*0.42
		g.cyl(Vector3(sin(a)*1.745,cos(a)*1.745,0.9-i*0.55+(i%2)*0.9),Basis(Vector3(1,0,0),0.0).rotated(Vector3(0,0,1),-a),0.15,0.05,10,Color('6fffe0') if i%2 else Color('ffc96a'))
	for i in 16:
		var hx:=g.rs.randf_range(-1.25,1.25)
		var hz:=g.rs.randf_range(-1.6,1.4)
		g.box(Vector3(hx,-1.0,hz),Vector3(0.025,0.03,0.025),Basis.IDENTITY,Color('ffd88a'))
	n.can_windows=inst(piv,g.mesh(),m.glow)
	var l:=OmniLight3D.new()
	l.light_color=Color('ffb866')
	l.omni_range=5.5
	l.light_energy=1.5
	l.position=Vector3(0,-0.3,0.8)
	l.shadow_enabled=false
	piv.add_child(l)
	n.can_light=l
	var tb:=MB.new(6)
	tb.cyl(Vector3.ZERO,Basis.IDENTITY,0.05,1.0,6,Color('d8d0b8'))
	n.thread=inst(root,tb.mesh(),m.metal)
	n.bell=v.orb(root,Vector3.ZERO,Vector3(0.28,0.3,0.28),'ffd277',0.9)
	var ring:=flat(self,5.2,sm(SPOT_SH),Vector3(0,0.06,0),'can_ring')
	ring.material_override.set_shader_parameter('ring',1.0)
	ring.material_override.set_shader_parameter('hot',0.0)
	var dust:=CPUParticles3D.new()
	dust.amount=36
	dust.lifetime=2.2
	dust.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents=Vector3(1.7,0.1,2.0)
	dust.direction=Vector3(0,1,0)
	dust.spread=50.0
	dust.initial_velocity_min=0.3
	dust.initial_velocity_max=1.0
	dust.gravity=Vector3(0,-0.2,0)
	dust.scale_amount_min=0.4
	dust.scale_amount_max=0.9
	dust.emitting=false
	dust.mesh=blob('caa070',0.0)
	piv.add_child(dust)
	n.shake_dust=dust
	var res:=node(root,'residents')
	for i in 4:
		var r:MeshInstance3D=v.orb(res,Vector3.ZERO,Vector3(0.14,0.2,0.14),'7fffe0',1.0)
		r.name='r'+str(i)

func make_glass() -> void:
	var b:=MB.new(9)
	var cols:Array[Color]=[Color('6fe0c4'),Color('d8f0ff'),Color('ffbf6a'),Color('8fcaff')]
	for k in range(3,9):
		var r:Rect2=Y.BOX[k]
		var along_x:bool=r.size.x>r.size.y
		var len:float=maxf(r.size.x,r.size.y)
		var cnt:=maxi(3,int(len/0.8))
		for i in cnt:
			var f0:=r.position+(Vector2(len*i/cnt,0) if along_x else Vector2(0,len*i/cnt))
			var w:=len/cnt
			var hh:=0.4+b.rs.randf()*0.4
			var ctr:=f0+(Vector2(w*0.5,r.size.y*0.5) if along_x else Vector2(r.size.x*0.5,w*0.5))
			var tilt:=Vector3((b.rs.randf()-0.5)*0.12 if along_x else 0.0,0.0,0.0 if along_x else (b.rs.randf()-0.5)*0.12)
			var half:=Vector3(w*0.5,hh*0.5,r.size.y*0.5) if along_x else Vector3(r.size.x*0.5,hh*0.5,w*0.5)
			b.box(Vector3(ctr.x,hh*0.5,ctr.y),half,Basis.from_euler(tilt),b.vary(cols[(k+i)%4],0.1))
	for k in range(1,7):
		var o:Vector3=Y.CIRC[k]
		for j in 3:
			var ang:=j*2.1+k
			var base:=Vector3(o.x+cos(ang)*0.22,0,o.y+sin(ang)*0.22)
			var tip:=base+Vector3((b.rs.randf()-0.5)*0.35,0.5+b.rs.randf()*0.4,(b.rs.randf()-0.5)*0.35)
			var side:=Vector3(-sin(ang),0,cos(ang))*o.z*0.7
			b.tri(base-side,base+side,tip,cols[(k+j)%4],Vector3(cos(ang),0.2,sin(ang)))
			b.tri(base-side,base+side,tip,cols[(k+j)%4],Vector3(-cos(ang),0.2,-sin(ang)))
	inst(self,b.mesh(),m.glass)
	var p:=MB.new(3)
	p.cyl(Vector3.ZERO,Basis.IDENTITY,0.55,1.7,3,Color('b9fff2'),0.55,true)
	var prism:=inst(self,p.mesh(),m.glass,Vector3(Y.CORE.x,1.4,Y.CORE.y))
	n.prism=prism
	var base:=MB.new(2)
	base.cyl(Vector3(Y.CORE.x,0.25,Y.CORE.y),Basis.IDENTITY,0.8,0.5,10,Color('4a5a58'),0.65)
	inst(self,base.mesh(),m.metal)
	var gl:=MB.new(8)
	for k in 3:
		var a:=k*TAU/3.0+0.4
		var col:Color=[Color('ff7a3a'),Color('ffe36a'),Color('5fe8ff')][k]
		var c0:=Vector3(Y.CORE.x,1.4,Y.CORE.y)
		var dir:=Vector3(cos(a),0,sin(a))
		gl.quad(c0+dir*0.5+Vector3(0,0.05,0),c0+dir*3.2+Vector3(0,0.12,0),c0+dir*3.2-Vector3(0,0.12,0),c0+dir*0.5-Vector3(0,0.05,0),col,Vector3.UP)
		gl.quad(c0+dir*0.5+Vector3(0,0.05,0),c0+dir*3.2+Vector3(0,0.12,0),c0+dir*3.2-Vector3(0,0.12,0),c0+dir*0.5-Vector3(0,0.05,0),col,Vector3.DOWN)
	n.beams=inst(self,gl.mesh(),m.glow)
	var pb:=MB.new(7)
	for k in 3:
		pb.box(Vector3(0,0.7,k*0.03),Vector3(0.7,0.7,0.025),Basis.from_euler(Vector3((k-1)*0.05,(k-1)*0.04,0)),Color('ead9ae'))
	n.paper=inst(self,pb.mesh(),m.metal,Vector3(13.1,0,-6.5))
	var pc:=MB.new(7)
	pc.box(Vector3(-0.42,0.5,0.28),Vector3(0.34,0.5,0.025),Basis.from_euler(Vector3(-0.9,0.0,0.0)),Color('ead9ae'))
	pc.box(Vector3(0.42,0.5,0.28),Vector3(0.34,0.5,0.025),Basis.from_euler(Vector3(-0.9,0.0,0.0)),Color('d9c698'))
	n.paper_cut=inst(self,pc.mesh(),m.metal,Vector3(13.1,0,-6.5))
	var cv:=MB.new(12)
	cv.cyl(Vector3(0,0.85,0),Basis.IDENTITY,0.06,1.7,6,Color('6a4b2e'))
	n.cover_post=inst(self,cv.mesh(),m.metal,Vector3(Y.COVER.x,0,Y.COVER.y))
	var leaf:=MB.new(13)
	leaf.box(Vector3(0,1.95,0),Vector3(1.05,0.02,0.75),Basis.from_euler(Vector3(0.1,0.0,0.15)),Color('3f8f4a'))
	leaf.box(Vector3(0,1.9,0),Vector3(0.9,0.015,0.04),Basis.IDENTITY,Color('2c6a38'))
	n.cover_leaf=inst(self,leaf.mesh(),m.metal,Vector3(Y.COVER.x,0,Y.COVER.y))
	for k in 6:
		var sp:=sm(SPOT_SH)
		sp.set_shader_parameter('ring',1.0 if k>=3 else 0.0)
		flat(self,3.2,sp,Vector3(0,0.07+k*0.002,0),'spot'+str(k))
	var shaft:=sm(SHAFT_SH)
	for k in 2:
		var q:=QuadMesh.new()
		q.size=Vector2(2.6,9.0)
		var sh:=inst(self,q,shaft,Vector3(11.5+k*5.0,4.5,-9.0+k*2.2))
		sh.rotation_degrees=Vector3(0,40+k*30,-18)
		sh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pl:=OmniLight3D.new()
	pl.light_color=Color('ffd0a0')
	pl.omni_range=6.0
	pl.light_energy=0.9
	pl.position=Vector3(Y.CORE.x,2.4,Y.CORE.y)
	add_child(pl)

func make_clock() -> void:
	var b:=MB.new(14)
	var sheet:=Color('86695a')
	for k in 3:
		var r:Rect2=Y.BOX[k]
		for i in int(r.size.x/0.45):
			b.box(Vector3(r.position.x+0.22+i*0.45,1.5,r.position.y+0.25),Vector3(0.23,1.5+b.rs.randf()*0.1,0.25),Basis.from_euler(Vector3(0,0,(b.rs.randf()-0.5)*0.02)),b.vary(Color('7b8a82') if (i+k)%3 else sheet,0.12))
	for px in [-13.6,-12.6,-10.8,-8.2]:
		b.box(Vector3(px,2.3,-3.4),Vector3(0.12,2.2,0.32),Basis.IDENTITY,Color('4c5651'))
	b.box(Vector3(-13.1,2.5,-3.4),Vector3(0.62,0.1,0.32),Basis.IDENTITY,Color('4c5651'))
	b.box(Vector3(-9.5,4.5,-3.4),Vector3(1.75,0.12,0.32),Basis.IDENTITY,Color('4c5651'))
	b.box(Vector3(Y.LEVER.x,0.35,Y.LEVER.y),Vector3(0.3,0.35,0.3),Basis.IDENTITY,Color('5b4636'))
	b.box(Vector3(Y.HATCH.x+0.2,0.05,Y.HATCH.y),Vector3(0.7,0.04,0.6),Basis.IDENTITY,Color('3d2b1c'))
	inst(self,b.mesh(),m.metal)
	var hb:=MB.new(15)
	hb.box(Vector3(0,1.15,0),Vector3(0.5,1.15,0.22),Basis.IDENTITY,Color('6a4a2f'))
	n.hatch=inst(self,hb.mesh(),m.metal,Vector3(-13.1,0,-3.4))
	var lv:=MB.new(16)
	lv.box(Vector3(0,0.55,0),Vector3(0.05,0.55,0.05),Basis.IDENTITY,Color('d8b070'))
	lv.cyl(Vector3(0,1.1,0),Basis.IDENTITY,0.13,0.14,10,Color('c43a2e'))
	n.lever=inst(self,lv.mesh(),m.metal,Vector3(Y.LEVER.x,0.7,Y.LEVER.y))
	var specs:=[[Vector3(-9.5,2.25,-3.4),Basis.IDENTITY,1.5,0.5,18,Color('c8873a'),1.0],[Vector3(-7.0,2.35,-3.95),Basis.IDENTITY,0.95,0.45,11,Color('4f9a92'),-1.6],[Vector3(Y.TOOTH.x,0.22,Y.TOOTH.y),Basis(Vector3(1,0,0),PI/2.0),0.95,0.3,10,Color('d9a24a'),1.0]]
	for sp in specs:
		var gb:=MB.new(20)
		gb.gear(Vector3.ZERO,Basis.IDENTITY,sp[2],sp[3],sp[4],sp[5])
		var pv:=node(self,'g'+str(gears.size()),sp[0])
		pv.basis=sp[1]
		inst(pv,gb.mesh(),m.metal)
		gears.append([pv,sp[6],sp[1]])
	var jam:MeshInstance3D=v.orb(self,Vector3(Y.TOOTH.x+0.75,0.35,Y.TOOTH.y),Vector3(0.28,0.28,0.28),'ff5a2a',1.4)
	n.jam=jam

func _make_watch() -> void:
	var w:=node(self,'watch',Vector3(Y.WATCH.x,0.0,Y.WATCH.y))
	w.rotation.x=deg_to_rad(58.0)
	w.position.y=2.5
	var wb:=MB.new(30)
	wb.shine=0.9
	var flat_x:=Basis.IDENTITY
	wb.cyl(Vector3(0,0,0),flat_x,2.7,0.5,48,Color('c98a46'),2.62)
	for k in 40:
		var a:=k*TAU/40.0
		wb.box(Vector3(sin(a)*2.62,0.3,-cos(a)*2.62),Vector3(0.2,0.09,0.09),Basis(Vector3(0,1,0),-a),Color('f2c26c'))
	wb.cyl(Vector3(0,0.27,0),flat_x,2.45,0.04,48,Color('f3ead0'))
	wb.cyl(Vector3(0,0.3,0),flat_x,0.14,0.14,10,Color('b9873a'))
	for k in 60:
		var a:=k*TAU/60.0
		var big:=k%5==0
		wb.box(Vector3(sin(a)*2.32,0.31,-cos(a)*2.32),Vector3(0.025 if not big else 0.05,0.02,0.1 if not big else 0.2),Basis(Vector3(0,1,0),-a),Color('3b2418'))
	var hour:=deg_to_rad(305.0)
	var minute:=deg_to_rad(60.0)
	wb.box(Vector3(sin(hour)*0.55,0.33,-cos(hour)*0.55),Vector3(0.08,0.02,0.6),Basis(Vector3(0,1,0),-hour),Color('231510'))
	wb.box(Vector3(sin(minute)*0.9,0.34,-cos(minute)*0.9),Vector3(0.06,0.02,0.95),Basis(Vector3(0,1,0),-minute),Color('231510'))
	wb.cyl(Vector3(0,0.3,1.05),flat_x,0.62,0.04,24,Color('d8c690'))
	wb.cyl(Vector3(0,0.5,-3.05),Basis(Vector3(1,0,0),PI/2.0),0.28,0.5,12,Color('f2c26c'))
	for k in 18:
		var a:=k*TAU/18.0
		wb.box(Vector3(sin(a)*0.52,0.5,-3.8+cos(a)*0.52),Vector3(0.07,0.07,0.07),Basis(Vector3(0,1,0),a),Color('e0a850'))
	inst(w,wb.mesh(),m.metal)
	var dome:=SphereMesh.new()
	dome.radius=2.45
	dome.height=0.9
	dome.is_hemisphere=true
	var gdome:=inst(w,dome,m.glass,Vector3(0,0.3,0))
	gdome.scale=Vector3(1,0.8,1)
	var num:=node(w,'nums')
	for k in 12:
		var a:=(k+1)*TAU/12.0
		var lb:=Label3D.new()
		lb.text=str(k+1)
		lb.font_size=96
		lb.pixel_size=0.0058
		lb.modulate=Color('2a160c')
		lb.outline_size=6
		lb.outline_modulate=Color('f2dca0')
		lb.shaded=false
		lb.double_sided=false
		lb.rotation.x=-PI/2.0
		lb.position=Vector3(sin(a)*1.92,0.34,-cos(a)*1.92)
		num.add_child(lb)
	var wg:=[[Vector3(-0.75,0.4,1.55),0.58,8,Color('c98a46'),1.0],[Vector3(0.2,0.4,1.55),0.42,6,Color('5ba49a'),-1.4],[Vector3(0.85,0.4,1.85),0.32,6,Color('d9a24a'),1.4]]
	for sp in wg:
		var gb:=MB.new(21)
		gb.gear(Vector3.ZERO,Basis(Vector3(1,0,0),-PI/2.0),sp[1],0.14,sp[2],sp[3])
		var pv:=node(w,'wg'+str(gears.size()),sp[0])
		inst(pv,gb.mesh(),m.metal)
		gears.append([pv,sp[4],Basis.IDENTITY])
	var hand:=MB.new(22)
	hand.box(Vector3(0,0,-0.4),Vector3(0.015,0.015,0.4),Basis.IDENTITY,Color('b02a1f'))
	n.sechand=inst(w,hand.mesh(),m.metal,Vector3(0,0.36,1.05))
	var wl:=OmniLight3D.new()
	wl.light_color=Color('ffa860')
	wl.omni_range=7.0
	wl.light_energy=1.2
	wl.position=Vector3(Y.WATCH.x,3.0,Y.WATCH.y+2.5)
	add_child(wl)

func _make_roaches() -> void:
	var rb:=MB.new(40)
	rb.box(Vector3(0,0.15,0),Vector3(0.15,0.1,0.27),Basis.IDENTITY,Color('5a3418'))
	rb.box(Vector3(0,0.14,-0.33),Vector3(0.09,0.08,0.1),Basis.IDENTITY,Color('4a2a14'))
	for k in 3:
		for sd in [-1.0,1.0]:
			rb.box(Vector3(sd*0.2,0.07,-0.15+k*0.15),Vector3(0.1,0.015,0.02),Basis.IDENTITY,Color('2a170c'))
	for sd in [-1.0,1.0]:
		rb.box(Vector3(sd*0.07,0.2,-0.55),Vector3(0.01,0.01,0.2),Basis.from_euler(Vector3(0,sd*0.4,0)),Color('2a170c'))
	var rm:=rb.mesh()
	for i in 5:
		var rn:=inst(self,rm,m.metal)
		var sd:MeshInstance3D=v.orb(rn,Vector3(0.2,0.3,0),Vector3(0.18,0.14,0.14),'f8b346',0.2)
		sd.name='seed'
		n['roach'+str(i)]=rn
		roach_pos.append(Y.MAIN[0])

func make_market() -> void:
	var mk:=node(self,'market')
	var b:=MB.new(50)
	b.shine=0.2
	var rot90:=Basis(Vector3(1,0,0),0.0)
	b.cyl(Vector3(0,0.75,0),rot90,1.55,0.18,30,Color('d0a24a'),1.5)
	for k in 30:
		var a:=k*TAU/30.0
		b.box(Vector3(cos(a)*1.58,0.78,sin(a)*1.58),Vector3(0.035,0.1,0.1),Basis(Vector3(0,1,0),-a),Color('f2d490'))
	for k in 4:
		var a:=k*TAU/4.0+0.78
		b.cyl(Vector3(cos(a)*1.0,0.33,sin(a)*1.0),rot90,0.22,0.66,12,Color('9aa6a2'))
	for k in 4:
		var a:=k*TAU/4.0
		b.box(Vector3(cos(a)*1.45,1.15,sin(a)*1.45),Vector3(0.035,0.8,0.035),Basis.IDENTITY,Color('6a4b2e'))
	var cloth:=[Color('2c8a86'),Color('c8672e')]
	for k in 2:
		var fl:=-1.0+k*2.0
		b.quad(Vector3(-1.45,1.9,-1.45),Vector3(1.45,1.9,-1.45),Vector3(1.45,1.55,1.45*fl),Vector3(-1.45,1.55,1.45*fl),cloth[k],Vector3(0,1,0))
	for k in 5:
		var a:=k*1.3
		b.cyl(Vector3(cos(a)*0.7,0.97,sin(a)*0.55),rot90,0.2,0.2,8,[Color('e0762c'),Color('2aa39a'),Color('e8c56a')][k%3])
	for k in 3:
		b.cyl(Vector3(-0.5+k*0.5,0.95,-1.0),Basis(Vector3(0,0,1),PI/2.0),0.09,0.4,8,Color('c9ccd0'))
	n.stall=inst(mk,b.mesh(),m.metal)
	var g:=MB.new(51)
	for k in 9: g.box(Vector3(-1.4+k*0.35,1.5,1.45),Vector3(0.05,0.05,0.05),Basis.IDENTITY,[Color('ffc96a'),Color('7fffe0')][k%2])
	for k in 4: g.cyl(Vector3(-0.6+k*0.4,1.0,0.2),Basis.IDENTITY,0.06,0.12,8,Color('ffb040'))
	inst(mk,g.mesh(),m.glow)
	var l:=OmniLight3D.new()
	l.light_color=Color('ffb060')
	l.omni_range=5.0
	l.light_energy=1.0
	l.position=Vector3(0,2.0,0)
	mk.add_child(l)
	var old:=node(self,'stale',Vector3(Y.MK[0].x,0,Y.MK[0].y))
	var ob:=MB.new(52)
	ob.cyl(Vector3(0,0.9,0),Basis.IDENTITY,0.04,1.8,6,Color('7a6a58'))
	ob.box(Vector3(0.35,1.6,0),Vector3(0.45,0.3,0.02),Basis.from_euler(Vector3(0,0,-0.2)),Color('b9b2a0'))
	inst(old,ob.mesh(),m.metal)
	var gr:=sm(SPOT_SH)
	gr.set_shader_parameter('hot',0.0)
	flat(old,3.2,gr,Vector3(0,0.06,0))
	for k in 3:
		var kinds:=['worker','guard','red']
		var c:=Critter.new()
		add_child(c)
		c.setup(kinds[k])
		n['npc'+str(k)]=c

func make_misc() -> void:
	var jb:=MB.new(60)
	jb.tube(Vector3.ZERO,0.7,1.5,18,2,Color('ffb040'),[],0.0)
	var jar:=inst(self,jb.mesh(),m.glass,Vector3(Y.RS.x,0.72,Y.RS.y))
	jar.rotation.y=0.5
	var rb:=MB.new(61)
	rb.cyl(Vector3(0,0.02,0),Basis.IDENTITY,1.1,0.04,14,Color('ff9a2a'))
	rb.cyl(Vector3(0,0.8,0),Basis(Vector3(1,0,0),PI/2.0),0.55,1.2,12,Color('ffb340'))
	var rg:=inst(self,rb.mesh(),m.glow,Vector3(Y.RS.x-0.1,0.02,Y.RS.y+0.55))
	n.resin=rg
	n.drop=v.orb(self,Vector3(Y.RS.x,0.5,Y.RS.y+1.3),Vector3(0.12,0.16,0.12),'ffb340',1.2)
	var fb:=MB.new(62)
	for k in 9:
		var a:=k*0.7
		fb.box(Vector3(cos(a)*0.18,0.18,sin(a)*0.18),Vector3(0.015,0.2,0.015),Basis.from_euler(Vector3(cos(a)*0.7,0,sin(a)*0.7)),Color('e8802e') if k%2 else Color('c25a1f'))
	for i in 3:
		var snag:=inst(self,fb.mesh(),m.metal,Vector3(Y.FIB[i].x,0,Y.FIB[i].y))
		n['fib'+str(i)]=snag
	var tr:=MB.new(64)
	var from:=Vector3(6.0,0.07,1.2)
	var to:=Vector3(19.4,0.07,0.6)
	for k in 28:
		var p0:=from.lerp(to,float(k)/28.0)
		var p1:=from.lerp(to,float(k+1)/28.0)
		tr.quad(p0+Vector3(0,0,-0.35),p1+Vector3(0,0,-0.35),p1+Vector3(0,0,0.35),p0+Vector3(0,0,0.35),Color.WHITE,Vector3.UP)
	for i in tr.P.size():
		var pt:Vector3=tr.P[i]
		var f:=(pt.x-from.x)/(to.x-from.x)
		tr.U[i]=Vector2(f,0.0 if pt.z<from.z+(to.z-from.z)*f else 1.0)
	var tm:=tr.mesh()
	n.trail=inst(self,tm,m.trail)
	n.trail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fy:=node(self,'fly')
	v.orb(fy,Vector3.ZERO,Vector3(0.1,0.08,0.18),'1b1210',0.0)
	var wq:=QuadMesh.new()
	wq.size=Vector2(0.28,0.1)
	for sd in [-1.0,1.0]:
		var wn:=inst(fy,wq,m.glass,Vector3(sd*0.12,0.06,0))
		wn.rotation_degrees=Vector3(-90,0,sd*20.0)
	var sh:=sm(SPOT_SH)
	sh.set_shader_parameter('hot',0.0)
	sh.set_shader_parameter('col',Vector3(0.0,0.0,0.0))
	n.fshadow=flat(self,0.9,sh,Vector3(0,0.08,0))
	for k in 3:
		var sm_:MeshInstance3D=v.orb(self,Vector3.ZERO,Vector3(0.6,0.6,0.6),'c9c1b4',0.0)
		sm_.name='smoke'+str(k)
		n['smoke'+str(k)]=sm_
		sm_.visible=false
	var mote:=CPUParticles3D.new()
	mote.amount=70
	mote.lifetime=9.0
	mote.preprocess=6.0
	mote.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	mote.emission_box_extents=Vector3(24,2.5,17)
	mote.position=Vector3(0,2.5,0)
	mote.direction=Vector3(1,0.2,0.3)
	mote.spread=40.0
	mote.initial_velocity_min=0.1
	mote.initial_velocity_max=0.4
	mote.gravity=Vector3.ZERO
	mote.scale_amount_min=0.05
	mote.scale_amount_max=0.12
	mote.mesh=blob('c9a066',0.25)
	add_child(mote)
	n.motes=mote

func blob(hex:String,glow:float) -> Mesh:
	var sp:=SphereMesh.new()
	sp.radius=0.5
	sp.height=1.0
	sp.radial_segments=6
	sp.rings=3
	sp.material=v.mat(hex,glow)
	return sp

func seg(nd:MeshInstance3D,a:Vector3,b:Vector3,r:float) -> void:
	var d:=b-a
	var ln:=maxf(d.length(),0.01)
	nd.position=(a+b)*0.5
	nd.basis=Basis(Quaternion(Vector3.UP,d/ln))*Basis.from_scale(Vector3(r*20.0,ln,r*20.0))

func face(nd:Node3D,dir:Vector2,dt:float=1.0/60.0) -> void:
	if dir.length_squared()>0.0004: nd.rotation.y=Motion.approach_angle(nd.rotation.y,atan2(-dir.x,-dir.y),dt,0.13)

func sync(s:Variant,t:float,dt_in:float=1.0/60.0) -> void:
	var y:Dictionary=s.yard
	var dt:=clampf(t-last_t,0.0,0.1)
	last_t=t
	var dark:=Y.dark(s.seconds)
	var flood:float=y.flood
	for k in shared: k.set_shader_parameter('dark',dark)
	m.ground.set_shader_parameter('flood',flood)
	m.water.set_shader_parameter('flood',flood)
	n.water.position.y=0.04+flood*0.07
	n.water.visible=flood>0.02
	var cp:=Y.can_pos(y)
	var lift:=Y.can_height(y)
	var shake:float=0.0
	if y.cs=='shake': shake=minf(1.0,float(y.ct)/3.0)
	n.can.position=Vector3(cp.x+sin(t*57.0)*0.05*shake,lift,cp.y+cos(t*49.0)*0.04*shake)
	n.can.rotation.z=(0.1*sin(t*2.3) if y.cs=='lift' else sin(t*41.0)*0.012*shake)
	n.can.rotation.x=(0.07*sin(t*1.7) if y.cs=='lift' else 0.0)
	n.shake_dust.emitting=y.cs=='shake'
	var occupied:bool=y.res=='home' or y.res=='carried'
	n.can_windows.visible=occupied
	n.can_light.light_energy=(1.4+0.3*sin(t*7.0)) if occupied else 0.35
	var top:=Vector3(cp.x-0.6,lift+3.4,cp.y-0.4)
	var foot:=Vector3(Y.thread_foot(y).x,0.1,Y.thread_foot(y).y)
	var sw:float=sin(t*9.0)*0.25*minf(1.0,float(y.thread)) if y.cs!='lift' else 0.0
	var bell:=foot+Vector3(sw,0.8,sw*0.6)
	seg(n.thread,top,bell,0.05)
	n.bell.position=bell
	var ring:MeshInstance3D=n.can_ring
	var landing:Vector2=Y.NODES[(int(y.cn)+1)%Y.NODES.size()]
	ring.visible=y.cs!='idle'
	ring.position=Vector3(landing.x,0.07,landing.y)
	ring.material_override.set_shader_parameter('hot',0.0)
	var res:Node=n.residents
	for i in 4:
		var r:MeshInstance3D=res.get_node('r'+str(i))
		var rp:=Vector3(cp.x-0.6+i*0.45,lift+0.55,cp.y+1.9)
		var show:=true
		if y.res=='fled':
			var sh:Vector2=Y.SHELT[int(y.cn)]
			rp=Vector3(sh.x+cos(i*1.7)*0.9,0.2,sh.y+sin(i*1.7)*0.9)
			if y.cs!='idle': rp=Vector3(Y.SHELT[int(y.cn)].x+cos(i*1.7)*0.9,0.2,Y.SHELT[int(y.cn)].y+sin(i*1.7)*0.9)
		elif y.res=='dazed':
			rp=Vector3(cp.x+cos(i*1.6+t*0.5)*3.0,0.2,cp.y+2.4+sin(i*1.6+t*0.7)*1.0)
		elif y.res=='carried': show=false
		r.visible=show
		r.position=rp+Vector3(0,0.1*sin(t*5.0+i),0)
	var ph:String=Y.gear_phase(y)
	var g_rate:=0.0
	if y.gear=='run': g_rate=1.1 if ph=='turn' else (0.0 if ph=='rest' else sin(t*60.0)*0.3)
	ga+=g_rate*dt
	var tick_a:=(floorf(t)+smoothstep(0.0,0.12,t-floorf(t)))*0.35
	for gi in gears.size():
		var gd:Array=gears[gi]
		var nd:Node3D=gd[0]
		var rate:float=gd[1]
		var b0:Basis=gd[2]
		if gi<3:
			var ang:=ga*rate
			if gi==2:
				ang=(t*1.3*rate if y.tooth and y.gear=='run' else sin(t*30.0)*0.05)
			nd.basis=b0*Basis(Vector3(0,0,1),ang)
		else:
			nd.basis=Basis(Vector3(0,1,0),tick_a*rate)
	n.jam.visible=not y.tooth
	n.lever.rotation.x=(0.9 if y.gear=='jam' else -0.5)
	n.hatch.visible=not y.hatch
	n.sechand.rotation.y=-tick_a*2.0
	for i in 5:
		var info:Dictionary=Y.roach(y,i)
		var q:Vector2=info.at
		var rn:MeshInstance3D=n['roach'+str(i)]
		var d:=q-roach_pos[i]
		roach_pos[i]=q
		rn.position=Vector3(q.x,0.0+0.02*sin(t*14.0+i),q.y)
		if d.length_squared()>0.00001: rn.rotation.y=atan2(-d.x,-d.y)+PI*0.5*0.0
		rn.get_node('seed').visible=info['load']
	n.prism.rotation.y=t*0.6
	n.prism.position.y=1.4+0.1*sin(t*1.3)
	n.beams.rotation=Vector3.ZERO
	n.paper.visible=not y.cut
	n.paper_cut.visible=y.cut
	cover_x=lerpf(cover_x,-0.0 if int(y.cover)==0 else 1.0,1.0-exp(-4.0*dt))
	var cx:Vector3=Vector3(Y.COVER.x+cover_x*2.6-1.3,0,Y.COVER.y)
	n.cover_leaf.position=cx
	n.cover_post.position=Vector3(Y.COVER.x,0,Y.COVER.y)
	for k in 3:
		var gpos:Vector2=Y.glint(s.seconds,k)
		var hot:bool=Y.hot_on(y,s.seconds,k)
		var sp:MeshInstance3D=n['spot'+str(k)]
		sp.position=Vector3(gpos.x,0.07,gpos.y)
		sp.material_override.set_shader_parameter('hot',1.0 if hot else (0.0 if dark<0.5 else 0.35))
		sp.material_override.set_shader_parameter('col',Vector3(1.0,0.62,0.2) if dark<0.5 else Vector3(0.45,0.7,1.0))
		var fo:MeshInstance3D=n['spot'+str(k+3)]
		var fp:Vector2=Y.glint(s.seconds+6.0,k)
		fo.position=Vector3(fp.x,0.075,fp.y)
		fo.visible=s.known.has('y_sun') and hot
	var fp3:Vector2=Y.fly(s.seconds)
	n.fly.position=Vector3(fp3.x,2.3+0.2*sin(t*3.0),fp3.y)
	n.fly.rotation.y=t*3.0
	n.fly.visible=dark<0.5
	n.fshadow.position=Vector3(Y.fly_shadow(s.seconds).x,0.08,Y.fly_shadow(s.seconds).y)
	n.fshadow.visible=dark<0.5
	var st:Vector2=Y.stall(y)
	var mp:Vector3=n.market.position
	n.market.position=mp.lerp(Vector3(st.x,0,st.y),1.0-exp(-3.0*dt)) if mp.distance_to(Vector3(st.x,0,st.y))<30.0 else Vector3(st.x,0,st.y)
	n.stale.visible=int(y.mk)==1
	n.stall.rotation.y=0.0
	for k in 3:
		var c:Critter=n['npc'+str(k)]
		var ap:Vector2
		var carry:=false
		if k<2:
			var a:=t*0.35*(1.0 if k==0 else -1.0)+k*PI
			ap=Vector2(n.market.position.x,n.market.position.z)+Vector2(cos(a),sin(a))*2.3
			carry=fmod(a,TAU)<PI
			var dir:=Vector2(-sin(a),cos(a))*(1.0 if k==0 else -1.0)
			face(c,dir,dt)
			c.position=Vector3(ap.x,0,ap.y)
			c.pose(t,1.0,carry,0.0)
		else:
			var tr:Vector2=y.tr
			var mv:=tr-trader_prev
			trader_prev=tr
			face(c,mv,dt)
			c.position=Vector3(tr.x,0,tr.y)
			c.pose(t,1.7 if y.ts=='go' or y.ts=='back' else 0.0,y.ts=='back',0.0)
	var known:bool=s.known.has('y_resin')
	n.trail.visible=known
	n.resin.visible=true
	n.drop.position.y=0.15+fposmod(-t*0.45,0.9)
	for i in 3:
		n['fib'+str(i)].visible=float(y.fib[i])<=0.0
	var heat:float=y.heat
	for k in 3:
		var sm_:MeshInstance3D=n['smoke'+str(k)]
		sm_.visible=heat>0.12 and not y.rides
		if sm_.visible:
			var ph2:=fposmod(t*0.8+k*0.33,1.0)
			var pp:Vector2=s.p
			sm_.position=Vector3(pp.x+sin(k*2.0+t)*0.15,0.3+ph2*1.4,pp.y)
			sm_.scale=Vector3.ONE*(0.15+ph2*0.5)*heat
