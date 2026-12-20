extends RefCounted
# WaterWake: lagoon water response. Pure state plus one spatial shader, no scene nodes and no save data.
# Origin history: every ring keeps its own birth position and time, so rings keep expanding where they
# were born while the hero moves on. State resets on teleport, big time gaps and time going backwards.
# Rings come only from wade contacts (log, bridge, island rim), the ferry/hero afloat, and frog strikes.
const N:=14
const C:=Vector2(54,0)
const STRIDE:=0.62
const BOAT_STRIDE:=0.5
const JUMP:=2.4
const GAP:=0.35
const MAX_LIFE:=3.2
const SHADER:="""shader_type spatial;
render_mode cull_disabled;
uniform vec2 boat=vec2(54.,5.);uniform vec2 aim=vec2(0.);uniform float aim_a=0.;uniform float rainv=0.;
uniform vec4 rp[14];uniform vec4 rq[14];
uniform vec3 sky_t=vec3(.2,.5,.7);uniform vec3 sky_h=vec3(.7,.85,.88);uniform vec3 sun_dir=vec3(0.,1.,0.);uniform vec3 sun_col=vec3(0.);
uniform float dayk=1.;uniform float night=0.;uniform float qual=1.;
uniform vec4 lp[3];uniform vec4 lc[3];
varying vec3 wp;
float hs(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
float cloud(vec2 p){float a=sin(p.x*1.3+sin(p.y*.9)*1.7)*sin(p.y*1.1+sin(p.x*.7)*1.3);float b=sin(p.x*3.1+p.y*1.7)*sin(p.y*2.9-p.x*2.3);return smoothstep(-.2,.7,a*.7+b*.3);}
float rings(vec2 w,out vec2 g){
g=vec2(0.);float hh=0.;
for(int i=0;i<14;i++){
if(qual<.5&&i>=8)break;vec4 a=rp[i];if(a.w<=0.)continue;
vec4 q=rq[i];vec2 dv=w-a.xy;float d=length(dv)+.0001;
float age=a.z;float R=q.x*age/(1.+.35*age);float wd=q.y+.16*age;float u=d-R;
if(abs(u)>wd*3.)continue;
float env=exp(-u*u/(wd*wd));
float amp=a.w*exp(-age*2.5/q.z)*(1.-smoothstep(q.z*.75,q.z,age))*inversesqrt(R+.35)*smoothstep(0.,.12,age);
float ph=u*q.w;
float dh=amp*env*(q.w*cos(ph)-2.*u/(wd*wd)*sin(ph));
g+=dv/d*dh;hh+=amp*env*sin(ph);}
return hh;}
float drops(vec2 w,out vec2 g){
g=vec2(0.);float hh=0.;
for(int l=0;l<2;l++){
if(l==1&&qual<.5)break;
float sc=l==0?1.7:2.9;vec2 p=w*sc+float(l)*17.3;vec2 id=floor(p);vec2 f=fract(p);
float r1=hs(id+float(l)*7.1);float r2=hs(id+31.7);
float ph=fract(TIME*(.55+.35*r1)+r1*6.3);
if(r2>rainv*.85)continue;
vec2 c=vec2(.3+.4*hs(id+3.3),.3+.4*hs(id+8.9));
vec2 dv=(f-c)/sc;float d=length(dv)+.0001;
float R=ph*.16;float wd=.014+.03*ph;float u=d-R;
float env=exp(-u*u/(wd*wd));float amp=.011*(1.-ph)*(1.-ph);float k=40.;
float dh=amp*env*(k*cos(u*k)-2.*u/(wd*wd)*sin(u*k));
float dim=.004*exp(-d*d/.0006)*(1.-smoothstep(0.,.14,ph));
g+=dv/d*(dh+dim*d/.0006*2.);hh+=amp*env*sin(u*k);}
return hh;}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;VERTEX.y+=sin(wp.x*.8+TIME)*.012*cos(wp.z*.7-TIME*.7);wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){vec2 q=wp.xz-vec2(54.,0.);float r=length(q);if(r>14.)discard;
float dep=(1.-smoothstep(6.,14.,r))*smoothstep(4.4,8.,r);
vec3 sh=vec3(.19,.63,.56),dp=vec3(.015,.24,.34);vec3 col=mix(sh,dp,dep);
float dx=(cos(wp.x*1.7+TIME*.8)*.12+cos((wp.x+wp.z)*3.1+TIME*1.3)*.08)*(1.+.6*rainv);
float dz=(-sin(wp.z*1.3-TIME*.6)*.1+cos((wp.x-wp.z)*2.7-TIME)*.08)*(1.+.6*rainv);
vec2 g1;float h1=rings(wp.xz,g1);
vec2 g2=vec2(0.);float h2=0.;if(rainv>.02)h2=drops(wp.xz,g2);
float da=length(wp.xz-aim);float rv=sin(da*8.-TIME*5.)*exp(-da*.35)*aim_a;
float edgef=1.-smoothstep(11.,13.6,r);
vec2 gg=(g1+g2)*edgef;
vec3 n=normalize(vec3(dx*.5-gg.x+rv*.1,1.,dz*.5-gg.y+rv*.1));
NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
vec3 V=normalize(CAMERA_POSITION_WORLD-wp);
float ndv=clamp(dot(n,V),0.,1.);
float fres=.02+.98*pow(1.-ndv,5.);
vec3 rf=reflect(-V,n);rf.y=abs(rf.y)+.03;rf=normalize(rf);
float ry=clamp(rf.y,0.,1.);
vec3 sky=mix(sky_h,sky_t,pow(ry,.55));
vec2 cu=rf.xz/(rf.y+.18)*.9+vec2(TIME*.012,.3);
float cl=cloud(cu)*(.45+.5*rainv)*smoothstep(.02,.3,ry);
sky=mix(sky,mix(sky_h,vec3(1.),.5),cl*(1.-.35*rainv));sky*=1.-.28*cl*rainv;
sky=mix(sky,sky_h*1.04,pow(1.-ry,6.));
float bank=smoothstep(9.5,13.6,r)*(1.-ry);
sky=mix(sky,vec3(.03,.08,.05)*(.25+dayk),bank*.7);
float isl=(1.-smoothstep(5.6,7.6,r))*(1.-ry);
sky=mix(sky,vec3(.05,.1,.05)*(.25+dayk),isl*.5);
float sd=max(dot(rf,normalize(sun_dir)),0.);
float calm=1.-.85*rainv;
vec3 spec=sun_col*(pow(sd,420.)*3.+pow(sd,48.)*.35)*calm;
if(qual>.5){float sp=hs(floor(wp.xz*70.));spec+=sun_col*step(.985,sp)*pow(sd,18.)*(.5+.5*sin(TIME*6.+sp*40.))*calm*.9;}
vec3 lit=vec3(0.);
for(int i=0;i<3;i++){
vec3 L=lp[i].xyz-wp;float al=dot(L,rf);
float pool=lp[i].w>0.?exp(-dot(L.xz,L.xz)/(lp[i].w*lp[i].w)):0.;
vec3 add=lc[i].rgb*pool*.32;
if(al>0.){vec3 m=L-rf*al;float s=.22+al*.045;add+=lc[i].rgb*exp(-dot(m,m)/(s*s))/(1.+al*.06);}
lit+=add;}
float cau=pow(abs(sin(wp.x*2.3+sin(wp.z*1.9+TIME*.7)*2.+TIME*.5)*sin(wp.z*2.1+sin(wp.x*1.7-TIME*.6)*2.)),6.);
float foam=(smoothstep(13.3,14.,r)+1.-smoothstep(4.6,5.5,r))*(.55+.45*sin(r*9.+atan(q.y,q.x)*7.+TIME));
float dap=.5+.5*sin(wp.x*.66+sin(wp.z*.82+TIME*.12))*cos(wp.z*1.3+wp.x*.5);
col=col*mix(.74,1.03,dap);
col*=.67+.33*smoothstep(1.25,1.75,distance(boat,wp.xz));
float crest=max(h1+h2,0.);
vec3 refl=sky*(.5+.5*dayk)*(.35+.65*dayk+.4*night)+spec;
ALBEDO=col;ROUGHNESS=.1;SPECULAR=.5;
ALPHA=clamp(mix(.6,.94,dep)*(1.-smoothstep(13.5,14.,r))+fres*.55,0.,1.)*(1.-smoothstep(13.5,14.,r)*.5);
EMISSION=col*(.04+.03*dayk)+vec3(.7,1.,.95)*(cau*.18*dayk*(1.-dep*.5)+foam*.2*(.35+.65*dayk)+crest*3.)+refl*(fres*.95+.05)+lit*(.15+.85*night);}"""

var px:=PackedFloat32Array()
var pz:=PackedFloat32Array()
var born:=PackedFloat32Array()
var amp:=PackedFloat32Array()
var spd:=PackedFloat32Array()
var wid:=PackedFloat32Array()
var life:=PackedFloat32Array()
var frq:=PackedFloat32Array()
var head:=0
var cap:=N
var last_t:=-1.0
var last_p:=Vector2.ZERO
var last_b:=Vector2.ZERO
var carry:=0.0
var bcarry:=0.0
var idle:=0.0
var foot:=1.0
var emitted:=0
var arr_a:=PackedColorArray()
var arr_b:=PackedColorArray()

func _init() -> void:
	px.resize(N);pz.resize(N);born.resize(N);amp.resize(N);spd.resize(N);wid.resize(N);life.resize(N);frq.resize(N)
	arr_a.resize(N)
	arr_b.resize(N)

func reset() -> void:
	for i in N: amp[i]=0.0
	head=0
	emitted=0
	last_t=-1.0
	carry=0.0
	bcarry=0.0
	idle=0.0

func alive() -> int:
	var n:=0
	for i in N:
		if amp[i]>0.0: n+=1
	return n

func emit(q:Vector2,t:float,a:float,speed:float,width:float,ttl:float,freq:float) -> void:
	var i:=head%cap
	head=(head+1)%cap
	px[i]=q.x
	pz[i]=q.y
	born[i]=t
	amp[i]=a
	spd[i]=speed
	wid[i]=width
	life[i]=minf(ttl,MAX_LIFE)
	frq[i]=freq
	emitted+=1

# Where a wading step meets the water: log sides, bridge sides, island rim. z=0 when the hero stands on dry ground.
func edge(h:Vector2) -> Vector3:
	var r:=h.distance_to(C)
	if r>3.0 and r<4.7: return Vector3(C.x+(h.x-C.x)/r*5.3,C.y+(h.y-C.y)/r*5.3,1.0)
	if absf(h.x-54.0)<1.15 and h.y>-15.4 and h.y<-3.0:
		var side:=signf(h.x-54.0) if absf(h.x-54.0)>0.15 else foot
		return Vector3(54.0+side*1.05,h.y,1.0)
	if h.x>56.5 and h.x<69.7 and absf(h.y)<1.15 and r<14.2:
		var side:=signf(h.y) if absf(h.y)>0.15 else foot
		return Vector3(h.x,side*1.02,1.0)
	return Vector3.ZERO

func update(t:float,hero:Vector2,speed:float,riding:bool,boat:Vector2,low:bool=false,swimming:bool=false) -> bool:
	cap=8 if low else N
	if low:
		for i in range(8,N): amp[i]=0.0
	var fresh:=last_t<0.0 or t<last_t or t-last_t>GAP or hero.distance_to(last_p)>JUMP or boat.distance_to(last_b)>JUMP
	if fresh:
		var was:=last_t>=0.0
		reset()
		last_t=t
		last_p=hero
		last_b=boat
		return was
	var dt:=t-last_t
	last_t=t
	for i in N:
		if amp[i]>0.0 and t-born[i]>life[i]: amp[i]=0.0
	var stroke:=last_p.direction_to(hero)
	var moved:=hero.distance_to(last_p)
	var bmoved:=boat.distance_to(last_b)
	var bv:=bmoved/maxf(dt,0.0001)
	var heading:=(boat-last_b).normalized() if bmoved>0.0005 else Vector2.RIGHT
	last_p=hero
	last_b=boat
	if bmoved>0.002 and bv>0.25:
		bcarry+=bmoved
		if bcarry>=BOAT_STRIDE:
			bcarry=fmod(bcarry,BOAT_STRIDE)
			var k:=clampf(bv/3.0,0.35,1.3)
			var back:=boat-heading*0.8
			var side:=Vector2(-heading.y,heading.x)
			emit(back,t,0.03*k,1.5,0.16,1.9,8.0)
			emit(back+side*0.85,t,0.02*k,1.7,0.14,1.5,9.0)
			emit(back-side*0.85,t,0.02*k,1.7,0.14,1.5,9.0)
		idle=0.0
	elif riding:
		idle+=dt
		if idle>1.8:
			idle=0.0
			emit(hero,t,0.012,0.9,0.22,2.4,6.0)
	if swimming and not riding:
		carry+=moved
		if carry>=.42 and moved>.001:
			carry=fmod(carry,.42)
			foot=-foot
			var origin:=hero-stroke*.24+stroke.orthogonal()*foot*.2
			emit(origin,t,.024,1.45,.115,1.45,11.0)
	elif not riding:
		var e:=edge(hero)
		if e.z>0.0 and speed>0.3 and moved>0.0005:
			carry=minf(carry+moved,STRIDE*2.0)
			if carry>=STRIDE:
				carry-=STRIDE
				foot=-foot
				emit(Vector2(e.x,e.y),t,0.026+0.012*clampf(speed/3.0,0.0,1.0),1.3,0.12,1.6,10.0)
		elif e.z<=0.0: carry=0.0
	return false

# One frog strike lands once: remember it until the phase leaves "strike".
func splash(q:Vector2,t:float) -> void:
	var r:=q.distance_to(C)
	if r>5.6 and r<13.4: emit(q,t,0.05,1.6,0.14,1.4,9.0)

func apply(m:ShaderMaterial,t:float) -> void:
	for i in N:
		var on:=amp[i]>0.0
		arr_a[i]=Color(px[i],pz[i],t-born[i],amp[i] if on else 0.0)
		arr_b[i]=Color(spd[i],wid[i],maxf(life[i],0.1),frq[i])
	m.set_shader_parameter('rp',arr_a)
	m.set_shader_parameter('rq',arr_b)
