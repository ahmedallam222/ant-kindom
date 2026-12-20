extends Node3D

# Original procedural underwater renderer for the Ant Kingdom sea dive.
# Contract: build(land) once, sync(state, time, camera) every diving frame.
# Reads only s.p, s.low_fx, s.atlas.sea.depth. Everything is generated in code.

const Sea=preload("res://src/Sea.gd")

const CH:=24.0
const FOG_SHALLOW:=Color(0.05,0.50,0.60)
const FOG_DEEP:=Color(0.015,0.16,0.30)
const FOG_TRENCH:=Color(0.043,0.114,0.24)

# ---------------------------------------------------------------- shaders
const COMMON:="""
uniform vec3 fog_col = vec3(0.05,0.50,0.60);
uniform float fog_den = 0.03;
uniform float trench = 0.0;
uniform float floor_y = -15.0;
uniform int iters = 3;
const vec3 SUN = vec3(0.2526,0.9599,0.1213);

float h11(float n){ return fract(sin(n*127.1)*43758.5453); }
float h21(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float vn(vec2 p){
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	float a = h21(i);
	float b = h21(i+vec2(1.0,0.0));
	float c = h21(i+vec2(0.0,1.0));
	float d = h21(i+vec2(1.0,1.0));
	return mix(mix(a,b,f.x),mix(c,d,f.x),f.y);
}
float fbm(vec2 p){
	float s = 0.0;
	float a = 0.5;
	for(int k=0;k<4;k++){
		s += a*vn(p);
		p = p*2.03+vec2(17.3,9.1);
		a *= 0.5;
	}
	return s;
}
float caustic(vec2 uv, float t){
	vec2 p = mod(uv*6.28318, 6.28318) - 250.0;
	vec2 i = p;
	float c = 1.0;
	float inten = 0.005;
	for(int n=0;n<4;n++){
		if(n>=iters){ break; }
		float tt = t*(1.0-(3.5/float(n+1)));
		i = p + vec2(cos(tt-i.x)+sin(tt+i.y), sin(tt-i.y)+cos(tt+i.x));
		c += 1.0/length(vec2(p.x/(sin(i.x+tt)/inten), p.y/(cos(i.y+tt)/inten)));
	}
	c /= float(iters);
	c = 1.17 - pow(c,1.4);
	return clamp(pow(abs(c),8.0),0.0,1.0);
}
vec3 absorb(float depth){
	return exp(-vec3(0.050,0.017,0.009)*clamp(depth,0.0,40.0));
}
float fog_amt(float d){
	return clamp(1.0-exp(-d*fog_den),0.0,0.985);
}
vec3 do_fog(vec3 col, float d){
	return mix(col,fog_col,fog_amt(d));
}
"""

const PROP:="""
uniform vec3 focus;
varying vec3 v_wp;
varying vec3 v_wn;
varying vec4 v_col;
varying vec2 v_lace;
varying float v_d;
void vertex(){
	vec3 w = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	float s = UV.x*UV.y*UV.y;
	float ph = w.x*0.31+w.z*0.23;
	w.x += s*(sin(TIME*1.1+ph)+0.45*sin(TIME*2.4+ph*2.3));
	w.z += s*0.75*cos(TIME*0.9+ph*1.4);
	v_wp = w;
	v_wn = normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz);
	v_col = COLOR;
	v_lace = UV2;
	VERTEX = (VIEW_MATRIX*vec4(w,1.0)).xyz;
	v_d = length(VERTEX);
}
void fragment(){
	vec3 sight = focus - CAMERA_POSITION_WORLD;
	float a = dot(v_wp - CAMERA_POSITION_WORLD,sight)/max(dot(sight,sight),.001);
	if(a>0.0 && a<1.02 && distance(v_wp,CAMERA_POSITION_WORLD+sight*a)<.78){ discard; }
	vec3 n = normalize(v_wn);
	if(!FRONT_FACING){ n = -n; }
	if(v_lace.x > -0.5){
		vec2 l = v_lace;
		float lat = min(abs(sin(l.x*6.0+l.y*2.4)),abs(sin(l.y*5.0-l.x*2.0)));
		float solid = step(4.4,abs(l.x))+step(4.55,l.y)+step(l.y,0.9);
		if(lat < 0.22 && solid < 0.5){ discard; }
	}
	float depth = max(-v_wp.y,0.0);
	float ndl = clamp(dot(n,SUN),0.0,1.0);
	float hemi = n.y*0.5+0.5;
	float loc = smoothstep(56.0,70.0,v_wp.x);
	float light = 0.30+0.42*hemi+0.55*ndl*exp(-depth*0.045);
	vec3 col = v_col.rgb*light;
	float cs = caustic(v_wp.xz*0.11+vec2(v_wp.y*0.03,0.0), TIME*0.5+23.0);
	col += v_col.rgb*vec3(0.55,1.0,0.95)*cs*clamp(n.y*0.7+0.3,0.0,1.0)*exp(-depth*0.07)*(1.0-0.8*loc)*1.5;
	col *= absorb(depth*0.5);
	col *= mix(1.0,0.62,loc);
	col += v_col.rgb*v_col.a*1.5;
	col += vec3(0.014,0.11,0.16)*loc*hemi;
	ALBEDO = do_fog(col,v_d);
}
"""

const TERRAIN:="""
varying vec3 v_wp;
varying vec3 v_wn;
varying float v_d;
void vertex(){
	vec3 w = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	v_wp = w;
	v_wn = NORMAL;
	VERTEX = (VIEW_MATRIX*vec4(w,1.0)).xyz;
	v_d = length(VERTEX);
}
float sandh(vec2 p){
	float w = vn(p*0.9)*2.0;
	return (0.5+0.5*sin(dot(p,vec2(0.8,0.6))*2.4+w*3.0))*(0.6+0.4*vn(p*0.2))+0.35*vn(p*3.1);
}
void fragment(){
	vec2 xz = v_wp.xz;
	float depth = max(-v_wp.y,0.0);
	float tr = smoothstep(56.0,70.0,v_wp.x);
	vec2 e = vec2(0.12,0.0);
	float h0 = sandh(xz);
	float hx = sandh(xz+e.xy);
	float hz = sandh(xz+e.yx);
	vec3 n = normalize(vec3(v_wn.x-(hx-h0)*1.1, v_wn.y, v_wn.z-(hz-h0)*1.1));
	float slope = clamp((1.0-v_wn.y)*3.2,0.0,1.0);
	float rockm = clamp(smoothstep(0.58,0.78,fbm(xz*0.07+vec2(5.0,2.0)))+slope,0.0,1.0);
	vec3 sand = mix(vec3(0.88,0.80,0.57),vec3(0.66,0.68,0.55),vn(xz*0.5));
	sand = mix(sand,sand*vec3(0.80,0.95,1.0),smoothstep(0.2,0.9,h0));
	vec3 rock = vec3(0.22,0.28,0.31)*(0.7+0.6*fbm(xz*0.9));
	vec3 base = mix(sand,rock,rockm);
	base = mix(base,vec3(0.18,0.42,0.22),smoothstep(0.62,0.72,fbm(xz*0.18+vec2(4.0,1.0)))*0.5*(1.0-rockm)*(1.0-tr));
	vec3 dk = vec3(0.09,0.16,0.23)*(0.8+0.9*fbm(xz*0.6));
	base = mix(base,dk,tr);
	float ndl = clamp(dot(n,SUN),0.0,1.0);
	float light = 0.32+0.28*(n.y*0.5+0.5)+0.6*ndl*exp(-depth*0.04);
	vec3 col = base*light;
	float cs = caustic(xz*0.11, TIME*0.5+23.0);
	col += base*vec3(0.6,1.0,0.95)*cs*exp(-depth*0.075)*(1.0-0.85*tr)*1.7;
	col *= absorb(depth*0.5);
	float vf = abs(fbm(xz*0.16+vec2(3.0,7.0))-0.5);
	float vein = (1.0-smoothstep(0.0,0.035,vf))*tr;
	float pulse = 0.6+0.4*sin(TIME*1.3+fbm(xz*0.3)*12.0);
	vec3 vc = mix(vec3(0.0,0.9,1.0),vec3(0.8,0.2,1.0),vn(xz*0.05));
	col += vc*vein*pulse*1.5;
	vec2 cell = floor(xz*5.0);
	float tw = step(0.985,h21(cell))*(0.5+0.5*sin(TIME*2.0+h21(cell+3.0)*20.0));
	col += vc*tw*tr*1.2*(1.0-smoothstep(0.09,0.46,length(fract(xz*5.0)-0.5)));
	col += vec3(0.0,0.03,0.08)*tr;
	ALBEDO = do_fog(col,v_d);
}
"""

const SURF:="""
varying vec3 v_wp;
varying float v_d;
void vertex(){
	v_wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	v_d = length((VIEW_MATRIX*vec4(v_wp,1.0)).xyz);
}
float wh(vec2 p, float t){
	return sin(p.x*0.9+t*1.3+sin(p.y*0.7+t*0.6)*1.3)*0.5
		+ sin(dot(p,vec2(0.6,-0.8))*1.7-t*1.7)*0.3
		+ fbm(p*0.8+vec2(t*0.2,-t*0.15))*0.8;
}
void fragment(){
	float t = TIME;
	vec2 p = v_wp.xz;
	float h0 = wh(p,t);
	float hx = wh(p+vec2(0.15,0.0),t);
	float hz = wh(p+vec2(0.0,0.15),t);
	vec3 n = normalize(vec3(-(hx-h0)*1.8,1.0,-(hz-h0)*1.8));
	vec3 cp = INV_VIEW_MATRIX[3].xyz;
	vec3 vd = normalize(v_wp-cp);
	float cs = dot(vd,n);
	float win = smoothstep(0.60,0.72,cs);
	vec3 r = refract(vd,-n,1.33);
	float rl = length(r);
	float sunc = pow(max(dot(normalize(r+vec3(0.0001)),SUN),0.0),140.0)*step(0.01,rl);
	float zen = clamp(r.y,0.0,1.0);
	vec3 sky = mix(vec3(0.75,0.97,1.0),vec3(0.35,0.78,1.0),zen);
	vec3 inside = sky*1.15+vec3(1.0,0.95,0.8)*sunc*2.5;
	float cc = caustic(p*0.09+vec2(h0*0.03,hx*0.03),t*0.5+23.0);
	vec3 outside = fog_col*(0.55+0.5*cc)+vec3(0.1,0.3,0.35)*pow(clamp(h0*0.5+0.5,0.0,1.0),4.0);
	vec3 col = mix(outside,inside,win);
	float dim = 1.0-0.65*smoothstep(55.0,72.0,v_wp.x);
	col *= dim;
	col = mix(col,fog_col,fog_amt(v_d)*0.9);
	ALBEDO = col;
}
"""

const RAY:="""
varying vec3 v_wp;
varying float v_d;
void vertex(){
	v_wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	v_d = length((VIEW_MATRIX*vec4(v_wp,1.0)).xyz);
}
void fragment(){
	float across = abs(UV.x-0.5)*2.0;
	float prof = pow(clamp(1.0-across,0.0,1.0),1.4);
	float along = pow(clamp(1.0-UV.y,0.0,1.0),1.2);
	float seed = floor(v_wp.x*0.07)+floor(v_wp.z*0.07)*3.0;
	float a = prof*along*(0.65+0.35*sin(TIME*0.6+UV.x*7.0+seed));
	a *= 0.55+0.45*fbm(vec2(UV.x*6.0+v_wp.x*0.3,UV.y*3.0-TIME*0.25));
	a *= smoothstep(1.5,8.0,v_d);
	a *= 1.0-0.92*smoothstep(55.0,72.0,v_wp.x);
	a *= exp(-v_d*fog_den*0.9);
	ALBEDO = vec3(0.55,1.0,1.0);
	ALPHA = clamp(a*0.28,0.0,1.0);
}
"""

const MOTE:="""
varying float v_d;
varying float v_fade;
varying vec3 v_seed;
void vertex(){
	vec3 seed = MODEL_MATRIX[3].xyz;
	vec3 cp = INV_VIEW_MATRIX[3].xyz;
	vec3 B = vec3(36.0,24.0,36.0);
	float t = TIME;
	vec3 raw = seed*B + vec3(sin(t*0.13+seed.x*40.0)*1.2, t*0.06*(0.3+seed.y), cos(t*0.11+seed.z*40.0)*1.2);
	vec3 rel = fract((raw-cp)/B+0.5)-0.5;
	vec3 wpos = cp+rel*B;
	wpos += 0.5*vec3(sin(t*0.7+seed.x*30.0),sin(t*0.9+seed.y*30.0),cos(t*0.6+seed.z*30.0));
	float ok = step(wpos.y,-0.35)*step(floor_y+0.15,wpos.y);
	float edge = 1.0-smoothstep(0.38,0.5,max(abs(rel.x),max(abs(rel.y),abs(rel.z))));
	float size = (0.03+0.07*fract(seed.x*91.7))*ok*(1.0+1.5*trench);
	vec3 vp = (VIEW_MATRIX*vec4(wpos,1.0)).xyz;
	v_d = length(vp);
	v_fade = edge*smoothstep(0.3,1.5,v_d);
	v_seed = seed;
	VERTEX = vp+vec3(VERTEX.xy*size,0.0);
}
void fragment(){
	vec2 q = UV*2.0-1.0;
	float r = length(q);
	float a = pow(clamp(1.0-r,0.0,1.0),2.0);
	float tw = 0.45+0.55*sin(TIME*(1.0+v_seed.x*3.0)+v_seed.y*50.0);
	vec3 base = mix(vec3(0.75,1.0,1.0),mix(vec3(0.3,0.7,1.0),vec3(1.0,0.4,1.0),fract(v_seed.z*13.0)),trench);
	ALBEDO = base*(1.2+a*1.5);
	ALPHA = clamp(a*tw*v_fade*(1.0-fog_amt(v_d)),0.0,1.0);
}
"""

const BUBBLE:="""
uniform int mode = 0;
varying float v_d;
varying float v_fade;
void vertex(){
	vec3 cp = INV_VIEW_MATRIX[3].xyz;
	float t = TIME;
	vec3 wpos;
	float size;
	float fade = 1.0;
	if(mode == 1){
		vec3 home = INSTANCE_CUSTOM.xyz;
		float sd = INSTANCE_CUSTOM.w;
		float rise = fract(sd*7.3+t*(0.10+0.08*fract(sd*3.7)));
		wpos = home+vec3(sin(t*1.3+sd*50.0)*0.25*rise+(fract(sd*5.1)-0.5)*0.5*rise,rise*9.0,cos(t*1.1+sd*40.0)*0.25*rise+(fract(sd*9.3)-0.5)*0.5*rise);
		size = (0.05+0.12*fract(sd*11.0))*(0.6+0.8*rise);
		fade = smoothstep(0.0,0.05,rise)*(1.0-smoothstep(0.9,1.0,rise))*step(wpos.y,-0.3);
	}else{
		vec3 seed = MODEL_MATRIX[3].xyz;
		vec3 B = vec3(30.0,1.0,30.0);
		vec2 rel = fract((seed.xz*B.xz+vec2(sin(t*0.2+seed.y*30.0)*0.8,cos(t*0.17+seed.x*30.0)*0.8)-cp.xz)/B.xz+0.5)-0.5;
		float rise = fract(seed.y*5.0+t*(0.05+0.05*fract(seed.x*13.0)));
		float top = -0.3;
		float bot = floor_y+0.2;
		wpos = vec3(cp.x+rel.x*B.x, mix(bot,top,rise), cp.z+rel.y*B.z);
		wpos.x += sin(t*1.4+seed.z*60.0)*0.2;
		size = (0.04+0.09*fract(seed.z*17.0))*(0.7+0.6*rise);
		fade = (1.0-smoothstep(0.38,0.5,max(abs(rel.x),abs(rel.y))))*(1.0-smoothstep(0.92,1.0,rise));
	}
	vec3 vp = (VIEW_MATRIX*vec4(wpos,1.0)).xyz;
	v_d = length(vp);
	v_fade = fade*smoothstep(0.3,1.5,v_d);
	VERTEX = vp+vec3(VERTEX.xy*size,0.0);
}
void fragment(){
	vec2 q = UV*2.0-1.0;
	float r = length(q);
	float ring = smoothstep(0.62,0.92,r)*(1.0-smoothstep(0.92,1.0,r));
	float hl = smoothstep(0.35,0.0,length(q-vec2(-0.38,0.38)));
	float a = ring*0.8+hl*0.9+(1.0-smoothstep(0.0,1.0,r))*0.05;
	ALBEDO = vec3(0.8,1.0,1.0)*(1.0+hl);
	ALPHA = clamp(a*v_fade*(1.0-fog_amt(v_d)),0.0,1.0)*step(r,1.0);
}
"""

const FISH:="""
uniform vec3 player = vec3(0.0,-5.0,0.0);
varying vec3 v_a;
varying vec3 v_b;
varying vec3 v_f;
varying vec3 v_n;
varying vec3 v_wp;
varying vec4 v_vc;
varying float v_d;
varying float v_gl;
varying float v_ty;
vec3 fpos(vec3 home, float sid, float fid, float spread, float t){
	float R = 3.0+5.0*h11(sid*3.1);
	float spd = 1.4+1.2*h11(sid*5.7);
	float w = spd/R;
	float dirn = step(0.5,h11(sid*9.1))*2.0-1.0;
	float a = t*w*dirn+sid*2.3;
	vec3 c = home+vec3(cos(a)*R, sin(t*0.21+sid)*1.0, sin(a)*R*0.8);
	vec3 o = spread*vec3(sin(t*0.7+fid*40.0)+(fid-0.5)*2.0, 0.5*sin(t*0.5+fid*70.0)+(h11(fid*7.0)-0.5), cos(t*0.6+fid*55.0)+(h11(fid*3.0)-0.5)*2.0);
	vec3 p = c+o;
	vec3 dv = p-player;
	float dd = length(dv);
	float f = smoothstep(8.0,1.5,dd);
	vec3 push = normalize(dv+vec3(0.0001,0.0,0.0))*f*(4.0+3.0*fid);
	push.y *= 0.35;
	p += push;
	p.y = clamp(p.y,home.y-2.0,-0.8);
	return p;
}
void pal(int k, out vec3 a, out vec3 b, out vec3 f){
	if(k==0){ a=vec3(1.0,0.42,0.04); b=vec3(1.0,0.78,0.5); f=vec3(1.0,0.5,0.1); }
	else if(k==1){ a=vec3(0.05,0.30,1.0); b=vec3(0.25,0.72,1.0); f=vec3(1.0,0.85,0.1); }
	else if(k==2){ a=vec3(1.0,0.85,0.08); b=vec3(1.0,0.97,0.6); f=vec3(1.0,0.75,0.05); }
	else if(k==3){ a=vec3(0.45,0.62,0.78); b=vec3(0.95,1.0,1.0); f=vec3(0.6,0.78,0.9); }
	else if(k==4){ a=vec3(1.0,0.12,0.5); b=vec3(1.0,0.62,0.3); f=vec3(1.0,0.3,0.7); }
	else { a=vec3(0.0,0.85,1.0); b=vec3(0.45,0.15,1.0); f=vec3(0.2,0.5,1.0); }
}
void vertex(){
	vec3 home = MODEL_MATRIX[3].xyz;
	float sc = length(MODEL_MATRIX[0].xyz);
	float sid = INSTANCE_CUSTOM.x;
	float fid = INSTANCE_CUSTOM.y;
	float spread = INSTANCE_CUSTOM.z;
	float ty = INSTANCE_CUSTOM.w;
	float t = TIME;
	vec3 p0 = fpos(home,sid,fid,spread,t);
	vec3 p1 = fpos(home,sid,fid,spread,t+0.25);
	vec3 fw = normalize(p1-p0+vec3(0.00001,0.0,0.0));
	vec3 zz = normalize(cross(fw,vec3(0.0,1.0,0.0))+vec3(0.0001,0.0,0.0));
	vec3 yy = cross(zz,fw);
	float fl = smoothstep(9.0,2.0,length(p0-player));
	float freq = 6.5+5.0*fl+1.5*fid;
	vec3 lp = VERTEX;
	float tm = smoothstep(0.15,-0.6,lp.x);
	lp.z += sin(t*freq-lp.x*5.0+fid*20.0)*0.13*tm;
	vec3 w = p0+(fw*lp.x+yy*lp.y+zz*lp.z)*sc;
	vec3 nw = normalize(fw*NORMAL.x+yy*NORMAL.y+zz*NORMAL.z);
	vec3 a; vec3 b; vec3 f;
	int k = int(ty+0.5);
	pal(k,a,b,f);
	float hv = 0.92+0.16*h11(fid*13.0);
	v_a = a*hv;
	v_b = b;
	v_f = f;
	v_ty = ty;
	v_vc = COLOR;
	v_n = nw;
	v_wp = w;
	v_gl = pow(max(sin(t*2.7+fid*80.0),0.0),30.0)*step(2.5,ty)*step(ty,3.5)*0.7;
	VERTEX = (VIEW_MATRIX*vec4(w,1.0)).xyz;
	v_d = length(VERTEX);
}
void fragment(){
	float g = v_vc.g;
	float top = v_vc.r;
	float eye = v_vc.b;
	float fin = v_vc.a;
	vec3 col = mix(v_b,v_a,top);
	float em = 0.0;
	int k = int(v_ty+0.5);
	if(k==0){
		float st = step(0.22,g)*step(g,0.32)+step(0.56,g)*step(g,0.66);
		col = mix(col,vec3(1.0,0.96,0.9),clamp(st,0.0,1.0));
	}else if(k==1){
		col = mix(col,vec3(0.02,0.06,0.3),step(0.35,g)*step(g,0.75)*0.55*step(0.35,top));
	}else if(k==2){
		col = mix(col,vec3(0.05,0.04,0.04),step(0.15,g)*step(g,0.22));
	}else if(k==3){
		col *= 0.9+0.2*sin(g*40.0);
	}else if(k==4){
		col = mix(col,vec3(1.0,0.9,0.2),step(0.5,g)*0.5*(1.0-top));
	}else{
		em = 0.25+step(0.75,fract(g*10.0))*step(top,0.7)*1.2;
	}
	col = mix(col,v_f,fin);
	col = mix(col,vec3(0.02,0.02,0.03),eye);
	float depth = max(-v_wp.y,0.0);
	float lit = 0.62+0.38*clamp(v_n.y*0.5+0.5,0.0,1.0);
	col *= lit;
	col *= absorb(depth*0.5);
	col += v_a*em*1.4;
	col += vec3(0.6,0.9,1.0)*v_gl;
	ALBEDO = do_fog(col,v_d);
}
"""

const JELLY:="""
varying vec3 v_pal;
varying vec3 v_vn;
varying vec3 v_vp;
varying vec4 v_vc;
varying vec2 v_uv;
varying float v_glow;
varying float v_d;
void vertex(){
	vec3 home = MODEL_MATRIX[3].xyz;
	float sc = length(MODEL_MATRIX[0].xyz);
	float id = INSTANCE_CUSTOM.x;
	float ph = INSTANCE_CUSTOM.y;
	float ty = INSTANCE_CUSTOM.z;
	float gl = INSTANCE_CUSTOM.w;
	float t = TIME;
	float pulse = sin(t*1.6+ph);
	vec3 lp = VERTEX;
	float isb = 1.0-UV.x;
	lp.xz *= 1.0+0.18*pulse*isb;
	lp.y *= 1.0-0.12*pulse*isb;
	lp.x += sin(t*2.0+lp.y*3.0+ph)*0.12*UV.x*UV.y;
	lp.z += cos(t*1.7+lp.y*3.0+ph*2.0)*0.12*UV.x*UV.y;
	lp.y += pulse*0.25*UV.x*UV.y;
	vec3 drift = vec3(sin(t*0.05+id*3.0)*4.0, sin(t*0.3+ph)*0.9+pulse*0.25, cos(t*0.043+id*5.0)*4.0);
	vec3 w = home+drift+lp*sc;
	v_vn = (VIEW_MATRIX*vec4(normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz),0.0)).xyz;
	vec3 vp = (VIEW_MATRIX*vec4(w,1.0)).xyz;
	v_vp = vp;
	v_vc = COLOR;
	v_uv = UV;
	v_glow = gl;
	int k = int(ty+0.5);
	if(k==0){ v_pal=vec3(1.0,0.35,0.7); }
	else if(k==1){ v_pal=vec3(0.2,0.9,1.0); }
	else if(k==2){ v_pal=vec3(0.6,0.35,1.0); }
	else { v_pal=vec3(0.5,1.0,0.55); }
	VERTEX = vp;
	v_d = length(vp);
}
void fragment(){
	float fr = pow(1.0-abs(dot(normalize(v_vn),normalize(-v_vp))),2.0);
	float a = 0.12+0.8*fr+v_vc.a*0.5;
	if(v_uv.x>0.5){ a = 0.55*(1.0-v_uv.y*0.6); }
	vec3 col = v_pal*(0.8+1.2*fr+v_vc.a);
	ALBEDO = col*v_glow;
	ALPHA = clamp(a*(1.0-fog_amt(v_d)),0.0,1.0);
}
"""

# ---------------------------------------------------------------- mesh buffer
class Buf extends RefCounted:
	var v:=PackedVector3Array()
	var n:=PackedVector3Array()
	var c:=PackedColorArray()
	var u:=PackedVector2Array()
	var u2:=PackedVector2Array()
	var ix:=PackedInt32Array()
	var auto_n:=true

	func vert(p:Vector3,col:Color,uv:Vector2=Vector2.ZERO,uv2:Vector2=Vector2(-1.0,-1.0)) -> int:
		v.append(p)
		n.append(Vector3.UP)
		c.append(col)
		u.append(uv)
		u2.append(uv2)
		return v.size()-1

	# a,b,c are counter-clockwise seen from outside; stored clockwise for Godot.
	func tri(a:int,b:int,c3:int) -> void:
		ix.append(a)
		ix.append(c3)
		ix.append(b)

	func quad(a:int,b:int,c3:int,d:int) -> void:
		tri(a,b,c3)
		tri(b,d,c3)

	func face_n(k:int) -> Vector3:
		var a:=ix[k*3]
		var c3:=ix[k*3+1]
		var b:=ix[k*3+2]
		return (v[b]-v[a]).cross(v[c3]-v[a])

	func orient_out(from_ix:int,center:Vector3) -> void:
		var sum:=0.0
		var k0:=from_ix/3
		var k1:=ix.size()/3
		for k in range(k0,k1):
			var cen:=(v[ix[k*3]]+v[ix[k*3+1]]+v[ix[k*3+2]])/3.0
			sum+=face_n(k).normalized().dot((cen-center).normalized())
		if sum<0.0:
			for k in range(k0,k1):
				var t:=ix[k*3+1]
				ix[k*3+1]=ix[k*3+2]
				ix[k*3+2]=t

	func normals() -> void:
		if not auto_n:
			return
		for i in n.size():
			n[i]=Vector3.ZERO
		for k in ix.size()/3:
			var fn:=face_n(k)
			n[ix[k*3]]+=fn
			n[ix[k*3+1]]+=fn
			n[ix[k*3+2]]+=fn
		for i in n.size():
			n[i]=n[i].normalized() if n[i].length()>0.00001 else Vector3.UP

	func to_mesh() -> ArrayMesh:
		normals()
		var a:Array=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=v
		a[Mesh.ARRAY_NORMAL]=n
		a[Mesh.ARRAY_COLOR]=c
		a[Mesh.ARRAY_TEX_UV]=u
		a[Mesh.ARRAY_TEX_UV2]=u2
		a[Mesh.ARRAY_INDEX]=ix
		var m:=ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		return m

# ---------------------------------------------------------------- state
var _built:=false
var _low:=false
var _env:Environment
var _sun:DirectionalLight3D
var _live:Array[ShaderMaterial]=[]
var _noise:FastNoiseLite
var _rng:=RandomNumberGenerator.new()
var _chunks:Dictionary={}
var _prop_nodes:Array[MeshInstance3D]=[]
var _terr_nodes:Array[MeshInstance3D]=[]
var _pts:Array=[]
var _m_prop:ShaderMaterial
var _m_thin:ShaderMaterial
var _m_terr:ShaderMaterial
var _m_fish:ShaderMaterial
var _m_bub:ShaderMaterial
var _motes:MultiMeshInstance3D
var _bubbles:MultiMeshInstance3D
var _vents:MultiMeshInstance3D
var _fish:MultiMeshInstance3D
var _jelly:MultiMeshInstance3D
var _rays_hi:MeshInstance3D
var _fish_n:=0
var _jelly_n:=0
var _mote_n:=0
var _bub_n:=0

# ---------------------------------------------------------------- public
func build(v:Variant) -> void:
	if _built:
		return
	_built=true
	_rng.seed=44171
	_noise=FastNoiseLite.new()
	_noise.seed=9137
	_noise.frequency=1.0
	_pts=Array(Sea.POINTS).duplicate()
	_pts.append(Vector2(3.0,0.0))
	_make_env()
	_make_materials()
	_build_terrain()
	_populate(v)
	_flush_chunks()
	_build_surface()
	_build_rays()
	_build_particles()
	_build_fish()
	_build_jellies()
	_apply_low(false)

func sync(s:Variant,t:float,cam:Camera3D) -> void:
	if not _built:
		return
	var p:Vector2=s.p
	var dep:float=float(s.atlas.sea.depth)
	var low:bool=bool(s.low_fx)
	if low!=_low:
		_apply_low(low)
	if cam.environment!=_env:
		cam.environment=_env
	var cp:=cam.global_position
	var tr:=smoothstep(52.0,70.0,p.x)
	var dz:=clampf(-cp.y/24.0,0.0,1.0)
	var fogc:Color=FOG_SHALLOW.lerp(FOG_DEEP,dz).lerp(FOG_TRENCH,tr*0.85)
	var den:=lerpf(0.030,0.047,dz)+0.012*tr
	_env.background_color=fogc*0.9
	_env.fog_light_color=fogc
	_env.fog_density=den
	_env.ambient_light_color=Color(0.35,0.75,0.85).lerp(Color(0.18,0.30,0.65),maxf(dz*0.6,tr))
	_env.ambient_light_energy=lerpf(0.9,0.55,maxf(dz*0.5,tr))
	_sun.light_energy=lerpf(1.0,0.35,maxf(dz*0.6,tr))*(0.96+0.04*sin(t*1.7))
	_sun.light_color=Color(0.80,1.0,1.0).lerp(Color(0.45,0.55,1.0),tr)
	var fy:float=-float(Sea.floor_depth(p))
	var fv:=Vector3(fogc.r,fogc.g,fogc.b)
	for m in _live:
		m.set_shader_parameter("fog_col",fv)
		m.set_shader_parameter("fog_den",den)
		m.set_shader_parameter("trench",tr)
		m.set_shader_parameter("floor_y",fy)
	var focus:=Vector3(p.x,-dep+.26,p.y)
	_m_fish.set_shader_parameter("player",focus)
	_m_prop.set_shader_parameter("focus",focus)
	_m_thin.set_shader_parameter("focus",focus)

# ---------------------------------------------------------------- setup
func _make_env() -> void:
	_env=Environment.new()
	_env.background_mode=Environment.BG_COLOR
	_env.background_color=FOG_SHALLOW*0.9
	_env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color=Color(0.35,0.75,0.85)
	_env.ambient_light_energy=0.9
	_env.fog_enabled=true
	_env.fog_light_color=FOG_SHALLOW
	_env.fog_density=0.03
	_env.glow_enabled=true
	_env.glow_intensity=0.9
	_env.glow_strength=1.0
	_env.glow_bloom=0.08
	_env.glow_hdr_threshold=0.85
	_env.adjustment_enabled=true
	_env.adjustment_saturation=1.18
	_env.adjustment_contrast=1.05
	_sun=DirectionalLight3D.new()
	_sun.rotation_degrees=Vector3(-72.0,-28.0,0.0)
	_sun.light_energy=1.0
	_sun.light_color=Color(0.80,1.0,1.0)
	_sun.shadow_enabled=false
	add_child(_sun)

func _sh(modes:String,body:String) -> String:
	return "shader_type spatial;\nrender_mode "+modes+";\n"+COMMON+body

func _mat(code:String) -> ShaderMaterial:
	var sh:=Shader.new()
	sh.code=code
	var m:=ShaderMaterial.new()
	m.shader=sh
	_live.append(m)
	return m

func _make_materials() -> void:
	_m_prop=_mat(_sh("unshaded, skip_vertex_transform, fog_disabled, cull_back",PROP))
	_m_thin=_mat(_sh("unshaded, skip_vertex_transform, fog_disabled, cull_disabled",PROP))
	_m_terr=_mat(_sh("unshaded, skip_vertex_transform, fog_disabled, cull_back",TERRAIN))
	_m_fish=_mat(_sh("unshaded, skip_vertex_transform, fog_disabled, cull_disabled",FISH))
	_m_bub=_mat(_sh("unshaded, skip_vertex_transform, fog_disabled, cull_disabled, blend_add, depth_draw_never",BUBBLE))

func _fy(x:float,z:float) -> float:
	var qx:=clampf(x,0.0,108.0)
	var qz:=clampf(z,-54.0,54.0)
	var fd:float=Sea.floor_depth(Vector2(qx,qz))
	var out:=Vector2(x-qx,z-qz).length()
	var y:=-fd+0.14*pow(out,1.25)
	if y>-3.0:
		y=-3.0+(y+3.0)*0.1
	y+=_noise.get_noise_2d(x*0.9,z*0.9)*0.10+_noise.get_noise_2d(x*0.21+50.0,z*0.21)*0.18
	return y

func _free_at(q:Vector2,r:float) -> bool:
	for pt in _pts:
		if q.distance_to(pt)<r:
			return false
	return true

func _rf(a:float,b:float) -> float:
	return _rng.randf_range(a,b)

# ---------------------------------------------------------------- terrain
func _build_terrain() -> void:
	var step:=2.0
	var cs:=22.0
	var n:=int(cs/step)
	var gw:=n+3
	for ci in 9:
		for cj in 8:
			var x0:=-40.0+float(ci)*cs
			var z0:=-88.0+float(cj)*cs
			var hs:=PackedFloat32Array()
			hs.resize(gw*gw)
			for j in gw:
				for i in gw:
					hs[j*gw+i]=_fy(x0+float(i-1)*step,z0+float(j-1)*step)
			var b:=Buf.new()
			b.auto_n=false
			for j in n+1:
				for i in n+1:
					var gi:=i+1
					var gj:=j+1
					var y:=hs[gj*gw+gi]
					var nm:=Vector3(hs[gj*gw+gi-1]-hs[gj*gw+gi+1],2.0*step,hs[(gj-1)*gw+gi]-hs[(gj+1)*gw+gi]).normalized()
					var k:=b.vert(Vector3(x0+float(i)*step,y,z0+float(j)*step),Color(1,1,1,0))
					b.n[k]=nm
			for j in n:
				for i in n:
					var a:=j*(n+1)+i
					b.tri(a,a+n+1,a+1)
					b.tri(a+1,a+n+1,a+n+2)
			var mi:=MeshInstance3D.new()
			mi.mesh=b.to_mesh()
			mi.material_override=_m_terr
			mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end=130.0
			add_child(mi)
			_terr_nodes.append(mi)

# ---------------------------------------------------------------- generators
func _cb(p:Vector3,thin:bool) -> Buf:
	var k:=Vector2i(floori(p.x/CH),floori(p.z/CH))
	if not _chunks.has(k):
		_chunks[k]={"s":Buf.new(),"t":Buf.new()}
	return _chunks[k]["t" if thin else "s"]

func _flush_chunks() -> void:
	for k in _chunks.keys():
		var d:Dictionary=_chunks[k]
		for key in ["s","t"]:
			var b:Buf=d[key]
			if b.ix.size()==0:
				continue
			var mi:=MeshInstance3D.new()
			mi.mesh=b.to_mesh()
			mi.material_override=_m_prop if key=="s" else _m_thin
			mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end=80.0
			add_child(mi)
			_prop_nodes.append(mi)
	_chunks.clear()

func _prof_spire(rn:int,r0:float) -> PackedFloat32Array:
	var p:=PackedFloat32Array()
	for k in rn:
		var t:=float(k)/float(rn-1)
		p.append(r0*(pow(1.0-t,0.8)*(1.0+0.9*pow(1.0-t,5.0))+0.03))
	return p

func _prof_boulder(rn:int,r:float) -> PackedFloat32Array:
	var p:=PackedFloat32Array()
	for k in rn:
		var t:=float(k)/float(rn-1)
		p.append(r*pow(sin(PI*t),0.6))
	return p

func _lathe(b:Buf,org:Vector3,bas:Basis,h:float,prof:PackedFloat32Array,segs:int,amp:float,seed:float,c0:Color,c1:Color,glow:float,uva:float=0.0,uvh:float=-1.0) -> void:
	var rn:=prof.size()
	var start:=b.v.size()
	var t0:=b.ix.size()
	for k in rn:
		var t:=float(k)/float(rn-1)
		for j in segs:
			var a:=TAU*float(j)/float(segs)
			var r:=prof[k]
			var nz:=_noise.get_noise_3d(org.x*0.9+cos(a)*r*1.3+seed*17.0,t*h*0.9+org.y,org.z*0.9+sin(a)*r*1.3)
			var rr:=r*(1.0+amp*nz)
			var lp:=Vector3(cos(a)*rr,t*h+amp*0.25*nz*r,sin(a)*rr)
			var col:=c0.lerp(c1,clampf(pow(t,1.1)*0.85+0.15*(nz*0.5+0.5),0.0,1.0))
			col.a=glow*(0.35+0.65*t)
			b.vert(org+bas*lp,col,Vector2(uva,t if uvh<0.0 else uvh))
	for k in rn-1:
		for j in segs:
			var j2:=(j+1)%segs
			var A:=start+k*segs+j
			var B:=start+k*segs+j2
			var C:=start+(k+1)*segs+j
			var D:=start+(k+1)*segs+j2
			b.tri(A,C,B)
			b.tri(B,C,D)
	b.orient_out(t0,org+bas*Vector3(0.0,h*0.5,0.0))

func _tube(b:Buf,p0:Vector3,p1:Vector3,r0:float,r1:float,segs:int,c0:Color,c1:Color,g0:float,g1:float,uva:float,h0:float,h1:float) -> void:
	var d:=p1-p0
	var L:=d.length()
	if L<0.0001:
		return
	d/=L
	var u:=d.cross(Vector3.UP)
	if u.length()<0.01:
		u=Vector3.RIGHT
	u=u.normalized()
	var w:=u.cross(d)
	var start:=b.v.size()
	var t0:=b.ix.size()
	for k in 2:
		var p:=p0 if k==0 else p1
		var r:=r0 if k==0 else r1
		var col:=c0 if k==0 else c1
		col.a=g0 if k==0 else g1
		for j in segs:
			var a:=TAU*float(j)/float(segs)
			b.vert(p+(u*cos(a)+w*sin(a))*r,col,Vector2(uva,h0 if k==0 else h1))
	for j in segs:
		var j2:=(j+1)%segs
		var A:=start+j
		var B:=start+j2
		var C:=start+segs+j
		var D:=start+segs+j2
		b.tri(A,C,B)
		b.tri(B,C,D)
	b.orient_out(t0,(p0+p1)*0.5)

func _cap(b:Buf,c:Vector3,r:float,col:Color,segs:int) -> void:
	var t0:=b.ix.size()
	var ci:=b.vert(c,col)
	var st:=b.v.size()
	for j in segs:
		var a:=TAU*float(j)/float(segs)
		b.vert(c+Vector3(cos(a)*r,0.0,sin(a)*r),col)
	for j in segs:
		b.tri(ci,st+(j+1)%segs,st+j)
	b.orient_out(t0,c-Vector3(0.0,1.0,0.0))

func _grid_tris(b:Buf,start:int,cols:int,rows:int) -> void:
	for j in rows:
		for i in cols:
			var a:=start+j*(cols+1)+i
			b.tri(a,a+cols+1,a+1)
			b.tri(a+1,a+cols+1,a+cols+2)

func _fan(b:Buf,org:Vector3,bas:Basis,H:float,c0:Color,c1:Color,glow:float,amp:float) -> void:
	var cols:=9
	var rows:=5
	var start:=b.v.size()
	for j in rows+1:
		var vv:=float(j)/float(rows)
		for i in cols+1:
			var u:=float(i)/float(cols)*2.0-1.0
			var spread:=0.22+0.85*smoothstep(0.0,0.4,vv)
			var ang:=u*spread*1.2
			var rr:=H*(0.05+0.95*vv)
			var lp:=Vector3(sin(ang)*rr,cos(ang)*rr*0.92,H*0.1*sin(u*2.2)*vv+H*0.02*sin(u*12.0+vv*6.0)*vv)
			var col:=c0.lerp(c1,vv)*(0.88+0.12*sin(u*18.0))
			col.a=glow*vv*vv
			b.vert(org+bas*lp,col,Vector2(amp,vv),Vector2(u*5.0,vv*5.0))
	_grid_tris(b,start,cols,rows)

func _branch(b:Buf,p:Vector3,d:Vector3,ln:float,r:float,lvl:int,c0:Color,c1:Color) -> void:
	var q:=p+d*ln
	var f:=1.0-float(lvl)/2.0
	_tube(b,p,q,r,r*0.65,5,c0.lerp(c1,f*0.8),c0.lerp(c1,minf(f+0.4,1.0)),0.15*f,0.15+0.45*f,0.05,0.6,0.6)
	if lvl>0:
		var nn:=2+_rng.randi()%2
		for i in nn:
			var nd:=(d+Vector3(_rf(-0.8,0.8),_rf(0.1,0.7),_rf(-0.8,0.8))).normalized()
			_branch(b,q,nd,ln*0.72,r*0.65,lvl-1,c0,c1)

func _kelp(b:Buf,base:Vector3,H:float,w:float,segs:int,c0:Color,c1:Color,amp:float,glow:float) -> void:
	var yaw:=_rf(0.0,TAU)
	var side:=Vector3(cos(yaw),0.0,sin(yaw))
	var lean:=Vector3(_rf(-1.0,1.0),0.0,_rf(-1.0,1.0)).normalized()*H*_rf(0.04,0.14)
	var ph:=_rf(0.0,TAU)
	var start:=b.v.size()
	for k in segs+1:
		var t:=float(k)/float(segs)
		var c:=base+Vector3(0.0,t*H,0.0)+lean*t*t+side.cross(Vector3.UP)*sin(t*5.0+ph)*0.15*t*H*0.2
		var ww:=w*(1.0-0.5*t)*(0.85+0.3*sin(t*9.0+ph))
		var col:=c0.lerp(c1,t)
		col.a=glow*t
		b.vert(c-side*ww,col,Vector2(amp,t))
		b.vert(c+side*ww,col,Vector2(amp,t))
	for k in segs:
		var a:=start+k*2
		b.tri(a,a+1,a+2)
		b.tri(a+1,a+3,a+2)

func _rock_cols(x:float) -> Array[Color]:
	var tr:=smoothstep(54.0,70.0,x)
	var a:=Color(0.20,0.24,0.28).lerp(Color(0.05,0.06,0.15),tr)
	var b:=Color(0.56,0.52,0.42).lerp(Color(0.16,0.26,0.55),tr)
	return [a,b]

func _spire(org:Vector3,h:float,r:float,lean:float,glow:float,cols:Array[Color],amp:float=0.22) -> void:
	var ax:=Vector3(_rf(-1.0,1.0),0.0,_rf(-1.0,1.0)).normalized()
	var bas:=Basis(ax,lean)*Basis(Vector3.UP,_rf(0.0,TAU))
	var seed:=_rf(0.0,10.0)
	_lathe(_cb(org,false),org-Vector3(0.0,0.4,0.0),bas,h,_prof_spire(7,r),9,amp,seed,cols[0],cols[1],glow)

func _boulder(org:Vector3,r:float,sq:float,cols:Array[Color],glow:float,amp:float=0.25) -> void:
	var bas:=Basis(Vector3.UP,_rf(0.0,TAU))*Basis(Vector3.RIGHT,_rf(-0.2,0.2))
	_lathe(_cb(org,false),org-Vector3(0.0,r*sq*0.6,0.0),bas,r*2.0*sq,_prof_boulder(6,r),9,amp,_rf(0.0,10.0),cols[0],cols[1],glow)

func _arch(org:Vector3,ra:float,rc:float,yaw:float,cols:Array[Color]) -> void:
	var b:=_cb(org,false)
	var N:=16
	var M:=9
	var start:=b.v.size()
	var t0:=b.ix.size()
	var dx:=Vector3(cos(yaw),0.0,sin(yaw))
	var nb:=dx.cross(Vector3.UP)
	for k in N+1:
		var th:=PI*float(k)/float(N)
		var radial:=(dx*cos(th)+Vector3.UP*sin(th)).normalized()
		var c:=org+dx*cos(th)*ra+Vector3.UP*sin(th)*ra*0.95-Vector3(0.0,1.0,0.0)
		var rr:=rc*(1.0+0.7*(1.0-sin(th)))
		for j in M:
			var a:=TAU*float(j)/float(M)
			var nz:=_noise.get_noise_3d(c.x*0.8+cos(a),c.y*0.8,c.z*0.8+sin(a))
			var p:=c+(radial*cos(a)+nb*sin(a)*1.3)*rr*(1.0+0.25*nz)
			var col:=cols[0].lerp(cols[1],clampf(0.3+0.7*float(k)/float(N)*sin(th)+0.2*nz,0.0,1.0))
			col.a=0.0
			b.vert(p,col)
	for k in N:
		for j in M:
			var j2:=(j+1)%M
			var A:=start+k*M+j
			var B:=start+k*M+j2
			var C:=start+(k+1)*M+j
			var D:=start+(k+1)*M+j2
			b.tri(A,C,B)
			b.tri(B,C,D)
	b.orient_out(t0,org+Vector3(0.0,ra*0.4,0.0))

func _coral_cols(deep:bool) -> Array[Color]:
	if deep:
		return [Color.from_hsv(_rf(0.45,0.55),0.9,0.5),Color.from_hsv(_rf(0.5,0.9),0.65,1.0)]
	var hues:=[0.0,0.02,0.07,0.12,0.8,0.88,0.93,0.58,0.3]
	var hu:float=hues[_rng.randi()%hues.size()]+_rf(-0.02,0.02)
	return [Color.from_hsv(hu,0.9,0.55),Color.from_hsv(hu+_rf(-0.08,0.1),0.55,1.0)]

func _patch(q:Vector2,deep:bool) -> void:
	var rad:=_rf(2.5,4.5)
	var fans:=_rng.randi_range(3,5)
	for i in fans:
		var o:=q+Vector2(_rf(-rad,rad),_rf(-rad,rad))
		if not _free_at(o,6.5):
			continue
		var pos:=Vector3(o.x,_fy(o.x,o.y)-0.05,o.y)
		var cols:=_coral_cols(deep)
		var bas:=Basis(Vector3.UP,_rf(0.0,TAU))*Basis(Vector3.RIGHT,_rf(-0.15,0.15))
		_fan(_cb(pos,true),pos,bas,_rf(1.0,2.2),cols[0],cols[1],0.55 if deep else 0.3,0.18)
	for i in _rng.randi_range(1,3):
		var o:=q+Vector2(_rf(-rad,rad),_rf(-rad,rad))
		if not _free_at(o,6.5):
			continue
		var pos:=Vector3(o.x,_fy(o.x,o.y)-0.1,o.y)
		var cols:=_coral_cols(deep)
		var b:=_cb(pos,false)
		_branch(b,pos,Vector3(_rf(-0.3,0.3),1.0,_rf(-0.3,0.3)).normalized(),_rf(0.5,0.8),_rf(0.09,0.14),2,cols[0],cols[1])
	for i in _rng.randi_range(1,2):
		var o:=q+Vector2(_rf(-rad,rad),_rf(-rad,rad))
		if not _free_at(o,6.5):
			continue
		var pos:=Vector3(o.x,_fy(o.x,o.y),o.y)
		var c:=Color.from_hsv(_rf(0.1,0.35),0.6,0.55)
		_boulder(pos,_rf(0.5,1.0),0.55,[c,c.lightened(0.3)],0.12,0.12)
	for i in _rng.randi_range(1,2):
		var o:=q+Vector2(_rf(-rad,rad),_rf(-rad,rad))
		if not _free_at(o,6.5):
			continue
		var pos:=Vector3(o.x,_fy(o.x,o.y)-0.1,o.y)
		var hu:=_rf(0.75,0.95) if _rng.randf()<0.6 else _rf(0.05,0.12)
		var c0:=Color.from_hsv(hu,0.8,0.5)
		var c1:=Color.from_hsv(hu,0.5,1.0)
		var b:=_cb(pos,false)
		for k in _rng.randi_range(3,5):
			var off:=Vector3(_rf(-0.5,0.5),0.0,_rf(-0.5,0.5))
			var hh:=_rf(0.6,1.4)
			_tube(b,pos+off,pos+off+Vector3(0.0,hh,0.0),0.12,0.17,7,c0,c1,0.0,0.4,0.0,0.0,0.0)
			_cap(b,pos+off+Vector3(0.0,hh,0.0),0.15,Color(c1.r*0.3,c1.g*0.3,c1.b*0.3,0.6),7)

# ---------------------------------------------------------------- population
func _populate(v:Variant) -> void:
	# framing rock walls around the playable basin
	for i in 34:
		var m:=_rf(3.0,16.0)
		var side:=_rng.randi()%4
		var x:=0.0
		var z:=0.0
		match side:
			0:
				x=_rf(-m,108.0+m)
				z=-54.0-m
			1:
				x=_rf(-m,108.0+m)
				z=54.0+m
			2:
				x=-m
				z=_rf(-54.0-m,54.0+m)
			_:
				x=108.0+m
				z=_rf(-54.0-m,54.0+m)
		var cols:=_rock_cols(x)
		var tr:=smoothstep(56.0,70.0,x)
		for k in _rng.randi_range(2,4):
			var ox:=x+_rf(-3.0,3.0)
			var oz:=z+_rf(-3.0,3.0)
			_spire(Vector3(ox,_fy(ox,oz),oz),_rf(6.0,16.0),_rf(1.5,3.5),_rf(0.0,0.28),0.25*tr,cols)
	# Use the model layout for collidable formations. Decorative arches and small stones remain permeable.
	var tries:=0
	var made:=0
	for rock:Vector4 in Sea.formations():
		var q:=Vector2(rock.x,rock.y)
		_spire(Vector3(q.x,_fy(q.x,q.y),q.y),rock.z,rock.w,0.0,.15*smoothstep(56,70,q.x),_rock_cols(q.x),.12)
	for i in 3:
		for tt in 30:
			var q:=Vector2(_rf(14.0,96.0),_rf(-48.0,48.0))
			if _free_at(q,16.0):
				var cols:=_rock_cols(q.x)
				_arch(Vector3(q.x,_fy(q.x,q.y),q.y),_rf(3.5,5.5),_rf(0.7,1.1),_rf(0.0,PI),cols)
				break
	for i in 70:
		var q:=Vector2(_rf(-6.0,114.0),_rf(-58.0,58.0))
		if not _free_at(q,6.5):
			continue
		_boulder(Vector3(q.x,_fy(q.x,q.y),q.y),_rf(0.5,2.0),_rf(0.5,0.9),_rock_cols(q.x),0.0)
	# shallow reef gardens and deep trench life
	made=0
	tries=0
	while made<46 and tries<300:
		tries+=1
		var q:=Vector2(_rf(2.0,60.0),_rf(-52.0,52.0))
		if not _free_at(q,7.0):
			continue
		made+=1
		_patch(q,false)
	made=0
	tries=0
	while made<18 and tries<150:
		tries+=1
		var q:=Vector2(_rf(60.0,106.0),_rf(-52.0,52.0))
		if not _free_at(q,7.0):
			continue
		made+=1
		_patch(q,true)
	# kelp forests
	made=0
	tries=0
	while made<34 and tries<300:
		tries+=1
		var q:=Vector2(_rf(5.0,64.0),_rf(-52.0,52.0))
		if not _free_at(q,7.0):
			continue
		made+=1
		var fd:float=Sea.floor_depth(q)
		var cnt:=_rng.randi_range(3,6)
		for k in cnt:
			var o:=q+Vector2(_rf(-1.6,1.6),_rf(-1.6,1.6))
			var pos:=Vector3(o.x,_fy(o.x,o.y)-0.1,o.y)
			var hh:=minf(fd-1.5,_rf(5.0,11.0))
			_kelp(_cb(pos,true),pos,hh,_rf(0.22,0.38),10,Color(0.04,0.20,0.07),Color(0.50,0.78,0.20),0.9,0.12)
	# sea grass
	for i in 120:
		var q:=Vector2(_rf(0.0,70.0),_rf(-54.0,54.0))
		if not _free_at(q,6.0):
			continue
		var pos:=Vector3(q.x,_fy(q.x,q.y)-0.05,q.y)
		var b:=_cb(pos,true)
		for k in 5:
			var o:=pos+Vector3(_rf(-0.3,0.3),0.0,_rf(-0.3,0.3))
			_kelp(b,o,_rf(0.5,1.2),0.05,3,Color(0.08,0.35,0.12),Color(0.45,0.85,0.35),0.25,0.0)
	# trench lanterns, glowing stalks with bulbs
	made=0
	tries=0
	while made<46 and tries<300:
		tries+=1
		var q:=Vector2(_rf(60.0,107.0),_rf(-53.0,53.0))
		if not _free_at(q,6.5):
			continue
		made+=1
		var pos:=Vector3(q.x,_fy(q.x,q.y)-0.1,q.y)
		var hh:=_rf(1.6,4.5)
		var b:=_cb(pos,true)
		var hu:=_rf(0.45,0.9)
		var st:=b.v.size()
		_kelp(b,pos,hh,0.05,8,Color.from_hsv(hu,0.8,0.25),Color.from_hsv(hu,0.6,0.9),0.35,0.5)
		var tip:=pos+Vector3(0.0,hh,0.0)
		var bc:=Color.from_hsv(hu,0.4,1.0)
		_lathe(b,tip-Vector3(0.0,0.1,0.0),Basis.IDENTITY,0.4,_prof_boulder(5,0.22),7,0.0,0.0,bc,bc,2.2,0.35,1.0)
	# hydrothermal vents with bubble columns
	var vents:=[]
	made=0
	tries=0
	while made<6 and tries<100:
		tries+=1
		var q:=Vector2(_rf(66.0,102.0),_rf(-48.0,48.0))
		if not _free_at(q,9.0):
			continue
		made+=1
		var pos:=Vector3(q.x,_fy(q.x,q.y),q.y)
		vents.append(pos+Vector3(0.0,1.6,0.0))
		var c:=_rock_cols(q.x)
		_lathe(_cb(pos,false),pos-Vector3(0.0,0.3,0.0),Basis.IDENTITY,1.9,_prof_spire(6,1.1),10,0.18,_rf(0,9),c[0],Color(0.5,0.2,0.8),0.6)
	_build_vent_bubbles(vents)
	# giant clam
	var sq:=Vector2(41.0,-31.0)
	_giant_shell(Vector3(sq.x,_fy(sq.x,sq.y),sq.y),3.2,0.9,v)

func _valve(b:Buf,org:Vector3,bas:Basis,R:float,upper:bool,open:float,c0:Color,c1:Color,inner:bool) -> void:
	var cols:=18
	var rows:=10
	var start:=b.v.size()
	var rot:=Basis(Vector3.RIGHT,-open) if upper else Basis.IDENTITY
	for j in rows+1:
		var vv:=float(j)/float(rows)
		for i in cols+1:
			var u:=float(i)/float(cols)*2.0-1.0
			var ang:=u*1.2
			var edge:=1.0+0.03*cos(ang*16.0)*smoothstep(0.7,1.0,vv)
			var rr:=vv*R*edge
			var bulge:=0.45*R*sin(PI*pow(vv,0.9)*0.9)*pow(maxf(1.0-u*u,0.0),0.8)
			bulge+=0.025*R*cos(ang*16.0)*vv
			var sgn:=1.0 if upper else -1.0
			var yy:=sgn*bulge
			if inner:
				yy-=sgn*0.04*R
			var lp:=Vector3(sin(ang)*rr*0.95,yy,cos(ang)*rr)
			var col:Color
			if inner:
				col=Color(1.0,0.84,0.92).lerp(Color(0.7,0.95,1.0),0.5+0.5*sin(vv*9.0+u*4.0))
				col.a=0.35
			else:
				col=c0.lerp(c1,clampf((sin(vv*16.0)*0.5+0.5)*0.35+vv*0.6,0.0,1.0))
				col.a=0.0
			b.vert(org+bas*(rot*lp),col)
	_grid_tris(b,start,cols,rows)

func _giant_shell(pos:Vector3,R:float,open:float,v:Variant) -> void:
	var b:=_cb(pos,true)
	var hinge:=pos+Vector3(0.0,0.36*R,0.0)
	var bas:=Basis(Vector3.UP,0.6)
	var c0:=Color(0.42,0.30,0.30)
	var c1:=Color(0.92,0.68,0.66)
	_valve(b,hinge,bas,R,false,0.0,c0,c1,false)
	_valve(b,hinge,bas,R,false,0.0,c0,c1,true)
	_valve(b,hinge,bas,R,true,open,c0,c1,false)
	_valve(b,hinge,bas,R,true,open,c0,c1,true)
	var pp:=hinge+bas*Vector3(0.0,-0.36*R+0.14*R,0.5*R)
	var made:=false
	if v!=null and v.has_method("orb"):
		var m:Variant=v.orb(self,pp,Vector3(0.7,0.7,0.7),"#bffcff",2.0)
		made=m!=null
	if not made:
		var bs:=_cb(pos,false)
		_lathe(bs,pp-Vector3(0.0,0.35,0.0),Basis.IDENTITY,0.7,_prof_boulder(6,0.35),9,0.0,0.0,Color(0.9,1,1),Color(0.9,1,1),2.4)

# ---------------------------------------------------------------- surface, rays
func _build_surface() -> void:
	var pm:=PlaneMesh.new()
	pm.size=Vector2(520.0,420.0)
	pm.subdivide_width=0
	pm.subdivide_depth=0
	var mi:=MeshInstance3D.new()
	mi.mesh=pm
	mi.material_override=_mat(_sh("unshaded, fog_disabled, cull_disabled",SURF))
	mi.position=Vector3(54.0,0.0,0.0)
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _ray_mesh(count:int,seed_off:int) -> ArrayMesh:
	var b:=Buf.new()
	b.auto_n=false
	var rg:=RandomNumberGenerator.new()
	rg.seed=7000+seed_off
	for i in count:
		var x:=rg.randf_range(-10.0,120.0)
		var z:=rg.randf_range(-62.0,62.0)
		var w:=rg.randf_range(1.6,4.2)
		var L:=rg.randf_range(22.0,34.0)
		var d:=Vector3(0.28,-1.0,0.11).normalized()*L
		var yaw:=rg.randf_range(0.0,PI)
		for q in 2:
			var s:=Vector3(cos(yaw+float(q)*1.2),0.0,sin(yaw+float(q)*1.2))
			var top:=Vector3(x,0.0,z)
			var a:=b.vert(top-s*w*0.5,Color.WHITE,Vector2(0.0,0.0))
			var c:=b.vert(top+s*w*0.5,Color.WHITE,Vector2(1.0,0.0))
			var e:=b.vert(top+d-s*w*0.9,Color.WHITE,Vector2(0.0,1.0))
			var f:=b.vert(top+d+s*w*0.9,Color.WHITE,Vector2(1.0,1.0))
			b.tri(a,e,c)
			b.tri(c,e,f)
	return b.to_mesh()

func _build_rays() -> void:
	var m:=_mat(_sh("unshaded, fog_disabled, cull_disabled, blend_add, depth_draw_never",RAY))
	for k in 2:
		var mi:=MeshInstance3D.new()
		mi.mesh=_ray_mesh(46 if k==0 else 30,k)
		mi.material_override=m
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		if k==1:
			_rays_hi=mi

# ---------------------------------------------------------------- particles, fish, jellies
func _quad_mesh() -> ArrayMesh:
	var b:=Buf.new()
	b.auto_n=false
	var a:=b.vert(Vector3(-1,-1,0),Color.WHITE,Vector2(0,1))
	var c:=b.vert(Vector3(1,-1,0),Color.WHITE,Vector2(1,1))
	var d:=b.vert(Vector3(-1,1,0),Color.WHITE,Vector2(0,0))
	var e:=b.vert(Vector3(1,1,0),Color.WHITE,Vector2(1,0))
	b.tri(a,c,d)
	b.tri(c,e,d)
	return b.to_mesh()

func _mmi(mesh:Mesh,n:int,custom:bool,mat:Material) -> MultiMeshInstance3D:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=custom
	mm.instance_count=n
	mm.mesh=mesh
	mm.custom_aabb=AABB(Vector3(-100.0,-60.0,-160.0),Vector3(400.0,70.0,320.0))
	var mi:=MultiMeshInstance3D.new()
	mi.multimesh=mm
	mi.material_override=mat
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb=mm.custom_aabb
	add_child(mi)
	return mi

func _build_particles() -> void:
	var q:=_quad_mesh()
	_mote_n=520
	_motes=_mmi(q,_mote_n,false,_mat(_sh("unshaded, skip_vertex_transform, fog_disabled, cull_disabled, blend_add, depth_draw_never",MOTE)))
	for i in _mote_n:
		_motes.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(_rng.randf(),_rng.randf(),_rng.randf())))
	_bub_n=90
	_m_bub.set_shader_parameter("mode",0)
	_bubbles=_mmi(q,_bub_n,false,_m_bub)
	for i in _bub_n:
		_bubbles.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(_rng.randf(),_rng.randf(),_rng.randf())))

func _build_vent_bubbles(vents:Array) -> void:
	if vents.is_empty():
		return
	var m:=_mat(_sh("unshaded, skip_vertex_transform, fog_disabled, cull_disabled, blend_add, depth_draw_never",BUBBLE))
	m.set_shader_parameter("mode",1)
	var per:=26
	_vents=_mmi(_quad_mesh(),vents.size()*per,true,m)
	var n:=0
	for vp in vents:
		for k in per:
			_vents.multimesh.set_instance_transform(n,Transform3D(Basis.IDENTITY,Vector3.ZERO))
			_vents.multimesh.set_instance_custom_data(n,Color(vp.x,vp.y,vp.z,_rng.randf()))
			n+=1

func _fish_mesh() -> ArrayMesh:
	var b:=Buf.new()
	var xs:=[0.5,0.42,0.28,0.1,-0.08,-0.24,-0.36,-0.44]
	var pr:=[0.0,0.55,0.9,1.0,0.88,0.6,0.35,0.2]
	var segs:=6
	for k in 8:
		var x:float=xs[k]
		for j in segs:
			var a:=TAU*float(j)/float(segs)
			var sy:=sin(a)
			b.vert(Vector3(x,sy*0.2*float(pr[k]),cos(a)*0.11*float(pr[k])),Color(clampf(sy*0.5+0.5,0.0,1.0),(0.5-x)/0.95,0.0,0.0))
	for k in 7:
		for j in segs:
			var j2:=(j+1)%segs
			var A:=k*segs+j
			var B:=k*segs+j2
			var C:=(k+1)*segs+j
			var D:=(k+1)*segs+j2
			b.tri(A,C,B)
			b.tri(B,C,D)
	var fc:=Color(0.5,0.5,0.0,1.0)
	var r1:=b.vert(Vector3(-0.42,0.04,0.0),fc)
	var r2:=b.vert(Vector3(-0.42,-0.04,0.0),fc)
	var up:=b.vert(Vector3(-0.68,0.26,0.0),Color(0.5,1.0,0.0,1.0))
	var lo:=b.vert(Vector3(-0.68,-0.26,0.0),Color(0.5,1.0,0.0,1.0))
	var no:=b.vert(Vector3(-0.60,0.0,0.0),fc)
	b.tri(r1,no,up)
	b.tri(r2,lo,no)
	b.tri(r1,r2,no)
	var d1:=b.vert(Vector3(0.15,0.19,0.0),Color(1.0,0.5,0.0,1.0))
	var d2:=b.vert(Vector3(-0.12,0.20,0.0),Color(1.0,0.6,0.0,1.0))
	var d3:=b.vert(Vector3(-0.02,0.36,0.0),Color(1.0,0.6,0.0,1.0))
	b.tri(d1,d3,d2)
	for sd in [-1.0,1.0]:
		var p1:=b.vert(Vector3(0.2,-0.04,0.1*sd),Color(0.5,0.4,0.0,1.0))
		var p2:=b.vert(Vector3(0.08,-0.08,0.2*sd),Color(0.5,0.4,0.0,1.0))
		var p3:=b.vert(Vector3(0.04,-0.02,0.1*sd),Color(0.5,0.4,0.0,1.0))
		b.tri(p1,p2,p3)
		var ec:=b.vert(Vector3(0.36,0.05,0.085*sd),Color(0.5,0.1,1.0,0.0))
		var st:=b.v.size()
		for j in 6:
			var a:=TAU*float(j)/6.0
			b.vert(Vector3(0.36+cos(a)*0.04,0.05+sin(a)*0.04,0.085*sd),Color(0.5,0.1,1.0,0.0))
		for j in 6:
			b.tri(ec,st+j,st+(j+1)%6)
	return b.to_mesh()

func _build_fish() -> void:
	var types:=[0,1,2,3,4,0,3,1,4,2,3,0]
	var schools:=[]
	for i in 12:
		var q:=Vector2(_rf(8.0,58.0),_rf(-44.0,44.0))
		if i<2:
			q=Vector2(_rf(10.0,22.0),_rf(-8.0,8.0))
		var fd:float=Sea.floor_depth(q)
		schools.append({"p":q,"y":-_rf(3.0,maxf(3.2,minf(fd-4.5,9.0))),"t":types[i],"n":_rng.randi_range(14,22) if types[i]!=3 else 30,"sz":_rf(0.28,0.4),"sp":_rf(0.7,1.8)})
	for i in 4:
		var q:=Vector2(_rf(66.0,100.0),_rf(-40.0,40.0))
		var fd:float=Sea.floor_depth(q)
		schools.append({"p":q,"y":-_rf(6.0,maxf(6.2,fd-4.5)),"t":5,"n":14,"sz":_rf(0.3,0.42),"sp":_rf(0.8,1.6)})
	schools.append({"p":Vector2(30.0,6.0),"y":-6.0,"t":1,"n":2,"sz":0.8,"sp":2.2})
	schools.append({"p":Vector2(52.0,-12.0),"y":-7.0,"t":2,"n":2,"sz":0.75,"sp":2.0})
	var maxn:=0
	for sc in schools:
		maxn=maxi(maxn,int(sc["n"]))
	var list:=[]
	for k in maxn:
		for si in schools.size():
			if k<int(schools[si]["n"]):
				list.append([si,k])
	_fish_n=list.size()
	_fish=_mmi(_fish_mesh(),_fish_n,true,_m_fish)
	for i in _fish_n:
		var si:int=list[i][0]
		var sc:Dictionary=schools[si]
		var q:Vector2=sc["p"]
		var sz:float=sc["sz"]*_rf(0.85,1.15)
		_fish.multimesh.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*sz),Vector3(q.x,sc["y"],q.y)))
		_fish.multimesh.set_instance_custom_data(i,Color(float(si)+1.0,_rng.randf(),sc["sp"],float(sc["t"])))

func _jelly_mesh() -> ArrayMesh:
	var b:=Buf.new()
	var rings:=6
	var segs:=12
	for k in rings:
		var f:=float(k)/float(rings-1)
		var phi:=f*PI*0.5
		for j in segs:
			var a:=TAU*float(j)/float(segs)
			var sc:=1.0+0.07*cos(a*8.0)*(1.0-f)
			b.vert(Vector3(cos(a)*cos(phi)*sc,sin(phi)*0.8,sin(a)*cos(phi)*sc),Color(1,1,1,1.0-f),Vector2(0.0,0.0))
	for k in rings-1:
		for j in segs:
			var j2:=(j+1)%segs
			var A:=k*segs+j
			var B:=k*segs+j2
			var C:=(k+1)*segs+j
			var D:=(k+1)*segs+j2
			b.tri(A,C,B)
			b.tri(B,C,D)
	for tn in 8:
		var a:=TAU*float(tn)/8.0
		var base:=Vector3(cos(a)*0.7,0.0,sin(a)*0.7)
		var st:=b.v.size()
		for k in 8:
			var s:=float(k)/7.0
			var cen:=base*(1.0-0.3*s)+Vector3(0.0,-2.2*s,0.0)
			var sd:=Vector3(-sin(a),0.0,cos(a))*0.04*(1.0-0.6*s)
			b.vert(cen-sd,Color(1,1,1,0.3),Vector2(1.0,s))
			b.vert(cen+sd,Color(1,1,1,0.3),Vector2(1.0,s))
		for k in 7:
			b.tri(st+k*2,st+k*2+1,st+k*2+2)
			b.tri(st+k*2+1,st+k*2+3,st+k*2+2)
	return b.to_mesh()

func _build_jellies() -> void:
	var m:=_mat(_sh("unshaded, skip_vertex_transform, fog_disabled, cull_disabled, blend_add, depth_draw_never",JELLY))
	_jelly_n=16
	_jelly=_mmi(_jelly_mesh(),_jelly_n,true,m)
	for i in _jelly_n:
		var deep:=i>=6
		var q:=Vector2(_rf(66.0,102.0),_rf(-46.0,46.0)) if deep else Vector2(_rf(16.0,56.0),_rf(-44.0,44.0))
		var fd:float=Sea.floor_depth(q)
		var y:=-_rf(5.0,maxf(5.5,fd-6.0))
		var sz:=_rf(0.9,2.2) if deep else _rf(0.5,1.0)
		_jelly.multimesh.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*sz),Vector3(q.x,y,q.y)))
		_jelly.multimesh.set_instance_custom_data(i,Color(float(i)+1.0,_rf(0.0,TAU),float(_rng.randi()%4),1.5 if deep else 0.55))

# ---------------------------------------------------------------- quality
func _apply_low(low:bool) -> void:
	_low=low
	_env.glow_enabled=not low
	for m in _live:
		m.set_shader_parameter("iters",2 if low else 3)
	_motes.multimesh.visible_instance_count=int(_mote_n*(0.4 if low else 1.0))
	_bubbles.multimesh.visible_instance_count=int(_bub_n*(0.45 if low else 1.0))
	if _vents!=null:
		_vents.multimesh.visible_instance_count=int(_vents.multimesh.instance_count*(0.5 if low else 1.0))
	_fish.multimesh.visible_instance_count=int(_fish_n*(0.6 if low else 1.0))
	_jelly.multimesh.visible_instance_count=int(_jelly_n*(0.5 if low else 1.0))
	if _rays_hi!=null:
		_rays_hi.visible=not low
	var pr:=52.0 if low else 80.0
	for mi in _prop_nodes:
		mi.visibility_range_end=pr
	for mi in _terr_nodes:
		mi.visibility_range_end=90.0 if low else 130.0
